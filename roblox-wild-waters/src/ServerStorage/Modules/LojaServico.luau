-- Wild Waters: loja AUTORITATIVA no servidor (Story: WILD-LOJAS). Regras puras em Shared/Loja, catálogo em Config.LOJA.
-- O cliente só manda intenções pelo remoto "Loja": ("comprar", cat, id) | ("equipar", cat, id) | ("robux", cat, id) | ("estado").
-- * Moedas: o servidor confere o preço do catálogo e o saldo do save, desconta (PlayerData.addDinheiro) e entrega.
-- * Equipar: só o que o jogador tem; barco só com malha. Vara/molinete trocam a Tool (cor/escala do nível) e os
--   atributos do Player (VaraAlcance etc., prévia do lance no cliente); recusado no meio de uma pesca.
-- * Robux: o servidor abre o prompt (id do config/ids.json; 0 = "em_breve", nunca erra).
--   Passes: PromptGamePassPurchaseFinished + UserOwnsGamePassAsync (conferido de novo a cada entrada no jogo).
--   Produtos (isca dourada): ProcessReceipt IDEMPOTENTE: recibo já no save -> PurchaseGranted sem entregar de novo;
--   entrega + d.recibos[PurchaseId] e SALVA na hora; se o save falhar, desfaz e devolve NotProcessedYet (o Roblox
--   tenta de novo). Cada recibo entregue também vai para o DataStore Config.LOJA.RECIBOS_LOJA (auditoria).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Loja = require(RS.Shared.Loja)
local L = Config.LOJA
local LojaServico = {}

--- ctx = { PlayerData, Ids, dados(plr), enviar(plr, ev), mps (MarketplaceService), recibos (DataStore)?, ocupado(plr)?,
---   aplicar(plr, eq)? (troca a Tool), jogadorPorId(id)? } -> serviço
function LojaServico.iniciar(ctx)
	local S = {}
	local PD, Ids = ctx.PlayerData, ctx.Ids

	local function enviar(plr, ev) if ctx.enviar then ctx.enviar(plr, ev) end end
	local function mudou(plr)
		PD.sujar(plr)
		if ctx.dados then ctx.dados(plr) end
	end

	--- Atributos do Player com os status equipados (o cliente usa VaraAlcance na prévia do lance).
	function S.aplicar(plr)
		local d = PD.get(plr)
		if not d then return nil end
		local eq = Loja.equipamento(d.loja)
		if typeof(plr) == "Instance" then
			plr:SetAttribute("VaraAlcance", eq.alcance)
			plr:SetAttribute("VaraTensao", eq.tensao)
			plr:SetAttribute("VaraRecolher", eq.recolher)
			plr:SetAttribute("Sorte", eq.sorte + (eq.isca and eq.isca.sorte or 0))
			plr:SetAttribute("Barco", d.loja.equip.barco)
		end
		if ctx.aplicar then ctx.aplicar(plr, eq) end
		return eq
	end

	--- Status de pesca equipados (ServidorPesca). -> Loja.equipamento
	function S.equipamento(plr)
		local d = PD.get(plr)
		return Loja.equipamento(d and d.loja)
	end

	--- Gasta 1 isca do anzol (a cada fisgada). Acabou -> tira do anzol.
	function S.gastarIsca(plr)
		local d = PD.get(plr)
		local id = d and d.loja.equip.isca
		if not id or id == "" then return false end
		local n = (d.loja.iscas[id] or 0) - 1
		d.loja.iscas[id] = n > 0 and n or nil
		if n <= 0 then d.loja.equip.isca = "" end
		mudou(plr)
		if n <= 0 then S.aplicar(plr) end
		return true
	end

	--- Barco selecionado (o spawner usa). Sem malha -> o inicial.
	function S.barcoEscolhido(plr)
		local d = PD.get(plr)
		local id = d and d.loja.equip.barco
		local it = id and Loja.item("barcos", id)
		if it and Loja.disponivel("barcos", it, Ids) then return id end
		return Loja.inicial("barcos").id
	end

	--- Compra com moedas. -> true | false, motivo
	function S.comprar(plr, cat, id)
		local d = PD.get(plr)
		if not d then return false, "sem_dados" end
		local ok, it, preco = Loja.validarCompra(d, cat, id, Ids)
		if not ok then return false, it end
		if preco > 0 and not PD.addDinheiro(plr, -preco) then return false, "sem_moedas" end
		Loja.entregar(d, cat, id)
		PD.contar(plr, "lojaGastos", preco)
		if cat == "iscas" then S.aplicar(plr) end
		mudou(plr)
		return true
	end

	--- Equipa (iscas: id "" tira a isca). -> true | false, motivo
	function S.equipar(plr, cat, id)
		local d = PD.get(plr)
		if not d then return false, "sem_dados" end
		local ok, mot = Loja.validarEquipar(d, cat, id, Ids)
		if not ok then return false, mot end
		if (cat == "varas" or cat == "molinetes") and ctx.ocupado and ctx.ocupado(plr) then return false, "pescando" end
		d.loja.equip[Loja.EQUIP[cat]] = id
		S.aplicar(plr)
		mudou(plr)
		return true
	end

	-- ------------------------------------------------------------------------------------------------ Robux
	local function itemDoRobux(tipo, idRoblox)
		for _, cat in ipairs(Loja.CATEGORIAS) do
			for _, it in ipairs(Loja.lista(cat)) do
				local id, t = Loja.idRobux(it, Ids)
				if t == tipo and id ~= 0 and id == idRoblox then return cat, it end
			end
		end
		return nil
	end

	--- Abre o prompt de compra por Robux. -> true | false, motivo ("item" | "em_breve" | "ja_tem")
	function S.robux(plr, cat, id)
		local it = type(cat) == "string" and type(id) == "string" and Loja.item(cat, id)
		if not (it and it.robux) then return false, "item" end
		local ok, mot = Loja.disponivel(cat, it, Ids)
		if not ok then return false, mot end
		local d = PD.get(plr)
		if not d then return false, "sem_dados" end
		local idR, tipo = Loja.idRobux(it, Ids)
		if tipo == "passe" then
			if Loja.tem(d.loja, cat, id) then return false, "ja_tem" end
			local okP, err = pcall(function() ctx.mps:PromptGamePassPurchase(plr, idR) end)
			if not okP then warn("[Loja] prompt do passe: " .. tostring(err)) return false, "erro_robux" end
		else
			if (d.loja.iscas[id] or 0) + it.pacote > L.ISCA_MAX then return false, "cheio" end
			local okP, err = pcall(function() ctx.mps:PromptProductPurchase(plr, idR) end)
			if not okP then warn("[Loja] prompt do produto: " .. tostring(err)) return false, "erro_robux" end
		end
		return true
	end

	--- Entrega o item do passe (comprou agora ou já tinha). -> true se entregou algo novo
	local function darPasse(plr, cat, it)
		local d = PD.get(plr)
		if not d or Loja.tem(d.loja, cat, it.id) then return false end
		Loja.entregar(d, cat, it.id)
		mudou(plr)
		return true
	end

	--- PromptGamePassPurchaseFinished: confere com UserOwnsGamePassAsync antes de entregar.
	function S.passeTerminou(plr, idPasse, comprou)
		if not comprou then return false end
		local cat, it = itemDoRobux("passe", idPasse)
		if not cat then return false end
		local ok, tem = pcall(function() return ctx.mps:UserOwnsGamePassAsync(plr.UserId, idPasse) end)
		if not (ok and tem) then return false end
		local novo = darPasse(plr, cat, it)
		if novo then enviar(plr, { tipo = "resultado", acao = "robux", ok = true, cat = cat, id = it.id }) end
		return novo
	end

	--- Na entrada (depois do save carregar): passes já comprados viram itens. -> n entregues
	function S.conferirPasses(plr)
		local n = 0
		for _, cat in ipairs(Loja.CATEGORIAS) do
			for _, it in ipairs(Loja.lista(cat)) do
				local idR, tipo = Loja.idRobux(it, Ids)
				if tipo == "passe" and idR ~= 0 then
					local ok, tem = pcall(function() return ctx.mps:UserOwnsGamePassAsync(plr.UserId, idR) end)
					if ok and tem and darPasse(plr, cat, it) then
						n += 1
					end
				end
			end
		end
		return n
	end

	local function podar(recibos)
		local lista = {}
		for k, t in pairs(recibos) do table.insert(lista, { k, t }) end
		if #lista <= L.RECIBOS_GUARDADOS then return end
		table.sort(lista, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] > b[1] end)
		for i = L.RECIBOS_GUARDADOS + 1, #lista do recibos[lista[i][1]] = nil end
	end

	--- MarketplaceService.ProcessReceipt (idempotente; ver cabeçalho). -> Enum.ProductPurchaseDecision
	function S.processarRecibo(info)
		local NAO, SIM = Enum.ProductPurchaseDecision.NotProcessedYet, Enum.ProductPurchaseDecision.PurchaseGranted
		if type(info) ~= "table" and typeof(info) ~= "table" then return NAO end
		local plr = ctx.jogadorPorId and ctx.jogadorPorId(info.PlayerId)
		local d = plr and PD.get(plr)
		if not d then return NAO end -- saiu ou save ainda carregando: o Roblox tenta de novo
		local rid = tostring(info.PurchaseId)
		if d.recibos[rid] then return SIM end -- já entregue (idempotente)
		local cat, it = itemDoRobux("produto", tonumber(info.ProductId))
		if not cat then
			warn("[Loja] produto desconhecido " .. tostring(info.ProductId))
			return NAO
		end
		if not PD.podeSalvar(plr) then return NAO end -- sem save confiável não entrega
		local antes = d.loja.iscas[it.id]
		local equipAntes = d.loja.equip.isca
		Loja.entregar(d, cat, it.id)
		d.recibos[rid] = os.time()
		podar(d.recibos)
		if not PD.salvar(plr, false) then
			d.loja.iscas[it.id] = antes
			d.loja.equip.isca = equipAntes
			d.recibos[rid] = nil
			return NAO
		end
		if ctx.recibos then
			pcall(function()
				ctx.recibos:UpdateAsync("R_" .. rid, function(v)
					return v or { usuario = info.PlayerId, produto = info.ProductId, item = it.id, t = os.time() }
				end)
			end)
		end
		S.aplicar(plr)
		if ctx.dados then ctx.dados(plr) end
		enviar(plr, { tipo = "resultado", acao = "robux", ok = true, cat = cat, id = it.id })
		return SIM
	end

	--- Remoto Loja. -> ok, motivo
	function S.pedido(plr, acao, cat, id)
		local ok, mot
		if acao == "comprar" then ok, mot = S.comprar(plr, cat, id)
		elseif acao == "equipar" then ok, mot = S.equipar(plr, cat, id)
		elseif acao == "robux" then ok, mot = S.robux(plr, cat, id)
		elseif acao == "estado" then
			if ctx.dados then ctx.dados(plr) end
			return true
		else return false, "argumento" end
		if acao ~= "robux" or not ok then
			enviar(plr, { tipo = "resultado", acao = acao, ok = ok == true, motivo = mot, cat = cat, id = id })
		end
		return ok, mot
	end

	return S
end

return LojaServico

-- Wild Waters: REGRAS PURAS da loja (sem Instances; servidor decide, cliente só mostra). Story: WILD-LOJAS.
-- Catálogo em Config.LOJA (design/loja-pedido.md). Categorias: barcos | varas | molinetes | iscas.
-- Save (Shared/Esquema v2): d.loja = { barcos = { [id] = true }, varas = {...}, molinetes = {...}, iscas = { [id] = n },
--   equip = { barco, vara, molinete, isca ("" = sem isca) } } e d.recibos = { [PurchaseId] = os.time() }.
-- Disponível: barco precisa de malha (Ids.modelos[modelo] ~= 0); item de Robux precisa de id (Ids.passes/produtos ~= 0).
local Config = require(script.Parent.Config)
local Dados = require(script.Parent.BarcosDados) -- WILD-BARCOS: gerado pelo build.py dos <barco>_info.json
local L = Config.LOJA
local Loja = {}

Loja.CATEGORIAS = { "barcos", "varas", "molinetes", "iscas" }
local LISTAS = { barcos = L.BARCOS, varas = L.VARAS, molinetes = L.MOLINETES, iscas = L.ISCAS }
local EQUIP = { barcos = "barco", varas = "vara", molinetes = "molinete", iscas = "isca" }
Loja.EQUIP = EQUIP
local porId = {}
for cat, lista in pairs(LISTAS) do
	porId[cat] = {}
	for i, it in ipairs(lista) do
		it.ordem = i
		porId[cat][it.id] = it
	end
end

--- Lista de uma categoria (Config.LOJA).
function Loja.lista(cat) return LISTAS[cat] end
--- Item pelo id (ou nil).
function Loja.item(cat, id) return porId[cat] and porId[cat][id] or nil end
--- Item inicial (grátis) da categoria (iscas: nenhum).
function Loja.inicial(cat)
	if cat == "iscas" then return nil end
	for _, it in ipairs(LISTAS[cat]) do if it.preco == 0 and not it.robux then return it end end
	return nil
end

--- Id do Robux do item (0 = ainda não existe) e o tipo ("passe" | "produto").
function Loja.idRobux(it, Ids)
	if not (it and it.robux) then return 0, nil end
	local grupo = it.robux.tipo == "passe" and (Ids.passes or {}) or (Ids.produtos or {})
	return tonumber(grupo[it.robux.chave]) or 0, it.robux.tipo
end

--- Id da malha do barco (0 = ainda não existe).
function Loja.idModelo(it, Ids) return it and it.modelo and tonumber((Ids.modelos or {})[it.modelo]) or 0 end

--- O item pode ser comprado/usado agora? -> true | false, "em_breve"
function Loja.disponivel(cat, it, Ids)
	if not it then return false, "item" end
	if cat == "barcos" and Loja.idModelo(it, Ids) == 0 then return false, "em_breve" end
	if it.robux and Loja.idRobux(it, Ids) == 0 then return false, "em_breve" end
	return true
end

--- Save da loja novo (itens iniciais, equipados).
function Loja.padrao()
	local d = { barcos = {}, varas = {}, molinetes = {}, iscas = {}, equip = { barco = "", vara = "", molinete = "", isca = "" } }
	for _, cat in ipairs({ "barcos", "varas", "molinetes" }) do
		local it = Loja.inicial(cat)
		d[cat][it.id] = true
		d.equip[EQUIP[cat]] = it.id
	end
	return d
end

--- Conserta o save da loja (ids desconhecidos fora, iniciais sempre, iscas inteiras 0..ISCA_MAX, equipados válidos).
function Loja.sanear(lj)
	if type(lj) ~= "table" then lj = {} end
	local p = Loja.padrao()
	for _, cat in ipairs(Loja.CATEGORIAS) do
		if type(lj[cat]) ~= "table" then lj[cat] = {} end
		for id, v in pairs(lj[cat]) do
			if not Loja.item(cat, id) then
				lj[cat][id] = nil
			elseif cat == "iscas" then
				local n = tonumber(v)
				n = n and n == n and math.clamp(math.floor(n), 0, L.ISCA_MAX) or 0
				lj[cat][id] = n > 0 and n or nil
			else
				lj[cat][id] = v == true or nil
			end
		end
		for id in pairs(p[cat]) do lj[cat][id] = true end
	end
	if type(lj.equip) ~= "table" then lj.equip = {} end
	for cat, campo in pairs(EQUIP) do
		local e = lj.equip[campo]
		local ok = type(e) == "string" and lj[cat][e] ~= nil
		if cat == "iscas" then
			lj.equip.isca = ok and e or ""
		elseif not ok then
			lj.equip[campo] = p.equip[campo]
		end
	end
	return lj
end

--- O jogador tem o item? (iscas: estoque > 0)
function Loja.tem(lj, cat, id)
	local t = lj and lj[cat]
	return t ~= nil and t[id] ~= nil and t[id] ~= false and t[id] ~= 0
end

--- Valida uma compra com MOEDAS. d = save. -> true, item, preco | false, motivo
--- motivos: "item" | "robux" | "em_breve" | "ja_tem" | "sem_moedas" | "cheio"
function Loja.validarCompra(d, cat, id, Ids)
	local it = type(cat) == "string" and type(id) == "string" and Loja.item(cat, id)
	if not it or not d or not d.loja then return false, "item" end
	if it.robux then return false, "robux" end
	local ok, mot = Loja.disponivel(cat, it, Ids)
	if not ok then return false, mot end
	if cat ~= "iscas" and Loja.tem(d.loja, cat, id) then return false, "ja_tem" end
	if cat == "iscas" and (d.loja.iscas[id] or 0) + it.pacote > L.ISCA_MAX then return false, "cheio" end
	local preco = math.max(0, math.floor(it.preco or 0))
	if (d.dinheiro or 0) < preco then return false, "sem_moedas" end
	return true, it, preco
end

--- Entrega o item no save (compra com moedas ou Robux). -> quantidade entregue
function Loja.entregar(d, cat, id)
	local it = Loja.item(cat, id)
	if not it then return 0 end
	if cat == "iscas" then
		local n = math.min(L.ISCA_MAX, (d.loja.iscas[id] or 0) + it.pacote)
		local dado = n - (d.loja.iscas[id] or 0)
		d.loja.iscas[id] = n
		if d.loja.equip.isca == "" then d.loja.equip.isca = id end -- primeira isca: já vai no anzol
		return dado
	end
	d.loja[cat][id] = true
	return 1
end

--- Valida equipar. id "" em iscas = tirar a isca. -> true, item? | false, motivo ("item" | "nao_tem" | "em_breve")
function Loja.validarEquipar(d, cat, id, Ids)
	if not (d and d.loja and EQUIP[cat]) or type(id) ~= "string" then return false, "item" end
	if cat == "iscas" and id == "" then return true, nil end
	local it = Loja.item(cat, id)
	if not it then return false, "item" end
	if not Loja.tem(d.loja, cat, id) then return false, "nao_tem" end
	if cat == "barcos" then
		local ok, mot = Loja.disponivel(cat, it, Ids)
		if not ok then return false, mot end
	end
	return true, it
end

--- Status efetivos da pesca do que está equipado:
--- { alcance, tensao, recolher, sorte (vara + molinete), isca = item?, vara = item, molinete = item }
function Loja.equipamento(lj)
	local e = (lj and lj.equip) or {}
	local vara = Loja.item("varas", e.vara) or Loja.inicial("varas")
	local mol = Loja.item("molinetes", e.molinete) or Loja.inicial("molinetes")
	local isca = (e.isca ~= "" and lj and (lj.iscas[e.isca] or 0) > 0) and Loja.item("iscas", e.isca) or nil
	return { alcance = vara.alcance, tensao = vara.tensao * mol.tensao, recolher = vara.recolher * mol.recolher,
		sorte = vara.sorte + mol.sorte, isca = isca, vara = vara, molinete = mol }
end

--- Modificadores do sorteio do peixe (Pesca.rolarPeixe) na região. -> { sorte, especies }
function Loja.modsPeixe(eq, regiao)
	local sorte, especies = eq.sorte or 0, nil
	local isca = eq.isca
	if isca then
		local vale = isca.regioes == nil or table.find(isca.regioes, regiao) ~= nil
		if vale then
			sorte += isca.sorte or 0
			especies = isca.especies
		end
	end
	return { sorte = sorte, especies = especies }
end

--- Parâmetros de física do barco (Config.BARCO com os status do catálogo). Casco e pontos de empuxo escalados.
local cacheParams = {}
function Loja.paramsBarco(id)
	local it = Loja.item("barcos", id) or Loja.inicial("barcos")
	if cacheParams[it.id] then return cacheParams[it.id] end
	local B = Config.BARCO
	local D = Loja.dadosBarco(it)
	local casco = D and D.caixa or it.casco or B.CASCO
	local sx, sz = casco.X / B.CASCO.X, casco.Z / B.CASCO.Z
	local pontos = {}
	local k = 1.3 - 0.6 * (it.estab or 0.5) -- estab 0,5 (jon14) = 1
	local P = { NOME = it.id, CASCO = casco, PONTOS = pontos, VMAX = it.vmax, ACEL = it.acel, GIRO_MAX = it.giro,
		INCLINACAO_MAX = B.INCLINACAO_MAX * k, ONDA_GANHO = B.ONDA_GANHO * k, ESCALA = Vector3.new(sx, casco.Y / B.CASCO.Y, sz),
		CALADO_ALVO = B.CALADO, PEGADA = { X = casco.X / 2, Z0 = -casco.Z / 2, Z1 = casco.Z / 2 } }
	if D then
		-- WILD-BARCOS: pontos de empuxo do info; o equilíbrio põe a média dos pontos CALADO abaixo da água, então o
		-- CALADO da física desconta a altura média dos pontos para a linha d'água ficar no calado do modelo.
		local soma = 0
		for i, p in ipairs(D.pontos) do
			pontos[i] = p
			soma = soma + p.Y
		end
		P.CALADO = D.calado - soma / #D.pontos
		P.CALADO_ALVO = D.calado
		P.DADOS = D
		-- pegada na vaga: largura total, popa = a esteira (motores para fora do casco), proa = o comprimento total
		local popa = math.max(casco.Z / 2, D.esteira.Z)
		P.PEGADA = { X = math.max(D.dims.X, D.boca, casco.X) / 2, Z0 = popa - D.comprimento, Z1 = popa }
		-- ponto em pé no convés (local ao centro do Casco): no meio entre o piloto e o banco mais longe dele no Z
		local longe = D.motorista
		for _, s in ipairs(D.passageiros) do
			if math.abs(s.Z - D.motorista.Z) > math.abs(longe.Z - D.motorista.Z) then longe = s end
		end
		P.CONVES = Vector3.new(0, casco.Y / 2 + Config.EXPERIENCIA.SAIDA.ACIMA_CONVES, (D.motorista.Z + longe.Z) / 2)
		P.RASTRO_ESCALA = D.boca / B.CASCO.X
	else
		for i, p in ipairs(B.PONTOS) do pontos[i] = Vector3.new(p.X * sx, p.Y, p.Z * sz) end
	end
	setmetatable(P, { __index = B })
	cacheParams[it.id] = P
	return P
end

--- Números do modelo do barco (Shared/BarcosDados, gerado) ou nil (jon14 e barcos sem info: Config.BARCO).
function Loja.dadosBarco(it) return it and it.modelo and Dados[it.modelo] or nil end

--- Lugares do barco (piloto + passageiros): os bancos do modelo; sem modelo, o número do catálogo.
function Loja.assentos(it)
	local D = Loja.dadosBarco(it)
	if D then return 1 + #D.passageiros end
	return it and it.assentos or 2
end

--- Barra do card (0..1) para o status k.
function Loja.barra(k, v) return math.clamp((v or 0) / (L.BARRAS[k] or 1), 0, 1) end

return Loja

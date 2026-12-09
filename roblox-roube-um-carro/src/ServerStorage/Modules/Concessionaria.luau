-- Concessionária e Área Secreta (design/brief.md §7; plan.md §2). Story: ROUBE-C.
-- Estoque fixo que roda a cada ROTACAO s (QTD carros Raro..Mítico, preço da fórmula). Área Secreta: os Secretos,
-- liberada por nível (SECRETA_NIVEL) ou conquista (SECRETA_CONQUISTA) ou durante "Carros Secretos".
-- "Concessionária Especial": + Míticos a preço fixo e 1 Edição Limitada por servidor.
-- Estoque publicado no atributo "Estoque" da área "concessionaria": "id:preco:area,..." (lido pela UI, etapa E).
-- Atributo do jogador "SecretaLiberada" (o cliente abre a porta só para ele).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local Economia = require(RS.Shared.Economia)
local CarCatalog = require(RS.Shared.CarCatalog)

local Concessionaria = {}
Concessionaria.AJUSTES = { ROTACAO = 600, QTD = 4, RARIDADES = { 3, 4, 5, 6 }, SECRETA_NIVEL = 15,
	SECRETA_CONQUISTA = "primeiro_lendario", LIMITADA_POR_SERVIDOR = 1 }

local ctx
local estoque, proxRot, eventoVisto = {}, 0, false
local limitadasVendidas = 0

function Concessionaria.iniciar(c) ctx = c end
function Concessionaria.estoque() return estoque end

function Concessionaria.liberadaSecreta(plr): boolean
	local d = ctx.dados.get(plr)
	if not d then return false end
	return ctx.progresso.nivel(plr) >= Concessionaria.AJUSTES.SECRETA_NIVEL or d.conquistas[Concessionaria.AJUSTES.SECRETA_CONQUISTA] == true
		or (ctx.eventos and ctx.eventos.atual() == "carros_secretos")
end

--- Monta o estoque de novo (rotação ou mudança de evento).
function Concessionaria.rodar(agora: number)
	local A = Concessionaria.AJUSTES
	estoque = {}
	local cand = {}
	for _, r in ipairs(A.RARIDADES) do
		for _, c in ipairs(CarCatalog.daRaridade[r]) do table.insert(cand, c) end
	end
	for _ = 1, math.min(A.QTD, #cand) do
		local c = table.remove(cand, ctx.rng:NextInteger(1, #cand))
		table.insert(estoque, { carroId = c.id, preco = Economia.preco(c), area = "concessionaria" })
	end
	for _, c in ipairs(CarCatalog.daRaridade[Config.R.secreto]) do
		table.insert(estoque, { carroId = c.id, preco = Economia.preco(c), area = "secreta" })
	end
	local ev = ctx.eventos and ctx.eventos.atual()
	if ev == "concessionaria_especial" then
		for _, c in ipairs(CarCatalog.daRaridade[Config.R.mitico]) do
			table.insert(estoque, { carroId = c.id, preco = Economia.preco(c), area = "concessionaria", especial = true })
		end
		if limitadasVendidas < A.LIMITADA_POR_SERVIDOR then
			local lim = CarCatalog.daRaridade[Config.R.limitada]
			local c = lim[ctx.rng:NextInteger(1, #lim)]
			table.insert(estoque, { carroId = c.id, preco = Economia.preco(c), area = "concessionaria", especial = true, limitada = true })
		end
	end
	local partes = {}
	for _, it in ipairs(estoque) do table.insert(partes, it.carroId .. ":" .. it.preco .. ":" .. it.area) end
	local area = ctx.mapa.areas.concessionaria
	if area then area:SetAttribute("Estoque", table.concat(partes, ",")) end
	proxRot = agora + A.ROTACAO
end

function Concessionaria.passo(agora: number)
	local ev = ctx.eventos and ctx.eventos.atual()
	if agora >= proxRot or ev ~= eventoVisto then
		eventoVisto = ev
		Concessionaria.rodar(agora)
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		local lib = Concessionaria.liberadaSecreta(plr)
		if plr:GetAttribute("SecretaLiberada") ~= lib then plr:SetAttribute("SecretaLiberada", lib) end
	end
end

--- Compra na concessionária (remoto ComprarConcessionaria). true, uid | false, motivo.
function Concessionaria.comprar(plr, carroId)
	local it
	for _, x in ipairs(estoque) do
		if x.carroId == carroId then it = x end
	end
	if not it then return false, "invalido" end
	local d = ctx.dados.get(plr)
	if not d then return false, "invalido" end
	if not ctx.anti.dentro(ctx.mapa.areas[it.area], ctx.anti.posicao(plr)) then return false, "longe" end
	if it.area == "secreta" and not Concessionaria.liberadaSecreta(plr) then return false, "invalido" end
	if it.limitada and limitadasVendidas >= Concessionaria.AJUSTES.LIMITADA_POR_SERVIDOR then return false, "vendido" end
	if d.dinheiro < it.preco then return false, "sem_dinheiro" end
	if not ctx.garagens.vagaLivre(plr) then return false, "garagem_cheia" end
	if it.limitada then limitadasVendidas = limitadasVendidas + 1 end -- trava antes de cobrar
	ctx.dados.gastar(plr, it.preco)
	local uid, mot = ctx.garagens.adicionarCarro(plr, carroId, nil, nil, "concessionaria")
	if not uid then
		ctx.dados.addDinheiro(plr, it.preco)
		if it.limitada then limitadasVendidas = limitadasVendidas - 1 end
		return false, mot
	end
	local def = CarCatalog.get(carroId)
	if it.limitada then Concessionaria.rodar(ctx.agora()) end
	ctx.progresso.aposCompra(plr, def, it.preco, "concessionaria")
	ctx.aviso(plr, "compra_ok", "sucesso", { def.nome })
	return true, uid
end

return Concessionaria

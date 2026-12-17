-- Renda das garagens (design/brief.md §4 "Renda total/s", "Cofre e coleta"). Story: ROUBE-C.
-- A cada COFRE_TICK s a renda cai no cofre da garagem; coleta automática a cada COLETA_AUTO s ou na hora no tapete
-- (ou remoto Coletar). Fora do jogo: Economia.offline, entregue ao entrar. Carro sendo roubado não rende.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economia = require(RS.Shared.Economia)
local CarCatalog = require(RS.Shared.CarCatalog)
local Formato = require(RS.Shared.Formato)

local E = Config.ECONOMIA
local Renda = {}

local ctx
local cofre, proxTick, proxAuto = {}, {}, {}

function Renda.iniciar(c) ctx = c end

--- Renda/s atual do jogador (fórmula completa, arredondada para baixo).
function Renda.porSeg(plr): number
	local d = ctx.dados.get(plr)
	if not d then return 0 end
	local defs = {}
	for uid, c in pairs(d.carros) do
		local reg = ctx.garagens.carro(uid)
		if not (reg and reg.model:GetAttribute("SendoRoubado")) then table.insert(defs, CarCatalog.get(c.id)) end
	end
	return Economia.rendaTotal({
		carros = defs, bonusRenda = d.upgrades.bonusRenda, nivel = ctx.progresso.nivel(plr),
		multEvento = Economia.multRendaEvento(ctx.eventos and ctx.eventos.atual()),
		multRobux = ctx.robux and ctx.robux.multRenda(plr) or 1,
	})
end

function Renda.cofre(plr): number return cofre[plr] or 0 end

--- Entrada: zera o cofre, entrega a renda offline.
function Renda.entrar(plr, agora: number)
	cofre[plr], proxTick[plr], proxAuto[plr] = 0, agora + E.COFRE_TICK, agora + E.COLETA_AUTO
	local d = ctx.dados.get(plr)
	if d and (d.ultimaSaida or 0) > 0 then
		local v = Economia.offline(Renda.porSeg(plr), os.time() - d.ultimaSaida)
		if v > 0 then
			ctx.dados.addDinheiro(plr, v)
			ctx.aviso(plr, "offline", "sucesso", { Formato.dinheiro(v) })
		end
	end
end

--- Coleta o cofre para o dinheiro. Devolve o valor.
function Renda.coletar(plr): number
	local d = ctx.dados.get(plr)
	local v = math.floor(cofre[plr] or 0)
	if not d or v <= 0 then return 0 end
	cofre[plr] = 0
	ctx.dados.addDinheiro(plr, v)
	d.stats.rendaAcumulada += v
	if d.stats.rendaAcumulada >= 1000000 then ctx.progresso.conquista(plr, "um_milhao") end
	local h = ctx.garagens.de(plr)
	ctx.enviar(plr, "Coleta", { valor = v, garagem = h and h.indice })
	return v
end

function Renda.passo(agora: number)
	for plr in pairs(cofre) do
		local n = 0
		while agora >= proxTick[plr] and n < 10 do
			cofre[plr] += Renda.porSeg(plr)
			proxTick[plr] += E.COFRE_TICK
			n += 1
		end
		if agora >= proxTick[plr] then proxTick[plr] = agora + E.COFRE_TICK end
		if agora >= proxAuto[plr] then
			Renda.coletar(plr)
			proxAuto[plr] = agora + E.COLETA_AUTO
		end
		local h = ctx.garagens.de(plr)
		if h and n > 0 then
			h.dinheiroGui.Text = Formato.dinheiro(math.floor(cofre[plr])) .. "  (+" .. Formato.dinheiro(Renda.porSeg(plr)) .. "/s)"
			ctx.sujo(plr)
		end
	end
end

--- Saída: coleta o cofre (nada se perde) e esquece o jogador.
function Renda.sair(plr)
	Renda.coletar(plr)
	cofre[plr], proxTick[plr], proxAuto[plr] = nil, nil, nil
end

return Renda

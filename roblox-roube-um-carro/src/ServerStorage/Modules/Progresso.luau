-- XP, níveis, conquistas, histórico de compras e leaderstats (design/brief.md §8). Story: ROUBE-C.
-- Contas em Shared/Economia (xpDe, nivelDeXP); números em Config.XP e Config.CONQUISTAS.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economia = require(RS.Shared.Economia)
local CarCatalog = require(RS.Shared.CarCatalog)
local Ids = require(RS.Shared.Ids)

local Progresso = {}

local ctx
local minuto = {} -- [plr] = s acumulados para o XP por minuto
local PRIMEIRO = { [4] = "primeiro_epico", [5] = "primeiro_lendario", [6] = "primeiro_mitico", [7] = "primeiro_secreto" }

function Progresso.iniciar(c) ctx = c end

function Progresso.nivel(plr): number
	local d = ctx.dados.get(plr)
	return d and Economia.nivelDeXP(d.xp) or 1
end

--- Soma XP; ao subir de nível, Aviso "nivel".
function Progresso.xp(plr, n: number)
	local d = ctx.dados.get(plr)
	if not d or n <= 0 then return end
	local antes = Economia.nivelDeXP(d.xp)
	d.xp += n
	local depois = Economia.nivelDeXP(d.xp)
	if depois > antes then ctx.aviso(plr, "nivel", "sucesso", { depois }) end
	ctx.sujo(plr)
end

--- Dá a conquista (uma vez). Insígnia do mesmo nome em Ids.insignias, se houver id. Devolve true se era nova.
function Progresso.conquista(plr, id: string): boolean
	local d = ctx.dados.get(plr)
	if not d or not table.find(Config.CONQUISTAS, id) and id ~= "chuva_de_grana" then return false end
	if d.conquistas[id] then return false end
	d.conquistas[id] = true
	ctx.enviar(plr, "Conquista", { id = id, xp = 0 })
	Progresso.insignia(plr, id)
	ctx.sujo(plr)
	return true
end

--- Insígnia do Roblox (id em Ids.insignias; 0 = não existe ainda).
function Progresso.insignia(plr, nome: string)
	local id = Ids.insignias[nome]
	if id and id ~= 0 then
		ctx.rodar(function() pcall(function() game:GetService("BadgeService"):AwardBadge(plr.UserId, id) end) end)
	end
end

--- Depois de qualquer compra de carro: histórico, stats, XP e conquistas.
function Progresso.aposCompra(plr, def, preco: number, origem: string)
	local d = ctx.dados.get(plr)
	if not d then return end
	ctx.dados.registrarCompra(plr, def.id, preco, origem)
	d.stats.compras += 1
	d.stats.carrosVistos[def.id] = true
	Progresso.xp(plr, Economia.xpDe("compra", def.raridade))
	Progresso.conquista(plr, "primeira_compra")
	Progresso.marcarCarro(plr, def)
end

--- Conquistas de ter um carro (compra, roubo, prêmio).
function Progresso.marcarCarro(plr, def)
	local d = ctx.dados.get(plr)
	d.stats.carrosVistos[def.id] = true
	if PRIMEIRO[def.raridade] then Progresso.conquista(plr, PRIMEIRO[def.raridade]) end
	if def.raridade == Config.R.limitada then Progresso.conquista(plr, "carro_de_evento") end
	local todos = true
	for _, c in ipairs(CarCatalog.daRaridade[1]) do
		if not d.stats.carrosVistos[c.id] then todos = false end
	end
	if todos then Progresso.conquista(plr, "todos_comuns") end
end

function Progresso.aposRoubo(plr, def)
	local d = ctx.dados.get(plr)
	if not d then return end
	d.stats.roubos += 1
	Progresso.xp(plr, Economia.xpDe("roubo", def.raridade))
	Progresso.conquista(plr, "primeiro_roubo")
	if d.stats.roubos >= 10 then Progresso.conquista(plr, "dez_roubos") end
	Progresso.marcarCarro(plr, def)
	Progresso.leaderstats(plr)
end

function Progresso.aposDefesa(plr)
	local d = ctx.dados.get(plr)
	if not d then return end
	d.stats.defesas += 1
	Progresso.xp(plr, Economia.xpDe("impedir"))
	if d.stats.defesas >= 10 then Progresso.conquista(plr, "dez_defesas") end
end

--- leaderstats: "Renda/s", "Dinheiro" e "Roubos" (ranking da lista de jogadores e abas do Ranking da UI).
function Progresso.leaderstats(plr)
	local d = ctx.dados.get(plr)
	if not d then return end
	local ls = plr:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		for _, n in ipairs({ "Renda/s", "Dinheiro", "Roubos" }) do
			local v = Instance.new("IntValue")
			v.Name = n
			v.Parent = ls
		end
		ls.Parent = plr
	end
	ls["Renda/s"].Value = ctx.renda and ctx.renda.porSeg(plr) or 0
	ls.Roubos.Value = d.stats.roubos
	ls.Dinheiro.Value = math.floor(d.dinheiro)
end

--- Só o "Dinheiro" (muda a toda hora: compra, coleta, roubo); chamado a cada passo, escreve só quando mudou.
local function dinheiroLeaderstat(plr, d)
	local ls = plr:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Dinheiro")
	local n = math.floor(d.dinheiro)
	if v and v.Value ~= n then v.Value = n end
end

function Progresso.entrar(plr) minuto[plr] = 0 Progresso.leaderstats(plr) end
function Progresso.sair(plr) minuto[plr] = nil end

--- Tempo de jogo (proteção de novato, conta nova) e XP por minuto.
function Progresso.passo(dt: number)
	for plr, acc in pairs(minuto) do
		local d = ctx.dados.get(plr)
		if d then
			dinheiroLeaderstat(plr, d)
			d.tempoJogo += dt
			acc += dt
			if acc >= 60 then
				acc -= 60
				Progresso.xp(plr, Economia.xpDe("minuto"))
				Progresso.leaderstats(plr)
			end
			minuto[plr] = acc
		end
	end
end

return Progresso

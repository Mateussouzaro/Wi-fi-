-- Anti-abuso do servidor (design/brief.md §5 "Anti-abuso"; plan.md §6: ≤ 10 remotos/s por jogador). Story: ROUBE-C.
-- Todo remoto passa por envolverFuncao/envolverEvento: limite por jogador (janela de 1 s), tipos do contrato
-- (Remotes.validar: tipo errado, NaN/inf, argumento a mais = recusa) e pcall (erro no handler não derruba nada).
-- Distância: perto() confere a posição do personagem no servidor (prompt de longe / teleporte = recusa).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Remotes = require(RS.Shared.Remotes)

local AntiAbuso = {}

--- Folga (studs) somada às distâncias máximas (latência do personagem).
AntiAbuso.AJUSTES = { FOLGA_DISTANCIA = 6 }
--- v2 (G3): intervalo mínimo (s) entre chamadas do MESMO remoto por jogador (além do limite geral de 10/s).
AntiAbuso.RECARGA = { Barraca = 0.15, Fusao = 0.8, Colecao = 0.5 }

local ctx
local janela = {} -- [plr] = { t0, n }
local ultima = {} -- [plr] = { [nome] = t }
AntiAbuso.recusados = 0

function AntiAbuso.iniciar(c) ctx = c end

--- Conta um remoto; false se passou de REMOTOS_POR_SEGUNDO nesta janela de 1 s.
function AntiAbuso.permitir(plr): boolean
	local agora = ctx.agora()
	local j = janela[plr]
	if not j or agora - j.t0 >= 1 then
		j = { t0 = agora, n = 0 }
		janela[plr] = j
	end
	j.n += 1
	if j.n > Config.ANTIABUSO.REMOTOS_POR_SEGUNDO then
		AntiAbuso.recusados += 1
		return false
	end
	return true
end

--- Posição do HumanoidRootPart (ou nil sem personagem).
function AntiAbuso.posicao(plr): Vector3?
	local ch = plr and plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	return hrp and hrp.Position
end

--- O jogador está a ≤ max (+ folga) studs de pos? Devolve ok, distância.
function AntiAbuso.perto(plr, pos: Vector3, max: number): (boolean, number)
	local p = AntiAbuso.posicao(plr)
	if not p then return false, math.huge end
	local d = (p - pos).Magnitude
	return d <= max + AntiAbuso.AJUSTES.FOLGA_DISTANCIA, d
end

--- pos dentro da caixa (part) — áreas do mapa.
function AntiAbuso.dentro(part, pos: Vector3?): boolean
	if not part or not pos then return false end
	local rel = part.CFrame:PointToObjectSpace(pos)
	local s = part.Size
	return math.abs(rel.X) <= s.X / 2 and math.abs(rel.Y) <= s.Y / 2 and math.abs(rel.Z) <= s.Z / 2
end

--- Handler de RemoteFunction protegido. fn(plr, ...) -> ok, dado.
function AntiAbuso.envolverFuncao(nome: string, fn)
	return function(plr, ...)
		if not AntiAbuso.permitir(plr) then return false, "recarga" end
		local rec = AntiAbuso.RECARGA[nome]
		if rec then
			local u = ultima[plr] or {}
			ultima[plr] = u
			local agora = ctx.agora()
			if u[nome] and agora - u[nome] < rec then AntiAbuso.recusados = AntiAbuso.recusados + 1 return false, "recarga" end
			u[nome] = agora
		end
		if not Remotes.validar(nome, ...) then AntiAbuso.recusados = AntiAbuso.recusados + 1 return false, "invalido" end
		local ok, a, b = pcall(fn, plr, ...)
		if not ok then warn("[AntiAbuso]", nome, a) return false, "invalido" end
		return a, b
	end
end

--- Handler de RemoteEvent protegido.
function AntiAbuso.envolverEvento(nome: string, fn)
	return function(plr, ...)
		if not AntiAbuso.permitir(plr) then return end
		if not Remotes.validar(nome, ...) then AntiAbuso.recusados = AntiAbuso.recusados + 1 return end
		local ok, e = pcall(fn, plr, ...)
		if not ok then warn("[AntiAbuso]", nome, e) end
	end
end

function AntiAbuso.sair(plr) janela[plr] = nil ultima[plr] = nil end

return AntiAbuso

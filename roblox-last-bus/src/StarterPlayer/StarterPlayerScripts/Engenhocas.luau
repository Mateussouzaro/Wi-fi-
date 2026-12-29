-- Engenhocas: o que se mexe com o vento ou na mão de quem trabalha (Story: LASTBUS-ROCA): catavento, sino da capela, espantalho, manivela e balde
-- do poço, manivela do tambor, registro da torre, galinhas ciscando. Só aparência: cada aparelho mexe o que está perto dele, o servidor nem sabe.
local E = {}
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Kit = require(Shared:WaitForChild("KitDados"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local Pecas = require(script.Parent:WaitForChild("Pecas"))
local Som = require(script.Parent:WaitForChild("Som"))
local V3, sin, abs, pi, clamp = Vector3.new, math.sin, math.abs, math.pi, math.clamp

-- parte = começo do nome das malhas; no = ponto do kit por onde ela gira; em = eixo do giro na peça
-- vento = { rad/s com brisa, com vendaval }; balanca = { rad com brisa, com vendaval, ritmo }; trabalho = rad/s enquanto alguém usa;
-- desce = studs que o balde desce e volta durante o uso (corda = malha que estica junto); cisca = bica o chão de vez em quando
E.TIPOS = {
	catavento = { { parte = "Gira", no = "Eixo", em = "Z", vento = { 0.8, 14 } } },
	capela50 = { { parte = "Gira", no = "Eixo", em = "Z", balanca = { 0.02, 0.7, 2.4 }, som = "sino_igreja" } },
	espantalho = { { parte = "Balanca", no = "Eixo", em = "Z", balanca = { 0.015, 0.2, 3.3 } } },
	poco = { { parte = "Manivela", no = "Eixo", em = "X", trabalho = 7, vaivem = true }, { parte = "Balde", desce = 2.6, corda = "Balde__linho" } },
	tambor_manual = { { parte = "Manivela", no = "Eixo", em = "Z", trabalho = 8 } },
	torre_agua = { { parte = "Registro", no = "Registro", em = "Z", trabalho = 3 } },
	galinha_a = { { parte = "Fixo", cisca = true } },
	galinha_b = { { parte = "Fixo", cisca = true } },
}
E.ALCANCE = { 160, 300, 460 } -- studs em que ainda se vê mexer, por qualidade
E.VENTO_SINO = 0.32 -- a partir deste vento o sino toca sozinho
local PERTO = 11 -- quem trabalha está a menos disto do ponto de uso
local ANCA = V3(0, 0.85, 0) -- por onde a galinha se curva

local vivos, lista, volta = {}, {}, 1
local partes, quadros = {}, {}
E._vivos = vivos

local function preparar(i, regras)
	local v = { i = i, regras = {}, filhos = #i.m:GetChildren() }
	local pivo = i.m:GetPivot()
	local pontos = Kit[i.chave] and Kit[i.chave].p or {}
	local uso = pontos.Uso and pontos.Uso[1]
	v.uso = uso and V3(uso[1], uso[2], uso[3])
	for _, r in ipairs(regras) do
		local q = r.no and pontos[r.no] and pontos[r.no][1]
		local t = { r = r, no = q and V3(q[1], q[2], q[3]) or ANCA, ang = 0, fase = i.azar * 6.28, l = {} }
		for _, p in ipairs(Pecas.partes(i.m, r.parte)) do
			local rel = pivo:ToObjectSpace(p.CFrame)
			table.insert(t.l, { p = p, rel = rel, tam = p.Size, corda = r.corda ~= nil and string.sub(p.Name, 1, #r.corda) == r.corda })
		end
		if #t.l > 0 then table.insert(v.regras, t) end
	end
	return v
end

local function calar(v)
	if v.som then
		Som.parar(v.som, 1.5)
		v.som = nil
	end
end

--- Volta para a pose de fábrica: a peça saiu de perto, ganhou malhas do streaming ou a partida recomeçou.
local function guardar(v)
	if not v.i.m.Parent or v.i.foi then return end
	local pivo = v.i.m:GetPivot()
	for _, t in ipairs(v.regras) do
		for _, q in ipairs(t.l) do
			if q.corda then q.p.Size = q.tam end
			q.p.CFrame = pivo * q.rel
		end
	end
end

-- duas vezes por segundo: o que está perto da câmera entra na lista; o que o tornado derrubou sai
local function reler()
	local cam, alcance = workspace.CurrentCamera.CFrame.Position, E.ALCANCE[N.qualidade()] or E.ALCANCE[2]
	local fica = {}
	for _, i in ipairs(Pecas.lista) do
		local regras = E.TIPOS[i.chave]
		if regras and not i.foi and i.m.Parent and (i.base.Position - cam).Magnitude < alcance then
			local v = vivos[i.m]
			if not v then
				v = preparar(i, regras)
			elseif v.filhos ~= #i.m:GetChildren() then
				local som = v.som
				guardar(v)
				v = preparar(i, regras)
				v.som = som
			end
			vivos[i.m] = v
			fica[i.m] = true
		end
	end
	lista = {}
	for m, v in pairs(vivos) do
		if fica[m] then
			table.insert(lista, v)
		else
			calar(v)
			guardar(v)
			vivos[m] = nil
		end
	end
end

-- quem está trabalhando agora: { onde, quanto do trabalho já foi (0 a 1) }
local comecou, mexendo = {}, {}
local function trabalhando()
	mexendo = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local f = plr:GetAttribute("Fazendo")
		local c = comecou[plr]
		if f and (not c or c.f ~= f) then
			c = { f = f, em = os.clock() }
			comecou[plr] = c
		elseif not f then
			comecou[plr] = nil
		end
		if f == "manivela" or f == "registro" then
			local _, hrp = N.corpo(plr)
			if hrp then table.insert(mexendo, { onde = hrp.Position, quanto = clamp((os.clock() - c.em) / math.max(0.1, plr:GetAttribute("FazTempo") or 1), 0, 1) }) end
		end
	end
	for plr in pairs(comecou) do if not plr.Parent then comecou[plr] = nil end end
end

local function noEixo(em, ang)
	return CFrame.Angles(em == "X" and ang or 0, em == "Y" and ang or 0, em == "Z" and ang or 0)
end

--- Todo quadro: mexe o que está perto.
function E.passo(dt)
	volta = volta + dt
	if volta >= 0.5 then
		volta = 0
		reler()
	end
	if #lista == 0 then return end
	trabalhando()
	local vento, agora, n = N.T.ativa and N.T.vento or 0, os.clock(), 0
	for _, v in ipairs(lista) do
		if v.i.m.Parent and not v.i.foi then
			local pivo = v.i.m:GetPivot()
			local mao
			if v.uso then
				local uso = pivo * v.uso
				for _, w in ipairs(mexendo) do
					if (V3(w.onde.X, uso.Y, w.onde.Z) - uso).Magnitude < PERTO then mao = w end
				end
			end
			for _, t in ipairs(v.regras) do
				local r, giro, desce = t.r, nil, 0
				if r.vento then
					t.ang = (t.ang + dt * (r.vento[1] + (r.vento[2] - r.vento[1]) * vento)) % (2 * pi)
					giro = noEixo(r.em, t.ang)
				elseif r.balanca then
					t.fase = t.fase + dt * r.balanca[3] * (0.7 + 0.5 * vento)
					giro = noEixo(r.em, (r.balanca[1] + (r.balanca[2] - r.balanca[1]) * vento) * sin(t.fase))
				elseif r.trabalho then
					if mao then t.ang = t.ang + dt * r.trabalho * (r.vaivem and mao.quanto > 0.45 and -1 or 1) end
					giro = noEixo(r.em, t.ang)
				elseif r.desce then
					local k = mao and mao.quanto or 0
					desce = r.desce * (k < 0.45 and sin(k / 0.45 * pi / 2) or 1 - sin((k - 0.45) / 0.55 * pi / 2))
				elseif r.cisca then
					local c = agora + v.i.azar * 60
					local ciclo, qual = c % 5, math.floor(c / 5)
					local vira = 0.9 * sin(qual * 2.4 + v.i.azar * 9)
					giro = CFrame.Angles(0, vira, 0) * CFrame.Angles(ciclo > 1 and ciclo < 3 and -0.75 * abs(sin((ciclo - 1) * pi * 1.5)) or 0, 0, 0)
				end
				local antes = giro and pivo * CFrame.new(t.no) * giro * CFrame.new(-t.no)
				for _, q in ipairs(t.l) do
					n = n + 1
					partes[n] = q.p
					if antes then quadros[n] = antes * q.rel elseif q.corda then -- a corda estica: a ponta de cima fica no sarilho
						q.p.Size = V3(q.tam.X, q.tam.Y + desce, q.tam.Z)
						quadros[n] = pivo * CFrame.new(0, -desce / 2, 0) * q.rel
					else
						quadros[n] = pivo * CFrame.new(0, -desce, 0) * q.rel
					end
				end
				if r.som then
					if vento > E.VENTO_SINO and not v.som then
						v.som = Som.tocar(r.som, { pos = pivo * t.no, entra = 1.5, leve = true })
					elseif vento < E.VENTO_SINO * 0.7 then
						calar(v)
					end
				end
			end
		end
	end
	for k = n + 1, #partes do partes[k], quadros[k] = nil, nil end
	if n > 0 then workspace:BulkMoveTo(partes, quadros, Enum.BulkMoveMode.FireCFrameChanged) end
end

function E.zerar()
	for m, v in pairs(vivos) do
		calar(v)
		guardar(v)
		vivos[m] = nil
	end
	lista, comecou, volta = {}, {}, 1
end

return E

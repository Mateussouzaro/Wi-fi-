-- Portoes: os portões de aço dos túneis (Story: LASTBUS-VIAGEM). O do abrigo final acaba a viagem; o do túnel do km 10 só segura O Devorador por
-- um tempo. O servidor guarda o estado na pasta "Portao" (atributos Estado, Ini, Lugar) e cada aparelho anima as folhas.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Dados = require(Shared.OnibusDados)
local Rota = require(Shared.Rota)
local Interacoes = require(script.Parent.Interacoes)
local Kit = require(script.Parent.Kit)
local Onibus = require(script.Parent.Onibus)
local Relogio = require(script.Parent.Relogio)
local X = {}

--- Monta as folhas abertas e a alavanca de `lugar` ("abrigo", "tunel10"...). o = { sub, faz(g) }
--- -> g = { lugar, pasta, estado = "aberto" | "fechando" | "fechado", alavanca, x }
function X.monta(lugar, pai, o)
	local q = Rota.pontos(lugar .. ".Portao1")[1]
	local base = CFrame.new(q[1], q[2], q[3]) * CFrame.Angles(0, math.rad(q[4]), 0)
	local pasta = Instance.new("Folder")
	pasta.Name = "Portao"
	pasta:SetAttribute("Lugar", lugar)
	pasta:SetAttribute("Estado", "aberto")
	pasta:SetAttribute("Ini", 0)
	pasta.Parent = pai
	local g = { lugar = lugar, pasta = pasta, estado = "aberto", folhas = {}, x = q[1] }
	local function folha(sinal, abre)
		return base * CFrame.new(sinal * abre, 0, 0) * CFrame.Angles(0, sinal < 0 and math.pi or 0, 0)
	end
	for i, sinal in ipairs({ 1, -1 }) do
		local m = Kit.poe("abrigo_porta", folha(sinal, 27.2), pasta)
		if m then
			m.Name = "Folha" .. i
			m:SetAttribute("Fechada", folha(sinal, 0))
			g.folhas[i] = { m = m, abre = folha(sinal, 27.2), fecha = folha(sinal, 0) }
		end
	end
	-- a alavanca fica do lado de dentro (local -Z entra no túnel)
	local a = Kit.poe("alavanca_portao", base * CFrame.new(23.5, 0, -9) * CFrame.Angles(0, math.rad(90), 0), pasta)
	local alvo = Instance.new("Part")
	alvo.Name = "Alavanca"
	alvo.Anchored, alvo.CanCollide, alvo.CanQuery, alvo.CanTouch, alvo.Transparency = true, false, false, false, 1
	alvo.Size = Vector3.new(1, 1, 1)
	alvo.CFrame = base * CFrame.new(22.4, 4, -9)
	alvo.Parent = a or pasta
	g.alavanca = Interacoes.registra(alvo, { texto = "FECHAR O PORTÃO", sub = o.sub, tempo = 2, tarefa = "portao", icone = "forca", raio = 11, lugar = "fora", prioridade = 5,
		pode = function() return X.dentro(g), "O ÔNIBUS PRECISA ENTRAR INTEIRO" end,
		faz = function(plr) o.faz(g, plr) end })
	return g
end

--- O ônibus inteiro já passou deste portão?
function X.dentro(g) return Onibus.posicao().X - Dados.CASCO[3] / 2 > g.x + 1.5 end

local function poe(g, estado)
	g.estado = estado
	g.pasta:SetAttribute("Estado", estado)
end

--- Fecha devagar; `depois` roda com as folhas encostadas. -> false se já não estava aberto
function X.fecha(g, depois)
	if g.estado ~= "aberto" then return false end
	g.pasta:SetAttribute("Ini", Relogio.servidor())
	poe(g, "fechando")
	Interacoes.ativa(g.alavanca, false)
	Relogio.depois(Config.PARTIDA.PORTAO_SEGUNDOS, function()
		if not g.pasta.Parent then return end
		for _, f in ipairs(g.folhas) do if f.m.Parent then f.m:PivotTo(f.fecha) end end
		poe(g, "fechado")
		if depois then depois() end
	end)
	return true
end

--- O vento venceu: as folhas voltam escancaradas e a alavanca não serve mais.
function X.arromba(g)
	if g.estado ~= "fechado" or not g.pasta.Parent then return false end
	for _, f in ipairs(g.folhas) do if f.m.Parent then f.m:PivotTo(f.abre) end end
	poe(g, "arrombado")
	return true
end

return X

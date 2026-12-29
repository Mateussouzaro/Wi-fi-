-- Neon arco-íris (passe neon_arcoiris, Pecas neon:arcoiris): troca a cor do neon dos carros marcados com o atributo
-- "Arcoiris" (PecasCarro.neon). Só os carros no alcance dos efeitos (EfeitosCarro.orcamento(nivel).alcance, da
-- câmera), PecasCarro.hzArcoiris trocas por segundo (10; 4 no nível de gráficos "baixo", atributo "Graficos" do
-- LocalPlayer). Barato: os carros vêm de ChildAdded/ChildRemoved da pasta Cars e as peças de cada um ficam guardadas
-- (refeitas só quando o carro ganha peças); nada é criado a cada quadro.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PecasCarro = require(Shared:WaitForChild("PecasCarro"))
local E = require(Shared:WaitForChild("EfeitosCarro"))

local player = Players.LocalPlayer
local carros = Workspace:WaitForChild("Cars")

local ATRIBUTO = "Arcoiris"

-- carro -> conexão do DescendantAdded (também a lista de carros vistos)
local vistos: { [Model]: RBXScriptConnection } = {}
-- carro -> peças do neon guardadas; sujo[carro] = refazer a lista antes de pintar
local partes: { [Model]: { Instance } } = {}
local sujo: { [Model]: boolean } = {}

local hz, alcance = 10, 0
local agora, acumulado = 0, 0
local contagem = { atualizacoes = 0, pintados = 0 }

local function lerNivel()
	local nivel = player:GetAttribute("Graficos")
	hz = PecasCarro.hzArcoiris(nivel)
	alcance = E.orcamento(nivel).alcance
end
player:GetAttributeChangedSignal("Graficos"):Connect(lerNivel)
lerNivel()

local function entrou(m: Instance)
	if m:IsA("Model") and not vistos[m] then
		local modelo = m :: Model
		sujo[modelo] = true
		vistos[modelo] = modelo.DescendantAdded:Connect(function()
			sujo[modelo] = true
		end)
	end
end
local function saiu(m: Instance)
	local c = vistos[m :: Model]
	if c then
		c:Disconnect()
	end
	vistos[m :: Model], partes[m :: Model], sujo[m :: Model] = nil, nil, nil
end
carros.ChildAdded:Connect(entrou)
carros.ChildRemoved:Connect(saiu)
for _, m in carros:GetChildren() do
	entrou(m)
end

local function atualizar()
	contagem.atualizacoes += 1
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local cor: Color3? = nil
	for m in vistos do
		local base = m.PrimaryPart
		if base and m:GetAttribute(ATRIBUTO) == true and (base.Position - camPos).Magnitude <= alcance then
			if sujo[m] or not partes[m] then
				partes[m] = PecasCarro.partesNeon(m)
				sujo[m] = nil
			end
			cor = cor or PecasCarro.corArcoiris(agora)
			PecasCarro.pintarNeon(partes[m], cor :: Color3)
			contagem.pintados += 1
		end
	end
end

local function passo(dt: number)
	agora += dt
	acumulado += dt
	if acumulado + 1e-9 >= 1 / hz then
		acumulado = 0
		atualizar()
	end
end
RunService.Heartbeat:Connect(passo)

-- Ganchos só para os testes (tests/test_robux.lua marca o script com o atributo "Teste").
if script:GetAttribute("Teste") == true then
	shared.NeonTeste = {
		passo = passo,
		estado = function()
			return { hz = hz, alcance = alcance, contagem = contagem, vistos = vistos }
		end,
	}
end

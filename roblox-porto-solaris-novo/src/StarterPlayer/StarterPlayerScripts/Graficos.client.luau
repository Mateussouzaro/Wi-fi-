-- Nível de gráficos deste cliente (Shared/Graficos): lê a opção do save (prefs.graficos, no DataSync) e o aparelho
-- (toque, controle, TV, tamanho da tela, qualidade do Roblox), põe o nível no atributo "Graficos" do LocalPlayer
-- (EfeitosCarro.client e Exposicao.client seguem esse atributo) e ajusta a luz do mapa: Bloom, nuvens e a
-- densidade da Atmosphere. Só liga/desliga e muda propriedades (nada é destruído); "alto" devolve os originais.
-- Resolve de novo quando chega um snapshot, quando a tela muda de tamanho, quando um controle é ligado ou
-- desligado e quando a qualidade do Roblox muda (relida a cada Graficos.AUTO.RELER s).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Graficos = require(Shared:WaitForChild("Graficos"))

local player = Players.LocalPlayer
local opcao = Graficos.PADRAO
local nivel: string? = nil
local originais: { [Instance]: any } = {} -- valores do mapa na primeira vez que cada objeto foi visto

local function qualidadeSalva(): number
	local ok, valor = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	return Graficos.nivelQualidade(ok and valor or 0)
end

local function info()
	local cam = Workspace.CurrentCamera
	local vs = cam and cam.ViewportSize
	local okTv, tv = pcall(function()
		return GuiService:IsTenFootInterface()
	end)
	return {
		touch = UserInputService.TouchEnabled == true,
		gamepad = UserInputService.GamepadEnabled == true,
		tenFoot = okTv and tv == true,
		telaMenor = vs and math.min(vs.X, vs.Y) or 0,
		qualidadeSalva = qualidadeSalva(),
	}
end

-- ===================================================================================== luz

local function guardar(obj: Instance)
	if originais[obj] then
		return
	end
	if obj:IsA("BloomEffect") then
		originais[obj] = { bloom = { Enabled = obj.Enabled, Size = obj.Size, Intensity = obj.Intensity } }
	elseif obj:IsA("Atmosphere") then
		originais[obj] = { atmosfera = { Density = obj.Density } }
	elseif obj:IsA("Clouds") then
		originais[obj] = { nuvens = { Enabled = obj.Enabled } }
	end
end

local function aplicarLuz()
	if not nivel then
		return
	end
	for obj, orig in originais do
		if obj.Parent then
			local v = Graficos.valoresLuz(nivel, orig)
			local alvo = v.bloom or v.atmosfera or v.nuvens
			local o: any = obj
			for prop, valor in alvo do
				if o[prop] ~= valor then
					o[prop] = valor
				end
			end
		end
	end
end

local function novoObjeto(obj: Instance)
	guardar(obj)
	if originais[obj] then
		aplicarLuz()
	end
end

for _, obj in Lighting:GetChildren() do
	guardar(obj)
end
Lighting.ChildAdded:Connect(novoObjeto)
local terreno = Workspace:FindFirstChildOfClass("Terrain")
if terreno then
	for _, obj in terreno:GetChildren() do
		guardar(obj)
	end
	terreno.ChildAdded:Connect(novoObjeto)
end

-- ===================================================================================== nível

local function resolver()
	local novo = Graficos.resolver(opcao, info())
	if novo ~= nivel then
		nivel = novo
		player:SetAttribute(Graficos.ATRIBUTO, novo)
		aplicarLuz()
	end
end

local function lerPrefs(snap: any)
	if type(snap) == "table" and type(snap.prefs) == "table" then
		local nova = Graficos.opcao(snap.prefs)
		if nova ~= opcao then
			opcao = nova
			resolver()
		end
	end
end

local conexaoTela = nil
local function seguirCamera()
	if conexaoTela then
		conexaoTela:Disconnect()
		conexaoTela = nil
	end
	local cam = Workspace.CurrentCamera
	if cam then
		conexaoTela = cam:GetPropertyChangedSignal("ViewportSize"):Connect(resolver)
	end
	resolver()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(seguirCamera)
seguirCamera()

UserInputService.GamepadConnected:Connect(resolver)
UserInputService.GamepadDisconnected:Connect(resolver)

local dataSync = ReplicatedStorage:WaitForChild("DataSync") :: RemoteEvent
dataSync.OnClientEvent:Connect(lerPrefs)
task.spawn(function()
	local getData = ReplicatedStorage:WaitForChild("GetData") :: RemoteFunction
	local ok, snap = pcall(function()
		return getData:InvokeServer()
	end)
	if ok then
		lerPrefs(snap)
	end
end)

local qualidadeAntes = qualidadeSalva()
local proxReler = 0
local relogio = 0
RunService.Heartbeat:Connect(function(dt: number)
	relogio += dt
	if relogio < proxReler then
		return
	end
	proxReler = relogio + Graficos.AUTO.RELER
	local q = qualidadeSalva()
	if q ~= qualidadeAntes then
		qualidadeAntes = q
		resolver()
	end
end)

-- Ganchos só para os testes (tests/test_graficos.lua marca o script com o atributo "Teste").
if script:GetAttribute("Teste") == true then
	shared.GraficosTeste = {
		lerPrefs = lerPrefs,
		resolver = resolver,
		estado = function()
			return { opcao = opcao, nivel = nivel, originais = originais }
		end,
	}
end

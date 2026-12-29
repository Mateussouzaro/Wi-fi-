-- Nível de gráficos: Shared/Graficos (regra do automático, perfis, luz, giro da exposição), o Graficos.client num
-- cliente simulado (atributo "Graficos", luz do mapa, prefs do save, tamanho da tela) e o Exposicao.client
-- (Heartbeat, só perto e na tela, 15 Hz no baixo com a mesma velocidade).
-- node tests/run_t.js tests/test_graficos.lua   (depois de: python3 tests/luau2lua.py src tests/_lua)
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local shared_ = Instance.new("Folder")
shared_.Name = "Shared"
shared_.Parent = rs
MODULE(shared_, "Graficos", L .. "ReplicatedStorage/Shared/Graficos.lua")

local fails, checks = 0, 0
local function check(cond, msg)
	checks = checks + 1
	if not cond then
		fails = fails + 1
		print("FAIL", msg)
	end
end
local function near(a, b, eps)
	return math.abs(a - b) <= (eps or 1e-6)
end

local G = require(shared_.Graficos)

-- =====================================================================================
-- regra do automático (pura)
-- =====================================================================================
do
	local celular = { touch = true, gamepad = false, tenFoot = false, telaMenor = 390, qualidadeSalva = 0 }
	local tablet = { touch = true, gamepad = false, tenFoot = false, telaMenor = 820, qualidadeSalva = 0 }
	local console = { touch = false, gamepad = true, tenFoot = true, telaMenor = 1080, qualidadeSalva = 0 }
	local pc = { touch = false, gamepad = false, tenFoot = false, telaMenor = 1080, qualidadeSalva = 0 }
	check(G.resolver("auto", celular) == "baixo", "auto: celular (toque, tela pequena) -> baixo")
	check(G.resolver("auto", tablet) == "medio", "auto: tablet (toque, tela grande) -> medio")
	check(G.resolver("auto", console) == "medio", "auto: console/TV (ten-foot) -> medio")
	check(G.resolver("auto", pc) == "alto", "auto: computador -> alto")
	check(G.resolver("auto", { touch = false, gamepad = true, tenFoot = false, telaMenor = 1080, qualidadeSalva = 0 }) == "alto", "auto: controle no computador -> alto")
	check(G.resolver("auto", { touch = true, telaMenor = G.AUTO.TELA_PEQUENA - 1 }) == "baixo"
		and G.resolver("auto", { touch = true, telaMenor = G.AUTO.TELA_PEQUENA }) == "medio", "auto: limite da tela pequena")
	check(G.resolver("auto", { touch = true, telaMenor = 0 }) == "medio", "auto: toque sem tamanho de tela ainda -> medio")
	-- a qualidade do Roblox escolhida à mão manda no automático
	check(G.resolver("auto", { touch = false, qualidadeSalva = 2 }) == "baixo", "auto: qualidade 2 à mão no PC -> baixo")
	check(G.resolver("auto", { touch = false, qualidadeSalva = 5 }) == "medio", "auto: qualidade 5 à mão -> medio")
	check(G.resolver("auto", { touch = true, telaMenor = 390, qualidadeSalva = 10 }) == "alto", "auto: qualidade 10 à mão no celular -> alto")
	check(G.resolver("auto", { qualidadeSalva = "Enum.SavedQualitySetting.QualityLevel3" }) == "baixo", "auto: qualidade como EnumItem")
	-- a escolha do Diário vale como está
	for _, n in ipairs({ "alto", "medio", "baixo" }) do
		check(G.resolver(n, celular) == n and G.resolver(n, pc) == n, "opção " .. n .. " vale em qualquer aparelho")
	end
	check(G.resolver(nil, pc) == "alto" and G.resolver("ultra", celular) == "baixo" and G.resolver(7, nil) == "alto", "opção inválida = auto")
	-- opção do save
	check(G.opcao(nil) == "auto" and G.opcao({}) == "auto" and G.opcao({ graficos = "lixo" }) == "auto", "save sem opção: auto")
	check(G.opcao({ graficos = "baixo" }) == "baixo" and G.opcao({ graficos = "auto" }) == "auto", "save com opção")
	check(G.PADRAO == "auto" and G.PREF == "graficos" and G.ATRIBUTO == "Graficos", "nomes do contrato")
	check(G.nivelQualidade(Enum.SavedQualitySetting.QualityLevel7) == 7 and G.nivelQualidade(Enum.SavedQualitySetting.Automatic) == 0, "qualidade do enum")
	check(G.nivelQualidade(40) == 10 and G.nivelQualidade(nil) == 0, "qualidade: números e nada")
	check(G.nivel("baixo") == "baixo" and G.nivel(nil) == G.NIVEL_PADRAO and G.nivel("auto") == G.NIVEL_PADRAO, "atributo inválido: nível padrão")
end

-- =====================================================================================
-- perfis
-- =====================================================================================
do
	for _, n in ipairs(G.NIVEIS) do
		local P = G.PERFIS[n]
		check(type(P) == "table" and type(P.luz) == "table" and type(P.efeitos) == "table" and type(P.exposicao) == "table", "perfil " .. n .. " completo")
		check(P.efeitos.hz >= 10 and P.efeitos.hz <= 30 and P.efeitos.escala > 0 and P.efeitos.escala <= 1, n .. ": efeitos dentro dos limites")
		check(P.exposicao.alcance >= 100 and P.exposicao.alcance <= 200 and P.exposicao.hz >= 0, n .. ": exposição dentro dos limites")
		check(P.luz.densidade > 0 and P.luz.densidade <= 1, n .. ": densidade é uma fração do original")
	end
	local A, M, B = G.PERFIS.alto, G.PERFIS.medio, G.PERFIS.baixo
	check(A.luz.bloom and M.luz.bloom and not B.luz.bloom, "bloom: liga no alto e no médio, desliga no baixo")
	check(A.luz.nuvens and M.luz.nuvens and not B.luz.nuvens, "nuvens: desligam só no baixo")
	check(A.luz.densidade > M.luz.densidade and M.luz.densidade > B.luz.densidade, "densidade da atmosfera cai a cada nível")
	check(M.luz.bloomTamanho < 1 and M.luz.bloomIntensidade < 1, "médio: bloom menor")
	check(B.exposicao.hz >= 12 and B.exposicao.hz <= 18 and A.exposicao.hz == 0, "exposição: 15 Hz no baixo, todo quadro no alto")
end

-- =====================================================================================
-- luz (pura): originais do mapa -> valores por nível
-- =====================================================================================
local ORIG = { bloom = { Enabled = true, Size = 24, Intensity = 0.4 }, atmosfera = { Density = 0.3 }, nuvens = { Enabled = true } }
do
	local a = G.valoresLuz("alto", ORIG)
	check(a.bloom.Enabled == true and a.bloom.Size == 24 and a.bloom.Intensity == 0.4 and a.atmosfera.Density == 0.3 and a.nuvens.Enabled == true, "alto: os originais")
	local m = G.valoresLuz("medio", ORIG)
	check(m.bloom.Enabled and m.bloom.Size < 24 and m.bloom.Intensity < 0.4 and m.nuvens.Enabled and m.atmosfera.Density < 0.3 and m.atmosfera.Density > G.valoresLuz("baixo", ORIG).atmosfera.Density, "médio: no meio")
	local b = G.valoresLuz("baixo", ORIG)
	check(b.bloom.Enabled == false and b.nuvens.Enabled == false and b.atmosfera.Density < 0.3, "baixo: sem bloom, sem nuvens, menos densidade")
	local off = G.valoresLuz("alto", { bloom = { Enabled = false, Size = 24, Intensity = 0.4 } })
	check(off.bloom.Enabled == false and off.atmosfera == nil and off.nuvens == nil, "o que o mapa desligou fica desligado; o que não existe é ignorado")
end

-- =====================================================================================
-- giro da exposição (puro)
-- =====================================================================================
do
	check(G.girarAgora("alto", 50, true, 1 / 60), "alto: perto e na tela, todo quadro")
	check(not G.girarAgora("alto", 151, true, 1), "longe (>150): parado")
	check(not G.girarAgora("alto", 50, false, 1), "fora da tela: parado")
	check(not G.girarAgora("baixo", 50, true, 1 / 60) and G.girarAgora("baixo", 50, true, 1 / 15), "baixo: 15 Hz")
end

-- =====================================================================================
-- Graficos.client num cliente simulado
-- =====================================================================================
local players = game:GetService("Players")
local eu = Instance.new("Player")
eu.Name = "Eu"
eu.UserId = 1
eu.Parent = players
players.LocalPlayer = eu
local cam = Instance.new("Camera")
cam.CFrame = CFrame.new(0, 10, 0)
cam.ViewportSize = Vector2.new(844, 390) -- celular deitado
workspace.CurrentCamera = cam
local UIS = game:GetService("UserInputService")
UIS.TouchEnabled = true
UIS.GamepadEnabled = false
local GuiService = game:GetService("GuiService")
local tv = false
GuiService.IsTenFootInterface = function() return tv end
local qualidade = { SavedQualityLevel = Enum.SavedQualitySetting.Automatic }
UserSettings = function()
	return { GetService = function(_, nome) return nome == "UserGameSettings" and qualidade or nil end }
end
local dataSync = Instance.new("RemoteEvent")
dataSync.Name = "DataSync"
dataSync.Parent = rs
local getData = Instance.new("RemoteFunction")
getData.Name = "GetData"
getData.Parent = rs
-- o mapa (MapBuilder.buildLighting): Atmosphere e Bloom em Lighting; nuvens no Terrain
local Lighting = game:GetService("Lighting")
local atm = Instance.new("Atmosphere")
atm.Density = 0.3
atm.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Enabled = true
bloom.Intensity = 0.4
bloom.Size = 24
bloom.Parent = Lighting
local nuvens = Instance.new("Clouds")
nuvens.Enabled = true
nuvens.Cover = 0.6
nuvens.Parent = workspace.Terrain

local RunService = game:GetService("RunService")
shared = {}
local scr = Instance.new("LocalScript")
scr:SetAttribute("Teste", true)
RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/Graficos.lua", scr)
local K = shared.GraficosTeste
check(K ~= nil, "ganchos de teste")
local function nivel() return eu:GetAttribute("Graficos") end
local function snap(g) FIRE(dataSync.OnClientEvent, { money = 0, prefs = { graficos = g } }) end

check(nivel() == "baixo", "celular no auto: baixo logo de cara (" .. tostring(nivel()) .. ")")
check(bloom.Enabled == false and nuvens.Enabled == false and near(atm.Density, 0.3 * G.PERFIS.baixo.luz.densidade), "baixo: bloom e nuvens desligados, menos densidade")
check(bloom.Parent == Lighting and atm.Parent == Lighting and nuvens.Parent == workspace.Terrain, "nada destruído")
check(nuvens.Cover == 0.6, "cobertura das nuvens intacta (só Enabled)")
snap("alto")
check(K.estado().opcao == "alto" and nivel() == "alto", "Diário: alto")
check(bloom.Enabled == true and bloom.Size == 24 and near(bloom.Intensity, 0.4) and nuvens.Enabled == true and near(atm.Density, 0.3), "alto: os valores originais de volta")
snap("medio")
check(nivel() == "medio" and bloom.Enabled and bloom.Size < 24 and bloom.Intensity < 0.4 and nuvens.Enabled, "médio: bloom menor, nuvens ligadas")
check(atm.Density < 0.3 and atm.Density > 0.3 * G.PERFIS.baixo.luz.densidade, "médio: densidade no meio")
snap("baixo")
snap("alto")
check(bloom.Size == 24 and near(bloom.Intensity, 0.4) and near(atm.Density, 0.3), "baixo -> alto: sem acumular escala")
snap(nil)
check(K.estado().opcao == "auto" and nivel() == "baixo", "snapshot sem a opção: o padrão (auto -> celular -> baixo)")
snap("auto")
check(nivel() == "baixo", "auto de novo: celular -> baixo")
-- girou a tela / tablet: o tamanho muda
cam.ViewportSize = Vector2.new(1180, 820)
check(nivel() == "medio", "tela grande com toque -> medio (re-resolve no ViewportSize)")
cam.ViewportSize = Vector2.new(844, 390)
check(nivel() == "baixo", "tela pequena de novo -> baixo")
-- computador
UIS.TouchEnabled = false
cam.ViewportSize = Vector2.new(1920, 1080)
check(nivel() == "alto", "computador -> alto")
tv = true
FIRE(UIS.GamepadConnected)
check(nivel() == "medio", "console (ten-foot) -> medio")
tv = false
FIRE(UIS.GamepadDisconnected)
-- qualidade do Roblox à mão: relida no Heartbeat
qualidade.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel2
for _ = 1, math.floor(G.AUTO.RELER * 30) + 2 do FIRE(RunService.Heartbeat, 1 / 30) end
check(nivel() == "baixo", "qualidade 2 à mão -> baixo (relida no Heartbeat)")
qualidade.SavedQualityLevel = Enum.SavedQualitySetting.Automatic
for _ = 1, math.floor(G.AUTO.RELER * 30) + 2 do FIRE(RunService.Heartbeat, 1 / 30) end
check(nivel() == "alto", "automático de novo -> alto")
-- Bloom criado depois (o servidor monta a luz depois): guardado e ajustado
snap("baixo")
local bloom2 = Instance.new("BloomEffect")
bloom2.Enabled = true
bloom2.Size = 30
bloom2.Intensity = 1
bloom2.Parent = Lighting
FIRE(Lighting.ChildAdded, bloom2)
check(bloom2.Enabled == false, "Bloom novo no baixo: desligado")
snap("alto")
check(bloom2.Enabled == true and bloom2.Size == 30, "Bloom novo no alto: original")
check(#ERRORS == 0, "Graficos.client sem erros (" .. tostring(ERRORS[1]) .. ")")

-- =====================================================================================
-- Exposicao.client
-- =====================================================================================
local expo = Instance.new("Folder")
expo.Name = "Exposicao"
expo.Parent = workspace
local vit = Instance.new("Folder")
vit.Name = "VitrineVIP"
vit.Parent = workspace
local carro = Instance.new("Model")
local corpo = Instance.new("Part")
corpo.Size = Vector3.new(4, 2, 10)
corpo.CFrame = CFrame.new(0, 2, -60)
corpo.Parent = carro
carro.PrimaryPart = corpo
carro.WorldPivot = CFrame.new(0, 2, -60)
local VEL = 0.5
carro:SetAttribute("Girar", VEL)
carro.Parent = expo
local function angulo()
	local lv = carro:GetPivot().LookVector
	return math.atan(-lv.X, -lv.Z)
end
local function graficos(n)
	eu:SetAttribute("Graficos", n)
	FIRE(eu:GetAttributeChangedSignal("Graficos"))
end
graficos("alto")
RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/Exposicao.lua", Instance.new("LocalScript"))
cam.CFrame = CFrame.new(0, 10, 0) -- olhando para -Z: o carro a 60 studs, na tela
local T = 0
local function hb(n, dt)
	for _ = 1, n do
		T = T + dt
		FIRE(RunService.Heartbeat, dt)
	end
end
local a0 = angulo()
FIRE(RunService.RenderStepped, 1 / 60)
check(angulo() == a0, "não gira mais no RenderStepped")
local mexeu = 0
for _ = 1, 30 do
	local antes = angulo()
	hb(1, 1 / 60)
	if angulo() ~= antes then mexeu = mexeu + 1 end
end
check(mexeu == 30, "alto: gira a cada Heartbeat (" .. mexeu .. "/30)")
local function esperado() return (T * VEL + math.pi) % (2 * math.pi) - math.pi end
check(near(angulo(), esperado(), 1e-3), "alto: ângulo = tempo x velocidade")
-- longe: parado
cam.CFrame = CFrame.new(0, 10, 200)
local antes = angulo()
hb(30, 1 / 60)
check(angulo() == antes, "câmera a mais de 150 studs: parado")
-- de costas (pivô fora da tela): parado
cam.CFrame = CFrame.new(0, 10, 0) * CFrame.Angles(0, math.pi, 0)
antes = angulo()
hb(30, 1 / 60)
check(angulo() == antes, "pivô fora da tela: parado")
-- olhou de novo: pega o ângulo certo na hora (sem pular para trás)
cam.CFrame = CFrame.new(0, 10, 0)
hb(1, 1 / 60)
check(near(angulo(), esperado(), 1e-3), "voltou a olhar: ângulo em dia")
-- baixo: 15 Hz, mesma velocidade
graficos("baixo")
mexeu = 0
for _ = 1, 60 do
	antes = angulo()
	hb(1, 1 / 60)
	if angulo() ~= antes then mexeu = mexeu + 1 end
end
check(mexeu >= 14 and mexeu <= 16, "baixo: ~15 atualizações por segundo (" .. mexeu .. ")")
local passo = 2 * math.pi
for _ = 1, 4 do hb(1, 1 / 60) end
check(near(angulo(), esperado(), VEL / 15 + 1e-3), "baixo: mesma velocidade (ângulo do tempo total)")
-- carro novo da vitrine entra; removido sai
local v2 = Instance.new("Model")
local p2 = Instance.new("Part")
p2.CFrame = CFrame.new(10, 2, -50)
p2.Parent = v2
v2.WorldPivot = CFrame.new(10, 2, -50)
v2:SetAttribute("Girar", 1)
v2.Parent = vit
FIRE(vit.ChildAdded, v2)
graficos("alto")
hb(2, 1 / 60)
check(v2:GetPivot().LookVector.X ~= 0, "carro novo da Vitrine VIP gira")
v2.Parent = nil
FIRE(vit.ChildRemoved, v2)
hb(2, 1 / 60)
check(#ERRORS == 0, "Exposicao.client sem erros (" .. tostring(ERRORS[1]) .. ")")
check(passo > 0, "fim")

print(string.format("%d checks, %d falhas", checks, fails))
print(fails == 0 and "ALL OK" or "FALHOU")

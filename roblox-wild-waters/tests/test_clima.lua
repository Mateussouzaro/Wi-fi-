-- WILD-REGIAO1-FIX: chuva no cliente (Clima.client): sem chuva no começo do ciclo; na fase de chuva as gotas ligam e,
-- com a câmera olhando o rio, respingos e anéis na água; as nuvens fecham. Não toca no Lighting.
dofile("tests/comum.lua")
local Amb = require(SHARED.Ambiente)
local T = require(SHARED.Terreno)
local C = Amb.CLIMA
local cam = workspace.CurrentCamera or Instance.new("Camera")
workspace.CurrentCamera = cam
local x = 60
cam.CFrame = CFrame.new(Vector3.new(x, 12, T.centro(x) + 30), Vector3.new(x, 0, T.centro(x)))
local nuvens = Instance.new("Clouds")
nuvens.Parent = workspace.Terrain
MOCK_TIME = 0
RUNSCRIPT("tests/_lua/StarterPlayer/StarterPlayerScripts/Clima.lua")
local pasta = workspace:FindFirstChild("ClimaLocal")
check(pasta ~= nil, "pasta local do clima criada")
local RunService = game:GetService("RunService")
FIRE(RunService.RenderStepped, 0.3)
local gotas = pasta.Chuva.Gotas
check(gotas.Rate == 0, "sem chuva fora da fase de chuva")
MOCK_TIME = C.CICLO * (C.INICIO + C.FIM) / 2
FIRE(RunService.RenderStepped, 0.3)
check(gotas.Rate == C.GOTAS, "chuva cheia liga as gotas (" .. tostring(gotas.Rate) .. ")")
check(pasta.Respingos.Respingos.Rate > 0 and pasta.Respingos.Aneis.Rate > 0, "respingos e anéis na água olhada")
check(math.abs(nuvens.Cover - C.NUVENS_CHUVA.COBERTURA) < 1e-6, "nuvens fecham na chuva")
check(math.abs(pasta.Chuva.Position.Y - (12 + C.ALTURA)) < 1e-6, "caixa de chuva segue a câmera")
FIM()

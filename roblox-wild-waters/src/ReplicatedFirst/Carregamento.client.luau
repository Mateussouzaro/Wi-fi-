-- Wild Waters: tela de carregamento no ReplicatedFirst (Story: WILD-MARKETING). Roda antes do resto do jogo chegar:
-- tira a tela padrão do Roblox, mostra a capa (TelaCarregamento) e libera o JOGAR quando o servidor subiu (atributo
-- ServidorPronto do Boot no Workspace), o personagem existe e o ContentProvider pré-carregou as imagens principais
-- (com tempo máximo). JOGAR (toque, clique, Enter ou botão A) faz o fade; fecha sozinha após 25 s (segurança).
local Players = game:GetService("Players")
local RF = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Tela = require(script.Parent:WaitForChild("TelaCarregamento"))
local Ids = require(script.Parent:WaitForChild("IdsCarregamento"))

local eu = Players.LocalPlayer
local capas, lista = Tela.imagensDe(Ids)
local reduzir = false
pcall(function() reduzir = GuiService.ReducedMotionEnabled == true end)
local tela = Tela.criar(eu:WaitForChild("PlayerGui"), workspace.CurrentCamera, {
	capas = capas, reduzirMovimento = reduzir, dicaInicial = os.time() % #Tela.TEXTOS.DICAS + 1 })
pcall(function() RF:RemoveDefaultLoadingScreen() end)

-- pré-carga: a capa primeiro (se falhar, tenta a próxima), depois o resto; nunca trava o jogo
local feitos, esgotou = 0, false
local function precarregar(ids, cb) pcall(function() ContentProvider:PreloadAsync(ids, cb) end) end
local function capaStatus(id, status)
	if id == tela.capa.Image and status ~= Enum.AssetFetchStatus.Success and tela.estado ~= "fechado" then
		local prox = tela:imagemFalhou()
		if prox ~= "" then task.spawn(precarregar, { prox }, capaStatus) end
	end
end
task.spawn(function()
	precarregar(lista, function(id, status)
		feitos += 1
		capaStatus(id, status)
	end)
	feitos = #lista
end)
task.delay(Tela.AJUSTES.PRECARGA_MAX, function() esgotou = true end)

local estado = { servidor = false, personagem = false, assets = 0 }
local conexoes = {}
tela.on.pronto = function(t)
	if UIS.GamepadEnabled then pcall(function() GuiService.SelectedObject = t.botao end) end
end
tela.on.fechado = function()
	for _, c in ipairs(conexoes) do c:Disconnect() end
	pcall(function() if GuiService.SelectedObject then GuiService.SelectedObject = nil end end)
end
table.insert(conexoes, UIS.InputBegan:Connect(function(input)
	local k = input.KeyCode
	if k == Enum.KeyCode.Return or k == Enum.KeyCode.KeypadEnter or k == Enum.KeyCode.ButtonA or k == Enum.KeyCode.ButtonStart then
		tela:jogar()
	end
end))
table.insert(conexoes, RunService.RenderStepped:Connect(function(dt)
	estado.servidor = workspace:GetAttribute("ServidorPronto") == true
	local ch = eu.Character
	estado.personagem = ch ~= nil and ch:FindFirstChild("HumanoidRootPart") ~= nil
	estado.assets = (esgotou or #lista == 0) and 1 or math.min(1, feitos / #lista)
	tela:atualizar(estado, dt)
end))

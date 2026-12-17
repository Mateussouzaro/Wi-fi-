-- O botão de cada carro da Vitrine VIP diz "Dirigir" para quem tem o passe dele e "Comprar" (com o preço em Robux)
-- para quem não tem. É só o texto: ao tocar, o servidor confere de novo (Bootstrap: tocouVitrine).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LojaRobux = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LojaRobux"))
local dataSync = ReplicatedStorage:WaitForChild("DataSync") :: RemoteEvent
local getData = ReplicatedStorage:WaitForChild("GetData") :: RemoteFunction

local passes: { [string]: boolean } = {}
local botoes: { [ProximityPrompt]: boolean } = {}

local function texto(prompt: ProximityPrompt)
	local chave = prompt:GetAttribute("Passe")
	local it = type(chave) == "string" and LojaRobux.porChave[chave]
	if not it then
		return
	end
	if passes[chave] then
		prompt.ActionText = "Dirigir"
	else
		prompt.ActionText = "Comprar " .. LojaRobux.preco(it.robux, true)
	end
end

local function achou(d: Instance)
	if d:IsA("ProximityPrompt") and d:GetAttribute("Passe") then
		botoes[d] = true
		texto(d)
	end
end

local function dados(snap: any)
	passes = {}
	if type(snap) == "table" and type(snap.robux) == "table" and type(snap.robux.passes) == "table" then
		for chave, v in snap.robux.passes do
			passes[chave] = v == true
		end
	end
	for prompt in botoes do
		if prompt.Parent then
			texto(prompt)
		else
			botoes[prompt] = nil
		end
	end
end

dataSync.OnClientEvent:Connect(dados)
task.spawn(function()
	local ok, snap = pcall(function()
		return getData:InvokeServer()
	end)
	if ok then
		dados(snap)
	end
end)

-- com streaming, as placas (e os botões nelas) chegam e saem conforme o jogador anda
task.spawn(function()
	local vitrine = Workspace:WaitForChild("VitrineVIP")
	for _, d in vitrine:GetDescendants() do
		achou(d)
	end
	vitrine.DescendantAdded:Connect(achou)
end)

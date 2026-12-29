-- "Seu Personagem" no jogo: veste o personagem de cada jogador com o visual salvo (PlayerData.visual), ou deixa o
-- avatar do Roblox dele (PlayerData.vestido = false). Também prepara, em ReplicatedStorage.Personagem, o
-- manequim e os cabelos que a foto do Diário de Bordo usa (Livro.client).
--
-- Ordem ao nascer: espera o avatar do Roblox terminar de carregar (senão ele chega depois e cobre a roupa),
-- guarda esse avatar (para o botão "Avatar do Roblox" devolver sem pedir nada à internet) e só então veste.
-- Se a cabeça for trocada depois de vestido (cabeça dinâmica refeita), veste de novo: o rosto escolhido fica numa
-- cabeça clássica posta por cima da cabeça de verdade (Shared/Vestir).
local Players = game:GetService("Players")
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Aparencia = require(ReplicatedStorage.Shared.Aparencia)
local Vestir = require(ReplicatedStorage.Shared.Vestir)
local PlayerData = require(script.Parent.PlayerData)

local Personagem = {}

local ESPERA_APARENCIA = 10 -- segundos, no máximo, esperando o avatar do Roblox carregar
local PASSO = 0.25

local original: { [Player]: HumanoidDescription } = {} -- o avatar do Roblox de cada jogador
local pronto: { [Player]: Model } = {} -- personagem que já terminou de carregar o avatar
local pedido: { [Player]: number } = {} -- o pedido mais novo ganha (vestir e tirar podem se cruzar)
local vigiados: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- personagens com o vigia da cabeça

-- O HumanoidDescription de um visual: corpo clássico, cor da pele e o cabelo; o resto vazio (tira chapéus,
-- roupas e acessórios do avatar). Rosto, roupas e sapatos vêm depois, de Vestir.aplicar.
function Personagem.descricao(visual: any): HumanoidDescription
	local v = Aparencia.consertar(visual)
	local d = Instance.new("HumanoidDescription")
	local cor = Aparencia.opcao("pele", v.pele).cor
	d.HeadColor = cor
	d.TorsoColor = cor
	d.LeftArmColor = cor
	d.RightArmColor = cor
	d.LeftLegColor = cor
	d.RightLegColor = cor
	local cabelo = Aparencia.opcao("cabelo", v.cabelo)
	d.HairAccessory = ""
	if cabelo.asset then
		d.HairAccessory = tostring(cabelo.asset)
	end
	return d
end

-- reset = true: ApplyDescriptionReset, que refaz o boneco inteiro mesmo o que um script mexeu (a cabeça escondida
-- por Vestir); o ApplyDescription comum só troca o que mudou na descrição.
local function aplicarDescricao(hum: Humanoid, desc: HumanoidDescription, reset: boolean?): boolean
	local ok, err = pcall(function()
		if reset then
			hum:ApplyDescriptionReset(desc)
		else
			hum:ApplyDescription(desc)
		end
	end)
	if not ok then
		warn("[Personagem] ApplyDescription falhou:", err)
	end
	return ok
end

-- Veste o personagem atual do jogador conforme os dados (ou devolve o avatar do Roblox). Demora (carrega o
-- cabelo): chame com task.spawn.
function Personagem.atualizar(player: Player)
	local data = PlayerData.get(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not data or not char or not hum or pronto[player] ~= char then
		return -- ainda nascendo: Personagem.nasceu veste quando o avatar terminar de carregar
	end
	local n = (pedido[player] or 0) + 1
	pedido[player] = n
	local function velho()
		return pedido[player] ~= n or player.Character ~= char
	end
	if data.vestido then
		local visual = Aparencia.consertar(data.visual)
		aplicarDescricao(hum, Personagem.descricao(visual))
		if velho() then
			return
		end
		Vestir.aplicar(char, visual)
		return
	end
	if not char:GetAttribute("Vestido") then
		return -- já está com o avatar do Roblox
	end
	local desc = original[player]
	if not desc then
		local ok, d = pcall(function()
			return Players:GetHumanoidDescriptionFromUserId(player.UserId)
		end)
		if ok and d then
			desc = d
		else
			desc = Instance.new("HumanoidDescription") -- sem internet: pelo menos o boneco padrão, sem a nossa roupa
		end
	end
	if velho() then
		return
	end
	Vestir.tirar(char)
	aplicarDescricao(hum, (desc :: HumanoidDescription):Clone(), true)
end

-- Uma cabeça nova depois de vestido (o avatar terminando de carregar, um ApplyDescription que refaz a cabeça)
-- chegaria com o rosto do avatar: veste de novo, no fim do quadro (a cabeça já com tudo dentro).
local function vigiarCabeca(player: Player, char: Model)
	if vigiados[char] then
		return
	end
	vigiados[char] = true
	char.ChildAdded:Connect(function(filho)
		if filho.Name ~= "Head" then
			return
		end
		task.defer(function()
			local data = PlayerData.get(player)
			if player.Character == char and char:GetAttribute("Vestido") and data and data.vestido then
				Vestir.aplicar(char, Aparencia.consertar(data.visual))
			end
		end)
	end)
end

-- Um personagem novo do jogador (CharacterAdded).
function Personagem.nasceu(player: Player, char: Model)
	pronto[player] = nil
	vigiarCabeca(player, char)
	for _ = 1, math.ceil(ESPERA_APARENCIA / PASSO) do
		if player:HasAppearanceLoaded() or player.Character ~= char then
			break
		end
		task.wait(PASSO)
	end
	if player.Character ~= char or not player.Parent then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and not original[player] then
		local ok, d = pcall(function()
			return hum:GetAppliedDescription()
		end)
		if ok and d then
			original[player] = d
		end
	end
	pronto[player] = char
	local data = PlayerData.get(player)
	if data and data.vestido then
		Personagem.atualizar(player)
	end
end

-- Os dados do jogador acabaram de carregar (o personagem pode ter nascido antes).
function Personagem.carregou(player: Player)
	local data = PlayerData.get(player)
	if data and data.vestido and pronto[player] == player.Character then
		Personagem.atualizar(player)
	end
end

function Personagem.saiu(player: Player)
	original[player] = nil
	pronto[player] = nil
	pedido[player] = nil
end

-- O manequim e os cabelos da foto do livro, em ReplicatedStorage.Personagem (o cliente não consegue criar um
-- boneco nem carregar acessórios sozinho). Carrega em segundo plano; o livro espera o que faltar.
function Personagem.prepararFoto()
	local pasta = Instance.new("Folder")
	pasta.Name = "Personagem"
	local cabelos = Instance.new("Folder")
	cabelos.Name = "Cabelos"
	cabelos.Parent = pasta
	pasta.Parent = ReplicatedStorage
	task.spawn(function()
		local ok, m = pcall(function()
			return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		end)
		if not ok or not m then
			warn("[Personagem] não consegui criar o manequim:", m)
			return
		end
		-- só a aparência: sem scripts (o Animate rodaria dentro do livro)
		for _, d in m:GetDescendants() do
			if d:IsA("LuaSourceContainer") then
				d:Destroy()
			end
		end
		m.Name = "Manequim"
		m.Parent = pasta
	end)
	task.spawn(function()
		for _, o in Aparencia.porId.cabelo.opcoes do
			if o.asset then
				local ok, modelo = pcall(function()
					return InsertService:LoadAsset(o.asset)
				end)
				local acessorio = ok and modelo and modelo:FindFirstChildWhichIsA("Accessory")
				if acessorio then
					acessorio.Name = tostring(o.asset)
					acessorio.Parent = cabelos
				else
					warn("[Personagem] não consegui carregar o cabelo", o.id, modelo)
				end
				if ok and modelo then
					modelo:Destroy()
				end
			end
		end
	end)
end

-- Liga tudo: chamado uma vez pelo Bootstrap.
function Personagem.iniciar()
	Personagem.prepararFoto()
	local function entrou(player: Player)
		player.CharacterAdded:Connect(function(char)
			Personagem.nasceu(player, char)
		end)
		if player.Character then
			task.spawn(Personagem.nasceu, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(entrou)
	for _, player in Players:GetPlayers() do
		entrou(player)
	end
	Players.PlayerRemoving:Connect(Personagem.saiu)
end

return Personagem

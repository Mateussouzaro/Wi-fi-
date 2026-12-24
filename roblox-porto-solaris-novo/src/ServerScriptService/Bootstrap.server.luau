-- Inicializa Porto Solaris: mapa (a Clearview City ou o antigo), dados do jogador, carros, dinheiro ao dirigir,
-- garagem, concessionária, o visual do personagem ("Seu Personagem") e a Vitrine VIP (carros com Robux).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Modules = ServerStorage:WaitForChild("Modules")
local MapBuilder = require(Modules.MapBuilder)
local CarBuilder = require(Modules.CarBuilder)
local PlayerData = require(Modules.PlayerData)
local ShopService = require(Modules.ShopService)
local CarCatalog = require(ReplicatedStorage.Shared.CarCatalog)
local Exposicao = require(Modules.Exposicao)
local Personagem = require(Modules.Personagem)
local Robux = require(Modules.Robux)
local Vitrine = require(Modules.Vitrine)
local EntrarCarro = require(Modules.EntrarCarro)

-- O mapa: a Clearview City do dono (Workspace.Clearview, vem no arquivo do lugar: tools/limpar_mapa.py) com o
-- Encontro no estacionamento do shopping; sem ela, o mapa antigo de Porto Solaris, como antes.
local centroEncontro = MapBuilder.MEET_CENTER
if Workspace:FindFirstChild("Clearview") then
	centroEncontro = MapBuilder.CLEARVIEW_MEET
	MapBuilder.buildEncontro(centroEncontro)
else
	MapBuilder.build()
end
Exposicao.build(centroEncontro) -- carros do pacote do dono expostos no Encontro
Personagem.iniciar() -- veste quem escolheu um visual no livro; manequim e cabelos da foto do livro

-- ===== Comunicação com o cliente =====
local function newRemote(class: string, name: string)
	local r = Instance.new(class)
	r.Name = name
	r.Parent = ReplicatedStorage
	return r
end
local carAction = newRemote("RemoteEvent", "CarAction") -- "Spawn" | "Flip" | "Remove" | "Enter"
local dataSync = newRemote("RemoteEvent", "DataSync") -- servidor -> cliente: estado do jogador
local shopAction = newRemote("RemoteFunction", "ShopAction") -- "Buy" | "Select" | "Paint" | "Part" | "Prefs" | "Look"
local getData = newRemote("RemoteFunction", "GetData")
local aviso = newRemote("RemoteEvent", "Aviso") -- servidor -> cliente: recado (texto, bom) no topo da tela

-- compras com Robux: o recado de obrigado vai para o topo da tela (DriveHUD)
Robux.iniciar(function(player: Player, texto: string, bom: boolean)
	if player.Parent then
		aviso:FireClient(player, texto, bom)
	end
end)

-- O snapshot inteiro vai quando algo além do dinheiro muda (compra, pintura, peça, opção, visual, passe). O dinheiro
-- ganho dirigindo só muda o atributo "Dinheiro" do jogador (PlayerData.addMoney), sem snapshot a cada segundo.
PlayerData.Changed:Connect(function(player)
	local snap = PlayerData.snapshot(player)
	if snap and player.Parent then
		dataSync:FireClient(player, snap)
	end
end)
getData.OnServerInvoke = function(player)
	return PlayerData.snapshot(player)
end

local carsFolder = Instance.new("Folder")
carsFolder.Name = "Cars"
carsFolder.Parent = Workspace

local playerCars: { [Player]: Model } = {}
local lastAction: { [Player]: number } = {}
-- limite próprio do CarAction (Story: BUGS-AUDITORIA): um toque na loja ou na vitrine não engole o ENTRAR
local lastCarAction: { [Player]: number } = {}
-- recado do ENTRAR que não deu, pelo motivo de EntrarCarro.entrar / Controles.podeEntrar
local AVISO_ENTRAR = {
	carro = "Seu carro não está na rua.",
	personagem = "Agora não dá para entrar no carro.",
	dono = "Este carro não é seu.",
	distancia = "Chegue mais perto do carro.",
	ocupado = "O banco do carro está ocupado.",
}

local function removeCar(player: Player)
	local car = playerCars[player]
	if car then
		car:Destroy()
		playerCars[player] = nil
	end
end

-- Só o dono dirige o carro dele.
local function guardSeat(seat: VehicleSeat, ownerId: number)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local hum = seat.Occupant
		if not hum then
			pcall(function()
				seat:SetNetworkOwner(nil)
			end)
			return
		end
		local p = Players:GetPlayerFromCharacter(hum.Parent)
		if p and p.UserId == ownerId then
			pcall(function()
				seat:SetNetworkOwner(p)
			end)
		else
			hum.Sit = false
			hum.Jump = true
		end
	end)
end

local function groundBelow(pos: Vector3, ignore: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(pos + Vector3.new(0, 60, 0), Vector3.new(0, -200, 0), params)
	return hit and hit.Position.Y or 0
end

-- Monta o carro do jogador (pintura e peças da Oficina) em cf e põe na rua.
local function placeCar(player: Player, data, def, cf: CFrame): (Model, VehicleSeat)
	local p = data.pecas and data.pecas[def.id]
	local model, seat = CarBuilder.build(def, cf, data.custom[def.id], p and p.usando)
	seat:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("OwnerUserId", player.UserId)
	model.Parent = carsFolder
	playerCars[player] = model
	guardSeat(seat, player.UserId)
	return model, seat
end

-- onde (opcional): o ponto e o lado para onde o carro nasce virado (a saída da Vitrine VIP); sem ele, na frente
-- do personagem.
local function spawnCar(player: Player, onde: CFrame?)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local def = CarCatalog.byId[data.selected]
	if not def or not ShopService.podeDirigir(player, def.id) then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		return
	end
	removeCar(player)

	local look = (onde and onde.LookVector or root.CFrame.LookVector) * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		look = Vector3.new(0, 0, -1)
	end
	look = look.Unit
	local pos = root.Position + look * 16
	if onde then
		pos = onde.Position
	end
	local y = groundBelow(pos, { char :: Instance, carsFolder })
	local at = Vector3.new(pos.X, y + 2.4, pos.Z)
	local cf = CFrame.lookAt(at, at + look)

	local _, seat = placeCar(player, data, def, cf)
	seat:Sit(hum)
end

-- Peças trocadas na Oficina: o carro que está na rua é trocado por um igual com as peças novas, no mesmo lugar
-- e virado para o mesmo lado (quem estava dirigindo continua sentado).
local function rebuildCar(player: Player)
	local car = playerCars[player]
	local data = PlayerData.get(player)
	local seat = car and car.PrimaryPart :: VehicleSeat?
	local def = seat and CarCatalog.byId[seat:GetAttribute("CarId")]
	if not car or not seat or not data or not def then
		return
	end
	local hum = seat.Occupant
	local center = (car:FindFirstChild("Base") or seat) :: BasePart
	local look = seat.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		look = Vector3.new(0, 0, -1)
	end
	look = look.Unit
	local pos = center.Position
	local ignore: { Instance } = { car }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	local y = groundBelow(pos, ignore)
	local at = Vector3.new(pos.X, y + 2.4, pos.Z)
	removeCar(player)
	local _, novo = placeCar(player, data, def, CFrame.lookAt(at, at + look))
	if hum and hum.Parent and hum.Parent == player.Character and hum.Health > 0 then
		novo:Sit(hum)
	end
end

local function flipCar(player: Player)
	local car = playerCars[player]
	if not car or not car.PrimaryPart then
		return
	end
	local cf = car:GetPivot()
	local _, yaw, _ = cf:ToOrientation()
	car:PivotTo(CFrame.new(cf.Position + Vector3.new(0, 5, 0)) * CFrame.Angles(0, yaw, 0))
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") and not d.Anchored then
			d.AssemblyLinearVelocity = Vector3.zero
			d.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

-- tabela: de qual limite (lastAction = loja e vitrine; lastCarAction = CarAction)
local function throttled(player: Player, tabela: { [Player]: number }?): boolean
	local t = tabela or lastAction
	local now = os.clock()
	if now - (t[player] or 0) < 0.4 then
		return true
	end
	t[player] = now
	return false
end

carAction.OnServerEvent:Connect(function(player, action)
	if throttled(player, lastCarAction) then
		return
	end
	if action == "Spawn" then
		spawnCar(player)
	elseif action == "Flip" then
		flipCar(player)
	elseif action == "Remove" then
		removeCar(player)
	elseif action == "Enter" then
		-- botão ENTRAR: confere dono, distância e banco livre; se não deu, diz por quê
		local ok, motivo = EntrarCarro.entrar(player, playerCars[player])
		if not ok then
			aviso:FireClient(player, AVISO_ENTRAR[motivo or ""] or "Agora não dá para entrar no carro.", false)
		end
	end
end)

shopAction.OnServerInvoke = function(player, action, a, b, c)
	if throttled(player) then
		return false, "Calma, um toque de cada vez."
	end
	if action == "Buy" then
		return ShopService.buy(player, a)
	elseif action == "Select" then
		return ShopService.select(player, a)
	elseif action == "Paint" then
		local ok, msg = ShopService.paint(player, a, b, c)
		if ok then
			-- pinta na hora o carro que está na rua, se for o mesmo modelo
			local car = playerCars[player]
			local data = PlayerData.get(player)
			local seat = car and car.PrimaryPart
			if car and seat and data and seat:GetAttribute("CarId") == a then
				CarBuilder.applyPaint(car, CarCatalog.byId[a], data.custom[a :: string])
			end
		end
		return ok, msg
	elseif action == "Part" then
		local ok, msg = ShopService.peca(player, a, b, c)
		local car = playerCars[player]
		if ok and car and car.PrimaryPart and car.PrimaryPart:GetAttribute("CarId") == a then
			rebuildCar(player)
		end
		return ok, msg
	elseif action == "Prefs" then
		return ShopService.setPref(player, a, b)
	elseif action == "Look" then
		local ok, msg = ShopService.look(player, a)
		if ok then
			task.spawn(Personagem.atualizar, player) -- veste (ou devolve o avatar do Roblox) sem segurar a resposta
		end
		return ok, msg
	end
	return false, "Ação inválida."
end

-- ===== Vitrine VIP =====
-- O botão de um carro: quem tem o passe sai dirigindo pela porta da vitrine; quem não tem vê a janela de compra
-- do Roblox (ou o recado "em breve", se o passe ainda não está à venda).
local saidaVitrine = CFrame.lookAt(centroEncontro + Vitrine.SAIDA, centroEncontro + Vitrine.SAIDA + Vector3.new(0, 0, -1))
local function tocouVitrine(player: Player, carId: string)
	if throttled(player) then
		return
	end
	local def = CarCatalog.byId[carId]
	if not def or not def.vip then
		return
	end
	if ShopService.podeDirigir(player, carId) then
		local ok, msg = ShopService.select(player, carId)
		if ok then
			spawnCar(player, saidaVitrine)
		else
			aviso:FireClient(player, msg, false)
		end
		return
	end
	local ok, msg = Robux.oferecer(player, def.passe)
	if not ok then
		aviso:FireClient(player, msg, false)
	end
end
Vitrine.build(centroEncontro, tocouVitrine)

-- ===== Dinheiro ao dirigir =====
-- Ganha 1 Solaris$ a cada 8 studs percorridos acima de 30 studs/s, no máximo 25 por segundo. Vai para o atributo
-- "Dinheiro" (Robux.ganhar: o dobro com o passe dinheiro_dobro; PlayerData.addMoney): nada de snapshot a cada segundo; o save leva no autosave.
-- A distância é a que o banco andou no plano (X, Z) medida aqui no servidor a cada volta, não a velocidade que o
-- cliente informa (Story: BUGS-AUDITORIA); o teto por segundo segura teleporte.
local MIN_SPEED, STUDS_PER_MONEY, MAX_PER_SECOND = 30, 8, 25
local carry: { [Player]: number } = {}
local ultimo: { [Player]: { seat: BasePart, pos: Vector3 } } = {} -- onde o banco estava na volta anterior
task.spawn(function()
	while true do
		local dt = math.max(task.wait(1), 1e-3)
		for player, car in playerCars do
			local seat = car.PrimaryPart :: VehicleSeat?
			local occupant = seat and seat.Occupant
			local antes = ultimo[player]
			if seat and occupant and occupant.Parent == player.Character then
				local pos = seat.Position
				ultimo[player] = { seat = seat, pos = pos }
				-- só conta de uma volta dirigindo para a outra no mesmo banco (carro novo ou recolocado não vale)
				local dist = if antes and antes.seat == seat then Vector3.new(pos.X - antes.pos.X, 0, pos.Z - antes.pos.Z).Magnitude else 0
				local speed = dist / dt
				if speed > MIN_SPEED then
					local acc = (carry[player] or 0) + math.min(speed / STUDS_PER_MONEY, MAX_PER_SECOND)
					local whole = math.floor(acc)
					carry[player] = acc - whole
					if whole > 0 then
						Robux.ganhar(player, whole)
					end
				end
			else
				ultimo[player] = nil
			end
		end
	end
end)

-- ===== Entrada e saída =====
local function carregar(player: Player)
	PlayerData.load(player)
	task.spawn(Robux.carregou, player) -- os passes comprados com Robux (pergunta ao Roblox sem segurar o resto)
	Personagem.carregou(player) -- se o personagem nasceu antes dos dados, veste agora
end
Players.PlayerAdded:Connect(function(player)
	task.spawn(carregar, player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(carregar, player)
end

Players.PlayerRemoving:Connect(function(player)
	removeCar(player)
	PlayerData.release(player)
	lastAction[player] = nil
	lastCarAction[player] = nil
	carry[player] = nil
	ultimo[player] = nil
end)

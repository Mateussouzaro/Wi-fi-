-- Lona (v2, plan-v2 §2; design/brief-v2.md §1.3 e §3; Story: ROUBE-V2-G2): a lona na cor da raridade cobre o carro de
-- cada ponto (o arremessador vê a cor; modelo e nome só na revelação) e tem o ProximityPrompt "PegarPrompt"
-- (segurar Config.CARREGAR.PEGAR_SEGURAR s). revelar() marca Revelando/RevelaEm/CarroId (Remotes.ATRIBUTOS.Lona);
-- a animação de puxar a lona é do cliente (UI/Revelacao); o servidor some com a lona quando RevelaEm passa.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Faixas = require(RS.Shared.Faixas)

local Lona = {}
local ctx = nil
local pasta = nil
local lonas = {} -- [pontoId] = Model
local sumir = {} -- [pontoId] = tempo do servidor em que a lona revelada some

local M = Enum.Material

local function peca(pai, nome, tam, cf, cor, mat, forma)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or M.Fabric
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if forma then p.Shape = forma end
	p.Parent = pai
	return p
end

function Lona.iniciar(c)
	ctx = c
	lonas, sumir = {}, {}
	pasta = workspace:FindFirstChild("Lonas") or Instance.new("Folder")
	pasta.Name = "Lonas"
	pasta.Parent = workspace
end

--- Cobre o carro do ponto com a lona da raridade r (cor = Shared/Faixas.corLona(r); Secreto com friso cor2). -> Model
function Lona.cobrir(ponto, r: number)
	if lonas[ponto.id] then lonas[ponto.id]:Destroy() end
	sumir[ponto.id] = nil
	local rar = Config.RARIDADES[r]
	local cor = Faixas.corLona(r)
	local friso = rar.cor2 or cor:Lerp(Color3.new(1, 1, 1), 0.45)
	local escuro = cor:Lerp(Color3.new(0, 0, 0), 0.35)
	local m = Instance.new("Model")
	m.Name = "Lona" .. ponto.id
	local cf = ponto.cf
	-- silhueta de carro coberto: corpo, cabine arredondada, 4 bojos de roda e 2 cintas
	local corpo = peca(m, "Corpo", Vector3.new(6.4, 2.6, 12.6), cf * CFrame.new(0, 1.5, 0), cor)
	corpo.CanCollide = true
	m.PrimaryPart = corpo
	peca(m, "Cabine", Vector3.new(5.6, 1.9, 6), cf * CFrame.new(0, 3.75, 0.8), cor)
	for _, sz in ipairs({ -1, 1 }) do -- para-brisa e vidro de trás: cunhas inclinadas
		local w = Instance.new("WedgePart")
		w.Name = "Vidro"
		w.Size = Vector3.new(5.6, 1.9, 2.2)
		w.CFrame = cf * CFrame.new(0, 3.75, 0.8 + sz * 4.1) * CFrame.Angles(0, sz > 0 and math.pi or 0, 0)
		w.Color, w.Material, w.Anchored, w.CanCollide, w.CanTouch = cor, M.Fabric, true, false, false
		w.Parent = m
	end
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			peca(m, "Roda", Vector3.new(2.4, 2.4, 2.4), cf * CFrame.new(sx * 2.9, 1.1, sz * 4.2), escuro, M.Fabric, Enum.PartType.Ball)
		end
		peca(m, "Cinta", Vector3.new(6.6, 0.3, 0.7), cf * CFrame.new(0, 2.82, sx * 3.2), friso, rar.cor2 and M.Neon or M.SmoothPlastic)
	end
	peca(m, "Barra", Vector3.new(6.7, 0.5, 12.8), cf * CFrame.new(0, 0.45, 0), escuro)
	-- etiqueta de raridade (lida de longe no celular)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Etiqueta"
	bb.Size = UDim2.fromOffset(120, 34)
	bb.StudsOffset = Vector3.new(0, 5.2, 0)
	bb.MaxDistance = Config.LOOP.ETIQUETA_DISTANCIA
	bb.AlwaysOnTop = false
	bb.Adornee = corpo
	bb.Parent = corpo
	local t = Instance.new("TextLabel")
	t.Name = "Texto"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "? " .. string.upper(rar.nome) .. " ?"
	t.TextColor3 = rar.cor2 or cor
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.new(0, 0, 0)
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.Parent = bb
	-- pegar (segurar)
	local K = Config.CARREGAR
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "PegarPrompt"
	pr.ActionText = "PEGAR"
	pr.ObjectText = rar.nome
	pr.HoldDuration = K.PEGAR_SEGURAR
	pr.MaxActivationDistance = K.PEGAR_DISTANCIA
	pr.RequiresLineOfSight = false
	pr.Parent = corpo
	pr.Triggered:Connect(function(plr)
		if not (ctx and ctx.carregar) then return end
		local ok, motivo = ctx.carregar.pegar(plr, ponto.id, ctx.agora())
		if not ok and motivo then ctx.aviso(plr, motivo, "erro") end
	end)
	m:SetAttribute("PontoId", ponto.id)
	m:SetAttribute("Raridade", r)
	m:SetAttribute("Revelando", false)
	m:SetAttribute("RevelaEm", 0)
	m:SetAttribute("CarroId", "")
	m.Parent = pasta
	lonas[ponto.id] = m
	return m
end

--- A lona do ponto (Model) ou nil.
function Lona.de(pontoId: number) return lonas[pontoId] end

--- Começa a revelação (Config.LONA.REVELACAO s). -> revelaEm (tempo do servidor) ou nil
function Lona.revelar(ponto, agora: number): number?
	local m = lonas[ponto.id]
	if not m then return nil end
	local fim = agora + Config.LONA.REVELACAO
	m:SetAttribute("CarroId", ponto.carroId or "")
	m:SetAttribute("RevelaEm", fim)
	m:SetAttribute("Revelando", true)
	local pr = m.PrimaryPart and m.PrimaryPart:FindFirstChild("PegarPrompt")
	if pr then pr.Enabled = false end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.CanCollide = false end
	end
	sumir[ponto.id] = fim
	return fim
end

--- Passo (Heartbeat): a lona revelada some depois da animação.
function Lona.passo(agora: number)
	for id, fim in pairs(sumir) do
		if agora >= fim then
			sumir[id] = nil
			if lonas[id] then lonas[id]:Destroy() lonas[id] = nil end
		end
	end
end

function Lona.sair(plr) end

return Lona

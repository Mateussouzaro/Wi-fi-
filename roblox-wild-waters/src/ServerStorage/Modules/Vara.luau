-- Wild Waters: a vara de pesca (Tool) de cada jogador, montada do ReplicatedStorage.Modelos.Vara. Story: WILD-PESCA.
-- Tool { Handle (Part invisível: -Z = direção da vara, Y = cima), Cabo/Porta/Molinete soldados, Seg1..Seg4 em cadeia de
-- Motor6D "Junta" (Seg_k.Junta: o cliente enverga a vara girando o Transform), Seg4.Ponta (Attachment da linha) }.
-- WILD-LOJAS: a vara equipada (Config.LOJA.VARAS) tinge os Seg/Cabo/ponta e escala a vara; o molinete tinge o Molinete.
-- Tool.Grip: mão no cabo, vara inclinada Config.VARA.INCLINACAO para cima. NÃO conferido no Studio (ajustar no Config).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local V = Config.VARA
local Vara = {}

local CABO_CENTRO = 0.415 -- distância (studs) do centro do cabo à base da vara (y = 0 do vara_param.py)
local MAO = 0.2 -- a mão fica a isto do centro do cabo, para a frente

local function nova(cls, pai, nome, props)
	local i = Instance.new(cls)
	i.Name = nome
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = pai
	return i
end

--- Cor de cada peça para a vara e o molinete do catálogo (nil = cores do Config.VARA). -> { [peça] = Color3 }
function Vara.cores(vara, molinete)
	local c = {}
	for k, v in pairs(V.CORES) do c[k] = v end
	if vara and vara.cores then
		c["Cabo"] = vara.cores.Cabo or c["Cabo"]
		for k = 1, 3 do c["Seg" .. k] = vara.cores.Seg or c["Seg" .. k] end
		c["Seg4"] = vara.cores.Ponta or c["Seg4"]
	end
	if molinete and molinete.cor then c["Molinete"] = molinete.cor end
	return c
end

--- Monta a Tool a partir do modelo (Modelos.Vara). eq = Loja.equipamento (vara/molinete; nil = a inicial). -> Tool
function Vara.criarTool(modelo, eq)
	local t = Instance.new("Tool")
	t.Name = V.NOME
	local item = eq and eq.vara
	local esc = item and item.escala or 1
	local cores = Vara.cores(item, eq and eq.molinete)
	t.ToolTip = item and item.nome or "Vara de pesca"
	t.CanBeDropped = false
	t.RequiresHandle = true
	local cabo, ponta = modelo:FindFirstChild("Cabo"), modelo:FindFirstChild("Seg4")
	local dir = (ponta.Position - cabo.Position).Unit
	local base = CFrame.lookAt(cabo.Position, cabo.Position + dir) -- -Z = direção da vara
	local handle = nova("Part", t, "Handle", { Size = Vector3.new(0.25, 0.25, 0.6), Transparency = 1, CanCollide = false,
		Massless = true, CFrame = base })
	local partes = {}
	for _, n in ipairs({ "Cabo", "Porta", "Molinete", "Seg1", "Seg2", "Seg3", "Seg4" }) do
		local p = modelo:FindFirstChild(n):Clone()
		if esc ~= 1 then -- escala em volta do centro do cabo (as juntas abaixo usam a mesma escala)
			local rot = p.CFrame - p.CFrame.Position
			p.Size = p.Size * esc
			p.CFrame = CFrame.new(cabo.Position + (p.Position - cabo.Position) * esc) * rot
		end
		if cores[n] then p.Color = cores[n] end
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.Parent = t
		partes[n] = p
	end
	for _, n in ipairs({ "Cabo", "Porta", "Molinete" }) do nova("WeldConstraint", partes[n], "Solda", { Part0 = handle, Part1 = partes[n] }) end
	-- cadeia de juntas na base de cada segmento
	local anterior = handle
	for k = 1, 4 do
		local seg = partes["Seg" .. k]
		local junta = base * CFrame.new(0, 0, -(V.SEGMENTOS[k] + CABO_CENTRO) * esc)
		nova("Motor6D", seg, "Junta", { Part0 = anterior, Part1 = seg, C0 = anterior.CFrame:ToObjectSpace(junta),
			C1 = seg.CFrame:ToObjectSpace(junta) })
		anterior = seg
	end
	local tip = base * CFrame.new(0, 0, -(V.SEGMENTOS[5] + CABO_CENTRO) * esc)
	nova("Attachment", partes.Seg4, "Ponta", { CFrame = partes.Seg4.CFrame:ToObjectSpace(tip) })
	-- mão a MAO à frente do centro do cabo; vara gira 180° (molinete para baixo) e sobe INCLINACAO (ver cabeçalho)
	t.Grip = CFrame.new(0, 0, -MAO) * CFrame.Angles(0, 0, -math.pi) * CFrame.Angles(V.INCLINACAO, 0, 0)
	t:SetAttribute("Vara", true)
	t:SetAttribute("Item", item and item.id or "")
	t:SetAttribute("Molinete", eq and eq.molinete and eq.molinete.id or "")
	return t
end

--- A vara está na mão (equipada) do jogador?
function Vara.equipada(plr): boolean
	local ch = typeof(plr) == "Instance" and plr.Character or (type(plr) == "table" and plr.Character)
	if not ch then return false end
	local t = ch:FindFirstChild(V.NOME)
	return t ~= nil and t:IsA("Tool")
end

--- Dá a vara ao jogador (mochila), se ele ainda não tem. modelo = Modelos.Vara; eq = Loja.equipamento (WILD-LOJAS)
function Vara.dar(plr, modelo, eq)
	local mochila = plr:FindFirstChildOfClass("Backpack")
	if not mochila or not modelo then return nil end
	if mochila:FindFirstChild(V.NOME) or (plr.Character and plr.Character:FindFirstChild(V.NOME)) then return nil end
	local t = Vara.criarTool(modelo, eq)
	t.Parent = mochila
	return t
end

--- WILD-LOJAS: troca a vara do jogador pela do equipamento eq (mesmo lugar: na mão continua na mão). -> Tool
function Vara.trocar(plr, modelo, eq)
	local ch = plr.Character
	local mochila = plr:FindFirstChildOfClass("Backpack")
	local naMao = ch and ch:FindFirstChild(V.NOME)
	local velha = naMao or (mochila and mochila:FindFirstChild(V.NOME))
	if velha and eq and eq.vara and velha:GetAttribute("Item") == eq.vara.id
		and velha:GetAttribute("Molinete") == (eq.molinete and eq.molinete.id) then return velha end
	if velha then velha:Destroy() end
	local t = Vara.dar(plr, modelo, eq)
	if t and naMao then
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if hum then pcall(function() hum:EquipTool(t) end) end
	end
	return t
end

return Vara

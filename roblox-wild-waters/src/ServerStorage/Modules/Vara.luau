-- Wild Waters: a vara de pesca (Tool) de cada jogador, montada do ReplicatedStorage.Modelos.Vara. Story: WILD-PESCA.
-- Tool { Handle (Part invisível: -Z = direção da vara, Y = cima), Cabo/Porta/Molinete soldados, Seg1..Seg4 em cadeia de
-- Motor6D "Junta" (Seg_k.Junta: o cliente enverga a vara girando o Transform), Seg4.Ponta (Attachment da linha) }.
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

--- Monta a Tool a partir do modelo (Modelos.Vara). -> Tool
function Vara.criarTool(modelo)
	local t = Instance.new("Tool")
	t.Name = V.NOME
	t.ToolTip = "Vara de pesca"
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
		local junta = base * CFrame.new(0, 0, -(V.SEGMENTOS[k] + CABO_CENTRO))
		nova("Motor6D", seg, "Junta", { Part0 = anterior, Part1 = seg, C0 = anterior.CFrame:ToObjectSpace(junta),
			C1 = seg.CFrame:ToObjectSpace(junta) })
		anterior = seg
	end
	local tip = base * CFrame.new(0, 0, -(V.SEGMENTOS[5] + CABO_CENTRO))
	nova("Attachment", partes.Seg4, "Ponta", { CFrame = partes.Seg4.CFrame:ToObjectSpace(tip) })
	-- mão a MAO à frente do centro do cabo; vara gira 180° (molinete para baixo) e sobe INCLINACAO (ver cabeçalho)
	t.Grip = CFrame.new(0, 0, -MAO) * CFrame.Angles(0, 0, -math.pi) * CFrame.Angles(V.INCLINACAO, 0, 0)
	t:SetAttribute("Vara", true)
	return t
end

--- A vara está na mão (equipada) do jogador?
function Vara.equipada(plr): boolean
	local ch = typeof(plr) == "Instance" and plr.Character or (type(plr) == "table" and plr.Character)
	if not ch then return false end
	local t = ch:FindFirstChild(V.NOME)
	return t ~= nil and t:IsA("Tool")
end

--- Dá a vara ao jogador (mochila), se ele ainda não tem. modelo = Modelos.Vara
function Vara.dar(plr, modelo)
	local mochila = plr:FindFirstChildOfClass("Backpack")
	if not mochila or not modelo then return nil end
	if mochila:FindFirstChild(V.NOME) or (plr.Character and plr.Character:FindFirstChild(V.NOME)) then return nil end
	local t = Vara.criarTool(modelo)
	t.Parent = mochila
	return t
end

return Vara

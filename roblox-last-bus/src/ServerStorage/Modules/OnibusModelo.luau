-- OnibusModelo: monta o ônibus (Story: LASTBUS-ONIBUS). Model "Onibus" {
--   Chassi (PrimaryPart, colisão invisível, Forca, Alinhar, pontos de uso) > Carroceria (peça-mãe da lataria, Motor6D "Balanco")
--   Lataria (malhas soldadas), Rodas, Portas, Mexe (volante, limpadores, catraca), Cargas, Passageiros }
-- Quem mexe rodas, portas e volante é cada cliente (OnibusVisual), trocando C0 das juntas; o servidor nunca as troca.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Dados = require(RS.Shared.OnibusDados)
local Kit = require(script.Parent.Kit)
local M = {}

M.FIXAS = { "onibus_casco", "onibus_dentro", "onibus_bancos", "onibus_cabine", "onibus_cozinha", "onibus_bancada", "onibus_enfermaria", "onibus_estoque", "onibus_radiador" }

local function nova(classe, pai, nome, props)
	local i = Instance.new(classe)
	i.Name = nome
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = pai
	return i
end

local function solta(p)
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
end

--- Solda as malhas de uma peça em `mae`, com a peça posta em `cfLocal` (relativo à origem do ônibus). Uma junta por malha.
local function solda(chave, mae, origem, cfLocal, pai, prefixo)
	local m = Kit.molde(chave)
	if not m then return {} end
	m = m:Clone()
	m:PivotTo(origem * cfLocal)
	local r = {}
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("MeshPart") then
			d.Name = (prefixo or "") .. d.Name
			d.Parent = pai
			solta(d)
			nova("Weld", d, "Solda", { Part0 = mae, Part1 = d, C0 = mae.CFrame:ToObjectSpace(d.CFrame) })
			table.insert(r, d)
		end
	end
	m:Destroy()
	return r
end

--- Peça móvel: um eixo invisível soldado por Motor6D/Weld "Junta" (o cliente troca C0) com as malhas presas nele.
local function eixo(nome, mae, origem, cfLocal, chave, pai)
	local e = nova("Part", pai, nome, { Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = origem * cfLocal, CastShadow = false })
	solta(e)
	nova("Motor6D", e, "Junta", { Part0 = mae, Part1 = e, C0 = mae.CFrame:ToObjectSpace(e.CFrame) })
	solda(chave, e, origem, cfLocal, pai, nome .. "_")
	return e
end

local function luz(pai, nome, classe, props) return nova(classe, pai, nome, props) end

--- Ponto de uso preso no chassi. p = { x, y, z } na origem do ônibus.
function M.ponto(chassi, nome, x, y, z, giro)
	return nova("Attachment", chassi, nome, { CFrame = CFrame.new(x, y - Dados.CENTRO_Y, z) * CFrame.Angles(0, math.rad(giro or 0), 0) })
end

function M.monta(cf)
	local B = Config.ONIBUS
	local m = Instance.new("Model")
	m.Name = "Onibus"
	pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)
	local chassi = nova("Part", m, "Chassi", {
		Size = Vector3.new(Dados.CASCO[1], Dados.CASCO[2], Dados.CASCO[3]), CFrame = cf * CFrame.new(0, Dados.CENTRO_Y, 0), Transparency = 1,
		Anchored = true, CanCollide = true, CanTouch = false, CanQuery = true, CastShadow = false, RootPriority = 127,
		CustomPhysicalProperties = PhysicalProperties.new(B.DENSIDADE, 0.15, 0.1, 1, 1),
	})
	m.PrimaryPart = chassi
	local corpo = nova("Part", m, "Carroceria", { Size = Vector3.new(1, 1, 1), CFrame = chassi.CFrame, Transparency = 1, CastShadow = false })
	solta(corpo)
	nova("Motor6D", corpo, "Balanco", { Part0 = chassi, Part1 = corpo })
	local lataria, rodas, portas, mexe = nova("Folder", m, "Lataria"), nova("Folder", m, "Rodas"), nova("Folder", m, "Portas"), nova("Folder", m, "Mexe")
	nova("Folder", m, "Cargas")
	nova("Folder", m, "Passageiros")
	for _, k in ipairs(M.FIXAS) do solda(k, corpo, cf, CFrame.new(), lataria) end
	for r, p in pairs(Dados.RODAS) do eixo("Roda" .. r, chassi, cf, CFrame.new(p[1], Dados.RAIO_RODA, p[2]) * CFrame.Angles(0, p[1] < 0 and math.pi or 0, 0), "onibus_roda", rodas) end
	for k, p in pairs(Dados.PORTAS) do
		local chave = k == "F" and "onibus_porta_1" or "onibus_porta_2"
		eixo("Folha" .. k .. "1", corpo, cf, CFrame.new(6.1, 0, p.z0 + 0.05), chave, portas)
		eixo("Folha" .. k .. "2", corpo, cf, CFrame.new(6.1, 0, p.z0 + 0.05 + p.folha), chave, portas)
	end
	local V = Dados.VOLANTE
	eixo("Volante", corpo, cf, CFrame.new(V[1], V[2], V[3]) * CFrame.Angles(math.rad(28), 0, 0), "onibus_volante", mexe)
	eixo("Catraca", corpo, cf, CFrame.new(-1.42, 7.15, Dados.CATRACA_Z), "onibus_catraca", mexe)
	eixo("LimpadorE", corpo, cf, CFrame.new(-3.2, 5.7, -23.35) * CFrame.Angles(0, 0, math.rad(-55)), "onibus_limpador", mexe)
	eixo("LimpadorD", corpo, cf, CFrame.new(2.6, 5.7, -23.35) * CFrame.Angles(0, 0, math.rad(-55)), "onibus_limpador", mexe)

	-- física
	local centro = nova("Attachment", chassi, "Centro", {})
	nova("VectorForce", chassi, "Forca", { Attachment0 = centro, RelativeTo = Enum.ActuatorRelativeTo.World, ApplyAtCenterOfMass = true, Force = Vector3.new() })
	nova("AlignOrientation", chassi, "Alinhar", { Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = centro, MaxTorque = B.TORQUE,
		Responsiveness = B.RESPOSTA, CFrame = cf - cf.Position })

	-- luzes (cada cliente liga e desliga pelos atributos)
	for lado, x in pairs({ E = -4.3, D = 4.3 }) do
		local a = M.ponto(chassi, "Farol" .. lado, x, 3.14, -23.6, 0)
		luz(a, "Luz", "SpotLight", { Angle = 74, Range = 60, Brightness = 5, Color = Color3.fromRGB(255, 240, 205), Enabled = false, Shadows = lado == "E", Face = Enum.NormalId.Front })
	end
	for _, l in ipairs(Kit.pontos("onibus_dentro", "Luz3")) do
		luz(M.ponto(chassi, "LuzMeio", l.X, l.Y - 0.6, l.Z), "Luz", "PointLight", { Range = 22, Brightness = 1.1, Color = Color3.fromRGB(255, 226, 178), Enabled = false })
	end
	luz(M.ponto(chassi, "LuzFrente", 0, 10.2, -13), "Luz", "PointLight", { Range = 20, Brightness = 1, Color = Color3.fromRGB(255, 226, 178), Enabled = false })
	luz(M.ponto(chassi, "LuzFundo", 0, 10.2, 13), "Luz", "PointLight", { Range = 20, Brightness = 1, Color = Color3.fromRGB(255, 226, 178), Enabled = false })
	for nome, p in pairs({ Escape = { -3.4, 1.1, 24.2, 180 }, FumacaMotor = { 0, 5.4, 24.2, 180 }, Buzina = { 0, 6, -21, 0 }, SomMotor = { 0, 4, 21, 0 }, SomPortaF = { 6.2, 6, -18.4, 0 }, SomPortaT = { 6.2, 6, 3.5, 0 },
		RadarTeto = { 0, 12.5, -2, 0 }, Traseira = { 0, 9, 23.6, 180 } }) do
		M.ponto(chassi, nome, p[1], p[2], p[3], p[4])
	end
	return m
end

return M

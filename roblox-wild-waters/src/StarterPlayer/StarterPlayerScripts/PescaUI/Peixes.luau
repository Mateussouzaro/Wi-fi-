-- Wild Waters: peixes visuais no cliente (cardumes, peixe na mão). Story: WILD-PESCA.
-- Clona ReplicatedStorage.Modelos.Carpa (malha com ossos) e aplica o visual da espécie (Config.ESPECIES[].visual):
-- espécies com visual.temporario = true usam a carpa TINGIDA (SurfaceAppearance.Color) e ESCALADA (Model:ScaleTo) como
-- substituta TEMPORÁRIA até ganharem malha própria. Nado: NadoPeixe (Bone.Transform); sem ossos (reserva) o peixe
-- inteiro balança (Peixes.balancar).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local NadoPeixe = require(RS.Shared.NadoPeixe)
local Terreno = require(RS.Shared.Terreno)
local Peixes = {}

Peixes.COMP_MODELO = 2.13 -- studs da carpa no modelo (Fish.Size.Z)
Peixes.STUD_M = 0.28

local porId = {}
for _, e in ipairs(Config.ESPECIES) do porId[e.id] = e end

--- Clone do peixe da espécie. escala extra (1 = tamanho do visual). -> Model, ossos ({ Bone }), fish (Part)
function Peixes.criar(especieId, escala)
	local base = RS:FindFirstChild("Modelos") and RS.Modelos:FindFirstChild("Carpa")
	if not base then return nil end
	local e = porId[especieId] or Config.ESPECIES[1]
	local m = base:Clone()
	local fish = m.PrimaryPart
	local s = (e.visual.escala or 1) * (escala or 1)
	if math.abs(s - 1) > 0.01 then m:ScaleTo(s) end
	if e.visual.cor then
		local sa = fish:FindFirstChildOfClass("SurfaceAppearance")
		if sa then sa.Color = e.visual.cor else fish.Color = e.visual.cor end
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	return m, NadoPeixe.ossos(m, NadoPeixe.CARPA), fish
end

--- Escala para um peixe de comp cm (o visual.escala da espécie já entra no criar).
function Peixes.escalaComp(especieId, comp)
	local e = porId[especieId] or Config.ESPECIES[1]
	return (comp / 100 / Peixes.STUD_M) / Peixes.COMP_MODELO / (e.visual.escala or 1)
end

--- Nado: ossos (se houver) ou o balanço do peixe inteiro. -> CFrame extra para o pivô (balanço) ou nil
function Peixes.nadar(ossos, t, intensidade)
	if #ossos > 0 then
		NadoPeixe.aplicar(ossos, NadoPeixe.CARPA, t, intensidade)
		return nil
	end
	return CFrame.Angles(0, math.sin(t * 2 * math.pi * NadoPeixe.CARPA.freq) * 0.18 * (intensidade or 1), 0)
end

--- Posição de nado DENTRO da água em (x, z) a prof studs (WILD-EXPERIENCIA: vinha do Cardumes): z preso no rio com
--- CARDUMES.MARGEM das margens, nunca abaixo do fundo (+0,6) nem acima de nivel - 0,5. -> Vector3
function Peixes.dentroDaAgua(x, z, prof)
	local C = Config.CARDUMES
	local zc, w = Terreno.centro(x), Terreno.largura(x)
	local meia = math.max(1, w / 2 - C.MARGEM)
	z = math.clamp(z, zc - meia, zc + meia)
	local nivel = Terreno.nivel(x) or Config.AGUA.NIVEL
	local h = Terreno.coluna(x, z)
	local y = math.max(nivel - prof, h + 0.6)
	return Vector3.new(x, math.min(y, nivel - 0.5), z)
end

--- Vitrine 3D do cartão da captura (WILD-EXPERIENCIA): a carpa (malha com ossos) dentro de um WorldModel no
--- ViewportFrame vp (WorldModel: o skinning e os Bones animam dentro do ViewportFrame), de lado, nadando.
--- -> passo(dt) para chamar a cada quadro enquanto o cartão estiver aberto | nil (sem modelo)
function Peixes.vitrine(vp, especieId)
	for _, c in ipairs(vp:GetChildren()) do
		if c.ClassName == "WorldModel" or c.ClassName == "Camera" then c:Destroy() end
	end
	local e = porId[especieId] or Config.ESPECIES[1]
	local m, ossos = Peixes.criar(especieId, 1 / (e.visual.escala or 1)) -- mesmo tamanho na tela para todas
	if not m then return nil end
	local mundo = Instance.new("WorldModel")
	mundo.Name = "Mundo"
	mundo.Parent = vp
	m.Parent = mundo
	local cam = Instance.new("Camera")
	cam.Name = "Camera"
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(Vector3.new(4.2, 0.6, 0), Vector3.new(0, 0, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
	local t = 0
	local function passo(dt)
		t += dt or 0
		local extra = Peixes.nadar(ossos, t, 1.4) or CFrame.new()
		m:PivotTo(CFrame.Angles(0, math.sin(t * 0.9) * 0.3, math.sin(t * 1.7) * 0.06) * extra)
	end
	passo(0)
	return passo
end

return Peixes

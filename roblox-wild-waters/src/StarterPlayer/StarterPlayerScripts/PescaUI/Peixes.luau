-- Wild Waters: peixes visuais no cliente (cardumes, peixe na mão). Story: WILD-PESCA.
-- Clona ReplicatedStorage.Modelos.Carpa (malha com ossos) e aplica o visual da espécie (Config.ESPECIES[].visual):
-- espécies com visual.temporario = true usam a carpa TINGIDA (SurfaceAppearance.Color) e ESCALADA (Model:ScaleTo) como
-- substituta TEMPORÁRIA até ganharem malha própria. Nado: NadoPeixe (Bone.Transform); sem ossos (reserva) o peixe
-- inteiro balança (Peixes.balancar).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local NadoPeixe = require(RS.Shared.NadoPeixe)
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

return Peixes

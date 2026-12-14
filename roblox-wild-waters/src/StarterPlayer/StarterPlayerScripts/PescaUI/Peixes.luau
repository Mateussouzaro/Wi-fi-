-- Wild Waters: peixes visuais no cliente (cardumes, peixe na mão, cartão da captura). Story: WILD-PESCA, WILD-PEIXES.
-- Clona o molde da espécie publicado pelo servidor em ReplicatedStorage.Modelos.Peixes.<id> (Modules/Modelos: malha
-- própria com ossos, de frente para -Z, pivô no centro; atributo Comprimento = studs do molde) e escala para o
-- comprimento pedido (cm). Nado: NadoPeixe.de(especie) (onda do info da malha); sem ossos (reserva) o peixe inteiro balança.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local NadoPeixe = require(RS.Shared.NadoPeixe)
local PeixesDados = require(RS.Shared.PeixesDados)
local Terreno = require(RS.Shared.Terreno)
local Peixes = {}
local PV = Config.PEIXES

Peixes.STUD_M = PV.STUD_M

local porId = {}
for _, e in ipairs(Config.ESPECIES) do porId[e.id] = e end

--- Molde da espécie (ou a Carpa, ou nil se o servidor ainda não publicou).
function Peixes.molde(especieId)
	local pasta = RS:FindFirstChild("Modelos")
	if not pasta then return nil end
	local ps = pasta:FindFirstChild("Peixes")
	return (ps and ps:FindFirstChild(especieId or "")) or pasta:FindFirstChild("Carpa")
end

--- Comprimento (studs) do molde da espécie sem escala.
function Peixes.comprimentoModelo(especieId)
	local m = Peixes.molde(especieId)
	local c = m and m:GetAttribute("Comprimento")
	if type(c) == "number" and c > 0 then return c end
	local e = porId[especieId]
	local d = e and PeixesDados[e.visual.modelo]
	return d and d.comprimentoStuds or 2.13
end

--- Clone do peixe da espécie, escala = fator sobre o molde (1 = tamanho do modelo). -> Model, ossos ({ Bone }), fish (Part)
function Peixes.criar(especieId, escala)
	local base = Peixes.molde(especieId)
	if not base then return nil end
	local m = base:Clone()
	local fish = m:FindFirstChild("Fish") or m.PrimaryPart -- o PrimaryPart é o Centro (pivô) desde WILD-PEIXES
	local s = escala or 1
	if math.abs(s - 1) > 0.01 then m:ScaleTo(s) end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	return m, NadoPeixe.ossos(m, NadoPeixe.de(especieId)), fish
end

--- Escala (fator sobre o molde) para um peixe de comp cm.
function Peixes.escalaComp(especieId, comp)
	return (comp / 100 / PV.STUD_M) / Peixes.comprimentoModelo(especieId)
end

--- Comprimento (cm) de um peixe da espécie na fração u (0..1) da faixa real.
function Peixes.compNaFaixa(especieId, u)
	local e = porId[especieId] or Config.ESPECIES[1]
	return e.comp[1] + (e.comp[2] - e.comp[1]) * math.clamp(u, 0, 1)
end

--- Nado: ossos (se houver) ou o balanço do peixe inteiro. especieId escolhe a onda (nil = carpa).
--- -> CFrame extra para o pivô (balanço) ou nil
function Peixes.nadar(ossos, t, intensidade, especieId)
	local cfg = NadoPeixe.de(especieId)
	if #ossos > 0 then
		NadoPeixe.aplicar(ossos, cfg, t, intensidade)
		return nil
	end
	return CFrame.Angles(0, math.sin(t * 2 * math.pi * cfg.freq) * 0.18 * (intensidade or 1), 0)
end

--- Posição de nado DENTRO da água em (x, z) a prof studs (WILD-EXPERIENCIA: vinha do Cardumes): z preso no rio com
--- CARDUMES.MARGEM das margens, nunca abaixo do fundo (+0,6) nem acima de nivel - 0,5. -> Vector3
--- WILD-REGIAO2: no lago (TerrenoLago.dominio) o ponto fica onde há água; se cair em terra volta para (cx, cz).
function Peixes.dentroDaAgua(x, z, prof, cx, cz)
	local C = Config.CARDUMES
	if cx and x >= require(RS.Shared.TerrenoLago).DADOS.X0 then
		local h, _, ag = Terreno.coluna(x, z)
		for _ = 1, 4 do
			if ag and ag - h > 1.2 then break end
			x, z = (x + cx) / 2, (z + cz) / 2
			h, _, ag = Terreno.coluna(x, z)
		end
		local nivel = ag or Config.AGUA.NIVEL
		return Vector3.new(x, math.min(math.max(nivel - prof, h + 0.6), nivel - 0.5), z)
	end
	local zc, w = Terreno.centro(x), Terreno.largura(x)
	local meia = math.max(1, w / 2 - C.MARGEM)
	z = math.clamp(z, zc - meia, zc + meia)
	local nivel = Terreno.nivel(x) or Config.AGUA.NIVEL
	local h = Terreno.coluna(x, z)
	local y = math.max(nivel - prof, h + 0.6)
	return Vector3.new(x, math.min(y, nivel - 0.5), z)
end

--- Câmera da vitrine para um peixe de L studs: de lado (+X), a DIST x L, um pouco acima. -> CFrame
function Peixes.cameraVitrine(L)
	local V = PV.VITRINE
	return CFrame.lookAt(Vector3.new(L * V.DIST, L * V.ALTURA, 0), Vector3.new(0, 0, 0))
end

--- Vitrine 3D do cartão da captura: o peixe DA ESPÉCIE no tamanho pescado (comp cm; nil = meio da faixa) dentro de um
--- WorldModel no ViewportFrame vp (o skinning e os Bones animam), de lado, nadando; a câmera afasta com o comprimento.
--- -> passo(dt) para chamar a cada quadro enquanto o cartão estiver aberto | nil (sem modelo)
function Peixes.vitrine(vp, especieId, comp)
	for _, c in ipairs(vp:GetChildren()) do
		if c.ClassName == "WorldModel" or c.ClassName == "Camera" then c:Destroy() end
	end
	local cm = comp or Peixes.compNaFaixa(especieId, 0.5)
	local m, ossos = Peixes.criar(especieId, Peixes.escalaComp(especieId, cm))
	if not m then return nil end
	local mundo = Instance.new("WorldModel")
	mundo.Name = "Mundo"
	mundo.Parent = vp
	m.Parent = mundo
	local cam = Instance.new("Camera")
	cam.Name = "Camera"
	cam.FieldOfView = PV.VITRINE.FOV
	cam.CFrame = Peixes.cameraVitrine(cm / 100 / PV.STUD_M)
	cam.Parent = vp
	vp.CurrentCamera = cam
	local t = 0
	local function passo(dt)
		t += dt or 0
		local extra = Peixes.nadar(ossos, t, 1.4, especieId) or CFrame.new()
		m:PivotTo(CFrame.Angles(0, math.sin(t * 0.9) * 0.3, math.sin(t * 1.7) * 0.06) * extra)
	end
	passo(0)
	return passo
end

return Peixes

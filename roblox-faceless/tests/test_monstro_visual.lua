-- O corpo dele no aparelho (Story: FACELESS-SISTEMAS): a malha com os ossos lidos de um servidor real (assets/exportado/faceless_sonda.json)
-- recebe as poses da arte e cada osso tem de cair onde a pose manda; pés no chão, rosto que só abre na caçada, susto que devolve a câmera.
dofile("tests/dupla.lua")
local Rig, Anim, Config = require(SHARED.RigMonstro), require(SHARED.AnimMonstro), require(SHARED.Config)
check(Rig.existe and #Rig.ossos == 72 and Rig.poses.parado and Rig.poses.rosto_aberto, "rig e poses exportados pela arte")

FALHAS_DE_REDE = 1 -- a primeira tentativa de carregar falha: tem de insistir
DUPLA.subir({})
local MV = CLI("MonstroVisual")
local molde = game:GetService("ReplicatedStorage").Moldes:FindFirstChild("Monstro")
check(molde and PEDIDOS_DO_CORPO == 2, "o corpo chega aos clientes mesmo se o primeiro pedido falhar")
check(not molde:FindFirstChildWhichIsA("CFrameValue") and molde.RootPart.Anchored and not molde.RootPart.CanCollide, "molde limpo, parado e sem colisão")
JOGAR(12)
-- daqui em diante o servidor não decide: a prova é do corpo
local m, raiz = ctx.monstro.modelo, ctx.monstro.raiz
ctx.monstro.passo, ctx.monstro.tique = function() end, function() end
local eu = EU.Character.HumanoidRootPart
local chao = 0
local ONDE = Vector3.new(4, chao, 36)
local function por(estado, acao, agachar, oculto)
	m:SetAttribute("Estado", estado)
	m:SetAttribute("Acao", acao or "")
	m:SetAttribute("Agachar", agachar or 0)
	m:SetAttribute("Oculto", oculto == true)
end
raiz.CFrame = CFrame.new(ONDE)
por("IDLE")
JOGAR(1)
check(MV.modelo ~= nil and MV.casa.erro < 0.01, "ossos do rig batem com os enviados (erro " .. tostring(MV.casa and MV.casa.erro) .. ")")
check(math.abs(math.abs(select(2, MV.casa.giro:ToEulerAnglesYXZ())) - math.pi) < 0.01, "o giro de 180 graus do envio é desfeito")
check(MV.modelo.Parent == workspace.CurrentCamera, "perto e à vista: aparece")

local REPOUSO = Anim.repouso(Rig) -- a altura do osso com a sola no chão
--- posição no mundo de cada osso da malha com o Transform aplicado, e a esperada pela pose
local function conferir(quando)
	local real, pior = {}, 0
	local rp = MV.modelo.RootPart
	local function mundo(b)
		if real[b] then return real[b] end
		local pai = b.Parent:IsA("Bone") and mundo(b.Parent) or rp.CFrame
		real[b] = pai * b.CFrame * b.Transform
		return real[b]
	end
	local quer, pes, alto = Anim.posar(Rig, MV.pose), math.huge, -math.huge
	for _, b in ipairs(MV.modelo:GetDescendants()) do
		if b:IsA("Bone") then
			local p, q = mundo(b).Position, (MV.cf * quer[b.Name]).Position
			pior = math.max(pior, (p - q).Magnitude)
			if b.Name:find("Toes") or b.Name:find("Foot") then pes = math.min(pes, p.Y - MV.pos.Y - REPOUSO[b.Name].Position.Y) end
			if b.Name == "Head" then alto = p.Y - MV.pos.Y end
		end
	end
	check(pior < 0.02, quando .. ": cada osso onde a pose manda (pior " .. string.format("%.3f", pior) .. ")")
	return pes, alto
end
POSES_VISTAS = {}
local function guardar(nome)
	local t = {}
	for o, v in pairs(MV.pose) do t[o] = { v[1], v[2], v[3], v[4], v[5], v[6] } end
	table.insert(POSES_VISTAS, { nome = nome, pose = t })
end
local pes, alto = conferir("parado")
print("parado: pés", pes, "cabeça", alto)
guardar("parado")
check(alto > 7 and alto < 9.5, "de pé tem a altura dele")

local function andar(estado, vel, s, nome)
	por(estado)
	local a, b, i = math.huge, -math.huge, 0
	JOGAR(s, function()
		i = i + 1
		raiz.CFrame = raiz.CFrame * CFrame.new(0, 0, -vel * 0.1)
		if raiz.CFrame.Z < 4 then raiz.CFrame = CFrame.new(ONDE) end
		if i > s * 5 then
			local p = conferir(nome)
			a, b = math.min(a, p), math.max(b, p)
			if i % 2 == 0 then guardar(nome .. i) end
		end
	end)
	print(nome, "pé mais baixo entre", a, b)
	return a, b
end
local a1, b1 = andar("PATROL", 5, 3, "andando")
check(a1 > -0.05 and b1 < 0.25, "andando: o pé de apoio fica no chão")
local a2, b2 = andar("CHASE", 17, 1.6, "correndo")
check(a2 > -0.05 and b2 < 0.8, "correndo: não afunda nem voa")
check(math.abs(MV.pose.FaceL1[1]) + math.abs(MV.pose.FaceL1[2]) + math.abs(MV.pose.FaceL1[3]) > 5, "na caçada o rosto abre")
raiz.CFrame = CFrame.new(ONDE)
for _, c in ipairs({ { "SEARCH", "procurar" }, { "PATROL", "porta" }, { "CHASE", "grito" }, { "CHASE", "pegar" }, { "PATROL", "", 1 } }) do
	por(c[1], c[2], c[3])
	JOGAR(1)
	local p, h = conferir(c[2] ~= "" and c[2] or "agachado")
	print(c[2] ~= "" and c[2] or "agachado", "pés", p, "cabeça", h)
	guardar(c[2] ~= "" and c[2] or "agachado")
end
local _, baixo = conferir("agachado")
check(baixo < 7.6, "agachado passa pela porta")
por("IDLE")
JOGAR(2)
check(math.abs(MV.pose.FaceL1[1]) + math.abs(MV.pose.FaceL1[2]) + math.abs(MV.pose.FaceL1[3]) < 1, "fora da caçada o rosto volta a ser liso")
por("OCULTO", "", 0, true)
JOGAR(0.3)
check(MV.modelo.Parent == nil and MV.dist == math.huge, "escondido: some deste aparelho")
raiz.CFrame = CFrame.new(-60, -14, -200)
por("PATROL")
JOGAR(0.3)

-- no fundo do corredor: um arrepio só, e só quando entra no olhar
raiz.CFrame = CFrame.new(eu.Position.X, 0, eu.Position.Z - 30)
local function virar(sentido) -- 1 = para ele, -1 = de costas
	CAM.CFrame = CFrame.lookAt(CAM.CFrame.Position, CAM.CFrame.Position + Vector3.new(raiz.Position.X - eu.Position.X, 0, raiz.Position.Z - eu.Position.Z) * sentido)
	JOGAR(0.2)
end
virar(-1)
local s0 = TOCOU("susto_leve")
por("FUNDO")
JOGAR(0.6)
check(CAM.CFrame.LookVector.Z > 0.5, "de costas para ele")
check(TOCOU("susto_leve") == s0, "de costas não há arrepio")
virar(1)
JOGAR(1.5)
check(TOCOU("susto_leve") == s0 + 1, "olhou: um arrepio só (" .. TOCOU("susto_leve") - s0 .. ")")
por("PATROL")
JOGAR(0.3)

-- susto: a câmera vai ao rosto dele e volta
raiz.CFrame = CFrame.new(eu.Position.X, 0, eu.Position.Z - 7)
por("CHASE", "pegar")
JOGAR(0.5)
local C = CLI("CameraControle")
local antes = CAM.CFrame.Position
MV.susto()
JOGAR(0.4)
check(C.emCena(), "o susto toma a câmera")
check((CAM.CFrame.Position - MV.olho).Magnitude < Config.CORPO_MONSTRO.SUSTO.DIST + 0.6, "cara a cara")
check(CAM.CFrame.LookVector:Dot((MV.olho - CAM.CFrame.Position).Unit) > 0.98, "olhando para o rosto")
JOGAR(Config.CORPO_MONSTRO.SUSTO.S + 0.5)
check(not C.emCena() and (CAM.CFrame.Position - antes).Magnitude < 3, "e devolve a câmera")
check(#DIAG.falhas == 0, "cliente sem falha" .. (DIAG.falhas[1] and ": " .. tostring(DIAG.falhas[1]) or ""))
check(#H.diagnostico.erros == 0, "servidor sem erro" .. (H.diagnostico.erros[1] and ": " .. tostring(H.diagnostico.erros[1]) or ""))
if os.getenv("POSES") then -- para a foto no Blender
	local f = {}
	for _, v in ipairs(POSES_VISTAS) do
		for o, p in pairs(v.pose) do table.insert(f, table.concat({ v.nome, o, p[1], p[2], p[3], p[4], p[5], p[6] }, " ")) end
	end
	print("POSES\n" .. table.concat(f, "\n"))
end
FIM()

-- DonoNPC (v2, plan-v2 §2; design/brief-v2.md §1.5 e §2; Story: ROUBE-V2-G2): um dono parado ao lado de cada ponto
-- (rig R6 feito em código, HumanoidRootPart ancorada = sem física). Quando o carro é pego: susto (Config.DONO.SUSTO =
-- a revelação), depois persegue com Humanoid:MoveTo a Config.DONO.HZ (velocidade Faixas.velocidadeDono), desiste na
-- coleira (COLEIRA studs do ponto) e volta; se chegar a ≤ PEGA studs do carregador: atordoa ATORDOA s, o carro volta
-- ao ponto e o jogador renasce na base. Corrida, susto e "!" são do cliente (UI/Poses, UI/Ameacas), lendo os
-- atributos Remotes.ATRIBUTOS.Dono (Estado: parado|susto|persegue|volta).
--
-- Máquina de estados (tabela explícita; DonoNPC.decidir é pura e testada em tests/test_g2_dono.lua):
--   parado   --pego------------------------------------------------> susto
--   susto    --fim do susto, alvo carrega, ≤ AGGRO, vaga no orçamento--> persegue
--   susto    --fim do susto, senão----------------------------------> volta
--   persegue --distância ao alvo ≤ PEGA------------------------------> volta (ação "pegar")
--   persegue --alvo não carrega mais / passou da COLEIRA-------------> volta
--   volta    --chegou ao ponto (≤ LOOP.DONO_PRONTO) ou VOLTA_MAX------> parado
--   volta    --pego de novo---------------------------------------> susto
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Faixas = require(RS.Shared.Faixas)

local D, LOOP = Config.DONO, Config.LOOP
local DonoNPC = {}

DonoNPC.TRANSICOES = {
	parado = { susto = true },
	susto = { persegue = true, volta = true },
	persegue = { volta = true },
	volta = { parado = true, susto = true },
}

local ctx = nil
local pasta = nil
local donos = {} -- [pontoId] = { id, faixa, model, hrp, hum, origem: CFrame, estado, alvo, fimSusto, desde }
local ultimo = -math.huge

--- A transição de → para está na tabela?
function DonoNPC.pode(de: string, para: string): boolean
	return de == para or (DonoNPC.TRANSICOES[de] ~= nil and DonoNPC.TRANSICOES[de][para] == true)
end

--- Decisão pura do passo. e = { agora, fimSusto, alvoCarrega, distAlvo, distOrigem, perseguindo, desde }.
--- -> novoEstado, acao ("pegar" | nil)
function DonoNPC.decidir(estado: string, e)
	if estado == "susto" then
		if e.agora < e.fimSusto then return "susto", nil end
		if e.alvoCarrega and e.distAlvo <= D.AGGRO and e.perseguindo < D.MAX_PERSEGUINDO then return "persegue", nil end
		return "volta", nil
	elseif estado == "persegue" then
		if not e.alvoCarrega then return "volta", nil end
		if e.distAlvo <= D.PEGA then return "volta", "pegar" end
		if e.distOrigem > D.COLEIRA then return "volta", nil end
		return "persegue", nil
	elseif estado == "volta" then
		if e.distOrigem <= LOOP.DONO_PRONTO or e.agora - (e.desde or e.agora) >= LOOP.DONO_VOLTA_MAX then return "parado", nil end
		return "volta", nil
	end
	return estado, nil
end

-- ------------------------------------------------------------------ rig R6 (procedural; sem animação enviada)
local function parte(m, nome, tam, cor, mat)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.Parent = m
	return p
end
local function junta(nome, p0, p1, c0, c1)
	local j = Instance.new("Motor6D")
	j.Name = nome
	j.Part0, j.Part1 = p0, p1
	j.C0, j.C1 = c0, c1
	j.Parent = p0
	return j
end

DonoNPC.CAMISAS = {
	Color3.fromRGB(230, 70, 70), Color3.fromRGB(60, 140, 240), Color3.fromRGB(250, 190, 50), Color3.fromRGB(80, 190, 110),
	Color3.fromRGB(170, 90, 220), Color3.fromRGB(255, 130, 60),
}
DonoNPC.PELES = { Color3.fromRGB(255, 214, 170), Color3.fromRGB(224, 172, 128), Color3.fromRGB(150, 100, 70) }

--- Monta o rig R6 do dono em `cf` (pé no chão). -> Model (HumanoidRootPart ancorada)
function DonoNPC.rig(nome: string, cf: CFrame, k: number)
	local m = Instance.new("Model")
	m.Name = nome
	local camisa = DonoNPC.CAMISAS[(k - 1) % #DonoNPC.CAMISAS + 1]
	local pele = DonoNPC.PELES[(k - 1) % #DonoNPC.PELES + 1]
	local calca = Color3.fromRGB(45, 55, 90)
	local base = cf * CFrame.new(0, 3, 0)
	local hrp = parte(m, "HumanoidRootPart", Vector3.new(2, 2, 1), camisa)
	hrp.Transparency = 1
	hrp.CanCollide = true
	hrp.CFrame = base
	local torso = parte(m, "Torso", Vector3.new(2, 2, 1), camisa)
	local cabeca = parte(m, "Head", Vector3.new(2, 1, 1), pele)
	local bd, be = parte(m, "Right Arm", Vector3.new(1, 2, 1), pele), parte(m, "Left Arm", Vector3.new(1, 2, 1), pele)
	local pd, pe = parte(m, "Right Leg", Vector3.new(1, 2, 1), calca), parte(m, "Left Leg", Vector3.new(1, 2, 1), calca)
	local formaCabeca = Instance.new("SpecialMesh")
	formaCabeca.MeshType = Enum.MeshType.Head
	formaCabeca.Scale = Vector3.new(1.25, 1.25, 1.25)
	formaCabeca.Parent = cabeca
	torso.CFrame = base
	cabeca.CFrame = base * CFrame.new(0, 1.5, 0)
	bd.CFrame, be.CFrame = base * CFrame.new(1.5, 0, 0), base * CFrame.new(-1.5, 0, 0)
	pd.CFrame, pe.CFrame = base * CFrame.new(0.5, -2, 0), base * CFrame.new(-0.5, -2, 0)
	junta("RootJoint", hrp, torso, CFrame.new(), CFrame.new())
	junta("Neck", torso, cabeca, CFrame.new(0, 1, 0), CFrame.new(0, -0.5, 0))
	junta("Right Shoulder", torso, bd, CFrame.new(1, 0.5, 0), CFrame.new(-0.5, 0.5, 0))
	junta("Left Shoulder", torso, be, CFrame.new(-1, 0.5, 0), CFrame.new(0.5, 0.5, 0))
	junta("Right Hip", torso, pd, CFrame.new(0.5, -1, 0), CFrame.new(0, 1, 0))
	junta("Left Hip", torso, pe, CFrame.new(-0.5, -1, 0), CFrame.new(0, 1, 0))
	-- boné na cor da camisa (solda fixa) e rosto
	local bone = parte(m, "Bone", Vector3.new(2.1, 0.5, 2.1), camisa:Lerp(Color3.new(0, 0, 0), 0.25))
	bone.CFrame = cabeca.CFrame * CFrame.new(0, 0.55, 0)
	local aba = parte(m, "Aba", Vector3.new(1.6, 0.15, 1), camisa:Lerp(Color3.new(0, 0, 0), 0.25))
	aba.CFrame = cabeca.CFrame * CFrame.new(0, 0.38, -1.1)
	for _, extra in ipairs({ bone, aba }) do
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = cabeca, extra
		w.Parent = extra
	end
	local rosto = Instance.new("Decal")
	rosto.Name = "face"
	rosto.Texture = "rbxasset://textures/face.png"
	rosto.Face = Enum.NormalId.Front
	rosto.Parent = cabeca
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.WalkSpeed = 0
	hum.Parent = m
	m.PrimaryPart = hrp
	hrp.Anchored = true
	return m
end

local function publicar(d)
	d.model:SetAttribute("Estado", d.estado)
	d.model:SetAttribute("AlvoId", d.alvo and d.alvo.UserId or 0)
end

local function mudar(d, novo, agora)
	if novo == d.estado then return end
	assert(DonoNPC.pode(d.estado, novo), "transição inválida do dono: " .. d.estado .. " -> " .. novo)
	d.estado, d.desde = novo, agora
	if novo == "susto" then
		d.hum.WalkSpeed = 0
		if not d.hrp.Anchored then d.hum:MoveTo(d.hrp.Position) end
	elseif novo == "persegue" then
		d.hrp.Anchored = false
		pcall(function() d.hrp:SetNetworkOwner(nil) end)
		d.hum.WalkSpeed = Faixas.velocidadeDono(d.faixa)
	elseif novo == "volta" then
		d.alvo = nil
		d.hrp.Anchored = false
		d.hum.WalkSpeed = LOOP.DONO_VOLTA_VEL
		d.hum:MoveTo(d.origem.Position)
	elseif novo == "parado" then
		d.alvo = nil
		d.hum.WalkSpeed = 0
		d.hrp.Anchored = true
		d.model:PivotTo(d.origem)
	end
	publicar(d)
end

function DonoNPC.iniciar(c)
	ctx = c
	donos, ultimo = {}, -math.huge
	pasta = workspace:FindFirstChild("Donos") or Instance.new("Folder")
	pasta.Name = "Donos"
	pasta.Parent = workspace
	if ctx.arremesso and ctx.arremesso.pontos then
		for _, p in ipairs(ctx.arremesso.pontos()) do DonoNPC.criar(p) end
	end
end

--- Cria o dono parado ao lado do ponto (Config.DONO.DISTANCIA_CARRO), olhando para o carro.
function DonoNPC.criar(ponto)
	if donos[ponto.id] then return donos[ponto.id] end
	local lado = (ponto.pos and ponto.pos.X > 0) and -1 or 1
	local pe = ponto.cf * CFrame.new(lado * D.DISTANCIA_CARRO, 0, 0)
	local origem = CFrame.lookAt(pe.Position, ponto.cf.Position) * CFrame.new(0, 3, 0)
	local m = DonoNPC.rig("Dono" .. ponto.id, CFrame.lookAt(pe.Position, ponto.cf.Position), ponto.id)
	m:SetAttribute("PontoId", ponto.id)
	m.Parent = pasta
	local d = { id = ponto.id, faixa = ponto.faixa, model = m, hrp = m.PrimaryPart, hum = m:FindFirstChildOfClass("Humanoid"),
		origem = origem, estado = "parado" }
	donos[ponto.id] = d
	publicar(d)
	return d
end

--- O dono do ponto (tabela interna; testes).
function DonoNPC.de(pontoId: number) return donos[pontoId] end

--- O carro do ponto foi pego por plr: susto (Config.DONO.SUSTO) e depois perseguição.
function DonoNPC.assustar(pontoId: number, plr, agora: number)
	local d = donos[pontoId]
	if not d then return end
	if d.estado == "persegue" then mudar(d, "volta", agora) end
	if d.estado == "parado" or d.estado == "volta" then
		d.alvo, d.fimSusto = plr, agora + D.SUSTO
		mudar(d, "susto", agora)
		d.alvo = plr
		publicar(d)
	end
end

--- Quantos donos perseguem agora (orçamento: Config.DONO.MAX_PERSEGUINDO).
function DonoNPC.perseguindo(): number
	local n = 0
	for _, d in pairs(donos) do if d.estado == "persegue" then n = n + 1 end end
	return n
end

local function posDe(plr)
	local ch = plr and plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	return hrp and hrp.Position
end

--- Passo (Heartbeat, limitado a Config.DONO.HZ).
function DonoNPC.passo(agora: number)
	if agora - ultimo < 1 / D.HZ then return end
	ultimo = agora
	for _, d in pairs(donos) do
		if d.estado ~= "parado" then
			local c = d.alvo and ctx.carregar and ctx.carregar.carregando(d.alvo)
			local alvoPos = d.alvo and posDe(d.alvo)
			local aqui = d.hrp.Position
			local e = {
				agora = agora, fimSusto = d.fimSusto or agora, desde = d.desde,
				alvoCarrega = c ~= nil and c.pontoId == d.id and alvoPos ~= nil,
				distAlvo = alvoPos and (alvoPos - aqui).Magnitude or math.huge,
				distOrigem = Vector3.new(aqui.X - d.origem.Position.X, 0, aqui.Z - d.origem.Position.Z).Magnitude,
				perseguindo = DonoNPC.perseguindo() - (d.estado == "persegue" and 1 or 0),
			}
			local novo, acao = DonoNPC.decidir(d.estado, e)
			if acao == "pegar" then
				local plr = d.alvo
				ctx.carregar.devolver(plr, "dono")
				ctx.carregar.atordoar(plr, D.ATORDOA, nil, agora, "dono", true)
			end
			mudar(d, novo, agora)
			if d.estado == "persegue" and alvoPos then d.hum:MoveTo(alvoPos)
			elseif d.estado == "volta" then d.hum:MoveTo(d.origem.Position) end
		end
	end
end

--- O jogador saiu: quem o perseguia volta.
function DonoNPC.sair(plr)
	for _, d in pairs(donos) do
		if d.alvo == plr then mudar(d, "volta", ctx.agora()) end
	end
end

return DonoNPC

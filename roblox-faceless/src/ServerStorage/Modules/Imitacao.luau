-- Imitacao: ele com a aparência de um colega (Story: FACELESS-SISTEMAS; liga em Config.IMITACAO.LIGADA). Aqui ficam o corpo copiado, usado também
-- pela etapa do saguão (Modules/Reflexos), e a aparição para quem se afastou do grupo. Usa a HumanoidDescription do colega; nunca a voz nem o chat
-- de ninguém: as falas são textos do jogo e o aparelho mostra com o rótulo MENSAGEM DO JOGO. Sinais: parado, sem lanterna, sem som de passo,
-- repetindo a mesma frase.
local Imitacao = {}
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local FRASES = 3 -- imita_1..3 em Shared/Textos
local GRUPO = "Figura" -- grupo de colisão que não encosta em ninguém

local function criarGrupo()
	local PS = game:GetService("PhysicsService")
	if PS:IsCollisionGroupRegistered(GRUPO) then return end
	PS:RegisterCollisionGroup(GRUPO)
	PS:CollisionGroupSetCollidable(GRUPO, "Default", false)
	PS:CollisionGroupSetCollidable(GRUPO, GRUPO, false)
end

local function pedir(descricao) return Players:CreateHumanoidModelFromDescriptionAsync(descricao, Enum.HumanoidRigType.R15, Enum.AssetTypeVerification.Default) end
--- o personagem como está agora, sem esperar o Roblox -> Model | nil
function Imitacao.copia(plr)
	local ok, m = pcall(function()
		local ch = plr.Character
		local antes = ch.Archivable
		ch.Archivable = true
		local c = ch:Clone()
		ch.Archivable = antes
		return c
	end)
	return ok and m or nil
end
--- corpo com a aparência da pessoa: pela HumanoidDescription; se o Roblox recusar, cópia do personagem; por último um hóspede sem nada -> Model | nil, como
function Imitacao.corpo(plr)
	local ok, m = pcall(function() return pedir(plr.Character:FindFirstChildOfClass("Humanoid"):GetAppliedDescription()) end)
	if ok and m then return m, "descricao" end
	m = Imitacao.copia(plr)
	if m then return m, "copia" end
	ok, m = pcall(function() return pedir(Instance.new("HumanoidDescription")) end)
	return ok and m or nil, "neutro"
end

--- põe os pés no ponto (piso), de frente para alguém
function Imitacao.por(m, ponto, para)
	local hum, raiz = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
	local alt = hum and hum.RigType == Enum.HumanoidRigType.R15 and hum.HipHeight + raiz.Size.Y / 2 or 3
	local cf = CFrame.lookAt(ponto + Vector3.new(0, alt, 0), Vector3.new(para.X, ponto.Y + alt, para.Z))
	m:PivotTo(cf * raiz.CFrame:ToObjectSpace(m:GetPivot()))
	return raiz
end
--- deixa o corpo de pé no mundo: raiz presa, sem colisão, sem nome em cima, sem scripts; a etiqueta Reflexo faz cada cliente animar e iluminar -> raiz
function Imitacao.figura(m, ponto, para)
	criarGrupo()
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanTouch, p.CanQuery, p.CollisionGroup = false, false, false, GRUPO
			p.Anchored = p.Name == "HumanoidRootPart"
		elseif p:IsA("LuaSourceContainer") or p:IsA("Sound") or p:IsA("ForceField") or p:IsA("ProximityPrompt") then p:Destroy() end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType, hum.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff -- sem nome: é um dos sinais
		hum.EvaluateStateMachine = false -- não anda nem cai
	end
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	require(script.Parent.Jogadores).feixe(m, false)
	for k, v in pairs({ Estado = "vivo", Bateria = 100, Lanterna = false, Agachado = false }) do m:SetAttribute(k, v) end
	CollectionService:AddTag(m, "Reflexo")
	return Imitacao.por(m, ponto, para)
end
--- põe a figura pronta no mundo. O Humanoid religa a colisão do tronco bem nessa hora (medido no Roblox): desliga de novo
function Imitacao.mostrar(m, pasta)
	m.Parent = pasta
	for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide, p.CanQuery = false, false end end
end
--- o rosto some: uma casca lisa por cima da cabeça (o cabelo fica)
function Imitacao.alisar(m)
	local cab = m:FindFirstChild("Head")
	if not cab then return nil end
	for _, d in ipairs(cab:GetChildren()) do if d:IsA("Decal") then d:Destroy() end end
	local c = Instance.new("Part")
	c.Name, c.Shape, c.Material, c.Color = "RostoLiso", Enum.PartType.Ball, Enum.Material.SmoothPlastic, Color3.fromRGB(198, 186, 170)
	c.CanCollide, c.CanQuery, c.CanTouch, c.Massless = false, false, false, true
	local s = cab.Size
	c.Size = Vector3.new(1, 1, 1) * math.max(s.X, s.Y, s.Z)
	local forma = Instance.new("SpecialMesh") -- oval, um pouco maior que a cabeça
	forma.MeshType, forma.Scale = Enum.MeshType.Sphere, Vector3.new(s.X, s.Y, s.Z) / c.Size.X * 1.09
	forma.Parent = c
	c.CFrame = cab.CFrame
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = cab, c
	w.Parent = c
	c.Parent = m
	return c
end

--- quem está mais isolado e o colega mais distante dessa pessoa -> vítima, copiado (nil = ninguém está sozinho o bastante)
function Imitacao.escolher(alvos, C)
	local vitima, copia, maior = nil, nil, C.ISOLADO
	for _, a in ipairs(alvos) do
		local perto, longe, quem = math.huge, -1, nil
		for _, b in ipairs(alvos) do
			if b ~= a then
				local d = (a.pos - b.pos).Magnitude
				perto = math.min(perto, d)
				if d > longe then longe, quem = d, b end
			end
		end
		if quem and not a.escondido and perto > maior then vitima, copia, maior = a, quem, perto end
	end
	return vitima, copia
end

--- o ponto mais distante que a vítima enxerga, dentro do alcance -> Vector3 | nil
function Imitacao.lugar(vitima, pontos, C, linha)
	local melhor, maior = nil, C.DIST[1]
	for _, p in ipairs(pontos) do
		local d = (p - vitima.pos).Magnitude
		if d > maior and d <= C.DIST[2] and math.abs(p.Y - vitima.pos.Y) < 6 and linha(vitima.pos + Vector3.new(0, 2, 0), p + Vector3.new(0, 4, 0)) then melhor, maior = p, d end
	end
	return melhor
end

--- ctx = { agora, rng, spawn, alvos(), porId(id), pontos = { Vector3 }, pasta, linha(a, b), enviar(id, ev), provocar(), quieto() (a etapa do saguão está no ar),
---   vestir(plr, figura), corpo(plr) (testes) }
function Imitacao.criar(ctx)
	local C = Config.IMITACAO
	local S = { ativa = nil, proxima = ctx.agora() + C.PAUSA, diag = { vezes = 0, descobertas = 0, falhas = 0 } }
	local corpo = ctx.corpo or Imitacao.corpo
	local vestir = ctx.vestir or function() return false end
	local function falar() ctx.enviar(S.ativa.vitima, { tipo = "imitacao", id = S.ativa.copia, i = S.ativa.frase }) end
	function S.sumir(motivo)
		local a = S.ativa
		if not a then return end
		S.ativa, S.proxima = nil, ctx.agora() + C.PAUSA
		a.modelo:Destroy()
		if motivo == "perto" then
			S.diag.descobertas = S.diag.descobertas + 1
			ctx.provocar()
		end
	end
	--- põe a cópia em pé no ponto, virada para a vítima
	function S.aparecer(vitima, copia, ponto)
		local plr = ctx.porId(copia.id)
		local ok, m = pcall(corpo, plr)
		if not ok or not m then
			S.diag.falhas = S.diag.falhas + 1
			return false
		end
		vestir(plr, m) -- com o uniforme do colega, se ele estiver de uniforme
		Imitacao.figura(m, ponto, vitima.pos)
		m.Name = "Imitacao"
		S.ativa = { modelo = m, vitima = vitima.id, copia = copia.id, ponto = ponto, ate = ctx.agora() + C.DUR, fala = ctx.agora() + C.REPETE, frase = math.floor(ctx.rng() * FRASES) + 1 }
		Imitacao.mostrar(m, ctx.pasta)
		S.diag.vezes = S.diag.vezes + 1
		falar()
		return true
	end
	--- 10 Hz
	function S.passo()
		if not C.LIGADA then return end
		local agora, alvos = ctx.agora(), ctx.alvos()
		local a = S.ativa
		if ctx.quieto and ctx.quieto() then return S.sumir("etapa") end
		if a then
			local v = nil
			for _, x in ipairs(alvos) do
				if x.id == a.vitima then v = x elseif (x.pos - a.ponto).Magnitude < C.PERTO * 2 then return S.sumir("gente") end -- outra pessoa veria os dois
			end
			if not v or agora > a.ate then return S.sumir("tempo") end
			if (v.pos - a.ponto).Magnitude < C.PERTO then return S.sumir("perto") end
			a.modelo:SetAttribute("Olhar", (v.pos - a.ponto - Vector3.new(0, 3, 0)).Unit) -- vira o corpo inteiro, sem dar um passo
			if agora > a.fala then
				a.fala = agora + C.REPETE
				falar() -- a mesma frase, igualzinha
			end
			return
		end
		if agora < S.proxima or #alvos < 2 then return end
		S.proxima = agora + 5
		local vitima, copia = Imitacao.escolher(alvos, C)
		local ponto = vitima and Imitacao.lugar(vitima, ctx.pontos, C, ctx.linha)
		if ponto then ctx.spawn(function() S.aparecer(vitima, copia, ponto) end) end
	end
	return S
end

return Imitacao

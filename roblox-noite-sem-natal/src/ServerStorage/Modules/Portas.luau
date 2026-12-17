-- NOITE SEM NATAL: portas articuladas das casas (Story: NOITE-FATIA). Giram na dobradiça do *_info.json (folha visível +
-- caixa de colisão juntas), abrem para o lado de "abre_para". Jogadores usam o ProximityPrompt (faz barulho); o Sombra
-- abre ao passar. PathfindingModifier PassThrough: o caminho atravessa portas fechadas (ele abre ao chegar).
local Portas = {}
Portas.ABERTA = math.rad(100)
Portas.VEL = 3.2 -- rad/s
Portas.lista = {}
Portas.aoMudar = nil -- function(porta, quem) (barulho)

function Portas.registrar(b, info, visual, colisao, pasta)
	local h = info.dobradica
	local c = info.centro
	local d0 = Vector3.new(c.X - h.X, 0, c.Z - h.Z)
	local sinal = 1
	local giro = CFrame.Angles(0, math.pi / 2, 0) * d0
	if (giro - d0):Dot(info.abre) < 0 then sinal = -1 end
	local e = { id = b.id .. "/" .. info.nome, casa = b.id, dobradica = h, centro = c, fora = info.fora, dentro = info.dentro,
		ang = 0, alvo = 0, sinal = sinal, partes = {} }
	local base = CFrame.new(h)
	for _, p in ipairs({ visual, colisao }) do
		if p then table.insert(e.partes, { p = p, rel = base:ToObjectSpace(p.CFrame) }) end
	end
	if colisao then
		colisao.Name = "PortaColisao"
		local mod = Instance.new("PathfindingModifier")
		mod.Label = "Porta"
		mod.PassThrough = true
		mod.Parent = colisao
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "PromptPorta"
		pr.ActionText = "Abrir"
		pr.ObjectText = "Porta"
		pr.HoldDuration = 0
		pr.MaxActivationDistance = 8
		pr.RequiresLineOfSight = true -- primeira pessoa: só a porta que se vê
		pr.Style = Enum.ProximityPromptStyle.Custom
		pr.Parent = colisao
		e.prompt = pr
		colisao:SetAttribute("Porta", e.id)
	end
	table.insert(Portas.lista, e)
	return e
end

local function aplicar(e)
	local base = CFrame.new(e.dobradica) * CFrame.Angles(0, e.sinal * e.ang, 0)
	for _, it in ipairs(e.partes) do it.p.CFrame = base * it.rel end
end

function Portas.alternar(e, quem)
	e.vel = nil
	e.alvo = e.alvo > 0 and 0 or Portas.ABERTA
	if e.prompt then e.prompt.ActionText = e.alvo > 0 and "Fechar" or "Abrir" end
	if Portas.aoMudar then Portas.aoMudar(e, quem) end
end

function Portas.abrir(e, quem)
	if e.alvo == 0 then Portas.alternar(e, quem) return true end
	return false
end

function Portas.aberta(e) return e.alvo > 0 end

--- NOITE-MEDO: a porta fechada abre DEVAGAR sozinha (rangido lento no cliente); vel em rad/s
function Portas.abrirDevagar(e, quem, vel)
	if e.alvo ~= 0 then return false end
	Portas.alternar(e, quem)
	e.vel = vel or 0.35
	return true
end

--- anima as portas (Heartbeat)
function Portas.passo(dt)
	for _, e in ipairs(Portas.lista) do
		if e.ang ~= e.alvo then
			local d = e.alvo - e.ang
			local s = (e.vel or Portas.VEL) * dt
			e.ang = math.abs(d) <= s and e.alvo or e.ang + (d > 0 and s or -s)
			aplicar(e)
		end
	end
end

--- portas fechadas perto de pos (ordenadas)
function Portas.fechadasPerto(pos, raio)
	local t = {}
	for _, e in ipairs(Portas.lista) do
		if e.alvo == 0 then
			local d = (Vector3.new(e.centro.X, pos.Y, e.centro.Z) - pos).Magnitude
			if d <= raio then table.insert(t, { e, d }) end
		end
	end
	table.sort(t, function(a, b) return a[2] < b[2] end)
	local r = {}
	for i, x in ipairs(t) do r[i] = x[1] end
	return r
end

function Portas.porId(id)
	for _, e in ipairs(Portas.lista) do if e.id == id then return e end end
	return nil
end

--- todas fechadas na hora (reinício da rodada); algumas entreabertas dão vida à vila
function Portas.reiniciar(rng)
	for _, e in ipairs(Portas.lista) do
		e.alvo = (rng and rng() < 0.2) and Portas.ABERTA * 0.35 or 0
		e.ang = e.alvo
		if e.prompt then e.prompt.ActionText = e.alvo > 0 and "Fechar" or "Abrir" end
		aplicar(e)
	end
end

function Portas._reiniciar() Portas.lista = {} Portas.aoMudar = nil end

return Portas

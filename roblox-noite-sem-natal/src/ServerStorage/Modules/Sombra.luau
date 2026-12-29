-- NOITE SEM NATAL: O Sombra no servidor (Story: NOITE-FATIA). Monta o rig enviado (giro desfeito, escala, olhos Neon +
-- luz vermelha, máscaras variantes, saco nas costas, sino no cinto), roda a IA a 10 Hz (Shared/SombraIA + Percepcao) e
-- anda de forma cinemática no Heartbeat pelos waypoints do PathfindingService (recalcula na perseguição; preso ->
-- recalcula, depois pula para o próximo ponto). Abre portas no caminho. A animação dos ossos é do cliente
-- (Sombra.client, Bone.Transform) a partir dos atributos Estado/Vel/Acao/Mascara do modelo.
local Sombra = {}
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local IA = require(RS.Shared.SombraIA)
local Percepcao = require(RS.Shared.Percepcao)
local Mapa = require(RS.Shared.Mapa)
local Ids = require(RS.Shared.Ids)
local AnimSombra = require(RS.Shared.AnimSombra)
local Presenca = require(RS.Shared.Presenca)

local function silhuetaReserva(m)
	-- reserva de Parts se a malha não carregar: figura alta e curvada, casaco vinho, máscara de porcelana
	local function p(nome, tam, cf, cor, mat)
		local x = Instance.new("Part")
		x.Name, x.Size, x.CFrame, x.Color, x.Material, x.Anchored = nome, tam, cf, cor, mat or Enum.Material.SmoothPlastic, true
		x.Parent = m
		return x
	end
	local raiz = p("RootPart", Vector3.new(2, 2, 1), CFrame.new(0, 3.5, 0), Color3.new(), nil)
	raiz.Transparency = 1
	p("Casaco", Vector3.new(3, 5, 1.6), CFrame.new(0, 4.2, 0.2) * CFrame.Angles(-0.25, 0, 0), Color3.fromRGB(70, 18, 26), Enum.Material.Fabric)
	p("Sombra_Pelo", Vector3.new(2.4, 2.6, 1.6), CFrame.new(0, 1.4, 0), Color3.fromRGB(14, 14, 16), Enum.Material.Fabric)
	p("Sombra_Mascara", Vector3.new(1.2, 1.5, 0.4), CFrame.new(0, 7.1, -1.2), Color3.fromRGB(230, 222, 210), Enum.Material.SmoothPlastic)
	p("Sombra_Olhos", Vector3.new(0.8, 0.15, 0.1), CFrame.new(0, 7.35, -1.42), Color3.fromRGB(255, 30, 30), Enum.Material.Neon)
	return raiz
end

--- monta o modelo em cf -> Model, info
function Sombra.montar(raiz, Modelos, cf)
	local S = Config.SOMBRA
	local m = Modelos and Modelos.colocar("sombra_corpo", cf, raiz, "Sombra")
	local info = { malha = m ~= nil, ossos = 0, partes = 0, mascaras = {}, saco = false }
	if not m then
		m = Instance.new("Model")
		m.Name = "Sombra"
		m.Parent = raiz
		silhuetaReserva(m)
		pcall(function() m.WorldPivot = cf end)
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CFrame = cf * d.CFrame end end
	end
	pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)
	-- máscaras variantes (o corpo já tem a costurada em Sombra_Mascara) e o saco, no mesmo referencial do corpo
	for _, k in ipairs({ "rasgando", "mandibula", "quebrada" }) do
		local mm = Modelos and Modelos.colocar("mascara_" .. k, cf, m, "Mascara_" .. k)
		if mm then
			for _, d in ipairs(mm:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Name = "MascaraVariante_" .. k
					d.Transparency = 1
					d:SetAttribute("SegueOsso", "Head")
				end
			end
			info.mascaras[k] = true
		end
	end
	local saco = Modelos and Modelos.colocar("saco", cf * CFrame.new(0, 3.3, 1.35) * CFrame.Angles(0.35, 0.2, 0), m, "Saco")
	if saco then
		info.saco = true
		for _, d in ipairs(saco:GetDescendants()) do if d:IsA("BasePart") then d:SetAttribute("SegueOsso", "UpperTorso") end end
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			info.partes += 1
		elseif d:IsA("Bone") then
			info.ossos = info.ossos + 1
		end
	end
	-- NOITE-SOMBRA-V3: luz só nos olhos (Neon + PointLight pequena), brilho das rachaduras desligado (a lanterna acende no
	-- cliente), aro frio da lua como contorno; o corpo nunca é iluminado por ele mesmo
	local LZ = Presenca.luzes(Config.PRESENCA)
	local function aplicar(inst, props) for k, v in pairs(props) do inst[k] = v end return inst end
	local olhos = m:FindFirstChild("Sombra_Olhos", true)
	if olhos then
		olhos.Material, olhos.Color = Enum.Material.Neon, LZ.olhos.Color
		olhos.CastShadow = false
		aplicar(Instance.new("PointLight"), LZ.olhos).Parent = olhos
	end
	local masc = m:FindFirstChild("Sombra_Mascara", true)
	if masc then aplicar(Instance.new("PointLight"), LZ.mascara).Parent = masc end
	local hl = aplicar(Instance.new("Highlight"), LZ.contorno)
	pcall(function() hl.DepthMode = Enum.HighlightDepthMode.Occluded end)
	hl.Adornee, hl.Parent = m, m
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("MeshPart") and d.Name:sub(1, 7) == "Sombra_" and d ~= olhos then d.CastShadow = true end
	end
	local root = m:FindFirstChild("RootPart", true)
	if not root then
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("Part") then root = d break end
		end
	end
	info.raiz = root and root.Name or nil
	if math.abs(S.ESCALA - 1) > 1e-3 then pcall(function() m:ScaleTo(S.ESCALA) end) end
	local som = Instance.new("Sound")
	som.Name = "Sino"
	-- sino no cinto: 3D no corpo, em loop; o volume cai com a distância (InverseTapered), então fica mais alto perto dele
	som.SoundId = (Ids.sons.sino or 0) ~= 0 and ("rbxassetid://" .. Ids.sons.sino) or ""
	som.Looped, som.Volume = true, 0.9
	som.RollOffMinDistance, som.RollOffMaxDistance = 8, 150
	pcall(function() som.RollOffMode = Enum.RollOffMode.InverseTapered end)
	som.Parent = root or m
	if som.SoundId ~= "" then som.Playing = true end
	-- aviso do rastejar (servidor toca ao cair de quatro: todos ouvem de onde ele está)
	local av = Instance.new("Sound")
	av.Name = "AvisoRastejar"
	av.SoundId = (Ids.sons.aviso_rastejar or 0) ~= 0 and ("rbxassetid://" .. Ids.sons.aviso_rastejar) or ""
	av.Volume, av.RollOffMinDistance, av.RollOffMaxDistance = Config.PRESENCA.SONS.AVISO, 10, 160
	pcall(function() av.RollOffMode = Enum.RollOffMode.InverseTapered end)
	av.Parent = root or m
	m:SetAttribute("Estado", "IDLE")
	m:SetAttribute("Mascara", "costurada")
	m:SetAttribute("Vel", 0)
	m:SetAttribute("Acao", "")
	m:SetAttribute("Rastejar", false)
	return m, info
end

--- ctx = { raiz, Modelos, Portas, Esconderijos, agora, rng, alvos() -> { {id, pos, lanterna, correndo, escondido, ignorar} },
---   ruidos() -> {...}, alvoValido(id), aoPegar(id), aoChecar(spot, viu, devolver), portaoAberto(), caminho(a, b) -> {Vector3}|nil,
---   linha(a, b) -> bool, chao(pos) -> y|nil, sincrono = bool (testes) }
function Sombra.criar(ctx)
	local C = Config.SOMBRA
	local S = { diag = { ticks = 0, caminhos = 0, falhas = 0, presos = 0, portas = 0, pegou = 0, checou = 0, estados = {} } }
	local inicio = Vector3.new(0, 0, -56)
	S.modelo, S.info = Sombra.montar(ctx.raiz, ctx.Modelos, CFrame.new(inicio))
	S.pos, S.yaw = inicio, 0
	S.ia = IA.nova(C, ctx.agora(), ctx.rng)
	S.waypoints, S.wi, S.destino, S.rota = {}, 1, nil, nil
	S.token, S.vel, S.acao, S.pausaAte, S.ultimoCalc = 0, 0, "", 0, -math.huge
	S.checouPendente, S.cmd = nil, { estado = "IDLE", vel = 0 }
	S.preso = { t = 0, pos = inicio, n = 0 }
	S.congelado = false
	S.rastejo = Presenca.novoRastejo()

	local function setAttr(k, v) if S.modelo:GetAttribute(k) ~= v then S.modelo:SetAttribute(k, v) end end

	local function mascara(k)
		setAttr("Mascara", k)
		local base = S.modelo:FindFirstChild("Sombra_Mascara", true)
		if base then base.Transparency = (k == "costurada") and 0 or 1 end
		for _, v in ipairs({ "rasgando", "mandibula", "quebrada" }) do
			for _, d in ipairs(S.modelo:GetDescendants()) do
				if d.Name == "MascaraVariante_" .. v then d.Transparency = (k == v) and 0 or 1 end
			end
		end
	end

	function S.irPara(dest)
		S.token += 1
		local tk = S.token
		S.destino = dest
		S.ultimoCalc = ctx.agora()
		local origem = S.pos
		local function calc()
			local ok, pts = pcall(ctx.caminho, origem, dest)
			if tk ~= S.token then return end
			S.diag.caminhos += 1
			if ok and pts and #pts > 0 then
				S.waypoints, S.wi = pts, 1
			else
				S.diag.falhas += 1
				S.waypoints, S.wi = { dest }, 1 -- reserva: linha reta (o recálculo de "preso" cuida do resto)
			end
		end
		if ctx.sincrono then calc() else
			S.waypoints, S.wi = { dest }, 1 -- anda em direção ao destino enquanto o caminho é calculado
			task.spawn(calc)
		end
	end

	local function noRua(pos)
		local best, bd = nil, math.huge
		local aberto = ctx.portaoAberto and ctx.portaoAberto()
		for _, n in ipairs(Mapa.nosRua()) do
			if aberto or not n.norte then
				local d = (n.pos - pos).Magnitude
				if d < bd then best, bd = n.pos, d end
			end
		end
		return best or inicio
	end
	S.noRua = noRua

	--- nova ronda: rua ou casa (porta de fora -> dentro -> cômodo -> dentro -> fora)
	function S.novaRonda()
		local rng = ctx.rng
		local aberto = ctx.portaoAberto and ctx.portaoAberto()
		-- NOITE-MEDO: às vezes a ronda passa pela casa do último esconderijo usado
		local lembra = S.ia and S.ia.lembrar
		if lembra and rng() < Config.ESPREITA.RONDA_LEMBRA then
			for _, b in ipairs(Mapa.construcoes()) do
				if b.id == lembra:match("^[^/]+") and (aberto or not b.norte) then
					local porta = Mapa.portas(b)[1]
					for _, sp in ipairs(Mapa.esconderijos(b)) do
						if sp.id == lembra then return { porta.fora, porta.dentro, sp.entrada, porta.dentro, porta.fora }, b.id end
					end
				end
			end
		end
		if rng() < C.ENTRAR_CASA then
			local cons = {}
			for _, b in ipairs(Mapa.construcoes()) do if aberto or not b.norte then table.insert(cons, b) end end
			local b = cons[math.floor(rng() * #cons) + 1]
			local porta = Mapa.portas(b)[1]
			local pts = Mapa.pontosCasa(b)
			local alvo = pts[math.floor(rng() * #pts) + 1]
			return { porta.fora, porta.dentro, alvo.pos, porta.dentro, porta.fora }, b.id
		end
		local nos = {}
		for _, n in ipairs(Mapa.nosRua()) do
			if (aberto or not n.norte) and (n.pos - S.pos).Magnitude > 25 then table.insert(nos, n.pos) end
		end
		return { nos[math.floor(rng() * #nos) + 1] or inicio }, "rua"
	end

	local function chegou(dest)
		if not dest then return false end
		local d = dest - S.pos
		return Vector3.new(d.X, 0, d.Z).Magnitude <= C.CHEGOU and math.abs(d.Y) < 7
	end

	--- NOITE-MEDO: aparição (vigiar numa janela / susto atrás do jogador / bater na janela): a IA pausa, o corpo vai
	--- para cf com o sino mudo e volta para onde estava em sumir() ou no fim de `ate` (some = volta, sem ninguém ver)
	function S.aparecer(cf, modo, ate)
		if S.congelado or S.pegando or S.aparicao then return false end
		S.aparicao = { modo = modo, ate = ate, pos = S.pos, yaw = S.yaw, inicio = ctx.agora() }
		S.token += 1
		S.waypoints, S.wi, S.destino, S.rota, S.vel = {}, 1, nil, nil, 0
		S.modelo:PivotTo(cf)
		S.rastejo.ativo = false
		setAttr("Rastejar", false)
		setAttr("Vel", 0)
		setAttr("Agachar", 0)
		setAttr("Acao", modo)
		setAttr("Silencioso", true)
		mascara(modo == "vigiar" and "costurada" or "mandibula")
		S.diag.aparicoes = (S.diag.aparicoes or 0) + 1
		return true
	end
	function S.sumir()
		local a = S.aparicao
		if not a then return false end
		S.aparicao = nil
		S.pos, S.yaw = a.pos, a.yaw
		S.modelo:PivotTo(S.cf())
		setAttr("Acao", "")
		setAttr("Silencioso", false)
		return true
	end
	--- cabeça do Sombra no mundo (para "alguém está olhando?")
	function S.cabeca() return S.modelo:GetPivot() * Vector3.new(0, C.VISAO.ALTURA_OLHO * C.ESCALA, 0) end

	--- um tique da IA (10 Hz)
	function S.tique()
		if S.congelado then return S.cmd end
		local agora = ctx.agora()
		if S.aparicao then
			if agora <= S.aparicao.ate then return S.cmd end
			S.sumir()
		end
		if S.pegando then
			if agora <= S.pegando.ate then return S.cmd end
			S.soltar() -- trava de segurança: a sequência "pegou" passou do limite
		end
		S.diag.ticks += 1
		local olho = S.pos + Vector3.new(0, C.VISAO.ALTURA_OLHO * C.ESCALA, 0)
		local look = Vector3.new(-math.sin(S.yaw), 0, -math.cos(S.yaw))
		local vistos = {}
		local alvos = ctx.alvos()
		local porId = {}
		for _, a in ipairs(alvos) do
			porId[a.id] = a
			local taxa, dist = Percepcao.taxaVisao(olho, look, a, C, ctx.linha)
			if taxa > 0 then table.insert(vistos, { id = a.id, pos = a.pos, dist = dist, taxa = taxa }) end
		end
		local e = { vistos = vistos, ruido = Percepcao.ouvir(S.pos, ctx.ruidos(), C, ctx.linha),
			esconderijos = function(c, r) return ctx.Esconderijos.perto(c, r) end, checou = S.checouPendente, espreitar = S.espreita }
		S.checouPendente = nil
		local m = S.ia
		if m.alvo then
			local a = porId[m.alvo]
			e.alvoValido = ctx.alvoValido(m.alvo)
			if a and a.escondido then
				e.alvoEscondido, e.viuEsconder = a.escondido, (agora - m.ultimaVez) < 1.2
			end
		end
		-- chegada: ronda com várias pernas
		local est = m.estado
		if est == "PATROL" then
			if S.rota and chegou(S.destino) then
				table.remove(S.rota, 1)
				if #S.rota > 0 then S.irPara(S.rota[1]) else S.rota = nil e.chegou = true end
			end
		else
			e.chegou = chegou(S.destino) or (#S.waypoints > 0 and S.wi > #S.waypoints and S.destino ~= nil)
		end
		local antes = m.estado
		local c = IA.passo(m, e, C, agora, ctx.rng)
		S.cmd = c
		if c.estado ~= antes then
			table.insert(S.diag.estados, c.estado)
			S.destino, S.rota, S.waypoints = nil, nil, {}
		end
		if c.patrulhar and not S.rota then
			S.rota = S.novaRonda()
			S.irPara(S.rota[1])
		elseif c.voltar and not S.destino then
			S.irPara(noRua(S.pos))
		elseif c.destino then
			local mudou = not S.destino or (c.destino - S.destino).Magnitude > 4
			local repath = c.estado == "CHASE" and agora - S.ultimoCalc >= C.REPATH and S.destino and (c.destino - S.destino).Magnitude > 1.5
			if mudou or repath then
				if c.estado == "CHASE" and (c.destino - S.pos).Magnitude < 18 and ctx.linha(S.pos + Vector3.new(0, 3, 0), c.destino + Vector3.new(0, 1, 0)) then
					S.token += 1
					S.destino, S.waypoints, S.wi, S.ultimoCalc = c.destino, { c.destino }, 1, agora -- perto e à vista: direto
				else
					S.irPara(c.destino)
				end
			end
		end
		if c.pegar then
			S.diag.pegou += 1
			S.acao, S.pausaAte = "pegar", agora + C.PEGAR_PAUSA
			ctx.aoPegar(c.pegar)
			if S.pegando then return c end -- a sequência "pegou" (Modules/Pegada) assumiu o corpo
		end
		if c.checar then
			S.diag.checou += 1
			S.acao = "procurar"
			ctx.aoChecar(c.checar, c.viu, function(resultado) S.checouPendente = { resultado = resultado } end)
		end
		-- portas fechadas no caminho
		if c.vel > 0 then
			for _, porta in ipairs(ctx.Portas.fechadasPerto(S.pos, C.PORTA_DIST)) do
				local alvo = S.waypoints[S.wi] or S.destino
				local paraPorta = porta.centro - S.pos
				local dir = alvo and (alvo - S.pos) or look
				if Vector3.new(paraPorta.X, 0, paraPorta.Z).Unit:Dot(Vector3.new(dir.X, 0, dir.Z).Unit) > 0.2 then
					ctx.Portas.abrir(porta, "sombra")
					S.diag.portas += 1
					S.acao, S.pausaAte = "porta", agora + 0.7
					break
				end
			end
		end
		if agora >= S.pausaAte and (S.acao == "porta" or S.acao == "pegar") then S.acao = "" end
		if not c.checar and S.acao == "procurar" and not m.checando then S.acao = "" end
		-- NOITE-SOMBRA-V3: perseguição de quatro (só postura: a velocidade é a mesma do comando da IA)
		local alvoP = m.alvo and porId[m.alvo]
		local _, ev = Presenca.rastejar(S.rastejo, { estado = c.estado, dist = alvoP and (alvoP.pos - S.pos).Magnitude or nil,
			telegrafo = c.telegrafo, agachar = S.modelo:GetAttribute("Agachar") or 0, pegando = S.pegando ~= nil, aparicao = S.aparicao ~= nil },
			Config.PRESENCA, agora, ctx.rng)
		if ev == "entrar" then
			S.diag.rastejos = (S.diag.rastejos or 0) + 1
			local av = S.modelo:FindFirstChild("AvisoRastejar", true)
			if av and av.SoundId ~= "" then av:Play() end
		end
		setAttr("Rastejar", S.rastejo.ativo)
		mascara(S.rastejo.ativo and "quebrada" or c.mascara)
		setAttr("Estado", c.estado)
		local ac = (c.olhar and S.acao == "") and "olhar" or S.acao
		if c.telegrafo then ac = "rasgar" elseif c.congelar then ac = "espiar" end -- NOITE-MEDO: aviso da arrancada; olhado na espreita
		setAttr("Acao", ac)
		setAttr("Sino", c.telegrafo and 2.2 or (c.arranque and 1.6 or 1)) -- sino acelerado no aviso (cliente: PlaybackSpeed)
		workspace:SetAttribute("SombraEstado", c.estado)
		workspace:SetAttribute("SombraTensao", c.tensao)
		return c
	end

	--- movimento cinemático (Heartbeat)
	function S.passo(dt)
		if S.congelado or S.pegando or S.aparicao then return end
		local agora = ctx.agora()
		local c = S.cmd
		local vel = (agora < S.pausaAte) and 0 or (c.vel or 0)
		local alvo = S.waypoints[S.wi]
		local andou = 0
		if vel > 0 and alvo then
			local d = alvo - S.pos
			local plano = Vector3.new(d.X, 0, d.Z)
			if plano.Magnitude < 1.0 then
				S.wi += 1
			else
				local dir = plano.Unit
				local passo = math.min(vel * dt, plano.Magnitude)
				local novo = S.pos + dir * passo
				if novo.Z > C.LIMITE_Z_SUL then novo = Vector3.new(novo.X, novo.Y, C.LIMITE_Z_SUL) end
				local y = ctx.chao and ctx.chao(novo + Vector3.new(0, 4, 0)) or nil
				if not y or math.abs(y - S.pos.Y) > 4.5 then y = S.pos.Y + math.clamp(alvo.Y - S.pos.Y, -passo, passo) end
				andou = passo
				S.pos = Vector3.new(novo.X, y, novo.Z)
				local yawAlvo = math.atan2(-dir.X, -dir.Z)
				local dy = (yawAlvo - S.yaw + math.pi) % (2 * math.pi) - math.pi
				S.yaw += math.clamp(dy, -C.GIRO * dt, C.GIRO * dt)
			end
		end
		S.vel = dt > 0 and andou / dt or 0
		-- preso: andando sem sair do lugar
		S.preso.t += dt
		if S.preso.t >= C.PRESO.JANELA then
			local moveu = (S.pos - S.preso.pos).Magnitude
			if vel > 0 and alvo and moveu < C.PRESO.DIST then
				S.preso.n += 1
				S.diag.presos += 1
				if S.preso.n >= C.PRESO.TENTATIVAS then
					-- desencalha: pula para o waypoint seguinte
					S.pos = Vector3.new(alvo.X, alvo.Y, alvo.Z)
					S.wi += 1
					S.preso.n = 0
				elseif S.destino then
					S.irPara(S.destino)
				end
			else
				S.preso.n = 0
			end
			S.preso.t, S.preso.pos = 0, S.pos
		end
		S.modelo:PivotTo(CFrame.new(S.pos) * CFrame.Angles(0, S.yaw, 0))
		local v = math.floor(S.vel * 10 + 0.5) / 10
		if S.modelo:GetAttribute("Vel") ~= v then S.modelo:SetAttribute("Vel", v) end
		-- curva-se ao passar por uma porta (o vão tem ~8 studs; ele tem ~8,5): 0..1 para a AnimSombra do cliente
		local dmin = math.huge
		for _, e in ipairs(ctx.Portas and ctx.Portas.lista or {}) do
			if math.abs(e.centro.Y - S.pos.Y) < 8 then dmin = math.min(dmin, (Vector3.new(e.centro.X, 0, e.centro.Z) - Vector3.new(S.pos.X, 0, S.pos.Z)).Magnitude) end
		end
		local ag = math.floor(AnimSombra.agachamento(dmin, C.AGACHAR.DIST) * 10 + 0.5) / 10
		if S.modelo:GetAttribute("Agachar") ~= ag then S.modelo:SetAttribute("Agachar", ag) end
	end

	--- CFrame dos pés (olhando para -Z do modelo)
	function S.cf() return CFrame.new(S.pos) * CFrame.Angles(0, S.yaw, 0) end

	--- "pegou" (Story: NOITE-PEGOU): para, vira para a vítima, máscara da mandíbula; IA pausada até soltar() ou `ate`
	function S.agarrar(alvoPos, ate)
		if S.aparicao then S.sumir() end
		if S.congelado or S.pegando then return false end
		local d = alvoPos - S.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude > 0.1 then S.yaw = math.atan2(-d.X, -d.Z) end
		S.pegando = { ate = ate }
		S.token += 1
		S.waypoints, S.wi, S.destino, S.rota, S.vel = {}, 1, nil, nil, 0
		S.diag.pegadas = (S.diag.pegadas or 0) + 1
		S.modelo:PivotTo(S.cf())
		S.rastejo.ativo = false
		setAttr("Rastejar", false)
		mascara("mandibula")
		setAttr("Vel", 0)
		setAttr("Agachar", 0)
		S.fasePegada("agarrar")
		workspace:SetAttribute("SombraEstado", "PEGANDO")
		workspace:SetAttribute("SombraTensao", 3)
		return true
	end
	--- fase da animação do cliente (AnimSombra): "agarrar" | "morder" | "soltar"; PegarFase = início no relógio do servidor
	function S.fasePegada(nome)
		setAttr("Acao", nome)
		S.modelo:SetAttribute("PegarFase", ctx.agora())
	end
	--- devolve o corpo à IA (que já está em RETURN/SEARCH) depois de uma pausa curta
	function S.soltar()
		if not S.pegando then return false end
		S.pegando = nil
		local agora = ctx.agora()
		S.acao, S.pausaAte = "", agora + Config.PEGOU.PAUSA
		S.ia.pausaAte = math.max(S.ia.pausaAte or 0, S.pausaAte)
		setAttr("Acao", "")
		return true
	end

	function S.reiniciar(pos)
		S.congelado = false
		S.pegando = nil
		S.aparicao, S.espreita = nil, nil
		S.rastejo = Presenca.novoRastejo()
		setAttr("Rastejar", false)
		setAttr("Silencioso", false)
		S.pos, S.yaw = pos or inicio, 0
		S.ia = IA.nova(C, ctx.agora(), ctx.rng)
		S.token += 1
		S.waypoints, S.wi, S.destino, S.rota, S.acao, S.pausaAte = {}, 1, nil, nil, "", 0
		S.cmd = { estado = "IDLE", vel = 0 }
		S.modelo:PivotTo(CFrame.new(S.pos))
		mascara("costurada")
		setAttr("Estado", "IDLE")
	end

	--- cena final: parado no telhado da igreja olhando para a praça
	function S.cena(cf)
		S.congelado = true
		S.pegando = nil
		S.aparicao, S.espreita = nil, nil
		setAttr("Silencioso", false)
		S.modelo:PivotTo(cf)
		setAttr("Estado", "IDLE")
		setAttr("Acao", "olhar")
		setAttr("Vel", 0)
		mascara("mandibula")
		workspace:SetAttribute("SombraEstado", "CENA")
	end

	return S
end

return Sombra

-- Monstro: o corpo dele no servidor (Story: FACELESS-SISTEMAS). Percebe o mundo a 10 Hz (Shared/Percepcao), decide (Shared/MonstroIA) e
-- anda no Heartbeat de forma cinemática pelos pontos de Modules/Rotas, com corpo sólido: encosta, desliza e nunca atravessa parede, porta ou móvel
-- (Shared/Colisao; Story: FACELESS-COLISAO). No mundo há só uma raiz invisível com atributos (Estado, Vel,
-- Acao, Agachar, Tensao, Silencio, Oculto, Dentro, Espia, Espelho, Salto, Rastro, Inclina); o corpo que se vê e a animação dos ossos são de cada cliente (MonstroVisual).
local Monstro = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local IA = require(Shared.MonstroIA)
local Percepcao = require(Shared.Percepcao)
local Planta = require(Shared.Planta)
local Colisao = require(Shared.Colisao)
local Espreita = require(script.Parent.Espreita)
local Rastro = require(script.Parent.Rastro)

local CALMO = { IDLE = true, PATROL = true, RETURN = true }
local function plano(v) return Vector3.new(v.X, 0, v.Z) end
local function ponto(p)
	local x, y, z = Planta.ponto(p)
	return Vector3.new(x, y, z)
end

--- ctx = { raiz, Portas, Luzes, Esconderijos, agora, rng, alvos() -> lista, ruidos(), alvoValido(id), aoPegar(id), aoChecar(spot, viu, devolver),
---   evento(ev), caminho(a, b, pressa) -> { Vector3 } | nil, lado (parou ao lado), certo (não adianta tentar os vizinhos), linha(a, b) -> bool (vê),
---   reto(a, b) -> bool (passa), chao(pos) -> y | nil, spawn(fn), sincrono, solidos = { ix, moles (índices de Shared/Colisao), perto(pos) -> caixas do que
---   abre e fecha } ou nil (sem corpo),
---   dutos = Modules/Ventilacao ou nil }
function Monstro.criar(ctx)
	local C = table.clone(Config.MONSTRO)
	local D = Planta.montar().dados
	local S = { cfg = C, kAud = 1, kVis = 1, aliviar = false, diag = { ticks = 0, caminhos = 0, falhas = 0, aoLado = 0, portas = 0, pegou = 0, checou = 0, aparicoes = 0, apagou = 0,
		lembrou = 0, fingiu = 0, voltou = 0, espiou = 0, rastejou = 0, dutos = 0, bracos = 0, encostou = 0, preso = 0, estados = {} } }
	local inicio, espreita, rastro = ponto(D.MONSTRO.inicio), nil, nil
	S.nos, S.fundos = {}, {}
	for _, n in ipairs(D.NOS) do table.insert(S.nos, { id = n.id, sala = n.sala, pos = ponto(n) }) end
	for _, f in ipairs(D.FUNDOS) do table.insert(S.fundos, { id = f.id, sala = f.sala, pos = ponto(f), yaw = math.rad(Planta.rot(f.r)), olho = f.olho or 7 }) end

	local m = Instance.new("Model")
	m.Name = "Monstro"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local raiz = Instance.new("Part")
	raiz.Name = "Raiz"
	raiz.Size, raiz.Transparency = Vector3.new(2, 2, 1), 1
	raiz.Anchored, raiz.CanCollide, raiz.CanQuery, raiz.CanTouch, raiz.CastShadow = true, false, false, false, false
	raiz.Parent = m
	m.PrimaryPart = raiz
	m.Parent = ctx.raiz
	S.modelo, S.raiz = m, raiz

	local function attr(k, v) if m:GetAttribute(k) ~= v then m:SetAttribute(k, v) end end
	local function colocar() raiz.CFrame = CFrame.new(S.pos) * CFrame.Angles(0, S.yaw, 0) end
	local function saltar(pos, yaw) -- troca de lugar sem andar: o aparelho não desliza o corpo pelo hotel
		S.pos, S.yaw = pos, yaw or S.yaw
		colocar()
		attr("Salto", (m:GetAttribute("Salto") or 0) + 1)
	end
	local function virar(p)
		local d = plano(p - S.pos)
		if d.Magnitude > 0.1 then S.yaw = math.atan2(-d.X, -d.Z) end
	end
	local function limpar()
		S.token = (S.token or 0) + 1
		S.waypoints, S.wi, S.destino, S.calculando, S.semCaminho, S.lado, S.ronda = {}, 1, nil, false, false, false, nil
		S.preso, S.tentou = 0, 0
	end
	--- solta o que estiver fazendo com portas, passagens e dutos
	local function largar()
		espreita.largar()
		rastro.largar()
	end
	--- volta ao começo: escondido até a chave ser encontrada
	function S.reiniciar()
		S.pos, S.yaw, S.vel, S.acao, S.pausaAte, S.ultimoCalc = inicio, 0, 0, "", 0, -math.huge
		S.ia, S.cmd = IA.nova(ctx.agora()), { estado = "OCULTO", vel = 0 }
		S.marcha, S.proximo = nil, nil
		if espreita then
			largar()
			espreita.proxPassagem, rastro.proxTravessia, rastro.dentro = 0, 0, {}
			S.pos = inicio
		end
		S.checou, S.recentes, S.fundo, S.fecharDepois, S.gritoAte, S.arranque, S.proxArranque, S.proxLuz = nil, {}, nil, nil, 0, 0, 0, 0
		limpar()
		colocar()
		for k, v in pairs({ Estado = "OCULTO", Vel = 0, Acao = "", Agachar = 0, Tensao = 0, Silencio = true, Oculto = true, Alvo = 0, Dentro = false, Espia = "", Espelho = false, Rastro = false, Inclina = 0 }) do attr(k, v) end
	end
	--- multiplicadores da dificuldade (Config.DIFICULDADES)
	function S.dificuldade(d) C.vel, C.busca, S.kAud, S.kVis = d.vel, d.busca, d.audicao, d.visao end

	-- mundo -------------------------------------------------------------------------------------------------------------------
	local function passa(v)
		if v.moldura or v.passa or v.tipo == "duto" then return false end
		local e = ctx.Portas.porId[v.id]
		if v.secreta then return e ~= nil and e.aberta end -- ele não conhece a passagem: só usa a que alguém abriu
		if not v.porta then return not v.portao end
		return v.semFolha == true or (e ~= nil and not e.trancada)
	end
	S.passa = passa
	local function sala(p) return Planta.sala(p.X, p.Y + 1, p.Z) end
	--- o corpo é sólido agora? de quatro na passagem, espiando e na ventilação ele está dentro da parede de propósito
	local function solido() return ctx.solidos ~= nil and not rastro.em and S.ia.estado ~= "RASTEJAR" and S.ia.estado ~= "ESPIAR" end
	--- salas a que ele chega andando agora (portas trancadas bloqueiam)
	function S.alcance()
		local a = sala(S.pos)
		return a and Planta.alcance(a.id, passa) or {}
	end
	--- algum jogador vê este ponto agora?
	local function visivel(p, alvos)
		for _, a in ipairs(alvos) do
			local d = p - a.olho
			if d.Magnitude < 90 and ctx.linha(a.olho, p) then return true end
		end
		return false
	end
	local function distMin(p, alvos)
		local dm = math.huge
		for _, a in ipairs(alvos) do dm = math.min(dm, (a.pos - p).Magnitude) end
		return dm
	end

	-- caminho -----------------------------------------------------------------------------------------------------------------
	--- calcula o caminho; enquanto calcula continua pelo antigo. Sem caminho = "chegou" (a IA decide outra coisa), nunca atravessa parede
	function S.irPara(dest)
		S.token += 1
		local tk = S.token
		S.destino, S.ultimoCalc, S.calculando, S.semCaminho, S.lado = dest, ctx.agora(), true, false, false
		local origem = S.pos
		if (dest - origem).Magnitude < 0.5 then -- já está lá: o Roblox responde "sem caminho" para uma rota sem comprimento
			S.waypoints, S.wi, S.calculando = {}, 1, false
			return
		end
		local function calc()
			local ok, pts, lado, certo = pcall(ctx.caminho, origem, dest, S.ia.estado == "CHASE")
			if ok and not certo and not (pts and #pts > 0) then -- não cabe lá (o alarme soa dentro do carro, alguém se espreme atrás de uma cama): vai até o lado
				local y = ctx.chao(dest + Vector3.new(0, 0.5, 0))
				local lados = y and Planta.aoLado(dest.X, y, dest.Z, C.PATH.RAIO, C.PATH.ALTURA, C.PATH.LADOS, function(a, b, c) return ctx.chao(Vector3.new(a, b, c)) end) or {}
				for _, q in ipairs(lados) do
					if tk ~= S.token then return end
					ok, pts = pcall(ctx.caminho, origem, Vector3.new(q[1], q[2], q[3]))
					lado = ok and pts ~= nil and #pts > 0
					if lado then break end
				end
			end
			if tk ~= S.token then return end
			S.calculando, S.lado = false, ok and lado == true
			S.diag.caminhos += 1
			if S.lado then S.diag.aoLado = S.diag.aoLado + 1 end
			if ok and pts and #pts > 0 then
				local melhor, bd = 1, math.huge
				for i = 1, certo and 1 or math.min(#pts, 6) do -- ele andou durante o cálculo: começa pelo ponto mais perto
					local d = (plano(pts[i]) - plano(S.pos)).Magnitude
					if d < bd then melhor, bd = i, d end
				end
				S.waypoints, S.wi = pts, certo and 1 or math.min(melhor + (bd < 2 and 1 or 0), #pts)
			else
				S.diag.falhas += 1
				S.ultimaFalha = { de = origem, para = dest, erro = not ok and tostring(pts) or nil }
				S.waypoints, S.wi, S.semCaminho = {}, 1, true
			end
		end
		if ctx.sincrono then calc() else ctx.spawn(calc) end
	end
	local function direto(dest) -- à vista, mesmo piso e chão contínuo no meio: vai reto. dest é o meio do corpo: 2,8 a 4,1 do piso, conforme o avatar
		local piso = ctx.chao(dest)
		if not piso or math.abs(piso - S.pos.Y) > 1.2 or (dest - S.pos).Magnitude > 20 or not (ctx.reto or ctx.linha)(S.pos + Vector3.new(0, 1.6, 0), dest + Vector3.new(0, 0.6, 0)) then return false end
		for i = 1, 3 do
			local p = S.pos:Lerp(Vector3.new(dest.X, S.pos.Y, dest.Z), i / 4)
			local y = ctx.chao(p + Vector3.new(0, 3, 0))
			if not y or math.abs(y - S.pos.Y) > 1.2 then return false end
		end
		local K, d = ctx.solidos, plano(dest - S.pos)
		if not K then return true end
		local ate, corpo = S.pos + d * math.max(0, 1 - C.CORPO.ENCOSTA / math.max(d.Magnitude, 1e-3)), C.CORPO -- o corpo inteiro, não só o olhar
		return Colisao.passa(K.ix, S.pos.X, S.pos.Z, ate.X, ate.Z, S.pos.Y, corpo, K.perto(S.pos), corpo.RAIO - 0.05) and Colisao.passa(K.moles, S.pos.X, S.pos.Z, ate.X, ate.Z, S.pos.Y, corpo, nil, 0.2)
	end
	local function chegou()
		if not S.destino then return false end
		if S.semCaminho then return true end
		local d = S.destino - S.pos
		if plano(d).Magnitude <= C.CHEGOU and math.abs(d.Y) < 5 then return true end
		return not S.calculando and #S.waypoints > 0 and S.wi > #S.waypoints
	end

	--- a ronda vai a este lugar em seguida: id de esconderijo (para revistar), de boca de passagem ("boca_<vão>") ou de duto ("<ramo>", se já o usaram,
	--- ou "<ramo>_atravessa")
	function S.rondar(id)
		local i = table.find(S.recentes, id)
		if i then table.remove(S.recentes, i) end
		S.proximo, S.destino = id, nil
	end
	--- próximo lugar da ronda: nós da planta e, às vezes, um esconderijo já usado (S.ronda.esc: ele revista), um quarto ou uma passagem
	--- (S.ronda.boca: ele atravessa). No alívio prefere longe dos jogadores
	function S.proximoNo()
		local rng, alc, alvos = ctx.rng, S.alcance(), ctx.alvos()
		local cand, total, mandado = {}, 0, S.proximo
		S.proximo, S.ronda = nil, nil
		local function por(id, pos, w, ronda)
			if id == mandado then w = 1e6 end
			table.insert(cand, { id = id, pos = pos, w = w, ronda = ronda })
			total = total + w
		end
		for _, n in ipairs(S.nos) do
			if alc[n.sala] and not table.find(S.recentes, n.id) and (n.pos - S.pos).Magnitude > 10 then
				local perto = math.clamp(1 - distMin(n.pos, alvos) / 90, 0, 1)
				por(n.id, n.pos, S.aliviar and 0.1 + (1 - perto) ^ 2 or 0.35 + 2 * perto)
			end
		end
		for _, e in ipairs(ctx.Esconderijos.lista) do
			local usos = S.ia.usos[e.id] or 0
			if alc[e.sala] and not e.desligado and not table.find(S.recentes, e.id) then por(e.id, e.entrada, (S.aliviar and 0.02 or 0.06) + C.LEMBRAR * usos, usos > 0 and { esc = e } or nil) end
		end
		for _, b in ipairs(espreita.abertas(alc, ctx.agora())) do if not table.find(S.recentes, b.id) then por(b.id, b.frente, C.RASTEJAR.PESO, { boca = b }) end end
		for _, b in ipairs(rastro.lugares(alc, ctx.agora())) do if not table.find(S.recentes, b.id) then por(b.id, b.pos, b.peso, b.ronda) end end
		if total <= 0 then
			S.recentes = {}
			return nil
		end
		local x = rng() * total
		for _, c in ipairs(cand) do
			x = x - c.w
			if x <= 0 then
				table.insert(S.recentes, c.id)
				if #S.recentes > 6 then table.remove(S.recentes, 1) end
				S.ronda = c.ronda
				return c.pos, c.id
			end
		end
		return cand[#cand].pos, cand[#cand].id
	end

	-- portas ------------------------------------------------------------------------------------------------------------------
	local function cruza(e, a, b) -- o trecho a-b passa pelo vão desta porta?
		local p, q = e.cf:PointToObjectSpace(a), e.cf:PointToObjectSpace(b)
		if p.Z * q.Z > 0 then return false end
		local t = math.abs(p.Z) / math.max(math.abs(p.Z) + math.abs(q.Z), 1e-6)
		return math.abs(p.X + (q.X - p.X) * t) < 3.2
	end
	local function abrirPortas(c, agora)
		if c.vel <= 0 or #S.waypoints == 0 then return end
		for _, e in ipairs(ctx.Portas.fechadasPerto(S.pos, C.PORTA_DIST)) do
			local a = S.pos
			for i = S.wi, math.min(S.wi + 3, #S.waypoints) do
				local b = S.waypoints[i]
				if cruza(e, a, b) then
					local caca = c.estado == "CHASE"
					ctx.Portas.abrir(e, "monstro", caca and 0.22 or 1.7)
					S.diag.portas += 1
					S.acao, S.pausaAte = "porta", agora + (caca and C.PORTA_PAUSA_CACA or C.PORTA_PAUSA)
					if not caca and ctx.rng() < 0.5 then S.fecharDepois = { porta = e, ate = agora + 9 } end
					return
				end
				a = b
			end
		end
	end
	local function fecharAtras(agora)
		local f = S.fecharDepois
		if not f then return end
		local d = plano(f.porta.centro - S.pos).Magnitude
		if agora > f.ate or not f.porta.aberta then S.fecharDepois = nil elseif d > 6 and d < 14 then
			S.fecharDepois = nil
			ctx.Portas.fechar(f.porta, "monstro", 0.9)
		end
	end

	-- aparições ---------------------------------------------------------------------------------------------------------------
	--- o diretor quer que ele apareça no fundo do corredor para o jogador id; vale por s segundos, até ninguém estar olhando; so = id de um D.FUNDOS
	function S.pedirFundo(id, s, so)
		if S.fundo or not CALMO[S.ia.estado] then return false end
		S.fundo = { id = id, ate = ctx.agora() + (s or 9), so = so }
		return true
	end
	local function tentarFundo(alvos, agora)
		local f, alvo = S.fundo, nil
		if not f then return false end
		if agora > f.ate then
			S.fundo = nil
			return false
		end
		for _, a in ipairs(alvos) do if a.id == f.id and not a.escondido then alvo = a end end
		if not alvo or visivel(S.pos + Vector3.new(0, 6, 0), alvos) then return false end
		local alc = S.alcance()
		for _, p in ipairs(S.fundos) do
			local cab = p.pos + Vector3.new(0, p.olho, 0)
			local d = (p.pos - alvo.pos).Magnitude
			if (not f.so or f.so == p.id) and alc[p.sala] and d >= C.FUNDO.MIN and d <= C.FUNDO.MAX and distMin(p.pos, alvos) >= C.FUNDO.MIN and math.abs(p.pos.Y - alvo.pos.Y) < 9 and ctx.linha(alvo.olho, cab)
				and not Percepcao.olhando(alvos, cab, 0.5, ctx.linha) then
				S.fundo = nil
				limpar()
				local d2 = plano(alvo.pos - p.pos)
				saltar(p.pos, d2.Magnitude > 0.1 and math.atan2(-d2.X, -d2.Z) or p.yaw)
				S.diag.aparicoes += 1
				return true
			end
		end
		return false
	end
	espreita = Espreita.criar(S, ctx, C, { visivel = visivel, distMin = distMin, limpar = limpar, saltar = saltar, attr = attr })
	S.espreita = espreita
	rastro = Rastro.criar(S, ctx, C, { limpar = limpar, saltar = saltar, attr = attr })
	S.rastro = rastro
	--- o diretor quer que ele espie o jogador id por uma porta entreaberta, ou saia de quatro da passagem de manutenção à vista dele
	function S.pedirEspreita(tipo, id, s)
		if S.fundo or not CALMO[S.ia.estado] then return false end
		return espreita.pedir(tipo, id, s or 9)
	end
	--- apaga as luzes do trecho onde está, uma depois da outra -> quantas
	function S.apagar()
		local a, agora, f = sala(S.pos), ctx.agora(), C.LUZES.SEGUNDOS
		local n = a and ctx.Luzes.apagarTrecho(a.id, S.pos, C.LUZES.ALCANCE, agora, f[1] + (f[2] - f[1]) * ctx.rng(), C.LUZES.PASSO) or 0
		if n > 0 then
			S.proxLuz = agora + C.LUZES.RECARGA
			S.diag.apagou += 1
			ctx.evento({ tipo = "apagou", pos = S.pos })
		end
		return n
	end
	--- some de vista: luzes por perto apagam e ele volta a um lugar aonde ninguém olha
	function S.sumir()
		local alvos, agora = ctx.alvos(), ctx.agora()
		ctx.Luzes.apagarPerto(S.pos, 34, agora + 1.8)
		ctx.evento({ tipo = "sumiu", pos = S.pos })
		local alc, melhor, bd = S.alcance(), nil, -1
		for _, n in ipairs(S.nos) do
			local d = distMin(n.pos, alvos)
			if alc[n.sala] and d > bd and d < 160 and not visivel(n.pos + Vector3.new(0, 6, 0), alvos) then melhor, bd = n, d end
		end
		limpar()
		saltar(melhor and melhor.pos or inicio)
	end
	--- perseguição final: surge no corredor técnico (se ninguém estiver vendo) e vai atrás de quem estiver mais perto
	function S.final()
		local alvos = ctx.alvos()
		largar()
		local p = ponto(D.MONSTRO.final)
		if S.ia.estado == "OCULTO" then S.acordar() end
		if distMin(S.pos, alvos) > 45 and not visivel(p + Vector3.new(0, 6, 0), alvos) then
			limpar()
			saltar(p)
		end
		return S.provocar()
	end
	--- vai direto atrás do jogador em pé mais próximo
	function S.provocar()
		local melhor, bd = nil, math.huge
		for _, a in ipairs(ctx.alvos()) do
			local d = (a.pos - S.pos).Magnitude
			if not a.escondido and not a.ignorar and d < bd then melhor, bd = a, d end
		end
		if not melhor or S.ia.estado == "OCULTO" then return false end
		largar()
		S.ia.suspeita[melhor.id] = 1.5
		S.ia.pausaAte = 0
		if S.ia.estado == "CHASE" then
			S.ia.alvo, S.ia.ultimoVisto, S.ia.ultimaVez = melhor.id, melhor.pos, ctx.agora()
		else
			IA.perseguir(S.ia, melhor.id, melhor.pos, ctx.agora(), C, "provocado")
		end
		return true
	end
	--- surge neste ponto, encara quem estiver mais perto, grita parado por s segundos e só então corre (a imitação que ninguém achou)
	function S.surgir(pos, s)
		if S.ia.estado == "OCULTO" then S.acordar() end
		largar()
		limpar()
		saltar(pos)
		if not S.provocar() then return false end
		local ate = ctx.agora() + s
		S.acao, S.pausaAte, S.gritoAte, S.proxArranque = "grito", ate, ate, ate + 4
		virar(S.ia.ultimoVisto)
		colocar()
		ctx.evento({ tipo = "grito", pos = S.pos, alvo = S.ia.alvo })
		return true
	end
	function S.acordar()
		IA.acordar(S.ia, ctx.agora())
		attr("Oculto", false)
	end
	function S.ocultar()
		if S.ia.estado ~= "OCULTO" then IA.ocultar(S.ia, ctx.agora()) end
		largar()
		limpar()
		S.cmd = { estado = "OCULTO", vel = 0 }
		for k, v in pairs({ Estado = "OCULTO", Vel = 0, Acao = "", Tensao = 0, Silencio = true, Oculto = true, Alvo = 0 }) do attr(k, v) end
	end

	-- IA ----------------------------------------------------------------------------------------------------------------------
	local function pontosBusca(centro, raio)
		local t, alc = {}, S.alcance()
		for _, n in ipairs(S.nos) do if alc[n.sala] and math.abs(n.pos.Y - centro.Y) < 6 and (n.pos - centro).Magnitude <= raio then table.insert(t, n.pos) end end
		return t
	end
	local function pontoFingir(centro)
		local alc, c, t = S.alcance(), sala(centro), {}
		for _, n in ipairs(S.nos) do
			local d = (n.pos - centro).Magnitude
			if alc[n.sala] and d >= C.FINGIR.DIST[1] and d <= C.FINGIR.DIST[2] + 10 and math.abs(n.pos.Y - centro.Y) < 6 then
				table.insert(t, n.pos)
				if not c or n.sala ~= c.id then table.insert(t, n.pos) end -- fora da sala é melhor
			end
		end
		return t[math.floor(ctx.rng() * #t) + 1]
	end
	local function esconderijos(centro, raio)
		local t, alc = {}, S.alcance()
		for _, e in ipairs(ctx.Esconderijos.perto(centro, raio)) do if alc[ctx.Esconderijos.porId[e.id].sala] then table.insert(t, e) end end
		return t
	end

	--- anda até um ponto sem a IA decidir nada (cenas e testes); vale por no máximo s segundos
	function S.marchar(dest, vel, s)
		S.marcha = { vel = vel or C.VEL.PATROL, ate = ctx.agora() + (s or 30) }
		S.irPara(dest)
	end
	local function marchar(agora)
		if chegou() or agora > S.marcha.ate then
			S.marcha, S.cmd = nil, { estado = S.ia.estado, vel = 0 }
			limpar()
			return
		end
		S.cmd = { estado = "PATROL", vel = S.marcha.vel }
		if S.acao == "porta" and agora >= S.pausaAte then S.acao = "" end
		abrirPortas(S.cmd, agora)
		fecharAtras(agora)
		attr("Estado", "PATROL")
		attr("Acao", S.acao)
	end

	--- um tique (10 Hz)
	function S.tique()
		local ia, agora = S.ia, ctx.agora()
		S.diag.ticks += 1
		if ia.estado == "OCULTO" then return S.cmd end
		if S.marcha then
			marchar(agora)
			return S.cmd
		end
		local alvos = ctx.alvos()
		local olho = S.pos + Vector3.new(0, C.VISAO.ALTURA_OLHO, 0)
		local look = Vector3.new(-math.sin(S.yaw), 0, -math.cos(S.yaw))
		local vistos, porId, perto = {}, {}, nil
		for _, a in ipairs(alvos) do
			porId[a.id] = a
			local taxa, dist = Percepcao.taxaVisao(olho, look, a, C, ctx.linha, S.kVis)
			if taxa > 0 then table.insert(vistos, { id = a.id, pos = a.pos, dist = dist, taxa = taxa }) end
			local d = (a.pos - S.pos).Magnitude
			if not a.escondido and not a.ignorar and (not perto or d < perto.dist) then perto = { id = a.id, pos = a.pos, dist = d } end
		end
		if perto then perto.junto = Planta.sala(perto.pos.X, perto.pos.Y, perto.pos.Z) == Planta.sala(S.pos.X, S.pos.Y + 1, S.pos.Z) end
		local e = { vistos = vistos, ruido = Percepcao.ouvir(S.pos, ctx.ruidos(), C, ctx.linha, S.kAud), chegou = chegou(), checou = S.checou, perto = perto, encostado = S.lado and chegou(),
			esconderijos = esconderijos, pontos = pontosBusca, pontoFingir = pontoFingir }
		S.checou = nil
		if ia.estado == "FUNDO" then e.encarado = Percepcao.olhando(alvos, olho, 0.88, ctx.linha)
		elseif ia.estado == "ESPIAR" then e.encarado = espreita.encarado(alvos)
		elseif ia.estado == "RASTEJAR" then e.fora, e.bocaOcupada = espreita.fora(), espreita.bocaOcupada()
		elseif CALMO[ia.estado] then
			e.aparecer = tentarFundo(alvos, agora)
			if not e.aparecer then e.espiar, e.passagem = espreita.tentar(alvos, agora, e.chegou) end
			local x = S.ronda and S.ronda.esc
			if x and e.chegou and (S.pos - x.entrada).Magnitude < 5 then e.lembrado = x end
		end
		rastro.antes(e, alvos, agora)
		if ia.alvo then
			local a = porId[ia.alvo]
			e.alvoValido = ctx.alvoValido(ia.alvo)
			if a and a.escondido then e.alvoEscondido, e.viuEsconder = a.escondido, agora - ia.ultimaVez < 1.2 end
		end
		local antes = ia.estado
		local c = IA.passo(ia, e, C, agora, ctx.rng)
		S.cmd = c
		if e.ruido and e.ruido.quem and c.estado == "INVESTIGATE" and ia.ponto == e.ruido.pos and ctx.aoOuvir then ctx.aoOuvir(e.ruido.quem) end -- veio atrás da voz no megafone
		if c.estado ~= antes then
			table.insert(S.diag.estados, c.estado)
			if #S.diag.estados > 80 then table.remove(S.diag.estados, 1) end
			if c.estado ~= "CHASE" or antes == "FUNDO" or antes == "ESPIAR" or antes == "RASTEJAR" then limpar() end
			S.destino = nil
			if c.estado == "FINGIR" then S.diag.fingiu = S.diag.fingiu + 1 elseif antes == "FINGIR" and c.estado == "SEARCH" then S.diag.voltou = S.diag.voltou + 1 end
			if c.estado == "CHASE" then -- encara, o rosto se abre, grita e só então corre
				S.gritoAte, S.proxArranque = agora + 0.75, agora + 5
				S.acao, S.pausaAte = "grito", S.gritoAte
				virar(ia.ultimoVisto)
				ctx.evento({ tipo = "grito", pos = S.pos, alvo = ia.alvo })
			end
		end
		espreita.executar(c, agora)
		rastro.executar(c, agora)
		if c.patrulhar then
			if not S.destino or e.chegou then
				local p = S.proximoNo()
				if p then S.irPara(p) end
			end
			if agora >= S.proxLuz and ctx.rng() < C.LUZES.CHANCE_RONDA * C.TICK and not S.aliviar then S.apagar() end
		elseif c.voltar then
			if not S.destino then
				local melhor, bd, alc = nil, math.huge, S.alcance()
				for _, n in ipairs(S.nos) do
					local d = (n.pos - S.pos).Magnitude
					if alc[n.sala] and d < bd and d > 6 then melhor, bd = n, d end
				end
				if melhor then S.irPara(melhor.pos) end
			end
		elseif c.destino then
			local mudou = not S.destino or (c.destino - S.destino).Magnitude > 4
			if c.estado == "CHASE" then
				mudou = not S.destino or (agora - S.ultimoCalc >= C.REPATH and not S.calculando and (c.destino - S.destino).Magnitude > 1.2)
				if direto(c.destino) then
					S.token += 1
					S.destino, S.waypoints, S.wi, S.calculando, S.semCaminho, S.lado = c.destino, { c.destino }, 1, false, false, false
					mudou = false
				end
			end
			if mudou then S.irPara(c.destino) end
		end
		if c.sumir then S.sumir() end
		if c.pegar then
			S.diag.pegou += 1
			S.acao, S.pausaAte = "pegar", agora + C.PEGAR_PAUSA
			if porId[c.pegar] and not rastro.em then virar(porId[c.pegar].pos) end
			limpar()
			ctx.aoPegar(c.pegar)
		end
		if c.checar then
			S.diag.checou += 1
			if not c.viu and (ia.usos[c.checar] or 0) > 0 then S.diag.lembrou = S.diag.lembrou + 1 end
			S.acao = "procurar"
			local esc = ctx.Esconderijos.porId[c.checar]
			if esc then virar(esc.corpo) end
			ctx.aoChecar(c.checar, c.viu, function(resultado) S.checou = { resultado = resultado } end)
		end
		abrirPortas(c, agora)
		fecharAtras(agora)
		-- arrancada: de vez em quando, à vista e a meia distância
		if c.estado == "CHASE" and agora >= S.proxArranque and perto and perto.dist > 13 and perto.dist < 42 and #vistos > 0 then
			S.arranque, S.proxArranque = agora + 1.3, agora + 8 + 4 * ctx.rng()
		end
		if S.acao ~= "" and S.acao ~= "procurar" and agora >= S.pausaAte then S.acao = "" end
		if S.acao == "procurar" and not c.checar and not ia.checando then S.acao = "" end
		local ac = S.acao
		if ac == "" then ac = (c.espiar and "espiar") or (c.rastejar and "rastejar") or (rastro.em and (c.duto == "boca" and rastro.em.s >= -C.DUTO.AJOELHA - 0.05 and "boca" or "duto")) or (c.encarar and "encarar") or (c.olhar and "olhar") or (agora < S.arranque and "arranque") or "" end
		attr("Estado", c.estado)
		attr("Tensao", c.tensao)
		attr("Acao", ac)
		attr("Silencio", c.silencio == true)
		attr("Alvo", c.alvo or 0)
		return c
	end

	--- não saiu do lugar: o ponto que já está ao alcance conta como passado; senão pede outra rota, e depois de algumas desiste (a IA decide outra coisa)
	local function desviar()
		local alvo = S.waypoints[S.wi]
		S.preso = 0
		S.diag.preso = S.diag.preso + 1
		if alvo and S.wi < #S.waypoints and plano(alvo - S.pos).Magnitude < C.PRESO.PERTO then
			S.wi += 1
			return
		end
		S.tentou = S.tentou + 1
		if S.destino and S.tentou <= C.PRESO.TENTATIVAS then return S.irPara(S.destino) end
		S.waypoints, S.wi, S.semCaminho, S.tentou = {}, 1, true, 0
	end
	--- movimento (Heartbeat)
	function S.passo(dt)
		if S.ia.estado == "OCULTO" then return end
		local agora, c = ctx.agora(), S.cmd
		local vel = agora < S.pausaAte and 0 or (agora < S.arranque and c.estado == "CHASE" and C.VEL.ARRANQUE * (C.vel or 1) or c.vel or 0)
		local resta, andou = vel * dt, 0
		if rastro.em then resta, andou = 0, rastro.andar(dt, vel) end
		local corpo, vivas, quer, rumo, encostou = C.CORPO, nil, 0, nil, false
		if resta > 1e-4 and solido() then vivas = ctx.solidos.perto(S.pos) end
		while resta > 1e-4 do
			local alvo = S.waypoints[S.wi]
			if not alvo then break end
			local d = plano(alvo - S.pos)
			if d.Magnitude < 0.6 then
				S.wi, S.tentou = S.wi + 1, 0
			else
				local passo = math.min(resta, d.Magnitude, corpo.PASSADA)
				local novo, cabe = S.pos + d.Unit * passo, true
				resta, quer = resta - passo, quer + passo
				if vivas then -- encosta e desliza; onde não cabe, fica
					local x, z, coube, bateu = Colisao.fora(ctx.solidos.ix, novo.X, S.pos.Y, novo.Z, corpo, vivas)
					novo, cabe, encostou = Vector3.new(x, S.pos.Y, z), coube, encostou or bateu
				end
				if not cabe then break end
				local y = ctx.chao(novo + Vector3.new(0, 3.2, 0))
				if not y or math.abs(y - S.pos.Y) > 2.6 then y = S.pos.Y + math.clamp(alvo.Y - S.pos.Y, -passo, passo) end
				if vivas and math.abs(y - S.pos.Y) > 0.02 then -- na escada a altura muda, e com ela o que o corpo alcança
					local x, z, coube = Colisao.fora(ctx.solidos.ix, novo.X, y, novo.Z, corpo, vivas)
					if not coube then break end
					novo = Vector3.new(x, y, z)
				end
				local foi = plano(novo - S.pos)
				andou = andou + math.max(0, foi:Dot(d.Unit))
				rumo = foi.Magnitude > passo * 0.3 and foi.Unit or d.Unit
				S.pos = Vector3.new(novo.X, y, novo.Z)
			end
		end
		if rumo then
			local dy = (math.atan2(-rumo.X, -rumo.Z) - S.yaw + math.pi) % (2 * math.pi) - math.pi
			S.yaw = S.yaw + math.clamp(dy, -C.GIRO * dt, C.GIRO * dt)
		end
		if encostou then S.diag.encostou = S.diag.encostou + 1 end
		if quer > 0 then
			S.preso = andou < quer * 0.3 and S.preso + dt or math.max(0, S.preso - dt)
			if S.preso > C.PRESO.JANELA then desviar() end
		end
		S.vel = dt > 0 and andou / dt or 0
		if c.olhar and c.estado ~= "FUNDO" and c.estado ~= "ESPIAR" and S.acao == "" then S.yaw = S.yaw + math.sin(agora * 1.1) * 0.9 * dt end
		colocar()
		attr("Vel", math.floor(S.vel * 10 + 0.5) / 10)
		local dmin = math.huge -- 10 studs de altura não passam em pé num vão de 8,5: dobra-se perto das portas
		for _, e in ipairs(ctx.Portas.lista) do
			if e.tipo ~= "duto" and math.abs(e.centro.Y - S.pos.Y) < 5 then dmin = math.min(dmin, plano(e.centro - S.pos).Magnitude) end
		end
		local pose = c.estado == "ESPIAR" or c.estado == "RASTEJAR" or rastro.em ~= nil -- já estão dobradas
		attr("Agachar", pose and 0 or math.floor(math.clamp(1 - (dmin - 1.6) / (C.AGACHAR.DIST - 1.6), 0, 1) * 10 + 0.5) / 10)
	end

	S.reiniciar()
	return S
end

return Monstro

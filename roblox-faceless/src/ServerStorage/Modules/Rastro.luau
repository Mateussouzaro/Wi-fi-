-- Rastro: ele na ventilação (Story: FACELESS-SISTEMAS). Quem decide é Shared/MonstroIA (estado DUTO); aqui se sabe quem está lá dentro, escolhe-se a boca
-- e leva-se o corpo pelo eixo dos dutos (Shared/Dutos). Regra da casa: ele só entra se quem está lá dentro ainda tem por onde sair, e rasteja sempre mais
-- devagar do que uma pessoa agachada. O dono do corpo é Modules/Monstro.
local Rastro = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Dutos = require(Shared.Dutos)
local Planta = require(Shared.Planta)

local CALMO = { IDLE = true, PATROL = true, RETURN = true }
-- ENCOSTA: a menos disto da parede já está na boca; OLHO: altura dos olhos de rastro; ADIANTE: o corpo aponta para o eixo a tantos studs à frente (na curva
-- corta por dentro)
local ENCOSTA, OLHO, ADIANTE = 0.6, 2.2, 3
local function plano(v) return Vector3.new(v.X, 0, v.Z) end

--- S = corpo (pos, yaw, ia, ronda, diag, alcance()); ctx = o de Monstro, com dutos = Modules/Ventilacao (sem ela nada disto acontece); C = Config.MONSTRO;
--- u = { saltar(pos, yaw), limpar(), attr(k, v) }
function Rastro.criar(S, ctx, C, u)
	local V, D = ctx.dutos, C.DUTO
	local T = V and V.T
	local R = { bocas = {}, em = nil, fase = nil, sabe = nil, dentro = {}, proxTravessia = 0 }

	for _, r in ipairs(T and T.ramos or {}) do
		local e = ctx.Portas.porId[r.id]
		local x, y, z, dx, dz = Dutos.ponto(r, 0)
		local piso, f = y - T.dados.PISO, D.FRENTE
		while f > 2.5 and not Planta.livre(x - dx * f, piso, z - dz * f, C.PATH.RAIO, C.PATH.ALTURA) do f = f - 0.5 end -- há móvel logo adiante: mais rente à parede
		R.bocas[r.id] = { id = r.id, ramo = r, porta = e, sala = e.salas[1], dir = Vector3.new(dx, 0, dz), longe = f, frente = Vector3.new(x - dx * f, piso, z - dz * f) }
	end

	--- ponto do eixo; s negativo é o chão da sala, diante da boca
	local function eixo(r, s)
		local x, y, z, dx, dz = Dutos.ponto(r, math.max(s, 0))
		if s < 0 then x, y, z = x + dx * s, y - T.dados.PISO * math.min(1, -s * 2), z + dz * s end
		return Vector3.new(x, y, z)
	end
	local function dist(j, r, s) return Dutos.distancia(j.r, j.s, r, s) end
	--- quem está nos dutos agora: { id, r, s, pos, ignorar }
	local function gente(alvos)
		local t = {}
		for _, a in ipairs(alvos) do
			local r, s = nil, nil
			if not a.escondido then r, s = V.lugar(a.pos) end
			if r then table.insert(t, { id = a.id, r = r, s = s, pos = a.pos, ignorar = a.ignorar }) end
		end
		return t
	end
	--- ele pode entrar por esta boca? precisa haver outra por onde sair, e cada pessoa lá dentro precisa estar longe e ter tempo de fugir
	local function podeEntrar(b, dentro, alc)
		if not V.passa(b.id) or not alc[b.sala] then return false end
		local outra = false
		for _, o in pairs(R.bocas) do outra = outra or (o ~= b and V.passa(o.id) and Dutos.livre(T, b.ramo, 0, o.ramo, 0, V.passa)) end
		if not outra then return false end
		local fuga = { foge = Config.JOGADOR.AGACHADO, segue = C.VEL.DUTO * (C.vel or 1), pega = D.PEGA, abre = Config.DUTO.GRADE_DENTRO + Config.DUTO.GRADE_S }
		for _, j in ipairs(dentro) do
			if Dutos.livre(T, b.ramo, 0, j.r, j.s, V.passa) and (dist(j, b.ramo, 0) < D.LONGE or not Dutos.saida(T, j.r, j.s, b.ramo, 0, fuga, V.passa)) then return false end
		end
		return true
	end
	--- alguém está em (r, s): por onde ir -> aviso (Shared/MonstroIA) | nil. A boca mais perto dessa pessoa, para o braço; se ela está fundo demais (ou
	--- soEntrar), a ponta mais perto dele por onde possa entrar
	local function escolherBoca(r, s, alvos, soEntrar)
		local alc, dentro = S.alcance(), gente(alvos)
		local perto, dp, longe, dl = nil, math.huge, nil, math.huge
		for _, q in ipairs(T.ramos) do
			local b = R.bocas[q.id]
			if V.passa(b.id) and alc[b.sala] and Dutos.livre(T, q, 0, r, s, V.passa) then
				local d, dele = Dutos.distancia(q, 0, r, s), (b.frente - S.pos).Magnitude
				if d < dp then perto, dp = b, d end
				if d >= D.LONGE and dele < dl and podeEntrar(b, dentro, alc) then longe, dl = b, dele end
			end
		end
		if perto and not soEntrar and (dp <= D.PERTO or not longe) then return { boca = perto.id, pos = perto.frente, entra = false } end
		return longe and { boca = longe.id, pos = longe.frente, entra = true } or nil
	end

	--- lugares da ventilação para a ronda: a boca que alguém já usou (ele se ajoelha e olha) e, de vez em quando, uma travessia
	function R.lugares(alc, agora)
		local t, dentro = {}, nil
		for _, r in ipairs(T and T.ramos or {}) do
			local b, usos = R.bocas[r.id], S.ia.usos[r.id] or 0
			if V.passa(b.id) and alc[b.sala] then
				if usos > 0 then table.insert(t, { id = b.id, pos = b.frente, peso = C.LEMBRAR * usos, ronda = { duto = b } }) end
				dentro = dentro or gente(ctx.alvos())
				if agora >= R.proxTravessia and podeEntrar(b, dentro, alc) then table.insert(t, { id = b.id .. "_atravessa", pos = b.frente, peso = D.PESO, ronda = { duto = b, atravessa = true } }) end
			end
		end
		return t
	end

	-- percepção ---------------------------------------------------------------------------------------------------------------
	--- no estado DUTO: a caminho, confere se chegou mesmo e se ainda pode entrar; já na boca ou lá dentro, só percebe quem está na chapa
	local function sentir(e, alvos)
		local p, m, d = S.ia.duto, R.em, {}
		e.duto = d
		if p.fase == "vai" then
			if not e.chegou then return end
			if plano(S.pos - p.pos).Magnitude > D.FRENTE then e.chegou, d.longe = false, true elseif p.entra then d.fechado = not podeEntrar(R.bocas[p.boca], gente(alvos), S.alcance()) end
			return
		elseif not m then -- foi solto no meio (R.largar): já está do lado de fora
			d.fora, d.frente = true, S.pos
			return
		end
		local cabeca = eixo(m.r, p.fase == "boca" and 1.5 or m.s) + Vector3.new(0, OLHO, 0)
		local melhor, bd, ouviu = nil, math.huge, ctx.ruidos()
		for _, j in ipairs(gente(alvos)) do
			local x = dist(j, m.r, m.s)
			if not j.ignorar and x < bd and x <= D.OUVE and Dutos.livre(T, m.r, math.max(m.s, 0), j.r, j.s, V.passa) then
				local sente = x <= D.SENTE or ctx.linha(cabeca, j.pos)
				for _, r in ipairs(ouviu) do sente = sente or (r.pos - j.pos).Magnitude < 3 end
				if sente then melhor, bd = j, x end
			end
		end
		if melhor then R.sabe = { r = melhor.r, s = melhor.s, id = melhor.id } end
		d.pronto = p.fase == "boca" and m.s >= -D.AJOELHA - 0.05
		if melhor and bd <= (p.fase == "boca" and D.BRACO + D.AJOELHA or D.PEGA) and ctx.linha(cabeca, melhor.pos) then d.alcanca = melhor.id end
		d.fim = p.fase == "dentro" and m.r == R.para and m.s <= ENCOSTA and m.s2 <= 0 and m.andou
		d.fora = p.fase == "sai" and m.s <= 0.2 - R.bocas[m.r.id].longe
		d.frente, d.sabe = R.bocas[m.r.id].frente, R.sabe ~= nil and R.sabe.id ~= nil
		d.entrar = function() return R.sabe and escolherBoca(R.sabe.r, R.sabe.s, alvos, true) or nil end
	end
	--- antes de decidir: completa o que a IA vai saber (e.aviso, e.duto) e tira do caminho o barulho que vem da chapa
	function R.antes(e, alvos, agora)
		if not T then return end
		local ia = S.ia
		local antes = R.dentro
		R.dentro = {}
		for _, j in ipairs(gente(alvos)) do -- quem entra deixa rastro: a ronda passa a olhar esta boca
			R.dentro[j.id] = true
			if not antes[j.id] then ia.usos[j.r.id] = math.min((ia.usos[j.r.id] or 0) + 1, 5) end
		end
		local x, r, s = e.ruido, nil, nil
		if x then r, s = V.lugar(x.pos) end
		if r then
			e.ruido = nil
			R.sabe = R.em and R.sabe or { r = r, s = s }
			if ia.estado ~= "CHASE" and not R.em then
				e.aviso = escolherBoca(r, s, alvos)
				if e.aviso then e.aviso.motivo = "ruído na ventilação" end
			end
		end
		if ia.estado == "DUTO" then
			sentir(e, alvos)
		elseif ia.estado == "CHASE" and agora - ia.ultimaVez < 1.5 then -- viu a pessoa entrar
			local visto = false
			for _, v in ipairs(e.vistos) do visto = visto or v.id == ia.alvo end
			for _, j in ipairs(gente(alvos)) do
				if j.id == ia.alvo and not (visto and (j.pos - S.pos).Magnitude <= C.PEGAR + 1) then -- à vista e ao alcance da mão, pega como sempre
					e.aviso = escolherBoca(j.r, j.s, alvos)
					R.sabe = { r = j.r, s = j.s, id = j.id }
					if e.aviso then e.aviso.pressa, e.aviso.motivo = true, "entrou na ventilação" end
				end
			end
		elseif CALMO[ia.estado] and S.ronda and S.ronda.duto and e.chegou then
			local b, atravessa = S.ronda.duto, S.ronda.atravessa
			S.ronda = nil
			if (S.pos - b.frente).Magnitude < 5 and (not atravessa or podeEntrar(b, gente(alvos), S.alcance())) then
				R.sabe = nil
				e.aviso = { boca = b.id, pos = b.frente, entra = atravessa, calmo = true, motivo = atravessa and "atravessa a ventilação" or "lembrou da ventilação" }
			end
		end
	end

	-- movimento ---------------------------------------------------------------------------------------------------------------
	--- por onde sai: a boca do lado para onde a pessoa foi, senão qualquer outra que não a de entrada
	local function escolherSaida(entrada)
		local t, m = {}, R.em
		for _, r in ipairs(T.ramos) do if V.passa(r.id) and Dutos.livre(T, m.r, math.max(m.s, 0), r, 0, V.passa) and r ~= entrada then table.insert(t, r) end end
		if R.sabe and table.find(t, R.sabe.r) then return R.sabe.r end
		return #t > 0 and t[math.floor(ctx.rng() * #t) + 1] or entrada
	end
	--- com alguém nas mãos ele recua: a boca mais perto dele que não fica para o lado da pessoa
	local function recuar(j)
		local melhor, bd = R.em.entrada, math.huge
		for _, r in ipairs(T.ramos) do
			local d = Dutos.distancia(R.em.r, math.max(R.em.s, 0), r, 0)
			if V.passa(r.id) and d < bd and (not j or d < Dutos.distancia(j.r, j.s, r, 0)) then melhor, bd = r, d end
		end
		return melhor
	end
	--- grade fechada logo adiante: arranca
	local function abrirGrade(agora)
		local m = R.em
		local s2 = R.fase == "boca" and ENCOSTA or m.s2 -- o braço passa da grade
		local function ver(id, r, s)
			local e = ctx.Portas.porId[id]
			if e.aberta or e.trancada or Dutos.distancia(m.r, m.s, r, s) > D.GRADE or not Dutos.passaPor(m.r, m.s, m.r2, s2, r, s) then return end
			ctx.Portas.abrir(e, "monstro", D.GRADE_S)
			S.diag.portas = S.diag.portas + 1
			S.pausaAte = math.max(S.pausaAte, agora + D.GRADE_S)
		end
		for id, b in pairs(R.bocas) do ver(id, b.ramo, 0) end
		for _, g in ipairs(T.dados.GRADES or {}) do ver(g.id, T.porId[g.ramo], g.s) end
	end
	--- depois de decidir: c = comando deste tique
	function R.executar(c, agora)
		if not T then return end
		if c.estado ~= "DUTO" then
			if R.fase then R.largar() end
			return
		end
		local p = S.ia.duto
		if p.fase ~= R.fase then
			local de = R.fase
			R.fase = p.fase
			if p.fase == "vai" then
				R.em = nil
				u.limpar()
				u.attr("Rastro", false)
				u.attr("Inclina", 0)
			elseif p.fase ~= "sai" then -- chegou diante da boca: alinha-se e vai em frente
				u.limpar()
				local b = R.bocas[p.boca]
				local s0 = -math.max(-(S.pos - eixo(b.ramo, 0)):Dot(b.dir), D.AJOELHA)
				R.em = { r = b.ramo, s = s0, s0 = s0, r2 = b.ramo, s2 = -D.AJOELHA, entrada = b.ramo, lado = plano(S.pos - eixo(b.ramo, s0)), yaw = math.atan2(-b.dir.X, -b.dir.Z), inclina = 0 }
				R.para = p.fase == "dentro" and escolherSaida(b.ramo) or b.ramo
				u.attr("Rastro", true)
				if p.fase == "dentro" then
					S.diag.dutos = S.diag.dutos + 1
					R.proxTravessia = agora + D.RECARGA
				end
			elseif de == "boca" then -- tira o braço e a cabeça, de costas
				R.em.re = true
				S.diag.bracos = S.diag.bracos + 1
			end
		end
		local m = R.em
		if not m then return end
		if p.fase == "sai" then m.r2, m.s2 = R.para, -R.bocas[R.para.id].longe elseif p.fase == "dentro" then
			local q = R.sabe
			if p.recua then
				if not m.recua then m.recua, R.para = true, recuar(q) end
				q = nil
			elseif q and Dutos.distancia(m.r, m.s, q.r, q.s) < 1 then -- chegou aonde a ouviu e não há ninguém: segue pelo mesmo caminho
				R.para, R.sabe, q = V.passa(q.r.id) and q.r ~= m.entrada and q.r or escolherSaida(m.entrada), nil, nil
			end
			if q then m.r2, m.s2 = q.r, q.s else m.r2, m.s2 = R.para, 0 end
		end
		abrirGrade(agora)
	end
	--- Heartbeat: anda pelo eixo -> quanto andou
	function R.andar(dt, vel)
		local m = R.em
		local a, b = eixo(m.r, m.s), eixo(m.r, m.s + 0.5)
		local r, s = Dutos.andar(m.r, m.s, m.r2, m.s2, vel * dt / math.max((b - a).Magnitude * 2, 1))
		local ds = Dutos.distancia(m.r, m.s, r, s)
		m.r, m.s, m.andou = r, s, m.andou or s > 0.6
		local p = eixo(r, s)
		if m.lado then -- acerta-se com a boca enquanto chega
			local k = math.clamp((-s - 2) / math.max(-m.s0 - 2, 0.01), 0, 1)
			S.pos = p + m.lado * k
			if k == 0 then m.lado = nil end
		else
			S.pos = p
		end
		if not m.re then
			local f = eixo(Dutos.andar(r, s, m.r2, m.s2, ADIANTE)) - p
			local d = plano(f)
			if d.Magnitude > 1 then m.yaw, m.inclina = math.atan2(-d.X, -d.Z), math.atan2(f.Y, d.Magnitude) end
		end
		local dy = (m.yaw - S.yaw + math.pi) % (2 * math.pi) - math.pi
		S.yaw = S.yaw + math.clamp(dy, -C.GIRO * dt, C.GIRO * dt)
		u.attr("Inclina", math.floor(math.deg(m.inclina) + 0.5))
		return ds
	end

	--- solta tudo; se estava lá dentro, aparece do lado de fora da boca mais perto
	function R.largar()
		local m, p = R.em, S.ia.duto
		R.em, R.fase, R.sabe, R.para = nil, nil, nil, nil
		if not T then return end
		if S.ia.estado == "DUTO" then R.fase, p.fase, p.depois, p.outra = "sai", "sai", "RETURN", nil end
		u.attr("Rastro", false)
		u.attr("Inclina", 0)
		if not m or m.s < -ENCOSTA then return end
		local melhor, bd = R.bocas[m.r.id], math.huge
		for _, b in pairs(R.bocas) do
			local d = Dutos.distancia(m.r, m.s, b.ramo, 0)
			if V.passa(b.id) and d < bd then melhor, bd = b, d end
		end
		u.saltar(melhor.frente, math.atan2(melhor.dir.X, melhor.dir.Z))
	end
	return R
end

return Rastro

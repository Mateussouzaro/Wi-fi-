-- NOITE SEM NATAL: o medo no servidor (Story: NOITE-FATIA; NOITE-MEDO). O diretor de tensão (Shared/Diretor, puro)
-- decide QUANDO; este módulo mede o mundo para ele (distância, linha de visão, quem está sozinho/escondido, quem olha
-- para o Sombra, oportunidades de susto) e executa o QUE: assombrações perto dos jogadores (luzes vermelhas que morrem,
-- bonecos de neve, boneca, caixinha de música, porta lenta, rádio, passos no telhado, estrela da árvore, sino falso,
-- sussurros, correntes, trenó, brinquedo, silhueta, ele vigiando na janela), a espreita (STALK), o ataque do pico e os
-- sustos raros. Tudo replica por atributos (workspace Tensao/TensaoFase) e pelo remoto Evento; os clientes só desenham.
local Medo = {}
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Mapa = require(RS.Shared.Mapa)
local Diretor = require(RS.Shared.Diretor)
local Espreita = require(RS.Shared.Espreita)
local Presenca = require(RS.Shared.Presenca)

--- escolhe um evento pelos pesos (rng em [0,1))
function Medo.sortear(pesos, rng)
	local total = 0
	local nomes = {}
	for k, w in pairs(pesos) do
		total += w
		table.insert(nomes, k)
	end
	table.sort(nomes)
	local x = rng() * total
	for _, k in ipairs(nomes) do
		x -= pesos[k]
		if x < 0 then return k end
	end
	return nomes[#nomes]
end

--- intervalo até o próximo evento para tensão t (0..1) (ritmo antigo, mantido para referência e testes)
function Medo.intervalo(t, rng)
	local M = Config.MEDO
	local a = M.INTERVALO[1] + (M.INTERVALO_FIM[1] - M.INTERVALO[1]) * t
	local b = M.INTERVALO[2] + (M.INTERVALO_FIM[2] - M.INTERVALO[2]) * t
	return a + (b - a) * rng()
end

local function plano(v) return Vector3.new(v.X, 0, v.Z) end

--- ctx = { agora, rng, enviar(ev) (todos), enviarPara(plr, ev), Vila, Portas, Esconderijos, Sombra, linha(a, b),
---   progresso() -> 0..1, agendar(s, fn), alvos() -> { {id, plr, pos, olhar, escondido} } (Partida.alvos) }
function Medo.criar(ctx)
	local CD, ES = Config.DIRETOR, Config.ESPREITA
	local S = { ativo = false, contagem = {}, ultimo = nil, oport = {}, st = nil,
		diag = { ticks = 0, eventos = 0, fases = {}, espreitas = 0, olhado = 0, sustos = 0, decoys = 0, picos = 0, ataques = 0, ultimoEvento = nil } }
	local rng = ctx.rng
	local cons = Mapa.construcoes()
	-- pontos para espiar: portas (vão) e cantos das construções
	local candidatos, janelas = {}, {}
	for _, b in ipairs(cons) do
		for _, p in ipairs(Mapa.portas(b)) do table.insert(candidatos, p.fora) end
		for _, c in ipairs(Mapa.cantos(b)) do table.insert(candidatos, c) end
		for _, w in ipairs(Mapa.janelas(b)) do table.insert(janelas, w) end
	end
	S.janelas = janelas

	local function attr(k, v) if workspace:GetAttribute(k) ~= v then workspace:SetAttribute(k, v) end end
	local function para(j, ev)
		ev.tipo = ev.tipo or "medo"
		S.diag.ultimoEvento = ev
		if ctx.enviarPara and j and j.plr then ctx.enviarPara(j.plr, ev) end
	end
	local function todos(ev)
		ev.tipo = ev.tipo or "medo"
		S.diag.ultimoEvento = ev
		if ctx.enviar then ctx.enviar(ev) end
	end
	local function sombra() return ctx.Sombra end
	local function cabeca() local s = sombra() return s and (s.cabeca and s.cabeca() or s.pos) end

	function S.tensao() return S.st and S.st.valor / 100 or 0 end
	function S.iniciar()
		S.ativo = true
		S.st = Diretor.novo(CD, ctx.agora(), rng)
		S.oport, S.espreitaAlvo, S.forcar, S.aparicao = {}, nil, nil, nil
		S.obs, S.corrida = { n = 0 }, {}
		attr("Tensao", 0)
		attr("TensaoFase", "CALMA")
		attr("EstrelaApagada", 0)
	end
	function S.parar()
		S.ativo = false
		S.espreitaAlvo, S.forcar = nil, nil
		local s = sombra()
		if s then
			s.espreita = nil
			if S.aparicao and s.sumir then s.sumir() end
		end
		S.aparicao = nil
		attr("Tensao", 0)
		attr("TensaoFase", "CALMA")
	end
	--- página pega: oportunidade de "ele está atrás de você" por alguns segundos
	function S.pagina(plr) S.oport[plr.UserId] = { modo = "atras", ate = ctx.agora() + CD.OPORTUNIDADE } end

	local function janelaPerto(pos, raio)
		local best, bd = nil, raio
		for _, w in ipairs(janelas) do
			local d = (plano(w.fora) - plano(pos)).Magnitude
			if d < bd then best, bd = w, d end
		end
		return best
	end
	local function maisPerto(lista, pos, raio)
		local best, bd = nil, raio
		for _, o in ipairs(lista or {}) do
			local d = (o.pos - pos).Magnitude
			if d < bd then best, bd = o, d end
		end
		return best
	end
	local function bonecas()
		if not S._bonecas then
			S._bonecas = {}
			local m = workspace:FindFirstChild("Mapa")
			for _, d in ipairs(m and m:GetDescendants() or {}) do
				if d:IsA("Model") and d.Name == "Boneca" then table.insert(S._bonecas, { pos = d:GetPivot().Position }) end
			end
		end
		return S._bonecas
	end
	local function portaPerto(pos)
		for _, e in ipairs(ctx.Portas and ctx.Portas.lista or {}) do
			local d = (e.centro - pos).Magnitude
			if e.alvo == 0 and d > 12 and d < 60 then return e end
		end
		return nil
	end
	local function aoRedor(base, dmin, dmax)
		local a = rng() * math.pi * 2
		local d = dmin + (dmax - dmin) * rng()
		local p = base + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		return Vector3.new(math.clamp(p.X, -195, 195), base.Y, math.clamp(p.Z, -245, 190))
	end

	--- o mundo permite o evento para j agora?
	function S.possivel(nome, j)
		local s = sombra()
		if nome == "luzes" then return j.dist < 70
		elseif nome == "telhado" then return j.escondido ~= nil
		elseif nome == "caixinha" then return maisPerto(ctx.Vila and ctx.Vila.caixinhas, j.pos, 70) ~= nil
		elseif nome == "radio" then return maisPerto(ctx.Vila and ctx.Vila.radios, j.pos, 70) ~= nil
		elseif nome == "boneca" then return not j.escondido and maisPerto(bonecas(), j.pos, 45) ~= nil
		elseif nome == "bonecos" then
			local lst = {}
			for _, m in ipairs(ctx.Vila and ctx.Vila.bonecos or {}) do if m.Parent then table.insert(lst, { pos = m:GetPivot().Position }) end end
			return not j.escondido and maisPerto(lst, j.pos, 80) ~= nil
		elseif nome == "porta" then return portaPerto(j.pos) ~= nil
		elseif nome == "estrela" then return (workspace:GetAttribute("EstrelaApagada") or 0) < ctx.agora() and plano(j.pos).Magnitude < 130
		elseif nome == "vigiar" then
			local b = Mapa.casaEm(j.pos)
			return not j.escondido and b ~= nil and #Mapa.janelas(b) > 0 and S.livre()
		end
		return true
	end

	--- o Sombra está livre para espreitar/aparecer (ronda, parado, voltando; sem aparição nem pegada)
	function S.livre()
		local s = sombra()
		if not s or not s.ia or s.congelado or s.pegando or s.aparicao then return false end
		local e = s.ia.estado
		return e == "IDLE" or e == "PATROL" or e == "RETURN"
	end

	--- dispara uma assombração agora para j (tabela do jogador do diretor) -> nome
	function S.disparar(nome, j)
		local agora = ctx.agora()
		local ev = { evento = nome }
		if nome == "luzes" then
			local n = ctx.Vila and ctx.Vila.piscar and ctx.Vila.piscar(j.pos, 60, 2.4, ctx.agendar, { vermelho = true, morrer = 10 }) or 0
			ev.pos, ev.raio, ev.dur, ev.morrer, ev.n = j.pos, 60, 2.4, 10, n
			todos(ev)
		elseif nome == "bonecos" or nome == "boneca" then
			ev.dur = nome == "bonecos" and 25 or 30
			para(j, ev)
		elseif nome == "caixinha" or nome == "radio" then
			local o = maisPerto(nome == "caixinha" and ctx.Vila.caixinhas or ctx.Vila.radios, j.pos, 70)
			if not o then return nil end
			o.modelo:SetAttribute("Tocando", agora)
			ev.pos, ev.dur = o.pos, nome == "caixinha" and 14 or 9
			todos(ev)
		elseif nome == "porta" then
			local e = portaPerto(j.pos)
			if not e then return nil end
			ctx.Portas.abrirDevagar(e, "medo", 0.3)
			ev.pos, ev.lento = e.centro, true
			todos(ev)
		elseif nome == "telhado" then
			local e = j.escondido and ctx.Esconderijos and ctx.Esconderijos.porId[j.escondido]
			if not e then return nil end
			ev.pos = e.centro + Vector3.new(0, 13, 0)
			para(j, ev)
		elseif nome == "estrela" then
			workspace:SetAttribute("EstrelaApagada", agora + 45)
			todos(ev)
		elseif nome == "sino_falso" then
			local s = sombra()
			ev.evento = "sino"
			ev.pos = Espreita.decoy(j.pos, s and s.pos or j.pos + Vector3.new(1, 0, 0), ES.DECOY, rng)
			S.diag.decoys += 1
			S.ultimoDecoy = { pos = ev.pos, jogador = j.pos, sombra = s and s.pos }
			para(j, ev)
		elseif nome == "sussurro" then
			ev.pos = Espreita.atras(j.pos, j.olhar, 4 + 3 * rng()) + Vector3.new((rng() - 0.5) * 4, 1, 0)
			para(j, ev)
		elseif nome == "brinquedo" or nome == "risada" then
			ev.pos = aoRedor(j.pos, nome == "brinquedo" and 12 or 35, nome == "brinquedo" and 26 or 110)
			todos(ev)
		elseif nome == "correntes" or nome == "treno" then
			ev.pos = aoRedor(j.pos, nome == "correntes" and 40 or 80, nome == "correntes" and 70 or 115)
			todos(ev)
		elseif nome == "silhueta" then
			local melhor = nil
			for i = 1, #Mapa.CASAS do
				local d = (Mapa.cfCasa(i).Position - j.pos).Magnitude
				if d > 35 and d < 110 and (not melhor or d < melhor[2]) then melhor = { i, d } end
			end
			if not melhor then return S.disparar("risada", j) end
			local b = cons[melhor[1]]
			local info = require(RS.Shared.VilaDados)[b.tipo]
			local meio = info.tamanho_studs_roblox[3] / 2
			ev.pos = b.cf * Vector3.new(0, info.comodos[#info.comodos].centro_roblox[2] + 3.4, -meio + 3.2)
			ev.olhar = b.cf.LookVector
			todos(ev)
		elseif nome == "vigiar" then
			-- ele aparece na janela da casa em que o jogador está; some quando é visto
			local b = Mapa.casaEm(j.pos)
			local w = b and janelaPerto(j.pos, 200)
			local s = sombra()
			if not (w and s and s.aparecer) then return nil end
			local p = Vector3.new(w.fora.X, 0, w.fora.Z) -- chão da vila em y = 0
			if not s.aparecer(CFrame.lookAt(p, p - w.normal), "vigiar", agora + ES.VIGIAR) then return nil end
			S.aparicao = { tipo = "vigiar", alvo = j.id }
			ev.pos = w.fora
			todos(ev)
		else
			return nil
		end
		S.contagem[nome] = (S.contagem[nome] or 0) + 1
		S.ultimo = nome
		S.diag.eventos += 1
		return nome
	end

	--- susto (jumpscare): "atras" (ele está atrás quando você se vira) | "janela" (bate na janela ao você passar)
	function S.susto(modo, j)
		local s = sombra()
		if not (s and s.aparecer) or j.escondido or j.reduzir then return false end
		local agora = ctx.agora()
		if modo == "janela" then
			local w = janelaPerto(j.pos, ES.JANELA_DIST + 2)
			if not w then modo = "atras" else
				if not s.aparecer(CFrame.lookAt(w.dentro, w.dentro + w.normal), "bater", agora + 1.2) then return false end
				S.aparicao = { tipo = "susto", alvo = j.id, visto = agora }
				S.diag.sustos += 1
				para(j, { tipo = "susto", modo = "janela", pos = w.fora })
				return true
			end
		end
		local p = Espreita.atras(j.pos, j.olhar, ES.SUSTO_ATRAS)
		p = Vector3.new(p.X, j.pos.Y - 3, p.Z)
		if not s.aparecer(CFrame.lookAt(p, Vector3.new(j.pos.X, p.Y, j.pos.Z)), "susto", agora + ES.SUSTO_ESPERA) then return false end
		S.aparicao = { tipo = "susto", alvo = j.id }
		return true
	end

	--- jogadores medidos para o diretor
	local function medir()
		local agora = ctx.agora()
		local s = sombra()
		local h = cabeca()
		local js = {}
		local alvos = ctx.alvos and ctx.alvos() or {}
		for _, a in ipairs(alvos) do
			local plr = a.plr
			local j = { id = a.id, plr = plr, pos = a.pos, olhar = a.olhar, olho = a.pos + Vector3.new(0, 1.5, 0), escondido = a.escondido,
				dist = s and (plano(a.pos) - plano(s.pos)).Magnitude or math.huge }
			if plr then
				if typeof(plr) == "Instance" then
					j.reduzir, j.alta = plr:GetAttribute("ReduzirSustos") == true, plr:GetAttribute("MedoAlta") == true
				else
					j.reduzir, j.alta = plr.reduzir == true, plr.alta == true
				end
			end
			-- NOITE-SOMBRA-V3: quanto tempo correu e quando parou (para "ele está olhando")
			local cr = S.corrida and S.corrida[a.id]
			if S.corrida then
				if a.correndo then
					if not cr or agora - cr.ate > 0.6 then cr = { ini = agora, ate = agora } else cr.ate = agora end
					S.corrida[a.id] = cr
				end
				if cr then j.correuAte, j.correuDur = cr.ate, cr.ate - cr.ini end
			end
			j.visto = not a.escondido and h ~= nil and j.dist < Config.SOMBRA.VISAO.ALCANCE and (not ctx.linha or ctx.linha(h, a.pos))
			local o = S.oport[a.id]
			if o and o.ate > agora then j.oportunidade = o.modo else S.oport[a.id] = nil end
			if not j.oportunidade and not a.escondido and not Mapa.casaEm(a.pos) and janelaPerto(a.pos, ES.JANELA_DIST) then j.oportunidade = "janela" end
			table.insert(js, j)
		end
		for _, j in ipairs(js) do
			j.sozinho = true
			for _, k in ipairs(js) do if k ~= j and (k.pos - j.pos).Magnitude < 25 then j.sozinho = false end end
		end
		return js
	end
	S.medir = medir

	local function luzesAcesas()
		local t = {}
		for _, r in ipairs(ctx.Vila and ctx.Vila.postes or {}) do if r.luz and r.luz.Enabled and r.pos then table.insert(t, r.pos) end end
		return t
	end

	--- espreita e aparições a cada tique (o que o Sombra lê em S.espreita no próximo tique da IA)
	local function cuidarSombra(js, agora)
		local s = sombra()
		if not s then return end
		local porId = {}
		for _, j in ipairs(js) do porId[j.id] = j end
		-- aparição: some quando é visto (vigiar) / o susto quando o alvo se vira
		if S.aparicao and s.aparicao then
			local a = S.aparicao
			local h = cabeca()
			if a.tipo == "vigiar" then
				local olh = {}
				for _, j in ipairs(js) do if not j.escondido and j.olhar then table.insert(olh, j) end end
				if not a.visto and Espreita.alguemOlhando(olh, h, ES.OLHAR_COS) then
					a.visto = agora
					S.diag.olhado = S.diag.olhado + 1
				end
				if a.visto and agora - a.visto >= ES.SOME_VISTO then s.sumir() S.aparicao = nil end
			elseif a.tipo == "observar" then
				local j = porId[a.alvo]
				local olhando = j and j.olhar and not j.escondido and Espreita.olhando(j.olho, j.olhar, h, ES.OLHAR_COS)
					and (not ctx.linha or ctx.linha(j.olho, h))
				if not j or j.escondido then s.sumir() S.aparicao = nil
				elseif olhando then
					if not a.visto then a.visto = agora S.diag.olhado = S.diag.olhado + 1 end
					a.desvio = nil
				elseif a.visto then
					a.desvio = a.desvio or agora
					if agora - a.desvio >= Config.PRESENCA.OLHAR.SOME then s.sumir() S.aparicao = nil end
				end
			elseif a.tipo == "susto" and not a.visto then
				local j = porId[a.alvo]
				if not j or j.escondido then s.sumir() S.aparicao = nil -- nunca com o alvo escondido
				elseif j.olhar and Espreita.olhando(j.olho, j.olhar, h, ES.OLHAR_COS) then
					a.visto = agora
					S.diag.sustos += 1
					s.aparicao.ate = agora + ES.SUSTO_MOSTRA
					para(j, { tipo = "susto", modo = "atras", pos = h })
				end
			end
		elseif S.aparicao and not s.aparicao then
			S.aparicao = nil
		end
		-- ataque do pico (perseguir): uma ordem até a IA entrar em CHASE
		if S.forcar then
			local j = porId[S.forcar.alvo]
			if not j or j.escondido or agora > S.forcar.ate or s.ia.estado == "CHASE" then
				S.forcar = nil
				s.espreita = nil
			else
				s.espreita = { id = j.id, ponto = j.pos, alvoPos = j.pos, dist = j.dist, perseguir = true, arranque = S.forcar.arranque }
			end
			return
		end
		-- espreita
		local ea = S.espreitaAlvo
		if not ea then s.espreita = nil return end
		local j = porId[ea.alvo]
		if not j or j.escondido or agora > ea.fim or (ea.entrou and s.ia.estado ~= "STALK") then
			S.espreitaAlvo = nil
			s.espreita = nil
			return
		end
		if s.ia.estado == "STALK" and not ea.entrou then
			ea.entrou = true
			S.diag.espreitas = S.diag.espreitas + 1
		end
		if not ea.ponto or agora >= (ea.recalc or 0) then
			ea.ponto = Espreita.ponto(j, candidatos, ES, luzesAcesas()) or Espreita.atras(j.pos, j.olhar, (ES.MIN + ES.MAX) / 2)
			ea.ponto = Vector3.new(ea.ponto.X, 0, ea.ponto.Z)
			ea.recalc = agora + ES.RECALC
		end
		local h = cabeca()
		local olhando = j.olhar ~= nil and Espreita.olhando(j.olho, j.olhar, h, ES.OLHAR_COS) and (not ctx.linha or ctx.linha(j.olho, h))
		if olhando and not ea.olhando then S.diag.olhado = S.diag.olhado + 1 end
		ea.olhando = olhando
		s.espreita = { id = j.id, ponto = ea.ponto, alvoPos = j.pos, olhando = olhando, dist = j.dist, dur = ea.fim - agora }
	end

	--- NOITE-SOMBRA-V3 "ele está olhando": parado sob o poste ATRÁS de quem correu (o poste morre); some quando a pessoa
	--- desvia o olhar depois de vê-lo (na próxima olhada ele não está mais lá) ou no fim de OLHAR.DUR -> true
	function S.observar(j)
		local O = Config.PRESENCA.OLHAR
		local s = sombra()
		if not (s and s.aparecer and j and j.olhar) or j.escondido then return false end
		local postes = {}
		for _, r in ipairs(ctx.Vila and ctx.Vila.postes or {}) do if r.pos then table.insert(postes, r) end end
		local poste = Presenca.posteAtras(postes, j.pos, j.olhar, Config.PRESENCA)
		if not poste then return false end
		local agora = ctx.agora()
		local para = Vector3.new(j.pos.X - poste.pos.X, 0, j.pos.Z - poste.pos.Z).Unit
		local p = Vector3.new(poste.pos.X, 0, poste.pos.Z) + para * 1.5
		if not s.aparecer(CFrame.lookAt(p, Vector3.new(j.pos.X, 0, j.pos.Z)), "observar", agora + O.DUR) then return false end
		if poste.luz then poste.luz.Enabled = false end -- o poste morre
		S.aparicao = { tipo = "observar", alvo = j.id, poste = poste }
		S.obs = S.obs or { n = 0 }
		S.obs.n, S.obs.ultimo = (S.obs.n or 0) + 1, agora
		S.diag.observar = (S.diag.observar or 0) + 1
		return true
	end

	--- força uma espreita em j (diretor ou smoke)
	function S.espreitar(id, dur)
		local agora = ctx.agora()
		S.espreitaAlvo = { alvo = id, fim = agora + (dur or ES.DURACAO[1] + (ES.DURACAO[2] - ES.DURACAO[1]) * rng()) }
		return true
	end

	function S.passo()
		if not S.ativo or not S.st then return end
		local agora = ctx.agora()
		S.diag.ticks += 1
		local js = medir()
		local s = sombra()
		local ent = { jogadores = js, perseguicao = s and s.ia and s.ia.estado == "CHASE" or false, progresso = ctx.progresso and ctx.progresso() or 0,
			sombraLivre = S.livre() and not S.espreitaAlvo, possivel = S.possivel }
		for _, j in ipairs(js) do if j.alta then ent.alta = true end end
		local antes = S.st.fase
		local porId = {}
		for _, j in ipairs(js) do porId[j.id] = j end
		-- S.pausado (só o smoke): mede e cuida da espreita/aparições, mas o diretor não manda nada (checagens determinísticas)
		for _, c in ipairs(S.pausado and {} or Diretor.passo(S.st, ent, CD, agora, rng)) do
			local j = c.alvo and porId[c.alvo]
			if c.tipo == "assombrar" and j then
				S.disparar(c.evento, j)
			elseif c.tipo == "espreitar" and j then
				S.espreitar(j.id)
			elseif c.tipo == "perseguir" and j then
				S.espreitaAlvo = nil
				S.forcar = { alvo = j.id, arranque = c.arranque, ate = agora + 1.5 }
				S.diag.ataques += 1
			elseif c.tipo == "susto" and j then
				S.susto(c.modo, j)
				S.oport[j.id] = nil
			elseif c.tipo == "silencio" then
				todos({ evento = "silencio", dur = c.dur })
			elseif c.tipo == "pico" then
				S.diag.picos += 1
				todos({ evento = "pico", dur = CD.PICO })
			elseif c.tipo == "alivio" then
				todos({ evento = "alivio" })
			end
		end
		-- NOITE-SOMBRA-V3: "ele está olhando" (fora do diretor: raro, com recarga e teto por partida; nunca no smoke pausado)
		if not S.pausado and not S.aparicao and not S.espreitaAlvo and not S.forcar and S.livre() then
			for _, j in ipairs(js) do
				if Presenca.podeObservar(j, S.obs or { n = 0 }, agora, Config.PRESENCA, rng) and S.observar(j) then break end
			end
		end
		if S.st.fase ~= antes then table.insert(S.diag.fases, S.st.fase) if #S.diag.fases > 30 then table.remove(S.diag.fases, 1) end end
		cuidarSombra(js, agora)
		attr("Tensao", math.floor(S.st.valor + 0.5))
		attr("TensaoFase", S.st.fase)
	end
	return S
end

return Medo

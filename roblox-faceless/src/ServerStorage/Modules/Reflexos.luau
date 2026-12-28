-- Reflexos: a etapa "identificar a imitação" acontecendo no saguão (Story: FACELESS-SISTEMAS). As regras são de Shared/ReflexoRegra; aqui elas
-- viram figuras de pé com a aparência de quem está vivo (Modules/Imitacao), luz que cai, botão de apontar, a frase repetida e a caçada de quem
-- erra. O corpo no servidor só tem atributos (Lanterna, Agachado, Estado, Olhar, Canhoto, Inclina, Revelado, Quebrou): as poses, a lanterna
-- na mão e o feixe são de cada cliente (Corpos), iguais aos de um colega. Se algo falhar, a etapa se resolve sozinha: nunca tranca a partida.
local Reflexos = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Regra = require(Shared.ReflexoRegra)
local Percepcao = require(Shared.Percepcao)
local Planta = require(Shared.Planta)
local Imitacao = require(script.Parent.Imitacao)
local Prompts = require(script.Parent.Prompts)
local FRASES = 3 -- imita_r1..3 em Shared/Textos
local CABECA = Vector3.new(0, 4.4, 0)

--- ctx = { H, Luzes, Jogadores, Monstro, agora, rng, spawn, depois(s, fn), evento(ev), jogadores(), estado(plr), pos(plr), linha(a, b), mudou(),
---   aoApontar(plr, i), aoFim(certo: true | false | nil), vestir(plr, figura), corpo(plr) (testes) }
function Reflexos.criar(ctx)
	local C, M = Config.IMITACAO.RODA, ctx.Monstro
	local S = { st = nil, moldes = {}, imita = false, diag = { rodas = 0, certos = 0, errados = 0, falas = 0, passos = 0, falhas = 0, corpos = {} } }
	local pontos = {}
	for _, p in ipairs(ctx.H.planta.dados.REFLEXOS) do table.insert(pontos, Vector3.new(Planta.ponto(p))) end
	local saidas = table.clone(pontos) -- de onde ele pode surgir quando erram
	for _, n in ipairs(ctx.H.planta.dados.NOS) do if n.sala == "saguao" and not n.y then table.insert(saidas, Vector3.new(Planta.ponto(n))) end end

	--- quem ainda joga: { id, plr, pos, lanterna, agachado, caido, olho, olhar }; empe = só quem está de pé (ou escondido)
	local function gente(empe)
		local t = {}
		for _, plr in ipairs(ctx.jogadores()) do
			local e = ctx.estado(plr)
			local i = (e == "vivo" or e == "escondido" or (not empe and e == "caido")) and ctx.Jogadores.info(plr)
			if i then
				i.id, i.plr, i.caido, i.vivo = plr.UserId, plr, e == "caido", e == "vivo"
				table.insert(t, i)
			end
		end
		return t
	end
	local function noSaguao(g) -- alguém de pé onde as figuras estão?
		for _, x in ipairs(g) do
			local a = x.vivo and Planta.sala(x.pos.X, x.pos.Y, x.pos.Z)
			if a and a.id == "saguao" then return true end
		end
		return false
	end
	local function attr(f, k, v) if f.modelo:GetAttribute(k) ~= v then f.modelo:SetAttribute(k, v) end end
	local function vestir(f)
		attr(f, "Lanterna", f.lanterna)
		attr(f, "Agachado", f.agachado)
		attr(f, "Estado", f.caido and "caido" or "vivo")
	end
	local function recolher()
		for _, f in ipairs(S.st and S.st.figuras or {}) do
			if f.modelo then f.modelo:Destroy() end
			f.modelo = nil
		end
	end
	--- as que não são a escolhida quebram como espelho (o cliente desfaz o corpo) e somem
	local function quebrar(menos)
		for _, f in ipairs(S.st.figuras) do
			if f ~= menos and f.modelo then
				local m = f.modelo
				f.modelo = nil
				f.prompt.Enabled = false
				m:SetAttribute("Lanterna", false)
				m:SetAttribute("Quebrou", true)
				ctx.depois(0.8, function() m:Destroy() end)
			end
		end
	end

	--- pede ao Roblox a aparência de cada um antes de precisar dela (leva um tempo)
	function S.preparar()
		for _, g in ipairs(gente(false)) do
			local plr = g.plr
			if not S.moldes[g.id] then
				S.moldes[g.id] = "pedido"
				ctx.spawn(function()
					local m, como = (ctx.corpo or Imitacao.corpo)(plr)
					if S.moldes[g.id] ~= "pedido" then -- a partida acabou enquanto o Roblox respondia
						if m then m:Destroy() end
						return
					end
					S.moldes[g.id] = m
					if m then S.diag.corpos[como or "teste"] = (S.diag.corpos[como or "teste"] or 0) + 1 end
				end)
			end
		end
	end
	local function corpo(plr)
		local m = S.moldes[plr.UserId]
		if typeof(m) == "Instance" then return m:Clone() end
		return Imitacao.copia(plr) -- o pedido ainda não voltou: copia o personagem como está
	end

	local function roda()
		local st, donos, por = S.st, gente(true), {}
		if not st then return end
		if #donos == 0 then -- todos caídos: espera alguém levantar
			ctx.depois(1, roda)
			return
		end
		for _, g in ipairs(donos) do por[g.id] = g end
		recolher()
		Regra.sortear(st, donos, pontos, C, ctx.rng, ctx.agora(), S.imita)
		for _, f in ipairs(st.figuras) do
			local g = por[f.dono]
			local m = corpo(g.plr)
			if not m then
				S.diag.falhas = S.diag.falhas + 1
				return S.desistir()
			end
			f.modelo = m
			ctx.vestir(g.plr, m) -- a roupa que a pessoa usa agora
			local raiz = Imitacao.figura(m, f.pos, Regra.mirar(f, donos) or g.pos)
			m.Name = "Reflexo"
			m:SetAttribute("Canhoto", not f.falso)
			m:SetAttribute("Itens", ctx.itens(g.plr)) -- a lanterna especial de quem comprou aparece em todos os reflexos: ela não entrega nenhum
			vestir(f)
			f.prompt = Prompts.criar(raiz, { acao = "apontar", objeto = "reflexo", nome = g.plr.DisplayName or g.plr.Name, segurar = C.SEGURAR, dist = C.DIST, fn = function(plr) ctx.aoApontar(plr, f.i) end })
			Imitacao.mostrar(m, ctx.H.pasta)
		end
		S.diag.rodas = S.diag.rodas + 1
		S.dica, S.proxFala, S.proxPasso = false, 0, 0
		ctx.evento({ tipo = "reflexo", fase = "chegam", roda = st.rodas })
		ctx.mudou()
	end
	local function apagar() -- a luz cai antes; as figuras chegam no escuro
		S.st.fase = "apaga"
		quebrar(nil)
		ctx.Luzes.ligar("terreo", false)
		ctx.evento({ tipo = "apagao", s = C.APAGA })
		ctx.depois(C.APAGA, roda)
	end

	--- começa: ele some de onde estiver (agora é um dos reflexos)
	function S.comecar()
		S.st = Regra.nova()
		S.frase = math.floor(ctx.rng() * FRASES) + 1
		if M.ia.estado ~= "OCULTO" then
			M.sumir()
			M.ocultar()
		end
		S.preparar()
		apagar()
	end
	local function acabar(certo)
		recolher()
		S.st = nil
		ctx.Luzes.ligar("terreo", true)
		ctx.aoFim(certo)
	end
	--- algo deu errado no servidor: a partida segue sem a etapa
	function S.desistir() if S.st then acabar(nil) end end
	function S.parar()
		recolher()
		S.st = nil
		for _, m in pairs(S.moldes) do if typeof(m) == "Instance" then m:Destroy() end end
		S.moldes = {}
	end

	--- alguém segurou o botão na figura i (nil = o tempo acabou) -> valeu?, motivo
	function S.apontar(plr, i)
		local st = S.st
		local f = st and i and st.figuras[i]
		if not st then return false, "etapa" end
		if plr and (not f or not f.modelo or (ctx.pos(plr) - f.pos).Magnitude > C.DIST + 4) then return false, "longe" end
		local r = Regra.apontar(st, i, ctx.agora(), C)
		if not r then return false, "etapa" end
		local falso
		for _, x in ipairs(st.figuras) do if x.falso then falso = x end end
		local ev = { tipo = "reflexo", fase = r, id = plr and plr.UserId or nil, quem = plr and plr.Name or nil, pos = (f or falso).pos, chances = C.CHANCES - st.erros }
		if r == "certo" then
			S.diag.certos = S.diag.certos + 1
			quebrar(f)
			f.prompt.Enabled = false
			Imitacao.alisar(f.modelo)
			f.modelo:SetAttribute("Revelado", true)
			ctx.evento(ev)
			ctx.depois(C.REVELA, function() acabar(true) end)
		else
			S.diag.errados = S.diag.errados + 1
			quebrar(nil)
			ctx.evento(ev)
			M.surgir(Regra.surge(falso, saidas, gente(true), C), C.GRITO)
			if r == "ultimo" then ctx.depois(C.GRITO, function() acabar(false) end) end
		end
		ctx.mudou()
		return true, r
	end
	--- "roda" (há figuras de pé) | "castigo" (ele está solto) | "apaga" | "certo" | "fim" | nil
	function S.fase() return S.st and S.st.fase end

	local function vivas(st, dt, agora)
		local todos, por = gente(false), {}
		for _, g in ipairs(todos) do por[g.id] = g end
		for _, f in ipairs(st.figuras) do
			if not por[f.dono] then return apagar() end -- o dono morreu ou saiu: a roda recomeça sem castigo
		end
		if noSaguao(todos) then st.tempo = st.tempo + dt end
		if st.tempo >= C.LIMITE then return S.apontar(nil, nil) end
		local sinais, empe = Regra.sinais(st, C), {}
		for _, g in ipairs(todos) do if g.vivo then table.insert(empe, g) end end
		for _, f in ipairs(st.figuras) do
			if Regra.obedecer(f, por[f.dono], agora) then vestir(f) end
			local alvo = Regra.mirar(f, #empe > 0 and f.falso and empe or todos)
			if alvo then
				local d = alvo + Vector3.new(0, 1, 0) - (f.pos + CABECA)
				if d.Magnitude > 0.5 and (not f.olhar or f.olhar:Dot(d.Unit) < 0.998) then
					f.olhar = d.Unit
					attr(f, "Olhar", f.olhar)
				end
			end
			if f.falso then
				if sinais.fala and agora >= S.proxFala then
					S.proxFala = agora + C.REPETE
					S.diag.falas = S.diag.falas + 1
					ctx.evento({ tipo = "reflexo", fase = "fala", id = f.dono, i = S.frase, pos = f.pos + CABECA })
				end
				if sinais.anda and alvo and agora >= S.proxPasso then
					S.proxPasso = agora + 1
					local p = Regra.chegar(f, alvo, C, function(p)
						for _, o in ipairs(st.figuras) do if o ~= f and (o.pos - p).Magnitude < 3 then return false end end
						return Planta.livre(p.X, p.Y + 0.2, p.Z, 1, 6) and not Percepcao.olhando(empe, f.pos + CABECA, 0.45, ctx.linha) and not Percepcao.olhando(empe, p + CABECA, 0.45, ctx.linha)
					end)
					if p then
						f.pos, S.proxPasso = p, agora + C.ANDA_CADA
						Imitacao.por(f.modelo, p, alvo)
						S.diag.passos = S.diag.passos + 1
					end
				end
				attr(f, "Inclina", math.floor(sinais.inclina * 10 + 0.5) / 10)
			end
		end
		if sinais.dica and not S.dica then
			S.dica = true
			ctx.evento({ tipo = "reflexo", fase = "dica" })
		end
	end
	--- 10 Hz
	function S.passo(dt)
		local st, agora = S.st, ctx.agora()
		if not st then return end
		if st.fase == "roda" then
			vivas(st, dt, agora)
		elseif st.fase == "castigo" and Regra.volta(st, agora, M.ia.estado == "CHASE", noSaguao(gente(true)), C) then
			if M.ia.estado ~= "OCULTO" then
				M.sumir()
				M.ocultar()
			end
			apagar()
		end
	end
	return S
end

return Reflexos

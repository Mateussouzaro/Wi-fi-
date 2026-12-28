-- Roteiro: o Capítulo 1 acontecendo no hotel (Story: FACELESS-SISTEMAS). As regras são de Shared/Capitulo; aqui elas viram mundo: itens,
-- portas que destrancam, luz que cai e volta, gravações, elevador que desce, portão e perseguição final. Todo pedido chega com o
-- jogador e é conferido de novo (vivo, perto, mesma sala, etapa certa).
local Roteiro = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Cap = require(Shared.Capitulo)
local Planta = require(Shared.Planta)
local Modelos = require(script.Parent.Modelos)
local Itens = require(script.Parent.Itens)
local Reflexos = require(script.Parent.Reflexos)
local Segredos = require(script.Parent.Segredos)

--- ctx = { H, Portas, Luzes, Jogadores, Monstro, agora, rng, spawn, agendar(s, fn), linha(a, b), falhou(nome, erro), evento(ev), enviar(plr, ev), Esconderijos,
---   aviso(plr, chave), jogadores(), estado(plr), vivo(plr) -> bool, emJogo(plr) -> bool, pos(plr), mudou(), aoFugir(plr), aoDocumento(plr, id, novo) }
function Roteiro.criar(ctx)
	local CC, AU = Config.CAPITULO, Config.MONSTRO.AUDICAO
	local H, D = ctx.H, ctx.H.planta.dados
	local S = { cap = nil, fita = nil, alav = nil, elev = { fase = "parado" }, geracao = 0, tocando = 0 }
	local usar
	local function depois(s, fn) -- só vale para a partida atual
		local g = S.geracao
		ctx.agendar(s, function() if g == S.geracao then fn() end end)
	end
	S.itens = Itens.criar(H, function(plr, tipo, i) return usar(plr, tipo, i) end, depois)
	local portaoBase = H.portao and H.portao.colisao.CFrame

	local function luz(circuito, sim) ctx.Luzes.ligar(circuito, sim) end
	local function grade(vao, peca, grupo, aberta, s)
		if H.itens[peca] then Modelos.mover(H.itens[peca].modelo, grupo, aberta and 1 or 0, s or 1.4) end
		if H.grades[vao] then H.grades[vao].CanCollide = not aberta end
	end
	local function portao(p, s)
		if not H.portao then return end
		Modelos.mover(H.portao.modelo, "Folha", p, s or 0.2)
		H.portao.colisao.CFrame = portaoBase * CFrame.new(0, 10 * p, 0)
	end
	local function estadoPeca(nome, v) if S.itens.fixos[nome] then S.itens.fixos[nome].modelo:SetAttribute("Estado", v) end end
	local function naSala(plr, id)
		local p = ctx.pos(plr)
		local s = p and Planta.sala(p.X, p.Y, p.Z)
		return s ~= nil and s.id == id
	end
	--- perto e na mesma sala do ponto?
	local function alcanca(plr, alvo, dist)
		local p = ctx.pos(plr)
		if not p or not alvo or (p - alvo).Magnitude > (dist or Config.INTERAGIR.DIST) then return false end
		local a, b = Planta.sala(p.X, p.Y, p.Z), Planta.sala(alvo.X, alvo.Y, alvo.Z)
		return a == b or (a ~= nil and b ~= nil and a.quarto ~= nil and a.quarto == b.quarto)
	end

	S.segredos = Segredos.criar(ctx, { usar = function(plr, tipo, i) return usar(plr, tipo, i) end, alcanca = alcanca, depois = depois })

	local function objetivo(plr, chave)
		ctx.evento({ tipo = "objetivo", chave = chave, quem = plr and plr.Name or nil, id = plr and plr.UserId or nil })
		ctx.mudou()
	end

	-- identificar a imitação: entre o código e o elevador
	local mudarEtapa
	S.reflexos = Reflexos.criar({ H = H, itens = ctx.itens, vestir = ctx.vestir or function() return false end, Luzes = ctx.Luzes, Jogadores = ctx.Jogadores, Monstro = ctx.Monstro, agora = ctx.agora, rng = ctx.rng, spawn = ctx.spawn, depois = depois,
		evento = ctx.evento, jogadores = ctx.jogadores, estado = ctx.estado, pos = ctx.pos, linha = ctx.linha, mudou = ctx.mudou, corpo = ctx.corpo,
		aoApontar = function(plr, i) return usar(plr, "reflexo", i) end,
		aoFim = function(certo)
			mudarEtapa(Cap.identificar(S.cap, certo))
			if certo == false then return end -- ele já está solto
			depois(Config.IMITACAO.RODA.RESPIRO, function() if ctx.Monstro.ia.estado == "OCULTO" and S.cap.etapa ~= "fim" then ctx.Monstro.acordar() end end)
		end })
	--- a etapa do saguão ou o tanque do laboratório estão no ar? (o diretor de sustos espera)
	function S.quieto() return S.reflexos.fase() ~= nil or S.segredos.ocupado() end

	-- o que muda no mundo quando a etapa muda
	local ENTRAR = {
		energia = function()
			ctx.Portas.destrancar("chave")
			depois(CC.APAGA_DEPOIS, function()
				for _, c in ipairs({ "terreo", "andar", "elevador" }) do luz(c, false) end
				ctx.evento({ tipo = "apagao" })
				ctx.Monstro.acordar()
			end)
			for i = 1, CC.GERADORES do S.itens.ligar("gerador" .. i, true) end
		end,
		fusiveis = function()
			for _, c in ipairs({ "terreo", "andar", "subsolo", "elevador" }) do luz(c, true) end
			ctx.Portas.destrancar("energia")
			ctx.evento({ tipo = "energia" })
			S.itens.ligar("caixa", true)
			if S.itens.fixos.caixa then Modelos.mover(S.itens.fixos.caixa.modelo, "Tampa", 1, 0.8) end
		end,
		gravacoes = function()
			ctx.Portas.destrancar("fusiveis")
			luz("seguranca", true)
			estadoPeca("caixa", 1)
			S.itens.ligar("caixa", false)
			S.itens.ligar("gravador", true)
		end,
		codigo = function()
			S.itens.ligar("gravador", false)
			S.itens.ligar("teclado", true)
			if Config.IMITACAO.LIGADA then S.reflexos.preparar() end
		end,
		imitacao = function()
			S.itens.ligar("teclado", false)
			if Config.IMITACAO.LIGADA then S.reflexos.comecar() else mudarEtapa(Cap.identificar(S.cap, nil)) end
		end,
		elevador = function()
			S.elev = { fase = "aberto", desde = ctx.agora() }
			grade("elev2", "cabine_t", "GradeFrente", true)
			if H.molduras.elev2 then Modelos.mover(H.molduras.elev2, "Ponteiro", 0, 0.5) end
			ctx.evento({ tipo = "elevador", fase = "chegou", pos = H.grades.elev2 and H.grades.elev2.Position })
			ctx.Jogadores.ruido(Vector3.new(26, 3, 40), AU.ELEVADOR, "elevador", 1.5)
		end,
		fuga = function()
			ctx.Portas.destrancar("final")
			luz("garagem", true)
			S.itens.ligar("alavanca", true)
		end,
	}
	function mudarEtapa(e)
		if e then ctx.evento({ tipo = "etapa", etapa = e }) end
		if e and ENTRAR[e] then ENTRAR[e]() end
		ctx.mudou()
	end

	--- capítulo novo para n jogadores na dificuldade dif
	function S.montar(n, dif)
		S.geracao = S.geracao + 1
		S.cap = Cap.novo(D, CC, n, ctx.rng)
		S.reflexos.parar()
		S.reflexos.imita = dif.imita == true
		S.fita, S.alav, S.elev, S.tocando = nil, nil, { fase = "parado" }, 0
		S.provocou = nil
		S.itens.limpar()
		S.itens.chave(S.cap.chave.ponto)
		for i, f in ipairs(S.cap.fusiveis) do S.itens.fusivel(i, f) end
		S.itens.baterias(dif.baterias, ctx.rng)
		for _, nome in ipairs({ "gerador1", "gerador2", "caixa", "alavanca" }) do estadoPeca(nome, 0) end
		for i = 1, CC.GERADORES do
			local g = S.itens.fixos["gerador" .. i]
			if g then
				Modelos.mover(g.modelo, "Alavanca", 0, 0.2)
				g.modelo:SetAttribute("Ventoinha", false)
			end
		end
		if S.itens.fixos.caixa then Modelos.mover(S.itens.fixos.caixa.modelo, "Tampa", 0, 0.2) end
		if S.itens.fixos.alavanca then Modelos.mover(S.itens.fixos.alavanca.modelo, "Haste", 0, 0.2) end
		if S.itens.fixos.tampa then Modelos.mover(S.itens.fixos.tampa.modelo, "Tampa", 0, 0.2) end
		if S.itens.fixos.relogio then S.itens.fixos.relogio.modelo:SetAttribute("Hora", S.cap.codigo[1]) end -- o relógio do saguão parou nesta hora
		ctx.Portas.reiniciar()
		S.segredos.montar()
		grade("elev2", "cabine_t", "GradeFrente", false, 0.2)
		grade("elev2s", "cabine_s", "GradeTras", false, 0.2)
		portao(0)
		for _, c in ipairs({ "andar", "subsolo", "seguranca", "garagem" }) do luz(c, false) end
		luz("terreo", true)
		luz("elevador", true)
		ctx.mudou()
		return S.cap
	end

	local USAR = {
		chave = function(plr)
			if not alcanca(plr, S.itens.onde("Chave")) then return false, "longe" end
			local e = Cap.pegarChave(S.cap)
			if not e then return false, "etapa" end
			S.itens.remover("Chave")
			ctx.Jogadores.ruido(ctx.pos(plr), AU.ITEM, "item")
			objetivo(plr, "achou_chave")
			mudarEtapa(e)
			return true
		end,
		fusivel = function(plr, i)
			if not alcanca(plr, S.itens.onde("Fusivel" .. tostring(i))) then return false, "longe" end
			if not Cap.pegarFusivel(S.cap, i, plr.UserId) then return false, "etapa" end
			S.itens.remover("Fusivel" .. i)
			ctx.Jogadores.ruido(ctx.pos(plr), AU.ITEM, "item")
			objetivo(plr, "achou_fusivel")
			return true
		end,
		bateria = function(plr, i)
			if not alcanca(plr, S.itens.onde("Bateria" .. tostring(i))) then return false, "longe" end
			if not ctx.Jogadores.guardarBateria(plr) then
				ctx.aviso(plr, "bolso_cheio")
				return false, "cheio"
			end
			S.itens.remover("Bateria" .. i)
			ctx.aviso(plr, "bateria")
			return true
		end,
		documento = function(plr, id)
			local f = S.itens.fixos[id]
			if not f or not alcanca(plr, f.pos) then return false, "longe" end
			ctx.enviar(plr, { tipo = "documento", id = id })
			ctx.aoDocumento(plr, id, Cap.documento(S.cap, id))
			S.segredos.leu(id)
			ctx.mudou()
			return true
		end,
		gerador = function(plr, i)
			local f = S.itens.fixos["gerador" .. tostring(i)]
			if not f or not alcanca(plr, f.pos) then return false, "longe" end
			local r = Cap.gerador(S.cap, i)
			if not r then return false, "etapa" end
			S.itens.ligar("gerador" .. i, false)
			Modelos.mover(f.modelo, "Alavanca", 1, 0.6)
			f.modelo:SetAttribute("Ventoinha", true)
			f.modelo:SetAttribute("Estado", 1)
			ctx.evento({ tipo = "gerador", i = i, pos = f.pos })
			ctx.Jogadores.ruido(f.pos, AU.GERADOR, "gerador", 2)
			objetivo(plr, "ligou_gerador")
			if r ~= "ligou" then depois(1.4, function() mudarEtapa(r) end) end
			return true
		end,
		caixa = function(plr)
			local f = S.itens.fixos.caixa
			if not f or not alcanca(plr, f.pos) then return false, "longe" end
			local n, e = Cap.colocarFusiveis(S.cap, plr.UserId)
			if n == 0 then
				ctx.aviso(plr, "sem_fusivel")
				return false, "sem_fusivel"
			end
			S.itens.encaixar(Cap.colocados(S.cap))
			ctx.evento({ tipo = "encaixe", pos = f.pos })
			objetivo(plr, "pos_fusivel")
			if e then mudarEtapa(e) end
			return true
		end,
		gravador = function(plr)
			local f = S.itens.fixos.gravador
			local i = Cap.proximaFita(S.cap, CC)
			if not f or not alcanca(plr, f.pos) then return false, "longe" end
			if S.cap.etapa ~= "gravacoes" or not i or S.fita then return false, "etapa" end
			S.fita = { i = i, resta = CC.GRAVACAO_S, vazio = 0 }
			for _, p in ipairs(ctx.jogadores()) do
				if ctx.vivo(p) and naSala(p, "seguranca") then ctx.enviar(p, { tipo = "fita", i = i, dur = CC.GRAVACAO_S, valor = S.cap.codigo[i], n = S.cap.n }) end
			end
			return true
		end,
		teclado = function(plr)
			local f = S.itens.fixos.teclado
			if not f or not alcanca(plr, f.pos) then return false, "longe" end
			if S.cap.etapa ~= "codigo" then return false, "etapa" end
			ctx.enviar(plr, { tipo = "teclado" })
			return true
		end,
		reflexo = function(plr, i) return S.reflexos.apontar(plr, i) end,
		alavanca = function(plr)
			local f = S.itens.fixos.alavanca
			if not f or not alcanca(plr, f.pos) then return false, "longe" end
			if S.cap.etapa ~= "fuga" or S.cap.portao >= 1 then return false, "etapa" end
			if S.alav == plr then S.alav = nil return true end
			if S.alav then
				ctx.aviso(plr, "ja_segura")
				return false, "ocupado"
			end
			S.alav = plr
			S.itens.ligar("alavanca", false)
			Modelos.mover(f.modelo, "Haste", 1, 0.4)
			ctx.evento({ tipo = "alavanca", id = plr.UserId, pos = f.pos })
			ctx.mudou()
			return true
		end,
		telefone = function(plr)
			local f = S.itens.fixos.telefone
			if not f or not alcanca(plr, f.pos) then return false, "longe" end
			local tocava = ctx.agora() < S.tocando
			S.tocando = 0
			f.modelo:SetAttribute("Tocando", false)
			ctx.enviar(plr, { tipo = "fala", chave = tocava and ("tel_" .. (math.floor(ctx.rng() * 5) + 1)) or "tel_mudo", som = "telefone_fora", s = 5 })
			return true
		end,
		movel = function(plr, id)
			local f = S.itens.fixos[id]
			if not f or not f.abre or not alcanca(plr, f.pos) then return false, "longe" end
			if f.aberto then return false, "etapa" end
			local n = S.itens.abrir(id)
			ctx.evento({ tipo = "som3d", som = f.abre.som, pos = f.pos, alcance = 35 })
			ctx.Jogadores.ruido(f.pos, AU.ITEM, "item")
			if n == 0 then ctx.aviso(plr, "vazio") end
			return true
		end,
		mural = function(plr, sala) return S.segredos.mural(plr, sala) end,
		tampa = function(plr) -- uma vez por partida
			local f = S.itens.fixos.tampa
			if not f or not alcanca(plr, f.pos) then return false, "longe" end
			if not f.prompt.Enabled then return false, "etapa" end
			S.itens.ligar("tampa", false)
			Modelos.mover(f.modelo, "Tampa", 1, 1.3)
			ctx.evento({ tipo = "som3d", som = "tampa_prata", pos = f.pos, alcance = 25 })
			ctx.Jogadores.ruido(f.pos, AU.ITEM, "item")
			depois(1.2, function() ctx.enviar(plr, { tipo = "fala", chave = "tampa", s = 4.5 }) end)
			return true
		end,
		relogio = function(plr)
			local f = S.itens.fixos.relogio
			if not f or not alcanca(plr, f.pos) then return false, "longe" end
			ctx.enviar(plr, { tipo = "fala", chave = "relogio", a = S.cap.codigo[1], s = 4 })
			return true
		end,
	}
	--- pedido vindo de um botão do mundo -> ok, motivo
	function usar(plr, tipo, i)
		if not S.cap or not ctx.vivo(plr) or not USAR[tipo] then return false, "estado" end
		return USAR[tipo](plr, i)
	end
	S.usar = usar

	--- código digitado no elevador
	function S.digitar(plr, digitos)
		local f = S.itens.fixos.teclado
		if not S.cap or not ctx.vivo(plr) or not f or not alcanca(plr, f.pos, 13) then return false, "longe" end
		local r, motivo = Cap.digitar(S.cap, digitos)
		if r then
			f.modelo:SetAttribute("Estado", 1)
			ctx.evento({ tipo = "codigo_certo", pos = f.pos })
			objetivo(plr, "codigo_certo")
			mudarEtapa(r)
			return true
		end
		if motivo == "errado" then
			ctx.Jogadores.ruido(f.pos, AU.TECLADO, "teclado", 1)
			ctx.evento({ tipo = "codigo_errado", pos = f.pos })
		end
		ctx.enviar(plr, { tipo = "teclado_erro", motivo = motivo })
		return false, motivo
	end
	function S.soltar(plr)
		if S.alav ~= plr then return false end
		S.alav = nil
		return true
	end
	--- caiu de vez ou saiu do jogo: os fusíveis ficam no chão
	function S.largar(plr, pos)
		S.soltar(plr)
		if not S.cap or not pos then return end
		local y = ctx.chao and ctx.chao(pos) or pos.Y - 3
		for _, i in ipairs(Cap.largar(S.cap, plr.UserId, Vector3.new(pos.X, y + 0.05, pos.Z))) do
			local f = S.cap.fusiveis[i]
			f.pos = f.pos + Vector3.new((i - 2) * 0.9, 0, 0)
			S.itens.fusivel(i, f)
			ctx.mudou()
		end
	end

	-- elevador: aberto -> fechando -> descendo -> embaixo -> (volta para quem ficou)
	local function naCabine(p, y) return p.X > 30.4 and p.X < 39.6 and p.Z > 35.6 and p.Z < 44.4 and p.Y > y - 1 and p.Y < y + 9 end
	local function dentro()
		local t, fora = {}, 0
		for _, plr in ipairs(ctx.jogadores()) do
			local p = ctx.emJogo(plr) and ctx.pos(plr)
			if p then
				if naCabine(p, 0) then table.insert(t, plr) elseif ctx.vivo(plr) and p.Y > -8 then fora = fora + 1 end
			end
		end
		return t, fora
	end
	local function elevador(agora)
		local e = S.elev
		if e.fase == "aberto" then
			local t, fora = dentro()
			if #t == 0 then e.desdeCheio = nil return end
			e.desdeCheio = e.desdeCheio or agora
			if (fora == 0 and agora - e.desdeCheio >= 1.2) or agora - e.desdeCheio >= CC.ELEVADOR_ESPERA then
				S.elev = { fase = "fechando", desde = agora }
				grade("elev2", "cabine_t", "GradeFrente", false, CC.ELEVADOR_FECHA * 0.8)
				ctx.evento({ tipo = "elevador", fase = "fechando", pos = Vector3.new(35, 4, 40) })
			end
		elseif e.fase == "fechando" and agora - e.desde >= CC.ELEVADOR_FECHA then
			S.elev = { fase = "descendo", desde = agora }
			if H.molduras.elev2 then Modelos.mover(H.molduras.elev2, "Ponteiro", 1, CC.ELEVADOR_DESCE) end
			for _, p in ipairs(dentro()) do ctx.enviar(p, { tipo = "elevador", fase = "descendo", dur = CC.ELEVADOR_DESCE }) end
		elseif e.fase == "descendo" then
			if not e.levou and agora - e.desde >= CC.ELEVADOR_DESCE * 0.5 then
				e.levou = true -- as duas cabines são iguais: a troca acontece no escuro, no meio da descida
				for _, plr in ipairs(dentro()) do
					ctx.Jogadores.liberar(plr, 2)
					local ch = plr.Character
					ch:PivotTo(ch:GetPivot() + Vector3.new(0, -14, 0))
					e.alguem = true
				end
			elseif agora - e.desde >= CC.ELEVADOR_DESCE then
				S.elev = { fase = "embaixo", desde = agora }
				grade("elev2s", "cabine_s", "GradeTras", true)
				ctx.evento({ tipo = "elevador", fase = "chegou", pos = Vector3.new(40, -10, 40) })
				local et = Cap.desceu(S.cap)
				if et then mudarEtapa(et) end
			end
		elseif e.fase == "embaixo" and agora - e.desde >= CC.ELEVADOR_VOLTA then
			local ficou = false
			for _, plr in ipairs(ctx.jogadores()) do
				local p = ctx.emJogo(plr) and ctx.pos(plr)
				if p and p.Y > -8 then ficou = true end
			end
			if ficou then -- a cabine volta para buscar quem ficou
				S.elev = { fase = "aberto", desde = agora }
				grade("elev2", "cabine_t", "GradeFrente", true)
				ctx.evento({ tipo = "elevador", fase = "chegou", pos = Vector3.new(30, 4, 40) })
			end
		end
	end

	local function gravacao(dt)
		local f = S.fita
		if not f then return end
		local alguem = false
		for _, p in ipairs(ctx.jogadores()) do if ctx.vivo(p) and naSala(p, "seguranca") then alguem = true end end
		f.vazio = alguem and 0 or f.vazio + dt
		if f.vazio > 1.5 then
			S.fita = nil
			ctx.evento({ tipo = "fita_fim", i = f.i, visto = false })
			return
		end
		f.resta = f.resta - dt
		if f.resta <= 0 then
			S.fita = nil
			local dig, e = Cap.viuFita(S.cap, f.i, CC)
			ctx.evento({ tipo = "fita_fim", i = f.i, visto = true, digito = dig })
			ctx.mudou()
			if e then mudarEtapa(e) end
		end
	end

	local function fuga(dt, agora)
		local cap, f = S.cap, S.itens.fixos.alavanca
		local segura = S.alav
		if segura and (not ctx.vivo(segura) or not f or not alcanca(segura, f.pos, 9)) then segura, S.alav = nil, nil end
		if f and not segura and cap.portao < 1 and not f.prompt.Enabled then
			f.prompt.Enabled = true
			Modelos.mover(f.modelo, "Haste", 0, 0.5)
			ctx.evento({ tipo = "alavanca", pos = f.pos })
			ctx.mudou()
		end
		local antes = cap.portao
		local p, abriu = Cap.alavanca(cap, segura ~= nil, dt, CC)
		if p ~= antes then
			portao(p, 0.25)
			ctx.mudou()
			if segura then ctx.Jogadores.ruido(f.pos, AU.PORTAO, "portao", 0.4) end
			if p >= CC.PORTAO_PROVOCA and antes < CC.PORTAO_PROVOCA and not S.provocou then
				S.provocou = agora
				ctx.Monstro.final()
				ctx.evento({ tipo = "final" })
			end
		end
		if abriu then
			S.alav = nil
			f.prompt.Enabled = false
			estadoPeca("alavanca", 1)
			ctx.evento({ tipo = "portao_aberto", pos = Vector3.new(D.SAIDA.x - 20, -8, 20) })
		end
		if S.provocou and agora - S.provocou > 5 then -- na garagem ele não desiste
			S.provocou = agora
			if ctx.Monstro.ia.estado ~= "CHASE" and ctx.Monstro.ia.estado ~= "SEARCH" then ctx.Monstro.provocar() end
		end
		for _, plr in ipairs(ctx.jogadores()) do
			local q = ctx.vivo(plr) and ctx.pos(plr)
			if q and q.X >= D.SAIDA.x and q.X < D.SAIDA.x + 30 and q.Z > D.SAIDA.z0 - 1 and q.Z < D.SAIDA.z1 + 1 then ctx.aoFugir(plr) end
		end
	end

	--- 10 Hz
	function S.passo(dt)
		if not S.cap then return end
		local agora = ctx.agora()
		gravacao(dt)
		if S.elev.fase ~= "parado" then elevador(agora) end
		if S.cap.etapa == "fuga" then fuga(dt, agora) end
		local ok, err = pcall(S.segredos.passo)
		if not ok then ctx.falhou("segredos", err) end
		if S.reflexos.fase() ~= nil then
			local ok, err = pcall(S.reflexos.passo, dt)
			if not ok then
				ctx.falhou("reflexos", err)
				S.reflexos.desistir()
			end
		end
		if S.tocando > 0 and agora >= S.tocando then
			S.tocando = 0
			if S.itens.fixos.telefone then S.itens.fixos.telefone.modelo:SetAttribute("Tocando", false) end
		end
	end
	--- o telefone do corredor toca por s segundos
	function S.tocarTelefone(s)
		local f = S.itens.fixos.telefone
		if not f then return nil end
		S.tocando = ctx.agora() + s
		f.modelo:SetAttribute("Tocando", true)
		return f.pos
	end
	--- para os clientes: Capitulo.resumo + quem segura a alavanca e a fase do elevador
	function S.resumo()
		if not S.cap then return nil end
		local r = Cap.resumo(S.cap, CC)
		r.alavanca = S.alav and S.alav.UserId or nil
		r.elevador = S.elev.fase
		if S.reflexos.fase() == "castigo" then r.texto = "obj_castigo" end
		r.docs = 0
		for _ in pairs(S.cap.docs) do r.docs = r.docs + 1 end
		return r
	end
	function S.encerrar()
		S.geracao = S.geracao + 1
		S.fita, S.alav, S.provocou = nil, nil, nil
		S.elev = { fase = "parado" }
		S.reflexos.parar()
		if S.cap then Cap.fim(S.cap) end
	end
	return S
end

return Roteiro

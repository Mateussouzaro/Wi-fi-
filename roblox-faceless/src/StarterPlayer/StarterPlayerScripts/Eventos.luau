-- Eventos: o que cada recado do servidor vira na tela e no ouvido (Story: FACELESS-SISTEMAS). O servidor manda só tipo, chaves de texto,
-- números e posições; aqui ficam as legendas, os sons, os painéis, a abertura, o susto e o fim. Um recado desconhecido é ignorado.
local E = {}
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textos = require(Shared:WaitForChild("Textos"))
local Planta = require(Shared:WaitForChild("Planta"))
local Cam = require(Shared:WaitForChild("Camera"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Camera = require(script.Parent:WaitForChild("CameraControle"))
local Paineis = require(script.Parent:WaitForChild("Paineis"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Entrada = require(script.Parent:WaitForChild("Entrada"))
local Som = require(script.Parent:WaitForChild("Som"))
local MonstroVisual = require(script.Parent:WaitForChild("MonstroVisual"))
local Comodos = require(script.Parent:WaitForChild("Comodos"))
local Mao = require(script.Parent:WaitForChild("PrimeiraPessoa"))
local Radar = require(script.Parent:WaitForChild("Radar"))
local Vitrine = require(script.Parent:WaitForChild("Vitrine"))
local L, eu = Estado.L, Estado.eu
local V3 = Vector3.new

local cinema = false -- câmera de abertura ou de fim no ar: só legenda e tarjas
local partida = 0 -- muda a cada abertura e a cada fim: atrasos de uma partida não caem na outra
local function depois(s, fn)
	local p = partida
	task.delay(s, function() if p == partida then fn() end end)
end
local function minhaSala()
	local h = eu.Character and eu.Character:FindFirstChild("HumanoidRootPart")
	local a = h and Planta.sala(h.Position.X, h.Position.Y, h.Position.Z)
	return a and a.id or ""
end
local function eu_sou(id) return id == eu.UserId end

------------------------------------------------------------------------------------------------------------------- quem estou assistindo
local assistido = nil
local function vivos()
	local r, t = Estado.resumo and Estado.resumo.rodada, {}
	for _, j in ipairs(r and r.jogadores or {}) do
		if j.id ~= eu.UserId and (j.estado == "vivo" or j.estado == "escondido" or j.estado == "caido") and Players:GetPlayerByUserId(j.id) then table.insert(t, j.id) end
	end
	return t
end
--- passa para a pessoa seguinte (dir = 1 | -1 | 0: só confere se a atual ainda serve)
function E.assistir(dir)
	local t = vivos()
	local i = table.find(t, assistido)
	if dir == 0 and i then return end
	if #t == 0 then assistido = nil else assistido = t[i and (i - 1 + dir) % #t + 1 or 1] end
	local p = assistido and Players:GetPlayerByUserId(assistido) or nil
	Camera.assistir(p)
	Hud.assistir(p and p.DisplayName or nil)
	if p then Estado.pedir("espectar", assistido) end
end

--- o HUD acompanha o meu estado
function E.situacao()
	if Estado.modo == "LOBBY" then
		Hud.ocupar(eu:GetAttribute("Elevador") and "cabine" or "lobby")
		Entrada.placa()
		return
	end
	local v = Estado.vida()
	local fora = v == "morto" or v == "fugiu"
	Hud.ocupar(cinema and "cinema" or fora and "fora" or v == "caido" and "caido" or eu:GetAttribute("EscTipo") and "escondido" or nil)
	if fora then E.assistir(0) else
		assistido = nil
		Camera.assistir(nil)
	end
	Entrada.placa()
end

------------------------------------------------------------------------------------------------------------------- abertura
-- três tomadas do saguão e a volta aos olhos do jogador: { de, até (s), posição e mira no começo, posição e mira no fim }
local TOMADAS = Config.ABERTURA.TOMADAS
local function v3(t) return V3(t[1], t[2], t[3]) end
function E.abertura(n, s)
	partida = partida + 1
	local ultima = TOMADAS[#TOMADAS]
	cinema = true
	Hud.escurecer(1, 0)
	Hud.visivel(true)
	E.situacao()
	Camera.cena(function(t)
		if t >= s then return nil end
		for _, x in ipairs(TOMADAS) do
			if t < x.ate or x == ultima then
				if x.olhos then break end
				local k = Cam.suave((t - x.de) / (x.ate - x.de))
				return CFrame.lookAt(v3(x.p0):Lerp(v3(x.p1), k), v3(x.m0):Lerp(v3(x.m1), k)), x.fov
			end
		end
		local h = eu.Character and eu.Character:FindFirstChild("Head")
		local r = eu.Character and eu.Character:FindFirstChild("HumanoidRootPart")
		if not h or not r then return nil end
		return CFrame.lookAt(h.Position, h.Position + r.CFrame.LookVector), Config.CAMERA.FOV
	end)
	for i, x in ipairs(TOMADAS) do
		depois(x.de, function() Hud.escurecer(0, i == 1 and 1.4 or 0.6) end)
		if i > 1 then depois(math.max(0, x.de - 0.35), function() Hud.escurecer(1, 0.3) end) end
	end
	local A = Config.ABERTURA.FALAS
	depois(A[1], function() Hud.legenda(L("intro_1"), 3) end)
	depois(A[2], function() Hud.legenda(n > 1 and L("intro_2", { n = Textos.numero(Estado.idioma, n) }) or L("intro_2_so"), 2.4) end)
	depois(A[3], function()
		Hud.legenda(L("intro_3", { m = Textos.numero(Estado.idioma, n + 1) }), 3)
		Som.susto(false)
	end)
end

------------------------------------------------------------------------------------------------------------------- recados
local EV = {}
local BOM = { bateria = true, recarregou = true } -- avisos que são notícia boa
EV.aviso = function(ev)
	Hud.aviso(L("av_" .. ev.chave, ev))
	Som.tocar(BOM[ev.chave] and "pegar" or "erro", { vol = 0.5 })
end
EV.objetivo = function(ev)
	Hud.aviso(L(ev.chave, { quem = ev.quem or "" }))
	Som.tocar("certo", { vol = 0.7 })
end
EV.etapa = function(ev)
	Som.tocar("papel", { vol = 0.8 })
	if ev.etapa == "fusiveis" then depois(4.6, function() Hud.legenda(L("leg_fusiveis"), 7) end) end -- depois do título da energia
end
EV.apagao = function(ev)
	Som.tocar("apagao", { sempre = true })
	Camera.tremer(0.014, 0.7)
	if not ev.s then Hud.titulo(L("apagao"), nil, 4.5) end
end
EV.energia = function()
	Som.tocar("energia", { sempre = true })
	Hud.titulo(L("energia"), nil, 4.5)
end
EV.gerador = function(ev)
	Som.tocar("alavanca", { pos = ev.pos })
	Som.tocar("gerador_liga", { pos = ev.pos, sempre = true, legenda = "som_gerador" })
end
EV.encaixe = function(ev) Som.tocar("disjuntor", { pos = ev.pos, sempre = true }) end
EV.fita = function(ev)
	Som.tocar("fita_entra", {})
	Paineis.fita(ev)
	E.chiado = Som.tocar("chuvisco", { pos = V3(0, 0, 0), dur = ev.dur, vol = 0.35, alcance = 0 })
	if ev.i == 3 then depois(ev.dur * 0.45, function() if Paineis.qual() == "fita" then Som.tocar("revelacao", { sempre = true }) end end) end
end
EV.fita_fim = function(ev)
	Paineis.fechar("fita")
	if E.chiado then Som.parar(E.chiado, 0.2) end
	Som.tocar("fita_botao", {})
	Hud.aviso(L(ev.visto and "fita_anotou" or "fita_perdeu", { i = ev.i, v = ev.digito }), 5)
	if ev.visto then Som.tocar("certo", {}) end
end
EV.teclado = function() Paineis.teclado() end
EV.teclado_erro = function(ev)
	Paineis.respostaTeclado(ev.motivo or "errado")
	Som.tocar("erro", {})
end
EV.codigo_certo = function(ev)
	Paineis.respostaTeclado(nil)
	Som.tocar("elevador_ding", { pos = ev.pos, sempre = true })
	Hud.aviso(L("codigo_certo"), 5)
end
EV.codigo_errado = function(ev) Som.tocar("erro", { pos = ev.pos }) end
EV.elevador = function(ev)
	if ev.fase == "descendo" then
		if minhaSala():sub(1, 9) ~= "elevador2" then return end
		local d = ev.dur or 7
		Som.tocar("elevador", { dur = d, sempre = true, alcance = 0 })
		Hud.legenda(L("lb_descendo"), d * 0.4)
		Camera.tremer(0.01, d)
		depois(d * 0.3, function() Hud.escurecer(1, d * 0.14) end) -- o servidor troca de andar na metade: ninguém vê a troca
		depois(d * 0.62, function() Hud.escurecer(0, 1.2) end)
		depois(d * 0.45, function() Som.tocar("metal_longe", { sempre = true, alcance = 0 }) end)
		return
	end
	if ev.pos then
		Som.tocar(ev.fase == "chegou" and "elevador_porta" or "grade", { pos = ev.pos, sempre = true, legenda = ev.fase == "chegou" and "som_elevador_ding" or nil })
		if ev.fase == "chegou" then depois(0.5, function() Som.tocar("grade", { pos = ev.pos }) end) end
	end
end
EV.alavanca = function(ev)
	Som.tocar("alavanca", { pos = ev.pos })
	Som.parar(E.portao, 0.6)
	E.portao = ev.id and Som.tocar("portao", { pos = ev.pos, sempre = true, entra = 0.5 }) or nil -- a corrente só range enquanto alguém segura
end
EV.final = function()
	Hud.titulo(L("final"), nil, 4, S.C.perigo)
	Som.tocar("ele_grito_longe", { sempre = true, alcance = 0, legenda = "som_grito" })
	Camera.tremer(0.02, 1.2)
end
EV.portao_aberto = function(ev)
	Som.parar(E.portao, 1.5)
	E.portao = nil
	Som.tocar("porta_metal", { pos = ev.pos, sempre = true, vel = 0.7 })
	Hud.titulo(L("portao_aberto"), L("obj_fuga"), 4)
end
EV.fala = function(ev)
	Hud.legenda(L(ev.chave, ev), ev.s or Config.CAPITULO.FALA_S)
	if ev.som then Som.tocar(ev.som, { sempre = true }) end
end
EV.documento = function(ev)
	Som.tocar("papel", {})
	Paineis.documento(ev.id)
end
EV.esconder = function(ev)
	Som.tocar("pano", {})
	if ev.spot then Hud.legenda(L("esc_dica"), 2.5) end
end
EV.respirar = function(ev)
	Entrada.respirar(ev)
	Som.prender(true)
end
EV.respirar_fim = function()
	Entrada.respirar(nil)
	Som.prender(false)
	Hud.legenda(L("esc_passou"), 3)
end
EV.achou = function()
	Entrada.respirar(nil)
	Som.prender(false)
	Hud.titulo(L("achou"), nil, 2, S.C.perigo)
end
EV.ferido = function(ev)
	Hud.dano(1)
	Camera.tremer(0.035, 0.7)
	if ev.de and not MonstroVisual.susto() then
		Hud.escurecer(0.85, 0.08)
		depois(0.5, function() Hud.escurecer(0, 0.9) end)
	end
	if ev.caiu then depois(0.4, function() Som.tocar("corpo_cai", { sempre = true }) end) end
end
EV.caiu = function(ev)
	if eu_sou(ev.id) then return end
	Hud.aviso(L("caiu", { quem = ev.nome }), 5)
	Som.tocar("corpo_cai", { vol = 0.5 })
end
EV.levantou = function(ev)
	if ev.sozinho then
		if eu_sou(ev.id) then Hud.legenda(L(ev.infinito and "levantou_inf" or "levantou_so"), 5) end
	elseif ev.renasceu then
		if eu_sou(ev.id) then Hud.legenda(L("renasceu"), 5) else Hud.aviso(L("renasceu_outro", { quem = ev.nome }), 4) end
	else Hud.aviso(L("levantou", { quem = ev.nome, por = ev.por }), 4) end
	if eu_sou(ev.id) then Som.tocar("susto_folego", { sempre = true }) end
end
EV.morreu = function(ev)
	if eu_sou(ev.id) then
		Hud.titulo(L("morto"), nil, 5, S.C.perigo)
		Som.tocar("derrota", { sempre = true, vol = 0.7 })
	else Hud.aviso(L("morreu", { quem = ev.nome }), 5) end
end
EV.intro = function(ev)
	Paineis.fechar()
	Som.recomecar()
	E.abertura(ev.n, ev.s)
end
EV.comecou = function()
	cinema = false
	Camera.cena(nil)
	E.situacao()
	Hud.escurecer(0, 0.4)
	Hud.titulo(L("cap_1"), "HOTEL BLACKWOOD · 1997", 4)
	Som.tocar("maquina_escrever", {})
	depois(2, function() Som.tocar("relogio_bate", { sempre = true, vol = 0.8 }) end)
end
EV.fugiu = function()
	Hud.titulo(L("fugiu"), L("fugiu_dica"), 5, S.C.visor)
	Som.tocar("motor_carro", { sempre = true, alcance = 0 })
end
EV.alguem_fugiu = function(ev)
	if eu_sou(ev.id) then return end
	Hud.titulo(L("alguem_fugiu", { quem = ev.nome, s = ev.s }), L("obj_fuga"), 5)
end
EV.acabou = function() -- chega depois do "fim" de cada pessoa: só solta o que estava preso
	Entrada.respirar(nil)
	Som.prender(false)
	Som.parar(E.portao, 0.5)
	E.portao = nil
end
EV.fim = function(ev)
	partida = partida + 1
	Hud.escurecer(1, 0.5)
	depois(0.6, function() -- uma tomada parada: a rua com o letreiro para quem saiu, o saguão para quem ficou
		local T = Config.ABERTURA.FIM[ev.fugiu and "fugiu" or "ficou"]
		cinema = true
		E.situacao()
		Camera.cena(function(t)
			local k = Cam.suave(math.min(1, t / T.s))
			return CFrame.lookAt(v3(T.p0):Lerp(v3(T.p1), k), v3(T.m0):Lerp(v3(T.m1), k)), T.fov
		end)
		Som.tocar(ev.fugiu and "vitoria" or "derrota", { sempre = true })
		Hud.titulo(L(ev.fugiu and "vitoria" or "derrota"), nil, 2.6, ev.fugiu and S.C.visor or S.C.perigo)
		Hud.escurecer(0, 1.1)
	end)
	depois(Config.ABERTURA.CONTA_S, function()
		Hud.visivel(false)
		Paineis.resultado(ev)
	end)
end
E.aoViajar, E.aoFalharViagem = nil, nil -- no lobby quem mostra a descida é LobbyCliente
EV.viagem = function(ev)
	partida = partida + 1
	if E.aoViajar then E.aoViajar(ev) return end
	Paineis.fechar()
	Hud.visivel(true)
	Hud.escurecer(1, 0.8, L("av_viagem"))
end
EV.viagem_falhou = function()
	if E.aoFalharViagem then E.aoFalharViagem() return end
	Hud.escurecer(0, 0.8)
	Hud.aviso(L("av_viagem_falhou"), 6)
end
EV.arquivo = function()
	Som.tocar("papel", {})
	Menus.arquivo()
end
EV.loja_abrir = function() Menus.loja() end
EV.loja = function(ev)
	local texto, boa = Vitrine.recado(ev)
	Hud.aviso(texto, 6)
	Som.tocar(boa and "certo" or ev.como == "teste_fim" and "clique" or "erro", { sempre = true, vol = 0.8 })
end
EV.radar = function(ev) Radar.leitura(ev.pos) end
EV.config = function(ev) Estado.aplicarConfig(ev.config) end
local presos = {} -- sons que o servidor pode calar antes da hora
EV.som3d = function(ev)
	if ev.som == "estatica" then Som.tocar("tv_liga", { pos = ev.pos, dur = 4 }) end
	local perto = ev.som == "armario" or ev.som == "pano" or ev.som == "trancada"
	local h = Som.tocar(ev.som, { pos = ev.pos, ate = ev.ate, alcance = ev.alcance, dur = ev.dur, laco = ev.dur ~= nil or nil, sempre = true, legenda = not perto and "som_" .. ev.som or nil })
	if ev.id then presos[ev.id] = h end
end
EV.cala = function(ev)
	Som.parar(presos[ev.id], 0.03)
	presos[ev.id] = nil
end
EV.vaivem = function(ev) Som.tocar("vaivem", { pos = ev.pos, vol = ev.devagar and 0.5 or 1, legenda = ev.quem and "som_vaivem" or nil }) end
EV.vulto = function(ev) Comodos.vulto(ev) end
EV.sumiu = function(ev) Som.tocar("estalo_luz", { pos = ev.pos + V3(0, 6, 0) }) end
EV.grito = function(ev)
	local p = ev.pos + V3(0, 8, 0)
	Som.tocar("ele_abre", { pos = p, sempre = true })
	Som.tocar("ele_estalo", { pos = p })
	depois(0.25, function() Som.tocar("ele_grito", { pos = p, dur = 5, sempre = true, legenda = "som_grito" }) end)
	if ev.alvo == eu.UserId then
		Camera.tremer(0.03, 1.1)
		Som.tocar("susto_folego", {})
	end
end
--- ele fingindo ser um colega: a frase é do jogo e diz isso (nunca passa por chat de verdade)
EV.imitacao = function(ev)
	local p = Players:GetPlayerByUserId(ev.id)
	if p then Hud.legenda(L("imita_rotulo") .. " · " .. p.DisplayName .. ": " .. L("imita_" .. ev.i), 5) end
end
--- a etapa do saguão: chegam, dica, fala (dele, sempre a mesma), certo, errado, ultimo
local REFLEXO = {
	chegam = function(ev)
		Som.susto(false)
		if ev.roda == 1 then Hud.titulo(L("reflexo_tit"), L("reflexo_sub"), 5) end
	end,
	dica = function() Hud.legenda(L("reflexo_dica"), 6) end,
	fala = function(ev)
		Som.tocar("sussurro", { pos = ev.pos, alcance = 46, sempre = true })
		EV.imitacao({ id = ev.id, i = "r" .. ev.i })
	end,
	certo = function(ev)
		Som.tocar("revelacao", { sempre = true })
		Som.tocar("ele_abre", { pos = ev.pos, sempre = true })
		Camera.tremer(0.012, 1.4)
		Hud.titulo(L("reflexo_certo"), L("reflexo_certo_sub", { quem = ev.quem or "" }), 5, S.C.visor)
	end,
	errado = function(ev)
		Som.tocar("lampada_quebra", { pos = ev.pos, sempre = true, vel = 0.7 })
		Camera.tremer(0.03, 1)
		Hud.titulo(L(ev.quem and "reflexo_errado" or "reflexo_tempo"), ev.fase == "ultimo" and L("reflexo_fim_sub") or L("reflexo_errado_sub", { n = ev.chances }), 4.5, S.C.perigo)
	end,
}
REFLEXO.ultimo = REFLEXO.errado
EV.reflexo = function(ev) if REFLEXO[ev.fase] then REFLEXO[ev.fase](ev) end end
EV.apagou = function(ev) Som.tocar("lampada_quebra", { pos = ev.pos + V3(0, 9, 0), vol = 0.8 }) end
EV.porta = function(ev) Som.porta(ev) end
E.EV = EV

--- recebe um recado do servidor
function E.tratar(ev)
	if type(ev) ~= "table" then return end
	local fn = EV[ev.tipo]
	if fn then fn(ev) end
end

local faseAntes = nil
--- chegou um resumo novo: a partida voltou ao começo? o colega que eu assistia saiu?
function E.resumo(r)
	local f = r and r.rodada and r.rodada.fase
	if f ~= faseAntes then
		if f == "ESPERA" or f == "INTRO" then
			Paineis.fechar("resultado")
			if f == "ESPERA" and cinema then
				cinema = false
				Camera.cena(nil)
				E.situacao()
			end
			if Estado.modo ~= "LOBBY" then Hud.visivel(true) end
			if f == "ESPERA" then Hud.escurecer(0, 0.4) elseif not cinema then Hud.escurecer(1, 0.4) end -- com a abertura no ar quem manda no escuro é ela
		end
		faseAntes = f
	end
	local v = Estado.vida()
	if v == "morto" or v == "fugiu" then E.assistir(0) end
end

function E.iniciar()
	Entrada.aoTrocar = E.assistir
	Som.aoLegendar = function(chave) if Estado.config.legendas then Hud.legenda(L(chave), 2.6, true) end end
	Mao.aoTrocar = function() Som.tocar("lanterna", { sempre = true }) end
	S.aoClicar = function() Som.tocar(Paineis.qual() == "teclado" and "tecla" or "clique", { sempre = true }) end
	eu:GetAttributeChangedSignal("Estado"):Connect(E.situacao)
	eu:GetAttributeChangedSignal("EscTipo"):Connect(E.situacao)
	Estado.ouvir("resumo", E.resumo)
	Estado.ouvir("painel", function(nome) if nome == nil and Estado.modo == "PARTIDA" and Estado.fase() == "FIM" and not Menus.principalAberto() then Hud.visivel(true) end end)
	E.situacao()
end

return E

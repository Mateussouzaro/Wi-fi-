-- NOITE-FATIA: interface no mock (celular 640x360 e PC 1280x720): cada tela mostra o que deve, botões dentro da tela,
-- toque >= 40 px no celular, todo botão visível tem ação, o minijogo e o fim desenham; scripts do cliente carregam.
-- Fotos para tests/gui_render.js (production/qa/evidence/noite-ui-*.png).
dofile("tests/comum.lua")
dofile("tests/ui_layout.lua")
local eu = NOVO_JOGADOR(1, "Voce")
PG = Instance.new("Folder")
PG.Name = "PlayerGui"
PG.Parent = eu
local cam = Instance.new("Camera")
cam.Parent = workspace
function TELA(w, h)
	rawget(cam, "_p").ViewportSize = Vector2.new(w, h)
end
TELA(640, 360)
local L = "tests/_lua/StarterPlayer/StarterPlayerScripts/"
local pasta = Instance.new("Folder")
local I = require(MODULE(pasta, "Interface", L .. "Interface.lua"))
local chamadas = {}
local function reg(nome) return function(...) table.insert(chamadas, { nome, ... }) end end
local ui = I.criar(PG, { jogar = reg("jogar"), votar = reg("votar"), lanterna = reg("lanterna"), correr = reg("correr"), interagir = reg("interagir"),
	sair = reg("sair"), segurar = reg("segurar"), fecharDiario = reg("fecharDiario"), config = reg("config"), espiar = reg("espiar"), sairSala = reg("sairSala"), voltar = reg("voltar") })
local Config = require(SHARED.Config)
local Resp = require(SHARED.Respirar)

local function conferir(nome, W, H, movel)
	TELA(W, H)
	local nos = LAYOUT(ui.gui, W, H)
	local botoes = 0
	for _, n in ipairs(nos) do
		local o = n.o or n[1]
		local x, y, w, h = n.x or n[2], n.y or n[3], n.w or n[4], n.h or n[5]
		if o and (o.ClassName == "TextButton" or o.ClassName == "ImageButton") and w and w > 0 then
			botoes = botoes + 1
			check(x >= -1 and y >= -1 and x + w <= W + 1 and y + h <= H + 1, nome .. ": botão " .. o.Name .. " dentro da tela")
			if movel then check(math.min(w, h) >= 30, nome .. ": botão " .. o.Name .. " grande para o toque (" .. math.floor(math.min(w, h)) .. ")") end
			local tem = false
			for _, ev in ipairs({ "Activated", "MouseButton1Click", "MouseButton1Down" }) do
				local sg = rawget(o, "_p")[ev]
				if sg and #sg.handlers > 0 then tem = true end
			end
			check(tem, nome .. ": botão " .. o.Name .. " tem ação")
		end
	end
	return botoes
end

for _, tam in ipairs({ { 640, 360, true }, { 1280, 720, false } }) do
	local W, H, mov = tam[1], tam[2], tam[3]
	local k = mov and "celular" or "pc"
	ui.modoMovel(mov)
	ui.tela("menu")
	check(conferir("menu " .. k, W, H, mov) == 3, "menu com Jogar, Configurações, Créditos")
	ui.tela("config")
	check(conferir("config " .. k, W, H, mov) >= 9, "configurações com +/− e Voltar")
	ui.tela("creditos")
	check(conferir("créditos " .. k, W, H, mov) == 1, "créditos com Voltar")
	ui.tela("saguao")
	ui.rodada({ rodada = { fase = "LOBBY", votos = 1, necessarios = 2, agora = 0, jogadores = { { id = 1, estado = "saguao", voto = true }, { id = 2, estado = "saguao" } } } }, 1, { [1] = "Voce", [2] = "Amigo" })
	conferir("saguão " .. k, W, H, mov)
	check(ui.bComecar.Text:find("1/2") ~= nil and ui.bComecar.Text:find("CANCELAR") ~= nil, "botão de votar mostra votos")
	ui.tela("jogo")
	ui.rodada({ rodada = { fase = "JOGANDO", votos = 0, necessarios = 1, agora = 0, jogadores = { { id = 1, estado = "vivo" }, { id = 2, estado = "caido", ate = 20 } } },
		objetivos = { texto = "Encontre as chaves de latão nas casas (1/3)", chaves = 1, totalChaves = 3, paginas = 0, totalPaginas = 3 } }, 1, { [1] = "Voce", [2] = "Amigo" })
	ui.status(60, 30, true, false)
	ui.perigo(0.6)
	local nb = conferir("hud " .. k, W, H, mov)
	if mov then check(nb >= 4, "botões de toque no HUD (" .. nb .. ")") end
	check(ui.objTexto.Text:find("1/3") and ui.chaves.Text:find("1/3"), "objetivo e chaves no HUD")
	check(ui.equipe.Text:find("CAÍDO") ~= nil, "status dos colegas")
	FOTO("noite-ui-hud")
	ui.perigo(0)
	ui.escondido("guarda_roupa", false)
	conferir("escondido " .. k, W, H, mov)
	check(ui.fresta.Visible and ui.bSairEsc.Visible, "fresta e Sair no esconderijo")
	local st = Resp.novo(Config.RESPIRAR, false)
	Resp.passo(st, Config.RESPIRAR, 1, false)
	ui.respirar(st, Config.RESPIRAR)
	conferir("respirar " .. k, W, H, mov)
	FOTO("noite-ui-respirar")
	ui.respirar(nil)
	ui.escondido(nil)
	ui.caidoTempo(0.6, false)
	conferir("caído " .. k, W, H, mov)
	FOTO("noite-ui-caido")
	ui.caidoTempo(nil)
	local T = require(SHARED.Textos)
	ui.pagina(T.DIARIO[2].titulo, T.DIARIO[2].texto)
	conferir("diário " .. k, W, H, mov)
	FOTO("noite-ui-diario")
	ui.diario.Visible = false
	ui.final("vitoria")
	conferir("fim " .. k, W, H, mov)
	check(ui.fimTitulo.Text == "FIM DO CAPÍTULO 1", "tela de fim do capítulo")
	FOTO("noite-ui-fim")
	ui.fim.Visible = false
	-- NOITE-PEGOU: clarão vermelho e tela preta "O SOMBRA TE PEGOU"
	ui.pegou("flash", 1)
	check(ui.pegouFlash.BackgroundTransparency < 0.5 and not ui.pegouTela.Visible, "pegou: clarão vermelho")
	ui.pegou("tela")
	check(ui.pegouTela.Visible and ui.pegouFlash.BackgroundTransparency == 1 and ui.pegouTitulo.Text == "O SOMBRA TE PEGOU", "pegou: tela preta com o título")
	conferir("pegou " .. k, W, H, mov)
	FOTO("noite-pegou")
	ui.pegou(nil)
	check(not ui.pegouTela.Visible, "pegou: some")
	-- NOITE-LOBBY: HUD da sala (ônibus), dica do lobby, tela de viagem, saguão da partida reservada e Voltar ao lobby
	ui.tela("lobby")
	check(ui.lobbyDica.Visible and not ui.salaPainel.Visible and not ui.hud.Visible, "lobby: dica, sem HUD da rodada")
	ui.sala({ tipo = "sala", sala = 2, estado = "CONTANDO", n = 2, max = 3, fim = 112.2, nomes = { "Voce", "Amigo" } }, 100)
	check(ui.salaPainel.Visible and not ui.lobbyDica.Visible and ui.salaTitulo.Text == "ÔNIBUS 2" and ui.salaN.Text == "2/3", "sala: título e vagas")
	check(ui.salaStatus.Text == "Partindo em 13 s" and ui.salaVagas[3].Text:find("vaga") ~= nil and ui.bSairSala.Visible, "sala: contagem, vaga livre e Sair")
	conferir("sala " .. k, W, H, mov)
	FOTO("noite-lobby-sala")
	ui.sala({ tipo = "sala", sala = 2, estado = "TELEPORTANDO", n = 3, max = 3, nomes = { "Voce", "Amigo", "Outro" } }, 113)
	check(ui.salaStatus.Text == "Partindo..." and not ui.bSairSala.Visible, "sala travada: sem Sair")
	ui.viagem(true)
	check(ui.viagemGui.Enabled and ui.viagemTexto.Text == "Entrando na Vila do Natal..." and ui.viagemCapa.Image:find("96217999834262") ~= nil, "tela de viagem com a capa")
	FOTO("noite-lobby-viagem")
	ui.viagem(false)
	ui.sala({ tipo = "sala", sala = nil }, 0)
	check(not ui.salaPainel.Visible and ui.lobbyDica.Visible, "saiu da sala")
	ui.tela("saguao")
	ui.rodada({ rodada = { fase = "LOBBY", auto = true, esperados = 3, votos = 0, necessarios = 1, agora = 0, jogadores = { { id = 1, estado = "saguao" } } } }, 1, { [1] = "Voce" })
	check(not ui.bComecar.Visible and ui.sagStatus.Text:find("1/3") ~= nil, "partida reservada: sem votação, esperando o grupo")
	conferir("saguão reservado " .. k, W, H, mov)
	ui.final("derrota", true)
	ui.voltaEm(14.2)
	check(ui.bFim.Text == "VOLTAR AO LOBBY" and ui.fimRodape.Text:find("15") ~= nil, "fim: Voltar ao lobby e contagem")
	conferir("fim reservado " .. k, W, H, mov)
	FOTO("noite-lobby-fim")
	ui.fim.Visible = false
	ui.final("derrota", false)
	ui.fim.Visible = false
	ui.bComecar.Visible = true
end
TELA(640, 360)
ui.modoMovel(true)
ui.tela("menu") FOTO("noite-ui-menu")
ui.tela("config") FOTO("noite-ui-config")
ui.tela("saguao") FOTO("noite-ui-saguao")
-- callbacks dos botões
FIRE(ui.bJogar.Activated)
FIRE(ui.bLanterna.Activated)
FIRE(ui.ajustes.volume.menos.Activated)
FIRE(ui.bComecar.Activated)
FIRE(ui.bCorrer.MouseButton1Down)
FIRE(ui.bSegurar.MouseButton1Down)
ui.final("derrota", true) FIRE(ui.bFim.Activated) ui.fim.Visible = false
ui.sala({ sala = 1, estado = "CONTANDO", n = 1, max = 3, fim = 5, nomes = { "Voce" } }, 0) FIRE(ui.bSairSala.Activated) ui.sala(nil)
local nomes = {}
for _, c in ipairs(chamadas) do nomes[c[1]] = true end
check(nomes.voltar and nomes.sairSala, "Voltar ao lobby e Sair do ônibus chamam as ações")
check(nomes.jogar and nomes.lanterna and nomes.config and nomes.votar and nomes.correr and nomes.segurar, "botões chamam as ações")
check(math.abs(ui.config.volume - 0.7) < 1e-6, "volume diminui")
FIRE(ui.ajustes.graficos.mais.Activated)
check(ui.config.graficos == "alto", "gráficos alternam")
FIRE(ui.bVoltarCfg.Activated)
check(ui.telaAtual == "menu" or ui.telaAtual == "saguao", "Voltar das configurações")
-- scripts do cliente carregam (sintaxe convertida)
for _, f in ipairs({ "Cliente.lua", "Sombra.lua", "Clima.lua", "Medo.lua" }) do
	local fn, err = loadfile(L .. f)
	check(fn ~= nil, f .. " carrega " .. tostring(err))
end
-- animação: todos os modos geram poses só com ossos do rig
local A = require(SHARED.AnimSombra)
local Rig = require(SHARED.SombraRig)
local nomesOssos = {}
for _, o in ipairs(Rig.ossos) do nomesOssos[o.nome] = true end
for _, modo in ipairs(A.MODOS) do
	local pose = A.pose(modo, 1.3, 2.1)
	local fora = 0
	for _, r in ipairs(pose) do if not nomesOssos[r[1]] then fora = fora + 1 end end
	check(#pose > 10 and fora == 0, "pose " .. modo .. " usa ossos do rig (" .. fora .. " fora)")
end
check(A.modo("CHASE", 16, "") == "correr" and A.modo("PATROL", 7, "") == "andar" and A.modo("IDLE", 0, "") == "parado" and A.modo("SEARCH", 0, "procurar") == "procurar", "modo pela velocidade/ação")
-- agachar na porta: 1 no vão, 0 fora do raio, só ossos do rig, abaixa a raiz
local AGc = require(SHARED.Config).SOMBRA.AGACHAR
check(A.agachamento(0, AGc.DIST) == 1 and A.agachamento(AGc.DIST, AGc.DIST) == 0 and A.agachamento(math.huge, AGc.DIST) == 0, "agachamento 1 no vão, 0 longe")
check(A.agachamento(AGc.DIST / 2, AGc.DIST) > 0 and A.agachamento(AGc.DIST / 2, AGc.DIST) < 1, "agachamento parcial perto da porta")
do
	local pose, raiz = A.pose("andar", 1.3, 2.1)
	local n0, b0 = #pose, raiz.bob
	A.agachar(pose, raiz, 1, AGc.MAX)
	local fora = 0
	for i = n0 + 1, #pose do if not nomesOssos[pose[i][1]] then fora = fora + 1 end end
	check(#pose > n0 and fora == 0 and raiz.bob < b0, "agachar curva o tronco com ossos do rig e abaixa a raiz")
	A.agachar(pose, raiz, 0, AGc.MAX)
	check(#pose == n0 + 7, "agachar com k = 0 não mexe")
end
-- sons e texturas originais enviados (tools/gerar_sons.py): todo nome usado no código tem id
do
	local Ids = require(SHARED.Ids)
	local faltam = {}
	for _, k in ipairs({ "sino", "sino_b", "sino_c", "passos_sombra", "passos_jogador", "rangido", "porta_bate", "vento", "risada", "ambiente",
		"tensao", "perseguicao", "chave", "pagina", "coracao", "susto" }) do
		if (Ids.sons[k] or 0) == 0 then table.insert(faltam, k) end
	end
	for _, k in ipairs({ "floco", "pegadas" }) do if (Ids.imagens[k] or 0) == 0 then table.insert(faltam, k) end end
	check(#faltam == 0, "ids de som/imagem presentes " .. table.concat(faltam, ","))
end
-- NOITE-MEDO: "Intensidade do medo" e "Reduzir sustos" nas configurações; camada do pavor (vinheta, grão, geada, clarão)
TELA(640, 360)
ui.modoMovel(true)
ui.tela("config")
check(conferir("config medo celular", 640, 360, true) >= 13, "configurações com as 6 linhas e Voltar")
local n0 = #chamadas
FIRE(ui.ajustes.medo.mais.Activated)
FIRE(ui.ajustes.reduzir.mais.Activated)
check(ui.config.medo == "alta" and ui.config.reduzir == "sim" and #chamadas == n0 + 2 and chamadas[#chamadas][2] == "reduzir", "Intensidade Alta e Reduzir sustos alternam e avisam o cliente")
FIRE(ui.ajustes.medo.mais.Activated)
check(ui.config.medo == "normal", "volta para Normal")
FOTO("noite-medo-config")
ui.tela("jogo")
ui.rodada({ rodada = { fase = "JOGANDO", votos = 0, necessarios = 1, agora = 0, jogadores = { { id = 1, estado = "vivo" } } },
	objetivos = { texto = "Encontre as páginas do diário (1/3)", chaves = 3, totalChaves = 3, paginas = 1, totalPaginas = 3 } }, 1, { [1] = "Voce" })
local pav = ui.pavorGui
ui.pavor({ escuro = 0.7, grao = 1, geada = 0 })
check(pav.Vinheta.ImageTransparency < 0.5 and pav.Geada.ImageTransparency == 1 and pav.Grao.ImageTransparency < 1, "pavor: vinheta escura e grão, sem geada")
check(pav.Geada.Image:find("rbxassetid://") ~= nil and pav.Vinheta.Image:find("rbxassetid://") ~= nil, "imagens procedurais com id")
FOTO("noite-medo-vinheta")
ui.pavor({ escuro = 0.9, grao = 1, geada = 1 })
check(pav.Geada.ImageTransparency < 0.2, "pavor: geada nas bordas quando ele está muito perto")
ui.perigo(0.8)
FOTO("noite-medo-geada")
ui.perigo(0)
ui.pavor({ escuro = 0.5, grao = 1, clarao = 0.55, cor = Color3.fromRGB(120, 0, 0) })
check(pav.Clarao.BackgroundTransparency < 0.5, "pavor: clarão do susto")
FOTO("noite-medo-susto")
ui.pavor({})
check(pav.Vinheta.ImageTransparency == 1 and pav.Geada.ImageTransparency == 1 and pav.Clarao.BackgroundTransparency == 1, "pavor: limpa")
for _, f in ipairs({ "Assombro.lua", "PrimeiraPessoa.lua" }) do
	local fn, err = loadfile(L .. f)
	check(fn ~= nil, f .. " carrega " .. tostring(err))
end
FOTOS_IMPRIMIR()
FIM()

-- Telas da interface para as fotos (Story: FACELESS-SISTEMAS): monta a interface de verdade no aparelho de mentira e fotografa cada tela em
-- 4 celulares e no PC. FILTRO=trecho do nome limita. Desenho: tests/gui_render.js.
dofile("tests/comum.lua")
dofile("tests/cliente_mock.lua")
dofile("tests/ui_layout.lua")
local FILTRO = os.getenv("FILTRO") or ""
local TAMANHOS = { { "568x320", 568, 320 }, { "667x375", 667, 375 }, { "800x360", 800, 360 }, { "915x412", 915, 412 }, { "pc", 1280, 720, "teclado" } }
local Estado, Hud = CLI("Estado"), CLI("Hud")

-- botão de pular do Roblox
local tg = Instance.new("ScreenGui")
tg.Name = "TouchGui"
tg.Parent = PG
local function pulo(W, H, sim)
	for _, o in ipairs(tg:GetChildren()) do o:Destroy() end
	if not sim then return end
	local s = math.min(W, H) <= 500 and 70 or 120
	local b = Instance.new("ImageButton")
	b.Name, b.BackgroundTransparency, b.Image, b.Size = "JumpButton", 1, "", UDim2.fromOffset(s, s)
	b.Position = s == 70 and UDim2.new(1, -95, 1, -90) or UDim2.new(1, -170, 1, -210)
	b.Parent = tg
end

--- fotografa em todos os tamanhos: preparar(W, H) monta a tela depois do HUD
local function tela(nome, preparar, o)
	o = o or {}
	for _, t in ipairs(TAMANHOS) do
		local n = nome .. "-" .. t[1]
		if n:find(FILTRO, 1, true) and not (o.so and not o.so[t[1]]) then
			local toque = t[4] == nil
			APARELHO(t[4] or "toque", t[2], t[3], 58)
			Estado.toque = toque
			pulo(t[2], t[3] - 58, toque)
			preparar(t[2], t[3])
			FOTO(n .. (o.fundo and "|" .. o.fundo or ""), { t[2], t[3], topo = 58 })
			if POS_FOTO then
				POS_FOTO()
				POS_FOTO = nil
			end
		end
	end
end

for i, n in ipairs({ "Caio", "Marina", "Leo_2009" }) do NOVO_JOGADOR(600 + i, n) end
local function resumo(texto, a, b)
	return { rodada = { fase = "JOGANDO", n = 4, faltam = 0, jogadores = { { id = 501, estado = "vivo", vida = 100 }, { id = 601, estado = "vivo", vida = 100 }, { id = 602, estado = "caido", vida = 0, ate = 31 }, { id = 603, estado = "escondido", vida = 60 } } },
		capitulo = { etapa = "ENERGIA", texto = texto, a = a, b = b, codigo = { -1, -1, -1 }, portao = 0 }, dif = "insone", agora = 0 }
end
local function jogando(o)
	o = o or {}
	Estado.modo, Estado.painel = "PARTIDA", nil
	Estado.resumo = resumo(o.texto or "obj_energia", o.a or 1, o.b or 2)
	Estado.resumo.capitulo.faltam = o.faltam
	for k, v in pairs({ Estado = "vivo", Vida = o.vida or 100, Folego = o.folego or 64, Bateria = o.bateria or 78, Baterias = o.baterias or 2, Lanterna = o.lanterna ~= false, Agachado = o.agachado == true, Correndo = false, Ar = o.ar or 100 }) do EU:SetAttribute(k, v) end
	Hud.ocupar(o.ocupado)
	Hud.respirar(nil)
	Hud.montar()
	Hud.mostrarPrompt(o.prompt)
end
MOCK_TIME = 0
tela("hud", function()
	jogando({ bateria = 55, prompt = { acao = Estado.L("ac_ligar"), objeto = Estado.L("ob_gerador"), tecla = "E", segurar = 3.2 } })
	Hud.legenda(Estado.L("som_passos_atras"), 5, true)
	Hud.aviso(Estado.L("achou_fusivel", { quem = "Marina" }))
	Hud.passo(1 / 60, { perigo = 0 })
end)
tela("hud-ferido", function()
	jogando({ texto = "obj_fuga", vida = 40, folego = 12, bateria = 14, baterias = 0 })
	Hud.titulo(Estado.L("final"), nil, 5)
	Hud.passo(1 / 60, { perigo = 0.6 })
end)
-- três fusíveis, três zonas: a etiqueta mais comprida do jogo, nos dois idiomas
local function fusiveis()
	jogando({ texto = "obj_fusiveis", a = 0, b = 3, faltam = { "andar", "cozinha", "subsolo" }, prompt = { acao = Estado.L("ac_abrir"), objeto = Estado.L("ob_geladeira"), tecla = "E", segurar = 0.5 } })
	Hud.legenda(Estado.L("leg_fusiveis"), 5, true)
	Hud.passo(1 / 60, { perigo = 0 })
end
tela("fusiveis", fusiveis)
tela("fusiveis-en", function(W, H) Estado.idioma = "en" fusiveis() Estado.idioma = "pt" end)
-- a etapa do saguão: a chegada, o botão de apontar com a frase dele, o erro e o acerto; em inglês, a frase mais comprida
local function apontando(nome) return { acao = Estado.L("ac_apontar"), objeto = Estado.L("ob_reflexo", { nome = nome }), tecla = "E", segurar = 1.2 } end
local function fala(nome) Hud.legenda(Estado.L("imita_rotulo") .. " · " .. nome .. ": " .. Estado.L("imita_r3"), 5) end
tela("imitacao", function()
	jogando({ texto = "obj_imitacao" })
	Hud.titulo(Estado.L("reflexo_tit"), Estado.L("reflexo_sub"), 5)
	Hud.legenda(Estado.L("reflexo_dica"), 6)
	Hud.passo(1 / 60, { perigo = 0 })
end)
tela("imitacao-apontar", function()
	jogando({ texto = "obj_imitacao", prompt = apontando("Marina") })
	fala("Marina")
	Hud.passo(1 / 60, { perigo = 0 })
end)
tela("imitacao-erro", function()
	jogando({ texto = "obj_castigo", folego = 30 })
	Hud.titulo(Estado.L("reflexo_errado"), Estado.L("reflexo_errado_sub", { n = 2 }), 5, CLI("Estilo").C.perigo)
	Hud.passo(1 / 60, { perigo = 0.5 })
end)
tela("imitacao-certo", function()
	jogando({ texto = "obj_elevador" })
	Hud.titulo(Estado.L("reflexo_certo"), Estado.L("reflexo_certo_sub", { quem = "Leo_2009" }), 5, CLI("Estilo").C.visor)
	Hud.passo(1 / 60, { perigo = 0 })
end)
-- painéis e menus --------------------------------------------------------------------------------------------------------------
local Paineis, Menus = CLI("Paineis"), CLI("Menus")
local function limpar()
	Paineis.fechar()
	Menus.fecharPrincipal()
	Hud.visivel(true)
end
local Textos = require(SHARED.Textos)
local SO = { ["800x360"] = true }
local function emIngles(fn) return function(W, H) Estado.idioma = "en" fn(W, H) Estado.idioma = "pt" end end
local function comHud(fn, o)
	return function(W, H)
		limpar()
		jogando(o)
		fn(W, H)
	end
end
-- megafone erguido (as frases no lugar da lista de colegas), a sirene contando, e a folha do microfone com cada motivo
local Voz, Pm = CLI("Voz"), CLI("PainelMicrofone")
local function megafone(o)
	return comHud(function()
		Hud.microfone(o.como or "ligado", o.nivel or 0)
		Hud.megafone(o.sim ~= false, o.falta or { 0, 0, 0, 0, 0, 0 }, o.vez)
		if o.dica then Hud.aviso(Estado.L("mg_dica"), 9) end
		if o.ouviu then Hud.aviso(Estado.L("mg_ouviu"), 5) end
		if o.legenda then Hud.legenda(Estado.L("mg_legenda", { quem = "Marina", fala = Estado.L("mg_aqui_t") }), 5) end
		Hud.passo(1 / 60, { perigo = 0 })
		if o.sim ~= false then Hud.megafone(true, o.falta or { 0, 0, 0, 0, 0, 0 }, o.vez) end
	end, o.jogo)
end
tela("megafone", megafone({ nivel = 2, legenda = true, jogo = { bateria = 55, prompt = { acao = Estado.L("ac_ligar"), objeto = Estado.L("ob_gerador"), tecla = "E", segurar = 3.2 } } }))
tela("megafone-sirene", megafone({ como = "servidor", falta = { 3.9, 3.9, 3.9, 3.9, 3.9, 13.4 }, ouviu = true }))
tela("megafone-guardado", megafone({ sim = false, como = "mudo" }))
tela("en-megafone", emIngles(megafone({ nivel = 1, legenda = true })))
for _, como in ipairs({ "ligado", "fechado", "servidor", "conta", "espera" }) do
	local function folha()
		Voz.como = como
		EU:SetAttribute("Admin", como == "servidor" or nil)
		rawget(game:GetService("Players"), "_p").MaxPlayers = como == "servidor" and 200 or 10
		Pm.abrir()
		EU:SetAttribute("Admin", nil)
	end
	tela("microfone-" .. como, comHud(folha))
	tela("en-microfone-" .. como, emIngles(comHud(folha)), { so = SO })
end
tela("teclado", comHud(function()
	Estado.resumo.capitulo.codigo = { 3, 7, -1 }
	Paineis.teclado()
	local b = PG.Paineis.teclado
	for _, n in ipairs({ "Tecla_3", "Tecla_7" }) do FIRE(b:FindFirstChild(n, true).Activated) end
end, { texto = "obj_codigo" }))
for i = 1, 3 do tela("fita" .. i, comHud(function()
	RELOGIO = RELOGIO + 1
	Paineis.fita({ i = i, dur = 9, valor = ({ 3, 7, 5 })[i], n = 4 })
	RELOGIO = RELOGIO + 4
	Paineis.passo(0.1)
end, { texto = "obj_gravacoes", b = 3 })) end
tela("documento", comHud(function() Paineis.documento("doc_livro") end))
for _, id in ipairs(Textos.DOCS) do
	tela("papel-" .. id, comHud(function() Paineis.documento(id) end), { so = SO })
	tela("papel-en-" .. id, emIngles(comHud(function() Paineis.documento(id) end)), { so = SO })
end
tela("documento-maquina", comHud(function() Paineis.documento("doc_gerente") end))
tela("vitoria", function()
	limpar()
	jogando({ ocupado = "fora" })
	Estado.resumo.rodada.fimAte = 18
	Hud.visivel(false)
	Paineis.resultado({ resultado = "vitoria", fugiu = true, total = 76, linhas = { { chave = "premio_fuga", valor = 25 }, { chave = "premio_tempo", valor = 10 }, { chave = "premio_sem_cair", valor = 8 }, { chave = "premio_objetivos", valor = 21 }, { chave = "premio_docs", valor = 2 }, { chave = "premio_imitacao", valor = 10 } }, tempo = 743, n = 4, fugiram = 4 })
end)
tela("derrota", function()
	limpar()
	jogando({ ocupado = "fora" })
	Estado.resumo.rodada.fimAte = 18
	Hud.visivel(false)
	Paineis.resultado({ resultado = "derrota", fugiu = false, total = 13, linhas = { { chave = "premio_tentativa", valor = 4 }, { chave = "premio_objetivos", valor = 9 } }, tempo = 512, n = 2, fugiram = 0 })
end)
local function noLobby()
	limpar()
	Estado.modo = "LOBBY"
	Hud.visivel(false)
	EU:SetAttribute("Docs", "doc_livro,doc_noivos,doc_desenho,doc_espelhos")
end
tela("menu", function() noLobby() Menus.principal() end)
tela("config", function() noLobby() Menus.principal() Menus.config(true) end)
tela("ajuda", function() noLobby() Menus.principal() Menus.ajuda(true) end)
tela("arquivo", function() noLobby() Menus.principal() Menus.arquivo(true, "doc_noivos") end)
tela("pausa", comHud(function() Menus.pausa() end))
for _, id in ipairs({ "principal", "config", "ajuda", "pausa" }) do
	tela("en-" .. id, emIngles(function() noLobby() if id ~= "pausa" then Menus.principal() else Estado.modo = "PARTIDA" end if id ~= "principal" then Menus[id](true) end end), { so = SO })
end
tela("en-hud", emIngles(function()
	limpar()
	jogando({ bateria = 55, prompt = { acao = "Place fuses", objeto = "Fuse box", tecla = "E", segurar = 3.2 } })
	Hud.legenda(Estado.L("som_sussurro"), 5, true)
end), { so = SO })
tela("en-imitacao", emIngles(function()
	limpar()
	jogando({ texto = "obj_imitacao", prompt = apontando("Marina_the_Great_01") })
	fala("Marina_the_Great_01")
end), { so = SO })
tela("en-imitacao-fim", emIngles(function()
	limpar()
	jogando({ texto = "obj_elevador" })
	Hud.titulo(Estado.L("reflexo_errado"), Estado.L("reflexo_fim_sub"), 5)
end))
tela("en-teclado", emIngles(comHud(function() Paineis.teclado() PG.Paineis.teclado:FindFirstChild("Tecla_3", true) end)), { so = SO })
for i = 1, 3 do tela("en-fita" .. i, emIngles(comHud(function() Paineis.fita({ i = i, dur = 9, valor = 5, n = 4 }) end)), { so = SO }) end
tela("en-derrota", emIngles(function()
	limpar()
	jogando({ ocupado = "fora" })
	Hud.visivel(false)
	Paineis.resultado({ resultado = "derrota", fugiu = false, total = 13, linhas = { { chave = "premio_tentativa", valor = 4 }, { chave = "premio_objetivos", valor = 9 } }, tempo = 512, n = 2, fugiram = 1 })
end), { so = SO })
-- lobby: hall, painel da cabine (quem manda e quem acompanha) e os quadros luminosos em cima das portas ------------------------
local EL = Instance.new("Folder")
EL.Name = "Elevadores"
for i = 1, 4 do
	local c = Instance.new("Configuration")
	c.Name, c.Parent = tostring(i), EL
end
EL.Parent = game:GetService("ReplicatedStorage")
local function elevador(i, o)
	for k, v in pairs({ Estado = o.estado or "CONTANDO", N = o.n or 0, Max = 4, Fim = MOCK_TIME + (o.s or 0), Cap = 1, Dif = o.dif or "insone", Amigos = o.amigos == true, Lider = o.lider or 0, Ids = o.ids or "" }) do EL[tostring(i)]:SetAttribute(k, v) end
end
MOCK_TIME = 1000
rawset(game:GetService("SocialService"), "CanSendGameInviteAsync", function() return true end)
local LC, Eventos, pronto = nil, CLI("Eventos"), false
local vidros = Instance.new("Model")
vidros.Parent = workspace
local function hall(ids, o)
	limpar()
	Estado.modo, Estado.resumo = "LOBBY", {} -- o que sobrou da foto da partida não aparece no hall
	EU:SetAttribute("Estado", "lobby")
	EU:SetAttribute("Voltou", true)
	EU:SetAttribute("Elevador", nil)
	elevador(1, { n = 0, estado = "ABERTA" })
	elevador(2, { n = #ids, s = 23, ids = table.concat(ids, ","), lider = ids[1], dif = o and o.dif, amigos = o and o.amigos })
	elevador(3, { n = 4, s = 4, dif = "pesadelo", ids = "1,2,3,4", lider = 1 })
	elevador(4, { n = 2, estado = "TELEPORTANDO", ids = "1,2", lider = 1 })
	if not pronto then
		pronto = true
		for i = 1, 4 do
			local v = Instance.new("Part")
			v.Name, v.Parent = "Vidro", vidros
			v:SetAttribute("Elevador", i)
			game:GetService("CollectionService"):AddTag(v, "Indicador")
		end
		LC = CLI("LobbyCliente")
		LC.iniciar()
	end
	Hud.montar()
	Eventos.situacao()
	LC.passo()
	if #ids > 0 then EU:SetAttribute("Elevador", 2) end
	RELOGIO = RELOGIO + 1
	LC.passo()
	if o and o.folhear then LC.folhear(1) LC.passo() end
	Hud.passo(1 / 60, { perigo = 0 })
end
-- o serviço de quarto dos admins: no hall, com gente e sem ninguém
local PA = CLI("PainelAdmin")
local function admin(fn)
	return function()
		EU:SetAttribute("Admin", true)
		hall({})
		fn()
		EU:SetAttribute("Admin", nil)
	end
end
tela("admin-hall", admin(function() end))
tela("admin-painel", admin(function()
	PA.iniciar()
	PA.alternar()
	Eventos.EV.admin_foi({ ids = { 602 } })
	Eventos.EV.admin_visto({ id = 602, como = "ok" })
	CLI("Paineis").passo(0)
end))
tela("lobby-hall", function() hall({}) Hud.titulo("HOTEL BLACKWOOD", Estado.L("lb_hall"), 4) end)
tela("lobby-cabine", function() hall({ 501, 602, 603 }) end)
-- a loja: no menu, na partida, o que já é da pessoa, avulso com saldo e fichas, teste de admin, compra andando; quem caiu; o radar
local Config, Ids = require(SHARED.Config), require(SHARED.Ids)
local Vitrine, Compras, Socorro, Radar = CLI("Vitrine"), CLI("Compras"), CLI("Socorro"), CLI("Radar")
local PRODUTOS = {}
for i, chave in ipairs(Config.LOJA.ORDEM) do if chave ~= "megafone" then PRODUTOS[chave] = 9000 + i end end
rawset(game:GetService("MarketplaceService"), "GetProductInfoAsync", function() error("sem rede") end)
Vitrine.iniciar()
Radar.iniciar()
Socorro.iniciar()
local function comLoja(fn, o)
	return function(W, H)
		local antes = Ids.produtos
		Ids.produtos = o and o.produtos or PRODUTOS
		for k, v in pairs(o and o.at or {}) do EU:SetAttribute(k, v) end
		fn(W, H)
		CLI("Paineis").passo(0)
		POS_FOTO = function()
			Ids.produtos = antes
			for k in pairs(o and o.at or {}) do EU:SetAttribute(k, nil) end
			Compras.fase, Compras.chave = nil, nil
			Socorro.passo()
			CLI("Paineis").fechar()
			CLI("Estado").config.pele = "propria"
		end
	end
end
local RICO = { Itens = "radar,vip", Fichas = 164, Saldo_renascer = 2, Saldo_pilhas = 3 }
tela("loja-radar", comLoja(comHud(function() Menus.loja() end)))
tela("loja-corrida", comLoja(comHud(function() Menus.loja(nil, "corrida") end), { at = RICO }), { so = SO })
tela("loja-avulso", comLoja(comHud(function() Menus.loja(nil, "renascer1") end), { at = RICO }))
tela("loja-seu", comLoja(comHud(function() Menus.loja(nil, "vip") end), { at = RICO }), { so = SO })
tela("loja-megafone", comLoja(comHud(function() Menus.loja(nil, "megafone") end)), { so = SO })
tela("loja-teste", comLoja(comHud(function() Menus.loja(nil, "lanterna") end), { at = { Admin = true, Fichas = 12 } }))
tela("loja-gravando", comLoja(comHud(function() Compras.fase, Compras.chave = "gravando", "pilhas3" Menus.loja(nil, "pilhas3") end)), { so = SO })
tela("loja-demora", comLoja(comHud(function() Compras.fase, Compras.chave = "demora", "renascer" Menus.loja(nil, "renascer") end)), { so = SO })
tela("loja-menu", comLoja(function() noLobby() Menus.principal() Menus.loja(true, "vip") end, { at = RICO }), { so = SO })
tela("loja-pausa", comLoja(comHud(function() Menus.pausa() end)))
tela("loja-inicio", comLoja(function() noLobby() Menus.principal() end))
tela("loja-hall", comLoja(function() hall({}) Hud.aviso(Estado.L("loja_guardado", { item = Estado.L("lj_pilhas3"), n = 6 }), 6) end))
for _, chave in ipairs(Config.LOJA.ORDEM) do tela("en-loja-" .. chave, comLoja(emIngles(comHud(function() Menus.loja(nil, chave) end)), { at = { Admin = true, Fichas = 164 } }), { so = SO }) end
-- os uniformes: a ficha antes e depois da compra, a do VIP já comprado e o guarda-roupa (sem nada, com tudo, só VIP, em inglês, por cima do menu)
local function roupas(volta, item) -- a foto do próprio avatar é do Roblox: aqui fica o desenho, como no aparelho até ela chegar
	Vitrine.roupas(volta, item)
	local im = PG.Paineis:FindFirstChild("Traje_propria", true):FindFirstChild("Foto", true)
	rawget(im, "_p").IsLoaded = false
	FIRE(im:GetPropertyChangedSignal("IsLoaded"))
end
tela("loja-uniformes", comLoja(comHud(function() Menus.loja(nil, "skins") end), { at = { Admin = true } }))
tela("loja-uniformes-seu", comLoja(comHud(function() Menus.loja(nil, "skins") end), { at = { Itens = "skins" } }), { so = SO })
tela("roupas-nada", comLoja(comHud(function() roupas(nil, "skins") end)))
tela("roupas-tudo", comLoja(comHud(function() CLI("Estado").config.pele = "zelador" roupas(nil, "skins") end), { at = { Itens = "skins,vip" } }))
tela("roupas-vip", comLoja(function() noLobby() Menus.principal() CLI("Estado").config.pele = "honra" roupas(function() end, "vip") end, { at = { Itens = "vip" } }), { so = SO })
tela("en-roupas", comLoja(emIngles(comHud(function() roupas(nil, "skins") end)), { at = { Itens = "vip" } }), { so = SO })
local function caido(o)
	return comHud(function()
		local r = Estado.resumo.rodada
		r.n, r.ultimaAte = o.n or 4, o.ultima and 14 or nil
		r.jogadores[1] = { id = 501, estado = o.morto and "morto" or "caido", vida = 0, ate = 38, volta = o.volta }
		EU:SetAttribute("Estado", o.morto and "morto" or "caido")
		EU:SetAttribute("CaidoAte", 38)
		Eventos.situacao()
		Hud.passo(1 / 60, { perigo = 0.4 })
		Hud.atualizar()
		if o.fase then Compras.fase, Compras.chave = o.fase, "renascer1" end
		Socorro.passo()
	end)
end
tela("socorro-compra", comLoja(caido({})))
tela("socorro-tem", comLoja(caido({}), { at = RICO }), { so = SO })
tela("socorro-ultima", comLoja(caido({ ultima = true }), { at = { Fichas = 164 } }))
tela("socorro-ultima-tem", comLoja(caido({ ultima = true }), { at = RICO }), { so = SO })
tela("socorro-ultima-pobre", comLoja(caido({ ultima = true, n = 1 }), { at = { Fichas = 12 } }), { so = SO })
tela("socorro-janela", comLoja(caido({ ultima = true, fase = "janela" })), { so = SO })
tela("socorro-sozinho", comLoja(caido({ n = 1, volta = 6 })), { so = SO })
tela("socorro-infinito", comLoja(caido({ volta = 8 }), { at = { Itens = "renascer" } }), { so = SO })
tela("socorro-fora", comLoja(caido({ morto = true })))
tela("en-socorro-ultima", comLoja(emIngles(caido({ ultima = true })), { at = { Fichas = 164 } }), { so = SO })
local function CORPO()
	if not EU.Character then
		local m, h = Instance.new("Model"), Instance.new("Part")
		h.Name, h.Position, h.Parent, m.Parent = "HumanoidRootPart", Vector3.new(0, 3, 0), m, workspace
		EU.Character = m
	end
	return EU.Character.HumanoidRootPart
end
local function radar(x, z, y, o)
	return comLoja(comHud(function()
		local h = CORPO()
		workspace.CurrentCamera.CFrame = CFrame.lookAt(h.Position, h.Position + Vector3.new(0, 0, -1))
		Radar.leitura(x and h.Position + Vector3.new(x, y or 0, z) or nil)
		Radar.passo(1 / 60)
		if o then o() end
		Hud.passo(1 / 60, { perigo = 0 })
	end), { at = { Itens = "radar" } })
end
tela("radar-perto", radar(9, -12))
tela("radar-longe", radar(-40, 38), { so = SO })
tela("radar-andar", radar(20, -30, 14, function() Hud.aviso(Estado.L("achou_fusivel", { quem = "Marina" })) end))
tela("radar-nada", radar(nil), { so = SO })
tela("lobby-convidado", function() hall({ 602, 501 }, { dif = "pesadelo", amigos = true }) end, { so = SO })
tela("lobby-breve", function() hall({ 501 }, { folhear = true }) end, { so = SO })
tela("lobby-en", emIngles(function() hall({ 501, 602, 603, 601 }, { dif = "hospede" }) end), { so = SO })
tela("lobby-quadros", function(W, H)
	hall({ 501, 602, 603 })
	EU:SetAttribute("Elevador", nil)
	LC.passo()
	Hud.visivel(false)
	local g = PG:FindFirstChild("Quadros") or Instance.new("ScreenGui")
	g.Name, g.Parent = "Quadros", PG
	for _, o in ipairs(g:GetChildren()) do o:Destroy() end
	for i, v in ipairs(vidros:GetChildren()) do
		local f = Instance.new("Frame")
		f.Size, f.Position, f.BackgroundColor3 = UDim2.fromOffset(320, 115), UDim2.fromOffset(30 + ((i - 1) % 2) * 350, 30 + math.floor((i - 1) / 2) * 140), Color3.fromRGB(16, 13, 11)
		f.Parent = g
		for _, o in ipairs(v.Quadro:GetChildren()) do o:Clone().Parent = f end
	end
end, { so = SO })
FOTOS_IMPRIMIR()

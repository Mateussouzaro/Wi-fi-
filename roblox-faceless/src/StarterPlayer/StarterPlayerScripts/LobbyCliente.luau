-- LobbyCliente: o que se vê e se ouve no hall dos elevadores (Story: FACELESS-SISTEMAS): o quadro luminoso em cima de cada porta, o painel de
-- quem está dentro da cabine (gente, capítulo, dificuldade, só amigos, descer já), o menu de entrada com a câmera passeando, a valsa no rádio
-- e a descida. Tudo é lido dos atributos que o servidor publica (ReplicatedStorage.Elevadores.<i> e Player.Elevador); aqui só se pede.
local LC = {}
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local TeleportService = game:GetService("TeleportService")
local UIS = game:GetService("UserInputService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Capitulos = require(Shared:WaitForChild("Capitulos"))
local Dados = require(Shared:WaitForChild("LobbyDados"))
local Planta = require(Shared:WaitForChild("Planta"))
local Textos = require(Shared:WaitForChild("Textos"))
local Cam = require(Shared:WaitForChild("Camera"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Paineis = require(script.Parent:WaitForChild("Paineis"))
local Camera = require(script.Parent:WaitForChild("CameraControle"))
local Eventos = require(script.Parent:WaitForChild("Eventos"))
local Som = require(script.Parent:WaitForChild("Som"))
local novo, C, F, L, eu = S.novo, S.C, S.F, Estado.L, Estado.eu
local OFF, ESC, V2 = UDim2.fromOffset, UDim2.fromScale, Vector2.new
local MEIO, ESQ, DIR = V2(0.5, 0.5), Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local DIFS = { "hospede", "insone", "pesadelo" }
local CS = Config.SALAS

local pasta -- ReplicatedStorage.Elevadores
local quadros = {} -- vidro -> { i, gui, estado, dif, lampadas }
local gui, sala = nil, nil -- painel de dentro da cabine: sala = { i, est, ... peças }
local vendo, vendoAte = nil, 0 -- capítulo folheado pelo líder
local sujo, podeConvidar, viajando, radio, ultimoTique = true, false, false, nil, nil

local function faltam(est) return math.max(0, math.ceil(est:GetAttribute("Fim") - Estado.agora() - 0.05)) end
local function minha()
	local i = eu:GetAttribute("Elevador")
	return i and pasta and pasta:FindFirstChild(tostring(i)), i
end

------------------------------------------------------------------------------------------------------------------- quadro em cima da porta
local function quadroNovo(vidro)
	if quadros[vidro] or not vidro:IsDescendantOf(workspace) then return end
	local i = vidro:GetAttribute("Elevador")
	local g = novo("SurfaceGui", vidro, { Name = "Quadro", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50, LightInfluence = 0, Brightness = 1.6, MaxDistance = 130, AutoLocalize = false })
	local q = { i = i, gui = g, lampadas = {} }
	q.estado = S.texto(g, "", { Position = ESC(0.03, 0.04), Size = ESC(0.94, 0.56), Font = F.visor, TextSize = 52, TextColor3 = C.visor })
	q.dif = S.texto(g, "", { Position = ESC(0.42, 0.62), Size = ESC(0.55, 0.3), Font = F.visor, TextSize = 25, TextColor3 = C.lampada, TextXAlignment = DIR })
	for n = 1, CS.MAX do
		local l = novo("Frame", g, { AnchorPoint = MEIO, Position = UDim2.new(0.075 + (n - 1) * 0.085, 0, 0.77, 0), Size = OFF(19, 19), BackgroundColor3 = C.escuro })
		S.canto(l, 0, 0.5)
		q.lampadas[n] = l
	end
	quadros[vidro] = q
	sujo = true
end
local function escreverQuadro(q)
	local est = pasta and pasta:FindFirstChild(tostring(q.i))
	if not est then return end
	local e, n = est:GetAttribute("Estado"), est:GetAttribute("N") or 0
	local texto, cor = L("lb_vazio"), C.visor
	if e == "CONTANDO" then texto, cor = L("lb_quadro", { a = faltam(est) }), C.lampada elseif e == "TELEPORTANDO" then texto, cor = L("lb_descendo"), Color3.fromRGB(255, 96, 78) end
	if q.estado.Text ~= texto then q.estado.Text, q.estado.TextColor3 = texto, cor end
	local dif = e == "CONTANDO" and Textos.alto(est:GetAttribute("Amigos") and L("lb_amigos") or L("dif_" .. est:GetAttribute("Dif"))) or ""
	if q.dif.Text ~= dif then q.dif.Text = dif end
	for k, l in ipairs(q.lampadas) do l.BackgroundColor3 = k <= n and C.lampada or C.escuro end
end

------------------------------------------------------------------------------------------------------------------- painel de dentro da cabine
local W, H = 404, 290
local function fecharSala()
	if not sala then return end
	sala.q:Destroy()
	sala = nil
	if GuiService.SelectedObject then GuiService.SelectedObject = nil end
end
local function rotulo(pai, texto, x, y, w) return S.texto(pai, texto, { Position = OFF(x, y), Size = OFF(w, 13), Font = F.placa, TextSize = 11.5, TextColor3 = C.latao, TextXAlignment = ESQ }) end

local function retrato(pai, n)
	local x, y = 14 + ((n - 1) % 2) * 72, 62 + math.floor((n - 1) / 2) * 80
	local aro = novo("Frame", pai, { Name = "Hospede" .. n, Position = OFF(x + 5, y), Size = OFF(56, 56), BackgroundColor3 = C.latao })
	S.canto(aro, 0, 0.5)
	S.degrade(aro, Color3.fromRGB(255, 244, 214), Color3.fromRGB(92, 72, 48), 90)
	local foto = novo("ImageLabel", aro, { AnchorPoint = MEIO, Position = ESC(0.5, 0.5), Size = ESC(0.88, 0.88), BackgroundTransparency = 0, BackgroundColor3 = C.vinhoEscuro, ScaleType = Enum.ScaleType.Crop })
	S.canto(foto, 0, 0.5)
	local vaga = S.texto(foto, "?", { Font = F.titulo, TextSize = 30, TextColor3 = C.escuro })
	local chave = S.placa(pai, { Name = "Lider", Position = OFF(x + 44, y - 2), Size = OFF(20, 20), Visible = false }, { canto = 10 })
	S.texto(chave, "1", { Font = F.titulo, TextSize = 15, TextColor3 = C.tinta })
	local nome = S.texto(pai, "", { Position = OFF(x - 3, y + 57), Size = OFF(72, 15), Font = F.maquina, TextSize = 11.5, TextColor3 = C.papel, TextTruncate = Enum.TextTruncate.AtEnd })
	return { foto = foto, vaga = vaga, chave = chave, nome = nome }
end

--- monta o painel (uma vez por entrada; o que muda é escrito por escreverSala)
local function abrirSala(i, est)
	fecharSala()
	gui = gui or S.tela("Sala", 12)
	local a = gui.AbsoluteSize
	local k = math.min((a.Y - 18) / H, a.X * 0.56 / W, 1.35) -- 14 px livres embaixo: a barra de gestos do aparelho
	local q = novo("Frame", gui, { Name = "Cabine", AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -8, 0.5, -5), Size = OFF(W, H), BackgroundColor3 = C.noite, Active = true })
	novo("UIScale", q, { Scale = k })
	S.canto(q, 9)
	S.contorno(q, C.latao, 3)
	S.canto(S.parede(q, { ImageColor3 = Color3.fromRGB(150, 130, 130), ImageTransparency = 0.25 }), 9)
	local s = { i = i, est = est, q = q, hospedes = {} }
	sala = s
	-- cabeçalho: ponteiro da contagem, número da cabine e segundos
	local topo = S.placa(q, { Position = OFF(8, 8), Size = OFF(W - 16, 44) }, { parafusos = 4, canto = 6, tamParafuso = 6 })
	S.texto(topo, L("lb_sala", { a = i }), { Position = OFF(18, 0), Size = OFF(210, 44), Font = F.titulo, TextSize = 27, TextColor3 = C.tinta, TextXAlignment = ESQ })
	local visor = novo("Frame", topo, { AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = OFF(146, 32), BackgroundColor3 = Color3.fromRGB(20, 13, 8) })
	S.canto(visor, 4)
	S.contorno(visor, C.tinta, 1.5)
	s.contagem = S.texto(visor, "", { Font = F.visor, TextSize = 17, TextColor3 = C.lampada })
	for n = 1, CS.MAX do s.hospedes[n] = retrato(q, n) end
	-- capítulo: ficha de papel com setas
	local x, w = 164, W - 164 - 14
	s.quem = rotulo(q, "", x, 58, w)
	local papel = S.papel(q, { Position = OFF(x, 74), Size = OFF(w, 46) }, -0.5)
	s.capRotulo = S.texto(papel, "", { Position = OFF(40, 5), Size = UDim2.new(1, -80, 0, 11), Font = F.placa, TextSize = 10, TextColor3 = C.vinho })
	s.capNome = S.texto(papel, "", { Position = OFF(38, 16), Size = UDim2.new(1, -76, 0, 26), Font = F.maquina, TextSize = 14.5, TextColor3 = C.tinta, TextWrapped = true })
	s.breve = S.texto(papel, L("lb_em_breve"), { AnchorPoint = MEIO, Position = ESC(0.5, 0.5), Size = ESC(0.66, 0.62), Rotation = -6, Font = F.placa, TextSize = 17, TextColor3 = C.perigo, Visible = false })
	S.contorno(s.breve, C.perigo, 2, 0.1)
	s.setas = {}
	for _, d in ipairs({ { "antes", 0, -1 }, { "depois", 1, 1 } }) do
		local b = S.redondo(papel, { Name = d[1], AnchorPoint = V2(d[2], 0.5), Position = UDim2.new(d[2], d[2] == 0 and 3 or -3, 0.5, 0), Size = OFF(36, 36) }, { simbolo = d[1] })
		S.ligar(b, function() LC.folhear(d[3]) end)
		table.insert(s.setas, b)
	end
	-- dificuldade: três placas; a escolhida acende
	rotulo(q, Textos.alto(L("lb_dif")), x, 126, w)
	s.difs = {}
	local lw = (w - 10) / 3
	for n, nome in ipairs(DIFS) do
		local b, p, t = S.botao(q, { Name = "Dif_" .. nome, Position = OFF(x + (n - 1) * (lw + 5), 141), Size = OFF(lw, 36) }, L("dif_" .. nome), function() Estado.pedir("sala_dif", nome) end, { tam = 13.5, margem = 2 })
		s.difs[nome] = { botao = b, placa = p, texto = t }
	end
	s.difTexto = S.texto(q, "", { Position = OFF(x, 180), Size = OFF(w, 28), Font = F.maquina, TextSize = 11.5, TextColor3 = C.papelVelho, TextWrapped = true, TextXAlignment = ESQ })
	-- só amigos e convite
	local b, p, t = S.botao(q, { Name = "Amigos", Position = OFF(x, 210), Size = OFF((w - 6) / 2, 33) }, "", function() Estado.pedir("sala_amigos", not s.est:GetAttribute("Amigos")) end, { tam = 13.5, margem = 28, alinhar = ESQ })
	s.amigos = { botao = b, placa = p, texto = t, luz = novo("Frame", p, { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = OFF(13, 13), BackgroundColor3 = C.escuro }) }
	t.Size = UDim2.new(1, -31, 1, 0)
	S.canto(s.amigos.luz, 0, 0.5)
	S.contorno(s.amigos.luz, C.tinta, 1.5)
	local _, convite = S.botao(q, { Name = "Convidar", Position = OFF(x + (w + 6) / 2, 210), Size = OFF((w - 6) / 2, 33) }, L("lb_convidar"), LC.convidar, { tam = 13.5, margem = 4 })
	s.convite = convite
	-- sair e descer já
	S.botao(q, { Name = "Sair", Position = OFF(14, 249), Size = OFF(180, 34) }, L("lb_sair"), function() Estado.pedir("sala_sair") end, { tam = 15, parafusos = 2 })
	local bj, pj = S.botao(q, { Name = "Ja", Position = OFF(202, 249), Size = OFF(W - 202 - 14, 34) }, L("lb_ja"), function() Estado.pedir("sala_ja") end, { tam = 17, parafusos = 2 })
	s.ja = { botao = bj, placa = pj }
	sujo = true
end
local function apagada(b, sim, meio) b.placa.ImageColor3 = sim and Color3.fromRGB(118, 98, 74) or Color3.fromRGB(255, 236, 196) b.placa.BackgroundColor3 = sim and Color3.fromRGB(112, 88, 54) or (meio or Color3.fromRGB(214, 172, 100)) end

local function escreverSala()
	local s, est = sala, sala.est
	local lider, cap = est:GetAttribute("Lider"), est:GetAttribute("Cap")
	local mando = lider == eu.UserId and est:GetAttribute("Estado") == "CONTANDO"
	local n = 0
	for id in (est:GetAttribute("Ids") or ""):gmatch("%d+") do
		n = n + 1
		local h, p = s.hospedes[n], Players:GetPlayerByUserId(tonumber(id))
		if h then
			h.foto.Image = "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150"
			h.vaga.Visible, h.chave.Visible = false, n == 1
			h.nome.Text, h.nome.TextColor3 = p and p.DisplayName or "", tonumber(id) == eu.UserId and C.claro or C.papel
		end
	end
	for k = n + 1, CS.MAX do
		local h = s.hospedes[k]
		h.foto.Image, h.vaga.Visible, h.chave.Visible = "", true, false
		h.nome.Text, h.nome.TextColor3 = L("lb_vaga"), C.tintaFraca
	end
	local dono = lider and Players:GetPlayerByUserId(lider)
	s.quem.Text = mando and L("lb_lider") or L("lb_esperando", { quem = dono and dono.DisplayName or "" })
	if vendo and (not mando or vendo == cap) then vendo = nil end
	local ver = vendo or cap
	s.capRotulo.Text = Textos.alto(L("lb_capitulo") .. " " .. ver)
	s.capNome.Text = L("cap_" .. ver)
	s.breve.Visible = not Capitulos.aberto(ver)
	s.capNome.TextTransparency = s.breve.Visible and 0.6 or 0
	for _, b in ipairs(s.setas) do b.Visible = mando end
	local dif = est:GetAttribute("Dif")
	for nome, b in pairs(s.difs) do
		apagada(b, nome ~= dif, Color3.fromRGB(255, 206, 122))
		b.botao.Interactable, b.botao.Selectable = mando, mando
		b.texto.TextColor3 = nome == dif and C.tinta or C.papelVelho
	end
	s.difTexto.Text = L("dif_" .. dif .. "_d")
	local so = est:GetAttribute("Amigos") == true
	s.amigos.texto.Text = L("lb_amigos")
	s.amigos.luz.BackgroundColor3 = so and C.lampada or C.escuro
	s.amigos.botao.Interactable, s.amigos.botao.Selectable = mando, mando
	apagada(s.amigos, not mando)
	s.convite.Visible = podeConvidar and n < CS.MAX
	s.ja.placa.Visible = mando
end

--- folheia os capítulos: um aberto já vale; um fechado só mostra o carimbo e volta sozinho
function LC.folhear(dir)
	local est = sala and sala.est
	if not est then return end
	vendo = Capitulos.vizinho(vendo or est:GetAttribute("Cap"), dir)
	vendoAte = os.clock() + 3.5
	if Capitulos.aberto(vendo) then Estado.pedir("sala_cap", vendo) end
	Som.tocar("papel", { vol = 0.5 })
	sujo = true
end
--- a janela de convite do próprio Roblox
function LC.convidar() pcall(function() SocialService:PromptGameInvite(eu) end) end

------------------------------------------------------------------------------------------------------------------- menu de entrada e rádio
local function passeio(t)
	local M = Dados.MENU
	local k = 0.5 - 0.5 * math.cos(math.pi * t / M.s)
	local function v(a, b) return Vector3.new(a[1], a[2], a[3]):Lerp(Vector3.new(b[1], b[2], b[3]), k) end
	return CFrame.lookAt(v(M.p0, M.p1), v(M.m0, M.m1)), M.fov
end
--- menu do hotel com a câmera andando pelo hall
function LC.menu()
	Camera.cena(passeio)
	Menus.principal()
end
local function ligarRadio()
	local r = Planta.montar(Dados).itemPorId.radio
	radio = Som.tocar("menu", { pos = Vector3.new(r.x, r.y + 0.8, r.z), laco = true, vel = 0.94, entra = 3, sempre = true })
	if not radio then return end
	local eq = Instance.new("EqualizerSoundEffect") -- alto-falante velho: sem grave e sem brilho
	eq.Name, eq.LowGain, eq.MidGain, eq.HighGain, eq.Parent = "RadioVelho", -14, 3, -11, radio.som
end

------------------------------------------------------------------------------------------------------------------- descida
local function telaDeViagem()
	local g = Instance.new("ScreenGui")
	g.Name, g.DisplayOrder, g.IgnoreGuiInset, g.ResetOnSpawn = "Viagem", 90, true, false
	local f = novo("Frame", g, { Size = ESC(1, 1), BackgroundColor3 = C.noite })
	S.texto(f, "FACELESS", { AnchorPoint = MEIO, Position = ESC(0.5, 0.45), Size = OFF(600, 80), Font = F.titulo, TextSize = 64, TextColor3 = C.papel })
	S.texto(f, L("lb_viajando"), { AnchorPoint = MEIO, Position = ESC(0.5, 0.6), Size = OFF(600, 24), Font = F.maquina, TextSize = 18, TextColor3 = C.papelVelho })
	return g
end
--- o servidor fechou a grade: a cabine treme, a valsa para e tudo escurece
function LC.descer(ev)
	viajando = true
	Paineis.fechar()
	fecharSala()
	Eventos.situacao()
	Som.parar(radio, 0.5)
	radio = nil
	Som.tocar("agulha", { sempre = true })
	Som.tocar("elevador", { sempre = true, alcance = 0, dur = 14 })
	Camera.tremer(0.012, 6)
	Hud.legenda(L("lb_viajando"), 3)
	task.delay(ev.dur or 1, function() if viajando then Hud.escurecer(1, 0.8, L("lb_descendo")) end end)
	pcall(function() TeleportService:SetTeleportGui(telaDeViagem()) end)
end
--- não deu: a luz volta e o painel também
function LC.voltou()
	viajando = false
	Hud.escurecer(0, 0.8)
	Hud.aviso(L("av_viagem_falhou"), 6)
	if not radio then ligarRadio() end
	Eventos.situacao()
	sujo = true
end

------------------------------------------------------------------------------------------------------------------- laço
local prox = 0
--- cada quadro: abre e fecha o painel com o atributo Elevador e escreve o que mudou (a contagem, 5 vezes por segundo)
function LC.passo()
	local agora = os.clock()
	local est, i = minha()
	if viajando then est = nil end
	if est and (not sala or sala.i ~= i) then
		abrirSala(i, est)
		Eventos.situacao()
		Som.tocar("elevador_ding", { vol = 0.5 })
		ultimoTique = nil
	elseif not est and sala then
		fecharSala()
		Eventos.situacao()
	end
	if vendo and agora > vendoAte then vendo, sujo = nil, true end
	if agora < prox and not sujo then return end
	prox = agora + 0.2
	for vidro, q in pairs(quadros) do
		if vidro.Parent == nil then quadros[vidro] = nil else escreverQuadro(q) end
	end
	if sala then
		gui.Enabled = Estado.painel == nil and not Estado.tapado
		local s = sala.est:GetAttribute("Estado") == "CONTANDO" and faltam(sala.est) or nil
		local texto = s and L("lb_comeca", { a = s }) or L("lb_descendo")
		if sala.contagem.Text ~= texto then sala.contagem.Text = texto end
		if s and s <= 5 and s > 0 and s ~= ultimoTique then Som.tocar("tique", { vol = 0.8 }) end
		ultimoTique = s
		if sujo then escreverSala() end
	end
	sujo = false
end
--- idioma, tela ou aparelho mudou
function LC.redesenhar()
	fecharSala()
	for _, q in pairs(quadros) do q.dif.Text, q.estado.Text = "", "" end
	if Menus.principalAberto() then Menus.principal() end
	sujo = true
end

function LC.iniciar()
	pasta = RS:WaitForChild("Elevadores", 30)
	for _, est in ipairs(pasta:GetChildren()) do est.AttributeChanged:Connect(function() sujo = true end) end
	CollectionService:GetInstanceAddedSignal("Indicador"):Connect(quadroNovo)
	for _, v in ipairs(CollectionService:GetTagged("Indicador")) do quadroNovo(v) end
	Players.PlayerAdded:Connect(function() sujo = true end)
	Eventos.aoViajar, Eventos.aoFalharViagem = LC.descer, LC.voltou
	Menus.aoEntrar = function()
		Camera.cena(nil)
		Som.tocar("agulha", { vol = 0.4 })
		Hud.titulo("HOTEL BLACKWOOD", L("lb_hall"), 4)
	end
	UIS.InputBegan:Connect(function(i) -- controle: Y entra e sai do painel da cabine
		if i.KeyCode ~= Enum.KeyCode.ButtonY or not sala or Estado.painel then return end
		GuiService.SelectedObject = not GuiService.SelectedObject and sala.q:FindFirstChildWhichIsA("TextButton", true) or nil
	end)
	task.spawn(function() -- só mostra o convite quando o Roblox disser que esta pessoa pode convidar
		local ok, sim = pcall(function() return SocialService:CanSendGameInviteAsync(eu) end)
		podeConvidar = ok and sim == true
		sujo = true
	end)
	ligarRadio()
	if not eu:GetAttribute("Voltou") then LC.menu() end
end

return LC

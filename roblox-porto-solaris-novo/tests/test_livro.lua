-- Menu em livro (Diário de Bordo): as contas de LivroCena, os cacos de vidro, e o Livro.client rodando de
-- ponta a ponta num cliente simulado (abrir, menu, opções, virar a folha, comprar, usar, pintar, pegar a
-- estrada com o vidro quebrando, reabrir pelo DIÁRIO, fechar, sair sem vidro, entrar sem o livro).
-- Também imprime os quadros (cena 3D + telas) que tests/render_livro.js desenha como evidência.
-- node tests/run_t.js tests/test_livro.lua > /tmp/x   (depois de: python3 tests/luau2lua.py src tests/_lua
--                                                      && python3 tests/fixture_carros.py)
dofile("tests/rbxmock.lua")
dofile("tests/dump_livro.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local shared_ = Instance.new("Folder")
shared_.Name = "Shared"
shared_.Parent = rs
for _, n in ipairs({ "Palette", "CarCatalog", "CarPaint", "CarGeometry", "LivroCena", "LivroCacos", "ImagensLivro", "SonsLivro", "Pecas", "PecasCarro", "Aparencia", "Vestir", "LojaRobux", "IdsRobux" }) do
	MODULE(shared_, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
local models = Instance.new("Folder")
models.Name = "CarModels"
models.Parent = rs
dofile(L .. "carmodels.lua")(models)

local fails, checks = 0, 0
local function check(cond, msg)
	checks = checks + 1
	if not cond then
		fails = fails + 1
		print("FAIL", msg)
	end
end
local function near(a, b, eps)
	return math.abs(a - b) <= (eps or 1e-3)
end
local function vnear(a, b, eps)
	return near(a.X, b.X, eps) and near(a.Y, b.Y, eps) and near(a.Z, b.Z, eps)
end

local LC = require(shared_.LivroCena)
local Pecas = require(shared_.Pecas)
local Aparencia = require(shared_.Aparencia)
local Vestir = require(shared_.Vestir)
local Imagens = require(shared_.ImagensLivro)
local Cacos = require(shared_.LivroCacos)
local CarCatalog = require(shared_.CarCatalog)
local CarPaint = require(shared_.CarPaint)
local O = LC.ORIGEM

-- =====================================================================================
-- LivroCena: o livro abre certo
-- =====================================================================================
local function caixa(p, a) -- cantos (mundo) de uma peça do livro no ângulo a
	local cf = LC.cframe(p, a)
	local s = p.tamanho
	local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sy in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				local w = cf * Vector3.new(sx * s.X / 2, sy * s.Y / 2, sz * s.Z / 2)
				lo = Vector3.new(math.min(lo.X, w.X), math.min(lo.Y, w.Y), math.min(lo.Z, w.Z))
				hi = Vector3.new(math.max(hi.X, w.X), math.max(hi.Y, w.Y), math.max(hi.Z, w.Z))
			end
		end
	end
	return lo, hi
end
local P = {}
for _, p in ipairs(LC.pecas()) do
	P[p.nome] = p
end
do
	local M, ce, me = LC.MEIO, LC.CAPA_ESP, LC.MIOLO_ESP
	-- fechado: uma pilha sem buracos nem sobreposição, da mesa até 2 * MEIO
	local _, h1 = caixa(P.CapaTras, 0)
	local l2, h2 = caixa(P.MioloDireito, 0)
	local l3, h3 = caixa(P.MioloEsquerdo, 0)
	local l4, h4 = caixa(P.CapaFrente, 0)
	check(near(h1.Y, O.Y + ce) and near(l2.Y, O.Y + ce), "fechado: miolo direito em cima da capa de trás")
	check(near(h2.Y, O.Y + M) and near(l3.Y, O.Y + M), "fechado: as duas metades se encostam na altura do eixo")
	check(near(h3.Y, O.Y + M + me) and near(l4.Y, O.Y + M + me), "fechado: a capa da frente por cima de tudo")
	check(near(h4.Y, O.Y + 2 * M), "fechado: altura total = 2 * MEIO")
	check(near(l4.X, O.X) and near(h4.X, O.X + LC.CAPA.X), "fechado: a capa fica à direita da lombada")
	-- aberto: a metade de cima espelha a de baixo, à esquerda, com as páginas na mesma altura
	local la, ha = caixa(P.MioloEsquerdo, math.pi)
	local lb, hb = caixa(P.MioloDireito, math.pi)
	check(near(ha.Y, hb.Y) and near(ha.Y, O.Y + M), "aberto: as duas páginas na mesma altura (MEIO)")
	check(near(la.X, -hb.X) and near(ha.X, -lb.X), "aberto: a página esquerda espelha a direita")
	check(near(ha.X, O.X - LC.CALHA), "aberto: vão da calha entre a página e a lombada")
	local lc = caixa(P.CapaFrente, math.pi)
	check(near(lc.Y, O.Y) and lc.X < la.X, "aberto: a capa da frente deitada na mesa, por baixo da página")
	-- as artes de cima ficam em pé para quem lê (+Y da peça = -Z do mundo; +X = +X; face Back para cima)
	local function eixos(p, a)
		local cf = LC.cframe(p, a)
		return cf.RightVector, cf.UpVector, -cf.LookVector -- X, Y e Z da peça no mundo
	end
	local x, y, z = eixos(P.CapaFrente, 0)
	check(vnear(x, Vector3.new(1, 0, 0)) and vnear(y, Vector3.new(0, 0, -1)) and vnear(z, Vector3.new(0, 1, 0)), "capa fechada: arte para cima e em pé")
	x, y, z = eixos(P.MioloEsquerdo, math.pi)
	check(vnear(x, Vector3.new(1, 0, 0)) and vnear(y, Vector3.new(0, 0, -1)) and vnear(z, Vector3.new(0, 1, 0)), "página esquerda aberta: arte para cima e em pé")
	x, y, z = eixos(P.MioloDireito, 0)
	check(vnear(z, Vector3.new(0, 1, 0)) and vnear(y, Vector3.new(0, 0, -1)), "página direita: arte para cima e em pé")
	_, _, z = eixos(P.CapaFrente, math.pi)
	check(vnear(z, Vector3.new(0, -1, 0)), "capa aberta: a arte da capa vira para a mesa")
	-- lombada: fechada tapa o lado esquerdo; aberta fica embaixo do plano das páginas
	local function caixaLombada(a)
		local cf = LC.lombada(a)
		local s = LC.LOMBADA
		local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
		for _, sx in ipairs({ -1, 1 }) do
			for _, sy in ipairs({ -1, 1 }) do
				local w = cf * Vector3.new(sx * s.X / 2, sy * s.Y / 2, 0)
				lo = Vector3.new(math.min(lo.X, w.X), math.min(lo.Y, w.Y), 0)
				hi = Vector3.new(math.max(hi.X, w.X), math.max(hi.Y, w.Y), 0)
			end
		end
		return lo, hi
	end
	local l0, h0 = caixaLombada(0)
	check(near(l0.Y, O.Y) and near(h0.Y, O.Y + 2 * M) and near(h0.X, O.X), "lombada fechada: da mesa ao topo, encostada no livro")
	local _, hp = caixaLombada(math.pi)
	check(hp.Y <= O.Y + M + 1e-3, "lombada aberta: não aparece acima das páginas")
end

-- câmera de cima e projeção: o livro 2D cai exatamente em cima do 3D
local function telaDe(camCF, fov, ponto, w, h)
	local v = camCF:PointToObjectSpace(ponto)
	local t = math.tan(math.rad(fov) / 2)
	return w / 2 + (v.X / (-v.Z * t * (w / h))) * w / 2, h / 2 - (v.Y / (-v.Z * t)) * h / 2
end
do
	local cima = LC.cameraDeCima(0, 0, 10)
	check(vnear(cima.LookVector, Vector3.new(0, -1, 0)) and vnear(cima.UpVector, Vector3.new(0, 0, -1)) and vnear(cima.RightVector, Vector3.new(1, 0, 0)), "câmera de cima: olha para baixo, alto da tela = -Z")
	for _, tam in ipairs({ { 800, 360 }, { 667, 375 }, { 2340, 1080 }, { 1280, 720 }, { 1024, 768 }, { 1920, 1080 } }) do
		local w, h = tam[1], tam[2]
		local d = LC.distancia(w, h)
		-- o livro aberto inteiro (as duas capas) cabe em ENCAIXE da tela e encosta na borda que limita
		local x0, y0 = LC.projetar(-LC.CAPA.X, -LC.CAPA.Y / 2, 0, 0, d, w, h)
		local x1, y1 = LC.projetar(LC.CAPA.X, LC.CAPA.Y / 2, 0, 0, d, w, h)
		local fw, fh = (x1 - x0) / w, (y1 - y0) / h
		check(fw <= LC.ENCAIXE + 1e-6 and fh <= LC.ENCAIXE + 1e-6 and (near(fw, LC.ENCAIXE) or near(fh, LC.ENCAIXE)), "livro aberto cabe na tela " .. w .. "x" .. h)
		-- LivroCena.projetar = a projeção de verdade da câmera (perspectiva a partir do CFrame)
		local cf = LC.cameraDeCima(1.3, 0, d * 0.7)
		local px, py = LC.projetar(4.2, -3.1, 1.3, 0, d * 0.7, w, h)
		local qx, qy = telaDe(cf, LC.FOV, O + Vector3.new(4.2, LC.MEIO, -3.1), w, h)
		check(near(px, qx, 1e-3) and near(py, qy, 1e-3), "projetar = câmera de verdade " .. w .. "x" .. h)
		-- na saída, a página da direita enche a tela inteira (os cacos de papel ficam no lugar dela)
		local alvo = LC.CALHA + LC.PAGINA.X / 2
		local dz = d * LC.ZOOM_FINAL
		local a0, b0 = LC.projetar(LC.CALHA, -LC.PAGINA.Y / 2, alvo, 0, dz, w, h)
		local a1, b1 = LC.projetar(LC.CALHA + LC.PAGINA.X, LC.PAGINA.Y / 2, alvo, 0, dz, w, h)
		check(a0 <= 0 and b0 <= 0 and a1 >= w and b1 >= h, "no fim do mergulho a página cobre a tela " .. w .. "x" .. h)
		local rx, ry, rw, rh = LC.retanguloPaginas(0, 0, d, w, h)
		check(near(rx + rw / 2, w / 2) and near(ry + rh / 2, h / 2), "páginas centradas " .. w .. "x" .. h)
		check(near(rw / rh, (2 * (LC.CALHA + LC.PAGINA.X)) / LC.PAGINA.Y, 1e-6), "proporção das páginas " .. w .. "x" .. h)
	end
	check(LC.suave(0) == 0 and LC.suave(1) == 1 and near(LC.suave(0.5), 0.5), "curva suave")
	check(LC.cubica(0) == 0 and LC.cubica(1) == 1 and near(LC.cubica(0.5), 0.5), "curva cúbica")
	check(LC.entra(2) == 1 and LC.sai(-1) == 0, "curvas presas em 0..1")
end

-- cacos: cobrem a tela, cabem no atlas, voam para longe do impacto e somem
do
	check(#Cacos.cacos >= 40, "muitos cacos (" .. #Cacos.cacos .. ")")
	local buracos = 0
	for i = 0, 49 do
		for j = 0, 24 do
			local x, y = (i + 0.5) / 50, (j + 0.5) / 25
			local dentro = false
			for _, c in ipairs(Cacos.cacos) do
				if x >= c.x and x <= c.x + c.w and y >= c.y and y <= c.y + c.h then
					dentro = true
					break
				end
			end
			if not dentro then
				buracos = buracos + 1
			end
		end
	end
	check(buracos == 0, "os cacos cobrem a tela inteira (buracos: " .. buracos .. ")")
	local fora, sobem = 0, 0
	for i, c in ipairs(Cacos.cacos) do
		if c.ax < 0 or c.ay < 0 or c.ax + c.aw > Cacos.atlas or c.ay + c.ah > Cacos.atlas then
			fora = fora + 1
		end
		local v = LC.voo(c, i, 800, 360)
		local dx, dy = c.mx - 0.5, c.my - 0.5
		if dx * v.vx + dy * (v.vy + 0.35 * 360) < 0 then
			sobem = sobem + 1
		end
		local x, y, rot, a = LC.posCaco(c, v, 800, 360, 0, LC.T.cacos)
		check(near(x, c.x * 800) and near(y, c.y * 360) and rot == 0 and a == 0, "caco " .. i .. " começa no lugar, inteiro")
		local _, yf, _, af = LC.posCaco(c, v, 800, 360, LC.T.cacos, LC.T.cacos)
		check(af == 1, "caco " .. i .. " sumiu no fim")
		local _ = yf
	end
	check(fora == 0, "todo caco dentro do atlas")
	check(sobem == 0, "todo caco voa para longe do impacto")
end

-- =====================================================================================
-- O cliente de verdade (Livro.client) num jogador simulado
-- =====================================================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local player = Instance.new("Player")
player.Name = "Teste"
player.DisplayName = "Mateus"
player.UserId = 1
local pg = Instance.new("PlayerGui")
pg.Name = "PlayerGui"
pg.Parent = player
local pscripts = Instance.new("Folder")
pscripts.Name = "PlayerScripts"
pscripts.Parent = player
Players.LocalPlayer = player
-- as telas dos outros scripts (o livro esconde e devolve)
for _, n in ipairs({ "DriveHUD", "ShopUI", "ControlesToque" }) do
	local g = Instance.new("ScreenGui")
	g.Name = n
	g.Enabled = true
	g.Parent = pg
end
local W, H = 800, 360
local cam = Instance.new("Camera")
rawget(cam, "_p").ViewportSize = Vector2.new(W, H)
cam.FieldOfView = 70
cam.CameraType = "CameraType.Custom"
workspace.CurrentCamera = cam
GuiService.TouchControlsEnabled = true

local function remoto(cls, nome)
	local r = Instance.new(cls)
	r.Name = nome
	r.Parent = rs
	return r
end
local dataSync = remoto("RemoteEvent", "DataSync")
local shopAction = remoto("RemoteFunction", "ShopAction")
local getData = remoto("RemoteFunction", "GetData")
local carAction = remoto("RemoteEvent", "CarAction")

-- um "servidor" simples com as mesmas regras de ShopService
local snap = {
	money = 30000,
	owned = { solaris_gt = true, marlin_rs = true },
	selected = "solaris_gt",
	custom = {},
	prefs = { livro = true, vidro = true },
	pecas = {},
}
local pedidos, disparos = {}, {}
local respostaForcada = nil
getData.InvokeServer = function()
	return snap
end
shopAction.InvokeServer = function(_, acao, a, b, c)
	table.insert(pedidos, { acao, a, b, c })
	if respostaForcada then
		local r = respostaForcada
		respostaForcada = nil
		return r[1], r[2]
	end
	local def = CarCatalog.byId[a]
	if acao == "Buy" then
		if snap.owned[a] then
			return false, "Você já tem este carro."
		end
		if snap.money < def.price then
			return false, "Dinheiro insuficiente."
		end
		snap.money = snap.money - def.price
		snap.owned[a] = true
		return true, def.name .. " comprado!"
	elseif acao == "Select" then
		if not snap.owned[a] then
			return false, "Você não tem este carro."
		end
		snap.selected = a
		return true, "Carro selecionado."
	elseif acao == "Paint" then
		snap.money = snap.money - 500
		snap.custom[a] = snap.custom[a] or {}
		snap.custom[a][b] = c
		return true, "Pintura aplicada."
	elseif acao == "Prefs" then
		snap.prefs[a] = b
		return true, "Anotado."
	elseif acao == "Part" then
		-- as regras de ShopService.peca
		if not snap.owned[a] or not Pecas.porId[b] then
			return false, "Você não tem este carro."
		end
		local p = snap.pecas[a] or { usando = {}, compradas = {} }
		snap.pecas[a] = p
		if c == Pecas.ORIGINAL or (b == "rodas" and c == a) then
			if p.usando[b] == nil then
				return false, "A peça de fábrica já está no carro."
			end
			p.usando[b] = nil
			return true, "Peça de fábrica de volta."
		end
		local o = Pecas.opcao(def, b, c)
		if not o then
			return false, "Peça inválida."
		end
		if p.usando[b] == c then
			return false, "Essa peça já está no carro."
		end
		local k = Pecas.chave(b, c)
		if p.compradas[k] then
			p.usando[b] = c
			return true, "Pronto: " .. Pecas.nomeCompleto(b, o) .. " no carro."
		end
		if snap.money < o.preco then
			return false, "Dinheiro insuficiente."
		end
		snap.money = snap.money - o.preco
		p.compradas[k] = true
		p.usando[b] = c
		return true, "Comprou " .. Pecas.nomeCompleto(b, o) .. "! Já está no carro."
	end
	if acao == "Look" then
		if a == "roblox" then
			if not snap.vestido then
				return false, "Já está com o avatar do Roblox."
			end
			snap.vestido = false
			return true, "Voltou o seu avatar do Roblox."
		end
		local v = Aparencia.validar(a)
		if not v then
			return false, "Visual inválido."
		end
		snap.visual = v
		snap.vestido = true
		return true, "Pronto: visual novo!"
	end
	return false, "Ação inválida."
end
carAction.FireServer = function(_, acao)
	table.insert(disparos, acao)
end
task.delay = function(_, f, ...)
	f(...)
end
shared = {}

-- ReplicatedStorage.Personagem (Modules/Personagem): a pasta existe antes do cliente; manequim e cabelos chegam depois
local pastaPersonagem = Instance.new("Folder")
pastaPersonagem.Name = "Personagem"
pastaPersonagem.Parent = rs
local pastaCabelos = Instance.new("Folder")
pastaCabelos.Name = "Cabelos"
pastaCabelos.Parent = pastaPersonagem
-- um R15 clássico como o que Players:CreateHumanoidModelFromDescription devolve (pés em y = 0, de frente para -Z)
local function manequimR15()
	local m = Instance.new("Model")
	local function p(nome, sx, sy, sz, x, y, z)
		local q = Instance.new("Part")
		q.Name = nome
		q.Size = Vector3.new(sx, sy, sz)
		q.CFrame = CFrame.new(x, y + 7, z) -- longe da origem: o livro é quem põe de pé no lugar
		q.Parent = m
		return q
	end
	local raiz = p("HumanoidRootPart", 2, 2, 1, 0, 3.2, 0)
	raiz.Transparency = 1
	m.PrimaryPart = raiz
	for _, lado in ipairs({ { "Left", -1 }, { "Right", 1 } }) do
		local x = lado[2]
		p(lado[1] .. "Foot", 1, 0.3, 1, 0.5 * x, 0.15, 0)
		p(lado[1] .. "LowerLeg", 1, 1.1, 1, 0.5 * x, 0.85, 0)
		p(lado[1] .. "UpperLeg", 1, 1.0, 1, 0.5 * x, 1.9, 0)
		p(lado[1] .. "UpperArm", 1, 1.0, 1, 1.5 * x, 3.9, 0)
		p(lado[1] .. "LowerArm", 1, 0.9, 1, 1.5 * x, 2.95, 0)
		p(lado[1] .. "Hand", 1, 0.3, 1, 1.5 * x, 2.35, 0)
	end
	p("LowerTorso", 2, 0.4, 1, 0, 2.6, 0)
	p("UpperTorso", 2, 1.6, 1, 0, 3.6, 0)
	local cabeca = p("Head", 1.2, 1.2, 1.2, 0, 5.0, 0)
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = "rbxasset://textures/face.png"
	face.Parent = cabeca
	local a = Instance.new("Attachment")
	a.Name = "HairAttachment"
	a.CFrame = CFrame.new(0, 0.6, 0)
	a.WorldCFrame = cabeca.CFrame * a.CFrame
	a.Parent = cabeca
	Instance.new("Humanoid").Parent = m
	local animate = Instance.new("LocalScript")
	animate.Name = "Animate"
	animate.Parent = m
	return m
end
-- o manequim do Roblox de hoje (migração das cabeças dinâmicas, 2026): a cabeça é uma MeshPart deformável com o
-- rosto padrão pintado na malha, sem o Decal "face"
local function manequimR15Dinamico()
	local m = manequimR15()
	local velha = m.Head
	local h = Instance.new("MeshPart")
	h.Name = "Head"
	h.Size = velha.Size
	h.CFrame = velha.CFrame
	h.TextureID = "rbxassetid://222"
	Instance.new("FaceControls").Parent = h
	local osso = Instance.new("Bone")
	osso.Name = "DynamicHead"
	osso.Parent = h
	for _, a in ipairs(velha:GetChildren()) do
		if a.ClassName == "Attachment" then
			a.Parent = h
		end
	end
	velha:Destroy()
	h.Parent = m
	return m
end
local function cabeloFalso(id)
	local acc = Instance.new("Accessory")
	acc.Name = tostring(id)
	local h = Instance.new("Part")
	h.Name = "Handle"
	h.Size = Vector3.new(1.6, 0.8, 1.5)
	h.Parent = acc
	local a = Instance.new("Attachment")
	a.Name = "HairAttachment"
	a.CFrame = CFrame.new(0, -0.2, 0.05)
	a.Parent = h
	return acc
end

local scr = Instance.new("LocalScript")
scr:SetAttribute("Teste", true)
RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/Livro.lua", scr)
local K = shared.LivroTeste
check(K ~= nil, "ganchos de teste")
local function E()
	return K.estado()
end
local function rodar(seg)
	local n = math.floor(seg * 30 + 0.5)
	for _ = 1, n do
		K.passo(1 / 30)
	end
end
local function acha(raiz, nome)
	for _, d in ipairs(raiz:GetDescendants()) do
		if d.Name == nome then
			return d
		end
	end
	return nil
end
local function tocar(raiz, nome)
	local b = acha(raiz, nome)
	check(b ~= nil, "botão " .. nome .. " existe")
	if b then
		FIRE(b.Activated)
	end
	return b
end

-- quadros para a evidência (render_livro.js)
local QUADROS = {}
local function quadro(nome, legenda)
	local cena = workspace:FindFirstChild("LivroMenu")
	local j3 = cena and DUMP_3D(cena, workspace.CurrentCamera, W, H) or ('{"jogo":true,"w":' .. W .. ',"h":' .. H .. "}")
	print("@@QUADRO " .. nome .. "@@" .. legenda .. "@@3D@@" .. j3 .. "@@GUI@@" .. DUMP_TELA(pg, W, H) .. "@@FIM@@")
	table.insert(QUADROS, nome)
end
-- the same moment on a 16:9 screen (1920x1080): one frame there, then back to the phone
local function quadro16x9(nome, legenda, conferir)
	local W0, H0 = W, H
	W, H = 1920, 1080
	rawget(cam, "_p").ViewportSize = Vector2.new(W, H)
	rodar(1 / 30)
	if conferir then
		conferir()
	end
	quadro(nome, legenda)
	W, H = W0, H0
	rawget(cam, "_p").ViewportSize = Vector2.new(W, H)
	rodar(1 / 30)
end

-- ----- começo: preto, livro caindo, dica -----
local ui = E().ui
check(E().aberto and ui ~= nil, "o livro abre ao entrar")
check(pg:FindFirstChild("LivroUI") ~= nil and ui.escuro.BackgroundTransparency == 0, "começa no preto")
check(pg.DriveHUD.Enabled == false and pg.ShopUI.Enabled == false, "HUD e loja escondidos durante o livro")
check(pg.ControlesToque.Enabled == false, "botões de dirigir escondidos durante o livro")
check(pg.DiarioBotao.Enabled == false, "botão DIÁRIO escondido durante o livro")
check(GuiService.TouchControlsEnabled == false, "controles de toque desligados")
check(workspace:FindFirstChild("LivroMenu") ~= nil, "cena 3D montada")
check(acha(workspace.LivroMenu, "Miniatura") ~= nil, "miniatura do carro escolhido na mesa")
rodar(0.5)
check(E().altura > 0, "o livro ainda está caindo")
check(cam.CameraType == "CameraType.Scriptable" and cam.FieldOfView == LC.FOV, "câmera do livro")
rodar(1.4)
check(E().altura == 0, "o livro chegou na mesa")
check(ui.toque.Visible and not E().ocupado, "esperando o toque")
check(ui.dica.TextTransparency < 0.5, "dica aparecendo")
check(ui.escuro.BackgroundTransparency == 1, "o preto saiu")
check(vnear(cam.CFrame.Position, LC.cameraIntro(0).Position, 0.5), "câmera da abertura")
quadro("1_livro_fechado", "O livro cai na mesa: toque para abrir")
quadro16x9("capa_fechado_16x9", "O livro fechado numa tela 16:9")

-- ----- abrir a capa -----
FIRE(ui.toque.Activated)
check(E().ocupado and E().camModo == "abrindo", "abrindo")
rodar(0.55)
check(E().angulo > 0.8 and E().angulo < 2.6, "a capa está no meio do caminho")
quadro("2_capa_abrindo", "A capa abre em 3D e a câmera sobe")
rodar(1.0)
check(near(E().angulo, math.pi), "capa aberta")
check(E().camModo == "cima" and ui.livro.Visible, "páginas 2D por cima")
rodar(0.5)
check(not E().ocupado and not ui.toque.Visible, "menu livre para tocar")
check(cam.CFrame.LookVector.Y < -0.999, "câmera reto para baixo")

-- as páginas 2D caem exatamente em cima das 3D (pela câmera de verdade)
local function confereEncaixe(rotulo)
	local caixas = CAIXAS_TELA(pg, W, H)
	local cx = {}
	for _, b in ipairs(caixas) do
		cx[b.n] = cx[b.n] or b
	end
	local livro3d = workspace.LivroMenu.Livro
	for _, par in ipairs({ { "PaginaEsquerda", "MioloEsquerdo" }, { "PaginaDireita", "MioloDireito" } }) do
		local b = cx[par[1]]
		local p = livro3d[par[2]]
		local s = p.Size
		local xa, ya = telaDe(cam.CFrame, cam.FieldOfView, p.CFrame * Vector3.new(-s.X / 2, s.Y / 2, s.Z / 2), W, H)
		local xb, yb = telaDe(cam.CFrame, cam.FieldOfView, p.CFrame * Vector3.new(s.X / 2, -s.Y / 2, s.Z / 2), W, H)
		check(b ~= nil and near(b.x, math.min(xa, xb), 0.5) and near(b.y, math.min(ya, yb), 0.5) and near(b.w, math.abs(xb - xa), 0.5) and near(b.h, math.abs(yb - ya), 0.5),
			rotulo .. ": " .. par[1] .. " em cima da página 3D")
	end
end
confereEncaixe("menu")

-- tamanhos no celular (800 x 360): toque e leitura
local function confereTamanhos(rotulo)
	local caixas = CAIXAS_TELA(pg, W, H)
	local pequenosToque, pequenosTexto, foraDaTela = {}, {}, {}
	for _, b in ipairs(caixas) do
		if b.c == "TextButton" and b.n ~= "Toque" and b.w > 0 then
			if b.h < 30 or b.w < 30 then
				table.insert(pequenosToque, b.n .. string.format("(%.0fx%.0f)", b.w, b.h))
			end
		end
		if (b.c == "TextLabel" or b.c == "TextButton") and b.t and b.t ~= "" and b.ts and (b.tt or 0) < 1 then
			if b.ts < 10 then
				table.insert(pequenosTexto, b.t .. string.format("(%.1f)", b.ts))
			end
		end
		local v = b.visivel
		if b.c ~= "Frame" and v.w > 0 and v.h > 0 and (v.x < -1 or v.y < -1 or v.x + v.w > W + 1 or v.y + v.h > H + 1) and b.n ~= "Caco" and b.n ~= "Rachaduras" then
			table.insert(foraDaTela, b.n)
		end
	end
	check(#pequenosToque == 0, rotulo .. ": botões grandes para o dedo " .. table.concat(pequenosToque, ", "))
	check(#pequenosTexto == 0, rotulo .. ": texto legível " .. table.concat(pequenosTexto, ", "))
	check(#foraDaTela == 0, rotulo .. ": nada fora da tela " .. table.concat(foraDaTela, ", "))
end
confereTamanhos("menu")
-- the book's sounds (tools/gerar_sons_livro.py): each tocar() leaves a Sound in LivroUI (Ended never fires here)
local sonsMod = shared_:FindFirstChild("SonsLivro")
local Sons = sonsMod and require(sonsMod) or {}
local function tocou(nome)
	if not Sons[nome] then
		return false
	end
	for _, s in ipairs(ui.gui:GetDescendants()) do
		if s.ClassName == "Sound" and s.SoundId == Sons[nome] then
			return true
		end
	end
	return false
end
check(tocou("cai") and tocou("abre"), "som do livro caindo e da capa abrindo")
check(acha(ui.esq, "Botao_jogar") ~= nil and acha(ui.dir, "Ilustracao") ~= nil, "menu: botões à esquerda, desenho à direita")
check(acha(ui.esq, "Botao_personagem") ~= nil and acha(ui.esq, "Botao_ajuda").Position.Y.Offset + 42 <= 446, "menu: o último item dentro da página")
quadro("3_menu", "Menu: Jogar, Oficina, Personagem, Configurações, Sobre, Ajuda")

-- the book re-fits every frame: the same menu on a 16:9 screen (1920x1080, a tablet or PC; also the game's thumbnail)
quadro16x9("capa_menu_16x9", "O mesmo menu numa tela 16:9", function()
	confereEncaixe("menu 16:9")
end)
confereEncaixe("menu de volta no celular")

-- ----- Configurações, Sobre, Ajuda (página da direita) -----
tocar(ui.esq, "Botao_config")
rodar(0.4)
check(E().direita == "config" and acha(ui.dir, "Opcao_vidro") ~= nil, "configurações na direita")
confereTamanhos("config")
quadro("4_config", "Configurações: abrir ao entrar, efeito de vidro, Controles: Botões / Joystick")
tocar(ui.dir, "Opcao_vidro")
check(pedidos[#pedidos][1] == "Prefs" and pedidos[#pedidos][2] == "vidro" and pedidos[#pedidos][3] == false, "pede ao servidor: sem vidro")
check(snap.prefs.vidro == false and acha(ui.dir, "Opcao_vidro").Text == "Não", "opção mostra Não")
rodar(0.5)
tocar(ui.dir, "Opcao_vidro")
check(snap.prefs.vidro == true and acha(ui.dir, "Opcao_vidro").Text:find("Sim") ~= nil, "opção volta para Sim")
-- Controles: Botões / Joystick (opção "botoes" do save; quem nunca mexeu: Botões)
check(acha(ui.dir, "Opcao_botoes") ~= nil and acha(ui.dir, "Opcao_botoes").Text == "Botões", "Controles: Botões de começo")
local rotuloControles = false
for _, d in ipairs(ui.dir:GetDescendants()) do
	if d.ClassName == "TextLabel" and tostring(d.Text):find("Controles") and tostring(d.Text):find("Botões") and tostring(d.Text):find("Joystick") then
		rotuloControles = true
	end
end
check(rotuloControles, "rótulo 'Controles: Botões / Joystick'")
do
	local bc, bv = acha(ui.dir, "Opcao_botoes"), acha(ui.dir, "Opcao_vidro")
	check(bc and bv and bc.Position.Y.Offset > bv.Position.Y.Offset + 40, "a opção dos controles vem abaixo das outras")
	local av = ui.aviso
	check(av and bc and av.Position.Y.Offset >= bc.Position.Y.Offset + bc.Size.Y.Offset, "o recado fica abaixo das três opções")
end
rodar(0.5)
tocar(ui.dir, "Opcao_botoes")
check(pedidos[#pedidos][1] == "Prefs" and pedidos[#pedidos][2] == "botoes" and pedidos[#pedidos][3] == false, "pede ao servidor: Joystick (botoes = false)")
check(snap.prefs.botoes == false and acha(ui.dir, "Opcao_botoes").Text == "Joystick", "opção mostra Joystick")
confereTamanhos("config joystick")
quadro("4d_config_joystick", "Configurações: Controles no Joystick")
rodar(0.5)
tocar(ui.dir, "Opcao_botoes")
check(snap.prefs.botoes == true and acha(ui.dir, "Opcao_botoes").Text == "Botões", "opção volta para Botões")
rodar(0.5)
respostaForcada = { false, "Calma, um toque de cada vez." }
tocar(ui.dir, "Opcao_livro")
check(snap.prefs.livro == true and acha(ui.dir, "Opcao_livro").Text:find("Sim") ~= nil, "servidor recusou: a opção volta como estava")
rodar(0.5)
tocar(ui.esq, "Botao_sobre")
rodar(0.4)
check(E().direita == "sobre", "sobre")
confereTamanhos("sobre")
quadro("4b_sobre", "Sobre o Porto Solaris")
tocar(ui.esq, "Botao_ajuda")
rodar(0.4)
check(E().direita == "ajuda", "ajuda")
do
	local textos = {}
	for _, d in ipairs(ui.dir:GetDescendants()) do
		if d.ClassName == "TextLabel" then
			table.insert(textos, tostring(d.Text))
		end
	end
	local tudo = table.concat(textos, " | ")
	check(tudo:find("ACELERAR") and tudo:find("DRIFT") and tudo:find("SAIR"), "ajuda explica ACELERAR, DRIFT e SAIR")
	check(tudo:find("Joystick") or tudo:find("joystick"), "ajuda lembra a opção do joystick")
end
confereTamanhos("ajuda")
quadro("4c_ajuda", "Ajuda: os botões do jogo")
tocar(ui.esq, "Botao_ajuda")
rodar(0.4)
check(E().direita == "desenho", "tocar de novo volta ao desenho")

-- ----- Jogar: a folha vira para "Seu Carro" -----
tocar(ui.esq, "Botao_jogar")
rodar(0.12 + LC.T.virar * 0.35)
check(ui.folha.Visible and E().ocupado, "folha virando")
check(tocou("folha"), "som da folha virando")
quadro("5_folha_virando", "Jogar: a folha vira")
rodar(LC.T.virar)
check(E().tela == "carro" and not ui.folha.Visible and not E().ocupado, "virou para Seu Carro")
check(acha(ui.esq, "Lista") ~= nil and acha(ui.dir, "Previa") ~= nil, "lista à esquerda, foto à direita")
check(E().previa == "solaris_gt" and acha(ui.esq, "Botao_jogar") == nil, "começa no carro em uso; o menu saiu")
local vp = acha(ui.dir, "Previa")
check(vp and vp:FindFirstChild("Carro") ~= nil and vp.CurrentCamera ~= nil, "o carro está na foto, com câmera")
local camFoto = vp.CurrentCamera.CFrame
rodar(0.3)
check(not vnear(camFoto.Position, vp.CurrentCamera.CFrame.Position, 1e-3), "o carro gira na foto")
check(acha(ui.dir, "Acao").Text:find("Em uso") ~= nil, "carro em uso marcado")
confereTamanhos("seu carro")
confereEncaixe("seu carro")
quadro("6_seu_carro", "Seu Carro: lista, foto girando, compra")

-- comprar um carro novo (e já usar)
tocar(ui.esq, "Carro_aurion_b9")
check(E().previa == "aurion_b9" and acha(ui.dir, "Acao").Text == "Comprar", "carro novo: Comprar")
check(acha(ui.dir, "Preco").Text == "$ 8.000", "preço com ponto de milhar")
tocar(ui.dir, "Acao")
check(pedidos[#pedidos][1] == "Buy" and pedidos[#pedidos][2] == "aurion_b9", "pede a compra")
check(E().ocupado, "espera o servidor aceitar o próximo pedido")
rodar(0.6)
check(pedidos[#pedidos][1] == "Select" and snap.selected == "aurion_b9", "e já usa o carro novo")
check(not E().ocupado and acha(ui.dir, "Acao").Text:find("Em uso") ~= nil, "carro novo em uso")
-- sem dinheiro
tocar(ui.esq, "Carro_mistral_w16")
tocar(ui.dir, "Acao")
check(acha(ui.dir, "Carteira").Text == "Dinheiro insuficiente.", "recado de dinheiro insuficiente")
rodar(3)
check(acha(ui.dir, "Carteira").Text:find("Carteira") ~= nil, "o recado some e a carteira volta")
quadro("6b_sem_dinheiro", "Carro caro: preço em vermelho")
-- usar um carro que já tem
tocar(ui.esq, "Carro_marlin_rs")
check(acha(ui.dir, "Acao").Text == "Usar este", "carro da garagem: Usar este")
tocar(ui.dir, "Acao")
check(snap.selected == "marlin_rs" and acha(ui.dir, "Acao").Text:find("Em uso") ~= nil, "usar")
rodar(0.5)
-- Edições VIP (Robux): no fim da lista, "na Vitrine VIP"; preço em Robux (a palavra, nunca "R$") e um carimbo que
-- só diz onde comprar (o livro não vende com Robux)
check(acha(ui.esq, "Cat_VIP") ~= nil, "categoria VIP na lista")
for _, d in ipairs(CarCatalog.vip) do
	local b = acha(ui.esq, "Carro_" .. d.id)
	check(b ~= nil and acha(b, "Status").Text == "na Vitrine VIP", "Edição VIP na lista: " .. d.id)
	check(b ~= nil and b.LayoutOrder > acha(ui.esq, "Carro_mistral_w16").LayoutOrder, "Edição VIP depois dos carros de Solaris$: " .. d.id)
end
local nPedidos = #pedidos
tocar(ui.esq, "Carro_corvo_gtr_vip")
check(E().previa == "corvo_gtr_vip" and acha(ui.dir, "Preco").Text == "299 Robux" and acha(ui.dir, "Acao").Text == "Na Vitrine", "Edição VIP: 299 Robux e carimbo Na Vitrine")
check(acha(ui.dir, "Sub").Text:find("Edição VIP") ~= nil and not acha(ui.dir, "Preco").Text:find("R$", 1, true), "subtítulo Edição VIP, sem R$")
do
	local carro = acha(ui.dir, "Previa"):FindFirstChild("Carro")
	local ouro, neon = 0, nil
	for _, p in ipairs(carro:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("Pintura") and p.Material == CarPaint.ACABAMENTOS.ouro.material and p.Reflectance == CarPaint.ACABAMENTOS.ouro.reflectance then ouro = ouro + 1 end
		if p.Name == "Barra" and p.Parent.Name == "Neon" then neon = p end
	end
	check(ouro > 0 and neon ~= nil and neon.Color == CarCatalog.byId.corvo_gtr_vip.neonCor, "a foto mostra o Vulpes GT-S VIP dourado, com o neon de fábrica")
end
tocar(ui.dir, "Acao")
check(#pedidos == nPedidos and acha(ui.dir, "Carteira").Text:find("Vitrine VIP") ~= nil, "o livro não vende com Robux: manda para a Vitrine VIP")
quadro("6d_edicao_vip", "Edição VIP: 299 Robux, na Vitrine VIP do Encontro")
rodar(3)
tocar(ui.esq, "Carro_marlin_rs")
check(E().previa == "marlin_rs" and acha(ui.dir, "Acao").Text:find("Em uso") ~= nil, "de volta ao carro em uso")
-- pintar
tocar(ui.esq, "Aba_cor")
check(E().aba == "cor" and acha(ui.esq, "Cor_1") ~= nil, "aba Cor")
tocar(ui.esq, "Cor_3")
local pintar = acha(ui.esq, "Pintar")
check(pintar ~= nil, "cor escolhida: botão Pintar")
confereTamanhos("cor")
quadro("6c_cor", "Cor: escolher e pintar ($500)")
tocar(ui.esq, "Pintar")
check(pedidos[#pedidos][1] == "Paint" and pedidos[#pedidos][2] == "marlin_rs" and pedidos[#pedidos][3] == "body" and pedidos[#pedidos][4] == 3, "pede a pintura")
check(acha(ui.esq, "Pintar") == nil, "pintado: some o botão")
rodar(0.5)
tocar(ui.esq, "Aba_carros")
check(E().aba == "carros", "volta para a lista")

-- voltar ao menu e de novo para o carro
tocar(ui.esq, "Voltar")
rodar(0.15 + LC.T.virar + 0.3)
check(E().tela == "menu" and acha(ui.esq, "Botao_jogar") ~= nil and acha(ui.dir, "Ilustracao") ~= nil, "voltou ao menu")
tocar(ui.esq, "Botao_jogar")
rodar(0.15 + LC.T.virar + 0.3)
check(E().tela == "carro" and E().previa == "marlin_rs", "de volta ao carro em uso")

-- ----- Oficina: peças do carro -----
check(acha(ui.dir, "IrOficina") ~= nil and acha(ui.dir, "Preco") == nil, "carro da garagem: caminho para a Oficina no lugar do preço")
tocar(ui.dir, "IrOficina")
rodar(0.12 + LC.T.virar * 0.5)
check(ui.folha.Visible and E().ocupado, "a folha vira para a Oficina")
rodar(LC.T.virar * 0.5 + 0.3)
check(E().tela == "oficina" and E().oficinaCarro == "marlin_rs" and E().voltarDaOficina == "carro" and not E().ocupado, "virou para a Oficina do carro em uso")
for _, cat in ipairs(Pecas.categorias) do
	check(acha(ui.esq, "Cat_" .. cat.id) ~= nil, "categoria " .. cat.id)
end
check(E().categoria == "rodas" and acha(ui.esq, "Opcao_original") ~= nil, "abre nas rodas, com a de fábrica")
check(acha(ui.esq, "Opcao_marlin_rs") == nil and acha(ui.esq, "Opcao_solaris_gt") ~= nil, "as rodas do próprio carro não aparecem como peça")
check(acha(acha(ui.esq, "Opcao_original"), "Status").Text:find("no carro") ~= nil, "de fábrica: no carro")
check(acha(ui.dir, "Acao").Text:find("No carro") ~= nil, "nada tocado: o que está no carro")
local vpO = acha(ui.dir, "Previa")
check(vpO and vpO:FindFirstChild("Carro") ~= nil, "o carro está na foto da Oficina")
confereTamanhos("oficina")
confereEncaixe("oficina")
quadro("10_oficina", "Oficina: rodas, aerofólio, suspensão, neon, escape, motor, turbo")

-- tocar numa roda só mostra na foto; o carimbo compra
local dinheiro0 = snap.money
local nPedidos = #pedidos
tocar(ui.esq, "Opcao_mistral_w16")
check(#pedidos == nPedidos and E().escolha == "mistral_w16", "tocar só mostra (não compra)")
local carroFoto = acha(ui.dir, "Previa"):FindFirstChild("Carro")
check(carroFoto and carroFoto:GetAttribute("Rodas") == "mistral_w16", "a foto mostra as rodas tocadas")
local precoRoda = Pecas.opcoes.rodas.mistral_w16.preco
check(acha(ui.dir, "Acao").Text == "Comprar" and acha(ui.dir, "Preco").Text == "$ " .. string.format("%d.%03d", precoRoda // 1000, precoRoda % 1000), "roda nova: Comprar com o preço")
tocar(ui.dir, "Acao")
check(pedidos[#pedidos][1] == "Part" and pedidos[#pedidos][2] == "marlin_rs" and pedidos[#pedidos][3] == "rodas" and pedidos[#pedidos][4] == "mistral_w16", "pede a peça ao servidor")
check(snap.money == dinheiro0 - precoRoda and snap.pecas.marlin_rs.usando.rodas == "mistral_w16", "comprou e instalou")
check(E().escolha == nil and acha(ui.dir, "Acao").Text:find("No carro") ~= nil, "depois de comprar: no carro")
check(acha(acha(ui.esq, "Opcao_mistral_w16"), "Status").Text:find("no carro") ~= nil, "a lista marca a roda no carro")
check(acha(ui.esq, "Cat_rodas"):FindFirstChild("Instalada") ~= nil and acha(ui.esq, "Cat_neon"):FindFirstChild("Instalada") == nil, "bolinha verde só na categoria com peça")
check(acha(ui.dir, "Carteira").Text:find("Comprou") ~= nil, "recado da compra")
rodar(0.5)

-- motor: a barra mostra o ganho antes de comprar
tocar(ui.esq, "Cat_motor")
check(E().categoria == "motor" and acha(ui.esq, "Opcao_estagio3") ~= nil, "categoria motor")
check(acha(acha(ui.esq, "Opcao_estagio1"), "Sub").Text:find("+4%% velocidade") ~= nil, "o que o motor faz")
tocar(ui.esq, "Opcao_estagio3")
local vel = acha(ui.dir, "Barra_Velocidade")
check(vel and vel:FindFirstChild("Ganho") ~= nil, "barra de velocidade mostra o ganho em verde")
local defM = CarCatalog.byId.marlin_rs
local v3 = Pecas.desempenho(defM, { rodas = "mistral_w16", motor = "estagio3" })
check(acha(ui.dir, "Valor_Velocidade").Text == v3 .. " km/h", "velocidade com o motor tocado")
check(acha(ui.dir, "Valor_Força").Text:find("+25%%") ~= nil, "força com o motor tocado")
quadro("10b_oficina_motor", "Motor: a barra mostra o ganho antes de comprar")
-- sem dinheiro para o estágio 3
local guardado = snap.money
snap.money = 100
tocar(ui.dir, "Acao")
check(acha(ui.dir, "Carteira").Text == "Dinheiro insuficiente." and snap.pecas.marlin_rs.usando.motor == nil, "sem dinheiro: não instala")
check(E().escolha == "estagio3", "a peça continua tocada")
snap.money = guardado
rodar(3)

-- neon: comprar, trocar de cor, tirar e pôr de volta sem pagar de novo
tocar(ui.esq, "Cat_neon")
tocar(ui.esq, "Opcao_roxo")
check(acha(acha(ui.esq, "Opcao_roxo"), "CorNeon") ~= nil, "bolinha com a cor do neon")
carroFoto = acha(ui.dir, "Previa"):FindFirstChild("Carro")
check(carroFoto and acha(carroFoto, "Neon") ~= nil and acha(carroFoto, "BrilhoNeon") ~= nil, "a foto mostra o neon")
confereTamanhos("oficina neon")
quadro("10c_oficina_neon", "Neon roxo na foto, antes de comprar")
tocar(ui.dir, "Acao")
check(snap.pecas.marlin_rs.usando.neon == "roxo", "neon roxo instalado")
rodar(0.5)
tocar(ui.esq, "Opcao_original")
check(acha(ui.dir, "Acao").Text == "Tirar peça" and acha(ui.dir, "Preco").Text == "grátis", "de fábrica: Tirar peça")
tocar(ui.dir, "Acao")
check(snap.pecas.marlin_rs.usando.neon == nil and snap.pecas.marlin_rs.compradas["neon:roxo"], "tirou o neon (continua comprado)")
rodar(0.5)
local d1 = snap.money
tocar(ui.esq, "Opcao_roxo")
check(acha(ui.dir, "Acao").Text == "Instalar" and acha(ui.dir, "Preco").Text == "já é sua", "comprado: Instalar sem pagar")
tocar(ui.dir, "Acao")
check(snap.money == d1 and snap.pecas.marlin_rs.usando.neon == "roxo", "pôs de volta sem pagar")
check(acha(ui.dir, "Carteira").Text == "Pronto: Neon roxo no carro." and acha(ui.dir, "Preco").Text == "Neon roxo", "a cor sozinha não: Neon roxo")
rodar(0.5)
quadro("10d_oficina_comprou", "Neon instalado: no carro")

-- trocar de carro na Oficina (só os da garagem)
tocar(ui.dir, "CarroProximo")
check(E().oficinaCarro ~= "marlin_rs" and snap.owned[E().oficinaCarro], "próximo carro da garagem")
check(acha(ui.esq, "Cat_neon"):FindFirstChild("Instalada") == nil, "o outro carro não tem as peças deste")
tocar(ui.dir, "CarroAnterior")
check(E().oficinaCarro == "marlin_rs", "e volta")

-- "Seu Carro" mostra o carro com as peças
tocar(ui.esq, "Voltar")
rodar(0.15 + LC.T.virar + 0.3)
check(E().tela == "carro" and not E().ocupado, "Voltar leva de volta a Seu Carro")
carroFoto = acha(ui.dir, "Previa"):FindFirstChild("Carro")
check(carroFoto and carroFoto:GetAttribute("Rodas") == "mistral_w16" and acha(carroFoto, "Neon") ~= nil, "Seu Carro mostra as peças instaladas")

-- pelo menu
tocar(ui.esq, "Voltar")
rodar(0.15 + LC.T.virar + 0.3)
check(E().tela == "menu" and acha(ui.esq, "Botao_oficina") ~= nil, "menu tem a Oficina")
tocar(ui.esq, "Botao_oficina")
rodar(0.15 + LC.T.virar + 0.3)
check(E().tela == "oficina" and E().oficinaCarro == snap.selected and E().voltarDaOficina == "menu", "Oficina pelo menu: o carro em uso")
tocar(ui.esq, "Voltar")
rodar(0.15 + LC.T.virar + 0.3)
check(E().tela == "menu", "Voltar da Oficina aberta pelo menu: menu")

-- ----- Loja VIP (LOJA-2-4): os itens de LojaRobux, comprados pela janela do Roblox -----
do
	local IdsT = require(shared_.IdsRobux)
	local LR = require(shared_.LojaRobux)
	local MS = game:GetService("MarketplaceService")
	-- IdsRobux tem os ids reais (92c436d): guarda e limpa todos, devolve no fim do bloco
	local idsReais = {}
	for chave, id in pairs(IdsT) do idsReais[chave] = id end
	for chave in pairs(idsReais) do IdsT[chave] = nil end
	local function lojaBotao(chave)
		return acha(ui.esq, "Loja_" .. chave) or acha(ui.dir, "Loja_" .. chave)
	end
	local function semReal()
		local com = {}
		for _, raiz in ipairs({ ui.esq, ui.dir }) do
			for _, d in ipairs(raiz:GetDescendants()) do
				if (d.ClassName == "TextLabel" or d.ClassName == "TextButton") and tostring(d.Text):find("R%$") then
					table.insert(com, d.Name)
				end
			end
		end
		return com
	end
	local item = acha(ui.esq, "Botao_loja")
	check(item ~= nil and item.Text == "Loja VIP", "menu: item Loja VIP")
	check(acha(ui.esq, "Botao_ajuda").Position.Y.Offset + 42 <= 446 and acha(ui.esq, "Botao_config").Position.Y.Offset > item.Position.Y.Offset, "menu: 7 itens, o último dentro da página")
	check(acha(ui.esq, "Botao_personagem").NextSelectionDown == item, "D-pad: Personagem ↓ Loja VIP")
	tocar(ui.esq, "Botao_loja")
	rodar(0.15 + LC.T.virar + 0.3)
	check(E().tela == "loja" and E().voltarDaLoja == "menu" and not E().ocupado, "a folha vira para a Loja VIP")
	check(acha(ui.esq, "Secao_carros") and acha(ui.esq, "Secao_passes") and acha(ui.dir, "Secao_pecas") and acha(ui.dir, "Secao_solaris"), "Loja: Carros VIP, Passes, Peças exclusivas, Solaris$")
	for _, it in ipairs(LR.itens) do
		local linhaIt = acha(ui.esq, "Linha_" .. it.chave) or acha(ui.dir, "Linha_" .. it.chave)
		local preco = linhaIt and acha(linhaIt, "Preco")
		check(preco and preco.Text == it.robux .. " Robux", "Loja: preço de " .. it.chave .. " (" .. tostring(preco and preco.Text) .. ")")
		check(linhaIt and acha(linhaIt, "Icone") and acha(linhaIt, "Nome").Text == it.nome, "Loja: ícone e nome de " .. it.chave)
		check(lojaBotao(it.chave) and lojaBotao(it.chave).Text == "EM BREVE", "sem id: EM BREVE em " .. it.chave)
	end
	check(#semReal() == 0, "Loja: nunca R$ " .. table.concat(semReal(), ", "))
	confereTamanhos("loja")
	confereEncaixe("loja")
	-- ids do Roblox (falsos): Sora com id, Charger com id e já comprado, Vulpes sem id, rodas de ouro com id mas fora de
	-- venda, 15k com id e à venda
	local vendaAntes, vendaRodas = LR.porChave.solaris_15k.venda, LR.porChave.rodas_ouro.venda
	IdsT.carro_sora_vip, IdsT.carro_charger_vip, IdsT.rodas_ouro, IdsT.solaris_15k = 1001, 1002, 1003, 2001
	LR.porChave.solaris_15k.venda = true
	LR.porChave.rodas_ouro.venda = false
	MOCK_PASSES[1002] = true
	local consultas0 = MOCK_CONSULTAS
	K.loja.vigiar() -- (no jogo roda em task.spawn ao virar para a Loja)
	check(MOCK_CONSULTAS == consultas0 + 3, "UserOwnsGamePassAsync: um por passe com id (" .. (MOCK_CONSULTAS - consultas0) .. ")")
	K.loja.conferir()
	check(MOCK_CONSULTAS == consultas0 + 3, "UserOwnsGamePassAsync em cache")
	check(lojaBotao("carro_sora_vip").Text == "COMPRAR" and lojaBotao("solaris_15k").Text == "COMPRAR", "com id e à venda: COMPRAR")
	check(lojaBotao("carro_charger_vip").Text == "COMPRADO", "passe que já tem: COMPRADO")
	check(lojaBotao("carro_vulpes_vip").Text == "EM BREVE" and lojaBotao("rodas_ouro").Text == "EM BREVE", "sem id ou fora de venda: EM BREVE")
	check(#semReal() == 0, "Loja com ids: nunca R$")
	-- COMPRAR abre a janela certa; COMPRADO e EM BREVE não abrem nada
	local nCompras = #MOCK_COMPRAS
	tocar(ui.esq, "Loja_carro_sora_vip")
	check(#MOCK_COMPRAS == nCompras + 1 and MOCK_COMPRAS[#MOCK_COMPRAS][1] == "passe" and MOCK_COMPRAS[#MOCK_COMPRAS][2] == 1001, "COMPRAR (passe): PromptGamePassPurchase")
	tocar(ui.dir, "Loja_solaris_15k")
	check(#MOCK_COMPRAS == nCompras + 2 and MOCK_COMPRAS[#MOCK_COMPRAS][1] == "produto" and MOCK_COMPRAS[#MOCK_COMPRAS][2] == 2001, "COMPRAR (produto): PromptProductPurchase")
	tocar(ui.esq, "Loja_carro_charger_vip")
	tocar(ui.esq, "Loja_carro_vulpes_vip")
	tocar(ui.dir, "Loja_rodas_ouro")
	check(#MOCK_COMPRAS == nCompras + 2, "COMPRADO e EM BREVE não abrem a janela")
	do
		local k = ui.escala.Scale
		local pequenos = {}
		for _, it in ipairs(LR.itens) do
			local b = lojaBotao(it.chave)
			local a = b and b:FindFirstChild("Alvo")
			local w, h = b.Size.X.Offset, b.Size.Y.Offset
			if a then
				w, h = math.max(w, a.Size.X.Offset), math.max(h, a.Size.Y.Offset)
			end
			if b.Text == "COMPRAR" and (w * k < 44 - 0.5 or h * k < 44 - 0.5) then
				table.insert(pequenos, it.chave)
			end
		end
		local v = acha(ui.esq, "Voltar")
		check(#pequenos == 0 and v:FindFirstChild("Alvo") and v.Alvo.Size.Y.Offset * k >= 43.5, "Loja: alvos de 44 pt " .. table.concat(pequenos, ", "))
	end
	-- a janela do Roblox terminou com a compra: COMPRADO na hora; com o controle, a seleção num carimbo da Loja
	MOCK_ENTRADA = "UserInputType.Gamepad1"
	FIRE(MS.PromptGamePassPurchaseFinished, player, 1001, true)
	check(lojaBotao("carro_sora_vip").Text == "COMPRADO", "PromptGamePassPurchaseFinished: COMPRADO")
	local sel = GuiService.SelectedObject
	check(sel ~= nil and sel.Name == "Loja_carro_sora_vip" and sel.Selectable == true and sel.SelectionImageObject ~= nil, "controle: seleção no primeiro carimbo da Loja (" .. tostring(sel and sel.Name) .. ")")
	check(lojaBotao("carro_sora_vip").NextSelectionDown == lojaBotao("carro_charger_vip") and acha(ui.esq, "Voltar").NextSelectionUp ~= nil and acha(ui.esq, "Lista").SelectionGroup == true, "D-pad na Loja")
	quadro("20_loja_vip", "Loja VIP: COMPRAR, COMPRADO e EM BREVE (ids falsos)")
	GuiService.SelectedObject = nil
	MOCK_ENTRADA = nil
	tocar(ui.esq, "Voltar")
	rodar(0.15 + LC.T.virar + 0.3)
	check(E().tela == "menu", "Voltar da Loja aberta pelo menu: menu")
	-- Oficina: a peça exclusiva trancada leva à Loja VIP
	tocar(ui.esq, "Botao_oficina")
	rodar(0.15 + LC.T.virar + 0.3)
	tocar(ui.esq, "Cat_rodas")
	local nPed = #pedidos
	tocar(ui.esq, "Opcao_ouro")
	check(acha(acha(ui.esq, "Opcao_ouro"), "Status").Text == "Robux" and acha(ui.dir, "Preco").Text == "Robux", "rodas de ouro: trancadas (Robux)")
	check(acha(ui.dir, "Acao").Text == "Loja VIP ›", "carimbo da peça trancada: Loja VIP")
	-- a lista rola até a peça escolhida (rodas de ouro é a última): a linha inteira dentro da parte visível
	do
		local lista = acha(ui.esq, "Lista")
		local linha = acha(lista, "Opcao_ouro")
		local y0, cy = linha.Position.Y.Offset, lista.CanvasPosition.Y
		check(cy > 0 and y0 >= cy and y0 + linha.Size.Y.Offset <= cy + lista.Size.Y.Offset and cy <= lista.CanvasSize.Y.Offset - lista.Size.Y.Offset,
			string.format("Oficina: rodas de ouro à vista na lista (linha %d-%d, canvas %d-%d)", y0, y0 + linha.Size.Y.Offset, cy, cy + lista.Size.Y.Offset))
	end
	-- abas da Oficina: o nome cabe dentro do padding (estimativa Fondamento: até 0,52 em por letra no tamanho mínimo)
	do
		local apertadas = {}
		for _, c in ipairs(Pecas.categorias) do
			local b = acha(ui.esq, "Cat_" .. c.id)
			local pad, lim = b:FindFirstChildOfClass("UIPadding"), b:FindFirstChildOfClass("UITextSizeConstraint")
			local pl, pr = pad and pad.PaddingLeft.args[2] or 0, pad and pad.PaddingRight.args[2] or 0
			local livre = b.Size.X.Offset - pl - pr
			local cabe = utf8.len(b.Text) * 0.52 * lim.MinTextSize
			if not (b.TextScaled and pl >= 6 and pr >= 6 and cabe <= livre and b.Size.Y.Offset >= 42) then
				table.insert(apertadas, string.format("%s(%.0f/%.0f)", b.Text, cabe, livre))
			end
		end
		check(#apertadas == 0, "Oficina: nomes das abas cabem sem encostar na borda " .. table.concat(apertadas, ", "))
	end
	quadro("21_oficina_exclusiva", "Oficina: peça exclusiva trancada, o carimbo leva à Loja VIP")
	tocar(ui.dir, "Acao")
	rodar(0.15 + LC.T.virar + 0.3)
	check(#pedidos == nPed and E().tela == "loja" and E().voltarDaLoja == "oficina", "peça trancada abre a Loja VIP (sem pedir ao servidor)")
	tocar(ui.esq, "Voltar")
	rodar(0.15 + LC.T.virar + 0.3)
	check(E().tela == "oficina", "Voltar da Loja aberta pela Oficina: Oficina")
	tocar(ui.esq, "Voltar")
	rodar(0.15 + LC.T.virar + 0.3)
	IdsT.carro_sora_vip, IdsT.carro_charger_vip, IdsT.rodas_ouro, IdsT.solaris_15k = nil, nil, nil, nil
	LR.porChave.solaris_15k.venda, LR.porChave.rodas_ouro.venda = vendaAntes, vendaRodas
	for chave, id in pairs(idsReais) do IdsT[chave] = id end
	MOCK_PASSES[1002] = nil
end

-- ----- Seu Personagem -----
tocar(ui.esq, "Botao_personagem")
rodar(0.15 + LC.T.virar + 0.3)
check(E().tela == "personagem" and not E().ocupado, "Personagem: a folha vira")
check(acha(ui.esq, "Cat_pele") ~= nil and acha(ui.esq, "Cat_sapato") ~= nil and E().catPersonagem == "pele", "6 categorias, começando pela pele")
check(acha(ui.dir, "Revelando") ~= nil and acha(ui.dir, "Boneco") == nil, "sem o manequim do servidor: a foto está revelando")
-- o manequim chega: a foto se atualiza sozinha
local molde = manequimR15()
molde.Name = "Manequim"
molde.Parent = pastaPersonagem
FIRE(pastaPersonagem.ChildAdded, molde)
local boneco = acha(ui.dir, "Boneco")
check(boneco ~= nil and boneco.Parent.ClassName == "WorldModel", "o manequim na foto, dentro de um WorldModel")
check(boneco:FindFirstChild("Animate") == nil and molde:FindFirstChild(Vestir.SAPATOS) == nil, "sem scripts na foto; o molde não é vestido")
local pele0 = Aparencia.opcao("pele", Aparencia.PADRAO.pele).cor
check(boneco.Head.Color == pele0 and boneco.Head.face.Texture == Imagens.rosto_sorriso and boneco[Vestir.CAMISA].ShirtTemplate == Imagens.camisa_porto, "manequim vestido com o padrão")
local tudoAncorado = true
for _, d in ipairs(boneco:GetDescendants()) do
	if d:IsA("BasePart") and not d.Anchored then tudoAncorado = false end
end
check(tudoAncorado, "foto: tudo ancorado")
local _, tamB = boneco:GetBoundingBox()
local base = boneco:GetBoundingBox().Position.Y - tamB.Y / 2
check(near(base, -0.02, 0.05), "de pé no pedestal (pés em y = 0): " .. base)
check(boneco.Head.CFrame.LookVector.Z > 0.99, "de frente para a câmera")
check(boneco:FindFirstChild(Vestir.CABELO) == nil, "cabelo ainda carregando: sem cabelo")
local cab = cabeloFalso(63690008)
cab.Parent = pastaCabelos
FIRE(pastaCabelos.ChildAdded, cab)
check(boneco:FindFirstChild(Vestir.CABELO) ~= nil, "o cabelo chega: aparece na foto")
check(acha(ui.dir, "Status").Text == "Agora você usa o avatar do Roblox." and acha(ui.dir, "Acao").Text == "Vestir" and acha(ui.dir, "AvatarRoblox") == nil, "ainda não vestiu: carimbo Vestir")
check(acha(ui.dir, "NomeJogador").Text == "Mateus", "a página tem o nome do jogador")
check(#acha(ui.esq, "Grade"):GetChildren() == #Aparencia.porId.pele.opcoes, "uma amostra por cor de pele")
rodar(1 / 30)
local cam0 = acha(ui.dir, "Previa").CurrentCamera.CFrame
check(cam0 ~= nil and cam0.Position.Z > 0, "a câmera começa na frente do manequim")
rodar(1)
check((acha(ui.dir, "Previa").CurrentCamera.CFrame.Position - cam0.Position).Magnitude > 0.5, "o manequim gira na foto")
confereTamanhos("personagem")
quadro("11_personagem", "Seu Personagem: pele, rosto, cabelo, camisa, calça e sapato")

tocar(ui.esq, "Opcao_canela")
boneco = acha(ui.dir, "Boneco")
check(E().provando.pele == "canela" and boneco.Head.Color == Aparencia.opcao("pele", "canela").cor, "tocar numa pele prova na foto")
check(acha(ui.dir, "Legenda").Text == "Provando: pele canela", "legenda diz o que está provando")
check(#pedidos == 0 or pedidos[#pedidos][1] ~= "Look", "provar não pede nada ao servidor")
tocar(ui.esq, "Cat_rosto")
check(E().catPersonagem == "rosto" and acha(acha(ui.esq, "Opcao_oculos"), "Cabeca").BackgroundColor3 == Aparencia.opcao("pele", "canela").cor, "os rostos aparecem na pele provada")
tocar(ui.esq, "Opcao_oculos")
check(acha(ui.dir, "Boneco").Head.face.Texture == Imagens.rosto_oculos, "rosto na foto")
tocar(ui.esq, "Cat_cabelo")
local tileCabelo = acha(ui.esq, "Opcao_coque")
check(acha(tileCabelo, "Imagem").Image == "rbxthumb://type=Asset&id=451220849&w=150&h=150", "cabelo: a miniatura do Roblox")
check(acha(acha(ui.esq, "Opcao_nenhum"), "Nome").Text == "Careca", "careca: escrito")
check(acha(ui.esq, "Grade").CanvasSize.Y.Offset > acha(ui.esq, "Grade").Size.Y.Offset, "16 cabelos: a grade rola")
tocar(ui.esq, "Opcao_nenhum")
check(acha(ui.dir, "Boneco"):FindFirstChild(Vestir.CABELO) == nil, "careca na foto")
tocar(ui.esq, "Opcao_topete")
check(E().provando.cabelo == "topete" and acha(ui.dir, "Boneco"):GetAttribute("Visual_cabelo") == "topete", "topete na foto")
tocar(ui.esq, "Cat_camisa")
local icone = acha(acha(ui.esq, "Opcao_corrida"), "Imagem")
check(icone.Image == Aparencia.ICONES and icone.ImageRectSize.X == 128 and icone.ImageRectOffset.X == 2 * 128, "camisa: o desenho do atlas")
tocar(ui.esq, "Opcao_corrida")
check(acha(ui.dir, "Boneco")[Vestir.CAMISA].ShirtTemplate == Imagens.camisa_corrida, "camisa na foto")
check(acha(ui.dir, "Previa").CurrentCamera.CFrame ~= nil, "a foto nova já sai enquadrada (sem esperar o próximo quadro)")
check(acha(ui.dir, "Status").Text == "Agora você usa o avatar do Roblox.", "provar não veste")
confereTamanhos("personagem camisa")
quadro("11b_personagem_camisa", "Provando: jaqueta de corrida")
tocar(ui.esq, "Cat_sapato")
tocar(ui.esq, "Opcao_bota")
check(acha(ui.dir, "Boneco")[Vestir.SAPATOS]:FindFirstChild("GolaE") ~= nil, "bota na foto")

-- o carimbo veste
local nPed = #pedidos
tocar(ui.dir, "Acao")
check(#pedidos == nPed + 1 and pedidos[#pedidos][1] == "Look" and type(pedidos[#pedidos][2]) == "table", "Vestir pede ao servidor")
check(snap.vestido == true and snap.visual.camisa == "corrida" and snap.visual.sapato == "bota" and snap.visual.cabelo == "topete", "o servidor guarda o visual")
check(pedidos[#pedidos][2] ~= E().provando, "manda uma cópia do visual")
check(acha(ui.dir, "Acao").Text == "Vestido ✓" and acha(ui.dir, "Status").Text == "É assim que você está no jogo.", "Vestido ✓")
check(acha(ui.dir, "Carteira").Text == "Pronto: visual novo!", "recado do servidor")
check(acha(acha(ui.esq, "Opcao_bota"), "Usando") ~= nil and acha(acha(ui.esq, "Opcao_tenis_branco"), "Usando") == nil, "bolinha verde no que está vestido")
check(acha(ui.dir, "AvatarRoblox") ~= nil, "vestido: dá para voltar ao avatar do Roblox")
check(tocou("carimbo"), "som do carimbo")
rodar(0.3)
confereTamanhos("personagem vestido")
quadro("11c_personagem_vestido", "Vestido: o personagem entra no jogo assim")
-- mudou algo depois de vestir
tocar(ui.esq, "Opcao_tenis_preto")
check(acha(ui.dir, "Acao").Text == "Vestir" and acha(ui.dir, "Status").Text == "Gostou? Carimbe para vestir.", "mudou: carimbo Vestir de novo")
-- o servidor manda os dados (a carteira mudou): a página continua com o que está provando
FIRE(dataSync.OnClientEvent, snap)
check(E().tela == "personagem" and E().provando.sapato == "tenis_preto" and E().catPersonagem == "sapato", "dados novos não apagam a prova")
-- o manequim com cabeça dinâmica (como o Roblox monta hoje): a foto mostra a cabeça clássica com o rosto escolhido
local moldeDin = manequimR15Dinamico()
molde.Parent = nil
moldeDin.Name = "Manequim"
moldeDin.Parent = pastaPersonagem
FIRE(pastaPersonagem.ChildAdded, moldeDin)
tocar(ui.esq, "Cat_cabelo")
tocar(ui.esq, "Opcao_pal")
tocar(ui.esq, "Cat_rosto")
tocar(ui.esq, "Opcao_bigode")
local bDin = acha(ui.dir, "Boneco")
local cabDin = bDin and bDin:FindFirstChild(Vestir.CABECA)
local malhaDin = cabDin and cabDin:FindFirstChildOfClass("SpecialMesh")
check(cabDin ~= nil and cabDin.face.Texture == Imagens.rosto_bigode and malhaDin ~= nil and malhaDin.MeshType == Enum.MeshType.Head, "cabeça dinâmica na foto: a cabeça clássica com o rosto escolhido")
check(cabDin ~= nil and bDin.Head.Transparency == 1 and cabDin.Anchored and cabDin.Color == Aparencia.opcao("pele", E().provando.pele).cor, "a cabeça dinâmica some; a clássica ancorada e com a pele provada")
check(bDin ~= nil and bDin:FindFirstChild(Vestir.CABELO) ~= nil, "o cabelo continua preso na cabeça de verdade")
rodar(0.5)
confereTamanhos("personagem cabeça clássica")
quadro("11d_rosto_cabeca_classica", "Cabeça dinâmica do Roblox: a cabeça clássica com o rosto escolhido")
-- sortear
tocar(ui.dir, "Sortear")
check(Aparencia.validar(E().provando) ~= nil and acha(ui.dir, "Legenda").Text == "Provando: um visual sorteado", "sortear prova um visual válido")
-- avatar do Roblox
tocar(ui.dir, "AvatarRoblox")
check(pedidos[#pedidos][1] == "Look" and pedidos[#pedidos][2] == "roblox" and snap.vestido == false, "volta ao avatar do Roblox")
check(acha(ui.dir, "AvatarRoblox") == nil and acha(ui.dir, "Status").Text == "Agora você usa o avatar do Roblox.", "página mostra o avatar do Roblox")
-- voltar e entrar de novo: começa pelo que está salvo
tocar(ui.esq, "Voltar")
rodar(0.15 + LC.T.virar + 0.3)
check(E().tela == "menu", "Voltar do Personagem: menu")
tocar(ui.esq, "Botao_personagem")
rodar(0.15 + LC.T.virar + 0.3)
check(E().tela == "personagem" and E().provando.camisa == "corrida" and E().provando.sapato == "bota", "reabrir: começa pelo visual salvo")
tocar(ui.esq, "Voltar")
rodar(0.15 + LC.T.virar + 0.3)
tocar(ui.esq, "Botao_jogar")
rodar(0.15 + LC.T.virar + 0.3)
check(E().tela == "carro" and E().previa == "marlin_rs", "de volta ao carro em uso")

-- ----- Pegar a estrada: mergulho, vidro, cacos -----
local antes = #disparos
tocar(ui.esq, "PegarEstrada")
rodar(LC.T.zoom * 0.5)
check(E().zoomK > 0.3 and E().zoomK < 0.8, "mergulhando na página")
confereEncaixe("mergulho")
quadro("7_mergulho", "Pegar a estrada: a câmera mergulha na página")
rodar(LC.T.zoom * 0.5 + LC.T.rachar * 0.75)
check(ui.rachaduras.Visible and ui.rachaduras.ImageTransparency < 0.5, "o vidro racha")
quadro("8_rachando", "O vidro racha")
rodar(LC.T.rachar * 0.25 + LC.T.clarao)
check(workspace:FindFirstChild("LivroMenu") == nil, "cena do livro desmontada")
check(cam.CameraType == "CameraType.Custom" and cam.FieldOfView == 70, "câmera do jogo de volta")
check(#disparos == antes + 1 and disparos[#disparos] == "Spawn", "o carro é chamado para a rua")
check(#ui.cacos:GetChildren() == #Cacos.cacos, "cacos na tela")
rodar(0.3)
quadro("9_cacos", "Os cacos voam e o jogo aparece")
rodar(LC.T.cacos)
check(not E().aberto and pg:FindFirstChild("LivroUI") == nil, "livro fechado")
check(pg.DriveHUD.Enabled and pg.ShopUI.Enabled and pg.DiarioBotao.Enabled, "HUD, loja e DIÁRIO de volta")
check(pg.ControlesToque.Enabled, "botões de dirigir de volta (o DriveController decide se aparecem)")
check(GuiService.TouchControlsEnabled == true, "controles de toque de volta")

-- ----- reabrir pelo DIÁRIO e fechar no X (sem chamar carro) -----
FIRE(pg.DiarioBotao.Diario.Activated)
ui = E().ui
check(E().aberto and E().camModo == "cima" and E().tela == "menu", "DIÁRIO abre direto no menu")
rodar(0.6)
check(not E().ocupado and ui.escuro.BackgroundTransparency == 1, "menu pronto")
confereEncaixe("reaberto")
local antes2 = #disparos
FIRE(ui.fechar.Activated)
rodar(1.0)
check(not E().aberto and #disparos == antes2, "X fecha sem chamar carro")
check(cam.CameraType == "CameraType.Custom" and pg.DiarioBotao.Enabled, "jogo de volta depois do X")

-- ----- sair sem o efeito de vidro -----
snap.prefs.vidro = false
FIRE(pg.DiarioBotao.Diario.Activated)
ui = E().ui
rodar(0.6)
tocar(ui.esq, "Botao_jogar")
rodar(0.15 + LC.T.virar + 0.3)
tocar(ui.esq, "PegarEstrada")
rodar(LC.T.zoom + 0.35)
check(#ui.cacos:GetChildren() == 0 and ui.escuro.BackgroundTransparency < 0.1, "sem vidro: escurece")
rodar(0.6)
check(not E().aberto and disparos[#disparos] == "Spawn", "sem vidro: fecha e chama o carro")
snap.prefs.vidro = true

-- =====================================================================================
-- OTIM-D: controle (gamepad), Gráficos, alvos de toque, área segura, dinheiro pelo atributo
-- =====================================================================================
local CAS = game:GetService("ContextActionService")
local INICIO = Enum.UserInputState.Begin
local function botaoB()
	local a = ACAO(CAS, "LivroVoltar")
	check(a ~= nil, "B ligado")
	if a then
		a.fn("LivroVoltar", INICIO, {})
	end
end
local function nomeSel()
	return GuiService.SelectedObject and GuiService.SelectedObject.Name or "(nada)"
end
check(ACAO(CAS, "LivroAlternar") ~= nil and ACAO(CAS, "LivroAlternar").teclas[1] == Enum.KeyCode.ButtonY, "Y abre/fecha o diário")
check(ACAO(CAS, "LivroVoltar") == nil, "B livre com o livro fechado (no carro o B é o freio de mão)")
MOCK_ENTRADA = "UserInputType.Gamepad1"
if ACAO(CAS, "LivroAlternar") then
	ACAO(CAS, "LivroAlternar").fn("LivroAlternar", INICIO, {})
end
ui = E().ui
check(E().aberto and E().tela == "menu", "Y abre o diário")
rodar(0.6)
check(nomeSel() == "Botao_jogar", "controle: seleção no primeiro botão ao abrir (" .. nomeSel() .. ")")
check(ACAO(CAS, "LivroVoltar") ~= nil and ACAO(CAS, "LivroVoltar").teclas[1] == Enum.KeyCode.ButtonB, "B ligado com o livro aberto")
do
	local sem = {}
	for _, raiz in ipairs({ ui.esq, ui.dir }) do
		for _, d in ipairs(raiz:GetDescendants()) do
			if d.ClassName == "TextButton" and d.Name ~= "Alvo" and (d.Selectable ~= true or d.SelectionImageObject == nil) then
				table.insert(sem, d.Name)
			end
		end
	end
	check(#sem == 0, "botões selecionáveis com o realce do livro " .. table.concat(sem, ","))
	local j = acha(ui.esq, "Botao_jogar")
	check(j and j.NextSelectionDown == acha(ui.esq, "Botao_oficina"), "D-pad: Jogar ↓ Oficina")
	check(ui.fechar.Selectable == true, "o ✕ também se alcança com o controle")
end
-- área segura: o ✕ e a dica numa ScreenGui DeviceSafeInsets; o livro continua na tela inteira
do
	local seg = ui.fechar.Parent
	check(seg and seg.ClassName == "ScreenGui" and tostring(seg.ScreenInsets):find("DeviceSafeInsets") ~= nil, "✕ dentro da área segura")
	check(ui.dica.Parent == seg, "dica dentro da área segura")
	check(ui.gui.ScreenInsets == Enum.ScreenInsets.None and ui.livro.Parent == ui.gui, "livro na tela inteira")
	local semMin = {}
	for _, raiz in ipairs({ ui.gui, seg }) do
		for _, d in ipairs(raiz:GetDescendants()) do
			if d.ClassName == "UITextSizeConstraint" and not ((d.MinTextSize or 1) >= 12) then
				table.insert(semMin, d.Parent.Name)
			end
		end
	end
	check(#semMin == 0, "MinTextSize nos textos que encolhem " .. table.concat(semMin, ","))
end
-- Configurações: Gráficos
GuiService.SelectedObject = acha(ui.esq, "Botao_config")
tocar(ui.esq, "Botao_config")
rodar(0.4)
check(nomeSel() == "Botao_config", "a seleção fica no item depois de trocar a página (" .. nomeSel() .. ")")
do
	local b = acha(ui.dir, "Opcao_graficos")
	check(b ~= nil and b.Text == "Automático", "Gráficos: Automático de começo")
	local rot = false
	for _, d in ipairs(ui.dir:GetDescendants()) do
		if d.ClassName == "TextLabel" and tostring(d.Text) == "Gráficos: Automático / Alto / Médio / Baixo" then
			rot = true
		end
	end
	check(rot, "rótulo 'Gráficos: Automático / Alto / Médio / Baixo'")
	local bc = acha(ui.dir, "Opcao_botoes")
	check(b and bc and b.Position.Y.Offset >= bc.Position.Y.Offset + bc.Size.Y.Offset, "Gráficos vem logo abaixo dos Controles")
	check(b and ui.aviso and ui.aviso.Position.Y.Offset >= b.Position.Y.Offset + b.Size.Y.Offset, "o recado fica abaixo dos Gráficos")
	player:SetAttribute("Graficos", "medio")
	check(acha(ui.dir, "Opcao_graficos") and acha(ui.dir, "Opcao_graficos").Text == "Automático\n(Médio)", "Automático mostra o nível que o jogo escolheu")
	GuiService.SelectedObject = acha(ui.dir, "Opcao_graficos")
	confereTamanhos("config gráficos")
	quadro("12_config_graficos", "Configurações: Gráficos (Automático, aqui Médio), com a seleção do controle")
	for _, esperado in ipairs({ { "alto", "Alto" }, { "medio", "Médio" }, { "baixo", "Baixo" }, { "auto", "Automático\n(Médio)" } }) do
		rodar(0.5)
		tocar(ui.dir, "Opcao_graficos")
		local p = pedidos[#pedidos]
		check(p[1] == "Prefs" and p[2] == "graficos" and p[3] == esperado[1], "pede Gráficos " .. esperado[1])
		check(snap.prefs.graficos == esperado[1] and acha(ui.dir, "Opcao_graficos").Text == esperado[2], "carimbo mostra " .. esperado[2])
	end
	check(nomeSel() == "Opcao_graficos" and GuiService.SelectedObject:IsDescendantOf(ui.dir), "seleção restaurada depois de refazer a página")
end
-- B: volta a página da direita
botaoB()
rodar(0.4)
check(E().direita == "desenho" and E().aberto, "B: das Configurações volta ao desenho")
-- Seu Carro com o controle
GuiService.SelectedObject = acha(ui.esq, "Botao_jogar")
tocar(ui.esq, "Botao_jogar")
rodar(0.15 + LC.T.virar + 0.3)
check(nomeSel() == "Carro_" .. tostring(E().previa), "Seu Carro: seleção no carro da lista (" .. nomeSel() .. ")")
check(acha(ui.esq, "Lista").SelectionGroup == true, "lista de carros é um grupo do D-pad")
quadro("13_controle_carro", "Controle: o carro selecionado com o D-pad (A escolhe, B volta)")
-- alvos de toque: >= 44 pt no celular baixo (800 x 360)
do
	local k = ui.escala.Scale
	local pequenos = {}
	for _, par in ipairs({ { ui.esq, "Voltar" }, { ui.esq, "PegarEstrada" }, { ui.dir, "Acao" }, { ui.dir, "IrOficina" } }) do
		local b = acha(par[1], par[2])
		if b and not tostring(b.Text):find("✓") then -- (o carimbo "Em uso ✓" só mostra, não faz nada)
			local w, h = b.Size.X.Offset, b.Size.Y.Offset
			local a = b:FindFirstChild("Alvo")
			if a then
				w, h = math.max(w, a.Size.X.Offset), math.max(h, a.Size.Y.Offset)
			end
			if w * k < 44 - 0.5 or h * k < 44 - 0.5 then
				table.insert(pequenos, string.format("%s(%.0fx%.0f)", par[2], w * k, h * k))
			end
		end
	end
	check(#pequenos == 0, "alvos de 44 pt no celular baixo " .. table.concat(pequenos, ", "))
end
-- dinheiro pelo atributo "Dinheiro": só a carteira muda
do
	local lista0, cart0 = acha(ui.esq, "Lista"), ui.carteira
	player:SetAttribute("Dinheiro", 12345)
	check(ui.carteira == cart0 and acha(ui.esq, "Lista") == lista0, "dinheiro novo sem refazer a página")
	check(cart0 and cart0.Text == "Carteira: $ 12.345" and E().dados.money == 12345, "carteira lê o atributo Dinheiro")
end
-- foto girando: todo quadro no Alto; ~30 Hz no Baixo
local function trocasDaFoto()
	local cam0 = ui.previa and ui.previa.cam
	local n, ultimo = 0, cam0 and cam0.CFrame
	for _ = 1, 60 do
		K.passo(1 / 120)
		if cam0 and cam0.CFrame ~= ultimo then
			n = n + 1
			ultimo = cam0.CFrame
		end
	end
	return n
end
player:SetAttribute("Graficos", "alto")
check(trocasDaFoto() == 60, "Alto: a foto gira a cada quadro")
player:SetAttribute("Graficos", "baixo")
local nBaixo = trocasDaFoto()
check(nBaixo >= 14 and nBaixo <= 16, "Baixo: a foto gira a ~30 Hz (" .. nBaixo .. " em 0,5 s)")
-- B: Seu Carro -> menu -> fecha
botaoB()
rodar(0.15 + LC.T.virar + 0.3)
check(E().tela == "menu" and E().aberto, "B: do Seu Carro volta ao menu")
botaoB()
rodar(1.0)
check(not E().aberto and ACAO(CAS, "LivroVoltar") == nil, "B no menu fecha e solta o B")
check(GuiService.SelectedObject == nil, "seleção limpa ao fechar")
-- Baixo: a luz da cena sem sombras; Alto: como antes
ACAO(CAS, "LivroAlternar").fn("LivroAlternar", INICIO, {})
ui = E().ui
do
	local com = 0
	for _, d in ipairs(workspace.LivroMenu:GetDescendants()) do
		if d.ClassName == "PointLight" and d.Shadows then
			com = com + 1
		end
	end
	check(com == 0, "Baixo: luz da cena sem sombras")
end
rodar(0.6)
ACAO(CAS, "LivroAlternar").fn("LivroAlternar", INICIO, {})
rodar(1.0)
check(not E().aberto, "Y fecha o diário")
player:SetAttribute("Graficos", "alto")
ACAO(CAS, "LivroAlternar").fn("LivroAlternar", INICIO, {})
ui = E().ui
do
	local com = 0
	for _, d in ipairs(workspace.LivroMenu:GetDescendants()) do
		if d.ClassName == "PointLight" and d.Shadows then
			com = com + 1
		end
	end
	check(com == 1, "Alto: a luz da cúpula com sombras, como antes")
end
rodar(0.6)
-- celular baixo com entalhe: o ✕ dentro da área segura
INSETS_SEGUROS = { 44, 0, 44, 21 }
do
	local caixas = CAIXAS_TELA(pg, W, H)
	local f
	for _, b in ipairs(caixas) do
		if b.n == "Fechar" then
			f = b
		end
	end
	check(f and f.x >= 44 and f.x + f.w <= W - 44 and f.y + f.h <= H - 21, "✕ dentro da área segura no celular com entalhe")
end
quadro("14_celular_area_segura", "Celular 800x360 com entalhe (44 px dos lados): o ✕ dentro da área segura")
INSETS_SEGUROS = nil
FIRE(ui.fechar.Activated)
rodar(1.0)
check(not E().aberto, "✕ fecha")
MOCK_ENTRADA = nil

-- ----- entrar com "abrir o diário" desligado -----
snap.prefs.livro = false
pg.DiarioBotao:Destroy()
local scr2 = Instance.new("LocalScript")
RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/Livro.lua", scr2)
check(pg:FindFirstChild("LivroUI") == nil, "opção desligada: não abre o livro ao entrar")
check(pg:FindFirstChild("DiarioBotao") and pg.DiarioBotao.Enabled, "mas o botão DIÁRIO aparece")

-- ----- TV (ten-foot): DIÁRIO, ✕ e dica 1,35x; o texto do livro legível em 1920x1080 -----
MOCK_TENFOOT = true
pg.DiarioBotao:Destroy()
local scr3 = Instance.new("LocalScript")
scr3:SetAttribute("Teste", true)
RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/Livro.lua", scr3)
K = shared.LivroTeste
do
	local d = pg.DiarioBotao and pg.DiarioBotao:FindFirstChild("Diario")
	check(d and d.Size.X.Offset >= 110 * 1.35 - 0.5 and d.TextSize >= 22 * 1.35 - 0.5, "TV: botão DIÁRIO 1,35x")
	W, H = 1920, 1080
	rawget(cam, "_p").ViewportSize = Vector2.new(W, H)
	FIRE(d.Activated)
	local u = E().ui
	rodar(0.6)
	check(u.fechar.Size.X.Offset >= 46 * 1.35 - 0.5, "TV: ✕ 1,35x")
	check(nomeSel() == "Botao_jogar", "TV: seleção do controle mesmo sem entrada ainda")
	local menor = 999
	for _, b in ipairs(CAIXAS_TELA(pg, W, H)) do
		if b.t and b.t ~= "" and b.ts and (b.tt or 0) < 1 then
			menor = math.min(menor, b.ts)
		end
	end
	check(menor >= 24, string.format("TV: menor texto do livro %.1f px em 1920x1080", menor))
	FIRE(u.fechar.Activated)
	rodar(1.0)
	W, H = 800, 360
	rawget(cam, "_p").ViewportSize = Vector2.new(W, H)
end
MOCK_TENFOOT = nil

print(string.format("livro: %d checks, %d falhas", checks, fails))
print(fails == 0 and "ALL OK" or "FAILED")

-- Interface do Roube um Carro (etapa E, Story: ROUBE-E). Roda o cliente inteiro no mock e confere:
-- cada botão chama um remoto, abre/fecha um painel ou muda um ajuste; toque ≥ 44 px a 640 × 360; painéis, menu e HUD
-- cabem a 640 × 360, 1280 × 720 e 1920 × 1080 sem sobrepor; texto sem estourar a caixa; todo texto vem de Textos;
-- todo MOTIVO e resultado de roubo tem mensagem. tests/shots.lua reaproveita este arquivo (FOTO) para as capturas.
dofile("tests/comum.lua")
local Textos = require(SHARED.Textos)
local Config = require(SHARED.Config)
local Cat = require(SHARED.CarCatalog)
local Roubo = require(SHARED.Roubo)
local Remotes = require(SHARED.Remotes)

-- ------------------------------------------------------------------ ambiente do cliente
Font = Font or { new = function(fam, peso, estilo) return { Family = fam, Weight = peso, Style = estilo } end }
task.spawn = function(f, ...) return f(...) end
task.defer = task.spawn
local Players = game:GetService("Players")
local eu = NOVO_JOGADOR(1, "Voce")
Players.LocalPlayer = eu
local pg = Instance.new("Folder")
pg.Name = "PlayerGui"
pg.Parent = eu
local function corpo(p, pos)
	local ch = Instance.new("Model")
	ch.Name = p.Name
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.CFrame = CFrame.new(pos)
	hrp.Parent = ch
	ch.PrimaryPart = hrp
	ch.Parent = workspace
	p.Character = ch
end
corpo(eu, Vector3.new(0, 3, 0))
local cam = Instance.new("Camera")
cam.CFrame = CFrame.new(Vector3.new(0, 10, 20), Vector3.new(0, 0, 0))
cam.Parent = workspace
workspace.CurrentCamera = cam
function TELA(w, h)
	rawget(cam, "_p").ViewportSize = Vector2.new(w, h)
	local sg = rawget(cam, "_p")["_pc_ViewportSize"]
	if sg then FIRE(sg) end
end
TELA(640, 360)
MOCK_TIME = 1000
local TS = game:GetService("TweenService")
TS.Create = function(_, o, _info, alvo)
	for k, v in pairs(alvo) do o[k] = v end
	return { Play = function() end, Cancel = function() end, Completed = { Connect = function() end } }
end

-- mapa mínimo que a interface lê (o mapa real é do servidor)
local mapa = Instance.new("Model")
mapa.Name = "Mapa"
mapa.Parent = workspace
local areas = Instance.new("Folder")
areas.Name = "Areas"
areas.Parent = mapa
local conc = Instance.new("Part")
conc.Name = "concessionaria"
conc.Parent = areas
conc:SetAttribute("Estoque", "cometa_azul:" .. 1200 .. ":concessionaria,tucano:900:concessionaria,bolinha:100:concessionaria," ..
	Cat.daRaridade[5][1].id .. ":60000:concessionaria," .. Cat.daRaridade[7][1].id .. ":1200000:secreta")
local esteira = Instance.new("Model")
esteira.Name = "Esteira"
esteira.Parent = mapa
local portal = Instance.new("Part")
portal.Name = "PortalNeonTopo"
portal.Parent = esteira
local unidades = Instance.new("Folder")
unidades.Name = "Unidades"
unidades.Parent = esteira
unidades:SetAttribute("ProximoEm", 1003)
local garagem = Instance.new("Model")
garagem.Name = "Garagem1"
local gp = Instance.new("Part")
gp.CFrame = CFrame.new(-110, 0, -165)
gp.Parent = garagem
garagem.PrimaryPart = gp
garagem:SetAttribute("Indice", 1)
garagem:SetAttribute("DonoId", 1)
garagem.Parent = mapa
local function unidade(id, carro, r)
	local m = Instance.new("Model")
	m.Name = "Unidade" .. id
	local pp = Instance.new("Part")
	pp.Parent = m
	m.PrimaryPart = pp
	local velha = Instance.new("BillboardGui")
	velha.Name = "Etiqueta"
	velha.Parent = pp
	for k, v in pairs({ UnidadeId = id, CarroId = carro, Raridade = r, Preco = 3000, Renda = 40 }) do m:SetAttribute(k, v) end
	m.Parent = unidades
	return m
end
unidade(1, "cometa_azul", 2)

-- outros jogadores com leaderstats
local function stats(p, renda, roubos)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for n, v in pairs({ ["Renda/s"] = renda, Roubos = roubos }) do
		local iv = Instance.new("IntValue")
		iv.Name = n
		iv.Value = v
		iv.Parent = ls
	end
	ls.Parent = p
end
stats(eu, 1250, 3)
for i, n in ipairs({ "TurboMax", "LadraoVeloz", "Carolzinha", "ZeDoNeon" }) do stats(NOVO_JOGADOR(10 + i, n), 4000 - i * 900, i) end

-- remotos: InvokeServer/FireServer registram a chamada; RESPOSTAS[nome] decide o retorno
local pasta = Remotes.criar(RS)
CHAMADAS = {}
RESPOSTAS = { PedirEstado = function() return true, { dinheiro = 15300, rendaPorSeg = 1250, cofre = 820, nivel = 7, xp = 2900, xpProx = 3200 } end }
for nome in pairs(Remotes.FUNCOES) do
	pasta[nome].InvokeServer = function(_, ...)
		table.insert(CHAMADAS, { nome, ... })
		local r = RESPOSTAS[nome]
		if r then return r(...) end
		return true, 1
	end
end
for nome in pairs(Remotes.PEDIDOS) do pasta[nome].FireServer = function(_, ...) table.insert(CHAMADAS, { nome, ... }) end end
for _, n in ipairs({ "Comprar", "SoltarRoubo" }) do check(pasta[n] ~= nil, "remoto " .. n) end

-- cliente
local SPS = Instance.new("Folder")
SPS.Name = "PlayerScripts"
SPS.Parent = eu
local UIF = Instance.new("Folder")
UIF.Name = "UI"
UIF.Parent = SPS
local L = "tests/_lua/StarterPlayer/StarterPlayerScripts/"
for _, n in ipairs({ "Tema", "App", "Notificacoes", "HUD", "Inventario", "Veiculos", "Raridades", "UpgradesUI", "Ranking", "Configuracoes",
	"RouboUI", "Etiquetas", "Chegada", "PortaSecreta", "MenuPrincipal" }) do
	MODULE(UIF, n, L .. "UI/" .. n .. ".lua")
end
for _, n in ipairs({ "BarracasUI", "Colecao" }) do MODULE(UIF, n, L .. "UI/" .. n .. ".lua") end -- G4b (ROUBE-V2-G3)
local scr = Instance.new("LocalScript")
scr.Parent = SPS
local ctx = RUNSCRIPT(L .. "Main.lua", scr).app
CTX = ctx
check(type(ctx) == "table" and ctx.dados.dinheiro == 15300, "cliente sobe e pede o estado")
local M = ctx.modulos
local RunService = game:GetService("RunService")
local function tique(n) for _ = 1, n or 1 do FIRE(RunService.Heartbeat, 0.12) end end
tique()
check(ctx.menuAberto == true, "menu principal abre ao entrar")

local carros = {}
local lista = { "bolinha", "cometa_azul", "tucano", "jabuti", Cat.daRaridade[4][1].id, Cat.daRaridade[5][1].id, Cat.daRaridade[6][1].id,
	Cat.daRaridade[7][1].id, Cat.daRaridade[8][1].id }
for i, id in ipairs(lista) do carros["uid" .. i] = { id = id, vaga = i } end
local function estado(e) FIRE(pasta.Estado.OnClientEvent, e) tique() end
estado({ dinheiro = 15300, rendaPorSeg = 1250, cofre = 820, nivel = 7, xp = 2900, xpProx = 3200, carros = carros, tetoVagas = 10,
	upgrades = { vagas = 9, expansao = 1, portao = 2, bonusRenda = 3, iluminacao = 1, decoracao = { vaso = true } } })
FIRE(pasta.Evento.OnClientEvent, { id = "noite_supercarros", fim = 1000 + 252, proximoId = "carros_secretos", proximoInicio = 2200 })
tique()

-- ------------------------------------------------------------------ layout (como o Roblox posiciona; também gera as fotos)
local function ud2(u) if type(u) == "table" and u.X then return u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset end return 0, 0, 0, 0 end
local function udim(u) if type(u) == "table" and u.args then return u.args[1] or 0, u.args[2] or 0 end return 0, 0 end
local GUIC = { Frame = 1, TextLabel = 1, TextButton = 1, ImageLabel = 1, ScrollingFrame = 1, TextBox = 1 }
local function escalaDe(o) local s = o:FindFirstChildOfClass("UIScale") return s and (s.Scale or 1) or 1 end
local function filhosGui(o)
	local t = {}
	for i, c in ipairs(o:GetChildren()) do if GUIC[c.ClassName] then table.insert(t, { c, i }) end end
	table.sort(t, function(a, b)
		local za, zb = a[1].ZIndex or 1, b[1].ZIndex or 1
		if za ~= zb then return za < zb end
		return a[2] < b[2]
	end)
	local r = {}
	for i, x in ipairs(t) do r[i] = x[1] end
	return r
end
local function inter(a, b)
	if not a then return b end
	if not b then return a end
	local x0, y0 = math.max(a[1], b[1]), math.max(a[2], b[2])
	local x1, y1 = math.min(a[1] + a[3], b[1] + b[3]), math.min(a[2] + a[4], b[2] + b[4])
	return { x0, y0, math.max(0, x1 - x0), math.max(0, y1 - y0) }
end
-- nó: { o, x, y, w, h, acc (px por unidade), clip, rot, rolagem (dentro de ScrollingFrame) }
local function andar(o, px, py, pw, ph, acc, clip, out, fixo, rolagem, rotPai)
	if o.Visible == false then return end
	local own = escalaDe(o)
	local sxs, sxo, sys, syo = ud2(o.Size)
	local uw, uh = sxs * pw + sxo, sys * ph + syo
	local k = acc * own
	local w, h = uw * k, uh * k
	local x, y
	if fixo then
		x, y = fixo[1], fixo[2]
	else
		local xs, xo, ys, yo = ud2(o.Position)
		local ap = o.AnchorPoint or { X = 0, Y = 0 }
		x = px + (xs * pw + xo) * acc - (ap.X or 0) * w
		y = py + (ys * ph + yo) * acc - (ap.Y or 0) * h
	end
	local no = { o = o, x = x, y = y, w = w, h = h, acc = k, clip = clip, rot = (o.Rotation or 0) + (rotPai or 0), rolagem = rolagem }
	table.insert(out, no)
	local cclip = clip
	if o.ClipsDescendants or o.ClassName == "ScrollingFrame" then cclip = inter(clip, { x, y, w, h }) end
	local cw, ch = uw, uh
	local rol = rolagem or o.ClassName == "ScrollingFrame"
	if o.ClassName == "ScrollingFrame" then
		local _, _, cys, cyo = ud2(o.CanvasSize)
		cw = uw - (o.ScrollBarThickness or 12)
		ch = math.max(uh, cys * uh + cyo)
	end
	local filhos = filhosGui(o)
	local lista2 = o:FindFirstChildOfClass("UIListLayout")
	local grade = o:FindFirstChildOfClass("UIGridLayout")
	if lista2 or grade then
		local ord = {}
		for i, c in ipairs(filhos) do if c.Visible ~= false then table.insert(ord, { c, i }) end end
		table.sort(ord, function(a, b)
			local la, lb = a[1].LayoutOrder or 0, b[1].LayoutOrder or 0
			if la ~= lb then return la < lb end
			return a[2] < b[2]
		end)
		local cur = 0
		local horiz = lista2 and tostring(lista2.FillDirection) == "FillDirection.Horizontal"
		local centro = lista2 and tostring(lista2.HorizontalAlignment) == "HorizontalAlignment.Center"
		for i, par in ipairs(ord) do
			local c = par[1]
			if grade then
				local _, cwo, _, cho = ud2(grade.CellSize)
				local _, gx, _, gy = ud2(grade.CellPadding)
				local por = math.max(1, math.floor((cw + gx) / (cwo + gx)))
				local col, lin = (i - 1) % por, math.floor((i - 1) / por)
				c.Size = UDim2.fromOffset(cwo, cho)
				andar(c, 0, 0, cw, ch, k, cclip, out, { x + col * (cwo + gx) * k, y + lin * (cho + gy) * k }, rol, no.rot)
			else
				local _, pad = udim(lista2.Padding)
				local sxs2, sxo2, sys2, syo2 = ud2(c.Size)
				local cwi, chi = (sxs2 * cw + sxo2) * escalaDe(c), (sys2 * ch + syo2) * escalaDe(c)
				local fx, fy
				if horiz then fx, fy = x + cur * k, y else fx, fy = x + (centro and (cw - cwi) / 2 or 0) * k, y + cur * k end
				andar(c, 0, 0, cw, ch, k, cclip, out, { fx, fy }, rol, no.rot)
				cur = cur + (horiz and cwi or chi) + pad
			end
		end
	else
		for _, c in ipairs(filhos) do andar(c, x, y, cw, ch, k, cclip, out, nil, rol, no.rot) end
	end
end
--- Layout de uma ScreenGui (ou SurfaceGui) numa tela W × H.
function LAYOUT(gui, W, H)
	local out = {}
	if gui.Enabled == false then return out end
	for _, c in ipairs(filhosGui(gui)) do andar(c, 0, 0, W, H, 1, nil, out, nil, nil, 0) end
	return out
end
function TELAS()
	local t = {}
	for _, g in ipairs(pg:GetChildren()) do if g.ClassName == "ScreenGui" then table.insert(t, g) end end
	table.sort(t, function(a, b) return (a.DisplayOrder or 0) < (b.DisplayOrder or 0) end)
	return t
end

-- ------------------------------------------------------------------ 1. textos vêm de Textos e cabem
local function padrao(s)
	s = s:gsub("%%%%", "\1"):gsub("%%s", "\2"):gsub("%%d", "\3")
	s = s:gsub("[%%%^%$%(%)%.%[%]%*%+%-%?]", "%%%0")
	s = s:gsub("\2", ".-"):gsub("\3", "%%-?%%d+"):gsub("\1", "%%%%")
	return "^" .. s .. "$"
end
local PERMITIDOS = {}
for _, grupo in ipairs({ Textos.T, Textos.MOTIVOS, Textos.RESULTADOS, Textos.CONQUISTAS }) do
	for _, v in pairs(grupo) do table.insert(PERMITIDOS, padrao(v)) end
end
local Fmt = require(SHARED.Formato)
local NOMES = {}
for _, c in ipairs(Cat.lista or {}) do NOMES[c.nome] = true end
for r = 1, #Config.RARIDADES do for _, c in ipairs(Cat.daRaridade[r] or {}) do NOMES[c.nome] = true end end
for _, r in ipairs(Config.RARIDADES) do NOMES[r.nome] = true NOMES[Fmt.maiusculas(r.nome)] = true end
for _, e in ipairs(Config.EVENTOS.LISTA) do NOMES[e.nome] = true end
for _, p in ipairs(Players:GetPlayers()) do NOMES[p.DisplayName] = true end
local function textoOk(s)
	if s == "" or NOMES[s] then return true end
	local semNum = s:gsub("%d+", ""):gsub("mil", ""):gsub("mi", ""):gsub("bi", ""):gsub("tri", "")
	if not semNum:find("[A-Za-z]") and not semNum:find("\195[\128-\191]") then return true end
	for _, p in ipairs(PERMITIDOS) do if s:match(p) then return true end end
	return false
end
local function largura(s, tam)
	local n = 0
	for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + ((#ch >= 4) and 1.25 or 1) end
	return n * tam * 0.6
end
local function caminho(o) local t = {} while o and o ~= pg do table.insert(t, 1, o.Name) o = o.Parent end return table.concat(t, ".") end
local ruins, estouros = {}, {}
local function conferirTextos(rotulo)
	for _, g in ipairs(TELAS()) do
		for _, no in ipairs(LAYOUT(g, 640, 360)) do
			local o = no.o
			if o.ClassName == "TextLabel" and o.Text ~= "" then
				if not textoOk(o.Text) and not ruins[o.Text] then ruins[o.Text] = true check(false, "texto fora de Textos: " .. o.Text) end
				local tam = (o.TextSize or 14) * no.acc
				local est = largura(o.Text, tam)
				local cabe
				if o.TextWrapped then cabe = math.ceil(est / math.max(1, no.w)) * tam * 1.2 <= no.h + 3 else cabe = est <= no.w + 4 end
				if not cabe and not estouros[o.Text] then
					estouros[o.Text] = true
					check(false, string.format("texto estoura (%s) '%s' %.0f > %.0f×%.0f", rotulo, o.Text, est, no.w, no.h))
				end
				CHECKS = CHECKS + 1
			end
		end
	end
end
-- ------------------------------------------------------------------ 2. caber, tocar, não sobrepor
local function dentro(no, W, H)
	local r = no.clip and inter(no.clip, { no.x, no.y, no.w, no.h }) or { no.x, no.y, no.w, no.h }
	if r[3] <= 0 or r[4] <= 0 then return true end
	return r[1] >= -1 and r[2] >= -1 and r[1] + r[3] <= W + 1 and r[2] + r[4] <= H + 1
end
local function rect(g, nome, W, H)
	for _, no in ipairs(LAYOUT(g, W, H)) do if no.o.Name == nome then return no end end
	return nil
end
local function sobrepoe(a, b) return a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1 end
local TAMANHOS = { { 640, 360 }, { 1280, 720 }, { 1920, 1080 } }
local hud = M.HUD.tela
local function conferirTela(rotulo, W, H)
	for _, g in ipairs(TELAS()) do
		for _, no in ipairs(LAYOUT(g, W, H)) do
			if no.rot == 0 and not dentro(no, W, H) then
				check(false, string.format("%s %dx%d: %s fora da tela (%.0f,%.0f %.0fx%.0f)", rotulo, W, H, caminho(no.o), no.x, no.y, no.w, no.h))
			end
			if W == 640 and no.o.ClassName == "TextButton" and no.rot == 0 and not no.rolagem then
				check(math.min(no.w, no.h) >= 44 - 0.01, string.format("%s: toque de %s %.0fx%.0f < 44", rotulo, caminho(no.o), no.w, no.h))
			end
			if W == 640 and no.o.ClassName == "TextButton" and no.rolagem and not (no.clip and no.y > no.clip[2] + no.clip[4]) then
				check(math.min(no.w, no.h) >= 44 - 0.01, string.format("%s: toque de %s %.0fx%.0f < 44", rotulo, caminho(no.o), no.w, no.h))
			end
		end
	end
	CHECKS = CHECKS + 1
end
for _, wh in ipairs(TAMANHOS) do
	local W, H = wh[1], wh[2]
	TELA(W, H)
	tique()
	conferirTela("menu", W, H)
	M.MenuPrincipal.fechar()
	tique()
	conferirTela("hud", W, H)
	-- grupos do HUD não se sobrepõem; no celular ficam fora do pulo (canto inferior direito) e do analógico
	local grupos = {}
	for _, n in ipairs({ "Dinheiro", "Evento", "Esquerda", "Direita", "Ranking" }) do
		local r = rect(hud, n, W, H)
		check(r ~= nil, "HUD tem " .. n)
		if r then table.insert(grupos, r) end
	end
	-- item 7: o banner do evento tem 2 faixas quadriculadas limpas, inteiras dentro dele (sem a mancha que vazava)
	local rEv = rect(hud, "Evento", W, H)
	local faixas = 0
	for _, no in ipairs(LAYOUT(hud, W, H)) do
		if no.o.Parent and no.o.Parent.Name == "Evento" and (no.o.Name == "BandeiraE" or no.o.Name == "BandeiraD") then
			faixas = faixas + 1
			check(rEv and no.x >= rEv.x + 2 and no.x + no.w <= rEv.x + rEv.w - 2 and no.y >= rEv.y and no.y + no.h <= rEv.y + rEv.h,
				"faixa quadriculada dentro do banner " .. no.o.Name)
			local tr = {}
			for _, c in ipairs(no.o:GetChildren()) do tr[c.BackgroundTransparency] = true end
			local n = 0 for _ in pairs(tr) do n = n + 1 end
			check(n == 2 and #no.o:GetChildren() == 8, "faixa quadriculada uniforme 2×4 " .. no.o.Name)
		end
	end
	check(faixas == 2, "banner do evento: 2 faixas quadriculadas")
	check(rEv and rEv.o:FindFirstChild("Bandeira") == nil, "sem a mancha quadriculada antiga")
	for i = 1, #grupos do
		for j = i + 1, #grupos do
			check(not sobrepoe(grupos[i], grupos[j]), string.format("HUD %dx%d: %s sobrepõe %s", W, H, grupos[i].o.Name, grupos[j].o.Name))
		end
		if W == 640 then
			local g = grupos[i]
			check(not sobrepoe(g, { x = W - 170, y = H - 150, w = 170, h = 150 }), "HUD fora do botão de pulo: " .. g.o.Name)
			check(not sobrepoe(g, { x = 0, y = H - 120, w = 200, h = 120 }), "HUD fora do analógico: " .. g.o.Name)
		end
	end
	for nome in pairs(ctx.paineis) do
		ctx.abrir(nome)
		tique()
		conferirTela("painel " .. nome, W, H)
		local p = rect(ctx.telaPaineis, "Painel_" .. nome, W, H)
		local din = rect(hud, "Dinheiro", W, H)
		check(p and din and p.y - 16 * p.acc >= din.y + din.h - 1, string.format("painel %s %dx%d não cobre o dinheiro", nome, W, H))
		check(rect(hud, "Direita", W, H) == nil and rect(hud, "Esquerda", W, H) == nil, "HUD lateral some com painel aberto")
		if W == 640 then conferirTextos("painel " .. nome) end
	end
	ctx.fechar()
	M.MenuPrincipal.abrir()
	if W == 640 then conferirTextos("menu") end
end
TELA(640, 360)
tique()

-- ------------------------------------------------------------------ 3. roubo: barra, alerta, seta, golpe, resultados
M.MenuPrincipal.fechar()
FIRE(pasta.RouboProgresso.OnClientEvent, { fase = "segurando", uid = "x", carroId = "cometa_azul", t = 999, total = 4 })
tique()
local barra = rect(M.RouboUI and pg.RoubeRoubo, "BarraRoubo", 640, 360)
check(barra ~= nil, "barra do ladrão aparece ao segurar")
FIRE(pasta.RouboAlerta.OnClientEvent, { ladraoId = 11, ladraoNome = "TurboMax", uid = "uid2", carroId = "cometa_azul", garagem = 1 })
tique()
local alerta = rect(pg.RoubeAvisos, "AlertaRoubo", 640, 360)
check(alerta ~= nil, "alerta vermelho da vítima aparece")
check(rect(pg.RoubeRoubo, "Seta", 640, 360) ~= nil, "seta para a garagem aparece")
if alerta and barra then
	for _, n in ipairs({ "Esquerda", "Direita", "Dinheiro", "Evento" }) do
		local r = rect(hud, n, 640, 360)
		check(r and not sobrepoe(alerta, r) and not sobrepoe(barra, r), "roubo não cobre o HUD: " .. n)
	end
end
conferirTextos("roubo")
if FOTO then FOTO("roubo") end
FIRE(pasta.RouboProgresso.OnClientEvent, { fase = "carregando", uid = "x", carroId = "cometa_azul", t = 1000, total = 4, prazoAte = 1045 })
tique()
check(pg.RoubeRoubo.Raiz.BarraRoubo.Titulo.Text == Textos.f("roubo_leve"), "barra vira contagem do prazo ao carregar")
for res in pairs(Textos.RESULTADOS) do
	FIRE(pasta.RouboProgresso.OnClientEvent, { fase = "fim", uid = "x", carroId = "cometa_azul", resultado = res })
end
check(pg.RoubeRoubo.Raiz.BarraRoubo.Visible == false, "barra some no fim")
MOCK_TIME = 1100
tique()
check(pg.RoubeAvisos.Raiz.Coluna.AlertaRoubo.Visible == false, "alerta some depois do prazo")
MOCK_TIME = 1000

-- todo motivo do servidor e todo resultado de roubo têm mensagem
local MOT = { "conta_nova", "escudo", "fora_da_garagem", "garagem_cheia", "invalido", "ja_carregando", "longe", "mesma_vitima", "novato",
	"portao_trancado", "propria_garagem", "protegido", "recarga", "sem_dinheiro", "sem_portao", "vendido", "maximo" }
for _, m in pairs(Roubo.MOTIVOS) do table.insert(MOT, m) end
for _, m in ipairs(MOT) do check(Textos.MOTIVOS[m] ~= nil, "MOTIVO com mensagem: " .. m) end
for _, r in ipairs({ "ok", "golpe", "morreu", "saiu", "prazo", "area", "invalido", "solto", "longe", "garagem_cheia" }) do
	check(Textos.RESULTADOS[r] ~= nil, "resultado de roubo com mensagem: " .. r)
end
for _, k in ipairs({ "compra_ok", "nivel", "offline", "portao_trancado", "carro_voltou", "roubo_ok" }) do check(Textos.T[k] ~= nil, "aviso do servidor: " .. k) end
for _, c in ipairs(Config.CONQUISTAS) do check(Textos.CONQUISTAS[c] ~= nil, "conquista com nome: " .. c) end

-- avisos viram toasts com o texto certo
FIRE(pasta.Aviso.OnClientEvent, { chave = "sem_dinheiro", args = {}, tipo = "erro" })
FIRE(pasta.Aviso.OnClientEvent, { chave = "compra_ok", args = { "Cometa Azul" }, tipo = "sucesso" })
FIRE(pasta.Coleta.OnClientEvent, { valor = 820, garagem = 1 })
local achou = {}
for _, t in ipairs(pg.RoubeAvisos.Raiz.Coluna:GetChildren()) do if t.Name == "Toast" then achou[t.Texto.Text] = true end end
check(achou[Textos.MOTIVOS.sem_dinheiro] and achou[Textos.f("compra_ok", "Cometa Azul")], "Aviso mostra a frase de Textos")
check(#pg.RoubeAvisos.Raiz.Coluna:GetChildren() <= 3 + 2, "no máximo 3 toasts")
conferirTextos("avisos")

-- ------------------------------------------------------------------ 4. cada botão faz algo (remoto, painel ou ajuste)
ctx.dados.dinheiro = 1e12
ctx.mudou("estado")
ctx.prefs.graficos, ctx.prefs.musica, ctx.prefs.sons, ctx.prefs.escala = "medio", 0.5, 0.5, 1
local alvoFalso = Players:GetPlayers()[2]
M.RouboUI.fixo = true
M.RouboUI.alvo(alvoFalso)
local function assinatura()
	local t = { #CHAMADAS, tostring(ctx.painel), tostring(ctx.menuAberto), ctx.prefs.graficos, ctx.prefs.musica, ctx.prefs.sons, ctx.prefs.escala }
	for _, o in ipairs(pg:GetDescendants()) do
		if o.ClassName == "TextLabel" then table.insert(t, o.Text) end
		if o.ClassName == "Frame" or o.ClassName == "TextButton" then table.insert(t, tostring(o.Visible)) end
		if o.ClassName == "ScreenGui" then table.insert(t, tostring(o.Enabled)) end
	end
	return table.concat(t, "|")
end
local function painelDe(b)
	local o = b
	while o and o ~= pg do
		local n = o.Name:match("^Painel_(.+)$")
		if n then return n end
		o = o.Parent
	end
	return nil
end
local botoes = {}
for _, o in ipairs(pg:GetDescendants()) do if o.ClassName == "TextButton" then table.insert(botoes, o) end end
check(#botoes >= 30, "botões encontrados: " .. #botoes)
local semFuncao = 0
for _, b in ipairs(botoes) do
	local pn = painelDe(b)
	if pn then ctx.abrir(pn) else ctx.fechar() end
	if b:IsDescendantOf(pg.RoubeMenu) then M.MenuPrincipal.abrir() else M.MenuPrincipal.fechar() end
	local aba = b.Name:match("^Aba_(%d)$")
	if aba then FIRE(b.Parent["Aba_" .. (tonumber(aba) % 3 + 1)].Activated) end
	local antes = assinatura()
	FIRE(b.Activated)
	if assinatura() == antes then
		semFuncao = semFuncao + 1
		check(false, "botão sem efeito: " .. caminho(b))
	end
end
check(semFuncao == 0, "todos os botões fazem algo")
local usados = {}
for _, c in ipairs(CHAMADAS) do usados[c[1]] = true end
for _, n in ipairs({ "Comprar", "ComprarConcessionaria", "ComprarUpgrade", "TrancarPortao", "Coletar", "MudarPref", "Golpear", "PedirEstado" }) do
	check(usados[n], "a interface usa o remoto " .. n)
end
for _, c in ipairs(CHAMADAS) do check(Remotes.validar(c[1], table.unpack(c, 2)), "chamada válida pelo contrato: " .. c[1]) end

-- compra recusada mostra o motivo; upgrade de decoração manda o item
RESPOSTAS.ComprarConcessionaria = function() return false, "vendido" end
ctx.abrir("Loja")
local item = ctx.telaPaineis.Painel_Loja.Corpo.Lista:FindFirstChild("Item_tucano")
FIRE(item.Comprar.Activated)
local viu = false
for _, t in ipairs(pg.RoubeAvisos.Raiz.Coluna:GetChildren()) do if t.Name == "Toast" and t.Texto.Text == Textos.MOTIVOS.vendido then viu = true end end
check(viu, "recusa da compra vira toast amigável")
ctx.abrir("Melhorias")
FIRE(ctx.telaPaineis.Painel_Melhorias.Corpo.Lista.Upg_decoracao.Comprar.Activated)
local ult = CHAMADAS[#CHAMADAS]
check(ult[1] == "ComprarUpgrade" and ult[2] == "decoracao" and ult[3] == "placa_neon", "decoração manda o próximo item")
-- a área secreta bloqueada não compra
local sec = ctx.telaPaineis.Painel_Loja.Corpo.Lista:FindFirstChild("Item_" .. Cat.daRaridade[7][1].id)
ctx.abrir("Loja")
sec = ctx.telaPaineis.Painel_Loja.Corpo.Lista:FindFirstChild("Item_" .. Cat.daRaridade[7][1].id)
local n0 = #CHAMADAS
FIRE(sec.Comprar.Activated)
check(#CHAMADAS == n0 and sec.Comprar:GetAttribute("Desabilitado"), "carro da área secreta bloqueado sem SecretaLiberada")
-- placar da avenida: SurfaceGui do cliente numa pasta própria, top 5
check(workspace:FindFirstChild("PlacarCliente") and workspace.PlacarCliente:FindFirstChild("Placar"), "placar criado numa pasta do cliente")
check(#M.Ranking.surface.Quadro.Linhas:GetChildren() == 5, "placar mostra o top 5")
-- etiqueta da esteira: esconde a do servidor e some com a venda
check(unidades.Unidade1.PrimaryPart.Etiqueta.Enabled == false and pg.RoubeEtiquetas:FindFirstChild("Etiqueta_1"), "etiqueta do cliente substitui a do servidor")
FIRE(pasta.Venda.OnClientEvent, { unidadeId = 1 })
check(pg.RoubeEtiquetas:FindFirstChild("Etiqueta_1") == nil, "etiqueta some na venda")
-- nenhum id de asset quebrado: a interface não usa imagens
for _, o in ipairs(pg:GetDescendants()) do check(o.ClassName ~= "ImageLabel" and o.ClassName ~= "ImageButton", "sem imagem com id: " .. caminho(o)) end
CTX_PASTA = pasta
-- item 3 (acabamento): chegada animada no cliente; termina no CFrame exato do servidor com explosão na cor da raridade
do
	local Ch = M.Chegada
	local Config = require(SHARED.Config)
	local final = CFrame.new(-110, 0.5, -179) * CFrame.Angles(0, math.rad(90), 0)
	local portao = Vector3.new(-58, 0.5, -165)
	local pts = Ch.trajeto(Vector3.new(-8, 1.3, -40), portao, final)
	check(#pts == 3 and pts[#pts] == final, "trajeto: origem, portão, vaga (último = CFrame do servidor)")
	check(near((pts[1].Position - Vector3.new(portao.X, 0.5, portao.Z)).Magnitude, Ch.AJUSTES.DIST_MAX, 0.01), "trajeto: esteira longe vira rolagem curta")
	check(#Ch.trajeto(portao, portao, final) == 2, "trajeto do portão: portão e vaga")
	local car = Instance.new("Model")
	local corpo = Instance.new("Part")
	corpo.CFrame = final
	corpo.Parent = car
	car.PrimaryPart = corpo
	car:SetAttribute("Raridade", 5)
	car:SetAttribute("ChegadaEm", ctx.agora())
	car:SetAttribute("ChegadaDe", Vector3.new(-8, 1.3, -40))
	car:SetAttribute("ChegadaPortao", portao)
	car.Parent = workspace
	check(Ch.observar(car) == true and Ch.ativos() == 1, "carro novo anima")
	check((car:GetPivot().Position - final.Position).Magnitude > 10, "começa fora da vaga")
	Ch.passo(Ch.AJUSTES.TEMPO / 2)
	local meio = car:GetPivot().Position
	check((meio - final.Position).Magnitude > 0.5 and (meio - pts[1].Position).Magnitude > 0.5, "no meio do caminho")
	Ch.passo(Ch.AJUSTES.TEMPO)
	check(Ch.ativos() == 0 and (car:GetPivot().Position - final.Position).Magnitude < 1e-6, "termina exatamente na vaga")
	local fx = workspace:FindFirstChild("FxChegada")
	check(fx ~= nil and fx:FindFirstChild("Faiscas") and fx:FindFirstChild("Confete"), "explosão de faísca e confete")
	check(fx and fx.Faiscas.LightEmission == 1 and fx.Transparency == 1 and fx.CanCollide == false, "explosão invisível e sem colisão")
	if fx then fx:Destroy() end
	local velho = Instance.new("Model")
	velho:SetAttribute("ChegadaEm", ctx.agora() - 60)
	velho:SetAttribute("ChegadaDe", portao) velho:SetAttribute("ChegadaPortao", portao)
	check(Ch.observar(velho) == false, "carro antigo (streaming/entrou depois) não anima")
	check(Ch.observar(Instance.new("Model")) == false, "sem atributos não anima")
	check(Config.RARIDADES[5].cor ~= nil, "cor da raridade existe")
	car:Destroy()
end
-- item 1 (acabamento): porta de cofre abre no cliente com SecretaLiberada e fecha sem
do
	local PS = M.PortaSecreta
	local mp = require(MODS.MapBuilder).build(workspace)
	local area = mp.model:FindFirstChild("AreaSecreta", true)
	check(PS.ligar(area) == true, "porta ligada")
	local porta = area.PortaSecreta
	local base = porta.CFrame
	local det
	for _, d in ipairs(area:GetChildren()) do if d:GetAttribute("PortaDetalhe") then det = d break end end
	local rel = base:ToObjectSpace(det.CFrame)
	PS.abrir(true)
	PS.passo((PS.AJUSTES.GIRO + PS.AJUSTES.DESLIZE) / 2)
	check(PS.fracao() > 0 and PS.fracao() < 1, "abrindo")
	PS.passo(10)
	check(PS.fracao() == 1 and porta.CanCollide == false, "aberta e sem colisão (local)")
	check(near((porta.Position - base.Position).Magnitude, PS.AJUSTES.DESLOCA, 0.01), "deslizou para o lado")
	check(near((det.Position - (porta.CFrame * rel).Position).Magnitude, 0, 1e-4), "detalhes andam com o disco")
	PS.abrir(false)
	PS.passo(10)
	check(PS.fracao() == 0 and porta.CanCollide == true and near((porta.Position - base.Position).Magnitude, 0, 1e-4), "fecha de volta")
	local p0 = PS.pose(base, 0)
	check(p0 == base or near((p0.Position - base.Position).Magnitude, 0, 1e-6), "pose 0 = fechada")
	mp.model:Destroy()
end
-- sons (item 6 do acabamento): todos com id de asset, sem reserva rbxasset, música em loop no SoundService
local Ids = require(SHARED.Ids)
for _, k in ipairs({ "compra", "moedas", "sirene", "roubo_ok", "upgrade", "clique", "evento", "musica" }) do
	check(type(Ids.sons[k]) == "number" and Ids.sons[k] > 1e6, "som com id: " .. k)
end
local ssv = game:GetService("SoundService")
local fundo = ssv:FindFirstChild("Musica") and ssv.Musica:FindFirstChild("Fundo")
check(fundo ~= nil and fundo.Looped == true and fundo.SoundId == "rbxassetid://" .. Ids.sons.musica, "música de fundo em loop")
ctx.som("sirene")
local sir = ssv:FindFirstChild("UI_sirene")
check(sir ~= nil and sir.SoundId == "rbxassetid://" .. Ids.sons.sirene, "sirene usa o id (sem rbxasset)")
for _, o in ipairs(ssv:GetDescendants()) do
	if o.ClassName == "Sound" then check(not tostring(o.SoundId):find("rbxasset://", 1, true), "sem som rbxasset: " .. o.Name) end
end
-- G4b (Story: ROUBE-V2-G3): barracas da praça (abrir pelo servidor, confirmar venda/fusão, revelação, fechar ao se
-- afastar) e álbum (botão no HUD, abas, aviso de raridade completa). Os testes genéricos acima já conferem os 8 painéis.
do
	local BU, Col = M.BarracasUI, M.Colecao
	local PP = ctx.telaPaineis
	local hrpEu = eu.Character.HumanoidRootPart
	local function toast(txt)
		for _, t in ipairs(pg.RoubeAvisos.Raiz.Coluna:GetChildren()) do if t.Name == "Toast" and t.Texto.Text == txt then return true end end
		return false
	end
	ctx.fechar()
	M.MenuPrincipal.abrir()
	local loja = { rastros = { fumaca = true }, rastroAtivo = "fumaca", pinturas = { cerca = "azul" }, boosts = { velocidade = 1090 }, lanche = "acai",
		lancheAte = 1030, precos = { velocidade = 500, ima = 400, renda2x = 1500 }, passes = {}, renda = 10 }
	FIRE(pasta.BarracaAbrir.OnClientEvent, { id = "vender", pos = Vector3.new(0, 0.2, 0), loja = loja })
	check(ctx.painel == "Barraca_vender" and not ctx.menuAberto, "BarracaAbrir abre o painel da barraca (e fecha o menu)")
	local card = PP.Painel_Barraca_vender.Corpo.Lista:FindFirstChild("Carro_1")
	local n0 = #CHAMADAS
	FIRE(card.Vender.Activated)
	local conf = PP.Painel_Barraca_vender:FindFirstChild("Confirmar")
	check(conf ~= nil and #CHAMADAS == n0, "vender pede confirmação antes de chamar o servidor")
	FIRE(conf.Caixa.Nao.Activated)
	check(PP.Painel_Barraca_vender:FindFirstChild("Confirmar") == nil and #CHAMADAS == n0, "NÃO cancela sem chamar")
	FIRE(card.Vender.Activated)
	FIRE(PP.Painel_Barraca_vender.Confirmar.Caixa.Sim.Activated)
	local ult = CHAMADAS[#CHAMADAS]
	check(ult[1] == "Barraca" and ult[2] == "vender" and ctx.dados.carros[ult[3]] ~= nil, "SIM vende o carro escolhido (uid)")
	hrpEu.CFrame = CFrame.new(Config.LOJA.RAIO_SAIR + 5, 3, 0)
	tique(2)
	check(ctx.painel == nil, "afastar do tapete fecha a barraca")
	hrpEu.CFrame = CFrame.new(0, 3, 0)
	-- fusão: AUTO, confirmação, remoto com 3 uids, revelação
	local guardados = ctx.dados.carros
	ctx.dados.carros = { f1 = { id = "bolinha", vaga = 1 }, f2 = { id = "tijolinho", vaga = 2 }, f3 = { id = "caixote", vaga = 3 }, f4 = { id = "tucano", vaga = 4 } }
	ctx.dados.dinheiro = 5000
	FIRE(pasta.BarracaAbrir.OnClientEvent, { id = "fusao", pos = Vector3.new(0, 0.2, 0), loja = loja })
	local PF = PP.Painel_Barraca_fusao
	local esq = PF.Corpo.Esquerda
	FIRE(esq.Fundir.Activated)
	check(toast(Textos.MOTIVOS.escolha_tres), "FUNDIR sem 3 carros explica")
	FIRE(esq.Auto.Activated)
	check(#BU.selecaoFusao == 3 and esq.Fundir.Texto.Text == Textos.f("lj_fundir", require(SHARED.Formato).dinheiro(900)), "AUTO escolhe 3 Comuns (taxa 900)")
	check(esq.Info.Text == Textos.f("lj_resultado", "Incomum"), "mostra a raridade que sai")
	RESPOSTAS.Fusao = function() return true, { uid = "novo", carroId = "tucano", raridade = 2 } end
	n0 = #CHAMADAS
	FIRE(esq.Fundir.Activated)
	check(#CHAMADAS == n0 and PF:FindFirstChild("Confirmar"), "fusão pede confirmação")
	FIRE(PF.Confirmar.Caixa.Sim.Activated)
	ult = CHAMADAS[#CHAMADAS]
	check(ult[1] == "Fusao" and #ult == 4 and Remotes.validar("Fusao", ult[2], ult[3], ult[4]), "Fusao com 3 uids válidos")
	check(PF:FindFirstChild("Revelacao") and PF.Revelacao.Nome.Text == Textos.f("lj_fusao_ok", "Tucano"), "revelação mostra o carro novo")
	check(#BU.selecaoFusao == 0, "seleção limpa depois da fusão")
	if not FIM_FOTOS then PF.Revelacao:Destroy() end
	local lista = PF.Corpo.Lista
	local tuc, bol
	for _, b in ipairs(lista:GetChildren()) do
		if b:FindFirstChild("Nome") and b.Nome.Text == "Tucano" then tuc = b end
		if b:FindFirstChild("Nome") and b.Nome.Text == "Bolinha" then bol = b end
	end
	FIRE(tuc.Activated)
	FIRE(bol.Activated)
	check(#BU.selecaoFusao == 1 and toast(Textos.MOTIVOS.raridade_diferente), "misturar raridades é recusado no cliente")
	table.clear(BU.selecaoFusao)
	ctx.dados.carros = guardados
	-- álbum: botão no HUD, abas, aviso de raridade completa
	ctx.fechar()
	tique()
	check(Col.botao and Col.botao.Visible, "botão do álbum no HUD")
	FIRE(Col.botao.Activated)
	check(ctx.painel == "Colecao", "botão abre o álbum")
	check(CHAMADAS[#CHAMADAS][1] == "Colecao", "álbum pede o remoto Colecao")
	for _, c in ipairs(Cat.daRaridade[1]) do Col.album.modelos[c.id] = true end
	FIRE(pasta.ColecaoNova.OnClientEvent, { carroId = Cat.daRaridade[1][1].id, raridadeCompleta = 1, bonus = 0.05 })
	local G = PP.Painel_Colecao.Corpo
	check(toast(Textos.f("col_rar_completa", "Comum")) and G.Aba_1.Texto.Text == "✔", "raridade completa: aviso e ✔ na aba")
	check(G.Bonus.Text == Textos.f("col_bonus", 5, 40), "bônus do álbum: +5% (máx. 40%)")
	FIRE(G.Aba_7.Activated)
	local oculto = G.Grade:FindFirstChild("Carro_" .. Cat.daRaridade[7][2].id)
	check(oculto and oculto.Nome.Text == Textos.f("col_oculto"), "carro fora do álbum fica em silhueta (???)")
	ctx.fechar()
	tique()
end
if FIM_FOTOS then FIM_FOTOS() end
FIM()

-- WILD-MARKETING: tela de carregamento (ReplicatedFirst/TelaCarregamento + Carregamento.client) no mock: capa em tela
-- cheia (Crop) no celular (640 x 360) e no PC (1280 x 720), nada se sobrepõe nem sai da tela, JOGAR só quando pronto
-- (servidor + personagem + pré-carga), fecha sozinha em 25 s, fade, capa de reserva. Fotos: tests/gui_render.js
-- (SHOTS=tests/test_carregamento.lua) -> production/qa/evidence/wild-carregamento-{celular,pc}.png.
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
	local sg = rawget(cam, "_p")["_pc_ViewportSize"]
	if sg then FIRE(sg) end
end
TELA(640, 360)
local RF = game:GetService("ReplicatedFirst")
local L = "tests/_lua/ReplicatedFirst/"
local Tela = require(MODULE(RF, "TelaCarregamento", L .. "TelaCarregamento.lua"))
local Ids = require(MODULE(RF, "IdsCarregamento", L .. "IdsCarregamento.lua"))
local A = Tela.AJUSTES

local capas, lista = Tela.imagensDe(Ids)
check(capas[1] == "rbxassetid://124584692262924" and capas[2] == "rbxassetid://132167318015544", "capas 1 e 2 na ordem")
local temCapa2 = false
for _, u in ipairs(lista) do if u == capas[2] then temCapa2 = true end end
check(#lista >= 2 and lista[1] ~= nil and not temCapa2, "pré-carga: capa 1 e as texturas, sem a capa de reserva")
check(near(A.BASE + A.PESO_SERVIDOR + A.PESO_PERSONAGEM + A.PESO_ASSETS, 1), "pesos do progresso somam 1")
check(Tela.dicaEm(0, 1) == 1 and Tela.dicaEm(A.DICA_INTERVALO, 1) == 2 and Tela.dicaEm(A.DICA_INTERVALO * #Tela.TEXTOS.DICAS, 1) == 1, "dicas giram")

local function visivel(o)
	while o and o ~= PG do
		if o.Visible == false or (o.ClassName == "ScreenGui" and o.Enabled == false) then return false end
		o = o.Parent
	end
	return true
end
local function caixaDe(o, W, H)
	for _, g in ipairs(TELAS()) do for _, no in ipairs(LAYOUT(g, W, H)) do if no.o == o then return no end end end
end
local function sobrepoe(a, b) return a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1 end
local function conferir(t, rotulo)
	for _, tam in ipairs({ { 640, 360 }, { 1280, 720 }, { 780, 360 } }) do
		local W, H = tam[1], tam[2]
		TELA(W, H)
		local c = caixaDe(t.capa, W, H)
		check(c and c.x == 0 and c.y == 0 and near(c.w, W) and near(c.h, H) and t.capa.ScaleType == "ScaleType.Crop",
			rotulo .. ": capa cobre a tela " .. W .. "x" .. H .. " (Crop)")
		local nos = {}
		for _, o in ipairs({ t.botao, t.status, t.porcento, t.barra.Parent, t.dica }) do
			if visivel(o) then table.insert(nos, { o.Name, caixaDe(o, W, H), o }) end
		end
		for i = 1, #nos do
			local a = nos[i][2]
			if a.x < 0 or a.y < 0 or a.x + a.w > W + 0.5 or a.y + a.h > H + 0.5 then check(false, rotulo .. ": " .. nos[i][1] .. " fora da tela " .. W) end
			for j = i + 1, #nos do
				if sobrepoe(a, nos[j][2]) then check(false, rotulo .. ": " .. nos[i][1] .. " sobre " .. nos[j][1] .. " em " .. W) end
			end
			local o = nos[i][3]
			if o.ClassName == "TextButton" and H == 360 and (a.w < 44 or a.h < 44) then check(false, rotulo .. ": JOGAR pequeno para toque") end
			if o.ClassName ~= "Frame" and o.Text ~= "" then
				local n = 0
				for _ in o.Text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end
				local linhas = o.TextWrapped and math.max(1, math.floor(a.h / (o.TextSize * 1.12 * a.acc))) or 1
				if n * o.TextSize * 0.56 * a.acc > a.w * linhas + 2 then check(false, rotulo .. ": texto não cabe " .. o.Name .. " '" .. o.Text .. "'") end
			end
		end
	end
	TELA(640, 360)
	check(true, rotulo .. " conferido")
end

-- 1. carregando -> pronto -> JOGAR
local t = Tela.criar(PG, cam, { capas = capas })
check(t.gui.Parent == PG and t.gui.IgnoreGuiInset == true and t.capa.Image == capas[1], "ScreenGui em tela cheia com a capa 1")
check(t.status.Text == Tela.TEXTOS.CARREGANDO and not t.botao.Visible, "começa carregando, sem JOGAR")
FIRE(t.botao.Activated)
check(t.estado == "carregando", "JOGAR antes de pronto não faz nada")
t:atualizar({ servidor = true, personagem = false, assets = 0.5 }, 1)
check(t.estado == "carregando" and not t.botao.Visible and t.barra.Size.X.Scale > 0.3, "servidor sem personagem: ainda sem JOGAR")
t:atualizar({ servidor = false, personagem = true, assets = 1 }, 1)
check(not t.botao.Visible, "sem o ServidorPronto: sem JOGAR")
t:atualizar({ servidor = true, personagem = true, assets = 0.9 }, 1)
check(not t.botao.Visible, "pré-carga incompleta: sem JOGAR")
local d1 = t.dica.Text
conferir(t, "carregando")
FOTO("-progresso")
local avisouPronto = 0
t.on.pronto = function() avisouPronto = avisouPronto + 1 end
t:atualizar({ servidor = true, personagem = true, assets = 1 }, 2)
check(t.estado == "pronto" and t.botao.Visible and t.status.Text == Tela.TEXTOS.PRONTO and avisouPronto == 1, "pronto: JOGAR aparece")
for _ = 1, 20 do t:atualizar({ servidor = true, personagem = true, assets = 1 }, 0.1) end
check(t.barra.Size.X.Scale == 1 and t.porcento.Text == "100%", "barra cheia")
check(t.dica.Text ~= d1 and t.dica.Text:find("Dica: ", 1, true) == 1, "a dica trocou")
conferir(t, "pronto")
FOTO("")
local fechou = {}
t.on.fechado = function(m) table.insert(fechou, m) end
FIRE(t.botao.Activated)
check(t.estado == "fechando" and t.motivo == "jogar", "JOGAR começa o fade")
t:atualizar(nil, A.FADE / 2)
check(t.capa.ImageTransparency > 0.3 and t.capa.ImageTransparency < 0.7 and t.gui.Parent == PG, "meio do fade")
t:atualizar(nil, A.FADE)
check(t.estado == "fechado" and t.gui.Parent == nil and #fechou == 1 and fechou[1] == "jogar", "fade termina e destrói a tela")
check(not t:jogar() and #fechou == 1, "depois de fechada, nada")

-- 2. segurança: fecha sozinha aos 25 s mesmo sem estar pronta
local t2 = Tela.criar(PG, cam, { capas = capas })
local m2
t2.on.fechado = function(m) m2 = m end
for _ = 1, 249 do t2:atualizar({ servidor = false, personagem = false, assets = 0 }, 0.1) end
check(t2.estado == "carregando", "24,9 s: ainda aberta")
t2:atualizar({ servidor = false, personagem = false, assets = 0 }, 0.11)
check(t2.estado == "fechando" and t2.motivo == "auto", "25 s: fecha sozinha")
for _ = 1, 10 do t2:atualizar(nil, 0.1) end
check(t2.gui.Parent == nil and m2 == "auto", "auto-fechamento destrói a tela")

-- 3. reduzir movimento: some na hora; capa de reserva
local t3 = Tela.criar(PG, cam, { capas = capas, reduzirMovimento = true })
check(t3:imagemFalhou() == capas[2] and t3.capa.Image == capas[2], "capa 1 falhou: capa 2")
check(t3:imagemFalhou() == "" and t3.capa.BackgroundTransparency == 0, "sem capa: fica o fundo com o degradê")
t3:atualizar({ servidor = true, personagem = true, assets = 1 }, 0.1)
t3:jogar()
check(t3.estado == "fechado" and t3.gui.Parent == nil, "reduzir movimento: fecha sem fade")

-- 4. o LocalScript do ReplicatedFirst com o mock (pré-carga, ServidorPronto, personagem, Enter)
local removeu, preload, atrasos = false, {}, {}
rawset(RF, "RemoveDefaultLoadingScreen", nil)
rawget(RF, "_p").RemoveDefaultLoadingScreen = function() removeu = true end
local CP = game:GetService("ContentProvider")
rawget(CP, "_p").PreloadAsync = function(_, ids, cb) -- "rende" como no Roblox até o teste soltar
	table.insert(preload, { ids, cb })
	coroutine.yield()
	for _, id in ipairs(ids) do cb(id, Enum.AssetFetchStatus.Success) end
end
rawget(game:GetService("Players"), "_p").LocalPlayer = eu
rawget(workspace, "_p").CurrentCamera = cam
local spawnOrig, delayOrig = task.spawn, task.delay
local rotinas = {}
task.spawn = function(f, ...) local co = coroutine.create(f) table.insert(rotinas, co) coroutine.resume(co, ...) end
task.delay = function(s, f) table.insert(atrasos, { s, f }) end
local scr = Instance.new("LocalScript")
scr.Parent = RF
RUNSCRIPT(L .. "Carregamento.lua", scr)
task.spawn, task.delay = spawnOrig, delayOrig
local gui = PG:FindFirstChild("Carregamento")
check(gui ~= nil and removeu, "script: tela criada e a padrão removida")
check(#preload == 1 and preload[1][1][1] == capas[1] and #atrasos == 1 and atrasos[1][1] == A.PRECARGA_MAX, "script: pré-carga da capa primeiro, com tempo máximo")
local RS2 = game:GetService("RunService")
local jogar = gui:FindFirstChild("Jogar", true)
FIRE(RS2.RenderStepped, 0.1)
check(not jogar.Visible, "script: sem servidor nem personagem, sem JOGAR")
workspace:SetAttribute("ServidorPronto", true)
local ch = Instance.new("Model")
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.Parent = ch
eu.Character = ch
FIRE(RS2.RenderStepped, 0.1)
check(not jogar.Visible, "script: pré-carga ainda rodando, sem JOGAR")
check(coroutine.resume(rotinas[1]) and coroutine.status(rotinas[1]) == "dead", "script: pré-carga termina")
FIRE(RS2.RenderStepped, 0.1)
check(jogar.Visible and gui.Capa.Image == capas[1], "script: pré-carga completa -> JOGAR (capa 1 ficou)")
FIRE(game:GetService("UserInputService").InputBegan, { KeyCode = Enum.KeyCode.Return })
for _ = 1, 10 do FIRE(RS2.RenderStepped, 0.1) end
check(gui.Parent == nil, "script: Enter joga e a tela some")
FOTOS_IMPRIMIR()
FIM()

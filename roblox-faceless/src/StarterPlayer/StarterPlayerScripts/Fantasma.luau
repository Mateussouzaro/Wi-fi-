-- Fantasma: o susto que um admin manda (Story: FACELESS-ADMIN). A luz estoura e a tela fica preta; no breu, um pescoço estala. A luz volta e ele está
-- parado na sua frente, de rosto liso; então pula e o rosto se rasga na sua cara. É tudo deste aparelho: a câmera vai para uma caixa preta longe do
-- hotel (Config.FANTASMA.VAZIO) onde só cabem ela e uma cópia do corpo dele, por isso é igual no saguão, no corredor ou dentro de um armário. Na
-- partida nada muda. Com "reduzir sustos" só a luz se apaga.
local Fa = {}
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Rig = require(Shared:WaitForChild("RigMonstro"))
local Anim = require(Shared:WaitForChild("AnimMonstro"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Camera = require(script.Parent:WaitForChild("CameraControle"))
local CorpoDele = require(script.Parent:WaitForChild("CorpoDele"))
local Entrada = require(script.Parent:WaitForChild("Entrada"))
local Eventos = require(script.Parent:WaitForChild("Eventos"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Som = require(script.Parent:WaitForChild("Som"))
local T, CM = Config.FANTASMA, Config.CORPO_MONSTRO
local suave = Anim.suave
local V3 = Vector3.new

local corpo = nil -- a cópia do corpo dele (CorpoDele.vestir)
local preto = nil -- a tela por cima de tudo
local no = nil -- o susto no ar: { ini, com (tem corpo), fim, preto(s), marcas, ... }
local proxVestir = 0

------------------------------------------------------------------------------------------------------------------- a caixa preta
local function caixa(meio)
	local pasta = Instance.new("Model")
	pasta.Name = "Vazio"
	local n = T.CAIXA
	for _, d in ipairs({ { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }) do
		local p = Instance.new("Part")
		p.Name, p.Size = "Breu", V3(d[1] ~= 0 and 1 or n, d[2] ~= 0 and 1 or n, d[3] ~= 0 and 1 or n)
		p.Color, p.Material = Color3.new(0, 0, 0), Enum.Material.Neon -- preto que nenhuma luz clareia
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.CFrame = CFrame.new(meio + V3(d[1], d[2], d[3]) * (n / 2))
		p.Parent = pasta
	end
	local lampada, luz = Instance.new("Part"), Instance.new("PointLight")
	lampada.Name, lampada.Size, lampada.Transparency = "LuzDoFantasma", V3(0.1, 0.1, 0.1), 1
	lampada.Anchored, lampada.CanCollide, lampada.CanTouch, lampada.CanQuery, lampada.CastShadow = true, false, false, false, false
	lampada.CFrame = CFrame.new(meio)
	luz.Range, luz.Brightness, luz.Color, luz.Shadows = T.LUZ.ALCANCE, T.LUZ.BRILHO[1], Color3.fromRGB(T.LUZ.COR[1], T.LUZ.COR[2], T.LUZ.COR[3]), false
	luz.Parent = lampada
	lampada.Parent = pasta
	pasta.Parent = workspace.CurrentCamera
	return pasta, lampada, luz
end

--- um quadro da câmera lá dentro: põe o corpo, a luz e devolve a câmera; nil = acabou
local function cena()
	if not no or not no.com then return nil end
	local s = os.clock() - no.ini
	local M = no.marcas
	if s >= M.corta then return nil end
	local dt = math.clamp(s - no.antes, 0, 0.1)
	no.antes = s
	local pula = s >= M.bote
	Anim.alvo(no.alvo, Rig.poses, { estado = pula and "CHASE" or "IDLE", acao = pula and "pegar" or "encarar", vel = 0, agachar = 0, fase = 0, t = s, tique = no.tique * (pula and 0 or suave((s - M.inclina) / 0.1)) }, CM)
	Anim.seguir(no.pose, no.alvo, pula and CM.SEGUE_RAPIDO * T.DEPRESSA or CM.SEGUE, dt)
	Anim.florir(no.flor, pula and 1 or 0, dt * T.DEPRESSA, CM)
	Anim.rosto(no.pose, Rig.poses.rosto_aberto, no.flor, s, CM)
	if corpo.carne then corpo.carne.Transparency = no.flor.maior > 0 and 0 or 1 end
	-- a câmera fica parada e é ele que vem: o corpo gira para o rosto estar sempre virado para cá
	local boca, olhar = CorpoDele.boca(no.pose)
	local D = T.DIST
	local k, fim = suave((s - M.bote) / T.BOTE), suave((s - M.cara) / T.CARA)
	local antes = D[1] + (D[2] - D[1]) * math.clamp((s - M.liso) / T.LISO, 0, 1)
	local d = antes + (D[3] - antes) * k + (D[4] - D[3]) * fim
	local giro = CFrame.Angles(0, -math.atan2(olhar.X, olhar.Z), 0)
	CorpoDele.posar(corpo, no.base * CFrame.new(-(giro * (boca + olhar * d))) * giro, no.pose, false)
	local treme = T.TREME * k * (1 - 0.4 * fim)
	local cf = no.base * CFrame.lookAt(V3(), -(giro * olhar)) * CFrame.Angles(math.sin(s * 91) * treme, math.sin(s * 77 + 1) * treme, math.sin(s * 63) * treme * 1.4)
	-- a luz: de baixo, falhando uma vez, enquanto ele está parado; no bote vem para junto da câmera
	local aceso = s < M.liso + T.FALHA[1] or s > M.liso + T.FALHA[2]
	local L = T.LUZ
	no.lampada.CFrame = cf * CFrame.new(V3(0.5, -2.4, -2.6):Lerp(V3(0.7, -0.8, 0.2), k))
	no.luz.Brightness = (pula or aceso) and L.BRILHO[1] + (L.BRILHO[2] - L.BRILHO[1]) * k or 0
	return cf, T.FOV[1] + (T.FOV[2] - T.FOV[1]) * k
end

------------------------------------------------------------------------------------------------------------------- a tela
local function tela()
	if preto then return end
	local gui = S.tela("Fantasma", 95, { cheia = true })
	preto = S.novo("Frame", gui, { Name = "Preto", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Visible = false })
end
local function pulo()
	local tg = preto.Parent.Parent:FindFirstChild("TouchGui")
	return tg and tg:FindFirstChild("JumpButton", true)
end
--- some com o HUD, menus e painéis (ficam como estavam) e com o botão de pular
local function limparTela()
	no.guis = {}
	for _, g in ipairs(preto.Parent.Parent:GetChildren()) do
		if g:IsA("ScreenGui") and g ~= preto.Parent and g.Name ~= "TouchGui" and g.Enabled then
			table.insert(no.guis, g)
			g.Enabled = false
		end
	end
	local j = pulo()
	if j then j.Visible = false end
end
local function devolverTela()
	for _, g in ipairs(no.guis or {}) do if g.Parent then g.Enabled = true end end
	no.guis = nil
	local j = pulo()
	if j then j.Visible = true end
	Hud.visivel() -- o que mudou no meio tempo vale
	Eventos.situacao()
end

--- o aparelho treme na mão (celular e controle que tenham motor)
local function vibrar()
	return pcall(function()
		local h, linha = Instance.new("HapticEffect"), Enum.KeyInterpolationMode.Linear
		h.Type = Enum.HapticEffectType.Custom
		h:SetWaveformKeys({ FloatCurveKey.new(0, 1, linha), FloatCurveKey.new(380, 1, linha), FloatCurveKey.new(480, 0.35, linha), FloatCurveKey.new(620, 0.9, linha), FloatCurveKey.new(1100, 0, linha) })
		h.Parent = workspace
		h:Play()
		task.delay(2, function() h:Destroy() end)
	end)
end

------------------------------------------------------------------------------------------------------------------- o susto
--- na ordem, uma vez cada: { marca, fn }
local PASSOS = {
	{ "escuro", function()
		Som.tocar("ele_respira_perto", { sempre = true, vol = 1.3 })
		if not no.com then return end
		Estado.tapado = true -- o hotel espera: quartos e lâmpadas se guiam pela câmera
		limparTela()
		Camera.cenaPorCima(cena)
	end },
	{ "inclina", function() Som.tocar("ele_estalo", { sempre = true }) end },
	{ "bote", function()
		no.sons = { Som.tocar("susto_forte", { sempre = true, vol = 1.25 }), Som.tocar("ele_grito", { sempre = true, vol = 1.2 }), Som.tocar("ele_abre", { sempre = true }) }
		vibrar()
		if not no.com then Camera.tremer(0.05, 1) end
	end },
	{ "corta", function()
		for _, h in pairs(no.sons) do Som.parar(h, 0.06) end
		if no.com then
			no.pasta:Destroy()
			corpo.modelo.Parent = nil
			Estado.tapado = false
			devolverTela()
		end
	end },
	{ "clareia", function() Som.tocar("susto_folego", { sempre = true, vol = 1.2 }) end },
}

local function comecar(marcas, com, fn)
	tela()
	no = { ini = os.clock(), antes = 0, marcas = marcas, com = com, preto = fn, feito = 0 }
	preto.Visible = true
end
--- só a luz que se apaga e volta, para quem pediu sustos reduzidos
local function brando()
	Som.tocar("estalo_luz", { sempre = true })
	comecar({ fim = 2.2 }, false, function(s) return s < 1.3 and suave(s / 0.4) * 0.94 or 0.94 * (1 - suave((s - 1.3) / 0.9)) end)
	return "reduzido"
end

--- chegou o susto -> "ok" | "reduzido" | "carregando" (sem corpo: só o breu e o grito) | "ocupado" (já num susto, prendendo a respiração ou num filme)
function Fa.pular()
	if no or Entrada.respirando or (Estado.modo ~= "LOBBY" and Camera.emCena()) then return "ocupado" end
	if Estado.config.reduzir then return brando() end
	corpo = corpo or CorpoDele.vestir("CorpoDoSusto")
	local a = T.APAGA
	local liso = a + T.ESCURO
	local bote = liso + T.LISO
	local cara = bote + T.BOTE
	local corta = cara + T.CARA
	local clareia = corta + T.VOLTA
	local com = corpo ~= nil
	comecar({ escuro = a, liso = liso, inclina = liso + T.INCLINA, bote = bote, cara = cara, corta = corta, clareia = clareia, fim = clareia + T.CLAREIA }, com, function(s)
		if s < a then return s / a end
		if com and s >= liso and s < corta then return 0 end
		return s < clareia and 1 or 1 - suave((s - clareia) / T.CLAREIA)
	end)
	Som.tocar("lampada_quebra", { sempre = true, vol = 1.3 })
	if not com then return "carregando" end
	local cam = workspace.CurrentCamera.CFrame
	local _, yaw = cam:ToEulerAnglesYXZ()
	local meio = V3(cam.X, T.VAZIO, cam.Z)
	no.base = CFrame.new(meio) * CFrame.Angles(0, yaw, 0) -- a mesma direção do olhar: quem está andando continua reto
	no.pasta, no.lampada, no.luz = caixa(meio)
	no.pose, no.alvo, no.flor = Anim.nova(Rig), Anim.nova(Rig), Anim.flor()
	no.tique = (meio.X + meio.Z) % 2 < 1 and 26 or -26
	Anim.alvo(no.pose, Rig.poses, { estado = "IDLE", acao = "encarar", vel = 0, agachar = 0, fase = 0, t = 0 }, CM)
	corpo.modelo:PivotTo(CFrame.new(meio))
	corpo.modelo.Parent = workspace.CurrentCamera
	return "ok"
end
--- há um susto no ar?
function Fa.noAr() return no ~= nil end
Fa._no, Fa._vibrar = function() return no, corpo end, vibrar -- testes

local function temAdmin()
	for _, p in ipairs(Players:GetPlayers()) do if p:GetAttribute("Admin") == true then return true end end
	return false
end
--- cada quadro: a tela preta, os sons e a volta; fora do susto, deixa o corpo pronto se houver um admin por perto
function Fa.passo()
	local agora = os.clock()
	if not no then
		if not corpo and agora >= proxVestir then
			proxVestir = agora + 1
			if temAdmin() then corpo = CorpoDele.vestir("CorpoDoSusto") end
		end
		return
	end
	local s = agora - no.ini
	for i = no.feito + 1, #PASSOS do
		local quando = no.marcas[PASSOS[i][1]]
		if not quando or s < quando then break end
		no.feito = i
		PASSOS[i][2]()
	end
	preto.BackgroundTransparency = 1 - math.clamp(no.preto(s), 0, 1)
	if s >= no.marcas.fim then
		no = nil
		preto.Visible = false
	end
end

function Fa.iniciar()
	Eventos.EV.fantasma = function() Estado.pedir("susto_visto", Fa.pular()) end
end

return Fa

-- Radar: o mostrador de quem comprou o radar do monstro (Story: FACELESS-LOJA). O servidor manda onde ele está poucas vezes por segundo e só de perto; aqui o
-- ponto anda liso, a varredura gira e o bipe apressa. Para cima no mostrador = para onde a câmera olha. Sem leitura recente, "sem sinal".
local Ra = {}
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Regra = require(Shared:WaitForChild("LojaRegra"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Som = require(script.Parent:WaitForChild("Som"))
local novo, C, F, L, CL = S.novo, S.C, S.F, Estado.L, Config.LOJA
local V2, ESC, MEIO = Vector2.new, UDim2.fromScale, Vector2.new(0.5, 0.5)
local VERDE, FUNDO = Color3.fromRGB(120, 255, 150), Color3.fromRGB(8, 34, 18)
local METRO = 0.28 -- metros em um stud

local p = nil -- peças
local quer, vista, chegou = nil, nil, -1e9 -- última posição recebida, a desenhada e quando chegou
local volta, bipeEm, pulso = 0, 0, 0
local dizia = {}

--- desenha dentro do HUD (Hud chama ao montar a tela); q = Shared/Toque.radar -> a base (o Hud a esconde e a move junto com a etiqueta)
function Ra.desenhar(gui, q, k)
	p, dizia = nil, {}
	if not q then return end
	local b = novo("Frame", gui, { Name = "Radar", Position = UDim2.fromOffset(q.x, q.y), Size = UDim2.fromOffset(q.w, q.h), BackgroundColor3 = C.latao })
	S.canto(b, 0, 0.5)
	S.degrade(b, Color3.fromRGB(255, 244, 214), Color3.fromRGB(92, 72, 48), 90)
	local aro = S.contorno(b, Color3.fromRGB(30, 20, 14), 2, 0.05)
	local t = novo("Frame", b, { Name = "Tela", AnchorPoint = MEIO, Position = ESC(0.5, 0.5), Size = ESC(0.86, 0.86), BackgroundColor3 = FUNDO })
	S.canto(t, 0, 0.5)
	S.contorno(t, C.tinta, 1.5 * k)
	for _, x in ipairs({ 0.34, 0.68 }) do
		local a = novo("Frame", t, { AnchorPoint = MEIO, Position = ESC(0.5, 0.5), Size = ESC(x, x), BackgroundTransparency = 1 })
		S.canto(a, 0, 0.5)
		S.contorno(a, VERDE, 1, 0.72)
	end
	for _, g in ipairs({ 0, 90 }) do novo("Frame", t, { AnchorPoint = MEIO, Position = ESC(0.5, 0.5), Size = UDim2.new(0.98, 0, 0, 1), Rotation = g, BackgroundColor3 = VERDE, BackgroundTransparency = 0.78 }) end
	novo("Frame", b, { AnchorPoint = V2(0.5, 0), Position = ESC(0.5, 0.005), Size = UDim2.fromOffset(3 * k, 5 * k), BackgroundColor3 = C.perigo, ZIndex = 3 }) -- a frente
	local eixo = novo("Frame", t, { Name = "Varredura", AnchorPoint = MEIO, Position = ESC(0.5, 0.5), Size = ESC(0.96, 0.96), BackgroundTransparency = 1, ZIndex = 2 })
	local fio = novo("Frame", eixo, { AnchorPoint = V2(0.5, 1), Position = ESC(0.5, 0.5), Size = UDim2.new(0, 2 * k, 0.5, 0), BackgroundColor3 = VERDE, BackgroundTransparency = 0.35, ZIndex = 2 })
	local halo = novo("Frame", t, { Name = "Halo", AnchorPoint = MEIO, BackgroundColor3 = VERDE, BackgroundTransparency = 1, ZIndex = 3 })
	S.canto(halo, 0, 0.5)
	local ponto = novo("Frame", t, { Name = "Ele", AnchorPoint = MEIO, Size = UDim2.fromOffset(9 * k, 9 * k), BackgroundColor3 = VERDE, Visible = false, ZIndex = 4 })
	S.canto(ponto, 0, 0.5)
	S.contorno(ponto, FUNDO, 1)
	local faixa = novo("Frame", b, { Name = "Faixa", AnchorPoint = V2(0.5, 0.5), Position = ESC(0.5, 0.93), Size = UDim2.new(0, 46 * k, 0, 15 * k), BackgroundColor3 = C.tinta, ZIndex = 5 })
	S.canto(faixa, 3 * k)
	S.contorno(faixa, C.latao, 1)
	local texto = S.texto(faixa, "", { Font = F.visor, TextSize = 11.5 * k, TextColor3 = VERDE, ZIndex = 5 })
	local seta = S.simbolo(faixa, "acima", VERDE, { Name = "Andar", Position = UDim2.new(1, -8 * k, 0.5, 0), Size = UDim2.fromOffset(10 * k, 10 * k), Visible = false, ZIndex = 6 })
	p = { base = b, aro = aro, tela = t, eixo = eixo, fio = fio, halo = halo, ponto = ponto, faixa = faixa, texto = texto, seta = seta, k = k }
	return b
end

--- leitura do servidor: pos (Vector3) ou nil (silêncio)
function Ra.leitura(pos)
	if not pos then
		quer, vista, chegou = nil, nil, -1e9
		return
	end
	if not quer or (pos - quer).Magnitude > 30 then vista = pos end -- apareceu, ou pulou de lugar
	quer, chegou = pos, os.clock()
end
--- distância mostrada agora (studs) ou nil: sem sinal
Ra.dist = nil

local function escrever(texto, andar)
	if dizia.texto ~= texto then
		dizia.texto, p.texto.Text = texto, texto
		local w = S.largura(texto, p.texto.TextSize, F.visor) + (andar ~= 0 and 26 or 12) * p.k
		p.faixa.Size = UDim2.new(0, w, 0, 15 * p.k)
	end
	if dizia.andar ~= andar then
		dizia.andar, dizia.texto = andar, nil
		p.seta.Visible, p.seta.Rotation = andar ~= 0, andar < 0 and 180 or 0
		p.texto.Position, p.texto.Size = UDim2.new(), andar ~= 0 and UDim2.new(1, -13 * p.k, 1, 0) or ESC(1, 1)
	end
end

--- cada quadro
function Ra.passo(dt)
	Ra.dist = nil
	if not p or not p.base.Parent or not p.base.Visible then return end
	local agora = os.clock()
	volta = (volta + dt * (quer and 150 or 60)) % 360
	p.eixo.Rotation = volta
	pulso = math.max(0, pulso - dt * 2.4)
	local h = Estado.eu.Character and Estado.eu.Character:FindFirstChild("HumanoidRootPart")
	if not quer or not h or agora - chegou > CL.RADAR.VALE then
		p.ponto.Visible, p.halo.BackgroundTransparency = false, 1
		p.fio.BackgroundTransparency = 0.7
		p.aro.Color = Color3.fromRGB(30, 20, 14)
		escrever(L("rd_nada"), 0)
		return
	end
	vista = vista:Lerp(quer, math.min(1, dt * 6))
	local graus, noChao, andar = Regra.ponteiro(h.Position, workspace.CurrentCamera.CFrame.LookVector, vista)
	local dist = (vista - h.Position).Magnitude
	Ra.dist = dist
	local a, raio = math.rad(graus), 0.08 + 0.36 * math.min(1, noChao / CL.RADAR.ALCANCE)
	local onde = ESC(0.5 + math.sin(a) * raio, 0.5 - math.cos(a) * raio)
	p.ponto.Visible, p.ponto.Position, p.halo.Position = true, onde, onde
	local perto = dist <= CL.RADAR.ALCANCE * 0.3
	local cor = perto and C.perigo or VERDE
	p.ponto.BackgroundColor3, p.halo.BackgroundColor3 = cor, cor
	p.ponto.BackgroundTransparency = andar ~= 0 and 0.45 or 0 -- em outro andar ele fica apagado
	p.fio.BackgroundTransparency = 0.35
	p.aro.Color = perto and C.perigo:Lerp(C.lampada, pulso) or Color3.fromRGB(30, 20, 14)
	local s = (10 + 26 * (1 - pulso)) * p.k
	p.halo.Size, p.halo.BackgroundTransparency = UDim2.fromOffset(s, s), 1 - 0.6 * pulso
	escrever(L("rd_m", { n = math.max(1, math.floor(dist * METRO + 0.5)) }), andar)
	if agora >= bipeEm then
		bipeEm, pulso = agora + Regra.bip(dist, CL), 1
		local f = 1 - math.clamp(dist / CL.RADAR.ALCANCE, 0, 1)
		Som.tocar("tecla", { vol = 0.22 + 0.3 * f, vel = 1.15 + 0.35 * f, leve = true })
	end
end

function Ra.iniciar()
	Hud.aoMontar = Ra.desenhar
	local tinha = Estado.tenho("radar")
	local function mudou() -- comprou (ou desligou o teste): o mostrador entra ou sai da tela
		local tem = Estado.tenho("radar")
		if tem == tinha then return end
		tinha = tem
		Hud.montar()
	end
	Estado.eu:GetAttributeChangedSignal("Itens"):Connect(mudou)
	if tinha then Hud.montar() end
end

return Ra

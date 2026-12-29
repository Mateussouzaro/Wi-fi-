-- OnibusTelas: o que se lê dentro e na frente do ônibus (Story: LASTBUS-ONIBUS). Letreiro de LED, painel "09/12 A BORDO" da catraca, painel do
-- motorista, radar do meteorologista e o mapa do navegador. São placas finas do aparelho, presas à carroceria: o servidor nem sabe delas.
local O = {}
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Regra = require(Shared:WaitForChild("TempestadeRegra"))
local Regioes = require(Shared:WaitForChild("Regioes"))
local Rota = require(Shared:WaitForChild("Rota"))
local Textos = require(Shared:WaitForChild("Textos"))
local Viagem = require(Shared:WaitForChild("Viagem"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local D = require(script.Parent:WaitForChild("Direcao"))
local Radar = require(script.Parent:WaitForChild("Radar"))
local C, F, novo, B = S.C, S.F, S.novo, Config.ONIBUS
local V3, rad = Vector3.new, math.rad
local ALTURA = 6.8 -- a carroceria tem o centro 6,8 acima da origem do ônibus

local telas, dono = {}, nil

-- nome = { largura, altura, x, y, z, giro em x (graus), giro em y (graus), pixels por stud, luz própria } ; a face é a Front (-Z) da placa
O.LUGARES = {
	letreiro = { 9.0, 0.96, 0, 11.51, -22.9, 0, 0, 56, 1.6 },
	catracaF = { 4.8, 0.95, 0.4, 10.1, -13.51, 0, 0, 60, 1.2 },
	catracaT = { 4.8, 0.95, 0.4, 10.1, -13.09, 0, 180, 60, 1.2 },
	painel = { 3.16, 1.04, -3.7, 7.243, -20.904, 24, 180, 130, 0.9 },
	radar = { 1.96, 1.40, 4.9, 7.552, -12.644, 18, 180, 130, 1.1 },
	mapa = { 1.75, 2.5, -2.875, 6.885, -13.15, 0, 0, 110, 0 },
}

local function placa(bus, nome)
	local q = O.LUGARES[nome]
	local p = Instance.new("Part")
	p.Name = "Tela_" .. nome
	p.Size = V3(q[1], q[2], 0.02)
	p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = 1, false, false, false, true, false
	local cf
	if nome == "mapa" then -- deitado na mesa: a frente da folha aponta para cima e o topo para o lado esquerdo do ônibus
		cf = CFrame.new(q[3], q[4] - ALTURA, q[5]) * CFrame.Angles(0, rad(90), 0) * CFrame.Angles(rad(90), 0, 0)
		p.Size = V3(q[2], q[1], 0.02)
	else
		cf = CFrame.new(q[3], q[4] - ALTURA, q[5]) * CFrame.Angles(0, rad(q[7]), 0) * CFrame.Angles(rad(q[6]), 0, 0)
	end
	p.CFrame = bus.carroceria.CFrame * cf
	p.Parent = bus.modelo:FindFirstChild("Mexe") or bus.modelo
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = bus.carroceria, p, cf
	w.Parent = p
	local g = novo("SurfaceGui", p, { Name = nome, Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = q[8], LightInfluence = q[9] > 0 and 0 or 1, Brightness = q[9] > 0 and q[9] or 1, ClipsDescendants = true, MaxDistance = 260, ResetOnSpawn = false })
	return { parte = p, g = g, w = p.Size.X * q[8], h = p.Size.Y * q[8] }
end

local function montarLed(t, tam)
	local f = novo("Frame", t.g, { Name = "Visor", BackgroundColor3 = Color3.fromRGB(12, 12, 11), Size = UDim2.fromScale(1, 1), ClipsDescendants = true })
	t.texto = S.texto(f, "", { Font = F.led, TextSize = tam, TextColor3 = C.led, Size = UDim2.fromScale(1, 1), TextWrapped = false, ZIndex = 2 })
	local passo = tam / 8
	novo("ImageLabel", f, { Name = "Grade", Image = S.imagem("led"), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(passo * 8, passo * 8), Size = UDim2.fromScale(1, 1), ImageTransparency = 0.35, ZIndex = 3 })
end

local function montarPainel(t)
	local f = novo("Frame", t.g, { Name = "Painel", BackgroundColor3 = C.visor, Size = UDim2.fromScale(1, 1) })
	t.vel = S.texto(f, "0", { Font = F.led, TextSize = 58, TextColor3 = C.led, Position = UDim2.fromOffset(4, 16), Size = UDim2.fromOffset(170, 66), TextXAlignment = Enum.TextXAlignment.Right })
	S.texto(f, "km/h", { Font = F.placa, TextSize = 22, TextColor3 = C.papelSombra, Position = UDim2.fromOffset(70, 86), Size = UDim2.fromOffset(104, 26), TextXAlignment = Enum.TextXAlignment.Right })
	t.marcha = S.texto(f, "P", { Font = F.placa, TextSize = 70, TextColor3 = C.branco, Position = UDim2.fromOffset(182, 20), Size = UDim2.fromOffset(60, 80) })
	S.icone(f, "posto", C.papel, { Position = UDim2.fromOffset(270, 34), Size = UDim2.fromOffset(34, 34) })
	local _, d = S.barra(f, { Position = UDim2.fromOffset(294, 26), Size = UDim2.fromOffset(106, 16) }, C.bom)
	S.icone(f, "temperatura", C.papel, { Position = UDim2.fromOffset(270, 74), Size = UDim2.fromOffset(34, 34) })
	local _, m = S.barra(f, { Position = UDim2.fromOffset(294, 66), Size = UDim2.fromOffset(106, 16) }, C.agua)
	t.diesel, t.temp = d, m
	t.luzes = {}
	for i, l in ipairs({ { "motor", "motor" }, { "bateria", "bateria" }, { "pneu", "pneu" }, { "casco", "escudo" } }) do
		t.luzes[l[1]] = S.icone(f, l[2], C.ledFraco, { Position = UDim2.fromOffset(266 + (i - 1) * 38, 112), Size = UDim2.fromOffset(28, 28), ImageTransparency = 0.6 })
	end
end

local function montarRadar(t)
	local f = novo("Frame", t.g, { Name = "Radar", BackgroundColor3 = Color3.fromRGB(8, 22, 18), Size = UDim2.fromScale(1, 1) })
	t.radar = Radar.novo(f, { Position = UDim2.fromOffset(0, 26), Size = UDim2.fromOffset(t.w, t.h - 26), BackgroundColor3 = Color3.fromRGB(8, 30, 24) }, { larg = t.w, alt = t.h - 26, studs = 1500, ancora = 0.35, tom = Color3.fromRGB(120, 230, 170) })
	t.eta = S.texto(f, "", { Font = F.led, TextSize = 15, TextColor3 = C.bom, Size = UDim2.new(1, 0, 0, 26), ZIndex = 9 })
	t.varre = novo("Frame", t.radar.base, { Name = "Varredura", BackgroundColor3 = Color3.fromRGB(140, 255, 190), BackgroundTransparency = 0.75, Size = UDim2.new(1, 0, 0, 3), ZIndex = 8 })
end

local function montarMapa(t)
	local f = novo("Frame", t.g, { Name = "Papel", BackgroundColor3 = C.papel, Size = UDim2.fromScale(1, 1) })
	t.radar = Radar.novo(f, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(t.w - 16, t.h - 16) }, { larg = t.w - 16, alt = t.h - 16, studs = 1320, segue = false, x = 0, z = 0, ancora = 0.5 })
	novo("Frame", t.radar.base, { Name = "Papelado", BackgroundColor3 = C.papel, BackgroundTransparency = 0.72, Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	t.nomes = {}
	for _, o in ipairs({ { "A", C.petroleo }, { "B", C.terracota } }) do
		t.nomes[o[1]] = S.texto(t.radar.base, "", { Name = "Nome" .. o[1], Font = Enum.Font.PermanentMarker, TextSize = 24, TextColor3 = o[2], AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(150, 30), ZIndex = 8 })
	end
end
--- O mapa de papel aberto na bifurcação em que se está, ou na próxima.
local function virarMapa(t)
	local q, n = Viagem.forquilha(N.bus("S", 0), true)
	if t.n == n or not q then return end
	t.n = n
	t.radar.foco((Rota.ponto(q.s, "A")), 0)
	t.radar.passo()
	for lado, nome in pairs(t.nomes) do
		local x, z = Rota.ponto(q.s, lado)
		local a, b = t.radar.ondeTela(x, z)
		nome.Text = Regioes.lugar(q, lado).nome
		nome.Position = UDim2.fromOffset(math.clamp(a, 56, t.w - 74), b)
	end
end

--- Refaz as telas para o ônibus atual (uma vez por partida).
function O.montar(bus)
	for _, t in pairs(telas) do if t.parte then t.parte:Destroy() end end
	telas, dono = {}, bus.modelo
	for nome in pairs(O.LUGARES) do telas[nome] = placa(bus, nome) end
	montarLed(telas.letreiro, 40)
	montarLed(telas.catracaF, 30)
	montarLed(telas.catracaT, 30)
	montarPainel(telas.painel)
	montarRadar(telas.radar)
	montarMapa(telas.mapa)
	O.telas = telas
end

local rolar = 0
--- Dez vezes por segundo. As telas de dentro só trabalham para quem está perto.
function O.passo(dt)
	local bus = N.onibus()
	if not bus then return end
	if dono ~= bus.modelo then O.montar(bus) end
	local m = bus.modelo
	local d = (workspace.CurrentCamera.CFrame.Position - bus.chassi.Position).Magnitude
	local perto = d < 60
	local energia = (m:GetAttribute("Bateria") or 100) > 2
	for nome, t in pairs(telas) do t.g.Enabled = d < 260 and (energia or nome == "mapa") and (perto or nome == "letreiro") end
	if not energia or d > 260 then return end
	-- letreiro: rola quando não cabe
	local t = telas.letreiro
	local txt = m:GetAttribute("Letreiro") or "ABRIGO · KM 100"
	if N.est("Chamada") and os.clock() % 2.4 < 1.2 then txt = "ÚLTIMA CHAMADA" end
	txt = Textos.semAcento(txt)
	if t.dizer ~= txt then
		t.dizer, rolar = txt, 0
		t.texto.Text = txt
		local tam = math.floor((t.w - 16) / math.max(1, S.largura(txt, 1, F.led))) -- letra de largura fixa: encolhe um pouco para caber parada; frase comprida rola
		t.texto.TextSize = tam >= 28 and math.min(40, tam) or 40
		t.larg = S.largura(txt, t.texto.TextSize, F.led)
	end
	if t.larg > t.w - 14 then
		rolar = (rolar + dt * 90) % (t.larg + t.w)
		t.texto.TextXAlignment = Enum.TextXAlignment.Left
		t.texto.Position = UDim2.fromOffset(math.floor((t.w - rolar) / 5) * 5, 0)
		t.texto.Size = UDim2.new(0, t.larg + 40, 1, 0)
	else
		t.texto.TextXAlignment = Enum.TextXAlignment.Center
		t.texto.Position, t.texto.Size = UDim2.new(), UDim2.fromScale(1, 1)
	end
	if not perto then return end
	virarMapa(telas.mapa)
	-- catraca
	local a, tot = N.est("ABordo", 0), N.est("Total", 0)
	local s = string.format("%02d/%02d A BORDO", a, tot)
	local cor = a >= tot and Color3.fromRGB(140, 230, 120) or C.led
	for _, n in ipairs({ "catracaF", "catracaT" }) do
		telas[n].texto.Text = s
		telas[n].texto.TextColor3 = cor
		telas[n].texto.TextSize = 21
	end
	-- painel
	local p = telas.painel
	local ligado = m:GetAttribute("Motor") == true
	p.vel.Text = tostring(math.floor(math.abs(N.dirigindo() and D.v or m:GetAttribute("Vel") or 0) * B.KMH + 0.5))
	local parado = m:GetAttribute("Freio") == true
	p.marcha.Text = not ligado and "–" or parado and "P" or tostring(N.dirigindo() and D.marcha or m:GetAttribute("Marcha") or 1)
	local l = m:GetAttribute("Diesel") or 0
	p.diesel(l / B.TANQUE, l <= 4 and C.perigo or l <= 12 and C.laranja or C.bom)
	local temp = m:GetAttribute("Temp") or 80
	p.temp((temp - 40) / (B.TEMP_FERVE - 30), temp >= B.TEMP_FERVE - 8 and C.perigo or C.agua)
	if O.luzes then
		for nome, estado in pairs(O.luzes(m)) do
			local ic = p.luzes[nome]
			if ic then
				ic.ImageColor3 = estado == "ruim" and C.perigo or estado == "atento" and C.led or C.ledFraco
				ic.ImageTransparency = estado == "ok" and 0.6 or 0
			end
		end
	end
	-- radar da tempestade
	local r = telas.radar
	r.radar.passo()
	r.eta.Text = N.T.ativa and (N.T.eta <= 0 and "AQUI!" or "TORNADO " .. Regra.relogio(math.min(N.T.eta, 599))) or "SEM SINAL"
	r.eta.TextColor3 = ({ longe = C.bom, chegando = C.amarelo, perto = C.laranja, aqui = C.perigo })[N.T.faixa or "longe"] or C.bom
	r.varre.Position = UDim2.new(0, 0, 1 - (os.clock() * 0.45) % 1, 0)
end
O._telas = function() return telas end

return O

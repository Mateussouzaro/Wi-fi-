-- HudMotorista: o painel de quem está no volante (Story: LASTBUS-INTERFACE). No celular: acelerador e freio à direita, a fileira de botões do
-- ônibus em cima do velocímetro; à esquerda, as escolhas da direção automática (para que lado ir, parar ou seguir) ou, para quem vira na mão, as
-- setas. No PC e no controle os mesmos botões mostram a tecla.
local M = {}
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Fisica = require(Shared:WaitForChild("OnibusFisica"))
local Textos = require(Shared:WaitForChild("Textos"))
local Viagem = require(Shared:WaitForChild("Viagem"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local E = require(script.Parent:WaitForChild("Entrada"))
local D = require(script.Parent:WaitForChild("Direcao"))
local Piloto = require(script.Parent:WaitForChild("Piloto"))
local Cam = require(script.Parent:WaitForChild("Camera"))
local C, F, novo, B = S.C, S.F, S.novo, Config.ONIBUS
local U2, V2 = UDim2.fromOffset, Vector2.new

local tela, g, W, HH, K
local u, memo = {}, {}
M.u = u
local function por(o, prop, v)
	local m = memo[o]
	if not m then
		m = {}
		memo[o] = m
	end
	if m[prop] ~= v then
		m[prop] = v
		o[prop] = v
	end
end

-- pedais e setas: o dedo pode escorregar de um para o outro sem levantar ---------------------------------------------------------------
local pedais, dedos = {}, {}
local function ondeEsta(p)
	local melhor, d = nil, 1e9
	for nome, q in pairs(pedais) do
		local a, t = q.b.AbsolutePosition, q.b.AbsoluteSize
		local cx, cy = a.X + t.X / 2, a.Y + t.Y / 2
		local folga = 16 * K
		if p.X >= a.X - folga and p.X <= a.X + t.X + folga and p.Y >= a.Y - folga and p.Y <= a.Y + t.Y + folga then
			local x = (p.X - cx) ^ 2 + (p.Y - cy) ^ 2
			if x < d then melhor, d = nome, x end
		end
	end
	return melhor
end
local function atualizarPedais()
	local t = E.toque
	for k in pairs(t) do t[k] = false end
	for _, nome in pairs(dedos) do if nome then t[nome] = true end end
	for nome, q in pairs(pedais) do q.a.acender(t[nome] == true, q.cor) end
end
M.atualizarPedais = atualizarPedais
local function toque(i) return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 end
function M.dedoComeca(i)
	if not toque(i) or not N.dirigindo() or N.painel then return end
	local nome = ondeEsta(i.Position)
	if nome then
		dedos[i] = nome
		atualizarPedais()
	end
end
function M.dedoMove(i)
	local chave = i
	if i.UserInputType == Enum.UserInputType.MouseMovement then
		chave = nil
		for d in pairs(dedos) do if d.UserInputType == Enum.UserInputType.MouseButton1 then chave = d end end
	end
	if not chave or dedos[chave] == nil then return end
	local nome = ondeEsta(i.Position) or false
	if nome ~= dedos[chave] then
		dedos[chave] = nome
		atualizarPedais()
	end
end
function M.dedoTermina(i)
	if dedos[i] ~= nil then
		dedos[i] = nil
		atualizarPedais()
	end
end
local function soltarTudo()
	for k in pairs(dedos) do dedos[k] = nil end
	atualizarPedais()
end
M.soltarTudo = soltarTudo

-- botões do ônibus ----------------------------------------------------------------------------------------------------------------------
local function alterna(nome) return N.bus(nome, false) ~= true end
local ACOES = {
	motor = function() N.pedir("motor", alterna("Motor")) end,
	freio = function() N.pedir("freio", alterna("Freio")) end,
	portaF = function() N.pedir("porta", "F") end,
	portaT = function() N.pedir("porta", "T") end,
	farol = function() N.pedir("farol") end,
	limpador = function() N.pedir("limpador") end,
	luzinterna = function() N.pedir("luzinterna") end,
	buzina = function() N.pedir("buzina") end,
	manual = function() N.pedir("manual") end,
	sair = function() N.pedir("levanta") end,
	camera = function() Cam.trocar() end,
	reboque = function() N.pedir("reboque") end,
}
local MARCHAS = { "R", "N", 1, 2, 3, 4, 5 }
local function marcha(passo)
	if not N.bus("Manual", false) then return end
	local atual, k = N.bus("Marcha", 1), 3
	for i, m in ipairs(MARCHAS) do if m == atual or tostring(m) == tostring(atual) then k = i end end
	N.pedir("marcha", MARCHAS[math.clamp(k + passo, 1, #MARCHAS)])
end
ACOES.mais = function() marcha(1) end
ACOES.menos = function() marcha(-1) end
M.ACOES = ACOES

-- { ação, ícone, rótulo, atributo que acende, cor }
local FILEIRA = {
	{ "motor", "motor", "MOTOR", "Motor", C.bom }, { "freio", "freio", "FREIO MÃO", "Freio", C.perigo }, { "portaF", "porta", "PORTA 1", "PortaF", C.laranja }, { "portaT", "porta", "PORTA 2", "PortaT", C.laranja },
	{ "farol", "farol", "FAROL", "Farol", C.led }, { "limpador", "limpador", "LIMPADOR", "Limpador", C.agua }, { "luzinterna", "luz", "LUZ", "LuzInterna", C.led }, { "manual", "manual", "CÂMBIO", "Manual", C.papelSombra }, { "sair", "banco", "SAIR", nil, C.papel },
}
local LUZES = { { "diesel", "posto" }, { "motor", "motor" }, { "temp", "temperatura" }, { "bateria", "bateria" }, { "pneu", "pneu" }, { "casco", "escudo" } }

local function montar()
	local mobile = N.aparelho == "toque"
	pedais = {}
	local esqX, dirX = 14, W - 14
	if mobile then
		local function pedal(nome, x, y, w, h, icone, texto, cor)
			local b, a = S.redondo(g, { Name = "Pedal_" .. nome, Position = U2(x, y), Size = U2(w, h) }, { icone = icone, texto = texto, tam = 11, quadrado = 14, transp = 0.3 })
			pedais[nome] = { b = b, a = a, cor = cor }
		end
		if not Piloto.automatica() then
			pedal("esq", 14, HH - 98, 84, 84, "esquerda", nil, C.papel)
			pedal("dir", 106, HH - 98, 84, 84, "direita", nil, C.papel)
		end
		pedal("acel", W - 98, HH - 122, 84, 108, "acelera", "ACELERA", C.bom)
		pedal("freio", W - 188, HH - 98, 84, 84, "pedal", "FREIO / RÉ", C.perigo)
		local bz = S.redondo(g, { Name = "Buzina", Position = U2(W - 78, HH - 188), Size = U2(58, 58) }, { icone = "buzina", cor = C.laranja, tinta = C.tinta, transp = 0.1 })
		S.ligar(bz, ACOES.buzina)
		local bc = S.redondo(g, { Name = "Camera", Position = U2(W - 148, HH - 150), Size = U2(44, 44) }, { icone = "camera" })
		S.ligar(bc, ACOES.camera)
		local br, ar = S.redondo(g, { Name = "Retrovisor", Position = U2(W - 196, HH - 148), Size = U2(40, 40) }, { icone = "retrovisor" })
		br.InputBegan:Connect(function(i)
			if toque(i) then
				Cam.tras = true
				ar.acender(true)
			end
		end)
		br.InputEnded:Connect(function(i)
			if toque(i) then
				Cam.tras = false
				ar.acender(false)
			end
		end)
		esqX, dirX = 196, W - 194
	end
	-- painel central
	local meio = mobile and (esqX + dirX) / 2 or W / 2
	local larg = 248
	local p = novo("Frame", g, { Name = "Painel", BackgroundColor3 = C.visor, BackgroundTransparency = 0.08, AnchorPoint = V2(0.5, 1), Position = U2(meio, HH - 6), Size = U2(larg, 66) })
	S.canto(p, 10)
	S.contorno(p, C.papel, 2, 0.2)
	u.vel = S.texto(p, "0", { Name = "Velocidade", Font = F.led, TextSize = 25, TextColor3 = C.led, TextXAlignment = Enum.TextXAlignment.Right, Position = U2(4, 8), Size = U2(78, 28) })
	S.texto(p, "km/h", { Font = F.placa, TextSize = 10, TextColor3 = C.papelSombra, TextXAlignment = Enum.TextXAlignment.Right, Position = U2(4, 36), Size = U2(76, 12) })
	local cg = novo("Frame", p, { Name = "Marcha", BackgroundColor3 = C.petroleoEscuro, Position = U2(90, 9), Size = U2(30, 38) })
	S.canto(cg, 5)
	u.marcha = S.texto(cg, "P", { Font = F.placa, TextSize = 25, TextColor3 = C.branco })
	S.icone(p, "posto", C.papel, { Position = U2(137, 16), Size = U2(15, 15) })
	local _, enche = S.barra(p, { Position = U2(148, 12), Size = U2(90, 8) }, C.bom)
	u.diesel = enche
	u.autonomia = S.texto(p, "", { Name = "Autonomia", Font = F.placa, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Position = U2(130, 23), Size = U2(112, 15) })
	u.luzes = {}
	for i, l in ipairs(LUZES) do u.luzes[l[1]] = S.icone(p, l[2], C.ledFraco, { Name = l[1], Position = U2(136 + (i - 1) * 19.5, 50), Size = U2(16, 16), ImageTransparency = 0.6 }) end
	local _, rpm = S.barra(p, { Position = U2(10, 54), Size = U2(110, 5) }, C.led)
	u.rpm = rpm
	-- fileira
	local n, lado = #FILEIRA, mobile and 38 or 34
	local folga = 4
	local x = meio - (n * lado + (n - 1) * folga) / 2
	u.fileira = {}
	for i, q in ipairs(FILEIRA) do
		local b, a = S.redondo(g, { Name = "Bus_" .. q[1], Position = U2(x + (i - 1) * (lado + folga), HH - 78 - lado), Size = U2(lado, lado) }, { icone = q[2], texto = q[3], fonte = F.texto, tam = 9.5, quadrado = 8, transp = 0.15 })
		S.ligar(b, ACOES[q[1]])
		local tecla = E.dica(q[1], true)
		if tecla ~= "" then
			local t = novo("Frame", b, { Name = "Tecla", BackgroundColor3 = C.papel, AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 0, -2), Size = U2((utf8.len(tecla) or 1) > 2 and 32 or 15, 12), ZIndex = 5 })
			S.canto(t, 3)
			S.texto(t, tecla, { Font = F.placa, TextSize = 9.5, TextColor3 = C.tinta, ZIndex = 6 })
		end
		u.fileira[q[1]] = { a = a, att = q[4], cor = q[5], b = b }
	end
	-- câmbio manual e reboque aparecem só quando fazem sentido
	local gm = novo("Frame", g, { Name = "CambioManual", BackgroundTransparency = 1, AnchorPoint = V2(1, 1), Position = U2(meio - larg / 2 - 6, HH - 6), Size = U2(38, 66), Visible = false })
	local b1 = S.redondo(gm, { Name = "Mais", Position = U2(0, 0), Size = U2(38, 31) }, { icone = "acelera", quadrado = 6 })
	S.ligar(b1, ACOES.mais)
	local b2 = S.redondo(gm, { Name = "Menos", Position = U2(0, 35), Size = U2(38, 31) }, { icone = "acelera", quadrado = 6 })
	b2.Icone.Rotation = 180
	S.ligar(b2, ACOES.menos)
	u.manual = gm
	local rb = S.botao(g, { Name = "Reboque", AnchorPoint = V2(0.5, 1), Position = U2(meio, HH - 82 - lado - (mobile and 0 or 14)), Size = U2(200, 30), Visible = false }, "PEDIR REBOQUE", ACOES.reboque, { icone = "reboque", tam = 15 })
	u.reboque = rb
	-- escolhas da direção automática, onde ficariam as setas
	local ef = novo("Frame", g, { Name = "Escolha", BackgroundTransparency = 1, Position = U2(mobile and 14 or meio - larg / 2 - 232, HH - 128), Size = U2(176, 114), Visible = false })
	local pl = novo("Frame", ef, { Name = "Placa", BackgroundColor3 = C.petroleo, Size = U2(176, 25) })
	S.canto(pl, 6)
	S.contorno(pl, C.papel, 1.5, 0.2)
	u.escolha = { f = ef, titulo = S.texto(pl, "", { Name = "Titulo", Font = F.placa, TextSize = 12, Position = U2(4, 0), Size = UDim2.new(1, -8, 1, 0) }) }
	for i, k in ipairs({ "a", "b" }) do
		local b, a = S.redondo(ef, { Name = "Escolha_" .. k, Position = U2((i - 1) * 92, 30), Size = U2(84, 84) }, { icone = "seta", texto = "SEGUIR", tam = 13, quadrado = 14, transp = 0.15 })
		S.ligar(b, function() Piloto.escolher(k) end)
		local votos = S.texto(b, "", { Name = "Votos", Font = F.texto, TextSize = 10, Position = UDim2.new(0, 0, 1, -13), Size = UDim2.new(1, 0, 0, 12), ZIndex = 3 })
		if not mobile then
			local t = novo("Frame", b, { Name = "Tecla", BackgroundColor3 = C.papel, Position = U2(5, 5), Size = U2(16, 15), ZIndex = 5 })
			S.canto(t, 3)
			S.texto(t, N.aparelho == "controle" and (i == 1 and "←" or "→") or i == 1 and "A" or "D", { Font = F.placa, TextSize = 11, TextColor3 = C.tinta, ZIndex = 6 })
		end
		u.escolha[k] = { a = a, votos = votos }
	end
end

--- O botão que falta apertar para o ônibus andar (ele pisca). -> nome na fileira | nil
function M.proximo(m, v)
	if not m:GetAttribute("Motor") then return (m:GetAttribute("Diesel") or 0) > 0 and "motor" or nil end
	local faltaGente = N.est("ABordo", 0) < N.est("Total", 0)
	if m:GetAttribute("Freio") then
		local abastecendo = N.est("Litros", 0) < N.est("Precisa", 0) and N.fase() ~= "rodoviaria" and math.abs(v) < 1
		return not faltaGente and not abastecendo and N.fase() ~= "abrigo" and "freio" or nil
	end
	if not faltaGente then return m:GetAttribute("PortaF") and "portaF" or m:GetAttribute("PortaT") and "portaT" or nil end
	return nil
end

local function pintarEscolha()
	local e = Piloto.automatica() and Piloto.escolha
	por(u.escolha.f, "Visible", e ~= nil and e ~= false)
	if not e then return end
	por(u.escolha.titulo, "Text", e.titulo .. "  ·  " .. Textos.longe(math.max(0, e.s - Piloto.situacao().s)))
	for _, k in ipairs({ "a", "b" }) do
		local q, o = u.escolha[k], e[k]
		if q.icone ~= o[1] then
			q.icone = o[1]
			S.trocarIcone(q.a.icone, o[1])
		end
		por(q.a.texto, "Text", o[2])
		por(q.votos, "Text", (o[3] or 0) > 0 and (o[3] == 1 and "1 voto" or o[3] .. " votos") or "")
		q.a.acender(e.sel == k, C.led)
		por(q.votos, "TextColor3", e.sel == k and C.tinta or C.papel)
	end
end

--- Avisos do painel: { [luz] = "ok" | "atento" | "ruim" }
function M.luzes(m)
	local r = {}
	local function faixa(v, ruim, atento) return v <= ruim and "ruim" or v <= atento and "atento" or "ok" end
	r.diesel = faixa(m:GetAttribute("Diesel") or 0, 4, 12)
	r.motor = faixa(m:GetAttribute("SaudeMotor") or 100, 25, 45)
	local t = m:GetAttribute("Temp") or 80
	r.temp = t >= B.TEMP_FERVE - 8 and "ruim" or t >= 100 and "atento" or "ok"
	r.bateria = faixa(m:GetAttribute("Bateria") or 100, 8, 25)
	local pior = 100
	for _, k in ipairs({ "FE", "FD", "TE", "TD" }) do pior = math.min(pior, m:GetAttribute("P" .. k) or 100) end
	r.pneu = faixa(pior, 10, 30)
	r.casco = faixa(m:GetAttribute("Casco") or 100, 25, 50)
	return r
end

local antes = false
--- Dez vezes por segundo.
function M.passo()
	local dirige = N.dirigindo() and not N.escondido and N.fase() ~= "fim"
	if dirige ~= antes then
		antes = dirige
		soltarTudo()
		pcall(function() GuiService.TouchControlsEnabled = not dirige end)
	end
	if not g then return end
	por(g, "Visible", dirige)
	if not dirige then return end
	local b = N.onibus()
	if not b then return end
	local m = b.modelo
	por(u.vel, "Text", tostring(math.floor(math.abs(D.v) * B.KMH + 0.5)))
	local parado = m:GetAttribute("Freio") and math.abs(D.v) < 1
	local mc = not m:GetAttribute("Motor") and "–" or parado and "P" or tostring(D.marcha)
	por(u.marcha, "Text", mc)
	por(u.marcha, "TextColor3", mc == "R" and C.laranja or C.branco)
	local l = m:GetAttribute("Diesel") or 0
	u.diesel(l / B.TANQUE, l <= 4 and C.perigo or l <= 12 and C.laranja or C.bom)
	local km = Fisica.autonomiaKm(l, Viagem.cfg().LITROS_KM, m:GetAttribute("Especialista") and 0.88 or 1)
	por(u.autonomia, "Text", l <= 0 and "SEM DIESEL" or "DÁ PARA " .. (km < 10 and (string.format("%.1f", km):gsub("%.", ",")) or tostring(math.floor(km))) .. " KM")
	por(u.autonomia, "TextColor3", l <= 4 and C.perigo or C.papel)
	u.rpm(D.rpm, D.rpm > 0.94 and C.perigo or C.led)
	local pisca = os.clock() % 0.7 < 0.45
	for nome, estado in pairs(M.luzes(m)) do
		local ic = u.luzes[nome]
		por(ic, "ImageColor3", estado == "ruim" and C.perigo or estado == "atento" and C.led or C.ledFraco)
		por(ic, "ImageTransparency", estado == "ok" and 0.6 or estado == "ruim" and not pisca and 0.7 or 0)
	end
	local falta = M.proximo(m, D.v)
	for nome, q in pairs(u.fileira) do
		if q.att then q.a.acender(m:GetAttribute(q.att) == true, q.cor) end
		local chama = nome == falta and pisca
		por(q.a.aro, "Color", chama and C.led or C.papel)
		por(q.a.aro, "Thickness", chama and 4 or 2)
	end
	pintarEscolha()
	por(u.manual, "Visible", m:GetAttribute("Manual") == true)
	por(u.reboque, "Visible", m:GetAttribute("Preso") == true)
end

function M.redesenhar()
	if not tela then tela = S.tela("LB_Motorista", 6) end
	for _, o in ipairs(tela:GetChildren()) do o:Destroy() end
	memo = {}
	for k in pairs(u) do u[k] = nil end
	local v = tela.AbsoluteSize
	if v.X < 10 then v = workspace.CurrentCamera.ViewportSize end
	g, W, HH, K = S.escalado(tela, v.X, v.Y, N.aparelho == "toque")
	montar()
	soltarTudo()
	M.passo()
end

function M.iniciar()
	UIS.InputBegan:Connect(M.dedoComeca)
	UIS.InputChanged:Connect(M.dedoMove)
	UIS.InputEnded:Connect(M.dedoTermina)
	N.ouvir("acao", function(nome, comecou)
		if comecou and N.dirigindo() and not N.painel and ACOES[nome] and nome ~= "camera" and nome ~= "sair" then ACOES[nome]() end
	end)
	N.ouvir("config", function(nome) if nome == "automatica" and tela then M.redesenhar() end end)
	N.ouvir("escolha", function() if g and u.escolha then pintarEscolha() end end)
end

return M

-- Entrada: teclado, toque e controle viram as mesmas intenções (Story: LASTBUS-CLIENTE). O que é contínuo (acelerar, frear, virar, andar)
-- fica em campos; o que é de apertar vira N.avisar("acao", nome, começou) e cada módulo trata o que é seu.
local E = { acel = 0, freio = 0, volante = 0 }
local UIS = game:GetService("UserInputService")
local N = require(script.Parent:WaitForChild("Nucleo"))
local K = Enum.KeyCode
local eu = N.eu

E.toque = { acel = false, freio = false, esq = false, dir = false } -- os botões do painel do motorista escrevem aqui
local eixo = { acel = 0, freio = 0, volante = 0 }

-- tecla -> ação, conforme a situação. Usado também para desenhar as dicas
E.DIRIGINDO = {
	[K.Space] = "freio", [K.H] = "buzina", [K.F] = "portaF", [K.G] = "portaT", [K.L] = "farol", [K.P] = "limpador", [K.B] = "luzinterna", [K.R] = "motor", [K.N] = "manual",
	[K.Z] = "menos", [K.X] = "mais", [K.C] = "camera", [K.Q] = "tras", [K.E] = "sair", [K.M] = "mapa", [K.Tab] = "equipe",
	[K.ButtonA] = "freio", [K.ButtonB] = "sair", [K.ButtonX] = "portaF", [K.ButtonY] = "buzina", [K.DPadUp] = "motor", [K.DPadLeft] = "portaT", [K.DPadRight] = "farol", [K.DPadDown] = "camera",
	[K.ButtonL1] = "tras", [K.ButtonR1] = "frases", [K.ButtonL3] = "manual", [K.ButtonR3] = "limpador",
}
E.APE = {
	[K.E] = "usar1", [K.F] = "usar2", [K.G] = "larga", [K.LeftShift] = "corre", [K.M] = "mapa", [K.Tab] = "equipe", [K.C] = "camera", [K.Q] = "tras", [K.V] = "mochila",
	[K.ButtonX] = "usar1", [K.ButtonY] = "usar2", [K.ButtonB] = "larga", [K.ButtonL3] = "corre", [K.DPadUp] = "mapa", [K.DPadDown] = "camera", [K.DPadRight] = "equipe", [K.DPadLeft] = "mochila", [K.ButtonR1] = "frases", [K.ButtonL1] = "tras",
}
E.NUMEROS = { [K.One] = 1, [K.Two] = 2, [K.Three] = 3, [K.Four] = 4, [K.Five] = 5 }

--- Nome curto da tecla de uma ação neste aparelho ("" no toque).
function E.dica(acao, dirigindo)
	if N.aparelho == "toque" then return "" end
	local melhor = ""
	for k, a in pairs(dirigindo and E.DIRIGINDO or E.APE) do
		if a == acao then
			local n = k.Name
			local deControle = n:find("^Button") ~= nil or n:find("^DPad") ~= nil
			if deControle == (N.aparelho == "controle") then
				n = n:gsub("^Button", ""):gsub("^DPad", "")
				melhor = ({ Space = "ESPAÇO", LeftShift = "SHIFT", Up = "↑", Down = "↓", Left = "←", Right = "→", L1 = "LB", R1 = "RB", L3 = "L3", R3 = "R3" })[n] or n:upper()
			end
		end
	end
	return melhor
end

local function apertou(i, comecou, usado)
	if UIS:GetFocusedTextBox() then return end
	local n = E.NUMEROS[i.KeyCode]
	if n then
		if comecou and not usado then N.avisar("acao", "frase", true, n) end
		return
	end
	local a = (N.dirigindo() and E.DIRIGINDO or E.APE)[i.KeyCode]
	if a and not usado and E.desvio and E.desvio(a, comecou) then return end -- um menu aberto (item, frases) ficou com a tecla
	if a and (not usado or not comecou) then N.avisar("acao", a, comecou) end
end

-- andar ---------------------------------------------------------------------------------------------------------------------
local controles
local function pegarControles()
	if controles then return controles end
	local pm = eu:FindFirstChild("PlayerScripts") and eu.PlayerScripts:FindFirstChild("PlayerModule")
	if not pm then return nil end
	local ok, c = pcall(function() return require(pm):GetControls() end)
	if ok then controles = c end
	return controles
end
--- Para onde o jogador empurra, em relação à câmera: x = direita, z = para trás; tamanho 0..1
function E.mover()
	local c = pegarControles()
	if c then
		local ok, v = pcall(function() return c:GetMoveVector() end)
		if ok and typeof(v) == "Vector3" then return v end
	end
	return Vector3.new()
end

local ACEL, FREIO, ESQ, DIR = { K.W, K.Up }, { K.S, K.Down }, { K.A, K.Left }, { K.D, K.Right }
local function tecla(l)
	for _, k in ipairs(l) do
		if UIS:IsKeyDown(k) then return 1 end
	end
	return 0
end

--- Uma vez por quadro: junta as três fontes.
function E.passo()
	local t = E.toque
	local a, f, v = 0, 0, 0
	if not UIS:GetFocusedTextBox() then a, f, v = tecla(ACEL), tecla(FREIO), tecla(DIR) - tecla(ESQ) end
	a = math.max(a, t.acel and 1 or 0, eixo.acel)
	f = math.max(f, t.freio and 1 or 0, eixo.freio)
	v = v + (t.dir and 1 or 0) - (t.esq and 1 or 0) + eixo.volante
	E.acel, E.freio, E.volante = a, f, math.clamp(v, -1, 1)
end
--- Larga tudo (saiu do volante, abriu um painel, perdeu o foco).
function E.soltar()
	for k in pairs(E.toque) do E.toque[k] = false end
	eixo.acel, eixo.freio, eixo.volante = 0, 0, 0
	E.acel, E.freio, E.volante = 0, 0, 0
end

function E.iniciar()
	UIS.InputBegan:Connect(function(i, usado) apertou(i, true, usado) end)
	UIS.InputEnded:Connect(function(i, usado)
		apertou(i, false, usado)
		if i.KeyCode == K.ButtonR2 then eixo.acel = 0 elseif i.KeyCode == K.ButtonL2 then eixo.freio = 0 end
	end)
	UIS.InputChanged:Connect(function(i)
		if i.KeyCode == K.ButtonR2 then eixo.acel = i.Position.Z elseif i.KeyCode == K.ButtonL2 then eixo.freio = i.Position.Z
		elseif i.KeyCode == K.Thumbstick1 then
			local x = i.Position.X
			eixo.volante = math.abs(x) < 0.12 and 0 or (x > 0 and 1 or -1) * ((math.abs(x) - 0.12) / 0.88) ^ 1.3
		end
	end)
	UIS.WindowFocusReleased:Connect(E.soltar)
end

return E

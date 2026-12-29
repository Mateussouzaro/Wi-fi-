-- PainelMicrofone: o botão do microfone no alto da tela (Story: FACELESS-MEGAFONE). Funcionando, um toque liga e desliga; quando não dá para falar, abre
-- uma folha que diz por quê e o que fazer (o Roblox esconde o microfone sem explicar nada). Só mostra: o estado vem de Voz.
local Pm = {}
local Players = game:GetService("Players")
local Estado = require(script.Parent:WaitForChild("Estado"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Entrada = require(script.Parent:WaitForChild("Entrada"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Paineis = require(script.Parent:WaitForChild("Paineis"))
local Voz = require(script.Parent:WaitForChild("Voz"))
local novo, K, F, L = S.novo, S.C, S.F, Estado.L
local OFF, V2 = UDim2.fromOffset, Vector2.new
local ESQ, TOPO = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
local W, H = 560, 256

--- o que fazer, em uma frase: quem cuida do jogo recebe o caminho no painel do Roblox
local function conselho(como)
	if como == "servidor" and Estado.meu("Admin", false) == true then return L("mic_servidor_adm", { n = Players.MaxPlayers }) end
	return L("mic_" .. como .. "_d")
end

function Pm.abrir()
	Paineis.abrir("microfone", W, H, function(q, alca)
		alca.refazer = Pm.abrir
		local p = S.papel(q, { Size = OFF(W, H) }, 0)
		local topo = S.placa(p, { Position = OFF(10, 10), Size = OFF(W - 20, 42) }, { parafusos = 4, canto = 5, tamParafuso = 6 })
		S.texto(topo, L("mic_tit"), { Position = OFF(18, 0), Size = OFF(300, 42), Font = F.titulo, TextSize = 25, TextColor3 = K.tinta, TextXAlignment = ESQ })
		local fechar = S.botao(q, { Name = "Fechar", Position = OFF(W - 124, 16), Size = OFF(104, 30) }, L("fechar"), function() Paineis.fechar("microfone") end, { tam = 15, margem = 2 })
		alca.foco = fechar
		local bola = novo("Frame", p, { Position = OFF(26, 70), Size = OFF(84, 84), BackgroundColor3 = K.latao })
		S.canto(bola, 0, 0.5)
		S.degrade(bola, Color3.fromRGB(255, 244, 214), Color3.fromRGB(92, 72, 48), 90)
		local disco = novo("Frame", bola, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), BackgroundColor3 = K.papelVelho })
		S.canto(disco, 0, 0.5)
		S.simbolo(disco, "microfone", K.tinta, { Size = UDim2.fromScale(0.56, 0.56) })
		local corte = S.simbolo(disco, "corte", K.perigo, { Size = UDim2.fromScale(0.9, 0.9), ZIndex = 3 })
		local titulo = S.texto(p, "", { Name = "Estado", Position = OFF(130, 64), Size = OFF(W - 152, 30), Font = F.titulo, TextSize = 22, TextColor3 = K.vinho, TextXAlignment = ESQ, TextWrapped = true })
		local texto = S.texto(p, "", { Name = "Conselho", Position = OFF(130, 96), Size = OFF(W - 152, 92), Font = F.maquina, TextSize = 15.5, TextColor3 = K.tinta, TextWrapped = true, TextXAlignment = ESQ, TextYAlignment = TOPO, LineHeight = 1.1 })
		novo("Frame", p, { Position = OFF(24, 196), Size = OFF(W - 48, 1), BackgroundColor3 = K.tintaFraca })
		local mega = novo("Frame", p, { Position = OFF(26, 204), Size = OFF(40, 40), BackgroundTransparency = 1 })
		S.simbolo(mega, "megafone", K.vinho, { Size = UDim2.fromScale(0.9, 0.9) })
		S.texto(p, L("mic_sem"), { Position = OFF(78, 202), Size = OFF(W - 100, 44), Font = F.maquina, TextSize = 14, TextColor3 = K.tintaFraca, TextWrapped = true, TextXAlignment = ESQ })
		local dizia
		function alca.quadro() -- o motivo pode mudar com a folha aberta: a pessoa ligou o microfone do Roblox
			if Voz.como == dizia then return end
			dizia = Voz.como
			corte.Visible = dizia ~= "ligado"
			titulo.Text, texto.Text = L("mic_" .. dizia), conselho(dizia)
			titulo.TextColor3 = dizia == "ligado" and K.tinta or K.vinho
		end
		alca.quadro()
	end)
end
--- botão do HUD ou tecla V
function Pm.alternar()
	if Paineis.qual() == "microfone" then Paineis.fechar("microfone") return end
	if Menus.principalAberto() or Estado.tapado then return end
	if Voz.alternar() then
		Hud.aviso(L("mic_" .. Voz.como))
		Hud.microfone(Voz.como, 0)
	else
		Pm.abrir()
	end
end

function Pm.iniciar() Entrada.aoMicrofone = Pm.alternar end

return Pm

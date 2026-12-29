-- Viajando: a tela entre um servidor e outro (Story: LASTBUS-SALAS). A turma vê o ônibus na estrada enquanto o Roblox troca de servidor; o
-- mesmo desenho segue com ela (SetTeleportGui) e ReplicatedFirst/Chegada o mantém na tela até o outro lado ficar pronto.
local V = { aberta = false }
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Textos = require(Shared:WaitForChild("Textos"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local C, F, novo = S.C, S.F, S.novo
local U2, V2 = UDim2.fromOffset, Vector2.new
local tela, letreiro, carro, desde

local DICAS = {
	"Buzina curta chama. Buzina dupla diz: agora ou nunca.",
	"Quem fica para trás pode ser resgatado na próxima parada.",
	"O especialista faz melhor, mas todo mundo faz tudo.",
	"Se os papéis começaram a voar para trás, ele está perto.",
	"Água na mochila vale mais que sucata no bolso.",
	"Ninguém entra no abrigo sem o ônibus inteiro lá dentro.",
}

local function montar()
	tela = S.tela("LB_Viajando", 80, { cheia = true })
	local f = novo("Frame", tela, { Name = "Fundo", BackgroundColor3 = C.petroleoEscuro, Size = UDim2.fromScale(1, 1), Active = true })
	S.degrade(f, Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 120, 126), 90)
	local v = workspace.CurrentCamera.ViewportSize
	local g, W, H = S.escalado(f, v.X, v.Y, N.aparelho == "toque")
	local meio = H / 2
	novo("ImageLabel", g, { Name = "Logo", Image = S.imagem("logo"), AnchorPoint = V2(0.5, 1), Position = U2(W / 2, meio - 4), Size = U2(300, 150), ScaleType = Enum.ScaleType.Fit })
	local caixa
	caixa, letreiro = S.led(g, { Name = "Letreiro", AnchorPoint = V2(0.5, 0), Position = U2(W / 2, meio + 8), Size = U2(420, 38) }, "", 16)
	-- a estrada: faixa tracejada com o ônibus indo até o abrigo
	local y = meio + 78
	novo("Frame", g, { Name = "Estrada", BackgroundColor3 = C.preto, BackgroundTransparency = 0.45, AnchorPoint = V2(0.5, 0.5), Position = U2(W / 2, y), Size = U2(420, 16) })
	for i = 0, 13 do novo("Frame", g, { Name = "Traco", BackgroundColor3 = C.amarelo, BackgroundTransparency = 0.25, AnchorPoint = V2(0, 0.5), Position = U2(W / 2 - 204 + i * 30, y), Size = U2(16, 2) }) end
	carro = novo("Frame", g, { Name = "Onibus", BackgroundColor3 = C.laranja, AnchorPoint = V2(0.5, 0.5), Position = U2(W / 2 - 180, y - 4), Size = U2(34, 20), ZIndex = 3 })
	S.canto(carro, 5)
	S.icone(carro, "volante", C.tinta, { ZIndex = 4, Size = UDim2.fromOffset(15, 15) })
	S.icone(g, "abrigo", C.papel, { Name = "Abrigo", Position = U2(W / 2 + 192, y - 4), Size = U2(26, 26), ZIndex = 2 })
	S.texto(g, DICAS[1 + math.floor(os.clock()) % #DICAS], { Name = "Dica", Font = F.texto, TextSize = 16, TextColor3 = C.papelSombra, Position = U2(0, y + 22), Size = U2(W, 24) })
end

--- Abre (ou troca o texto).
function V.mostra(texto)
	if not tela or not tela.Parent then montar() end
	V.aberta = true
	tela.Enabled = true
	desde = desde or os.clock()
	letreiro.Text = Textos.semAcento(Textos.maiusculo(texto or "A turma está a caminho"))
	letreiro.TextSize = S.caber(letreiro.Text, 16, F.led, 396, 9)
	pcall(function() game:GetService("TeleportService"):SetTeleportGui(tela) end)
end
function V.some()
	V.aberta, desde = false, nil
	if tela then tela:Destroy() end
	tela = nil
	pcall(function() game:GetService("TeleportService"):SetTeleportGui(nil) end)
end

--- O ônibus anda devagar e nunca chega antes da hora: metade do que falta a cada 6 s.
function V.passo()
	if not V.aberta or not carro then return end
	local k = 1 - 0.5 ^ ((os.clock() - desde) / 6)
	carro.Position = UDim2.new(0, carro.Parent.Estrada.Position.X.Offset - 180 + 340 * k, 0, carro.Position.Y.Offset)
end

return V

-- FACELESS-SISTEMAS: o aparelho do jogador. O botão de pular do Roblox, que nasce depois do HUD, ganha a cara dos outros; e num celular que
-- demorou a carregar os recados chegam todos juntos: um resumo velho não pode cortar nem apagar a abertura.
dofile("tests/dupla.lua")
local Config = require(SHARED.Config)
-- os recados guardados: o Roblox entrega a fila de cada remoto quando o jogo se liga nele
local function resumo(f) return { rodada = { fase = f, n = 1, total = 1, vivos = 1, prazo = 0 }, agora = MOCK_TIME, jogadores = {} } end
local rodar = RODAR_CLIENTE
RODAR_CLIENTE = function()
	local function fila(sinal, itens)
		local ligar = sinal.Connect
		sinal.Connect = function(s, fn)
			local c = ligar(s, fn)
			local l = itens
			itens = {}
			for _, x in ipairs(l) do fn(x) end
			return c
		end
	end
	fila(ctx.remotos.Estado.OnClientEvent, { resumo("ESPERA"), resumo("INTRO") })
	fila(ctx.remotos.Evento.OnClientEvent, { { tipo = "intro", n = 1, s = Config.RODADA.INTRO } })
	rodar()
end
DUPLA.subir({})
local Hud, Camera, Estado = CLI("Hud"), CLI("CameraControle"), CLI("Estado")
for nome, e in pairs(DIAG.falhas) do check(false, "falha no cliente: " .. nome .. ": " .. tostring(e):sub(1, 200)) end
local function escuro() local e = PG:FindFirstChild("Escuro", true) return e and e.BackgroundTransparency or -1 end
for _ = 1, 45 do QUADRO(1 / 30) end
check(Camera.emCena(), "a abertura está no ar")
check(escuro() > 0.9, "a primeira tomada aparece: a tela não fica preta (" .. tostring(escuro()) .. ")")
FIRE(ctx.remotos.Estado.OnClientEvent, resumo("INTRO"))
for _ = 1, 15 do QUADRO(1 / 30) end
check(Camera.emCena() and escuro() > 0.9, "mais um resumo da abertura não muda nada")
FIRE(ctx.remotos.Evento.OnClientEvent, { tipo = "comecou" })
FIRE(ctx.remotos.Estado.OnClientEvent, resumo("JOGANDO"))
for _ = 1, 20 do QUADRO(1 / 30) end
check(not Camera.emCena() and escuro() > 0.9, "o jogo começa às claras")

-- botão de pular: o Roblox cria o dele quando quer
check(not PG:FindFirstChild("Vestido", true), "sem botão do Roblox ainda")
local tg = Instance.new("ScreenGui")
tg.Name = "TouchGui"
tg.Parent = PG
local moldura = Instance.new("Frame")
moldura.Name = "TouchControlFrame"
moldura.Parent = tg
local pulo = Instance.new("ImageButton")
pulo.Name, pulo.Visible, pulo.ImageTransparency, pulo.Size = "JumpButton", true, 0, UDim2.fromOffset(70, 70)
pulo.Parent = moldura
for _ = 1, 6 do QUADRO(1 / 30) end
local v = pulo:FindFirstChild("Vestido")
check(v ~= nil and pulo.ImageTransparency == 1 and pulo.Visible, "o botão de pular ganhou a cara do jogo")
for _ = 1, 6 do QUADRO(1 / 30) end
local n = 0
for _, o in ipairs(pulo:GetChildren()) do if o.Name == "Vestido" then n = n + 1 end end
check(n == 1 and pulo:FindFirstChild("Vestido") == v, "uma vez só")
Hud.montar()
for _ = 1, 6 do QUADRO(1 / 30) end
n = 0
for _, o in ipairs(pulo:GetChildren()) do if o.Name == "Vestido" then n = n + 1 end end
check(n == 1 and pulo:FindFirstChild("Vestido") ~= v, "a tela girou ou o idioma mudou: desenhado de novo, um só")
Hud.ocupar("cabine")
check(not pulo.Visible, "escondido não pula")
pulo.Visible = true -- o Roblox liga o botão de volta sozinho
for _ = 1, 6 do QUADRO(1 / 30) end
check(not pulo.Visible, "e o botão não volta enquanto isso")
Hud.ocupar(nil)
check(pulo.Visible, "saiu: volta a pular")
-- girou no meio da revista: a tela de prender a respiração continua, com o mesmo aviso
local function respira()
	local _, cheia = Hud.telas()
	local g = cheia:FindFirstChild("Respirar")
	local titulo
	for _, o in ipairs(g:GetChildren()) do if o:IsA("TextLabel") and o.Text ~= "" then titulo = titulo or o.Text end end
	return g.Visible, titulo
end
Hud.respirar({ viu = true })
local vis, texto = respira()
Hud.montar()
local vis2, texto2 = respira()
check(vis and vis2 and texto ~= nil and texto2 == texto, "girar o celular não tira a tela de respirar (" .. tostring(texto2) .. ")")
Hud.respirar(nil)
Hud.montar()
check(respira() == false, "e ela não volta depois que a revista acabou")
for nome, e in pairs(DIAG.falhas) do check(false, "falha no cliente: " .. nome .. ": " .. tostring(e):sub(1, 200)) end
FIM()

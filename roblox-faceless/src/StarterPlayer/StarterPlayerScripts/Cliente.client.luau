-- FACELESS: ponto de entrada do cliente (Story: FACELESS-SISTEMAS). Espera o servidor montar o hotel, liga cada módulo num passo protegido
-- (um erro em um não derruba os outros) e roda um só laço por quadro. A câmera tem dono próprio (CameraControle).
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Cam = require(Shared:WaitForChild("Camera"))
local Config = require(Shared:WaitForChild("Config"))
local pasta = script.Parent
local Estado = require(pasta:WaitForChild("Estado"))
local eu = Estado.eu

local diag = { passos = {}, falhas = {}, quadros = 0 }
Estado.diag = diag -- lido pelos testes
local function passo(nome, fn)
	local ok, err = xpcall(fn, function(e) return debug.traceback(tostring(e), 2) end)
	diag.passos[nome] = ok
	if not ok then
		diag.falhas[nome] = err
		warn("[Cliente] " .. nome .. ": " .. tostring(err))
	end
	return ok
end

local remotos = RS:WaitForChild("Remotos", 60)
if not workspace:GetAttribute("ServidorPronto") then workspace:GetAttributeChangedSignal("ServidorPronto"):Wait() end
Estado.modo = workspace:GetAttribute("Modo") or "DEV"

local M = {}
local modulos = { "Compras", "Hud", "CameraControle", "Paineis", "Menus", "Entrada", "Mundo", "LuzesCliente", "Som", "MonstroVisual", "Comodos", "PrimeiraPessoa", "Corpos", "Voz", "Eventos", "Fantasma", "PainelAdmin", "Eco", "Megafone", "PainelMicrofone", "Vitrine", "Radar", "Socorro" }
if Estado.modo == "LOBBY" then table.insert(modulos, "LobbyCliente") end
for _, nome in ipairs(modulos) do passo("ler/" .. nome, function() M[nome] = require(pasta:WaitForChild(nome)) end) end

-- interface: o aparelho (toque, teclado, controle) decide o desenho
local function redesenhar()
	M.Hud.montar()
	M.Menus.refazer()
	M.Eventos.situacao()
	if Estado.modo == "LOBBY" and M.LobbyCliente then M.LobbyCliente.redesenhar() end
end
passo("aparelho", function() M.Entrada.aparelho() end)
passo("som", M.Som and M.Som.iniciar)
passo("hud", M.Hud.montar)
passo("mundo", function() M.Mundo.iniciar(Estado.modo == "LOBBY" and require(Shared:WaitForChild("LobbyDados")) or nil) end)
passo("luzes", M.LuzesCliente and M.LuzesCliente.iniciar)
if M.LuzesCliente and M.Som then M.LuzesCliente.Ar.aoTrovejar = M.Som.trovejar end
passo("camera", M.CameraControle.iniciar)
passo("comodos", M.Comodos and M.Comodos.iniciar)
passo("mao", M.PrimeiraPessoa and M.PrimeiraPessoa.iniciar)
passo("corpos", M.Corpos and M.Corpos.iniciar)
passo("entrada", M.Entrada.iniciar)
passo("eventos", M.Eventos.iniciar)
passo("susto dos admins", function()
	M.Fantasma.iniciar()
	M.PainelAdmin.iniciar()
end)
passo("megafone", function()
	M.Voz.iniciar()
	M.Eco.iniciar()
	M.Megafone.iniciar()
	M.PainelMicrofone.iniciar()
end)
passo("loja", function()
	M.Compras.iniciar()
	M.Vitrine.iniciar()
	M.Radar.iniciar()
	M.Socorro.iniciar()
end)
if Estado.modo == "LOBBY" then passo("lobby", function() M.LobbyCliente.iniciar() end) end

local idioma = Estado.idioma
Estado.ouvir("config", function()
	if Estado.idioma ~= idioma then
		idioma = Estado.idioma
		redesenhar()
	end
end)
Estado.ouvir("entrada", redesenhar)
local tela = workspace.CurrentCamera.ViewportSize
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	local v = workspace.CurrentCamera.ViewportSize
	if v ~= tela and v.X > 50 then
		tela = v
		task.delay(0.15, redesenhar)
	end
end)

-- os resumos primeiro: num aparelho que demorou a carregar chegam todos de uma vez, e um resumo velho cortava a abertura já começada
remotos.Estado.OnClientEvent:Connect(function(r) if type(r) == "table" then Estado.receberResumo(r) end end)
remotos.Evento.OnClientEvent:Connect(function(ev) passo("evento/" .. tostring(type(ev) == "table" and ev.tipo), function() M.Eventos.tratar(ev) end) end)
Estado.pedir("estado")

-- um laço por quadro, depois da câmera; cada parte protegida e com o aviso dado uma vez só
local avisado, lento = {}, 0
local function rodar(nome, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and not avisado[nome] then
		avisado[nome] = true
		diag.falhas["quadro/" .. nome] = err
		warn("[Cliente] quadro/" .. nome .. ": " .. tostring(err))
	end
end
RunService:BindToRenderStep("FacelessQuadro", Enum.RenderPriority.Camera.Value + 3, function(dt)
	diag.quadros = diag.quadros + 1
	rodar("entrada", M.Entrada.quadro, dt)
	rodar("fantasma", M.Fantasma.passo)
	if not Estado.tapado then -- com a câmera na caixa preta do susto, o hotel fica como está
		rodar("mundo", M.Mundo.passo, dt)
		rodar("luzes", M.LuzesCliente.passo, dt)
	end
	if Estado.modo ~= "LOBBY" then
		rodar("monstro", M.MonstroVisual.passo, dt)
		rodar("comodos", M.Comodos.passo, dt)
	else
		rodar("lobby", M.LobbyCliente.passo, dt)
	end
	rodar("voz", M.Voz.passo)
	rodar("megafone", M.Megafone.passo)
	rodar("eco", M.Eco.passo)
	rodar("corpos", M.Corpos.passo, dt)
	rodar("som", M.Som.passo, dt, M.LuzesCliente._lista)
	local C = M.CameraControle
	rodar("hud", M.Hud.passo, dt, { perigo = Cam.vinheta(C.dist, C.estadoDele, Config.CAMERA), ar = Estado.meu("Ar", 100) })
	rodar("radar", M.Radar.passo, dt)
	rodar("compras", M.Compras.passo)
	rodar("socorro", M.Socorro.passo)
	rodar("paineis", M.Paineis.passo, dt)
	rodar("menus", M.Menus.passo, os.clock())
	lento = lento + dt
	if lento >= 0.1 then
		lento = 0
		rodar("hud10", M.Hud.atualizar)
	end
	Estado.passo()
	Estado.medir(dt)
end)
eu:SetAttribute("ClientePronto", true) -- só neste aparelho: a tela de carregamento sai

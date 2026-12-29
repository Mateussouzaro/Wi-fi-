-- LAST BUS: ponto de entrada do aparelho (Story: LASTBUS-CLIENTE). Espera o servidor montar a viagem, liga cada módulo num passo protegido (um
-- erro em um não derruba os outros) e roda um só laço por quadro, com o que é lento em ritmo próprio.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local pasta = script.Parent
local Nucleo = require(pasta:WaitForChild("Nucleo"))
local N = Nucleo

local diag = { passos = {}, falhas = {}, quadros = 0 }
N.diag = diag -- lido pelos testes
local function passo(nome, fn, ...)
	local args = { ... }
	local ok, err = xpcall(function() return fn(table.unpack(args)) end, function(e) return debug.traceback(tostring(e), 2) end)
	diag.passos[nome] = ok
	if not ok then
		diag.falhas[nome] = err
		warn("[Cliente] " .. nome .. ": " .. tostring(err))
	end
	return ok
end

if not workspace:GetAttribute("ServidorPronto") then workspace:GetAttributeChangedSignal("ServidorPronto"):Wait() end

local M = {}
for _, nome in ipairs({ "Estilo", "Entrada", "Piloto", "Direcao", "Passageiro", "Camera", "Corpos", "OnibusVisual", "TornadoVisual", "Pecas", "Detalhe", "LuzesVisual", "EstragoVisual", "ClimaVisual", "Interacao", "Radar",
	"Hud", "HudMotorista", "Paineis", "OnibusTelas", "Portas", "Som", "Cenas", "Eventos" }) do
	passo("ler/" .. nome, function() M[nome] = require(pasta:WaitForChild(nome)) end)
end

N.verAparelho()
N.escondido = true
M.OnibusTelas.luzes = M.HudMotorista.luzes
M.Estilo.aoClicar = function() M.Som.tocar("clique") end

local function redesenhar()
	passo("desenhar/hud", M.Hud.redesenhar)
	passo("desenhar/motorista", M.HudMotorista.redesenhar)
	passo("desenhar/paineis", M.Paineis.redesenhar)
end
passo("som", M.Som.iniciar)
for _, nome in ipairs({ "Entrada", "Piloto", "Direcao", "Passageiro", "Camera", "Corpos", "Interacao", "Hud", "HudMotorista", "Paineis", "Eventos" }) do passo("ligar/" .. nome, M[nome].iniciar) end
redesenhar()

-- partida nova: mapa, ônibus e céu são outros
local function recomecou()
	for _, nome in ipairs({ "Piloto", "EstragoVisual", "ClimaVisual", "Portas", "Som", "Eventos" }) do passo("zerar/" .. nome, M[nome].zerar) end
end
N.estado:GetAttributeChangedSignal("Semente"):Connect(recomecou)

-- tela girou, mudou de tamanho ou de aparelho
local tela = workspace.CurrentCamera.ViewportSize
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	local v = workspace.CurrentCamera.ViewportSize
	if v ~= tela and v.X > 50 then
		tela = v
		task.delay(0.15, redesenhar)
	end
end)

N.remotos.Evento.OnClientEvent:Connect(function(ev) passo("evento/" .. tostring(type(ev) == "table" and ev.t), M.Eventos.tratar, ev) end)

-- abertura
M.Paineis.abrir("abertura")
M.Camera.cena = M.Cenas.abertura()

-- laço ------------------------------------------------------------------------------------------------------------------------
local avisado = {}
local function rodar(nome, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and not avisado[nome] then
		avisado[nome] = true
		diag.falhas["quadro/" .. nome] = err
		warn("[Cliente] quadro/" .. nome .. ": " .. tostring(err))
	end
end
-- o que não precisa de todo quadro: { intervalo, nome, função }. As fases diferentes espalham o trabalho
local LENTOS = {
	{ 0.1, "onibus10", M.OnibusVisual.lento },
	{ 0.1, "interacao", M.Interacao.passo },
	{ 0.1, "hud", M.Hud.passo },
	{ 0.1, "motorista", M.HudMotorista.passo },
	{ 0.1, "eventos", M.Eventos.passo },
	{ 0.1, "telas", M.OnibusTelas.passo },
	{ 0.2, "luzes", M.LuzesVisual.passo },
	{ 0.25, "estrago", M.EstragoVisual.passo },
	{ 0.25, "paineis", M.Paineis.passo },
	{ 0.5, "pecas", M.Pecas.passo },
	{ 0.5, "detalhe", M.Detalhe.passo },
	{ 0.5, "aparelho", function() if N.verAparelho() then redesenhar() end end },
}
for i, l in ipairs(LENTOS) do l.t = l[1] - (i % 6) * 0.016 end

RunService:BindToRenderStep("LastBus", Enum.RenderPriority.Camera.Value + 3, function(dt)
	diag.quadros = diag.quadros + 1
	rodar("nucleo", N.passo, dt)
	rodar("entrada", M.Entrada.passo)
	rodar("passageiro", M.Passageiro.passo, dt)
	rodar("camera", M.Camera.passo, dt)
	rodar("onibus", M.OnibusVisual.passo, dt)
	rodar("tornado", M.TornadoVisual.passo, dt)
	rodar("clima", M.ClimaVisual.passo, dt)
	rodar("destrocos", M.EstragoVisual.quadro, dt)
	rodar("portas", M.Portas.passo, dt)
	for _, l in ipairs(LENTOS) do
		l.t = l.t + dt
		if l.t >= l[1] then
			rodar(l[2], l[3], l.t)
			l.t = 0
		end
	end
	rodar("marcas", M.Hud.quadro)
	rodar("bordas", M.Hud.bordas, dt)
	rodar("som", M.Som.passo, dt)
end)
N.eu:SetAttribute("ClientePronto", true) -- só neste aparelho

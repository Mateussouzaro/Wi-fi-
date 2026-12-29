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

-- Dois modos (atributo workspace.Modo): TERMINAL = o lobby com as salas; VIAGEM = a partida. No Studio o mesmo servidor passa de um para o outro.
local M = {}
for _, nome in ipairs({ "Estilo", "Entrada", "Piloto", "Direcao", "Passageiro", "Camera", "Corpos", "OnibusVisual", "TornadoVisual", "Pecas", "Detalhe", "LuzesVisual", "EstragoVisual", "ClimaVisual", "Interacao",
	"Gente", "Radar", "Hud", "HudMotorista", "Paineis", "OnibusTelas", "Portas", "Som", "Boiada", "Tornadinho", "Engenhocas", "Cenas", "Eventos", "Viajando", "TerminalCena", "TerminalPaineis", "Terminal" }) do
	passo("ler/" .. nome, function() M[nome] = require(pasta:WaitForChild(nome)) end)
end

local modo = workspace:GetAttribute("Modo") or "VIAGEM"
N.verAparelho()
N.escondido = true
M.OnibusTelas.luzes = M.HudMotorista.luzes
M.Piloto.bois = M.Boiada.frente
M.Piloto.andando = M.Gente.frente
M.Hud.gente, M.Radar.gente = M.Gente.marcas, M.Gente.marcas
M.Estilo.aoClicar = function() M.Som.tocar("clique") end

local function redesenhar()
	if modo == "TERMINAL" then
		passo("desenhar/terminal", M.Terminal.redesenhar)
	else
		passo("desenhar/hud", M.Hud.redesenhar)
		passo("desenhar/motorista", M.HudMotorista.redesenhar)
	end
	passo("desenhar/paineis", M.Paineis.redesenhar)
end
local function ligar(nomes)
	for _, nome in ipairs(nomes) do passo("ligar/" .. nome, M[nome].iniciar) end
end
local DA_VIAGEM = { "Piloto", "Direcao", "Passageiro", "Hud", "HudMotorista", "Eventos" }

-- partida nova: mapa, ônibus e céu são outros
local function recomecou()
	if modo == "TERMINAL" then return end
	for _, nome in ipairs({ "Piloto", "EstragoVisual", "ClimaVisual", "Portas", "Som", "Boiada", "Gente", "Tornadinho", "Engenhocas", "Eventos" }) do passo("zerar/" .. nome, M[nome].zerar) end
end

passo("som", M.Som.iniciar)
ligar({ "Entrada", "Camera", "Interacao", "Paineis", "Corpos" })
if modo == "TERMINAL" then
	redesenhar()
	ligar({ "Terminal" })
	redesenhar()
else
	ligar(DA_VIAGEM)
	redesenhar()
	if N.meu("DaSala") then -- a turma já se juntou no terminal: direto para o ônibus, sem a abertura
		passo("entrar", M.Eventos.daSala)
	else
		M.Paineis.abrir("abertura")
		M.Camera.cena = M.Cenas.abertura()
		N.eu:GetAttributeChangedSignal("DaSala"):Connect(function() -- o servidor leu a bagagem depois de eu ligar
			if N.painel == "abertura" then passo("entrar", M.Eventos.daSala) end
		end)
	end
end
N.estado:GetAttributeChangedSignal("Semente"):Connect(recomecou)
workspace:GetAttributeChangedSignal("Modo"):Connect(function()
	if modo ~= "TERMINAL" or workspace:GetAttribute("Modo") ~= "VIAGEM" then return end
	passo("encerrar/terminal", M.Terminal.encerrar)
	modo = "VIAGEM"
	ligar(DA_VIAGEM)
	redesenhar()
	recomecou()
	passo("entrar", M.Eventos.entrar)
end)

-- tela girou, mudou de tamanho ou de aparelho
local tela = workspace.CurrentCamera.ViewportSize
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	local v = workspace.CurrentCamera.ViewportSize
	if v ~= tela and v.X > 50 then
		tela = v
		task.delay(0.15, redesenhar)
	end
end)

N.remotos.Evento.OnClientEvent:Connect(function(ev)
	passo("evento/" .. tostring(type(ev) == "table" and ev.t), modo == "TERMINAL" and M.Terminal.tratar or M.Eventos.tratar, ev)
end)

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
-- o que não precisa de todo quadro: { intervalo, nome, função[, só neste modo] }. As fases diferentes espalham o trabalho
local LENTOS = {
	{ 0.1, "onibus10", M.OnibusVisual.lento, "VIAGEM" },
	{ 0.1, "interacao", M.Interacao.passo },
	{ 0.1, "hud", M.Hud.passo, "VIAGEM" },
	{ 0.1, "motorista", M.HudMotorista.passo, "VIAGEM" },
	{ 0.1, "eventos", M.Eventos.passo, "VIAGEM" },
	{ 0.1, "telas", M.OnibusTelas.passo, "VIAGEM" },
	{ 0.1, "terminal", M.Terminal.passo, "TERMINAL" },
	{ 0.2, "salas", M.TerminalCena.passo, "TERMINAL" },
	{ 0.2, "luzes", M.LuzesVisual.passo },
	{ 0.25, "estrago", M.EstragoVisual.passo, "VIAGEM" },
	{ 0.25, "paineis", M.Paineis.passo },
	{ 0.5, "pecas", M.Pecas.passo },
	{ 0.5, "detalhe", M.Detalhe.passo },
	{ 0.5, "aparelho", function() if N.verAparelho() then redesenhar() end end },
}
for i, l in ipairs(LENTOS) do l.t = l[1] - (i % 6) * 0.016 end

RunService:BindToRenderStep("LastBus", Enum.RenderPriority.Camera.Value + 3, function(dt)
	diag.quadros = diag.quadros + 1
	local viagem = modo == "VIAGEM"
	rodar("nucleo", N.passo, dt)
	rodar("entrada", M.Entrada.passo)
	if viagem then rodar("passageiro", M.Passageiro.passo, dt) else rodar("terminal", M.Terminal.quadro, dt) end
	rodar("camera", M.Camera.passo, dt)
	if viagem then rodar("onibus", M.OnibusVisual.passo, dt) end
	rodar("tornado", M.TornadoVisual.passo, dt)
	if viagem then
		rodar("clima", M.ClimaVisual.passo, dt)
		rodar("destrocos", M.EstragoVisual.quadro, dt)
		rodar("boiada", M.Boiada.passo, dt)
		rodar("gente", M.Gente.passo, dt)
		rodar("tornadinho", M.Tornadinho.passo, dt)
		rodar("portas", M.Portas.passo, dt)
		rodar("engenhocas", M.Engenhocas.passo, dt)
		rodar("viajando", M.Viajando.passo)
	end
	for _, l in ipairs(LENTOS) do
		l.t = l.t + dt
		if l.t >= l[1] then
			if not l[4] or l[4] == modo then rodar(l[2], l[3], l.t) end
			l.t = 0
		end
	end
	if viagem then
		rodar("marcas", M.Hud.quadro)
		rodar("bordas", M.Hud.bordas, dt)
	end
	rodar("som", M.Som.passo, dt)
end)
N.eu:SetAttribute("ClientePronto", true) -- só neste aparelho

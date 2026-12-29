-- Aparelho de mentira (Story: FACELESS-SISTEMAS): depois de comum.lua, dá ao código do cliente um jogador local, câmera, PlayerGui, entrada,
-- TweenService que chega na hora, relógio próprio e uma agenda para task.*. CLI(nome) carrega um módulo do cliente; QUADRO(dt) passa um quadro
-- (BindToRenderStep por prioridade, com a câmera "do Roblox" no meio); LIGAR_REMOTOS() entrega as mensagens entre servidor e cliente.
local larguras = dofile("tests/larguras_fontes.lua")
RELOGIO = 100
os.clock = function() return RELOGIO end
tick = os.clock

-- agenda: spawn roda já; wait e delay continuam em QUADRO/PASSAR
local fila = {}
local function continuar(co, ...)
	local ok, r = coroutine.resume(co, ...)
	if not ok then error(debug.traceback(co, tostring(r)), 0) end
	if coroutine.status(co) ~= "dead" then table.insert(fila, { t = RELOGIO + (r or 0), co = co }) end
end
task.spawn = function(f, ...)
	if type(f) == "thread" then continuar(f, ...) return f end
	local co = coroutine.create(f)
	continuar(co, ...)
	return co
end
task.defer = task.spawn
task.delay = function(s, f, ...) table.insert(fila, { t = RELOGIO + (s or 0), f = f, a = { ... } }) end
task.wait = function(s)
	if not coroutine.isyieldable() then return s or 0 end
	coroutine.yield(s or 0)
	return s or 0
end
task.cancel = function() end
wait = task.wait
local function agenda()
	local l = fila
	fila = {}
	for _, x in ipairs(l) do
		if x.t > RELOGIO then table.insert(fila, x) elseif x.co then continuar(x.co) else x.f(table.unpack(x.a)) end
	end
end

local function P(o) return rawget(o, "_p") end
Players = game:GetService("Players")
EU = NOVO_JOGADOR(501, "Bia")
P(Players).LocalPlayer = EU
P(Players).MaxPlayers = 10
MOCK_VOZ = nil -- a conta tem voz? true | false; nil = o Roblox não responde
rawset(game:GetService("VoiceChatService"), "IsVoiceEnabledForUserIdAsync", function(_, id)
	if MOCK_VOZ == nil or id ~= EU.UserId then error("Voice chat is not enabled", 2) end
	return MOCK_VOZ
end)
P(EU).LocaleId = MOCK_LOCAL or "pt-br"
P(EU).CameraMode, P(EU).CameraMinZoomDistance, P(EU).CameraMaxZoomDistance = "CameraMode.Classic", 0.5, 128
PG = Instance.new("PlayerGui")
PG.Name = "PlayerGui"
PG.Parent = EU
local PS = Instance.new("PlayerScripts")
PS.Name = "PlayerScripts"
PS.Parent = EU
CAM = Instance.new("Camera")
P(CAM).CFrame, P(CAM).Focus, P(CAM).FieldOfView, P(CAM).CameraType, P(CAM).ViewportSize = CFrame.new(0, 5, 40), CFrame.new(0, 5, 40), 70, "CameraType.Custom", Vector2.new(800, 360)
CAM.Parent = workspace
P(workspace).CurrentCamera = CAM

-- entrada, guia e tela
UIS, GUIS, RUN = game:GetService("UserInputService"), game:GetService("GuiService"), game:GetService("RunService")
P(UIS).PreferredInput, P(UIS).TouchEnabled, P(UIS).KeyboardEnabled, P(UIS).MouseEnabled, P(UIS).GamepadEnabled = "PreferredInput.Touch", true, false, false, false
P(UIS).MouseBehavior, P(UIS).MouseIconEnabled = "MouseBehavior.Default", true
MOUSE_DELTA = Vector2.new(0, 0)
rawset(UIS, "GetMouseDelta", function() return MOUSE_DELTA end)
rawset(UIS, "IsKeyDown", function() return false end)
rawset(UIS, "GetStringForKeyCode", function(_, k) return (tostring(k):gsub("KeyCode%.", "")) end)
rawset(GUIS, "GetGuiInset", function() return Vector2.new(0, 58), Vector2.new(0, 0) end)
P(GUIS).ReducedMotionEnabled = false
rawset(game:GetService("TextService"), "GetTextSize", function(_, texto, tam, fonte)
	local l, w = larguras[(tostring(fonte):gsub("Font%.", ""))] or larguras.JosefinSans, 0
	for _, c in utf8.codes(texto) do w = w + (l[c] or 0.5) end
	return Vector2.new(w * tam, tam)
end)
rawset(game:GetService("TweenService"), "Create", function(_, o, _, alvo)
	local fim = Instance.new("BindableEvent")
	return { Play = function() for k, v in pairs(alvo) do o[k] = v end FIRE(fim.Event) end, Cancel = function() end, Completed = fim.Event }
end)
SONS_TOCADOS = {}
rawset(game:GetService("SoundService"), "PlayLocalSound", function(_, s) table.insert(SONS_TOCADOS, s.Name) end)

-- quadros
local passos = {}
rawset(RUN, "BindToRenderStep", function(_, nome, prio, fn) passos[nome] = { p = type(prio) == "table" and prio.Value or prio, fn = fn, nome = nome } end)
rawset(RUN, "UnbindFromRenderStep", function(_, nome) passos[nome] = nil end)
rawset(RUN, "IsClient", function() return true end)
CAMERA_DO_ROBLOX = nil -- function(dt): o que o PlayerModule faria (nil = segue a cabeça olhando para onde a câmera já olhava)
local function cameraPadrao()
	if P(CAM).CameraType ~= "CameraType.Custom" then return end
	local ch = EU.Character
	local h = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not h then return end
	local off = P(hum).CameraOffset or Vector3.new()
	P(CAM).CFrame = CFrame.new(h.Position + Vector3.new(0, 1.5, 0) + off) * CAM.CFrame.Rotation
	P(CAM).Focus = CFrame.new(h.Position + Vector3.new(0, 1.5, 0))
end
--- passa um quadro
function QUADRO(dt)
	dt = dt or 1 / 60
	RELOGIO = RELOGIO + dt
	local l = {}
	for _, x in pairs(passos) do table.insert(l, x) end
	table.sort(l, function(a, b) if a.p ~= b.p then return a.p < b.p end return a.nome < b.nome end)
	local feito = false
	for _, x in ipairs(l) do
		if x.p > 200 and not feito then
			feito = true
			(CAMERA_DO_ROBLOX or cameraPadrao)(dt)
		end
		x.fn(dt)
	end
	FIRE(RUN.RenderStepped, dt)
	FIRE(RUN.Stepped, RELOGIO, dt)
	FIRE(RUN.Heartbeat, dt)
	agenda()
end
function PASSAR(s, dt) for _ = 1, math.max(1, math.floor(s / (dt or 1 / 30) + 0.5)) do QUADRO(dt or 1 / 30) end end
PASSOS_DE_QUADRO = passos

-- módulos do cliente
PASTA_CLIENTE = Instance.new("Folder")
PASTA_CLIENTE.Name = "StarterPlayerScripts"
PASTA_CLIENTE.Parent = PS
for _, n in ipairs(LISTA["StarterPlayer/StarterPlayerScripts"] or {}) do
	if n ~= "Cliente" and n ~= "RbxCharacterSounds" then MODULE(PASTA_CLIENTE, n, "tests/_lua/StarterPlayer/StarterPlayerScripts/" .. n .. ".lua") end
end
function CLI(nome) return require(PASTA_CLIENTE[nome]) end
--- roda o ponto de entrada (Cliente.client.luau)
function RODAR_CLIENTE()
	local s = Instance.new("LocalScript")
	s.Name = "Cliente"
	s.Parent = PASTA_CLIENTE
	coroutine.wrap(function() RUNSCRIPT("tests/_lua/StarterPlayer/StarterPlayerScripts/Cliente.lua", s) end)()
end

--- aparelho: "toque" | "teclado" | "controle", com o tamanho da tela
function APARELHO(qual, W, H, topo)
	P(UIS).PreferredInput = ({ toque = "PreferredInput.Touch", teclado = "PreferredInput.KeyboardAndMouse", controle = "PreferredInput.Gamepad" })[qual]
	P(UIS).TouchEnabled, P(UIS).MouseEnabled, P(UIS).KeyboardEnabled, P(UIS).GamepadEnabled = qual == "toque", qual == "teclado", qual == "teclado", qual == "controle"
	P(CAM).ViewportSize = Vector2.new(W, H)
	AREA = { W, H, topo or 58 }
	for _, g in ipairs(PG:GetChildren()) do if g.ClassName == "ScreenGui" then MEDIR(g) end end
end
--- AbsoluteSize de uma ScreenGui conforme a tela
function MEDIR(g)
	local a = AREA or { 800, 360, 58 }
	local cheia = tostring(P(g).ScreenInsets):find("None")
	P(g).AbsoluteSize = Vector2.new(a[1] - (cheia and 0 or 2 * (a.lado or 0)), a[2] - (cheia and 0 or a[3]))
end
local novoAntes = Instance.new
Instance.new = function(c, pai)
	local o = novoAntes(c, pai)
	if c == "ScreenGui" then MEDIR(o) end
	return o
end

--- evento de tecla/toque: ENTRADA(true|false, "E") ou ENTRADA(true, nil, "Touch"); processado = o Roblox já usou
function ENTRADA(comecou, tecla, tipo, processado, obj)
	local i = obj or { KeyCode = tecla and Enum.KeyCode[tecla] or Enum.KeyCode.Unknown, UserInputType = Enum.UserInputType[tipo or (tecla and tecla:find("^Button") and "Gamepad1") or "Keyboard"], Position = Vector3.new(400, 200, 0), Delta = Vector3.new() }
	FIRE(comecou and UIS.InputBegan or UIS.InputEnded, i, processado == true)
	return i
end

--- liga os remotos do servidor (ctx.remotos) a este cliente
function LIGAR_REMOTOS(remotos, aoEvento)
	rawset(remotos.Evento, "FireClient", function(_, plr, ev)
		if aoEvento then aoEvento(plr, ev) end
		if plr == EU then FIRE(remotos.Evento.OnClientEvent, ev) end
	end)
	rawset(remotos.Evento, "FireAllClients", function(_, ev)
		if aoEvento then aoEvento("todos", ev) end
		FIRE(remotos.Evento.OnClientEvent, ev)
	end)
	rawset(remotos.Estado, "FireAllClients", function(_, r) ESTADO = r FIRE(remotos.Estado.OnClientEvent, r) end)
	rawset(remotos.Acao, "FireServer", function(_, ...) FIRE(remotos.Acao.OnServerEvent, EU, ...) end)
	rawset(remotos.Olhar, "FireServer", function(_, ...) FIRE(remotos.Olhar.OnServerEvent, EU, ...) end)
end

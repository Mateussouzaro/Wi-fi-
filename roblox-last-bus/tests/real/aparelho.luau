-- Aparelho de verdade (Story: LASTBUS-REAL): os módulos do cliente, colados pela ferramenta no lugar da marca abaixo (cada um como função que recebe
-- os dublês), rodam no motor do Roblox com objetos reais: interface, luz, som, partícula, câmera e juntas. Dublês só para o que um servidor não tem:
-- LocalPlayer, entrada, laço de desenho, tamanho de tela e o cálculo de posição da interface. Não prova: a imagem final, o dedo e o som.
local FONTES = {}
--@CLIENTE

AREA = { 873, 393, 58 }
PEDIDOS, PASSOS_DE_QUADRO = {}, {}
TELA_MUDOU = SINAL()
function HORA() return MOCK_TIME end
--- tamanho da tela inteira ou da parte que uma ScreenGui ocupa
function TELA(gui)
	local cheia = not gui or gui.ScreenInsets == Enum.ScreenInsets.None or gui.ScreenInsets == Enum.ScreenInsets.DeviceSafeInsets
	return Vector2.new(AREA[1], AREA[2] - (cheia and 0 or AREA[3]))
end
--- onde a interface poria este objeto (o servidor não calcula): posição e tamanho em pontos da tela
function CAIXA(o)
	local pai = o.Parent
	if o:IsA("ScreenGui") then return 0, 0, TELA(o).X, TELA(o).Y, 1 end
	if not pai or not (pai:IsA("GuiObject") or pai:IsA("ScreenGui")) then return 0, 0, AREA[1], AREA[2], 1 end
	local x, y, w, h, k = CAIXA(pai)
	local meu = o:FindFirstChildOfClass("UIScale")
	local kk = k * (meu and meu.Scale or 1)
	local W, H = w * o.Size.X.Scale * kk / k + o.Size.X.Offset * kk, h * o.Size.Y.Scale * kk / k + o.Size.Y.Offset * kk
	return x + w * o.Position.X.Scale + o.Position.X.Offset * k - W * o.AnchorPoint.X, y + h * o.Position.Y.Scale + o.Position.Y.Offset * k - H * o.AnchorPoint.Y, W, H, kk
end
function POSICAO(o) local x, y = CAIXA(o) return Vector2.new(x, y) end
function TAMANHO(o) local _, _, w, h = CAIXA(o) return Vector2.new(w, h) end
local ouvintes = {} -- chave forte: a referência de um objeto do motor some da memória mesmo com o objeto vivo
--- evento de um botão: liga no motor (que confere o nome) e guarda para o teste apertar
function LIGA(b, evento, f)
	ouvintes[b] = ouvintes[b] or {}
	ouvintes[b][evento] = ouvintes[b][evento] or {}
	table.insert(ouvintes[b][evento], f)
	return b[evento]:Connect(f)
end
APAR = {
	le = function(o, prop) return o[prop] end,
	aperta = function(b, evento, ...) for _, f in ipairs(table.clone(ouvintes[b] and ouvintes[b][evento] or {})) do f(...) end end,
	juntas = function() end, -- o motor resolve
}
UIS = { InputBegan = SINAL(), InputEnded = SINAL(), InputChanged = SINAL(), WindowFocusReleased = SINAL(), WindowFocused = SINAL(), MouseBehavior = Enum.MouseBehavior.Default, MouseIconEnabled = true,
	GetMouseDelta = function() return Vector2.zero end, IsKeyDown = function(_, k) return NO_FUNDO(k) end, GetFocusedTextBox = function() return nil end,
	GetStringForKeyCode = function(_, k) return k.Name end, GetPropertyChangedSignal = function() return SINAL() end, GetLastInputType = function() return Enum.UserInputType.None end }
GUIS = { ReducedMotionEnabled = false, TouchControlsEnabled = true, TopbarInset = Rect.new(120, 0, 853, 58), GetGuiInset = function() return Vector2.new(0, AREA[3]), Vector2.zero end,
	IsTenFootInterface = function() return false end, GetPropertyChangedSignal = function() return SINAL() end, MenuOpened = SINAL(), MenuClosed = SINAL() }
RUN = { Heartbeat = SINAL(), RenderStepped = SINAL(), Stepped = SINAL(), IsClient = function() return true end, IsServer = function() return false end, IsStudio = function() return false end,
	BindToRenderStep = function(_, nome, prio, fn) PASSOS_DE_QUADRO[nome] = { p = prio, fn = fn, nome = nome } end, UnbindFromRenderStep = function(_, nome) PASSOS_DE_QUADRO[nome] = nil end }
PLAYERS_ADDED, PLAYERS_REMOVING = SINAL(), SINAL()
local SERVICOS = {
	UserInputService = UIS, GuiService = GUIS, RunService = RUN,
	Players = TROCAR(game:GetService("Players"), { MaxPlayers = 12, PlayerAdded = PLAYERS_ADDED, PlayerRemoving = PLAYERS_REMOVING, GetPlayers = function() return table.clone(JOGADORES) end,
		GetPlayerByUserId = function(_, id) for _, p in ipairs(JOGADORES) do if p.UserId == id then return p end end return nil end }, { "LocalPlayer" }),
	ReplicatedStorage = TROCAR(RS, { Remotos = REMOTOS, WaitForChild = function(_, n, s) if n == "Remotos" then return REMOTOS end return RS:WaitForChild(n, s or 20) end,
		FindFirstChild = function(_, n, r) if n == "Remotos" then return REMOTOS end return RS:FindFirstChild(n, r) end }),
	ContentProvider = { PreloadAsync = function() end },
	TweenService = { Create = function(_, o, info, alvo) -- chega na hora; o motor confere as propriedades
		game:GetService("TweenService"):Create(o, info, alvo):Destroy()
		local fim = SINAL()
		return { Play = function() for k, v in pairs(alvo) do o[k] = v end fim:Fire() end, Cancel = function() end, Pause = function() end, Destroy = function() end, Completed = fim }
	end },
}
function REMOTOS:FindFirstChild(n) return rawget(self, n) end
REMOTOS.WaitForChild = REMOTOS.FindFirstChild
function REMOTOS.Acao:FireServer(nome, a, b)
	table.insert(PEDIDOS, { nome, a, b })
	self.OnServerEvent:Fire(EU, nome, a, b)
end
function REMOTOS.Passo:FireServer(x, z, g) self.OnServerEvent:Fire(EU, x, z, g) end

local JOGO = TROCAR(game, { GetService = function(_, n) return SERVICOS[n] or game:GetService(n) end })
local prontos = {}
local PASTA = setmetatable({}, { __index = function(_, k)
	if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) return { modulo = n } end end
	return { modulo = k }
end })
local CONTROLES = { GetControls = function() return { GetMoveVector = function() return MOVER end } end }
local function exigir(x)
	if type(x) ~= "table" then
		if x.Name == "PlayerModule" then return CONTROLES end
		return require(x)
	end
	local n = x.modulo
	if prontos[n] == nil then prontos[n] = FONTES[n](JOGO, { Name = n, Parent = PASTA }, exigir, OS_DE_MENTIRA, TAREFA) or true end
	return prontos[n]
end
function CLI(nome) return exigir({ modulo = nome }) end
function RODAR_CLIENTE()
	TAREFA.spawn(function() FONTES.Cliente(JOGO, { Name = "Cliente", Parent = PASTA }, exigir, OS_DE_MENTIRA, TAREFA) end)
	return CLI("Nucleo").diag
end

function LIGAR_APARELHO(plr, qual, W, A, topo)
	EU = plr
	SERVICOS.Players.LocalPlayer = plr
	for _, n in ipairs({ "PlayerGui", "PlayerScripts" }) do
		local f = Instance.new("Folder")
		f.Name = n
		f.Parent = PASTAS[plr]
	end
	PG = plr:FindFirstChild("PlayerGui")
	local pm = Instance.new("Folder")
	pm.Name = "PlayerModule"
	pm.Parent = plr:FindFirstChild("PlayerScripts")
	CAM = Instance.new("Camera")
	CAM.CFrame, CAM.Focus = CFrame.new(0, 8, 30), CFrame.new(0, 5, 40)
	CAM.Parent = workspace
	workspace.CurrentCamera = CAM
	APARELHO(qual or "toque", W or 873, A or 393, topo)
	return plr
end
function APARELHO(qual, W, A, topo)
	UIS.PreferredInput = ({ toque = Enum.PreferredInput.Touch, teclado = Enum.PreferredInput.KeyboardAndMouse, controle = Enum.PreferredInput.Gamepad })[qual]
	UIS.TouchEnabled, UIS.MouseEnabled, UIS.KeyboardEnabled, UIS.GamepadEnabled = qual == "toque", qual == "teclado", qual == "teclado", qual == "controle"
	AREA = { W, A, topo or AREA[3] }
	GUIS.TopbarInset = Rect.new(120, 0, W - 20, AREA[3])
	TELA_MUDOU:Fire()
end

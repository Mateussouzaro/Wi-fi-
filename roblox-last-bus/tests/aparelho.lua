-- Aparelho do simulador (Story: LASTBUS-TESTES). dofile depois de tests/comum.lua e tests/palco.lua. As funções que os testes usam estão em
-- tests/aparelho_comum.lua.
local larguras = dofile("tests/larguras_fontes.lua")
local function P(o) return rawget(o, "_p") end

-- enums com nome, como os de verdade: Enum.KeyCode.E.Name == "E"
local cacheEnum = {}
local function item(tipo, nome)
	local k = tipo .. "." .. nome
	return k
end
getmetatable("").__index = function(s, k)
	if k == "Name" then return (s:gsub("^%a+%.", "")) end
	if k == "Value" then return 0 end
	return string[k]
end

-- math.noise: ruído de valor suave em [-0.5, 0.5], sempre igual para a mesma entrada (0 nos inteiros não é garantido, como no Perlin)
if not math.noise then
	local function h(i, j, k)
		local n = math.sin(i * 127.1 + j * 311.7 + k * 74.7) * 43758.5453
		return n - math.floor(n)
	end
	math.noise = function(x, y, z)
		y, z = y or 0, z or 0
		local i, j, k = math.floor(x), math.floor(y), math.floor(z)
		local function s(t) return t * t * (3 - 2 * t) end
		local u, v, w = s(x - i), s(y - j), s(z - k)
		local function m(a, b, t) return a + (b - a) * t end
		local r = m(m(m(h(i, j, k), h(i + 1, j, k), u), m(h(i, j + 1, k), h(i + 1, j + 1, k), u), v), m(m(h(i, j, k + 1), h(i + 1, j, k + 1), u), m(h(i, j + 1, k + 1), h(i + 1, j + 1, k + 1), u), v), w)
		return r - 0.5
	end
end

-- membros de cada classe segundo a lista oficial (tools/lint_api.py --gerar): escrever ou ler outro nome é erro, como no Roblox
for classe, nomes in pairs(dofile("tests/membros_api.lua")) do
	VALID[classe] = VALID[classe] or {}
	for n in nomes:gmatch("%S+") do VALID[classe][n] = true end
	for _, n in ipairs({ "Name", "Parent", "ClassName" }) do VALID[classe][n] = true end
end
-- padrões do motor que os módulos leem antes de escrever
local novaTextura = Instance.new
Instance.new = function(c, pai)
	local o = novaTextura(c, pai)
	if c == "Texture" then local p = P(o) p.OffsetStudsU, p.OffsetStudsV, p.StudsPerTileU, p.StudsPerTileV = 0, 0, 2, 2 end
	if c == "Part" or c == "MeshPart" then P(o).AssemblyAngularVelocity = Vector3.new() end
	if c == "Frame" or c == "TextButton" or c == "TextLabel" or c == "ImageLabel" or c == "ImageButton" or c == "ScrollingFrame" or c == "CanvasGroup" then P(o).Position, P(o).Size = UDim2.new(), UDim2.new() end
	if c == "Sound" then P(o).TimeLength, P(o).Volume, P(o).PlaybackSpeed = 0, 0.5, 1 end
	return o
end
METODO(workspace, "BulkMoveTo", function(_, partes, cfs) for i, p in ipairs(partes) do p.CFrame = cfs[i] end end)

UIS, GUIS, RUN = game:GetService("UserInputService"), game:GetService("GuiService"), game:GetService("RunService")
local passos, larguraPadrao = {}, larguras.Oswald

function LIGAR_APARELHO(plr, qual, W, A, topo)
	EU = plr
	local Players = game:GetService("Players")
	P(Players).LocalPlayer = plr
	P(Players).MaxPlayers = 12
	PG = Instance.new("PlayerGui")
	PG.Name = "PlayerGui"
	PG.Parent = plr
	local PS = Instance.new("PlayerScripts")
	PS.Name = "PlayerScripts"
	PS.Parent = plr
	CAM = Instance.new("Camera")
	P(CAM).CFrame, P(CAM).Focus, P(CAM).FieldOfView, P(CAM).CameraType, P(CAM).ViewportSize = CFrame.new(0, 8, 30), CFrame.new(0, 5, 40), 70, "CameraType.Custom", Vector2.new(W or 873, A or 393)
	CAM.Parent = workspace
	P(workspace).CurrentCamera = CAM
	P(UIS).MouseBehavior, P(UIS).MouseIconEnabled = "MouseBehavior.Default", true
	P(GUIS).ReducedMotionEnabled, P(GUIS).TouchControlsEnabled = false, true
	P(GUIS).TopbarInset = { Min = Vector2.new(120, 0), Max = Vector2.new((W or 873) - 20, topo or 58), Width = (W or 873) - 140, Height = topo or 58 }
	METODO(GUIS, "GetGuiInset", function() return Vector2.new(0, topo or 58), Vector2.new(0, 0) end)
	METODO(UIS, "IsKeyDown", function(_, k) return NO_FUNDO(k) end)
	METODO(UIS, "GetFocusedTextBox", function() return nil end)
	METODO(UIS, "GetStringForKeyCode", function(_, k) return k.Name end)
	-- texto: largura das fontes de verdade
	METODO(game:GetService("TextService"), "GetTextSize", function(_, texto, tam, fonte, caixa)
		local l = larguras[(tostring(fonte):gsub("Font%.", ""))] or larguraPadrao
		local w, linhas, maior = 0, 1, 0
		local limite = caixa and caixa.X or 1e9
		for palavra, esp in tostring(texto):gmatch("([^ \n]*)([ \n]?)") do
			local p = 0
			for _, c in utf8.codes(palavra) do p = p + (l[c] or 0.5) * tam end
			if w > 0 and w + p > limite then linhas, w = linhas + 1, 0 end
			w = w + p
			maior = math.max(maior, w)
			if esp == " " then w = w + (l[32] or 0.3) * tam elseif esp == "\n" then linhas, w = linhas + 1, 0 end
		end
		return Vector2.new(math.min(maior, limite), linhas * tam)
	end)
	-- animações chegam na hora
	METODO(game:GetService("TweenService"), "Create", function(_, o, _, alvo)
		local fim = Instance.new("BindableEvent")
		return { Play = function() for k, v in pairs(alvo) do o[k] = v end FIRE(fim.Event) end, Cancel = function() end, Completed = fim.Event }
	end)
	METODO(RUN, "BindToRenderStep", function(_, nome, prio, fn) passos[nome] = { p = type(prio) == "table" and prio.Value or prio, fn = fn, nome = nome } end)
	METODO(RUN, "UnbindFromRenderStep", function(_, nome) passos[nome] = nil end)
	METODO(RUN, "IsClient", function() return true end)
	METODO(game:GetService("ContentProvider"), "PreloadAsync", function() end)
	-- remotos: o que um manda chega no outro no mesmo instante
	local R = H.remotos or RS.Remotos
	METODO(R.Evento, "FireClient", function(_, para, e)
		table.insert(EVENTOS, { t = AGORA, plr = para, e = e })
		if para == EU then FIRE(R.Evento.OnClientEvent, e) end
	end)
	METODO(R.Evento, "FireAllClients", function(_, e)
		table.insert(EVENTOS, { t = AGORA, e = e })
		FIRE(R.Evento.OnClientEvent, e)
	end)
	PEDIDOS = {}
	METODO(R.Acao, "FireServer", function(_, nome, a, b)
		table.insert(PEDIDOS, { nome, a, b })
		FIRE(R.Acao.OnServerEvent, EU, nome, a, b)
	end)
	METODO(R.Passo, "FireServer", function(_, x, z, g) FIRE(R.Passo.OnServerEvent, EU, x, z, g) end)
	MODULE(PS, "PlayerModule", "tests/player_module.lua")
	PASTA_CLIENTE = Instance.new("Folder")
	PASTA_CLIENTE.Name = "StarterPlayerScripts"
	PASTA_CLIENTE.Parent = PS
	for _, n in ipairs(LISTA["StarterPlayer/StarterPlayerScripts"] or {}) do
		if n ~= "Cliente" and n ~= "RbxCharacterSounds" then MODULE(PASTA_CLIENTE, n, "tests/_lua/StarterPlayer/StarterPlayerScripts/" .. n .. ".lua") end
	end
	TELA_TOPO = topo or 58
	APARELHO(qual or "toque", W or 873, A or 393, topo)
	return plr
end

--- troca o aparelho ou o tamanho da tela
function APARELHO(qual, W, H, topo)
	P(UIS).PreferredInput = ({ toque = "PreferredInput.Touch", teclado = "PreferredInput.KeyboardAndMouse", controle = "PreferredInput.Gamepad" })[qual]
	P(UIS).TouchEnabled, P(UIS).MouseEnabled, P(UIS).KeyboardEnabled, P(UIS).GamepadEnabled = qual == "toque", qual == "teclado", qual == "teclado", qual == "controle"
	AREA = { W, H, topo or TELA_TOPO or 58 }
	for _, g in ipairs(PG:GetChildren()) do if g.ClassName == "ScreenGui" then MEDIR(g) end end
	CAM.ViewportSize = Vector2.new(W, H)
end
--- AbsoluteSize de uma ScreenGui conforme a tela
function MEDIR(g)
	local a = AREA or { 873, 393, 58 }
	local qual = tostring(P(g).ScreenInsets)
	local cheia = qual:find("None") or qual:find("DeviceSafe")
	P(g).AbsoluteSize = Vector2.new(a[1], a[2] - (cheia and 0 or a[3]))
	P(g).AbsolutePosition = Vector2.new(0, cheia and -a[3] or 0)
end
local novoAntes = Instance.new
Instance.new = function(c, pai)
	local o = novoAntes(c, pai)
	if c == "ScreenGui" then
		MEDIR(o)
		o:GetPropertyChangedSignal("ScreenInsets"):Connect(function() MEDIR(o) end)
	end
	return o
end

--- as juntas que o motor do Roblox resolveria: a carroceria no chassi e cada passageiro na carroceria
local function resolverJuntas()
	local m = Onibus and Onibus.modelo
	local ch, ca = m and m:FindFirstChild("Chassi"), m and m:FindFirstChild("Carroceria")
	if not ch or not ca then return end
	local b = ca:FindFirstChild("Balanco") or ch:FindFirstChild("Balanco")
	ca.CFrame = b and b.C0 and ch.CFrame * b.C0 * (b.C1 and b.C1:Inverse() or CFrame.new()) or ch.CFrame
	for _, j in ipairs(m.Passageiros:GetChildren()) do
		if j:IsA("Motor6D") and j.Part0 and j.Part1 and j.C0 then j.Part1.CFrame = j.Part0.CFrame * j.C0 * (j.C1 and j.C1:Inverse() or CFrame.new()) end
	end
end
PASSOS_DE_QUADRO = passos
APAR = {
	le = function(o, prop) return P(o)[prop] end,
	aperta = function(b, evento, ...) FIRE(b[evento], ...) end,
	juntas = resolverJuntas,
}
function CLI(nome) return require(PASTA_CLIENTE[nome]) end
--- roda o ponto de entrada (Cliente.client.luau). -> diagnóstico { passos, falhas, quadros }
function RODAR_CLIENTE()
	local s = Instance.new("LocalScript")
	s.Name = "Cliente"
	s.Parent = PASTA_CLIENTE
	task.spawn(function() RUNSCRIPT("tests/_lua/StarterPlayer/StarterPlayerScripts/Cliente.lua", s) end)
	return CLI("Nucleo").diag
end

dofile("tests/aparelho_comum.lua")

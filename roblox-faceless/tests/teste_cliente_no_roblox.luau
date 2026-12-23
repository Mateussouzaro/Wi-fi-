-- Smoke do CLIENTE dentro do motor de verdade (Story: FACELESS-SISTEMAS), rodado por tools/testar_no_roblox.py. Luau Execution só tem servidor;
-- aqui os módulos reais do aparelho (colados por --@CLIENTE, cada um como função) rodam contra o hotel montado pelo servidor, com dublês só
-- para o que um servidor não tem: LocalPlayer, toque, laço de desenho, remotos e tamanho de tela (800x360). O que se prova: toda peça de
-- interface, luz, som, osso e câmera que o cliente cria é aceita pelo Roblox, e um capítulo inteiro passa por ele sem erro. O que NÃO se prova:
-- a imagem final, o toque do dedo e o som.
local FONTES = {}
--@CLIENTE

local Config = require(Shared.Config)
Config.AR.RAIO.CHANCE = -1 -- relâmpago só na parte dele: a contagem das luzes não pode depender da hora
local TELA_X, TELA_Y, TOPO = 800, 360, 58
function TELA(gui) return Vector2.new(TELA_X, gui and gui.ScreenInsets ~= Enum.ScreenInsets.None and TELA_Y - TOPO or TELA_Y) end

------------------------------------------------------------------------------------------------------------------------------ dublês
local function sinal()
	local s = { fs = {} }
	function s:Connect(f)
		table.insert(self.fs, f)
		return { Disconnect = function() local i = table.find(self.fs, f) if i then table.remove(self.fs, i) end end }
	end
	s.Once = s.Connect
	function s:Wait() return task.wait() end
	function s:Fire(...) for _, f in ipairs(table.clone(self.fs)) do f(...) end end
	return s
end
--- o objeto real com alguns campos trocados; locais = nomes que nunca chegam ao real
local function trocar(real, meu, locais)
	local L = {}
	for k in pairs(meu) do L[k] = true end
	for _, k in ipairs(locais or {}) do L[k] = true end
	return setmetatable({}, {
		__index = function(_, k)
			if L[k] then return meu[k] end
			local v = real[k]
			if type(v) == "function" then return function(_, ...) return v(real, ...) end end
			return v
		end,
		__newindex = function(_, k, v) if L[k] then meu[k] = v else real[k] = v end end,
	})
end
local function nada() end
local dados = Instance.new("Folder")
dados.Name = "BiaLocal"
local PG = Instance.new("Folder")
PG.Name, PG.Parent = "PlayerGui", dados
dados.Parent = workspace
local cam = Instance.new("Camera")
cam.CFrame = CFrame.new(0, 5, 44)
cam.Parent = workspace
workspace.CurrentCamera = cam

local EU = trocar(dados, { UserId = 1, Name = "Bia", DisplayName = "Bia", LocaleId = "pt-br", CharacterAdded = sinal(), CharacterAppearanceLoaded = sinal(), CameraMode = Enum.CameraMode.Classic,
	CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 128, PlayerGui = PG }, { "Character" })
local pessoas = { EU }
local Evento, Resumo, pedidos = sinal(), sinal(), {}
local REMOTOS = { Acao = { FireServer = function(_, nome, v) table.insert(pedidos, { nome, v }) end }, Olhar = { FireServer = nada }, Evento = { OnClientEvent = Evento }, Estado = { OnClientEvent = Resumo } }
function REMOTOS:FindFirstChild(n) return self[n] end
REMOTOS.WaitForChild = REMOTOS.FindFirstChild
local passos, Stepped = {}, sinal()
local UIS = { PreferredInput = Enum.PreferredInput.Touch, TouchEnabled = true, KeyboardEnabled = false, MouseEnabled = false, GamepadEnabled = false, MouseBehavior = Enum.MouseBehavior.Default,
	MouseIconEnabled = true, InputBegan = sinal(), InputEnded = sinal(), InputChanged = sinal(), WindowFocusReleased = sinal(), GetMouseDelta = function() return Vector2.zero end,
	IsKeyDown = function() return false end, GetPropertyChangedSignal = function() return sinal() end, GetStringForKeyCode = function() return "" end }
local SERVICOS = {
	Players = trocar(game:GetService("Players"), { LocalPlayer = EU, PlayerAdded = sinal(), PlayerRemoving = sinal(), GetPlayers = function() return table.clone(pessoas) end,
		GetPlayerByUserId = function(_, id) for _, p in ipairs(pessoas) do if p.UserId == id then return p end end return nil end }),
	ReplicatedStorage = trocar(RS, { WaitForChild = function(_, n, s) if n == "Remotos" then return REMOTOS end return RS:WaitForChild(n, s or 20) end,
		FindFirstChild = function(_, n, r) if n == "Remotos" then return REMOTOS end return RS:FindFirstChild(n, r) end }),
	RunService = { Stepped = Stepped, RenderStepped = sinal(), Heartbeat = game:GetService("RunService").Heartbeat, IsClient = function() return true end, IsStudio = function() return false end,
		BindToRenderStep = function(_, nome, prio, fn) passos[nome] = { p = prio, fn = fn } end, UnbindFromRenderStep = function(_, nome) passos[nome] = nil end },
	UserInputService = UIS,
	GuiService = { GetGuiInset = function() return Vector2.new(0, TOPO), Vector2.zero end, SelectedObject = nil, ReducedMotionEnabled = false },
	ProximityPromptService = { PromptShown = sinal(), PromptHidden = sinal(), Enabled = true },
	SocialService = { CanSendGameInviteAsync = function() return true end, PromptGameInvite = nada },
	TeleportService = { SetTeleportGui = nada },
	ReplicatedFirst = { RemoveDefaultLoadingScreen = nada },
}
local JOGO = trocar(game, { GetService = function(_, n) return SERVICOS[n] or game:GetService(n) end })
local prontos = {}
local MANDADO = {} -- script.Parent dos módulos colados
function MANDADO:WaitForChild(nome) return { modulo = nome } end
local function exigir(x)
	if type(x) ~= "table" then return require(x) end
	local n = x.modulo
	if prontos[n] == nil then prontos[n] = FONTES[n](JOGO, { Name = n, Parent = MANDADO }, exigir) end
	return prontos[n]
end
local function CLI(nome) return exigir({ modulo = nome }) end

------------------------------------------------------------------------------------------------------------------------------ laço
local quadros, gasto, pior = 0, 0, 0
local olho = CFrame.new(0, 4.6, 44)
local function quadro(dt)
	local l = {}
	for _, x in pairs(passos) do table.insert(l, x) end
	table.sort(l, function(a, b) return a.p < b.p end)
	local a = os.clock()
	Stepped:Fire(a, dt)
	local feito = false
	for _, x in ipairs(l) do
		if x.p > Enum.RenderPriority.Camera.Value and not feito then -- a câmera do Roblox: na cabeça, olhando para onde já olhava
			feito = true
			if cam.CameraType == Enum.CameraType.Custom then
				cam.CFrame = CFrame.new(olho.Position) * cam.CFrame.Rotation
				cam.Focus = CFrame.new(olho.Position)
			end
		end
		x.fn(dt)
	end
	local d = os.clock() - a
	quadros += 1
	gasto += d
	pior = math.max(pior, d)
end
local function jogar(s)
	local fim = os.clock() + s
	repeat quadro(math.min(0.1, task.wait())) until os.clock() > fim
end
local function falhasDoCliente()
	local t = {}
	for k, e in pairs(CLI("Estado").diag.falhas) do table.insert(t, k .. ": " .. tostring(e):sub(1, 220)) end
	return t
end
local function limpo(nome) -- nenhuma falha nova desde a última conferência
	local t = falhasDoCliente()
	CLI("Estado").diag.falhas = {}
	return check(nome, #t == 0, t[1])
end

------------------------------------------------------------------------------------------------------------------------------ servidor
local H, T, f1
parte("servidor", function()
	Config.RODADA.INTRO, Config.CAPITULO.GRAVACAO_S, Config.CAPITULO.ELEVADOR_DESCE, Config.CAPITULO.PORTAO_S = 4, 2, 3, 6
	H = require(Mods.Boot).iniciar({ teste = true, modo = "DEV" })
	T = SS:WaitForChild("TesteFaceless", 5)
	T:Invoke("falso", 1, Vector3.new(0, 3, 44))
	f1 = H.ctx.falsos[1]
	f1.recebe = function(ev) Evento:Fire(ev) end
	local rig = game:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15, Enum.AssetTypeVerification.Default)
	rig.Name = "Bia"
	rig.PrimaryPart = rig:FindFirstChild("HumanoidRootPart")
	rig.PrimaryPart.Anchored = true
	rig:PivotTo(CFrame.new(0, 3, 44))
	rig.Parent = workspace
	f1.Character:Destroy()
	f1.Character = rig
	EU.Character = rig
	-- um colega, para o corpo de terceiros
	T:Invoke("falso", 2, Vector3.new(3, 3, 44))
	local d2 = Instance.new("Folder")
	d2.Parent = workspace
	local r2 = rig:Clone()
	r2.Name = "Caio"
	r2:PivotTo(CFrame.new(4, 3, 36))
	r2.Parent = workspace
	H.ctx.falsos[2].Character:Destroy()
	H.ctx.falsos[2].Character = r2
	table.insert(pessoas, trocar(d2, { UserId = 2, Name = "Caio", DisplayName = "Caio", Character = r2, CharacterAdded = sinal(), CharacterAppearanceLoaded = sinal() }))
	for _, p in ipairs(H.ctx.falsos) do H.ctx.partida.personagem(p) end
	check("servidor e personagens R15 no lugar", #H.diagnosticar().erros == 0 and rig:FindFirstChildOfClass("Humanoid") ~= nil)
end)
local function sincronizar() -- os atributos que o servidor publica só para jogadores de verdade
	Resumo:Fire(T:Invoke("resumo"))
	for i, p in ipairs(pessoas) do
		p:SetAttribute("Estado", (T:Invoke("estado", i)))
		p:SetAttribute("Vida", 100)
		p:SetAttribute("Folego", 80)
		p:SetAttribute("Bateria", 70)
		p:SetAttribute("Baterias", 1)
		p:SetAttribute("Ar", 100)
		p:SetAttribute("Lanterna", true)
	end
	local h = EU.Character and EU.Character:FindFirstChild("Head")
	if h then olho = CFrame.new(h.Position) end
end

parte("carregar", function()
	EU:SetAttribute("Estado", "espera")
	FONTES.Cliente(JOGO, { Name = "Cliente", Parent = MANDADO }, exigir)
	local n, ruins = 0, {}
	for k, ok in pairs(CLI("Estado").diag.passos) do
		n += 1
		if not ok then table.insert(ruins, k) end
	end
	check("todos os módulos do aparelho ligam no motor de verdade", n >= 22 and #ruins == 0, n .. " passos " .. table.concat(ruins, ", "))
	limpo("nada falhou ao ligar")
	CLI("MonstroVisual") -- o corpo vem da rede
	check("a partida começa", ate(14, function()
		sincronizar()
		jogar(0.2)
		return T:Invoke("resumo").rodada.fase == "JOGANDO"
	end))
	sincronizar()
	jogar(2)
	limpo("abertura e primeiros segundos")
	local n2 = 0
	for _, o in ipairs(PG:GetDescendants()) do if o:IsA("GuiObject") then n2 += 1 end end
	check("o HUD existe", n2 > 60, n2 .. " peças")
	R.hud = n2
end)

parte("mundo", function()
	local Mundo, Luzes = CLI("Mundo"), CLI("LuzesCliente")
	jogar(3)
	local n, total = 0, 0
	for _, p in ipairs(workspace.Hotel.Salas:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 then
			total += 1
			if p.LocalTransparencyModifier < 1 then n += 1 end
		end
	end
	R.desenhadas = { saguao = n, total = total }
	check("só o que se pode ver é desenhado", Mundo.sala == "saguao" and n < total * 0.45, n .. " de " .. total .. " em " .. tostring(Mundo.sala))
	local q = CLI("Estado").qualidade()
	local acesas = 0
	for _, l in ipairs(workspace.Hotel:GetDescendants()) do if l:IsA("Light") and l.Enabled and l.Name:sub(1, 4) ~= "Anel" then acesas += 1 end end
	check("luzes dentro do orçamento da qualidade", Luzes.acesas > 0 and acesas <= q.luzes + 2, acesas .. " acesas de " .. q.luzes)
	-- a luz no ar: halo nas lâmpadas acesas, feixe de luar das janelas até o piso, clarão do relâmpago
	local halos, feixes, torto = 0, 0, nil
	for _, e in ipairs(Luzes._lista) do
		local h, b = e.parte:FindFirstChild("Halo"), e.parte:FindFirstChild("Feixe")
		if h and h.Enabled then halos += 1 end
		if b and b.Enabled then
			feixes += 1
			local v = b.Attachment1.WorldPosition - b.Attachment0.WorldPosition
			if v.Y > -3 or v.Magnitude > 36 or v:Dot(e.parte.CFrame.LookVector) < 2 or (b.Attachment1.WorldPosition.Y + 0.5) % 14 > 9.5 then torto = tostring(v) .. " em " .. tostring(b.Attachment1.WorldPosition) end
		end
	end
	check("halo nas lâmpadas acesas", halos > 0 and halos <= q.halos, halos .. " de " .. q.halos)
	check("luar das janelas até o piso", feixes >= 4 and torto == nil, feixes .. " feixes; " .. tostring(torto))
	local AR = require(game:GetService("ReplicatedStorage").Shared.Config).AR.RAIO
	local Ceu = require(game:GetService("ReplicatedStorage").Shared.CeuRegra)
	AR.CHANCE = 2
	local ini, forca = Ceu.raio(workspace:GetServerTimeNow(), AR)
	local claro = Luzes.Ar.passo(Luzes._lista, ini + 0.03, false, q)
	local vista
	for _, e in ipairs(Luzes._lista) do if e.d.ceu and e.parte:FindFirstChild("Noite") then vista = math.max(vista or 0, e.parte.Noite.Brightness) end end
	check("o relâmpago clareia a vista", math.abs(claro - forca) < 1e-6 and vista ~= nil and vista > 1.5, claro .. " " .. tostring(vista))
	AR.CHANCE = -1
	Luzes.Ar.passo(Luzes._lista, ini + 0.03, false, q)
	-- porta: a folha gira no aparelho
	local e = H.ctx.Portas.porId.escritorio
	local folha = e.modelo:FindFirstChild("Folha__mogno") or e.modelo:FindFirstChildWhichIsA("MeshPart")
	for _, p in ipairs(e.modelo:GetChildren()) do if p.Name:sub(1, 5) == "Folha" then folha = p end end
	local antes = folha.CFrame
	H.ctx.Portas.abrir(e, "teste", 0.6)
	jogar(1.2)
	check("a porta abre no aparelho", (folha.CFrame.Position - antes.Position).Magnitude > 1, (folha.CFrame.Position - antes.Position).Magnitude)
	limpo("mundo")
end)

parte("monstro", function()
	local MV = CLI("MonstroVisual")
	T:Invoke("protegido", 1, 400)
	T:Invoke("protegido", 2, 400)
	check("o corpo dele chega ao aparelho", ate(25, function() jogar(0.2) return MV.modelo ~= nil end))
	T:Invoke("monstroEm", Vector3.new(0, 0, 14), math.pi)
	cam.CFrame = CFrame.lookAt(olho.Position, Vector3.new(0, 5, 14))
	jogar(1.5)
	local bones, mexidos, pele = 0, 0, 0
	for _, b in ipairs(MV.modelo and MV.modelo:GetDescendants() or {}) do
		if b:IsA("Bone") then
			bones += 1
			if b.Transform ~= CFrame.identity then mexidos += 1 end
		elseif b:IsA("SurfaceAppearance") then pele += 1 end
	end
	check("e aparece animado", MV.modelo.Parent ~= nil and bones == 98 and mexidos > 30 and pele == 7, mexidos .. " de " .. bones .. " ossos mexidos")
	local p = MV.modelo:GetPivot().Position
	check("no lugar em que o servidor o põe", (Vector3.new(p.X, 0, p.Z) - Vector3.new(T:Invoke("monstro").pos.X, 0, T:Invoke("monstro").pos.Z)).Magnitude < 4, p)
	MV.susto()
	jogar(2.2)
	limpo("monstro e susto")
	T:Invoke("monstroOcultar")
end)

parte("telas", function()
	local Estado, Hud, Paineis, Menus = CLI("Estado"), CLI("Hud"), CLI("Paineis"), CLI("Menus")
	local Textos = require(Shared.Textos)
	local ruins, n = {}, 0
	local function tela(nome, fn, painel)
		n += 1
		local ok, e = pcall(function()
			fn()
			jogar(0.25)
			if painel and Paineis.qual() ~= painel then error("painel aberto: " .. tostring(Paineis.qual())) end
		end)
		if not ok then table.insert(ruins, nome .. ": " .. tostring(e)) end
		pcall(Paineis.fechar)
	end
	for _, idioma in ipairs({ "pt", "en" }) do
		Estado.definir("idioma", idioma)
		jogar(0.3)
		tela("teclado", function() Paineis.teclado() Paineis.tecla("Three") end, "teclado")
		for i = 1, 3 do tela("fita" .. i, function() Paineis.fita({ i = i, dur = 9, valor = ({ 3, 7, 3 })[i], n = 2 }) end, "fita") end
		for _, id in ipairs(Textos.DOCS) do tela(id, function() Paineis.documento(id) end, "documento") end
		tela("pausa", function() Menus.pausa() end, "pausa")
		tela("config", function() Menus.config() end, "config")
		tela("ajuda", function() Menus.ajuda() end, "ajuda")
		tela("arquivo", function() Menus.arquivo() end, "arquivo")
		tela("sair", function() Menus.confirmarSaida() end, "sair")
		tela("principal", function() Menus.principal() jogar(0.5) Menus.fecharPrincipal() end)
		tela("prompt", function() Hud.mostrarPrompt({ acao = "Ligar", objeto = "Gerador", tecla = "E", segurar = 3 }) end)
		tela("avisos", function() Hud.aviso("teste", 1) Hud.legenda("teste", 1) Hud.titulo("teste", "teste", 1) Hud.dano(1) end)
	end
	Estado.definir("idioma", "pt")
	check("todas as telas abrem no motor de verdade, em PT e EN", #ruins == 0, #ruins == 0 and n or table.concat(ruins, " | "):sub(1, 600))
	for _, q in ipairs({ "baixa", "ultra", "auto" }) do
		Estado.definir("qualidade", q)
		jogar(0.4)
	end
	limpo("telas, idiomas e qualidades")
end)

parte("capitulo", function() -- o capítulo inteiro com os recados de verdade do servidor chegando ao aparelho
	T:Invoke("recomecar")
	T:Invoke("monstroOcultar")
	check("partida nova", ate(14, function()
		sincronizar()
		jogar(0.2)
		return T:Invoke("resumo").rodada.fase == "JOGANDO"
	end))
	T:Invoke("protegido", 1, 400)
	T:Invoke("protegido", 2, 400)
	local function etapa() return T:Invoke("lugares").etapa end
	local function usar(id, tipo, i, onde)
		T:Invoke("mover", id, onde + Vector3.new(0, 2, 1.5))
		sincronizar()
		jogar(0.5)
		local r = T:Invoke("usar", id, tipo, i)
		sincronizar()
		jogar(0.6)
		return r
	end
	local L = T:Invoke("lugares")
	usar(1, "chave", 1, L.chave)
	usar(1, "gerador", 1, L.fixos.gerador1.pos)
	usar(2, "gerador", 2, L.fixos.gerador2.pos)
	ate(5, function() jogar(0.1) return etapa() == "fusiveis" end)
	for i, f in ipairs(L.fusiveis) do usar(i % 2 + 1, "fusivel", i, f) end
	usar(1, "caixa", 1, L.fixos.caixa.pos)
	usar(2, "caixa", 1, L.fixos.caixa.pos)
	for i = 1, 3 do
		usar(1, "gravador", 1, L.fixos.gravador.pos)
		ate(6, function() jogar(0.1) return H.ctx.roteiro.cap.fitas[i] == true end)
	end
	check("até as gravações", etapa() == "codigo", etapa())
	limpo("chave, energia, fusíveis e fitas no aparelho")
	usar(1, "teclado", 1, L.fixos.teclado.pos)
	local c = T:Invoke("lugares").codigo
	T:Invoke("acao", 1, "codigo", { c[1], c[2], c[3] })
	jogar(0.5)
	T:Invoke("mover", 1, Vector3.new(35, 3, 40))
	T:Invoke("mover", 2, Vector3.new(36, 3, 39))
	check("elevador desce", ate(14, function() jogar(0.1) return etapa() == "fuga" end), etapa())
	usar(1, "alavanca", 1, L.fixos.alavanca.pos)
	check("portão", ate(16, function() sincronizar() jogar(0.1) return H.ctx.roteiro.cap.portao >= 1 end))
	limpo("elevador, alavanca e perseguição no aparelho")
	T:Invoke("mover", 2, Vector3.new(143, -4, 20))
	jogar(0.4)
	T:Invoke("mover", 1, Vector3.new(143, -4, 18))
	check("vitória", ate(6, function() jogar(0.1) return T:Invoke("resumo").rodada.fase == "FIM" end))
	sincronizar()
	jogar(9)
	check("a tela de resultado abre sozinha", CLI("Paineis").qual() == "resultado", CLI("Paineis").qual())
	limpo("fim no aparelho")
	local n = 0
	for _, o in ipairs(PG:GetDescendants()) do if o:IsA("GuiObject") then n += 1 end end
	check("a interface não acumula peças", n < 900, n)
	R.quadros, R.msPorQuadro, R.msPior = quadros, math.floor(gasto / quadros * 100000) / 100, math.floor(pior * 10000) / 10
	print(string.format("%d quadros, %.2f ms por quadro no processador do servidor, pior %.1f ms", quadros, R.msPorQuadro, R.msPior))
	local d = H.diagnosticar()
	check("servidor sem erro", #d.erros == 0, d.erros[1])
end)

return concluir(22)

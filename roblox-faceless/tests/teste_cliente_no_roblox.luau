-- Smoke do CLIENTE dentro do motor de verdade (Story: FACELESS-SISTEMAS), rodado por tools/testar_no_roblox.py. Luau Execution só tem servidor;
-- aqui os módulos reais do aparelho (colados por --@CLIENTE, cada um como função) rodam contra o hotel montado pelo servidor, com dublês só
-- para o que um servidor não tem: LocalPlayer, toque, laço de desenho, remotos e tamanho de tela (800x360). O que se prova: toda peça de
-- interface, luz, som, osso e câmera que o cliente cria é aceita pelo Roblox, as poses das pessoas e dos reflexos encostam no piso com o corpo
-- R15 de verdade, e um capítulo inteiro passa por ele sem erro. O que NÃO se prova: a imagem final, o toque do dedo e o som.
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
local pastas = { dados } -- o objeto de verdade por trás de cada pessoa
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
local quadros, gasto, tempos, cada, modulos, lentos = 0, 0, {}, {}, {}, {} -- lentos: quadros acima de 8 ms, com a parte do teste e o módulo que mais pesou
local olho = CFrame.new(0, 4.6, 44)
local function quadro(dt)
	local l = {}
	for _, x in pairs(passos) do table.insert(l, x) end
	table.sort(l, function(a, b) return a.p < b.p end)
	local a = os.clock()
	Stepped:Fire(a, dt)
	table.clear(cada)
	local feito = false
	for _, x in ipairs(l) do
		if x.p > Enum.RenderPriority.Camera.Value and not feito then -- a câmera do Roblox: na cabeça, olhando para onde já olhava
			feito = true
			if cam.CameraType == Enum.CameraType.Custom then
				local hum = EU.Character and EU.Character:FindFirstChildOfClass("Humanoid")
				local p = olho.Position + (hum and hum.CameraOffset or Vector3.zero)
				cam.CFrame = CFrame.new(p) * cam.CFrame.Rotation
				cam.Focus = CFrame.new(p)
			end
		end
		x.fn(dt)
	end
	local d = os.clock() - a
	local maior, qual = 0, "?"
	for k, s in pairs(cada) do
		local m = modulos[k] or { soma = 0, pior = 0, picos = 0 }
		m.soma, m.pior, m.picos = m.soma + s, math.max(m.pior, s), m.picos + (s > 0.003 and 1 or 0)
		modulos[k] = m
		if s > maior then maior, qual = s, k end
	end
	if d > 0.008 then
		table.insert(lentos, { ms = d * 1000, em = emParte, passo = string.format("%s %.1f, quadro %d", qual, maior * 1000, quadros) })
	end
	quadros += 1
	gasto += d
	table.insert(tempos, d)
end
local function jogar(s)
	local fim = os.clock() + s
	repeat quadro(math.min(0.1, task.wait())) until os.clock() > fim
end
--- olha para o lado mais livre: com parede ou gente na cara a mão recolhe, e a medida dela muda
local function olharLivre()
	local raio, melhor, para = RaycastParams.new(), -1, nil
	raio.FilterDescendantsInstances = { EU.Character, cam }
	for i = 0, 11 do
		local d = CFrame.Angles(0, i * math.pi / 6, 0).LookVector
		local r = workspace:Raycast(olho.Position, d * 30, raio)
		local livre = r and r.Distance or 30
		if livre > melhor then melhor, para = livre, d end
	end
	cam.CFrame = CFrame.lookAt(olho.Position, olho.Position + para)
end
local function falhasDoCliente()
	local t = {}
	for k, e in pairs(CLI("Estado").diag.falhas) do table.insert(t, k .. ": " .. tostring(e):sub(1, 220)) end
	return t
end
local function limpo(nome) -- nenhuma falha, erro ou aviso novo desde a última conferência
	local t = falhasDoCliente()
	CLI("Estado").diag.falhas = {}
	if #t > 0 then return check(nome, false, t[1]) end
	return quieto(nome)
end

------------------------------------------------------------------------------------------------------------------------------ servidor
local H, T, f1
parte("servidor", function()
	Config.RODADA.INTRO, Config.CAPITULO.GRAVACAO_S, Config.CAPITULO.ELEVADOR_DESCE, Config.CAPITULO.PORTAO_S = 4, 2, 3, 6
	Config.IMITACAO.RODA.CASTIGO, Config.IMITACAO.RODA.VOLTA = { 4, 20 }, 2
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
	pastas[2] = d2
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
local PES = { "LeftFoot", "RightFoot" }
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

parte("carregar", function()
	EU:SetAttribute("Estado", "espera")
	FONTES.Cliente(JOGO, { Name = "Cliente", Parent = MANDADO }, exigir)
	local n, ruins = 0, {}
	for k, ok in pairs(CLI("Estado").diag.passos) do
		n += 1
		if not ok then table.insert(ruins, k) end
	end
	for m, f in pairs({ Entrada = "quadro", Mundo = "passo", LuzesCliente = "passo", MonstroVisual = "passo", Voz = "passo", Corpos = "passo", Som = "passo", Hud = "passo", Paineis = "passo", Menus = "passo", Comodos = "passo" }) do
		local M, fn = CLI(m), CLI(m)[f]
		M[f] = function(...)
			local a = os.clock()
			fn(...)
			cada[m] = os.clock() - a
		end
	end
	local atualizar = CLI("Hud").atualizar
	CLI("Hud").atualizar = function(...)
		local a = os.clock()
		atualizar(...)
		cada["Hud10"] = os.clock() - a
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
	-- apaga as luzes do trecho: neste aparelho elas se apagam e voltam
	local function da(parte) -- esta lâmpada dá luz neste aparelho?
		local z = parte:FindFirstChild("Luz", true)
		return z ~= nil and z.Enabled
	end
	T:Invoke("monstroOcultar") -- se ele já tinha apagado algo na ronda, espera voltar; depois, sempre do mesmo lugar
	jogar(Config.MONSTRO.LUZES.SEGUNDOS[2] + 1)
	T:Invoke("monstroEm", Vector3.new(0, 0, 20), 0)
	local davam = {}
	for _, x in ipairs(H.ctx.Luzes.lista) do davam[x.parte] = da(x.parte) end
	local n, antes, durante, depois, alvos = T:Invoke("monstroApagar"), 0, 0, 0, {}
	for _, x in ipairs(H.ctx.Luzes.lista) do
		if (x.parte:GetAttribute("ApagadaAte") or 0) > H.ctx.agora() then
			table.insert(alvos, x.parte)
			if davam[x.parte] then antes += 1 end
		end
	end
	jogar(#alvos * Config.MONSTRO.LUZES.PASSO + 0.8)
	for _, p in ipairs(alvos) do if da(p) then durante += 1 end end
	jogar(Config.MONSTRO.LUZES.SEGUNDOS[2] + 1.5)
	for _, p in ipairs(alvos) do if da(p) then depois += 1 end end
	check("as luzes que ele apaga se apagam neste aparelho, e voltam", n >= 3 and #alvos >= n and antes > 0 and durante == 0 and depois > 0, n .. " lâmpadas; davam luz " .. antes .. " -> " .. durante .. " -> " .. depois)
	MV.susto()
	jogar(2.2)
	limpo("monstro e susto")
	T:Invoke("monstroOcultar")
end)

parte("susto do admin", function() -- botão, painel e o susto inteiro com as peças de verdade: a caixa preta, o corpo, a luz e a câmera
	local Fa, Estado, Camera, Paineis, T_ = CLI("Fantasma"), CLI("Estado"), CLI("CameraControle"), CLI("Paineis"), Config.FANTASMA
	Config.ADMIN.IDS = { 1 }
	EU:SetAttribute("Admin", true)
	jogar(0.3)
	local b = PG.Hud:FindFirstChild("Botao_susto")
	check("o botão aparece para o admin", b ~= nil and b.Visible)
	CLI("PainelAdmin").alternar()
	jogar(0.3)
	check("o painel lista o colega", Paineis.qual() == "susto" and PG.Paineis.susto.Lista:FindFirstChild("Pessoa_2") ~= nil)
	Paineis.fechar("susto")
	check("o Roblox aceita a vibração", Fa._vibrar())
	local ligadas, qual, onde = {}, Camera.qual, cam.CFrame.Position
	for _, g in ipairs(PG:GetChildren()) do if g:IsA("ScreenGui") then ligadas[g] = g.Enabled end end
	check("o servidor só atende o admin", H.ctx.admin.acao(H.ctx.falsos[2], "admin_susto", 1) == false and H.ctx.admin.acao(f1, "admin_susto", 1) == true and Fa.noAr())
	local no, corpo = Fa._no()
	check("o aparelho responde que levou", pedidos[#pedidos][1] == "susto_visto" and pedidos[#pedidos][2] == "ok" and H.ctx.admin.acao(f1, "susto_visto", "ok") == true, pedidos[#pedidos][2])
	local M, fim, liso, aberto = no.marcas, os.clock() + 8, nil, nil
	local function medir() -- a garganta vista da câmera, com os ossos onde o motor os põe
		local p = cam.CFrame:PointToObjectSpace(corpo.modelo:FindFirstChild("Head", true).TransformedWorldCFrame * Vector3.new(0, 0.62, 0.25))
		return { longe = -p.Z, graus = math.deg(math.atan2(Vector2.new(p.X, p.Y).Magnitude, -p.Z)), fov = cam.FieldOfView, luz = no.luz.Brightness, claro = PG.Fantasma.Preto.BackgroundTransparency }
	end
	repeat
		quadro(math.min(0.1, task.wait()))
		local s = os.clock() - no.ini
		if s > M.inclina + 0.1 and s < M.bote - 0.05 then liso = medir() end
		if s > M.cara + 0.1 and s < M.corta - 0.05 then aberto = medir() end
	until not Fa.noAr() or os.clock() > fim
	local function diz(m) return m and string.format("%.2f studs, %.1f graus, FOV %.0f, luz %.1f", m.longe, m.graus, m.fov, m.luz) end
	check("ele aparece de rosto liso no meio da tela", liso ~= nil and liso.claro > 0.99 and liso.graus < 8 and math.abs(liso.longe - T_.DIST[2]) < 0.6 and liso.luz > 1, diz(liso))
	check("e pula na cara com o rosto aberto", aberto ~= nil and aberto.claro > 0.99 and aberto.graus < 8 and aberto.longe < T_.DIST[3] and aberto.longe > 0.5 and no.flor.maior > 0.95, diz(aberto))
	jogar(0.5)
	local voltou = true
	for g, sim in pairs(ligadas) do if g.Parent and g.Enabled ~= sim then voltou = false end end
	check("tudo volta: telas, câmera e corpo guardado", voltou and not Estado.tapado and Camera.qual == qual and (cam.CFrame.Position - onde).Magnitude < 2 and cam:FindFirstChild("Vazio") == nil and corpo.modelo.Parent == nil, tostring(Camera.qual))
	limpo("susto do admin")
	EU:SetAttribute("Admin", nil)
	Config.ADMIN.IDS = {}
end)

parte("espreita", function() -- espiar pela porta e rastejar, com a folha da porta e os ossos onde este aparelho os põe
	local MV, Portas, M = CLI("MonstroVisual"), H.ctx.Portas, H.ctx.monstro
	local function osso(n) return MV.modelo:FindFirstChild(n, true).TransformedWorldCFrame.Position end
	for _, t in ipairs({ "chave", "energia", "fusiveis" }) do T:Invoke("destrancar", t) end
	H.ctx.Luzes.ligar("andar", true)
	T:Invoke("mover", 1, Vector3.new(20, 17, -26)) -- dentro do 103, de costas para a porta
	T:Invoke("mover", 2, Vector3.new(-45, 3, 25))
	H.ctx.Jogadores.olhar(f1, Vector3.new(0, 0, -1))
	M.reiniciar()
	M.dificuldade(Config.DIFICULDADES.insone)
	M.pos, M.yaw = Vector3.new(75, 14, -50), 0
	M.acordar()
	sincronizar()
	jogar(0.5)
	M.pedirEspreita("espiar", 1, 20)
	check("ele espia pela porta do quarto", ate(8, function() jogar(0.1) return M.ia.estado == "ESPIAR" end), M.ia.estado)
	cam.CFrame = CFrame.lookAt(olho.Position, M.espreita.lugar.fresta)
	jogar(Config.MONSTRO.ESPIAR.ENTREABRE_S + 0.6)
	local e, folha, corpos = Portas.porId.q103, {}, { f1.Character, M.modelo, MV.modelo }
	local vao = e.colisao.CFrame * CFrame.new(0, -e.colisao.Size.Y / 2, 0)
	for _, p in ipairs(e.modelo:GetChildren()) do if p:IsA("BasePart") and p.Name:sub(1, 5) == "Folha" then table.insert(folha, p) end end
	local giro = folha[1] and math.deg(math.acos(math.clamp(folha[1].CFrame.LookVector:Dot(e.modelo:GetAttribute("Pivo") and e.modelo:GetAttribute("Pivo").LookVector or vao.LookVector), -1, 1))) or -1
	check("a folha fica entreaberta neste aparelho", #folha > 0 and giro > 20 and giro < 80, string.format("%.0f graus", giro))
	local o = RaycastParams.new()
	table.insert(corpos, e.colisao)
	o.FilterType, o.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, corpos
	for _, p in ipairs(folha) do p.CanQuery = true end
	local function ve(alvo) return workspace:Raycast(olho.Position, alvo - olho.Position, o) == nil end
	local cabeca, quadril = osso("Head"), osso("LowerTorso")
	check("a cabeça dele está no vão e o corpo atrás da porta", ve(MV.olho) and (cabeca - MV.olho).Magnitude < 1.6 and not ve(quadril), string.format("cabeça a %.2f do ponto, à vista %s, quadril %s", (cabeca - MV.olho).Magnitude, tostring(ve(MV.olho)), tostring(ve(quadril))))
	for _, p in ipairs(folha) do p.CanQuery = false end
	limpo("espiar no aparelho")
	-- rastejar para dentro da parede
	T:Invoke("mover", 1, Vector3.new(75, 17, -20))
	sincronizar()
	cam.CFrame = CFrame.lookAt(olho.Position, Vector3.new(75, 16, -45))
	M.reiniciar()
	M.dificuldade(Config.DIFICULDADES.insone)
	M.pos, M.yaw = Vector3.new(75, 14, -36), 0
	M.acordar()
	M.rondar("boca_manutencao")
	check("chega à passagem", ate(15, function() jogar(0.1) return M.ia.estado == "RASTEJAR" end), M.ia.estado)
	local alto, baixo, n = -math.huge, math.huge, 0
	ate(6, function()
		jogar(0.05)
		if M.modelo:GetAttribute("Dentro") then return true end
		if M.pos.Z < -43.5 then -- já passando pelo vão de 8,5
			n += 1
			for _, b in ipairs(MV.modelo:GetDescendants()) do
				if b:IsA("Bone") then
					local y = b.TransformedWorldCFrame.Y - 14
					alto, baixo = math.max(alto, y), math.min(baixo, y)
				end
			end
		end
		return false
	end)
	check("passa de quatro pelo vão, com as mãos no piso", n > 3 and alto < 8 and baixo > -0.6 and baixo < 0.6, string.format("%d medidas, ossos de %.1f a %.1f do piso", n, baixo, alto))
	limpo("rastejar no aparelho")
	T:Invoke("monstroOcultar")
	M.reiniciar()
end)

--- quanto uma parte móvel saiu do lugar do molde: graus e studs
local function saiu(m, grupo)
	local molde, pivo = require(Mods.Modelos).molde(m:GetAttribute("Peca"), m:GetAttribute("Estrago")), m:GetAttribute("Pivo")
	for _, p in ipairs(m:GetChildren()) do
		local q = p.Name:sub(1, #grupo + 2) == grupo .. "__" and molde:FindFirstChild(p.Name)
		if q then
			local d = (pivo * q.CFrame):ToObjectSpace(p.CFrame)
			local _, a = d:ToAxisAngle()
			return math.deg(math.abs(a)), d.Position.Magnitude, d
		end
	end
	return -1, -1
end
local function em(p, alvo, s) -- eu ali em pé, olhando para o ponto
	T:Invoke("mover", 1, p + Vector3.new(0, 3, 0))
	sincronizar()
	cam.CFrame = CFrame.lookAt(olho.Position, alvo)
	H.ctx.Jogadores.olhar(f1, cam.CFrame.LookVector)
	jogar(s or 0.3)
end

parte("vazios", function() -- o céu pelo batente do banheiro (v47): de cada quarto, hall e banheiro ficam desenhados com a porta do corredor fechada
	local Mundo, P, V3 = CLI("Mundo"), require(Shared.Planta).montar(), Vector3.new
	local ruins, vistos = {}, 0
	for _, s in ipairs(P.dados.QUARTOS) do
		local a, b = P.porId[s.id], P.porId[s.id .. "b"]
		em(V3((a.x0 + a.x1) / 2, a.y, (a.z0 + a.z1) / 2), V3((b.x0 + b.x1) / 2, b.y + 4, (b.z0 + b.z1) / 2), 0.4)
		if Mundo.sala ~= s.id then table.insert(ruins, s.id .. ": o aparelho pensa que está em " .. tostring(Mundo.sala)) end
		for _, x in ipairs({ s.id .. "h", s.id .. "b" }) do
			for _, p in ipairs(workspace.Hotel.Salas[x]:GetDescendants()) do
				if p:IsA("BasePart") and p.Transparency < 1 then
					vistos += 1
					if p.LocalTransparencyModifier >= 1 then table.insert(ruins, x .. "/" .. p.Name) end
				end
			end
		end
	end
	check("dos quartos se vê o banheiro inteiro, com a porta do corredor fechada", #ruins == 0 and vistos > 300, vistos .. " partes " .. (ruins[1] or ""))
end)

parte("comodos", function() -- restaurante, cozinha e lavanderia neste aparelho: o que se mexe, medido nas malhas de verdade
	local Co, Mundo, Luzes, S = CLI("Comodos"), CLI("Mundo"), CLI("LuzesCliente"), H.ctx.assombro
	local passo = S.passo
	S.passo = function() end -- os sustos vêm quando o teste pede
	for _, c in ipairs({ "terreo", "subsolo" }) do H.ctx.Luzes.ligar(c, true) end
	T:Invoke("mover", 2, Vector3.new(-45, 3, 25))
	local function peca(id) return H.hotel.itens[id].modelo end
	-- vaivém
	local e = H.ctx.Portas.porId.cozinha_o
	em(Vector3.new(-60, 0, -13), Vector3.new(-60, 5, -30))
	local r0 = saiu(e.modelo, "Folha")
	em(Vector3.new(-60, 0, -18), Vector3.new(-60, 5, -30), 1)
	local r1 = saiu(e.modelo, "Folha")
	em(Vector3.new(-60, 0, -30), Vector3.new(-60, 5, -40), 0.1)
	local passou = false
	ate(3, function()
		jogar(0.05)
		passou = passou or (Mundo.abertura(e.modelo, "Folha") or 0) < -0.02 -- empurrada do salão vai para o lado positivo
		return passou
	end)
	jogar(6)
	local r2 = saiu(e.modelo, "Folha")
	check("a porta de vaivém cede, passa do ponto e para fechada", r0 >= 0 and r0 < 0.5 and r1 > 60 and passou and r2 < 1.5, string.format("%.1f -> %.1f -> %.1f graus", r0, r1, r2))
	-- geladeira, tampa e monta-cargas
	local L = T:Invoke("lugares").fixos
	local abriu = usar(1, "movel", "geladeira_2", L.geladeira_2.pos)
	jogar(1)
	check("a geladeira abre a porta", abriu == true and saiu(peca("geladeira_2"), "Porta") > 80, tostring(abriu) .. " " .. math.floor(saiu(peca("geladeira_2"), "Porta")) .. " graus")
	local levantou = usar(1, "tampa", 1, L.tampa.pos)
	jogar(1.4)
	local _, andou = saiu(peca("banquete"), "Tampa")
	local rosto
	for _, m in ipairs(H.hotel.pasta:GetDescendants()) do if m:IsA("Model") and m.Name == "RostoServido" then rosto = m end end
	check("debaixo da tampa há um rosto", levantou == true and andou > 1.2 and rosto ~= nil and (rosto:GetPivot().Position - L.tampa.pos).Magnitude < 1.2, string.format("a tampa andou %.2f, rosto a %.2f", andou, rosto and (rosto:GetPivot().Position - L.tampa.pos).Magnitude or -1))
	em(Vector3.new(-40, 0, -28.5), Vector3.new(-50, 6, -35))
	T:Invoke("assombro", "panelas", 1)
	local pan = 0
	ate(1.5, function() jogar(0.05) pan = math.max(pan, (saiu(peca("panelas"), "Fixo"))) return false end)
	check("as panelas balançam", pan > 1, string.format("%.1f graus", pan))
	T:Invoke("assombro", "monta_carga", 1)
	local subiu, acesa = 0, false
	ate(12, function() -- 6,5 s subindo, o sino e só então a folha
		jogar(0.1)
		local _, d = saiu(peca("monta_carga"), "Folha")
		subiu = math.max(subiu, d)
		for _, l in ipairs(Luzes._lista) do if l.parte.Parent == peca("monta_carga") and l.parte.Color.R > 0.8 then acesa = true end end
		return subiu > 3.3 and acesa
	end)
	check("o monta-cargas acende e a folha sobe", subiu > 3.3 and acesa, string.format("%.2f studs, luz %s", subiu, tostring(acesa)))
	-- lavanderia
	em(Vector3.new(-6, -14, -31), Vector3.new(-20, -10, -40))
	T:Invoke("assombro", "lavadora", 1)
	local tremeu = 0
	ate(4, function()
		jogar(0.05)
		for _, id in ipairs({ "lavadora_1", "lavadora_3" }) do if peca(id):GetAttribute("Ligada") then tremeu = math.max(tremeu, (saiu(peca(id), "Porta"))) end end
		return tremeu > 0.4
	end)
	check("a porta da lavadora treme", tremeu > 0.4 and tremeu < 4, string.format("%.2f graus", tremeu))
	-- lençol: alguém passa andando; depois a silhueta
	local varal, cf, lado
	for _, id in ipairs({ "varal_2", "varal_1", "varal_3" }) do
		for _, l in ipairs({ 1, -1 }) do
			local c = peca(id):GetPivot()
			local p = c * Vector3.new(0, 0, 9 * l)
			if not varal and require(Shared.Planta).livre(p.X, -14, p.Z, 1, 5) then varal, cf, lado = peca(id), c, l end
		end
	end
	local balanco = 0
	for i = -6, 6 do
		local p = cf * Vector3.new(0, 0, i * 0.7)
		T:Invoke("mover", 1, Vector3.new(p.X, -11, p.Z))
		sincronizar()
		jogar(0.08)
		balanco = math.max(balanco, (saiu(varal, "Pano2")))
	end
	check("o lençol balança com quem passa", balanco > 1, string.format("%.1f graus", balanco))
	jogar(4)
	EU:SetAttribute("Lanterna", false)
	local pe = cf * Vector3.new(0, 0, 9 * lado)
	T:Invoke("mover", 1, Vector3.new(pe.X, -11, pe.Z))
	sincronizar()
	EU:SetAttribute("Lanterna", false)
	cam.CFrame = CFrame.lookAt(olho.Position, cf * Vector3.new(0, -5, 0))
	H.ctx.Jogadores.olhar(f1, cam.CFrame.LookVector)
	jogar(0.2)
	EU:SetAttribute("Lanterna", false)
	Co.fim = nil
	local pediu = T:Invoke("assombro", "lencois", 1)
	jogar(1.6)
	local a, baixo, peito = Co.atual, math.huge, nil
	if a and a.corpo then
		for _, b in ipairs(a.corpo:GetDescendants()) do if b:IsA("Bone") then baixo = math.min(baixo, b.TransformedWorldCFrame.Y) end end
		local h = a.corpo:FindFirstChild("LowerTorso", true)
		peito = h and a.cf:PointToObjectSpace(h.TransformedWorldCFrame.Position)
	end
	local pano
	for _, p in ipairs(a and a.m:GetChildren() or {}) do if p.Name:sub(1, #a.nome + 2) == a.nome .. "__" then pano = p end end
	local folga = pano and (a.parte.Position - pano.Position).Magnitude
	check("a silhueta: sombra no pano, corpo atrás, pés no piso", pediu == true and a ~= nil and peito ~= nil and peito.Z * a.lado < -0.8 and baixo > -14.3 and baixo < -13.3 and folga ~= nil and folga < 0.9,
		string.format("sombra a %.2f do pano, corpo %.1f atrás, osso mais baixo a %.2f do piso", folga or -1, peito and -peito.Z * a.lado or -1, baixo + 14))
	if a then cam.CFrame = CFrame.lookAt(olho.Position, a.centro - Vector3.new(0, 1, 0)) end
	EU:SetAttribute("Lanterna", true)
	check("e some quando a lanterna chega", ate(3, function() jogar(0.1) return Co.atual == nil end) and Co.fim == "luz" and cam:FindFirstChild("VultoLocal") == nil, tostring(Co.fim))
	S.passo = passo
	limpo("os três cômodos no aparelho")
end)

parte("segredos", function() -- laboratório, parede do mural e ventilação neste aparelho; ele de rastro, medido osso a osso contra a chapa
	local Mundo, MV, Po, M, S = CLI("Mundo"), CLI("MonstroVisual"), H.ctx.Portas, H.ctx.monstro, H.ctx.assombro
	local Dutos, Du, V3 = require(Shared.Dutos), require(Shared.Planta).montar().dutos, Vector3.new
	local passo, tique, mpasso = S.passo, M.tique, M.passo
	S.passo = function() end
	T:Invoke("monstroOcultar")
	for _, t in ipairs({ "chave", "energia", "fusiveis" }) do T:Invoke("destrancar", t) end
	local function desenhadas()
		local n = 0
		for _, p in ipairs(workspace.Hotel.Salas:GetDescendants()) do if p:IsA("BasePart") and p.Transparency < 1 and p.LocalTransparencyModifier < 1 then n += 1 end end
		return n
	end
	-- pelo guarda-roupa para o laboratório
	local arm = H.ctx.Esconderijos.porId["porao/guarda_roupa_porao"]
	em(arm.entrada, Po.porId.lab_secreta.centro, 1.5)
	local antes = Mundo.ve("laboratorio")
	T:Invoke("esconder", 1, arm.id)
	T:Invoke("acao", 1, "fundo")
	sincronizar()
	cam.CFrame = CFrame.lookAt(olho.Position, Po.porId.lab_secreta.centro + V3(0, 4, 0))
	jogar(Config.SEGREDO.FUNDO_S + 1)
	local g1, d1 = saiu(arm.modelo, "Fundo")
	local g2 = saiu(arm.modelo, "PortaE")
	check("o fundo do guarda-roupa cede e atrás se vê o porão", not antes and Mundo.sala == "laboratorio" and Mundo.ve("porao") and (g1 > 30 or d1 > 1.5) and g2 > 60, string.format("%s; fundo %.0f graus %.1f studs, porta %.0f graus", tostring(Mundo.sala), g1, d1, g2))
	em(V3(50, -14, -58), V3(34, -8, -67), 1.5)
	local acesas = 0
	for _, l in ipairs(workspace.Hotel.Salas.laboratorio:GetDescendants()) do if l:IsA("Light") and l.Enabled and l.Name:sub(1, 4) ~= "Anel" then acesas += 1 end end
	R.desenhadas.laboratorio = desenhadas()
	check("o laboratório se ilumina e só ele é desenhado", acesas >= 2 and R.desenhadas.laboratorio < R.desenhadas.total * 0.3, acesas .. " luzes, " .. R.desenhadas.laboratorio .. " de " .. R.desenhadas.total)
	-- a parede do mural
	local parede = Po.porId.q106_107
	em(V3(47, 14, 15), V3(60, 18, 15), 1.5)
	local via = Mundo.ve("q107")
	Po.revelar(parede, f1, 0.8)
	jogar(2)
	local _, correu = saiu(parede.modelo, "Painel")
	check("a parede do mural corre e o 107 aparece", not via and Mundo.ve("q107") and correu > 4.3 and correu < 4.7, string.format("%.2f studs", correu))
	-- ventilação: a grade, a altura dos olhos
	Po.abrir(Po.porId.duto_cozinha, f1)
	local x, y, z = Dutos.ponto(Du.porId.duto_cozinha, 0)
	em(V3(x - 5, 0, z), V3(x, 2, z), 1.5)
	local g3 = saiu(Po.porId.duto_cozinha.modelo, "Grade")
	EU:SetAttribute("Agachado", true)
	EU:SetAttribute("Duto", true)
	x, y, z = Dutos.ponto(Du.porId.duto_cozinha, 28)
	em(V3(x, y, z), V3(x + 20, y + 2, z), 1.5)
	local olhos = cam.CFrame.Y - y
	R.desenhadas.duto = desenhadas()
	local ve = {}
	for _, s in ipairs(workspace.Hotel.Salas:GetChildren()) do if Mundo.ve(s.Name) then table.insert(ve, s.Name) end end
	check("a grade sai da frente e, de rastro, os olhos ficam entre o piso e o teto", g3 > 95 and g3 < 115 and Mundo.sala == "duto_cozinha" and olhos > 1 and olhos < 3.6, string.format("%.0f graus, %s, olhos a %.1f do piso", g3, tostring(Mundo.sala), olhos))
	check("lá dentro o aparelho só desenha o que se vê de lá", R.desenhadas.duto < R.desenhadas.total * 0.35, R.desenhadas.duto .. " partes: " .. table.concat(ve, " "))
	-- ele: cada osso dentro da chapa, no plano, na rampa e com o braço pela boca
	M.tique, M.passo = function() end, function() end
	local m, raiz = M.modelo, M.raiz
	for k, v in pairs({ Estado = "DUTO", Oculto = false, Dentro = false, Silencio = false, Rastro = true, Agachar = 0, Vel = Config.MONSTRO.VEL.DUTO }) do m:SetAttribute(k, v) end
	local function medir(id, s0, s1, acao)
		local r = Du.porId[id]
		local lado, alto, baixo, vezes = 0, 0, 0, 0
		m:SetAttribute("Acao", acao)
		m:SetAttribute("Salto", (m:GetAttribute("Salto") or 0) + 1)
		for i = 0, 30 do
			local s = math.min(s1, s0 + math.max(0, i - 12) * Config.MONSTRO.VEL.DUTO * 0.1)
			local px, py, pz, dx, dz, inc = Dutos.ponto(r, s)
			local p = V3(px + dx * math.min(s, 0), s < 0 and py - Du.dados.PISO or py, pz + dz * math.min(s, 0))
			raiz.CFrame = CFrame.lookAt(p, p + V3(dx, 0, dz))
			m:SetAttribute("Inclina", math.floor(math.deg(math.atan(inc)) + 0.5))
			jogar(0.1)
			if i > 12 then
				local eixo = CFrame.lookAt(MV.pos, MV.pos + V3(dx, inc, dz))
				for _, b in ipairs(MV.modelo:GetDescendants()) do
					if b:IsA("Bone") then
						local q = eixo:PointToObjectSpace(b.TransformedWorldCFrame.Position)
						if s >= 0 or -q.Z > -s then lado, alto, baixo = math.max(lado, math.abs(q.X)), math.max(alto, q.Y), math.min(baixo, q.Y) end
					end
				end
				vezes += 1
			end
		end
		return MV.modelo.Parent ~= nil and vezes > 10 and lado < 2.35 and alto < 4.5 and baixo > -0.35, string.format("%s %s: lado %.2f, de %.2f a %.2f", id, acao, lado, baixo, alto)
	end
	local a, ta = medir("duto_seguranca", 30, 38, "duto")
	local b, tb = medir("duto_lavanderia", 14, 22, "duto")
	local c, tc = medir("duto_cozinha", -Config.MONSTRO.DUTO.AJOELHA, -Config.MONSTRO.DUTO.AJOELHA, "boca")
	check("ele cabe na ventilação: no plano, na rampa e com o braço pela boca", a and b and c, table.concat({ ta, tb, tc }, "; "))
	m:SetAttribute("Rastro", false)
	m:SetAttribute("Inclina", 0)
	m:SetAttribute("Acao", "")
	M.tique, M.passo, S.passo = tique, mpasso, passo
	T:Invoke("monstroOcultar")
	M.reiniciar()
	EU:SetAttribute("Duto", nil)
	EU:SetAttribute("Agachado", false)
	limpo("os lugares secretos no aparelho")
end)

parte("corpos", function() -- as poses de quem joga, somadas às juntas de verdade
	local Corpos = CLI("Corpos")
	local caio = pessoas[2]
	T:Invoke("mover", 1, Vector3.new(0, 3, 40))
	T:Invoke("mover", 2, Vector3.new(6, 3, 32))
	sincronizar()
	local function pose(nome, atributos, conferir)
		for k, v in pairs(atributos) do caio:SetAttribute(k, v) end
		jogar(1.2)
		local m = caio.Character
		local q = dobrado(m)
		local certo, detalhe = conferir(m, q, m.HumanoidRootPart.Position.Y - m:FindFirstChildOfClass("Humanoid").HipHeight - 1)
		check("corpo do colega: " .. nome, certo, detalhe)
	end
	local function altura(m, q, piso, nomes) return pontoBaixo(m, q, nomes) - piso end
	pose("de pé com a lanterna", { Lanterna = true, Agachado = false }, function(m, q, piso)
		local mao = m.HumanoidRootPart.CFrame:PointToObjectSpace(q.RightHand.Position)
		return math.abs(altura(m, q, piso, PES)) < 0.05 and mao.Z < -1, string.format("pés a %.2f, mão %.1f à frente", altura(m, q, piso, PES), -mao.Z)
	end)
	pose("agachado com a lanterna", { Agachado = true }, function(m, q, piso)
		local a, b = altura(m, q, piso, { "LeftFoot" }), altura(m, q, piso, { "RightFoot" })
		local desceu = m.Head.Position.Y - q.Head.Position.Y
		return math.abs(a) < 0.13 and math.abs(b) < 0.13 and desceu > 1 and Corpos._corpos[caio].pesos.agachado > 0.98, string.format("pés a %.2f e %.2f do piso, cabeça desce %.1f", a, b, desceu)
	end)
	pose("de rastro na ventilação", { Duto = true }, function(m, q, piso)
		local maos, joelhos = altura(m, q, piso, { "LeftHand", "RightHand" }), altura(m, q, piso, { "LeftLowerLeg", "RightLowerLeg" })
		local topo = 0
		for nome, cf in pairs(q) do if nome ~= "HumanoidRootPart" then topo = math.max(topo, cf.Position.Y - piso) end end
		return math.abs(joelhos) < 0.3 and maos > -0.3 and maos < 0.45 and topo < 3.4, string.format("joelhos a %.2f, mãos a %.2f, o mais alto a %.2f", joelhos, maos, topo)
	end)
	caio:SetAttribute("Duto", nil)
	caio:SetAttribute("Agachado", false)
	T:Invoke("protegido", 2, -1)
	pose("caído", { Estado = "caido" }, function(m, q, piso)
		local pernas, maos = altura(m, q, piso, { "LeftLowerLeg", "RightLowerLeg" }), altura(m, q, piso, { "LeftLowerArm", "RightLowerArm" })
		return math.abs(pernas) < 0.2 and maos > -0.15 and maos < 0.4 and q.Head.Position.Y - piso < 2.8, string.format("pernas a %.2f, braços a %.2f do piso", pernas, maos)
	end)
	T:Invoke("protegido", 2, 400)
	caio:SetAttribute("Estado", "vivo")
	local cama
	for _, e in ipairs(H.ctx.Esconderijos.lista) do if e.tipo == "cama" then cama = cama or e end end
	caio.Character:PivotTo(H.ctx.Esconderijos.cfDentro(cama))
	pose("debaixo da cama", { EscTipo = "cama", Lanterna = false }, function(m, q)
		local y0, y1, baixo = cama.entrada.Y, -math.huge, pontoBaixo(m, q, { "UpperTorso", "LowerTorso", "LeftUpperLeg", "RightUpperLeg", "LeftHand", "RightHand" })
		for _, cf in pairs(q) do y1 = math.max(y1, cf.Y) end
		return math.abs(baixo - y0) < 0.15 and y1 - y0 < 1.8, string.format("a %.2f do piso, cabeça a %.2f", baixo - y0, y1 - y0)
	end)
	caio:SetAttribute("EscTipo", nil)
	T:Invoke("mover", 2, Vector3.new(4, 3, 36))
	caio.Character:PivotTo(CFrame.new(4, 3, 36))
	jogar(1)
	limpo("poses das pessoas")
end)

parte("megafone", function() -- o modelo na mão, a corrente da voz ligada no motor de verdade (sem ninguém falando) e os botões
	local Eco, Voz, PP, Corpos, Hud, Som = CLI("Eco"), CLI("Voz"), CLI("PrimeiraPessoa"), CLI("Corpos"), CLI("Hud"), CLI("Som")
	local MM, caio = Config.MEGAFONE.MAO, pessoas[2]
	local passo = H.ctx.monstro.passo
	H.ctx.monstro.passo = function() end
	-- o colega ergue: a mão esquerda no cabo quando o bocal está na boca
	caio:SetAttribute("Lanterna", true)
	caio:SetAttribute("Megafone", true)
	jogar(1.4)
	local m = caio.Character
	local q = dobrado(m)
	local cab, mao = q.Head, q.LeftHand
	local labio = cab * Vector3.new(0, -0.2 * m.Head.Size.Y, -0.5 * m.Head.Size.Z) + cab.LookVector * MM.LABIO
	local cabo = labio + cab.LookVector * (1.17 - 0.5) * MM.COLEGA - Vector3.new(0, (1.15 - 0.45) * MM.COLEGA, 0)
	local d = (mao * Vector3.new(0, -0.35 * m.LeftHand.Size.Y, 0) - cabo).Magnitude
	local dele = cam:FindFirstChild("MegafoneLocal")
	local bocal = dele and dele:GetPivot() * Vector3.new(0, 1.15 * MM.COLEGA, 1.17 * MM.COLEGA)
	local boca = (m.Head.CFrame * CFrame.new(0, -0.2 * m.Head.Size.Y, -0.5 * m.Head.Size.Z)).Position
	check("o colega leva o megafone à boca, com a mão no cabo", dele ~= nil and #dele:GetChildren() >= 8 and (bocal - boca).Magnitude < 0.3 and d < 0.6, string.format("bocal a %.2f dos lábios, mão a %.2f do cabo", bocal and (bocal - boca).Magnitude or -1, d))
	-- o meu, em primeira pessoa: inteiro no canto de baixo à esquerda, sem tapar o meio da tela
	EU:SetAttribute("Megafone", true)
	olharLivre()
	jogar(1.2)
	local eu = PP._partes()
	local x0, x1, y0, y1, perto = math.huge, -math.huge, math.huge, -math.huge, math.huge
	for _, p in ipairs(eu.mega and eu.mega:GetDescendants() or {}) do
		if p:IsA("BasePart") then
			for i = 0, 7 do
				local c = cam.CFrame:PointToObjectSpace(p.CFrame * (p.Size / 2 * Vector3.new(i % 2 * 2 - 1, math.floor(i / 2) % 2 * 2 - 1, math.floor(i / 4) * 2 - 1)))
				local f = math.tan(math.rad(cam.FieldOfView / 2)) * math.max(0.05, -c.Z)
				perto = math.min(perto, -c.Z)
				x0, x1, y0, y1 = math.min(x0, c.X / f / (800 / 360)), math.max(x1, c.X / f / (800 / 360)), math.min(y0, c.Y / f), math.max(y1, c.Y / f)
			end
		end
	end
	check("o meu fica no canto, sem tapar o meio", eu.mega ~= nil and eu.mega.Parent == eu.vm and x0 > -1 and x1 < -0.07 and x1 > -0.6 and y1 < 0.12 and y1 > -0.75 and eu.bracoE ~= nil and eu.bracoE.Parent == eu.vm, string.format("de %.2f a %.2f na largura e até %.2f na altura; a peça mais próxima a %.2f", x0, x1, y1, perto))
	-- a voz: microfones de verdade (sem ninguém falando), a corrente inteira ligada
	local mic, dele2 = Instance.new("AudioDeviceInput"), Instance.new("AudioDeviceInput")
	mic.Parent, dele2.Parent = pastas[1], pastas[2]
	jogar(0.6)
	check("o microfone é visto e o botão sabe que ele está fechado", Voz.como == "fechado" and mic:FindFirstChild("OuvidoDele") ~= nil, Voz.como)
	local pasta = game:GetService("SoundService"):FindFirstChild("MegafoneLocal")
	local soltos, fios = {}, 0
	for _, w in ipairs(pasta and pasta:GetDescendants() or {}) do
		if w:IsA("Wire") then
			fios += 1
			if not w.Connected then table.insert(soltos, tostring(w.SourceInstance) .. ">" .. tostring(w.TargetInstance)) end
		end
	end
	check("a corrente do eco: todo fio ligado no motor", Eco._vozes[EU] ~= nil and Eco._vozes[caio] ~= nil and Eco._vozes[caio].emissor.Parent == m.Head.BocaDoMegafone and fios >= 20 and #soltos == 0, fios .. " fios; soltos: " .. table.concat(soltos, ", "))
	EU:SetAttribute("Megafone", nil)
	caio:SetAttribute("Megafone", nil)
	mic:Destroy()
	dele2:Destroy()
	jogar(Config.MEGAFONE.ECO.CAUDA + 0.6)
	check("baixou: a corrente é desmontada e os modelos somem", next(Eco._vozes) == nil and cam:FindFirstChild("MegafoneLocal") == nil and eu.mega.Parent == nil)
	-- pedido, regra e recado de verdade: a frase vai ao servidor e volta para todos
	local Mg = H.ctx.megafone
	Mg.acao(f1, "megafone", true)
	Mg.acao(f1, "megafone_frase", "alo")
	jogar(0.3)
	local boca2 = EU.Character.Head:FindFirstChild("BocaDoMegafone")
	local som = boca2 and boca2:FindFirstChild("megafone")
	check("a frase volta do servidor e sai do megafone, só o pedaço dela", Mg.diag.frases >= 1 and som ~= nil and som.PlaybackRegionsEnabled and som.PlaybackRegion.Max - som.PlaybackRegion.Min > 2, som and tostring(som.PlaybackRegion))
	Mg.acao(f1, "megafone", false)
	H.ctx.monstro.passo = passo
	limpo("megafone no aparelho")
end)

parte("loja", function() -- o que se comprou, com os modelos e as telas do motor de verdade
	local Estado, Hud, Paineis, Menus, PP, Radar, Socorro, Corpos = CLI("Estado"), CLI("Hud"), CLI("Paineis"), CLI("Menus"), CLI("PrimeiraPessoa"), CLI("Radar"), CLI("Socorro"), CLI("Corpos")
	local C, caio = Config.LOJA, pessoas[2]
	local passo = H.ctx.monstro.passo
	H.ctx.monstro.passo = function() end
	-- lanterna especial na minha mão: inteira, sem tapar o meio da tela, com o feixe dela
	local comum = PP._partes().lanterna
	EU:SetAttribute("Itens", "lanterna,radar,vip")
	EU:SetAttribute("Lanterna", true)
	olharLivre()
	jogar(1)
	local eu = PP._partes()
	local dentro, perto = 0, math.huge
	for _, p in ipairs(eu.lanterna and eu.lanterna:GetDescendants() or {}) do
		if p:IsA("BasePart") then
			local c = cam.CFrame:PointToObjectSpace(p.Position)
			local f = math.tan(math.rad(cam.FieldOfView / 2)) * math.max(0.05, -c.Z)
			perto = math.min(perto, -c.Z)
			if math.abs(c.X / f / (800 / 360)) < 0.2 and math.abs(c.Y / f) < 0.35 then dentro += 1 end
		end
	end
	check("a lanterna especial fica no canto, com o feixe dela", eu.lanterna ~= comum and eu.lanterna.Parent == eu.vm and #eu.lanterna:GetChildren() >= 4 and dentro == 0 and eu.luz.Range == C.LANTERNA.ALCANCE and eu.luz.Enabled, #eu.lanterna:GetChildren() .. " partes, " .. dentro .. " no meio, a " .. string.format("%.2f", perto))
	-- a do colega, na mão dele, e o megafone dourado
	caio:SetAttribute("Itens", "lanterna,vip")
	caio:SetAttribute("Lanterna", true)
	caio:SetAttribute("Megafone", true)
	jogar(1)
	local dele = Corpos._corpos[caio]
	check("o colega aparece com o que comprou", dele.molde.lanterna.Name == "LanternaEspecial" and dele.molde.megafone.Name == "MegafoneVip" and (dele.lanterna:GetPivot().Position - caio.Character.RightHand.Position).Magnitude < 2)
	caio:SetAttribute("Megafone", nil)
	-- o mostrador do radar
	jogar(0.4)
	local r = PG.Hud:FindFirstChild("Radar")
	check("o radar está na tela", r ~= nil and r.Visible and r.Tela ~= nil and Hud.retangulos().radar ~= nil)
	local cab = EU.Character.Head.Position
	for i = 1, 4 do
		Evento:Fire({ tipo = "radar", pos = cab + Vector3.new(0, -3, -20) })
		jogar(0.3)
	end
	check("e aponta para ele", Radar.dist ~= nil and math.abs(Radar.dist - 20) < 2 and r.Tela.Ele.Visible and r.Faixa.TextLabel.Text ~= "", tostring(Radar.dist))
	Evento:Fire({ tipo = "radar" })
	jogar(0.4)
	check("silêncio: some", Radar.dist == nil and not r.Tela.Ele.Visible)
	-- a oferta de quem caiu
	local resumo = T:Invoke("resumo")
	for _, j in ipairs(resumo.rodada.jogadores) do if j.id == 1 then j.estado, j.vida, j.ate, j.volta = "caido", 0, Estado.agora() + 30, nil end end
	EU:SetAttribute("Estado", "caido")
	EU:SetAttribute("Saldo_renascer", 0)
	EU:SetAttribute("Fichas", 200)
	Resumo:Fire(resumo)
	CLI("Eventos").situacao()
	jogar(0.4)
	local o = PG:FindFirstChild("Socorro") and PG.Socorro:FindFirstChild("Oferta")
	check("caído: a oferta, com o preço e as fichas", Socorro.situacao() == "caido" and o ~= nil and o:FindFirstChild("Comprar") ~= nil and o:FindFirstChild("Trocar") ~= nil, tostring(Socorro.situacao()))
	EU:SetAttribute("Estado", "vivo")
	sincronizar()
	CLI("Eventos").situacao()
	jogar(0.4)
	check("de pé: ela some", PG.Socorro:FindFirstChild("Oferta") == nil)
	EU:SetAttribute("Itens", "")
	caio:SetAttribute("Itens", nil)
	jogar(0.5)
	check("sem os itens volta tudo ao comum", PG.Hud:FindFirstChild("Radar") == nil and PP.molde(EU, "Lanterna").Name == "Lanterna" and PP._partes().luz.Range == Config.LANTERNA.ALCANCE)
	-- uniforme: as minhas mãos e mangas em primeira pessoa e a lanterna do colega por dentro do punho
	local U, molde, PASTA = require(Mods.Uniformes), require(Mods.Modelos).molde, require(Shared.LojaRegra).PASTA
	local maus = {}
	EU:SetAttribute("Megafone", true)
	for _, pele in ipairs({ "mensageiro", "governanta", "zelador", "gerente", "honra" }) do
		if not U.vestir(EU.Character, pele, molde("uni_" .. pele)) then table.insert(maus, pele .. " não veste") end
		olharLivre()
		jogar(1.2)
		local p = PP._partes()
		for lado, q in pairs({ Right = { p.braco, p.lanterna }, Left = { p.bracoE, p.mega } }) do
			local n, luva = 0, nil
			for _, x in ipairs(q[1] and q[1]:GetChildren() or {}) do
				if x:IsA("MeshPart") and x:FindFirstChildOfClass("SurfaceAppearance") and x.Transparency == 0 and x.LocalTransparencyModifier == 0 then n += 1 end
				if x:FindFirstChild("Punho") then luva = x end
			end
			if n ~= 2 or not luva or q[1].Parent ~= p.vm or q[1].PrimaryPart.Transparency ~= 1 then
				table.insert(maus, string.format("%s %s: %d partes", pele, lado, n))
			else
				local d = math.huge -- o que ela segura passa por dentro da mão fechada
				for _, x in ipairs(q[2]:GetDescendants()) do
					if x:IsA("BasePart") then
						local o, h = x.CFrame:PointToObjectSpace(luva.Punho.WorldPosition), x.Size / 2
						d = math.min(d, Vector3.new(math.max(0, math.abs(o.X) - h.X), math.max(0, math.abs(o.Y) - h.Y), math.max(0, math.abs(o.Z) - h.Z)).Magnitude)
					end
				end
				if d > 0.06 or math.abs(luva.Size.X - Config.MAO.LUVA.LARGURA) > 0.01 then table.insert(maus, string.format("%s %s: mão a %.2f, luva de %.2f", pele, lado, d, luva.Size.X)) end
			end
		end
	end
	check("as minhas mãos aparecem de uniforme, segurando a lanterna e o megafone", #maus == 0, table.concat(maus, "; "):sub(1, 400))
	EU:SetAttribute("Megafone", nil)
	U.vestir(EU.Character, "propria")
	jogar(0.6)
	check("sem ele volta a minha mão", PP._partes().braco.PrimaryPart.Transparency == 0 and not EU.Character:FindFirstChild(PASTA))
	U.vestir(caio.Character, "zelador", molde("uni_zelador"))
	caio:SetAttribute("Lanterna", true)
	jogar(1.2)
	dele = Corpos._corpos[caio]
	local punho = caio.Character[PASTA].RightHand.Punho.WorldCFrame
	local cabo = dele.lanterna:GetPivot():PointToObjectSpace(punho.Position)
	check("o colega de luva segura a lanterna pelo cabo", (dele.pesos.luva or 0) > 0.95 and Vector2.new(cabo.X, cabo.Y).Magnitude < 0.35 and math.abs(cabo.Z) < 0.6, string.format("%s, a %.2f do eixo e %.2f ao longo", tostring(dele.pesos.luva), Vector2.new(cabo.X, cabo.Y).Magnitude, cabo.Z))
	U.vestir(caio.Character, "propria")
	jogar(0.4)
	H.ctx.monstro.passo = passo
	limpo("loja no aparelho")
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
		tela("microfone", function() CLI("PainelMicrofone").abrir() end, "microfone")
		tela("frases do megafone", function() Hud.megafone(true, { 0, 1, 2, 0, 0, 13 }) Hud.microfone("ligado", 2) end)
		Hud.megafone(false)
		tela("pausa", function() Menus.pausa() end, "pausa")
		for _, k in ipairs(Config.LOJA.ORDEM) do if k == "megafone" or require(Shared.Ids).produtos[k] then tela("loja " .. k, function() Menus.loja(nil, k) end, "loja") end end
		for _, itens in ipairs({ "", "skins,vip" }) do
			tela("guarda-roupa " .. itens, function()
				EU:SetAttribute("Itens", itens)
				CLI("Vitrine").roupas(nil, "skins")
				local n = 0
				for _, x in ipairs(PG.Paineis.guarda_roupa:GetChildren()) do if x.Name:find("^Traje_") then n += 1 end end
				if n ~= 6 then error(n .. " trajes") end
			end, "guarda_roupa")
		end
		EU:SetAttribute("Itens", "")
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
	local L = T:Invoke("lugares")
	usar(1, "chave", 1, L.chave)
	usar(1, "gerador", 1, L.fixos.gerador1.pos)
	usar(2, "gerador", 2, L.fixos.gerador2.pos)
	ate(5, function() jogar(0.1) return etapa() == "fusiveis" end)
	for i, f in ipairs(L.fusiveis) do
		local m = L.moveis[tostring(i)]
		if m then usar(i % 2 + 1, "movel", m, L.fixos[m].pos) end
		usar(i % 2 + 1, "fusivel", i, f)
	end
	usar(1, "caixa", 1, L.fixos.caixa.pos)
	usar(2, "caixa", 1, L.fixos.caixa.pos)
	for i = 1, 3 do
		usar(1, "gravador", 1, L.fixos.gravador.pos)
		ate(6, function() jogar(0.1) return H.ctx.roteiro.cap.fitas[i] == true end)
	end
	check("até as gravações", etapa() == "codigo", etapa())
	limpo("chave, energia, fusíveis e fitas no aparelho")
	-- as telas da segurança: a câmera do saguão mostra ele quando ele está lá, e só ela
	local Ids = require(Shared.Ids)
	T:Invoke("monstroEm", Vector3.new(0, 0, 20), 0)
	T:Invoke("mover", 1, Vector3.new(42, 3, 10))
	sincronizar()
	jogar(1)
	local com, sem, apagadas = {}, 0, 0
	for _, g in ipairs(workspace.Hotel:GetDescendants()) do
		local img = g.Name == "TelaLocal" and g:FindFirstChildWhichIsA("ImageLabel", true)
		if img then
			local nome
			for k, id in pairs(Ids.imagens) do if img.Image == "rbxassetid://" .. string.format("%.0f", id) then nome = k end end
			if not g.Enabled or not nome then apagadas += 1 elseif nome:sub(-2) == "_m" then table.insert(com, nome) else sem += 1 end
		end
	end
	check("a câmera do saguão mostra ele, as outras o hotel vazio", #com == 1 and com[1] == "cam_saguao_m" and sem == 5 and apagadas == 0, table.concat(com, " ") .. " / " .. sem .. " / apagadas " .. apagadas)
	T:Invoke("monstroOcultar")
	local fotos, baixou, ruins = {}, false, {}
	for k, id in pairs(Ids.imagens) do
		local i = Instance.new("ImageLabel")
		i.Name, i.Image = k, "rbxassetid://" .. string.format("%.0f", id)
		table.insert(fotos, i)
	end
	task.spawn(function()
		game:GetService("ContentProvider"):PreloadAsync(fotos, function(c, s) if s ~= Enum.AssetFetchStatus.Success then table.insert(ruins, tostring(c) .. " " .. s.Name) end end)
		baixou = true
	end)
	check("todas as imagens do jogo baixam", ate(20, function() task.wait(0.2) return baixou end) and #ruins == 0 and #fotos >= 24, #fotos .. " " .. table.concat(ruins, ", "))
	limpo("telas da segurança")
	usar(1, "teclado", 1, L.fixos.teclado.pos)
	local c = T:Invoke("lugares").codigo
	T:Invoke("acao", 1, "codigo", { c[1], c[2], c[3] })
	jogar(0.5)
	check("código certo", etapa() == "imitacao", etapa())
end)

parte("reflexos", function() -- um a mais: quatro figuras neste aparelho, com as juntas, a lanterna e o feixe de verdade
	local Corpos, Hud, RC = CLI("Corpos"), CLI("Hud"), Config.IMITACAO.RODA
	T:Invoke("mover", 1, Vector3.new(26, 3, 44))
	T:Invoke("mover", 2, Vector3.new(27, 3, 41))
	local x
	local function roda(n)
		return ate(30, function()
			jogar(0.1)
			x = T:Invoke("reflexos")
			return x.fase == "roda" and #x.figuras == 4 and x.diag.rodas == n
		end)
	end
	local function corpoDe(f) return Corpos._corpos[Corpos._figuras[f.modelo]] end
	check("quatro figuras chegam ao aparelho", roda(1) and ate(3, function()
		jogar(0.1)
		local n = 0
		for _, f in ipairs(x.figuras) do local c = corpoDe(f) if c and c.r15 then n += 1 end end
		return n == 4
	end), x.fase)
	sincronizar()
	for _, f in ipairs(H.ctx.falsos) do H.ctx.Jogadores.ligar(f, true) end
	jogar(RC.SURGE_S + 1.5)
	local falso, certo
	for i, f in ipairs(x.figuras) do if f.falso then falso = i elseif f.dono == 1 then certo = i end end
	certo = certo or (falso == 1 and 2 or 1)
	local ruins, luzes = {}, 0
	for i, f in ipairs(x.figuras) do
		local c, m = corpoDe(f), f.modelo
		local q = dobrado(m)
		local pe = pontoBaixo(m, q, PES) - f.pos.Y
		if math.abs(pe) > 0.05 then table.insert(ruins, string.format("%d pés a %.2f", i, pe)) end
		if c.some > 0.01 or m.Head.LocalTransparencyModifier > 0.01 or not c.halo or c.halo.Brightness <= 0 then table.insert(ruins, i .. " não surgiu") end
		if (c.pesos.parado or 0) < 0.98 then table.insert(ruins, i .. " sem pose") end
		if not f.falso and m:GetAttribute("Lanterna") then
			luzes += 1
			local mao = m.HumanoidRootPart.CFrame:PointToObjectSpace(q.LeftHand.Position)
			if mao.Z > -1 then table.insert(ruins, i .. " lanterna baixa") end
			local p = c.lanterna and c.lanterna:GetPivot().Position
			if not p or (p - m.LeftHand.Position).Magnitude > 1.3 or (p - m.LeftHand.Position).Magnitude > (p - m.RightHand.Position).Magnitude then table.insert(ruins, i .. " lanterna fora da mão esquerda") end
			local feixe = m.Head:FindFirstChild("Feixe")
			local l = feixe and feixe:FindFirstChildWhichIsA("SpotLight")
			local quer = m:GetAttribute("Olhar")
			if not l or not l.Enabled or typeof(quer) ~= "Vector3" or feixe.WorldCFrame.LookVector:Dot(quer.Unit) < 0.97 then table.insert(ruins, i .. " feixe") end
		end
		local quer = m:GetAttribute("Olhar")
		if typeof(quer) == "Vector3" and Vector3.new(quer.X, 0, quer.Z).Unit:Dot(m.HumanoidRootPart.CFrame.LookVector) < 0.995 then table.insert(ruins, i .. " não virou") end
	end
	check("de pé no piso, à vista, com lanterna e feixe na mão do espelho", #ruins == 0 and luzes >= 2, luzes .. " acesas " .. table.concat(ruins, "; "))
	-- agacham com o dono; o falso não
	for _, f in ipairs(H.ctx.falsos) do H.ctx.Jogadores.agachar(f, true) end
	jogar(2)
	local tortos = {}
	for i, f in ipairs(x.figuras) do
		local m = f.modelo
		local q = dobrado(m)
		local a, b, desceu = pontoBaixo(m, q, { "LeftFoot" }) - f.pos.Y, pontoBaixo(m, q, { "RightFoot" }) - f.pos.Y, m.Head.Position.Y - q.Head.Position.Y
		if f.falso then
			if desceu > 0.5 then table.insert(tortos, "o falso agachou") end
		elseif math.abs(a) > 0.13 or math.abs(b) > 0.13 or desceu < 1 then table.insert(tortos, string.format("%d pés %.2f %.2f desce %.1f", i, a, b, desceu)) end
	end
	check("o reflexo agacha com o dono, com os pés no piso; o falso não", #tortos == 0, table.concat(tortos, "; "))
	for _, f in ipairs(H.ctx.falsos) do H.ctx.Jogadores.agachar(f, false) end
	-- o botão, no idioma da pessoa
	local PPS = SERVICOS.ProximityPromptService
	local botao = x.figuras[certo].modelo.HumanoidRootPart:FindFirstChild("Prompt")
	PPS.PromptShown:Fire(botao, Enum.ProximityPromptInputType.Touch)
	jogar(0.4)
	check("o botão de apontar aparece", Hud.prompt ~= nil and Hud.prompt.acao == "Apontar" and #tostring(Hud.prompt.objeto) > 0, Hud.prompt and Hud.prompt.acao .. " / " .. tostring(Hud.prompt.objeto))
	PPS.PromptHidden:Fire(botao)
	-- quanto custam quatro figuras
	local q0, g0 = quadros, gasto
	jogar(2)
	R.msReflexos = math.floor((gasto - g0) / (quadros - q0) * 100000) / 100
	limpo("um a mais no aparelho")
	-- erra: o reflexo se desfaz e ele vem
	local alvo = x.figuras[certo]
	local corpo, proxy = corpoDe(alvo), Corpos._figuras[alvo.modelo]
	T:Invoke("mover", 1, alvo.pos + Vector3.new(4, 3, 0))
	ate(5, function() jogar(0.1) return T:Invoke("reflexoApontar", 1, certo) == true end)
	sincronizar()
	jogar(1)
	check("apontar um reflexo: ele se desfaz neste aparelho", corpo.some > 0.98 and T:Invoke("reflexos").fase == "castigo", string.format("%.2f %s", corpo.some, T:Invoke("reflexos").fase))
	check("a roda recomeça e as figuras antigas somem da lista", roda(2) and Corpos._figuras[alvo.modelo] == nil and Corpos._corpos[proxy] == nil, x.fase .. " " .. x.diag.rodas)
	jogar(RC.SURGE_S + 0.5)
	for i, f in ipairs(x.figuras) do if f.falso then falso = i end end
	alvo = x.figuras[falso]
	corpo = corpoDe(alvo)
	T:Invoke("mover", 2, alvo.pos + Vector3.new(0, 3, 4))
	ate(5, function() jogar(0.1) return T:Invoke("reflexoApontar", 2, falso) == true end)
	jogar(1)
	local liso = alvo.modelo:FindFirstChild("RostoLiso")
	check("achado: o rosto fica liso e o corpo se torce", liso ~= nil and (corpo.pesos.revelado or 0) > 0.95 and math.abs(pontoBaixo(alvo.modelo, dobrado(alvo.modelo), PES) - alvo.pos.Y) < 0.05, tostring(liso) .. " " .. string.format("%.2f", corpo.pesos.revelado or 0))
	check("o elevador abre", ate(8, function() jogar(0.1) return etapa() == "elevador" end), etapa())
	limpo("acerto, erro e castigo no aparelho")
end)

parte("fuga", function()
	T:Invoke("mover", 1, Vector3.new(35, 3, 40))
	T:Invoke("mover", 2, Vector3.new(36, 3, 39))
	check("elevador desce", ate(14, function() jogar(0.1) return etapa() == "fuga" end), etapa())
	usar(1, "alavanca", 1, T:Invoke("lugares").fixos.alavanca.pos)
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
	table.sort(tempos) -- o pior quadro muda de lugar a cada corrida (a máquina do teste é dividida): o que compara versões é o ms99
	local function ms(s) return math.floor(s * 100000) / 100 end
	R.quadros, R.msPorQuadro, R.ms99, R.msPior = quadros, ms(gasto / quadros), ms(tempos[math.ceil(quadros * 0.99)]), ms(tempos[quadros])
	print(string.format("%d quadros, %.2f ms por quadro no processador do servidor, 99%% abaixo de %.2f, pior %.1f", quadros, R.msPorQuadro, R.ms99, R.msPior))
	table.sort(lentos, function(a, b) return a.ms > b.ms end)
	R.lentos, R.modulos = {}, {}
	for k, m in pairs(modulos) do R.modulos[k] = string.format("%.2f ms, pior %.1f, %d acima de 3", m.soma / quadros * 1000, m.pior * 1000, m.picos) print("módulo " .. k .. ": " .. R.modulos[k]) end
	for i = 1, math.min(8, #lentos) do
		R.lentos[i] = string.format("%.1f ms em %s (%s)", lentos[i].ms, lentos[i].em, lentos[i].passo)
		print("lento: " .. R.lentos[i])
	end
	local d = H.diagnosticar()
	check("servidor sem erro", #d.erros == 0, d.erros[1])
end)

return concluir(104)

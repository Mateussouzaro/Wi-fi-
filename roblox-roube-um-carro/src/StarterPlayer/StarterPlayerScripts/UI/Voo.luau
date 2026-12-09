-- Voo até a chave no cliente (v3; Story: ROUBE-V3-VOO). O SERVIDOR move o personagem (ServerStorage/Modules/VooChave);
-- aqui é só o visual, lido dos atributos Remotes.ATRIBUTOS.JogadorVoo de cada jogador:
--   - jogador local: controles travados enquanto Voando (PlayerModule), câmera volta da chave para o próprio personagem
--     e segue o voo com o campo de visão aberto (Config.VOO.FOV), faixa "VOANDO ATÉ A CHAVE!" e linhas de vento na tela;
--   - todos os jogadores: rastro de vento (Trail) no personagem, poeira na decolagem (VooDe) e no pouso (VooPousoEm).
-- A pose (decolagem, braços para a frente, pouso) é do UI/Poses.
-- ROUBE-BONITO-FX (Config.FX, com UI/Efeitos): rampa do campo de visão pelo progresso do voo, nuvenzinhas atrás de quem
-- voa, onda de choque + tremor no pouso e voo LISO para todo mundo: cada cliente redesenha o HumanoidRootPart de quem voa
-- pelo mesmo arco do servidor (Shared/Voo.cframe com VooDe/VooAte/VooInicio/VooFim e o relógio do servidor), em vez de
-- esperar a física replicada (que chega a ~20-30 Hz e treme). Só local: o servidor continua dono da física.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local VooUI = {}

--- Linhas de vento da tela no progresso u (0..1) e tempo t: { { x, y, comprimento, transparencia } } em fração da tela.
--- Mais fortes no meio do voo; deslizam para trás (para fora do centro) com o tempo.
function VooUI.linhas(u: number, t: number, n: number)
	local forca = math.sin(math.clamp(u, 0, 1) * math.pi)
	local l = {}
	for i = 1, n do
		local lado = (i % 2 == 0) and 1 or -1
		local y = 0.12 + 0.76 * ((i * 0.37) % 1)
		local fase = (t * 2.2 + i * 0.29) % 1
		local x = 0.5 + lado * (0.2 + 0.28 * fase)
		table.insert(l, { x = x, y = y, comp = 0.06 + 0.1 * forca, transp = 1 - 0.7 * forca * (1 - fase) })
	end
	return l
end

--- Progresso u (0..1) do voo de `p` agora, ou nil (não está no ar).
function VooUI.progresso(p, agora: number): number?
	local vi, vf = p:GetAttribute("VooInicio") or 0, p:GetAttribute("VooFim") or 0
	if p:GetAttribute("Voando") ~= true or vi <= 0 or vf <= vi then return nil end
	local u = (agora - vi) / (vf - vi)
	if u < 0 or u >= 1 then return nil end
	return u
end

--- CFrame do HumanoidRootPart de `p` no arco do servidor agora (Shared/Voo), ou nil.
function VooUI.cframeArco(Voo, p, agora: number)
	local u = VooUI.progresso(p, agora)
	local de, ate = p:GetAttribute("VooDe"), p:GetAttribute("VooAte")
	if not u or typeof(de) ~= "Vector3" or typeof(ate) ~= "Vector3" then return nil end
	return Voo.cframe(de, ate, Voo.altura((ate - de).Magnitude), u), u
end

function VooUI.criar(ctx)
	local Tema, Config = ctx.Tema, ctx.Config
	local C, V = Tema.COR, Config.VOO
	local eu = ctx.jogador
	local Voo = require(RS:WaitForChild("Shared"):WaitForChild("Voo"))
	local F = Config.FX
	local function efeitos() return ctx.modulos.Efeitos end
	local tela = ctx.tela("RoubeVoo", 6)
	local raiz = ctx.raiz(tela)
	VooUI.tela = tela

	-- faixa e linhas de vento (só do jogador local)
	local faixa = Tema.novo("Frame", { Name = "Faixa", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 88),
		Size = UDim2.fromOffset(250, 38), BackgroundColor3 = C.azul, BorderSizePixel = 0, Visible = false }, raiz)
	Tema.canto(faixa, 12)
	Tema.borda(faixa, C.escuro, 2.5)
	Tema.rotulo(faixa, { nome = "Texto", texto = "🦸 " .. ctx.t("voo_voando"), tam = 16, peso = "pesado", italico = true, contorno = 2 })
	local vento = Tema.novo("Frame", { Name = "Vento", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, tela)
	local NL = 10
	local tracos = {}
	for i = 1, NL do
		tracos[i] = Tema.novo("Frame", { Name = "Linha" .. i, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0, Size = UDim2.new(0.1, 0, 0, 3), BackgroundTransparency = 1 }, vento)
	end
	VooUI.faixa, VooUI.vento = faixa, vento

	-- controles
	local controles = nil
	local function travar(sim)
		pcall(function()
			if not controles then
				local pm = require(eu:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
				controles = pm:GetControls()
			end
			if sim then controles:Disable() else controles:Enable() end
		end)
		VooUI.travado = sim
	end
	VooUI.travar = travar

	-- efeitos no mundo
	local pastaFx = nil
	local function fx()
		if pastaFx and pastaFx.Parent then return pastaFx end
		pastaFx = Instance.new("Folder")
		pastaFx.Name = "VooFX"
		pastaFx.Parent = workspace
		return pastaFx
	end
	--- Poeira: anel de bolas brancas que abre e some no chão em `pos`.
	function VooUI.poeira(pos: Vector3, grande: boolean)
		local n = grande and 8 or 6
		for i = 1, n do
			local a = (i / n) * math.pi * 2
			local p = Instance.new("Part")
			p.Name = "Poeira"
			p.Shape = Enum.PartType.Ball
			p.Material = Enum.Material.SmoothPlastic
			p.Color = Color3.fromRGB(235, 225, 205)
			p.Size = Vector3.new(1.6, 1.6, 1.6)
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Transparency = 0.15
			p.CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * 1.5, 0.6, math.sin(a) * 1.5))
			p.Parent = fx()
			local r = grande and 7 or 5
			Tema.animar(p, 0.45, { CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * r, 1.2, math.sin(a) * r)),
				Size = Vector3.new(3.4, 3.4, 3.4), Transparency = 1 })
			task.delay(0.5, function() p:Destroy() end)
		end
	end
	local rastros = setmetatable({}, { __mode = "k" }) -- [character] = { Trail, Attachment, Attachment }
	local function tirarRastro(ch)
		local r = ch and rastros[ch]
		if not r then return end
		for _, o in ipairs(r) do pcall(function() o:Destroy() end) end
		rastros[ch] = nil
	end
	--- Rastro de vento no personagem (dois traços brancos, do ombro ao pé).
	function VooUI.rastro(ch)
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if not hrp or rastros[ch] then return end
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Name, a1.Name = "VentoCima", "VentoBaixo"
		a0.Position, a1.Position = Vector3.new(0, 1.4, 0.4), Vector3.new(0, -1.6, 0.4)
		a0.Parent, a1.Parent = hrp, hrp
		local tr = Instance.new("Trail")
		tr.Name = "Vento"
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(180, 220, 255))
		tr.Transparency = NumberSequence.new(0.35, 1)
		tr.Lifetime = 0.4
		tr.LightEmission = 0.6
		tr.FaceCamera = true
		tr.Parent = hrp
		rastros[ch] = { tr, a0, a1 }
	end

	-- câmera do jogador local
	local cam = workspace.CurrentCamera
	local fovAntes = nil
	local function cameraVoo(sim)
		cam = workspace.CurrentCamera
		if not cam then return end
		pcall(function()
			if sim then
				local hum = eu.Character and eu.Character:FindFirstChildOfClass("Humanoid")
				cam.CameraType = Enum.CameraType.Custom
				if hum then cam.CameraSubject = hum end
				fovAntes = fovAntes or cam.FieldOfView
				if not efeitos() then Tema.animar(cam, 0.35, { FieldOfView = V.FOV }) end -- com Efeitos: rampa por quadro
			elseif fovAntes then
				Tema.animar(cam, 0.4, { FieldOfView = fovAntes })
				fovAntes = nil
			end
		end)
	end

	-- atributos de cada jogador
	local function ligar(p)
		p:GetAttributeChangedSignal("VooFim"):Connect(function()
			local fim = p:GetAttribute("VooFim") or 0
			if fim <= 0 then return end
			local de = p:GetAttribute("VooDe")
			if typeof(de) == "Vector3" then VooUI.poeira(de - Vector3.new(0, 2.6, 0), false) end
			VooUI.rastro(p.Character)
			if p == eu then cameraVoo(true) end
		end)
		p:GetAttributeChangedSignal("VooPousoEm"):Connect(function()
			local ate = p:GetAttribute("VooAte")
			tirarRastro(p.Character)
			if typeof(ate) == "Vector3" then VooUI.poeira(ate - Vector3.new(0, 2.6, 0), true) end
			local FX = efeitos()
			if FX and typeof(ate) == "Vector3" and FX.perto(ate) then -- onda de choque no pouso
				local pe = ate - Vector3.new(0, 2.6, 0)
				FX.anel(pe, Color3.new(1, 1, 1), F.CHOQUE_RAIO, F.CHOQUE_T)
				FX.anel(pe, C.neon, F.CHOQUE_RAIO * 0.6, F.CHOQUE_T * 0.8)
				FX.bola(pe + Vector3.new(0, 1, 0), Color3.new(1, 1, 1), 9, 0.3)
				if p == eu then FX.tremer(F.TREMOR, F.TREMOR_T) end
			end
			if p == eu then
				cameraVoo(false)
				ctx.som("uau")
			end
		end)
		p:GetAttributeChangedSignal("Voando"):Connect(function()
			if p:GetAttribute("Voando") ~= true then tirarRastro(p.Character) end
			if p == eu then
				local sim = eu:GetAttribute("Voando") == true
				travar(sim)
				if not sim then cameraVoo(false) end
			end
		end)
	end
	local achouEu = false
	for _, p in ipairs(Players:GetPlayers()) do
		ligar(p)
		if p == eu then achouEu = true end
	end
	if not achouEu then ligar(eu) end
	Players.PlayerAdded:Connect(ligar)

	-- tela: faixa e vento a cada quadro enquanto o jogador local voa
	local function atualizar()
		local agora = ctx.agora()
		local vi, vf = eu:GetAttribute("VooInicio") or 0, eu:GetAttribute("VooFim") or 0
		local voando = eu:GetAttribute("Voando") == true
		local u = (voando and vf > vi and vi > 0) and math.clamp((agora - vi) / (vf - vi), 0, 1) or nil
		faixa.Visible = voando and not ctx.menuAberto
		vento.Visible = u ~= nil
		local cam2 = workspace.CurrentCamera
		if u and fovAntes and cam2 and efeitos() then cam2.FieldOfView = efeitos().fovVoo(fovAntes, V.FOV, u) end
		if u then
			for i, l in ipairs(VooUI.linhas(u, os.clock(), NL)) do
				local tr = tracos[i]
				tr.Position = UDim2.fromScale(l.x, l.y)
				tr.Size = UDim2.new(l.comp, 0, 0, 3)
				tr.BackgroundTransparency = l.transp
			end
		end
	end
	VooUI.atualizar = atualizar

	-- voo liso e nuvenzinhas de TODOS os jogadores (ROUBE-BONITO-FX)
	local ultimaNuvem = setmetatable({}, { __mode = "k" })
	function VooUI.suavizar(agora: number)
		local FX = efeitos()
		local lista = Players:GetPlayers()
		local temEu = false
		for _, p in ipairs(lista) do if p == eu then temEu = true end end
		if not temEu then table.insert(lista, eu) end
		for _, p in ipairs(lista) do
			local ch = p.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			local cf = hrp and VooUI.cframeArco(Voo, p, agora)
			if cf and (not FX or FX.perto(cf.Position)) then
				if F.SUAVIZAR then hrp.CFrame = cf end
				local t = os.clock()
				if FX and t - (ultimaNuvem[p] or 0) >= F.NUVEM_INTERVALO then
					ultimaNuvem[p] = t
					FX.nuvem(cf.Position - cf.LookVector * 2.5)
				end
			end
		end
	end
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(VooUI.suavizar, ctx.agora())
		if not ok and not VooUI.erroSuave then VooUI.erroSuave = err warn("[Voo] " .. tostring(err)) end
	end)
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(atualizar)
		if not ok and not VooUI.erro then VooUI.erro = err warn("[Voo] " .. tostring(err)) end
	end)
end

return VooUI

-- HUD de carga (G4a, plan-v2 §2; design/brief-v2.md §1.4 e §1.7; Story: ROUBE-V2-G2). Enquanto o jogador carrega um
-- carro (atributo Carregando): caixa embaixo com o carro (cor da raridade), "Leve até sua base!", a distância e uma
-- seta que aponta para a base em relação à câmera; no mundo, um feixe (Beam) do jogador até o tapete de entrega da
-- própria base, que brilha (Highlight). Base cheia: aviso para vender na barraca. Entrega: aviso + som.
local RunService = game:GetService("RunService")

local Carga = {}

--- Ângulo (graus, 0 = para cima na tela, horário) da seta para `alvo`, vista da câmera `camCf` a partir de `de`.
function Carga.angulo(camCf: CFrame, de: Vector3, alvo: Vector3): number
	local v = camCf:VectorToObjectSpace(alvo - de)
	return math.deg(math.atan2(v.X, -v.Z))
end

function Carga.criar(ctx)
	local Tema, Config = ctx.Tema, ctx.Config
	local C = Tema.COR
	local eu = ctx.jogador
	local tela = ctx.tela("RoubeCarga", 3)
	local raiz = ctx.raiz(tela)
	Carga.tela = tela

	local caixa = Tema.novo("Frame", { Name = "Carga", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 15, 1, -10),
		Size = UDim2.fromOffset(266, 66), Visible = false }, raiz)
	Tema.fundo(caixa, C.dinheiro, 14)
	local seta = Tema.rotulo(caixa, { nome = "Seta", texto = "⬆", tam = 34, peso = "pesado", cor = C.dinheiro, contorno = 2,
		size = UDim2.fromOffset(52, 52), pos = UDim2.new(0, 34, 0.5, 0), ancora = Vector2.new(0.5, 0.5) })
	local lTitulo = Tema.rotulo(caixa, { nome = "Titulo", texto = ctx.t("carga_leve"), tam = 14, peso = "pesado", italico = true,
		size = UDim2.new(1, -126, 0, 22), pos = UDim2.fromOffset(62, 5), alinhar = Enum.TextXAlignment.Left })
	local lCarro = Tema.rotulo(caixa, { nome = "Carro", texto = "", tam = 12, peso = "pesado", italico = true,
		size = UDim2.new(1, -70, 0, 18), pos = UDim2.fromOffset(62, 28), alinhar = Enum.TextXAlignment.Left })
	lCarro.TextTruncate = Enum.TextTruncate.AtEnd
	local lCheia = Tema.rotulo(caixa, { nome = "Cheia", texto = ctx.t("carga_cheia"), tam = 10, peso = "pesado", italico = true, cor = C.laranja,
		size = UDim2.new(1, -66, 0, 14), pos = UDim2.fromOffset(62, 47), alinhar = Enum.TextXAlignment.Left })
	local dist = Tema.novo("Frame", { Name = "Distancia", BackgroundColor3 = C.escuro, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 5), Size = UDim2.fromOffset(58, 24) }, caixa)
	Tema.canto(dist, 8)
	local lDist = Tema.rotulo(dist, { nome = "Texto", texto = "", tam = 14, peso = "pesado", italico = true, cor = C.dinheiro })
	Carga.caixa, Carga.seta, Carga.distancia, Carga.cheia, Carga.carro = caixa, seta, lDist, lCheia, lCarro

	-- ------------------------------------------------------------- base e feixe
	local function minhaBase()
		local mapa = workspace:FindFirstChild("Mapa")
		local bases = mapa and mapa:FindFirstChild("Bases")
		if not bases then return nil end
		for _, b in ipairs(bases:GetChildren()) do
			if b:GetAttribute("DonoId") == eu.UserId then return b end
		end
		return nil
	end
	Carga.minhaBase = minhaBase
	local feixe, a0, a1, brilho = nil, nil, nil, nil
	local function limpar()
		for _, o in ipairs({ feixe, a0, a1, brilho }) do if o then o:Destroy() end end
		feixe, a0, a1, brilho = nil, nil, nil, nil
	end
	local function montar(alvoPart)
		limpar()
		local ch = eu.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if not (hrp and alvoPart) then return end
		a0 = Instance.new("Attachment")
		a0.Name = "CargaA0"
		a0.Parent = hrp
		a1 = Instance.new("Attachment")
		a1.Name = "CargaA1"
		a1.Position = Vector3.new(0, 1, 0)
		a1.Parent = alvoPart
		feixe = Instance.new("Beam")
		feixe.Name = "FeixeBase"
		feixe.Attachment0, feixe.Attachment1 = a0, a1
		feixe.Color = ColorSequence.new(C.dinheiro, C.ouro)
		feixe.Transparency = NumberSequence.new(0.15, 0.4)
		feixe.Width0, feixe.Width1 = 0.9, 2.4
		feixe.FaceCamera = true
		feixe.LightEmission = 1
		feixe.Segments = 12
		feixe.CurveSize0 = 10
		feixe.Parent = hrp
		brilho = Instance.new("Highlight")
		brilho.Name = "BrilhoEntrega"
		brilho.Adornee = alvoPart
		brilho.FillColor = C.dinheiro
		brilho.OutlineColor = Color3.new(1, 1, 1)
		brilho.FillTransparency = 0.3
		brilho.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		brilho.Parent = alvoPart
	end

	local alvo = nil
	local function atualizar()
		local id = eu:GetAttribute("Carregando")
		local carregando = type(id) == "string" and id ~= ""
		caixa.Visible = carregando and not ctx.menuAberto and ctx.painel == nil
		if not carregando then
			if alvo then limpar() alvo = nil end
			return
		end
		local def = ctx.CarCatalog.porId and ctx.CarCatalog.porId[id] or ctx.CarCatalog.get(id)
		if def then
			local rar = Config.RARIDADES[def.raridade]
			lCarro.Text = def.nome .. " · " .. rar.nome
			lCarro.TextColor3 = rar.cor2 or rar.cor
		end
		local d = ctx.dados
		local n = 0
		for _ in pairs(d.carros or {}) do n = n + 1 end
		lCheia.Visible = n >= ((d.upgrades and d.upgrades.vagas) or Config.BASES.VAGAS_INICIAIS)
		if not alvo or not alvo.Parent then
			local b = minhaBase()
			alvo = b and (b:FindFirstChild("TapeteEntrega", true) or b.PrimaryPart)
			if alvo then pcall(montar, alvo) end
		end
	end
	Carga.atualizar = atualizar
	ctx.aCada(atualizar)
	ctx.aoMudar(atualizar)
	eu:GetAttributeChangedSignal("Carregando"):Connect(atualizar)

	-- seta e distância a cada quadro
	RunService.RenderStepped:Connect(function()
		if not caixa.Visible or not alvo then return end
		local ch = eu.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local cam = workspace.CurrentCamera
		if not (hrp and cam) then return end
		seta.Rotation = Carga.angulo(cam.CFrame, hrp.Position, alvo.Position)
		lDist.Text = ctx.t("carga_dist", math.floor((alvo.Position - hrp.Position).Magnitude + 0.5))
	end)

	ctx.on("Entrega", function(e)
		if type(e) ~= "table" then return end
		local def = ctx.CarCatalog.porId and ctx.CarCatalog.porId[e.carroId] or ctx.CarCatalog.get(e.carroId)
		ctx.notificar(ctx.t("entrega_ok", def and def.nome or tostring(e.carroId)), "sucesso")
		ctx.som("compra")
		limpar()
		alvo = nil
	end)
end

return Carga

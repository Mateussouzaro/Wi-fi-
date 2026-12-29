-- Wild Waters: painel do barco (Story: WILD-EXPERIENCIA; antes dentro do Barco.client). Velocímetro (só piloto) e
-- botão "Sair do barco" (piloto e passageiro), no canto de cima à direita, embaixo do botão Peixes: longe do pulo e
-- do analógico do Roblox e acima do arco do LANÇAR. Mesmas "unidades de celular" da PescaUI (altura 360, UIScale).
local PainelBarco = {}

local function nova(cls, pai, nome, props)
	local i = Instance.new(cls)
	i.Name = nome
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = pai
	return i
end

--- Cria em playerGui. -> api { gui, velocidade (TextLabel), botao (TextButton), mostrar(piloto: bool?), esconder() }
function PainelBarco.criar(playerGui, camera)
	local gui = nova("ScreenGui", playerGui, "BarcoUI", { ResetOnSpawn = false, Enabled = false, DisplayOrder = 6,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local raiz = nova("Frame", gui, "Raiz", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 })
	local escala = nova("UIScale", raiz, "Escala", { Scale = 1 })
	local function ajustar()
		local vp = camera and camera.ViewportSize
		if not vp then return end
		local s = math.clamp(vp.Y / 360, 1, 1.6)
		escala.Scale = s
		raiz.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
		ajustar()
	end
	local painel = nova("Frame", raiz, "Painel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 60),
		Size = UDim2.fromOffset(150, 90), BackgroundTransparency = 1, BorderSizePixel = 0 })
	local vel = nova("TextLabel", painel, "Velocidade", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Color3.fromRGB(18, 32, 30),
		BackgroundTransparency = 0.35, TextColor3 = Color3.fromRGB(236, 244, 236), Font = Enum.Font.GothamBold, TextSize = 18, Text = "0 km/h" })
	local botao = nova("TextButton", painel, "Sair", { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 48),
		BackgroundColor3 = Color3.fromRGB(196, 120, 52), TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold,
		TextSize = 17, Text = "Sair do barco", AutoButtonColor = true })
	for _, o in ipairs({ vel, botao }) do nova("UICorner", o, "Canto", { CornerRadius = UDim.new(0, 12) }) end
	local api = { gui = gui, raiz = raiz, velocidade = vel, botao = botao }
	function api.mostrar(piloto)
		vel.Visible = piloto == true
		botao.Position = UDim2.fromOffset(0, piloto and 40 or 0)
		gui.Enabled = true
	end
	function api.esconder() gui.Enabled = false end
	return api
end

return PainelBarco

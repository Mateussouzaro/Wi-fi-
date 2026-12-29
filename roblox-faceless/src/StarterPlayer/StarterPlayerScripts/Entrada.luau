-- Entrada: teclado, mouse, controle e toque viram pedidos ao servidor (Story: FACELESS-SISTEMAS). Um só caminho para "usar" (botão do mundo,
-- sair do esconderijo, soltar a alavanca), segurar a respiração com qualquer toque ou tecla, e o olhar limitado de dentro do esconderijo.
local En = { respirando = false }
local UIS = game:GetService("UserInputService")
local PPS = game:GetService("ProximityPromptService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Paineis = require(script.Parent:WaitForChild("Paineis"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Camera = require(script.Parent:WaitForChild("CameraControle"))
local Mundo = require(script.Parent:WaitForChild("Mundo"))
local eu, L, OLHAR = Estado.eu, Estado.L, Config.CAMERA.OLHAR
local K = Enum.KeyCode

local atual, ligacoes = nil, {} -- botão do mundo em foco
local seguram = {} -- teclas e toques que contam como "prender a respiração"
local arPedido, corre, correPor, paradoHa = false, false, nil, 0
local analogico = Vector2.new()
local ultimoOlhar, proxOlhar = nil, 0

local function escondido() return eu:GetAttribute("EscTipo") ~= nil end
local function vivo() return Estado.vida() == "vivo" end
local function fora() local v = Estado.vida() return v == "morto" or v == "fugiu" end
En.fora = fora

------------------------------------------------------------------------------------------------------------------- botões do mundo
local function descrever(p)
	local acao, objeto = p:GetAttribute("Acao") or "examinar", p:GetAttribute("Objeto") or ""
	if acao == "trancada" and p:GetAttribute("Dentro") ~= nil and p:GetAttribute("Dentro") == Mundo.sala then acao = "destrancar" end -- o trinco é deste lado
	return { acao = L("ac_" .. acao), objeto = objeto ~= "" and L("ob_" .. objeto, { nome = p:GetAttribute("Nome") or "" }) or "", tecla = Estado.controle and "X" or "E", segurar = p.HoldDuration }
end
--- o que a placa de usar mostra agora
function En.placa()
	if escondido() then
		if En.respirando then Hud.mostrarPrompt(nil) return end
		local fundo = eu:GetAttribute("EscFundo") == true
		Hud.mostrarPrompt({ acao = L("esc_sair"), objeto = L(fundo and "esc_fundo" or "ob_" .. (eu:GetAttribute("EscObjeto") or eu:GetAttribute("EscTipo"))), tecla = Estado.controle and "X" or "E", segurar = fundo and Config.SEGREDO.FUNDO_SEGURAR or nil })
	elseif atual and atual.Parent and Estado.painel == nil and not fora() then
		Hud.mostrarPrompt(descrever(atual))
	else
		Hud.mostrarPrompt(nil)
	end
end
local function soltarPrompt()
	for _, c in ipairs(ligacoes) do c:Disconnect() end
	ligacoes, atual = {}, nil
end
local function apareceu(p)
	soltarPrompt()
	atual = p
	table.insert(ligacoes, p:GetAttributeChangedSignal("Acao"):Connect(En.placa))
	table.insert(ligacoes, p.PromptButtonHoldBegan:Connect(function() Hud.segurar(true) end))
	table.insert(ligacoes, p.PromptButtonHoldEnded:Connect(function() Hud.segurar(false) end))
	En.placa()
end
local function sumiu(p)
	if p == atual then
		Hud.segurar(false)
		soltarPrompt()
		En.placa()
	end
end

--- apertou (true) ou soltou (false) "usar" na tela; no teclado e no controle o próprio Roblox aciona o botão do mundo
local fundoEm -- quando começou a empurrar o fundo falso do guarda-roupa
local function largarFundo()
	fundoEm = nil
	Hud.segurar(false)
end
function En.usar(sim)
	if Hud.alavanca then if sim then Estado.pedir("soltar") end return end
	if escondido() then
		if En.respirando then return end
		if eu:GetAttribute("EscFundo") then -- um toque sai pela frente; segurar empurra o fundo (En.quadro)
			if sim then
				fundoEm = os.clock()
				Hud.segurar(true)
			elseif fundoEm then
				largarFundo()
				Estado.pedir("sair")
			end
		elseif sim then
			Estado.pedir("sair")
		end
		return
	end
	if atual and atual.Parent then if sim then atual:InputHoldBegin() else atual:InputHoldEnd() end end
end

------------------------------------------------------------------------------------------------------------------- ações
local function correr(sim, por)
	if corre == sim then return end
	corre, correPor, paradoHa = sim, por, 0
	Hud.querCorrer = sim
	Estado.pedir("correr", sim)
end
local function agachar() if vivo() then Estado.pedir("agachar", not Estado.meu("Agachado", false)) end end
local function lanterna() Estado.pedir("lanterna") end
local function bateria() Estado.pedir("recarregar") end
local function susto() if En.aoSusto then En.aoSusto() end end -- painel dos admins (PainelAdmin)
local function megafone() if En.aoMegafone then En.aoMegafone() end end -- erguer e baixar (Megafone)
local function frase(i) if En.aoFalar then En.aoFalar(i) end end
local function proxima() if En.aoProxima then En.aoProxima() end end
local function microfone() if En.aoMicrofone then En.aoMicrofone() end end -- PainelMicrofone
local function loja() if not Menus.principalAberto() then Menus.loja() end end
local function menu()
	if Menus.principalAberto() then return end
	Menus.pausa()
end

local function ar(sim)
	if arPedido == sim then return end
	arPedido = sim
	Estado.pedir("ar", sim)
end
--- começa a revista: qualquer tecla ou dedo na tela prende a respiração
function En.respirar(ev)
	En.respirando = ev ~= nil
	if fundoEm then largarFundo() end
	Hud.respirar(ev)
	ar(En.respirando and next(seguram) ~= nil)
	En.placa()
end
local SEGURA = { [K.E] = true, [K.Space] = true, [K.ButtonA] = true, [K.ButtonX] = true, [K.ButtonR2] = true }
local function chave(i)
	local tipo = i.UserInputType
	if tipo == Enum.UserInputType.Touch then return i end
	if tipo == Enum.UserInputType.MouseButton1 then return "mouse" end
	return SEGURA[i.KeyCode] and i.KeyCode or nil
end

local TECLAS = {
	[K.LeftShift] = function() correr(true, "tecla") end, [K.ButtonL3] = function() correr(not corre, "alterna") end,
	[K.C] = agachar, [K.LeftControl] = agachar, [K.ButtonB] = agachar, [K.F] = lanterna, [K.ButtonY] = lanterna, [K.R] = bateria, [K.DPadUp] = bateria,
	[K.M] = menu, [K.ButtonSelect] = menu, [K.J] = susto, [K.DPadDown] = susto, [K.G] = megafone, [K.DPadLeft] = megafone, [K.DPadRight] = proxima, [K.V] = microfone,
}
for i, n in ipairs({ "One", "Two", "Three", "Four", "Five", "Six" }) do TECLAS[K[n]] = function() frase(i) end end
local SO_NA_PARTIDA = { [agachar] = true, [lanterna] = true, [bateria] = true, [K.LeftShift] = true, [K.ButtonL3] = true } -- no saguão não há corrida, lanterna nem agachar
local function trocar(dir) if En.aoTrocar then En.aoTrocar(dir) end end

local function comecou(i, usado)
	local c = chave(i)
	if c and not (usado and i.UserInputType ~= Enum.UserInputType.Touch and i.KeyCode ~= K.Space and i.KeyCode ~= K.ButtonA) then
		seguram[c] = true
		if En.respirando then ar(true) return end
	end
	if Estado.painel then
		local nome = tostring(i.KeyCode):gsub("^Enum%.KeyCode%.", ""):gsub("^KeyCode%.", "")
		if Paineis.tecla(nome) then return end
		if i.KeyCode == K.ButtonB or (i.KeyCode == K.M and Paineis.qual() == "pausa") or (i.KeyCode == K.J and Paineis.qual() == "susto") or (i.KeyCode == K.V and Paineis.qual() == "microfone") then
			if Paineis.qual() ~= "resultado" then Paineis.fechar() end
		end
		return
	end
	if usado then return end
	if fora() then
		if i.KeyCode == K.Q or i.KeyCode == K.Left or i.KeyCode == K.DPadLeft then trocar(-1) elseif i.KeyCode == K.E or i.KeyCode == K.Right or i.KeyCode == K.DPadRight then trocar(1) elseif i.KeyCode == K.M or i.KeyCode == K.ButtonSelect then menu() elseif i.KeyCode == K.J or i.KeyCode == K.DPadDown then susto() end
		return
	end
	if i.KeyCode == K.E or i.KeyCode == K.ButtonX then
		if Hud.alavanca or escondido() then En.usar(true) end -- botão do mundo: quem aciona é o ProximityPrompt
		return
	end
	local fn = TECLAS[i.KeyCode]
	if fn and not (Estado.modo == "LOBBY" and (SO_NA_PARTIDA[fn] or SO_NA_PARTIDA[i.KeyCode])) then fn() end
end
local function terminou(i)
	local c = chave(i)
	if c then
		seguram[c] = nil
		if En.respirando and next(seguram) == nil then ar(false) end
	end
	if fundoEm and (i.KeyCode == K.E or i.KeyCode == K.ButtonX) then En.usar(false) end
	if i.KeyCode == K.LeftShift and correPor == "tecla" then correr(false) end
	if i.KeyCode == K.Thumbstick2 then analogico = Vector2.new() end
end
local function moveu(i, usado)
	if i.KeyCode == K.Thumbstick2 then
		local p = i.Position
		analogico = Vector2.new(p.X, p.Y).Magnitude > 0.15 and Vector2.new(p.X, p.Y) or Vector2.new()
	elseif i.UserInputType == Enum.UserInputType.Touch and Camera.qual == "esconderijo" and not usado then
		local s = Estado.config.sensibilidade * OLHAR.TOQUE
		Camera.girar(i.Delta.X * s, i.Delta.Y * s)
	end
end

------------------------------------------------------------------------------------------------------------------- aparelho
--- descobre se a pessoa está no toque, no teclado ou no controle e redesenha o HUD quando muda
function En.aparelho()
	local p = tostring(UIS.PreferredInput)
	local toque, controle = p:find("Touch") ~= nil, p:find("Gamepad") ~= nil
	if toque == Estado.toque and controle == Estado.controle then return false end
	Estado.toque, Estado.controle = toque, controle
	Estado.avisar("entrada")
	return true
end

--- cada quadro: olhar do esconderijo, mouse preso, corrida que se solta sozinha, direção da câmera para o servidor
function En.quadro(dt)
	local painel, qual = Estado.painel ~= nil, Camera.qual
	if qual == "esconderijo" and not painel then
		local s = Estado.config.sensibilidade
		if not Estado.toque then
			local d = UIS:GetMouseDelta()
			if d.X ~= 0 or d.Y ~= 0 then Camera.girar(d.X * OLHAR.MOUSE * s, d.Y * OLHAR.MOUSE * s) end
		end
		if analogico.Magnitude > 0 then Camera.girar(analogico.X * OLHAR.CONTROLE * s * dt, -analogico.Y * OLHAR.CONTROLE * s * dt) end
	end
	if not Estado.toque then
		local preso = (qual == "primeira" or qual == "esconderijo") and not painel and not Estado.controle
		local quer = preso and Enum.MouseBehavior.LockCenter or nil
		if quer and UIS.MouseBehavior ~= quer then UIS.MouseBehavior = quer elseif not quer and painel and UIS.MouseBehavior ~= Enum.MouseBehavior.Default then UIS.MouseBehavior = Enum.MouseBehavior.Default end
		local icone = not preso
		if UIS.MouseIconEnabled ~= icone then UIS.MouseIconEnabled = icone end
	end
	if fundoEm and (not escondido() or os.clock() - fundoEm >= Config.SEGREDO.FUNDO_SEGURAR) then
		largarFundo()
		if escondido() then Estado.pedir("fundo") end
	end
	if corre and correPor ~= "tecla" then -- botão de correr do toque e do controle: desliga ao parar ou sem fôlego
		local hum = eu.Character and eu.Character:FindFirstChildOfClass("Humanoid")
		paradoHa = (hum and hum.MoveDirection.Magnitude > 0.1) and 0 or paradoHa + dt
		if paradoHa > 0.7 or Estado.meu("Folego", 100) < 1 or not vivo() then correr(false) end
	end
	local agora = os.clock()
	if agora >= proxOlhar and Estado.modo ~= "LOBBY" then
		proxOlhar = agora + 1 / OLHAR.HZ
		local v = workspace.CurrentCamera.CFrame.LookVector
		if not ultimoOlhar or v:Dot(ultimoOlhar) < 0.9996 then
			ultimoOlhar = v
			local r = RS:FindFirstChild("Remotos")
			if r and r:FindFirstChild("Olhar") then r.Olhar:FireServer(v) end
		end
	end
end

function En.iniciar()
	PPS.PromptShown:Connect(function(p) if p.Style == Enum.ProximityPromptStyle.Custom then apareceu(p) end end)
	PPS.PromptHidden:Connect(sumiu)
	UIS.InputBegan:Connect(comecou)
	UIS.InputEnded:Connect(terminou)
	UIS.InputChanged:Connect(moveu)
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(En.aparelho)
	UIS.WindowFocusReleased:Connect(function() -- saiu da janela: nada fica apertado
		seguram = {}
		ar(false)
		if corre then correr(false) end
	end)
	Hud.acoes = { usar = En.usar, correr = function() correr(not corre, "toque") end, agachar = agachar, lanterna = lanterna, bateria = bateria, menu = menu, susto = susto, megafone = megafone, frase = frase, microfone = microfone, loja = loja, trocar = trocar, voltar = function() Menus.confirmarSaida() end }
	local function prompts() PPS.Enabled = Estado.painel == nil and not escondido() and not fora() En.placa() end
	Estado.ouvir("painel", prompts)
	eu:GetAttributeChangedSignal("EscTipo"):Connect(prompts)
	eu:GetAttributeChangedSignal("Estado"):Connect(prompts)
	Estado.ouvir("config", En.placa)
	En.aparelho()
end
En.testar = { comecou = comecou, terminou = terminou, moveu = moveu }

return En

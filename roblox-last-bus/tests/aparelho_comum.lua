-- Aparelho, a parte que vale nos dois mundos (Story: LASTBUS-TESTES): o cliente inteiro do LAST BUS roda junto com o servidor do palco, no mesmo
-- relógio, com jogador local, câmera, tela, entrada e quadros. Quem chama (tests/aparelho.lua ou tests/real/aparelho.luau) dá EU, PG, CAM, UIS, GUIS,
-- RUN, AREA, PEDIDOS, PASSOS_DE_QUADRO, CLI, RODAR_CLIENTE e APAR = { le(objeto, propriedade), aperta(botão, evento, ...), juntas() }.
--   LIGAR_APARELHO(plr, qual, W, H, topo)   este jogador passa a ser o local ("toque" | "teclado" | "controle")
--   RODAR_CLIENTE()                         roda Cliente.client.luau    CLI(nome) um módulo do cliente
--   TECLA(nome, comecou) TOQUE(x, y, comecou[, id]) entrada de verdade  CLICAR(botao) aperta um botão da interface
--   GUI(nome) procura um objeto da interface pelo nome                   TOCANDO(nome) quantos sons com esse nome estão no ar
--   PARA(p) anda com o direcional até p       USA(texto) vai até o ponto e usa pelo botão que aparecer na tela
--   ENTRA(porta) SAI(porta) embarca e desce andando             BOTAO(k, comecou) aperta ou solta o botão 1 ou 2 deste aparelho
--   PILOTO (do palco) guia pelo volante do aparelho quando o jogador local dirige
QUADROS_POR_S = QUADROS_POR_S or 30 -- quadros de tela por segundo de mentira (a física segue a 60)
local TECLAS = {} -- teclas no fundo agora
function NO_FUNDO(k) return TECLAS[k] == true end

local function dedoOuTecla(tipo, tecla, x, y)
	return { KeyCode = tecla and Enum.KeyCode[tecla] or Enum.KeyCode.Unknown, UserInputType = Enum.UserInputType[tipo], Position = Vector3.new(x or 0, y or 0, 0), Delta = Vector3.new(), UserInputState = "UserInputState.Begin" }
end

-- entrada ---------------------------------------------------------------------------------------------------------------------
--- aperta (true) ou solta (false) uma tecla ou botão de controle
function TECLA(nome, comecou, usado)
	local i = dedoOuTecla(nome:find("^Button") and "Gamepad1" or nome:find("^DPad") and "Gamepad1" or "Keyboard", nome)
	TECLAS[i.KeyCode] = comecou or nil
	FIRE(comecou and UIS.InputBegan or UIS.InputEnded, i, usado == true)
	return i
end
--- aperta e solta
function BATE(nome) TECLA(nome, true) ANDAR(0.05) TECLA(nome, false) end
--- dedo na tela: devolve o objeto para mover e soltar
function TOQUE(x, y) local i = dedoOuTecla("Touch", nil, x, y) FIRE(UIS.InputBegan, i, false) return i end
function MOVE(i, x, y) i.Position = Vector3.new(x, y, 0) FIRE(UIS.InputChanged, i, false) end
function SOLTA(i) FIRE(UIS.InputEnded, i, false) end
--- aperta um botão da interface (Activated)
function CLICAR(b) APAR.aperta(b, "Activated", nil, 1) end
--- objeto da interface pelo nome (o primeiro que aparece na tela)
function GUI(nome, raiz)
	local function visivel(o)
		while o and o ~= PG do
			if o.ClassName == "ScreenGui" then return APAR.le(o, "Enabled") ~= false end
			if APAR.le(o, "Visible") == false then return false end
			o = o.Parent
		end
		return true
	end
	for _, o in ipairs((raiz or PG):GetDescendants()) do if o.Name == nome and visivel(o) then return o end end
	return nil
end
function TOCANDO(nome)
	local n = 0
	for h in pairs(CLI("Som")._tocando) do if h.nome == nome and not h.morre then n = n + 1 end end
	return n
end

-- quadros ---------------------------------------------------------------------------------------------------------------------
local function cameraDoRoblox()
	if CAM.CameraType ~= Enum.CameraType.Custom then return end
	local ch = EU.Character
	local h = ch and ch:FindFirstChild("HumanoidRootPart")
	if not h then return end
	local r = CAM.CFrame - CAM.CFrame.Position
	local foco = h.Position + Vector3.new(0, 1.5, 0)
	CAM.CFrame = (CFrame.new(foco) * r) * CFrame.new(0, 0, 12)
	CAM.Focus = CFrame.new(foco)
end
local sobra = 0
--- chamado pelo palco a cada passo da física
function QUADRO_CLIENTE(dt)
	sobra = sobra + dt
	if sobra >= 1 / QUADROS_POR_S - 1e-6 then
		local q = sobra
		sobra = 0
		APAR.juntas()
		local l = {}
		for _, x in pairs(PASSOS_DE_QUADRO) do table.insert(l, x) end
		table.sort(l, function(a, b) if a.p ~= b.p then return a.p < b.p end return a.nome < b.nome end)
		local feito = false
		for _, x in ipairs(l) do
			if x.p > 200 and not feito then
				feito = true
				cameraDoRoblox()
			end
			x.fn(q)
		end
		FIRE(RUN.RenderStepped, q)
		FIRE(RUN.Stepped, AGORA, q)
	end
	if PILOTO and Onibus and Onibus.motorista == EU then -- o piloto do palco segura o volante deste aparelho
		local e, q = CLI("Entrada"), PILOTO(dt)
		CLI("Nucleo").config.automatica = false -- o piloto do palco dirige na mão
		e.acel, e.freio, e.volante = q.acel or 0, q.freio or 0, q.volante or 0
	end
	ANDA_A_PE(dt)
	FIRE(RUN.Heartbeat, dt)
end

-- gente: andar com o direcional e apertar só o que a tela mostra ----------------------------------------------------------------------
MOVER = Vector3.new() -- o direcional: x = direita, z = para trás, em relação à câmera
local function chato(v) return Vector3.new(v.X, 0, v.Z) end
local function eixosDaCamera()
	local f = chato(CAM.CFrame.LookVector)
	if f.Magnitude < 1e-3 then f = chato(CAM.CFrame.UpVector) end
	f = f.Unit
	return f, Vector3.new(-f.Z, 0, f.X)
end
--- a pé quem anda é o Humanoid do Roblox. Sem parede: o que se alcança a pé é conferido em test_alcance
function ANDA_A_PE(dt)
	if not Onibus or MOVER.Magnitude < 0.05 or J.de(EU) and J.de(EU).bp then return end
	local hum, h = EU.Character:FindFirstChildOfClass("Humanoid"), HRP(EU)
	if not hum or not h or h.Anchored or (hum.WalkSpeed or 0) <= 0 then return end
	local f, r = eixosDaCamera()
	local d = r * MOVER.X - f * MOVER.Z
	MOTOR.anda(hum, d)
	local p = h.Position + d * hum.WalkSpeed * dt
	h.CFrame = CFrame.lookAt(p, p + d)
end
--- empurra o direcional até ficar a `perto` studs de p (Vector3 ou função), ou até `para()`. -> chegou?
function PARA(p, limite, perto, para)
	perto = perto or 0.7
	local ok = ATE(limite or 30, function()
		if para and para() then return true end
		local v = chato((type(p) == "function" and p() or p) - HRP(EU).Position)
		if v.Magnitude <= perto then return true end
		local f, r = eixosDaCamera()
		v = v.Unit * math.min(1, v.Magnitude / 1.2)
		MOVER = Vector3.new(v.X * r.X + v.Z * r.Z, 0, -(v.X * f.X + v.Z * f.Z))
		return false
	end, 1 / QUADROS_POR_S)
	MOVER = Vector3.new()
	MOTOR.anda(EU.Character:FindFirstChildOfClass("Humanoid"), Vector3.new())
	return ok
end
--- a bordo: anda até (x, z) do ônibus, pelo corredor e pela catraca. -> chegou?
function PARA_DENTRO(x, z, limite, perto, para)
	local P1, C = CLI("Passageiro"), OnibusDados.CATRACA_Z
	local function vai(tx, tz, d) return PARA(function() return Onibus.paraMundo(tx, 3, tz) end, limite or 12, d or 0.5, para) end
	if J.de(EU).assento then -- empurrar o direcional levanta do banco
		PARA(function() return Onibus.paraMundo(0.6, 3, P1.z) end, 3, 0.5, function() return J.de(EU).assento == nil end)
	end
	if (P1.z < C) ~= (z < C) then
		vai(0.3, P1.z < C and -15.5 or -11.4)
		vai(0.3, P1.z < C and -11.4 or -15.5)
	end
	if z > -11 and z < 18 and math.abs(P1.z - z) > 2 then
		vai(1, math.max(-11.4, P1.z))
		vai(1, math.min(17.6, z))
	end
	return vai(x, z, perto)
end
--- embarca andando pela porta aberta. -> entrou?
function ENTRA(porta)
	local d = OnibusDados.PORTAS[porta or "F"]
	local z = (d.z0 + d.z1) / 2
	PARA(function() return Onibus.paraMundo(13, 3, z) end, 40, 1.2)
	return PARA(function() return Onibus.paraMundo(4, 3, z) end, 4, 0.5, function() return CLI("Passageiro").dentro end) and CLI("Passageiro").dentro
end
--- desce andando pela porta aberta. -> saiu?
function SAI(porta)
	local d = OnibusDados.PORTAS[porta or "F"]
	local z = (d.z0 + d.z1) / 2
	PARA_DENTRO(4.4, z)
	return PARA(function() return Onibus.paraMundo(16, 3, z) end, 4, 0.5, function() return not CLI("Passageiro").dentro end) and not CLI("Passageiro").dentro
end
--- botão de contexto 1 ou 2, do jeito deste aparelho. No toque, só se estiver na tela. -> deu para apertar?
local dedos = {}
function BOTAO(k, comecou)
	local ap = CLI("Nucleo").aparelho
	if ap == "teclado" then TECLA(k == 1 and "E" or "F", comecou) return true end
	if ap == "controle" then TECLA(k == 1 and "ButtonX" or "ButtonY", comecou) return true end
	if comecou then
		local b = GUI("Usar" .. k)
		if not b then return false end
		dedos[k] = { b = b, i = dedoOuTecla("Touch", nil, 0, 0) }
		APAR.aperta(b, "InputBegan", dedos[k].i)
	elseif dedos[k] then
		APAR.aperta(dedos[k].b, "InputEnded", dedos[k].i)
		dedos[k] = nil
	end
	return true
end
--- vira a câmera para p com o dedo, o mouse ou o analógico deste aparelho (a pé, a câmera é a do Roblox). -> ficou de frente?
function OLHA(p, limite)
	local ap, ultimo, sinal = CLI("Nucleo").aparelho, nil, 1
	local function falta() -- ângulo que falta girar, com sinal
		local v = chato((type(p) == "function" and p() or p) - HRP(EU).Position)
		if v.Magnitude < 0.3 then return 0 end
		local f, r = eixosDaCamera()
		return math.atan2(v.Unit:Dot(r), v.Unit:Dot(f))
	end
	if CAM.CameraType == Enum.CameraType.Custom then
		local v = chato((type(p) == "function" and p() or p) - HRP(EU).Position)
		if v.Magnitude > 0.3 then CAM.CFrame = CFrame.lookAt(CAM.CFrame.Position, CAM.CFrame.Position + v.Unit - Vector3.new(0, 0.25, 0)) end
		ANDAR(2 / QUADROS_POR_S)
		return true
	end
	local x, y = AREA[1] * 0.7, AREA[2] * 0.45
	local i
	if ap == "toque" then i = TOQUE(x, y) elseif ap == "teclado" then i = dedoOuTecla("MouseButton2", nil, x, y) FIRE(UIS.InputBegan, i, false) end
	local ok = ATE(limite or 4, function()
		local e = falta()
		if math.abs(e) < 0.2 then return true end
		if ultimo and math.abs(e) > math.abs(ultimo) + 0.02 then sinal = -sinal end
		ultimo = e
		local d = math.max(-60, math.min(60, e * 90)) * sinal
		if ap == "toque" then
			x = x + d
			MOVE(i, x, y)
		elseif ap == "teclado" then
			local m = dedoOuTecla("MouseMovement", nil, x, y)
			m.Delta = Vector3.new(d, 0, 0)
			FIRE(UIS.InputChanged, m, false)
		else
			local m = dedoOuTecla("Gamepad1", "Thumbstick2")
			m.Position = Vector3.new(math.max(-1, math.min(1, e * 1.5)) * sinal, 0, 0)
			FIRE(UIS.InputChanged, m, false)
		end
		return false
	end, 1 / QUADROS_POR_S)
	if ap == "controle" then
		local m = dedoOuTecla("Gamepad1", "Thumbstick2")
		FIRE(UIS.InputChanged, m, false)
		FIRE(UIS.InputEnded, m, false)
	else SOLTA(i) end
	return ok
end
--- qual botão (1 ou 2) oferece agora uma ação cujo texto contém `texto`
function OFERECE(texto)
	for k = 1, 2 do
		local f = CLI("Interacao").atual[k]
		if f and string.find(f.texto, texto, 1, true) then return k, f end
	end
	return nil
end
local function oferta()
	local r = {}
	for k = 1, 2 do local f = CLI("Interacao").atual[k] r[k] = f and f.texto or "-" end
	return table.concat(r, " | ")
end
--- vai andando até o ponto mais perto com esse texto e usa pelo botão da tela, segurando o que precisar. -> usou?, por quê
function USA(texto, limite)
	local o = PONTO(EU, texto)
	if not o then return false, "não existe ponto " .. texto end
	local function serve() return OFERECE(texto) ~= nil end
	local function vai(perto)
		if J.de(EU).bp then
			local l = Onibus.paraLocal(MUNDO(o))
			local x, z = OnibusDados.maisPerto(l.X, l.Z)
			return PARA_DENTRO(x, z, 12, 0.4)
		end
		return PARA(function() return MUNDO(o) end, 90, perto)
	end
	if not serve() then vai(4.5) end
	ANDAR(0.25)
	if not serve() then OLHA(function() return MUNDO(o) end) ANDAR(0.25) end -- como gente: olha para o que quer usar
	if not serve() then vai(2) ANDAR(0.25) end
	if not serve() then return false, "cheguei e o botão mostra " .. oferta() end
	local k, f = OFERECE(texto)
	local antes = #PEDIDOS
	if not BOTAO(k, true) then return false, "o botão não está na tela" end
	ANDAR(0.1)
	local ok = EU:GetAttribute("Fazendo") ~= nil or f.tempo <= 0
	if f.tempo > 0 then ATE(limite or 40, function() return EU:GetAttribute("Fazendo") == nil end) end
	BOTAO(k, false)
	ANDAR(0.15)
	return ok and #PEDIDOS > antes, ok and "" or "o servidor recusou"
end

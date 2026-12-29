-- Terminal: o lobby no aparelho (Story: LASTBUS-SALAS). Decide em que tela a pessoa está (abertura, andando, na sala, viajando), desenha os botões
-- de quem anda pelo saguão e os avisos, e chama os amigos do Roblox. Salas e viagens são decididas no servidor (Modules/Terminal).
local T = { ligado = false, estado = nil }
local GuiService = game:GetService("GuiService")
local SocialService = game:GetService("SocialService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Textos = require(Shared:WaitForChild("Textos"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local A = require(script.Parent:WaitForChild("TerminalCena"))
local L = require(script.Parent:WaitForChild("TerminalPaineis"))
local P = require(script.Parent:WaitForChild("Paineis"))
local Cam = require(script.Parent:WaitForChild("Camera"))
local I = require(script.Parent:WaitForChild("Interacao"))
local E = require(script.Parent:WaitForChild("Entrada"))
local Som = require(script.Parent:WaitForChild("Som"))
local Viajando = require(script.Parent:WaitForChild("Viajando"))
local C, F, novo = S.C, S.F, S.novo
local U2, V2 = UDim2.fromOffset, Vector2.new
local eu = N.eu

-- quem anda: botões de baixo, botão de contexto e aviso ----------------------------------------------------------------------------------
local tela, recado, g, W, H, u, x0
local function por(o, prop, v) if o[prop] ~= v then o[prop] = v end end

function T.redesenhar()
	if not T.ligado then return end
	tela = tela or S.tela("LB_Terminal", 10)
	for _, o in ipairs(tela:GetChildren()) do o:Destroy() end
	local v = tela.AbsoluteSize
	if v.X < 10 then v = workspace.CurrentCamera.ViewportSize end
	local k
	g, W, H, k = S.escalado(tela, v.X, v.Y, N.aparelho == "toque")
	x0 = S.barraRoblox(k)
	u = {}
	local lb = N.aparelho == "toque" and 142 or 176 -- com tecla no nome
	u.andar = novo("Frame", g, { Name = "Andando", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 1), Position = U2(W / 2, H - 10), Size = U2(lb * 3 + 8, 40) })
	for i, q in ipairs({
		{ "HudCriar", "CRIAR SALA", "volante", C.laranja, C.tinta, function() L.abrirCriar() end, "mapa" },
		{ "HudEntrar", "ENTRAR EM SALA", "pessoa", C.petroleo, C.papel, function() P.abrir("salas") end, "equipe" },
		{ "HudSozinho", "SOZINHO", "banco", C.verde, C.papel, function() N.pedir("sozinho") end },
	}) do
		local dica = q[7] and E.dica(q[7]) or ""
		S.botao(u.andar, { Name = q[1], Position = U2((i - 1) * (lb + 4), 0), Size = U2(lb, 40) }, (dica ~= "" and "[" .. dica .. "]  " or "") .. q[2], q[6], { icone = q[3], cor = q[4], tinta = q[5], tam = 14 })
	end
	S.botao(g, { Name = "HudOpcoes", AnchorPoint = V2(1, 0), Position = U2(W - 12, 10), Size = U2(40, 36) }, "", function() P.abrir("opcoes") end, { icone = "menu", cor = C.papelSombra })
	u.opcoes = g:FindFirstChild("HudOpcoes")
	-- contexto: a plataforma mais perto
	local b, t = S.botao(g, { Name = "HudUsar", AnchorPoint = V2(0.5, 1), Position = U2(W / 2, H - 58), Size = U2(300, 44), Visible = false }, "", nil, { icone = "volante", tam = 16 })
	t.Size, t.Position, t.TextXAlignment = UDim2.new(1, -44, 0, 22), U2(38, 4), Enum.TextXAlignment.Left
	u.usar, u.usarT = b, t
	u.usarS = S.texto(b, "", { Name = "Sub", Font = F.texto, TextSize = 13, TextColor3 = C.tinta, TextXAlignment = Enum.TextXAlignment.Left, Position = U2(38, 24), Size = UDim2.new(1, -44, 0, 16) })
	S.ligar(b, function()
		I.apertar(1, true)
		I.apertar(1, false)
	end)
	-- aviso: numa tela própria, por cima dos painéis
	recado = recado or S.tela("LB_TerminalAviso", 40)
	for _, o in ipairs(recado:GetChildren()) do o:Destroy() end
	u.aviso = novo("Frame", S.escalado(recado, v.X, v.Y, N.aparelho == "toque"), { Name = "Aviso", BackgroundColor3 = C.papel, AnchorPoint = V2(0.5, 0), Position = U2(W / 2, 12), Size = U2(300, 34), Visible = false, ZIndex = 20 })
	S.canto(u.aviso, 8)
	S.contorno(u.aviso, C.petroleoEscuro, 2)
	novo("Frame", u.aviso, { Name = "Ponta", BackgroundColor3 = C.laranja, Size = UDim2.new(0, 6, 1, 0), ZIndex = 21 })
	u.avisoT = S.texto(u.aviso, "", { Name = "Texto", Font = F.placa, TextSize = 15, TextColor3 = C.tinta, Position = U2(14, 0), Size = UDim2.new(1, -20, 1, 0), ZIndex = 21 })
	T.passo()
end

local avisoAte = 0
function T.aviso(texto, s)
	if not u then return end
	local livre = W * (1 - A.ocupa) -- o painel da sala cobre a direita
	local w = math.min(livre - x0 - 16, S.largura(texto, 15, F.placa) + 40)
	u.aviso.Size, u.aviso.Position = U2(w, 34), U2(math.max(livre / 2, x0 + 8 + w / 2), 12) -- à direita dos botões do Roblox
	u.avisoT.Text = texto
	u.avisoT.TextSize = S.caber(texto, 15, F.placa, w - 24, 9)
	u.aviso.Visible = true
	avisoAte = os.clock() + (s or 3.2)
end

-- telas -----------------------------------------------------------------------------------------------------------------------------------
--- "abertura" | "andando" | "sala"
local function vai(estado)
	local sala = estado == "sala" and N.meu("Sala") or nil
	if T.estado == estado and T.sala == sala then return end
	T.estado, T.sala = estado, sala
	A.dentro(sala)
	if estado == "abertura" then
		N.escondido, Cam.cena = true, A.abertura()
		P.fechar(true)
		P.abrir("terminal")
	elseif estado == "sala" then
		N.escondido, Cam.cena = true, A.cenaDaSala(sala)
		P.fechar(true)
		P.abrir("sala")
	else
		N.escondido, Cam.cena = false, nil
		P.fechar(true)
		A.ocupa = 0
	end
end

local soltou, embarque = nil, nil
--- Dez vezes por segundo.
function T.passo()
	if not T.ligado then return end
	local k = N.meu("Sala")
	if k then
		vai("sala")
	elseif T.estado == "sala" then
		L.codigo = nil
		vai("andando")
	end
	if k and A.sala(k, "Estado") == "VIAJANDO" then
		embarque = embarque or os.clock()
		if not Viajando.aberta and os.clock() - embarque > 3.4 then Viajando.mostra("A turma está a caminho") end
	else
		embarque = nil
	end
	local anda = T.estado == "andando" and not N.painel
	if soltou ~= anda then
		soltou = anda
		pcall(function() GuiService.TouchControlsEnabled = anda end)
	end
	if not u then return end
	por(u.andar, "Visible", anda)
	por(u.opcoes, "Visible", anda)
	local f = anda and I.atual[1]
	por(u.usar, "Visible", f ~= nil and f ~= false)
	if f then
		local dica = E.dica("usar1")
		por(u.usarT, "Text", (dica ~= "" and "[" .. dica .. "]  " or "") .. f.texto)
		por(u.usarS, "Text", f.sub or "")
	end
	if u.aviso.Visible and os.clock() > avisoAte then u.aviso.Visible = false end
end

--- Uma vez por quadro.
function T.quadro(dt)
	if not T.ligado then return end
	A.quadro(dt)
	Viajando.passo()
end

-- recados do servidor ----------------------------------------------------------------------------------------------------------------------
local TRATA = {}
function TRATA.aviso(ev)
	T.aviso(ev.texto)
	Som.tocar("placa", { vol = 0.6 })
end
function TRATA.codigo(ev) L.codigo = ev.codigo end
function TRATA.viajando(ev)
	if ev.sala then return end -- da sala: primeiro se vê o ônibus sair (T.passo)
	Viajando.mostra(ev.texto)
end
function TRATA.naoFoi() Viajando.some() end
function T.tratar(ev)
	local fn = type(ev) == "table" and TRATA[ev.t]
	if fn then fn(ev) end
end

-- amigos ------------------------------------------------------------------------------------------------------------------------------------
local function chamarAmigos()
	if not L.codigo then return end
	local ok, err = pcall(function()
		local o = Instance.new("ExperienceInviteOptions")
		o.LaunchData = tostring(L.codigo) -- quem aceita cai direto na sala
		SocialService:PromptGameInvite(eu, o)
	end)
	if not ok then
		warn("[Terminal] convite: " .. tostring(err))
		T.aviso("Passe o código para os amigos: " .. L.codigo, 6)
	end
end

function T.iniciar()
	T.ligado = true
	A.montar()
	L.iniciar()
	N.ouvir("chamarAmigos", chamarAmigos)
	N.ouvir("andarTerminal", function() if T.ligado then vai("andando") end end)
	N.ouvir("acao", function(nome, comecou)
		if not T.ligado or not comecou or T.estado ~= "andando" then return end
		if nome == "equipe" then P.abrir("salas") elseif nome == "mapa" then L.abrirCriar() end
	end)
	task.spawn(function()
		local ok, pode = pcall(function() return SocialService:CanSendGameInviteAsync(eu) end)
		L.podeChamar = ok and pode == true
	end)
	if N.meu("Sala") then vai("sala") elseif N.meu("Volta") then vai("andando") else vai("abertura") end
end

--- Este servidor virou a partida (Studio): a interface do lobby sai de cena.
function T.encerrar()
	if not T.ligado then return end
	T.ligado, T.estado, T.sala = false, nil, nil
	Viajando.some()
	P.fechar(true)
	A.desmontar()
	if tela then tela:Destroy() recado:Destroy() end
	tela, recado, u = nil, nil, nil
	Cam.cena, N.escondido = nil, false
	pcall(function() GuiService.TouchControlsEnabled = true end)
end

return T

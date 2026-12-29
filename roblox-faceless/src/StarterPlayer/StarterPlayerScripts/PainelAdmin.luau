-- PainelAdmin: "Serviço de quarto" (Story: FACELESS-ADMIN): a lista de quem está neste servidor e um botão para mandar o susto a cada um. Só abre para
-- quem o servidor marcou como Admin; se o susto sai ou não, quem decide é o servidor (Modules/Admin). A resposta aparece na faixa de baixo.
local Pa = {}
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ESPERA = require(Shared:WaitForChild("Config")).ADMIN.ALVO
local Estado = require(script.Parent:WaitForChild("Estado"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Camera = require(script.Parent:WaitForChild("CameraControle"))
local Entrada = require(script.Parent:WaitForChild("Entrada"))
local Eventos = require(script.Parent:WaitForChild("Eventos"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Paineis = require(script.Parent:WaitForChild("Paineis"))
local novo, C, F, L, eu = S.novo, S.C, S.F, Estado.L, Estado.eu
local OFF, V2 = UDim2.fromOffset, Vector2.new
local ESQ = Enum.TextXAlignment.Left
local W, H, LIN = 480, 292, 44 -- tamanho do painel e altura de cada pessoa

local livre = {} -- [UserId] = os.clock() em que pode levar outro susto
local linhas = {} -- desenhadas agora: { id, placa, texto, dizia }
local faixa, dito = nil, nil -- a faixa de recados e o último { texto, ruim }

local function nomeDe(id)
	local p = Players:GetPlayerByUserId(id)
	return p and p.DisplayName or "?"
end
local function dizer(texto, ruim)
	dito = { texto, ruim }
	if faixa then
		faixa.Text, faixa.TextColor3 = texto, ruim and Color3.fromRGB(255, 150, 120) or C.claro
	else
		Hud.aviso(texto)
	end
end

------------------------------------------------------------------------------------------------------------------- desenho
local function pessoa(lista, p, i)
	local f = S.papel(lista, { Name = "Pessoa_" .. p.UserId, Position = OFF(0, (i - 1) * (LIN + 5)), Size = UDim2.new(1, -10, 0, LIN) })
	local aro = novo("Frame", f, { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = OFF(36, 36), BackgroundColor3 = C.latao })
	S.canto(aro, 0, 0.5)
	local foto = novo("ImageLabel", aro, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.88, 0.88), BackgroundTransparency = 0, BackgroundColor3 = C.vinhoEscuro, Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150" })
	S.canto(foto, 0, 0.5)
	S.texto(f, p.DisplayName, { Position = OFF(52, 5), Size = UDim2.new(1, -196, 0, 19), Font = F.maquina, TextSize = 16, TextColor3 = C.tinta, TextXAlignment = ESQ, TextTruncate = Enum.TextTruncate.AtEnd })
	S.texto(f, "@" .. p.Name, { Position = OFF(52, 24), Size = UDim2.new(1, -196, 0, 14), Font = F.maquina, TextSize = 11, TextColor3 = C.tintaFraca, TextXAlignment = ESQ, TextTruncate = Enum.TextTruncate.AtEnd })
	local b, placa, texto = S.botao(f, { Name = "Assustar", AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = OFF(132, LIN - 8) }, L("adm_assustar"), function() Estado.pedir("admin_susto", p.UserId) end, { tam = 16, margem = 4, parafusos = 2 })
	table.insert(linhas, { id = p.UserId, placa = placa, texto = texto, dizia = "" })
	return b
end
--- quem levou há pouco mostra os segundos que faltam
local function contar()
	local agora = os.clock()
	for _, l in ipairs(linhas) do
		local falta = math.ceil((livre[l.id] or 0) - agora)
		local diz = falta > 0 and falta .. " s" or L("adm_assustar")
		if diz ~= l.dizia then
			l.dizia, l.texto.Text = diz, diz
			l.placa.ImageColor3 = falta > 0 and Color3.fromRGB(150, 128, 98) or Color3.fromRGB(255, 236, 196)
			l.placa.BackgroundColor3 = falta > 0 and Color3.fromRGB(140, 112, 70) or Color3.fromRGB(214, 172, 100)
		end
	end
end

function Pa.abrir()
	Paineis.abrir("susto", W, H, function(q, alca)
		alca.refazer = Pa.abrir
		alca.quadro = contar
		novo("Frame", q, { Size = OFF(W, H), BackgroundColor3 = C.noite, Active = true })
		S.parede(q, { ImageColor3 = Color3.fromRGB(150, 130, 130), ImageTransparency = 0.25 })
		S.contorno(novo("Frame", q, { Size = OFF(W, H), BackgroundTransparency = 1 }), C.latao, 3)
		local topo = S.placa(q, { Position = OFF(8, 8), Size = OFF(W - 16, 46) }, { parafusos = 4, canto = 5, tamParafuso = 6 })
		S.texto(topo, L("adm_tit"), { Position = OFF(18, 3), Size = OFF(330, 24), Font = F.titulo, TextSize = 24, TextColor3 = C.tinta, TextXAlignment = ESQ })
		S.texto(topo, L("adm_sub"), { Position = OFF(18, 26), Size = OFF(330, 14), Font = F.maquina, TextSize = 11.5, TextColor3 = C.vinho, TextXAlignment = ESQ })
		S.botao(q, { Name = "Fechar", Position = OFF(W - 118, 15), Size = OFF(94, 32) }, L("fechar"), function() Paineis.fechar("susto") end, { tam = 15, margem = 2 })
		-- quem está aqui
		local outros = {}
		for _, p in ipairs(Players:GetPlayers()) do if p ~= eu then table.insert(outros, p) end end
		linhas = {}
		local lista = novo("ScrollingFrame", q, { Name = "Lista", Position = OFF(12, 62), Size = OFF(W - 22, 148), CanvasSize = OFF(0, #outros * (LIN + 5)), Selectable = false })
		for i, p in ipairs(outros) do
			local b = pessoa(lista, p, i)
			alca.foco = alca.foco or b
		end
		if #outros == 0 then S.texto(q, L("adm_so"), { Position = OFF(30, 62), Size = OFF(W - 60, 148), Font = F.maquina, TextSize = 17, TextColor3 = C.papelVelho, TextWrapped = true }) end
		-- a faixa de recados e os dois botões grandes
		faixa = S.texto(q, dito and dito[1] or "", { Name = "Recado", Position = OFF(14, 213), Size = OFF(W - 28, 24), Font = F.maquina, TextSize = 14, TextColor3 = C.claro, TextTruncate = Enum.TextTruncate.AtEnd })
		local meio = (W - 30) / 2
		local mim = S.botao(q, { Name = "Mim", Position = OFF(12, 243), Size = OFF(#outros > 0 and meio or W - 24, 40) }, L("adm_mim"), function()
			Paineis.fechar("susto") -- a tela livre: o mesmo que os outros veem
			Estado.pedir("admin_susto", eu.UserId)
		end, { tam = 17, parafusos = 2 })
		alca.foco = alca.foco or mim
		if #outros > 0 then S.botao(q, { Name = "Todos", Position = OFF(18 + meio, 243), Size = OFF(meio, 40) }, L("adm_todos"), function() Estado.pedir("admin_susto", "todos") end, { tam = 17, parafusos = 2 }) end
		function alca.aoFechar() faixa, linhas = nil, {} end
		contar()
	end)
end
--- botão do HUD ou tecla: abre e fecha
function Pa.alternar()
	if Estado.meu("Admin", false) ~= true then return end
	if Paineis.qual() == "susto" then Paineis.fechar("susto") return end
	if Menus.principalAberto() or Estado.tapado or (Estado.modo ~= "LOBBY" and Camera.emCena()) then return end
	dito = nil
	Pa.abrir()
end

------------------------------------------------------------------------------------------------------------------- respostas do servidor
local EV = {}
--- o susto saiu
function EV.admin_foi(ev)
	local agora = os.clock()
	for _, id in ipairs(ev.ids) do livre[id] = agora + ESPERA end
	if #ev.ids == 1 and ev.ids[1] == eu.UserId then return end
	dizer(#ev.ids == 1 and L("adm_foi", { quem = nomeDe(ev.ids[1]) }) or L("adm_foi_n", { n = #ev.ids }))
end
--- o aparelho de quem levou contou como foi
function EV.admin_visto(ev)
	if ev.como == "ocupado" then livre[ev.id] = nil end
	if ev.id == eu.UserId and ev.como == "ok" then return end
	dizer(L("adm_" .. ev.como, { quem = nomeDe(ev.id) }), ev.como ~= "ok")
end
function EV.admin_nao(ev) dizer(L("adm_" .. ev.motivo), true) end

function Pa.iniciar()
	for tipo, fn in pairs(EV) do Eventos.EV[tipo] = fn end
	Entrada.aoSusto = Pa.alternar
	local function mudou()
		Hud.montar()
		Eventos.situacao()
	end
	eu:GetAttributeChangedSignal("Admin"):Connect(mudou)
	if Estado.meu("Admin", false) == true then mudou() end -- chegou enquanto a tela era montada
	local function gente() if Paineis.qual() == "susto" then Pa.abrir() end end
	Players.PlayerAdded:Connect(gente)
	Players.PlayerRemoving:Connect(function(p)
		livre[p.UserId] = nil
		task.defer(gente)
	end)
end

return Pa

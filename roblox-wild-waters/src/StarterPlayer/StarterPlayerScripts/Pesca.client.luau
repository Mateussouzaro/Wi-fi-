-- Wild Waters: cliente da pesca (Story: WILD-PESCA). Liga a interface (PescaUI/Interface), o mundo (PescaUI/Visual) e
-- os remotos. O cliente só manda intenções; a fase vem do atributo "Pesca" do Player (servidor).
-- Controles: celular = botão grande (segurar = carregar/recolher; tocar = PUXAR); PC = botão, clique esquerdo ou Espaço.
-- Mira = direção da câmera no plano XZ.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Config = require(RS.Shared.Config)
local Pesca = require(RS.Shared.Pesca)
local Terreno = require(RS.Shared.Terreno)
local Textos = require(RS.Shared.TextosPesca)
local Interface = require(script.Parent:WaitForChild("PescaUI"):WaitForChild("Interface"))
local Visual = require(script.Parent.PescaUI:WaitForChild("Visual"))

local eu = Players.LocalPlayer
local remotos = RS:WaitForChild("Remotos")
local camera = workspace.CurrentCamera
local ui = Interface.criar(eu:WaitForChild("PlayerGui"), Config, Textos, camera)
local function agora() return workspace:GetServerTimeNow() end
local vis = Visual.iniciar({ jogador = eu, agora = agora })

local carregandoDesde = nil
local fisgadaAte = 0
local avisoAte = 0
local segurando = false

local function aviso(chave, valor)
	local txt = Textos.AVISOS[chave] or chave
	if valor ~= nil and txt:find("%%s") then txt = string.format(txt, Interface.numero(valor)) end
	ui:aviso(txt)
	avisoAte = os.clock() + 2.6
end

local function comVara()
	local ch = eu.Character
	return ch ~= nil and ch:FindFirstChild(Config.VARA.NOME) ~= nil
end
local function faseServidor() return eu:GetAttribute("Pesca") or "ocioso" end
local function faseCliente()
	if not comVara() and faseServidor() ~= "segura" then return "sem_vara" end
	if carregandoDesde then return "carregando" end
	return faseServidor()
end

local function mira()
	local l = camera.CFrame.LookVector
	local v = Vector3.new(l.X, 0, l.Z)
	return v.Magnitude > 0.05 and v.Unit or Vector3.new(0, 0, -1)
end
local function pontoPrevia(f)
	local hrp = eu.Character and eu.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local d = Pesca.distancia(math.max(f, Config.PESCA.FORCA_MIN))
	local p = hrp.Position + mira() * d
	local h, _, ag = Terreno.coluna(p.X, p.Z)
	local ok = ag ~= nil and ag - h >= Config.PESCA.PROF_MIN
	return hrp.Position + Vector3.new(0, Config.PESCA.ALTURA_PONTA - 1, 0), Vector3.new(p.X, ag or h, p.Z), ok
end

function ui.on.acaoInicio()
	local f = faseCliente()
	if f == "ocioso" then
		carregandoDesde = os.clock()
		vis.carregar(true)
	elseif f == "fisgada" then
		remotos.Pesca:FireServer("puxar")
	elseif f == "briga" and not segurando then
		segurando = true
		remotos.Pesca:FireServer("segurar", true)
	end
end
function ui.on.acaoFim()
	if carregandoDesde then
		local forca = Pesca.forcaCarga(os.clock() - carregandoDesde)
		carregandoDesde = nil
		vis.carregar(false)
		vis.previa(nil)
		remotos.Pesca:FireServer("lancar", mira(), forca)
	elseif segurando then
		segurando = false
		remotos.Pesca:FireServer("segurar", false)
	end
end
function ui.on.recolher() remotos.Pesca:FireServer("recolher") end
local function perto()
	local m = workspace:FindFirstChild("MercadoDePeixe")
	local b = m and m:FindFirstChild("Balcao")
	local hrp = eu.Character and eu.Character:FindFirstChild("HumanoidRootPart")
	return b ~= nil and hrp ~= nil and (b.Position - hrp.Position).Magnitude <= Config.VENDA.DIST
end
function ui.on.inventario() ui:abrirInventario(not ui.inv.Visible, perto()) end
function ui.on.vender(uid) remotos.Mercado:FireServer("vender", uid) end
function ui.on.venderSel(l)
	ui.selecionados = {}
	remotos.Mercado:FireServer("vender_sel", l)
end
function ui.on.venderTudo(proteger) remotos.Mercado:FireServer("vender_tudo", proteger) end
function ui.on.favorito(uid) remotos.Mercado:FireServer("favorito", uid) end
function ui.on.proteger(sim)
	if ui.dadosAtuais then ui.dadosAtuais.protegerRaros = sim end
	ui:abrirInventario(true, perto())
end

-- PC: clique esquerdo / Espaço (fora da interface) com a vara na mão
UIS.InputBegan:Connect(function(inp, processado)
	if processado or not comVara() then return end
	if inp.KeyCode == Enum.KeyCode.Space or inp.UserInputType == Enum.UserInputType.MouseButton1 then ui.on.acaoInicio() end
end)
UIS.InputEnded:Connect(function(inp)
	if inp.KeyCode == Enum.KeyCode.Space or inp.UserInputType == Enum.UserInputType.MouseButton1 then ui.on.acaoFim() end
end)

remotos.PescaEvento.OnClientEvent:Connect(function(ev)
	if type(ev) ~= "table" then return end
	local t = ev.tipo
	if t == "invalido" then
		aviso(ev.motivo)
	elseif t == "sombra" then
		vis.sombra()
	elseif t == "fisgada" then
		fisgadaAte = os.clock() + (ev.janela or Config.PESCA.JANELA)
	elseif t == "perdeu_isca" then
		aviso("perdeu_isca")
	elseif t == "briga" then
		ui:briga(ev)
		vis.dono(ev.D, ev.D0)
	elseif t == "fim" then
		segurando = false
		vis.dono(nil, nil)
		if ev.resultado == "pego" and ev.peixe then
			ui:cartao(ev.peixe)
		elseif Textos.AVISOS[ev.resultado] then
			aviso(ev.resultado)
		end
	elseif t == "mercado" then
		ui:abrirInventario(true, true)
	end
end)
remotos.Dados.OnClientEvent:Connect(function(d) if type(d) == "table" then ui:dados(d) end end)
remotos.Aviso.OnClientEvent:Connect(function(a)
	if type(a) == "table" and Textos.AVISOS[a.chave] then aviso(a.chave, a.valor) end
end)
remotos.Mercado:FireServer("estado")

local acPerto = 0
RunService.RenderStepped:Connect(function(dt)
	local f = faseCliente()
	if f ~= ui.faseAtual then ui:fase(f) end
	if carregandoDesde then
		local forca = Pesca.forcaCarga(os.clock() - carregandoDesde)
		ui:forca(forca)
		local a, b, ok = pontoPrevia(forca)
		vis.previa(a, b, ok)
		if f ~= "carregando" then
			carregandoDesde = nil
			vis.carregar(false)
			vis.previa(nil)
		end
	end
	if f == "fisgada" then ui:janela((fisgadaAte - os.clock()) / Config.PESCA.JANELA) end
	if avisoAte > 0 and os.clock() > avisoAte then
		avisoAte = 0
		ui:aviso(nil)
	end
	acPerto += dt
	if acPerto > 0.5 then
		acPerto = 0
		ui:setPerto(perto())
	end
	vis.passo(dt)
end)

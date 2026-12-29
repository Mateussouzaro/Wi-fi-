-- Megafone: grátis e de todos (Story: FACELESS-MEGAFONE): erguer e baixar, as frases prontas e a sirene para quem não tem microfone, as frases dos outros
-- (e as que ELE repete de longe), o clique de ligar e a luz que acende quando sai voz. A voz do microfone com eco é do módulo Eco; quem está com ele
-- erguido e o que ELE ouve, quem decide é o servidor (Modules/Megafone). Aqui só se pede e se mostra.
local Mg = {}
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config")).MEGAFONE
local Regra = require(Shared:WaitForChild("MegafoneRegra"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local Eco = require(script.Parent:WaitForChild("Eco"))
local Entrada = require(script.Parent:WaitForChild("Entrada"))
local Eventos = require(script.Parent:WaitForChild("Eventos"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local PP = require(script.Parent:WaitForChild("PrimeiraPessoa"))
local Som = require(script.Parent:WaitForChild("Som"))
local Voz = require(script.Parent:WaitForChild("Voz"))
local L, eu = Estado.L, Estado.eu

local memoria = Regra.nova() -- as mesmas esperas do servidor, contadas aqui para mostrar quanto falta
local fala = {} -- plr -> { de, ate }: frase gravada saindo do megafone dele
local vez = 0 -- a última frase dita pelo controle (um botão só: passa de uma em uma)
local prox, dica = 0, nil

local function erguido() return Estado.meu("Megafone", false) == true end
Mg.erguido = erguido

------------------------------------------------------------------------------------------------------------------- pedidos
--- botão ou tecla: ergue e baixa
function Mg.alternar()
	local sim = not erguido()
	local q = Hud.qual()
	if sim and not (q == nil or q == "lobby") then
		Hud.aviso(L("mg_agora_nao"))
		return
	end
	Estado.pedir("megafone", sim)
end
--- frase i dos botões (1 a 6; a última é a sirene)
function Mg.dizer(i)
	local f = C.FRASES[i]
	if not f or not erguido() or not Regra.pedir(memoria, 0, f, os.clock(), C) then return false end
	vez = i
	Estado.pedir("megafone_frase", f)
	return true
end
--- controle: a próxima da fila
function Mg.proxima() if erguido() then Mg.dizer(vez % #C.FRASES + 1) end end

------------------------------------------------------------------------------------------------------------------- o que chega do servidor
local EV = {}
--- alguém soltou uma frase, ou foi ELE, imitando de longe
function EV.megafone(ev)
	local plr = ev.quem and Players:GetPlayerByUserId(ev.quem)
	local boca = plr and Eco.boca(plr)
	local trecho = ev.frase == "sirene" and "sirene" or Estado.idioma .. "_" .. (ev.voz == "aguda" and "aguda" or "grave") .. "_" .. ev.frase
	local h = Som.tocar("megafone", { trecho = trecho, pai = boca, pos = not boca and ev.pos or nil, alcance = C.ALCANCE, minimo = C.MINIMO, vel = ev.imita and C.IMITA.VEL or 1, vol = ev.imita and 0.8 or 1, sempre = true })
	if plr and h then fala[plr] = { de = os.clock(), ate = os.clock() + (h.dur or 3) * 0.6 } end
	if not Estado.config.legendas then return end
	local texto = L("mg_" .. ev.frase .. "_t")
	Hud.legenda(ev.imita and L("mg_imita", { fala = texto }) or L("mg_legenda", { quem = ev.nome or "?", fala = texto }), 3.2)
end
--- o servidor diz que ainda não: vale o tempo dele
function EV.megafone_nao(ev)
	local agora = os.clock()
	if ev.frase == "sirene" then memoria.sirene[0] = agora + (ev.falta or 0) - C.ESPERA.SIRENE else memoria.fala[0] = agora + (ev.falta or 0) - C.ESPERA.FRASE end
end
--- ELE largou o que fazia e vem ver quem falou
function EV.megafone_ouviu(ev)
	Hud.aviso(L("mg_ouviu"), 4.5)
	Som.tocar("ele_rosna", { pos = ev.pos, alcance = 230, vol = 0.9, sempre = true })
end

------------------------------------------------------------------------------------------------------------------- quadro a quadro
--- quanto brilha a luz do megafone desta pessoa: 0 (só ligado) a 1 (saindo voz)
function Mg.luz(plr)
	local f, agora = fala[plr], os.clock()
	if f and agora < f.ate then return 0.65 + 0.35 * math.sin(agora * 31) * math.sin(agora * 17) end
	return plr == eu and Voz.nivel / 3 or 0
end
--- 10 Hz: botões da tela, luz do microfone e o eco das vozes
function Mg.passo()
	local agora = os.clock()
	if agora < prox then return end
	prox = agora + 0.1
	local sim, falta = erguido(), {}
	if sim then for i, f in ipairs(C.FRASES) do falta[i] = Regra.falta(memoria, 0, f, agora, C) end end
	Hud.megafone(sim, falta, Estado.controle and vez % #C.FRASES + 1 or nil)
	Hud.microfone(Voz.como, Voz.nivel)
	-- no saguão, uma vez por visita: o que é aquele botão novo
	if Estado.modo == "LOBBY" and dica ~= true and not Menus.principalAberto() and Hud.qual() == "lobby" then
		dica = dica or agora + 4
		if agora > dica then
			dica = true
			Hud.aviso(L(Estado.toque and "mg_dica" or "mg_dica_tecla"), 9)
		end
	end
end

function Mg.iniciar()
	for tipo, fn in pairs(EV) do Eventos.EV[tipo] = fn end
	PP.luzMega = Mg.luz
	Entrada.aoMegafone, Entrada.aoFalar, Entrada.aoProxima = Mg.alternar, Mg.dizer, Mg.proxima
	local function chegou(plr)
		plr:GetAttributeChangedSignal("Megafone"):Connect(function()
			local sim, boca = plr:GetAttribute("Megafone") == true, Eco.boca(plr)
			if boca then Som.tocar("megafone", { trecho = sim and "liga" or "desliga", pai = boca, alcance = 45, vol = 0.7, leve = true }) end
			if not sim then fala[plr] = nil end
			if plr == eu then
				prox = 0
				Mg.passo()
			end
		end)
	end
	Players.PlayerAdded:Connect(chegou)
	for _, plr in ipairs(Players:GetPlayers()) do chegou(plr) end
	Players.PlayerRemoving:Connect(function(plr) fala[plr] = nil end)
end

return Mg

-- Eventos em rodízio (design/brief.md §7; Config.EVENTOS). Story: ROUBE-C. Economia.eventoNoTempo decide qual está
-- ativo; ao mudar, remoto Evento a todos ({ id, fim, proximoId, proximoInicio } em GetServerTimeNow) e Aviso
-- "evento_comeca" AVISO_ANTES s antes. Efeitos: chances (Esteira/Economia), renda (Renda), porta da Área Secreta,
-- noite (Lighting.ClockTime), estoque especial (Concessionaria). Prêmio: tapete do evento, uma vez por evento.
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Config = require(RS.Shared.Config)
local Economia = require(RS.Shared.Economia)
local CarCatalog = require(RS.Shared.CarCatalog)

local EV = Config.EVENTOS
local Eventos = {}
Eventos.AJUSTES = { HORA_NOITE = 0, HORA_DIA = 14 }

local ctx
local t0, atualId, forcado, avisadoPara = 0, nil, nil, -1
local premiados = {}

function Eventos.iniciar(c)
	ctx = c
	t0 = c.agora()
end

function Eventos.atual(): string?
	if forcado ~= nil then return forcado or nil end
	return atualId
end

local function porta()
	local a = ctx.mapa.model:FindFirstChild("AreaSecreta", true)
	return a and a:FindFirstChild("PortaSecreta")
end

local function aplicar(id, liga: boolean)
	if id == "carros_secretos" then
		local p = porta()
		if p then
			p:SetAttribute("Trancada", not liga)
			p.CanCollide = not liga -- a porta de cofre gira e desliza no cliente (UI/PortaSecreta) quando Trancada = false
		end
	elseif id == "noite_supercarros" then
		pcall(function() Lighting.ClockTime = liga and Eventos.AJUSTES.HORA_NOITE or Eventos.AJUSTES.HORA_DIA end)
	end
end

--- Payload do remoto Evento.
function Eventos.payload(agora: number)
	local id, prox, proxId = Economia.eventoNoTempo(agora - t0)
	local fim = nil
	if Eventos.atual() then fim = t0 + math.floor((agora - t0) / EV.INTERVALO) * EV.INTERVALO + EV.DURACAO end
	return { id = Eventos.atual(), fim = fim, proximoId = proxId, proximoInicio = t0 + prox, rodizio = id }
end

local function mudar(novo, agora)
	local velho = Eventos.atual()
	if velho then aplicar(velho, false) end
	atualId = novo
	if Eventos.atual() then aplicar(Eventos.atual(), true) end
	premiados = {}
	ctx.todos("Evento", Eventos.payload(agora))
end

--- Liga (id) ou desliga (false) um evento à força (admin/testes); nil volta ao rodízio.
function Eventos.forcar(id, agora: number?)
	local velho = Eventos.atual()
	if velho then aplicar(velho, false) end
	forcado = id
	if Eventos.atual() then aplicar(Eventos.atual(), true) end
	premiados = {}
	ctx.todos("Evento", Eventos.payload(agora or ctx.agora()))
end

function Eventos.passo(agora: number)
	local id, prox, proxId = Economia.eventoNoTempo(agora - t0)
	if id ~= atualId then mudar(id, agora) end
	if prox - (agora - t0) <= EV.AVISO_ANTES and avisadoPara ~= prox then
		avisadoPara = prox
		local ev = Economia.evento(proxId)
		ctx.todos("Aviso", { chave = "evento_comeca", args = { ev and ev.nome or proxId }, tipo = "info" })
	end
end

--- Prêmio do tapete do evento (uma vez por jogador por evento). Devolve o tipo dado ou nil.
function Eventos.premio(plr)
	local id = Eventos.atual()
	local ev = Economia.evento(id)
	if not ev or premiados[plr] or not ctx.dados.get(plr) then return nil end
	premiados[plr] = true
	if ev.premio == "renda" then
		ctx.dados.addDinheiro(plr, EV.PREMIO_RENDA_SEGUNDOS * ctx.renda.porSeg(plr))
	elseif ev.premio == "sorteio_secreto" then
		if ctx.rng:NextNumber() < ev.chanceSorteio then
			local lista = CarCatalog.daRaridade[Config.R.secreto]
			local def = lista[ctx.rng:NextInteger(1, #lista)]
			if ctx.garagens.adicionarCarro(plr, def.id, nil, nil, "evento") then ctx.progresso.marcarCarro(plr, def) end
		end
	elseif ev.premio == "conquista" then
		ctx.progresso.conquista(plr, ev.conquista)
	elseif ev.premio == "insignia" then
		ctx.progresso.insignia(plr, ev.insignia)
	end
	return ev.premio
end

return Eventos

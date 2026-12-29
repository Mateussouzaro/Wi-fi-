-- Tarefas: o que a parada de cada região pede além do diesel (Story: LASTBUS-ROCA). A região diz qual é em Regioes.LISTA[n].tarefa.
-- Nada aqui tranca a estrada: quem vai embora sem terminar sente a consequência e pode completar depois.
-- radiador (região 2): a mangueira solta logo depois da entrada. Até a parada o motor aguenta; dali em diante, sem água, ele ferve e o ônibus anda menos.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Regioes = require(Shared.Regioes)
local Rota = require(Shared.Rota)
local Viagem = require(Shared.Viagem)
local Onibus = require(script.Parent.Onibus)
local J = require(script.Parent.Jogadores)
local T, R = {}, Config.RADIADOR

T.evento = nil -- function(plr ou nil, tabela)
T.ganha = nil -- function(j, xp)
T.lugares = nil -- Lugares: diz se o registro da torre já está aberto

local lista, estado = {}, nil -- [número da parada] = { id, s0, parada, comecou, feito, precisa, pronta }
local publicado = {}

local function att(nome, v)
	if publicado[nome] ~= v then
		publicado[nome] = v
		estado:SetAttribute(nome, v)
	end
end

function T.comeca()
	estado = RS:WaitForChild("Estado")
	lista = {}
	for i, q in ipairs(Rota.paradas) do
		local id = Regioes.LISTA[q.regiao] and Regioes.LISTA[q.regiao].tarefa
		if id and q.s < Viagem.fim() then lista[i] = { id = id, s0 = Rota.regioes[q.regiao].ini + R.DEPOIS, parada = q, comecou = false, feito = 0, precisa = 0 } end
	end
	Onibus.e.calor = 0
	Onibus.att("Radiador", 100)
	Onibus.att("Ferve", 0)
	T.publica(nil)
end

--- A tarefa da parada n (nil = essa parada só pede diesel).
function T.de(n) return n and lista[n] end

local function radiador(t, e)
	local n = math.clamp(J.quantos(), 1, #R.LITROS)
	if not t.comecou then
		if e.maiorS < t.s0 then return end
		t.comecou, t.precisa = true, R.LITROS[n]
		if T.evento then T.evento(nil, { t = "tarefa", id = t.id, precisa = t.precisa }) end
	end
	t.precisa = math.min(t.precisa, R.LITROS[n]) -- alguém saiu do jogo: sobra menos trabalho para quem ficou
	local falta = 1 - math.min(1, t.feito / t.precisa)
	if falta <= 1e-6 and not t.pronta then
		t.pronta = true
		if T.evento then T.evento(nil, { t = "tarefaFeita", id = t.id }) end
	end
	local vazou, saiu = math.clamp((e.maiorS - t.s0) / 900, 0, 1), e.s > t.parada.fim
	Onibus.att("Radiador", math.floor(100 * (1 - falta * vazou) + 0.5))
	Onibus.att("Ferve", saiu and math.floor(100 * R.PERDE_VMAX * falta + 0.5) or 0)
	e.calor = R.CALOR * falta * vazou * (saiu and 1 or 0.6)
end
local TIPO = { radiador = radiador }

--- 5 vezes por segundo.
function T.passo()
	local e = Onibus.e
	for _, t in pairs(lista) do TIPO[t.id](t, e) end
end

--- O que falta na parada n para a tela de objetivo. -> { texto, sub, alvo } ou nil
function T.falta(n, lado)
	local t = lista[n or 0]
	if not t or not t.comecou or t.pronta then return nil end
	local litros = math.max(0, math.ceil(t.precisa - t.feito))
	for _, j in ipairs(J.todos()) do
		if j.mao == "balde" then return { texto = "LEVEM A ÁGUA AO RADIADOR", sub = "Tampa vermelha na traseira do ônibus", alvo = "radiador" } end
	end
	local sub = "Peguem um balde no poço"
	if Viagem.lugar(t.parada, lado) == "cooperativa" then sub = T.lugares and T.lugares.registroAberto() and "Segurem a mangueira atrás do ônibus" or "Abram o registro da torre de água" end
	return { texto = "ÁGUA NO RADIADOR: FALTAM " .. litros .. " L", sub = sub, alvo = "agua" }
end

--- A parada n pedia algo e já foi feito?
function T.fez(n)
	local t = lista[n or 0]
	return t ~= nil and t.pronta == true
end

--- Radiador que precisa de água agora (o da parada mais atrasada). -> tarefa ou nil
function T.seca()
	for i = 1, #Rota.paradas do
		local t = lista[i]
		if t and t.id == "radiador" and t.comecou and not t.pronta then return t end
	end
	return nil
end

--- Água no radiador. -> litros que couberam
function T.agua(j, litros)
	local t = T.seca()
	if not t then return 0 end
	local q = math.min(litros, t.precisa - t.feito)
	t.feito = t.feito + q
	J.marca(j, "agua", q)
	T.passo()
	return q
end

--- Números para a tela: a tarefa da parada n, ou a que ficou para trás.
function T.publica(n)
	local t = lista[n or 0]
	if not (t and t.comecou) then t = T.seca() end
	att("Tarefa", t and t.comecou and t.id or "")
	att("TarefaFeito", t and t.comecou and math.floor(t.feito) or 0)
	att("TarefaPrecisa", t and t.comecou and t.precisa or 0)
end

return T

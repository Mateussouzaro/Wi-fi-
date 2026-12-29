-- Tempestade: O Devorador no servidor (Story: LASTBUS-TORNADO). Anda sempre, com o ônibus parado ou não. Publica posição, velocidade e
-- hora (TS, TV, TT) em ReplicatedStorage.Estado; cada cliente calcula o resto igual (funil, vento, destruição). O dano vale aqui.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Relogio = require(script.Parent.Relogio)
local Regra = require(Shared.TempestadeRegra)
local Rota = require(Shared.Rota)
local Viagem = require(Shared.Viagem)
local Onibus = require(script.Parent.Onibus)
local J = require(script.Parent.Jogadores)
local T = setmetatable({}, { __index = Config.TORNADO }) -- mais VEL e LONGE do destino desta partida
local X = {}

X.s, X.v, X.ativa, X.lado = T.INICIO, 0, false, "A"
X.fator = 1 -- dificuldade pelo tamanho do grupo
X.evento = nil
X.log = {} -- { { quando, onde } } horários de chegada, para afinar

local estado, publicado, abrigados

local function att(nome, v)
	if estado and estado:GetAttribute(nome) ~= v then estado:SetAttribute(nome, v) end
end

function X.comeca()
	estado = RS:WaitForChild("Estado")
	X.s, X.v, X.ativa, X.lado, X.t0, X.log, X.marcos = T.INICIO, 0, false, "A", nil, {}, {}
	publicado, abrigados = -99, false
	T.VEL, T.LONGE = Viagem.cfg().VEL, Viagem.cfg().LONGE
	X.trava, X.livre = nil, 0
	X.nomes = { { "rodoviaria", 0 }, { "abrigo", Viagem.fim() - 60 } }
	for i, q in ipairs(Rota.paradas) do
		if q.s < Viagem.fim() then
			table.insert(X.nomes, { "parada" .. i, q.s })
			if q.separa then table.insert(X.nomes, { "bifurcacao" .. i, math.floor(q.separa) - 38 }) end
		end
	end
	att("Ativa", false)
	for _, j in ipairs(J.todos()) do J.att(j, "Guardado", false) end
	X.publica(0)
end

--- Mais gente = um pouco mais de pressa; sozinho = um pouco menos. (Parâmetro de afinação.)
function X.ajusta(n) X.fator = n <= 1 and 0.92 or n <= 4 and 1 or n <= 8 and 1.03 or 1.05 end

function X.publica(agora)
	att("TS", math.floor(X.s * 10) / 10)
	att("TV", math.floor(X.v * 100) / 100)
	att("TT", Relogio.servidor())
	att("TMais", X.trava and math.ceil(X.portao()) or 0) -- segundos que o portão fechado ainda soma
	att("TLivre", X.trava and X.trava.ate and math.floor(X.livre * 100) / 100 or 0) -- com ele preso, a velocidade de quando se soltar
	att("TLado", X.lado)
	publicado = agora
end

function X.liga()
	if X.ativa then return false end
	X.ativa = true
	X.t0 = Relogio.agora()
	att("Ativa", true)
	return true
end

--- O portão do abrigo fechou: lá dentro nada alcança.
function X.protege()
	abrigados = true
	for _, j in ipairs(J.todos()) do J.att(j, "Guardado", true) end
end

--- Um portão fechado segura o Devorador em `s` por `dur` segundos, contados de quando ele encosta. Quem está do lado de dentro não sofre nada.
--- o = { dentro = fn(pos), chegou = fn(), cede = fn() (PORTAO_CEDE segundos antes), abriu = fn() }
function X.segura(s, dur, o)
	X.trava = { s = math.max(s, X.s), dur = dur, o = o }
	X.publica(Relogio.agora())
end

--- Segundos que o portão fechado ainda aguenta (0 = não há portão).
function X.portao()
	local q = X.trava
	return q and (q.ate and math.max(0, q.ate - Relogio.agora()) or q.dur) or 0
end

local function guardado(p) return X.trava ~= nil and X.trava.o.dentro(p) end

local function seguraNoPortao(veio, agora)
	local q = X.trava
	if veio > q.s or X.s < q.s then return end
	if not q.ate then
		q.ate = agora + q.dur
		q.o.chegou()
	end
	if agora < q.ate then
		X.s, X.v = q.s, 0
		if not q.avisou and agora >= q.ate - Config.PARTIDA.PORTAO_CEDE then
			q.avisou = true
			q.o.cede()
		end
	else
		X.trava = nil
		q.o.abriu()
	end
end

--- Centro do funil no chão, no mundo.
function X.centro(s)
	local x, z = Rota.ponto(s or X.s, X.lado)
	return Vector3.new(x, 0, z)
end

function X.distancia(p)
	local c = X.centro()
	return math.sqrt((p.X - c.X) ^ 2 + (p.Z - c.Z) ^ 2)
end

--- Segundos até um ponto da estrada, com o tempo que um portão fechado no caminho ainda segura.
function X.eta(s)
	if not X.ativa then return math.huge end
	local q = X.trava
	return Regra.eta(X.s, math.max(q and q.ate and X.livre or X.v, 1), s, T) + (q and s > q.s and X.portao() or 0)
end

--- 10 vezes por segundo.
function X.passo(dt, agora)
	if not X.ativa then return end
	local e = Onibus.e
	local antes, veio = X.v, X.s
	X.s, X.v = Regra.passo(X.s, dt, not abrigados and e.s or nil, T, Config.KM, X.fator)
	if X.v > 0 then X.livre = X.v end
	if X.trava then seguraNoPortao(veio, agora) end
	local q, dele = Rota.forquilha(X.s)
	if q and X.s < q.separa then X.lado = e.rumos[dele] or "T" end -- em cada bifurcação ele segue o braço que o ônibus escolheu
	if math.abs(antes - X.v) > 0.2 or agora - publicado >= 1 then X.publica(agora) end
	for _, m in ipairs(X.nomes) do
		if X.s >= m[2] and not X.marcos[m[1]] then
			X.marcos[m[1]] = true
			table.insert(X.log, { m[1], math.floor((agora - (X.t0 or agora)) * 10) / 10 })
		end
	end
	if abrigados then
		Onibus.att("Puxao", 0)
		return
	end
	-- ônibus
	local d, salvo = X.distancia(Onibus.posicao()), guardado(Onibus.posicao())
	local dano = salvo and 0 or Regra.dano(d, T.RAIO_DANO, T.DANO_ONIBUS, T)
	if dano > 0 then Onibus.dano(dano * dt, "vento") end
	Onibus.att("Puxao", salvo and 0 or math.floor(Regra.vento(d, T) * 32) / 10)
	-- pessoas
	for _, j in ipairs(J.todos()) do
		local p = J.posicao(j.plr)
		local a_salvo = p ~= nil and guardado(p)
		J.att(j, "Guardado", a_salvo) -- o aparelho dela não deixa o vento puxar
		if p and not j.perdido and not a_salvo then
			local dj = X.distancia(p)
			if not j.bp then
				if dj <= T.RAIO_NUCLEO then
					J.leva(j)
				else
					local q = Regra.dano(dj, T.RAIO_NUCLEO + 90, T.DANO_PESSOA, T)
					if q > 0 then J.machuca(j, q * dt) end
				end
			end
		end
	end
end

return X

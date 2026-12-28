-- Tempestade: O Devorador no servidor (Story: LASTBUS-TORNADO). Anda sempre, com o ônibus parado ou não. Publica posição, velocidade e
-- hora (TS, TV, TT) em ReplicatedStorage.Estado; cada cliente calcula o resto igual (funil, vento, destruição). O dano vale aqui.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Relogio = require(script.Parent.Relogio)
local Regra = require(Shared.TempestadeRegra)
local Rota = require(Shared.Rota)
local Onibus = require(script.Parent.Onibus)
local J = require(script.Parent.Jogadores)
local T = Config.TORNADO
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
	att("Ativa", false)
	X.publica(0)
end

--- Mais gente = um pouco mais de pressa; sozinho = um pouco menos. (Parâmetro de afinação.)
function X.ajusta(n) X.fator = n <= 1 and 0.92 or n <= 4 and 1 or n <= 8 and 1.03 or 1.05 end

function X.publica(agora)
	att("TS", math.floor(X.s * 10) / 10)
	att("TV", math.floor(X.v * 100) / 100)
	att("TT", Relogio.servidor())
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
function X.protege() abrigados = true end

--- Centro do funil no chão, no mundo.
function X.centro(s)
	local x, z = Rota.ponto(s or X.s, X.lado)
	return Vector3.new(x, 0, z)
end

function X.distancia(p)
	local c = X.centro()
	return math.sqrt((p.X - c.X) ^ 2 + (p.Z - c.Z) ^ 2)
end

--- Segundos até um ponto da estrada.
function X.eta(s) return X.ativa and Regra.eta(X.s, math.max(X.v, 1), s, T) or math.huge end

--- 10 vezes por segundo.
function X.passo(dt, agora)
	if not X.ativa then return end
	local e = Onibus.e
	local antes = X.v
	X.s, X.v = Regra.passo(X.s, dt, not abrigados and e.s or nil, T, Config.KM, X.fator)
	if X.s < Rota.SEPARA then X.lado = e.lado end -- escolhe o braço que o ônibus escolheu
	if math.abs(antes - X.v) > 0.2 or agora - publicado >= 1 then X.publica(agora) end
	for _, m in ipairs({ { "rodoviaria", 0 }, { "bifurcacao", 800 }, { "parada", 1870 }, { "abrigo", 3940 } }) do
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
	local d = X.distancia(Onibus.posicao())
	local dano = Regra.dano(d, T.RAIO_DANO, T.DANO_ONIBUS, T)
	if dano > 0 then Onibus.dano(dano * dt, "vento") end
	Onibus.att("Puxao", math.floor(Regra.vento(d, T) * 32) / 10)
	-- pessoas
	for _, j in ipairs(J.todos()) do
		local p = J.posicao(j.plr)
		if p and not j.perdido then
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

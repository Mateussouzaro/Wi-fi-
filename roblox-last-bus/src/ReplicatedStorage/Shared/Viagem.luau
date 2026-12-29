-- Viagem: qual é o destino desta partida e o que muda com ele (Story: LASTBUS-VIAGEM). O servidor escreve RS.Estado.Destino; os dois lados
-- leem daqui o fim da estrada, o consumo, as paradas e o abrigo. Números em Config.VIAGENS.
local RS = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)
local Rota = require(script.Parent.Rota)
local V = {}

local estado

--- "curta" (treino, km 10) ou "longa" (km 100).
function V.id()
	estado = estado or RS:FindFirstChild("Estado")
	local d = estado and estado:GetAttribute("Destino")
	return Config.VIAGENS[d] and d or "curta"
end

--- Números deste destino: Config.VIAGENS[id].
function V.cfg() return Config.VIAGENS[V.id()] end

--- s em que o ônibus para dentro do abrigo.
function V.fim() return Rota.fins[V.id()] or Rota.fins.curta end

--- Quilômetro de chegada escrito nas placas (o deste destino ou o de outro).
function V.km(id) return math.floor((id and Rota.fins[id] or V.fim()) / Rota.KM + 0.5) end

--- Nome da peça do abrigo final: os pontos dela são "<nome>.Portao1", "<nome>.Parada1"...
function V.abrigo() return V.cfg().ABRIGO end

--- A parada em que se está ou a próxima nesta viagem -> parada, número (nil = daqui é só a reta final).
function V.parada(s)
	local p, i = Rota.parada(s)
	if p and p.s < V.fim() then return p, i end
	return nil
end

--- A bifurcação em que se está ou a próxima nesta viagem -> parada, número. Depois da última junção: nil, ou a última mesmo (`ultima` = true).
function V.forquilha(s, ultima)
	local p, i = Rota.forquilha(s)
	if p and p.separa < V.fim() then return p, i end
	if ultima then
		for k = #Rota.paradas, 1, -1 do
			p = Rota.paradas[k]
			if p.separa and p.separa < V.fim() then return p, k end
		end
	end
	return nil
end

--- O lugar principal da parada desse lado ("posto", "mercado"...): os pontos dele são "<lugar>.Onibus1" etc.
function V.lugar(p, lado) return (p[lado == "B" and "B" or "A"] or p.A or p.B)[1] end

local vagas = {}
--- Onde o ônibus estaciona nessa parada -> s, desvio
function V.vaga(p, lado)
	local nome = V.lugar(p, lado)
	if not vagas[nome] then
		local q = Rota.pontos(nome .. ".Onibus1")[1]
		vagas[nome] = { Rota.projeta(q[1], q[3], lado) }
	end
	return vagas[nome][1], vagas[nome][2]
end

--- s da parada depois da de número `i` (nil = depois dela é só a reta final).
function V.seguinte(i)
	local q = Rota.paradas[i + 1]
	return q and q.s < V.fim() and q.s or nil
end

--- Quilômetros da parada `i` até a seguinte (ou até o fim).
function V.trecho(i) return ((V.seguinte(i) or V.fim()) - Rota.paradas[i].s) / Rota.KM end

return V

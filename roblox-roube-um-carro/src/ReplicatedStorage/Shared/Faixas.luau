-- Faixas do corredor (design/brief-v2.md §2–3): bioma, pesos de raridade, sorteio por faixa, velocidade do dono,
-- geometria em Z e cobertura dos snipers. Funções PURAS (o sorteio recebe u em [0, 1)). Números em Config.CORREDOR,
-- Config.DONO e Config.SNIPER. Testes: tests/test_arremesso_regras.lua. CONTRATO CONGELADO (G1.0).
local Config = require(script.Parent.Config)

local C = Config.CORREDOR
local Faixas = {}

--- Dados do bioma da faixa f (1..10): { id, nome, pontos, pesos, pesosEvento? }.
function Faixas.bioma(f: number)
	return C.BIOMAS[f]
end

--- Pesos de raridade da faixa f ({ [r] = peso }, soma 100). `eventoId` ativo: usa pesosEvento (se houver) e aplica
--- o `mult` do evento (Config.EVENTOS) a cada raridade presente. Devolve uma tabela nova.
function Faixas.pesos(f: number, eventoId: string?)
	local b = C.BIOMAS[f]
	local base = (eventoId and b.pesosEvento) or b.pesos
	local mult = {}
	if eventoId then
		for _, e in ipairs(Config.EVENTOS.LISTA) do
			if e.id == eventoId then mult = e.mult or {} end
		end
	end
	local t = {}
	for r, w in pairs(base) do t[r] = w * (mult[r] or 1) end
	return t
end

--- Sorteia a raridade de um ponto da faixa f com u em [0, 1).
function Faixas.sortearRaridade(f: number, u: number, eventoId: string?): number
	local pesos = Faixas.pesos(f, eventoId)
	local total = 0
	for r = 1, #Config.RARIDADES do total = total + (pesos[r] or 0) end
	local alvo, acc, ultima = u * total, 0, 1
	for r = 1, #Config.RARIDADES do
		local w = pesos[r] or 0
		if w > 0 then
			acc = acc + w
			ultima = r
			if alvo < acc then return r end
		end
	end
	return ultima
end

--- Velocidade do dono do carro da faixa f: VEL_BASE + VEL_POR_TIER × f.
function Faixas.velocidadeDono(f: number): number
	return Config.DONO.VEL_BASE + Config.DONO.VEL_POR_TIER * f
end

--- Número de pontos (âncoras de carro) da faixa f; Faixas.totalPontos() = 50.
function Faixas.pontos(f: number): number
	return C.BIOMAS[f].pontos
end

function Faixas.totalPontos(): number
	local n = 0
	for _, b in ipairs(C.BIOMAS) do n = n + b.pontos end
	return n
end

--- Intervalo em Z local (a partir de CORREDOR.Z0) da faixa f: z0, z1.
function Faixas.intervaloZ(f: number)
	local z0 = C.Z0 + (f - 1) * C.FAIXA_COMPRIMENTO
	return z0, z0 + C.FAIXA_COMPRIMENTO
end

--- Faixa do Z local (nil fora do corredor).
function Faixas.faixaDoZ(z: number): number?
	local f = math.floor((z - C.Z0) / C.FAIXA_COMPRIMENTO) + 1
	if f < 1 or f > C.FAIXAS then return nil end
	return f
end

--- Índice do poleiro de sniper que cobre a faixa f (nil = sem sniper, como a faixa 1).
function Faixas.sniperDaFaixa(f: number): number?
	for i, p in ipairs(Config.SNIPER.POLEIROS) do
		if f >= p.de and f <= p.ate then return i end
	end
	return nil
end

--- Cor da lona para a raridade r (Config.RARIDADES[r].cor).
function Faixas.corLona(r: number): Color3
	return Config.RARIDADES[r].cor
end

--- Escapa a pé? coleira ≤ susto / (1/vCarga − 1/vDono) (brief-v2 §2). vDono ≤ vCarga = sempre escapa.
function Faixas.escapa(vCarga: number, vDono: number): boolean
	if vDono <= vCarga then return true end
	return Config.DONO.COLEIRA <= Config.DONO.SUSTO / (1 / vCarga - 1 / vDono)
end

return Faixas

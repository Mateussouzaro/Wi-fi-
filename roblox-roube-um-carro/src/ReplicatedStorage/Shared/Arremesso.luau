-- Contas do arremesso da chave (design/brief-v2.md §2). Funções PURAS: sem Instances, sem relógio (o tempo entra
-- como argumento). Números em Config.ARREMESSO / Config.CORREDOR. Testes: tests/test_arremesso_regras.lua.
-- CONTRATO CONGELADO (G1.0): assinaturas abaixo. Servidor (ServerStorage/Modules/Arremesso) e cliente (UI/Medidor)
-- usam as mesmas funções, então o medidor que o jogador vê é o que o servidor confere.
local Config = require(script.Parent.Config)

local A = Config.ARREMESSO
local C = Config.CORREDOR
local Arremesso = {}

--- Força do medidor (0..100) no tempo t desde o início, onda triangular de período `ciclo` (padrão Config.ARREMESSO.CICLO).
function Arremesso.p(t: number, ciclo: number?): number
	local per = ciclo or A.CICLO
	local x = t / per
	local frac = x - math.floor(x)
	return 100 * (1 - math.abs(1 - 2 * frac))
end

--- A força p cai na janela perfeita? `janela` = largura em pontos do medidor (padrão 100 − PERFEITA_P = 6).
function Arremesso.perfeita(p: number, janela: number?): boolean
	local j = janela or (100 - A.PERFEITA_P)
	return p >= 100 - j
end

--- Distância (studs a partir da linha) para a força p: D_MIN + (p/100)^EXPOENTE × D_ALCANCE, +bônus se perfeita, teto D_MAX.
function Arremesso.distancia(p: number, janela: number?): number
	local q = math.clamp(p, 0, 100) / 100
	local d = A.D_MIN + q ^ A.EXPOENTE * A.D_ALCANCE
	if Arremesso.perfeita(p, janela) then d = d + A.PERFEITA_BONUS end
	return math.min(d, A.D_MAX)
end

--- Faixa (1..FAIXAS) da distância d: floor(d / FAIXA_COMPRIMENTO) + 1, limitada às faixas existentes.
function Arremesso.faixa(d: number): number
	return math.clamp(math.floor(d / C.FAIXA_COMPRIMENTO) + 1, 1, C.FAIXAS)
end

--- Força mínima para a chave cair na faixa f (2..FAIXAS); faixa 1 = 0. Inverso de `distancia` sem o bônus.
function Arremesso.pInicioFaixa(f: number): number
	if f <= 1 then return 0 end
	local d = (f - 1) * C.FAIXA_COMPRIMENTO
	return 100 * ((d - A.D_MIN) / A.D_ALCANCE) ^ (1 / A.EXPOENTE)
end

--- Resultado completo de soltar com força p: { p, d, faixa, perfeita }.
function Arremesso.resolver(p: number, janela: number?)
	local d = Arremesso.distancia(p, janela)
	return { p = p, d = d, faixa = Arremesso.faixa(d), perfeita = Arremesso.perfeita(p, janela) }
end

--- O tempo informado pelo cliente está dentro da tolerância do relógio do servidor? (anti-exploit do medidor)
function Arremesso.tempoAceito(tCliente: number, agora: number): boolean
	return type(tCliente) == "number" and tCliente == tCliente and math.abs(tCliente - agora) <= A.TOLERANCIA_TEMPO + 1e-9
end

--- Ciclo do medidor para o jogador: tutorial nos primeiros arremessos; `lento` (0..1, cachorro-quente) alonga o ciclo.
function Arremesso.ciclo(arremessosFeitos: number, lento: number?): number
	local base = (arremessosFeitos or 0) < A.TUTORIAL_ARREMESSOS and A.CICLO_TUTORIAL or A.CICLO
	return base * (1 + (lento or 0))
end

return Arremesso

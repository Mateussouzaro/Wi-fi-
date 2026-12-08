-- Contas da economia (design/brief.md §2, §4, §8). Funções PURAS: sem Instances, sem relógio, sem random interno
-- (o sorteio recebe o número u em [0, 1)). Números em Shared/Config. Testes: tests/test_economia.lua.
local Config = require(script.Parent.Config)
local CarCatalog = require(script.Parent.CarCatalog)

local E = Config.ECONOMIA
local U = Config.UPGRADES
local Economia = {}

--- Preço do carro: PRECO_BASE[r] × f (arredondado ao inteiro).
function Economia.preco(carro): number
	return math.floor(Config.RARIDADES[carro.raridade].precoBase * carro.fator + 0.5)
end

--- Renda/s do carro (sem arredondar): RENDA_BASE[r] × f^0,8.
function Economia.renda(carro): number
	return Config.RARIDADES[carro.raridade].rendaBase * carro.fator ^ E.RENDA_EXPOENTE
end

--- Multiplicador do jogador: (1 + 0,10 × bonusRenda) × (1 + 0,02 × min(nivel, 50)).
function Economia.multJogador(nivelBonusRenda: number, nivel: number): number
	return (1 + E.BONUS_RENDA_POR_NIVEL * (nivelBonusRenda or 0))
		* (1 + E.BONUS_POR_NIVEL_JOGADOR * math.min(nivel or 1, E.NIVEL_MAX_BONUS))
end

--- Renda total/s da garagem, arredondada para baixo. ctx = { carros = { def, ... }, bonusRenda, nivel, multEvento, multRobux,
--- bonusColecao? } (v2: bonusColecao = Economia.bonusColecao(n), soma à parte: × (1 + bonusColecao)).
function Economia.rendaTotal(ctx): number
	local soma = 0
	for _, c in ipairs(ctx.carros) do
		soma = soma + Economia.renda(c)
	end
	local m = Economia.multJogador(ctx.bonusRenda or 0, ctx.nivel or 1) * (ctx.multEvento or 1) * (ctx.multRobux or 1)
		* (1 + (ctx.bonusColecao or 0))
	return math.floor(soma * m + 1e-9)
end

--- Dinheiro entregue ao entrar: renda × min(tempoFora, 2 h) × 0,25, para baixo.
function Economia.offline(rendaPorSeg: number, tempoFora: number): number
	local t = math.max(0, math.min(tempoFora, E.OFFLINE_MAX))
	return math.floor(rendaPorSeg * t * E.OFFLINE_FATOR + 1e-9)
end

-- ---------------------------------------------------------------- upgrades (nil = já no máximo / inválido)

--- Custo da vaga número n (7..20): 400 × 2,2^(n−7).
function Economia.custoVaga(n: number): number?
	if n <= U.VAGAS_INICIAIS or n > U.VAGAS_MAX then return nil end
	return math.floor(U.VAGA_CUSTO_BASE * U.VAGA_CUSTO_FATOR ^ (n - 7) + 0.5)
end

--- Teto de vagas para o nível de expansão (0 = sem expansão).
function Economia.tetoVagas(nivelExpansao: number): number
	local e = U.EXPANSAO[nivelExpansao]
	return e and e.teto or U.VAGAS_INICIAIS
end

--- Custo para comprar o próximo nível de expansão a partir do atual.
function Economia.custoExpansao(nivelAtual: number): number?
	local e = U.EXPANSAO[nivelAtual + 1]
	return e and e.custo
end

--- Custo para comprar o próximo nível do portão (0 → 1 … 4 → 5).
function Economia.custoPortao(nivelAtual: number): number?
	local p = U.PORTAO[nivelAtual + 1]
	return p and p.custo
end

--- Duração da trava do portão (s) no nível; 0 = sem trava.
function Economia.travaPortao(nivel: number): number
	local p = U.PORTAO[nivel]
	return p and p.trava or 0
end

--- Custo do próximo nível de bônus de renda: 5.000 × 3^nivelAtual.
function Economia.custoBonusRenda(nivelAtual: number): number?
	if nivelAtual >= U.BONUS_RENDA_MAX then return nil end
	return U.BONUS_RENDA_CUSTO_BASE * U.BONUS_RENDA_CUSTO_FATOR ^ nivelAtual
end

--- Custo do escudo: max(1.000, 120 × renda/s).
function Economia.custoEscudo(rendaPorSeg: number): number
	return math.max(U.ESCUDO_CUSTO_MIN, math.floor(U.ESCUDO_CUSTO_SEGUNDOS * rendaPorSeg + 1e-9))
end

-- ---------------------------------------------------------------- XP e nível

--- XP acumulado para chegar ao nível L (L ≥ 2): 100 × L^1,6, para baixo. Nível 1 = 0.
function Economia.xpParaNivel(L: number): number
	if L <= 1 then return 0 end
	return math.floor(Config.XP.NIVEL_BASE * L ^ Config.XP.NIVEL_EXPOENTE)
end

--- Nível para um XP acumulado (mínimo 1).
function Economia.nivelDeXP(xp: number): number
	local L = 1
	while xp >= Economia.xpParaNivel(L + 1) do
		L = L + 1
	end
	return L
end

--- XP ganho por ação: "compra" (r), "roubo" (r), "impedir", "minuto".
function Economia.xpDe(acao: string, r: number?): number
	local X = Config.XP
	if acao == "compra" then return X.COMPRA_POR_R * r end
	if acao == "roubo" then return X.ROUBO_POR_R * r end
	if acao == "impedir" then return X.IMPEDIR end
	if acao == "minuto" then return X.POR_MINUTO end
	-- v2
	if acao == "arremesso" then return Config.ARREMESSO.XP end
	if acao == "entrega" then return Config.CARREGAR.XP_ENTREGA_POR_R * r end
	if acao == "fusao" then return Config.FUSAO.XP end
	if acao == "primeiro_modelo" then return Config.COLECAO.XP_PRIMEIRO_MODELO end
	return 0
end

-- ---------------------------------------------------------------- esteira: chances e sorteio

local function eventoPorId(id)
	if not id then return nil end
	for _, ev in ipairs(Config.EVENTOS.LISTA) do
		if ev.id == id then return ev end
	end
	return nil
end
Economia.evento = eventoPorId

--- Chances em % por raridade (soma 100) para o evento (id ou nil). Fora de evento as raridades soEvento ficam 0 e
--- as outras são normalizadas; em evento, mult/fixa mudam as raras e a diferença sai do Comum.
function Economia.chances(eventoId: string?): { number }
	local ev = eventoPorId(eventoId)
	local t, soma = {}, 0
	for r, rar in ipairs(Config.RARIDADES) do
		local c = rar.chance
		if ev and ev.mult and ev.mult[r] then c = c * ev.mult[r] end
		if ev and ev.fixa and ev.fixa[r] then c = ev.fixa[r] end
		t[r] = c
	end
	if not ev then
		for r, rar in ipairs(Config.RARIDADES) do
			if rar.soEvento then t[r] = 0 end
		end
		for _, c in ipairs(t) do soma = soma + c end
		for r = 1, #t do t[r] = t[r] * 100 / soma end
		return t
	end
	for r = 2, #t do soma = soma + t[r] end
	t[1] = 100 - soma
	return t
end

--- Sorteia a raridade. u em [0, 1); semPremio = carros seguidos sem Lendário+ (garantia ao chegar em PITY.LIMITE).
function Economia.sortearRaridade(eventoId: string?, semPremio: number, u: number): number
	local t = Economia.chances(eventoId)
	local de = 1
	if (semPremio or 0) >= Config.PITY.LIMITE then de = Config.PITY.RARIDADE end
	local soma = 0
	for r = de, #t do soma = soma + t[r] end
	local alvo, acc = u * soma, 0
	for r = de, #t do
		acc = acc + t[r]
		if alvo < acc and t[r] > 0 then return r end
	end
	for r = #t, de, -1 do
		if t[r] > 0 then return r end
	end
	return de
end

--- Escolhe o carro dentro da raridade r (pesos de categoria do evento). u em [0, 1). Devolve o def do catálogo.
function Economia.sortearCarro(r: number, eventoId: string?, u: number)
	local ev = eventoPorId(eventoId)
	local lista = CarCatalog.daRaridade[r]
	local pesos, soma = {}, 0
	for i, c in ipairs(lista) do
		local p = (ev and ev.multCategoria and ev.multCategoria[c.categoria]) or 1
		pesos[i] = p
		soma = soma + p
	end
	local alvo, acc = u * soma, 0
	for i, c in ipairs(lista) do
		acc = acc + pesos[i]
		if alvo < acc then return c end
	end
	return lista[#lista]
end

--- Multiplicador de renda do evento (1 fora de evento).
function Economia.multRendaEvento(eventoId: string?): number
	local ev = eventoPorId(eventoId)
	return ev and ev.renda or 1
end

--- Qual evento está ativo no instante t (s desde o início do servidor) e quando começa o próximo.
--- Rodízio: o evento k começa em k × INTERVALO (k ≥ 1) e dura DURACAO. Devolve eventoId|nil, proximoInicio, proximoId.
function Economia.eventoNoTempo(t: number)
	local EV = Config.EVENTOS
	local k = math.floor(t / EV.INTERVALO)
	local n = #EV.LISTA
	local function idDe(i) return EV.LISTA[((i - 1) % n) + 1].id end
	local ativo = nil
	if k >= 1 and t - k * EV.INTERVALO < EV.DURACAO then ativo = idDe(k) end
	return ativo, (k + 1) * EV.INTERVALO, idDe(k + 1)
end

-- ---------------------------------------------------------------- v2 (brief-v2 §4). CONTRATO CONGELADO (G1.0)

--- Valor de venda do carro: VENDA_SEGUNDOS × renda/s (arredondado). Vale para o carro da base e o carregado.
function Economia.venda(carro): number
	return math.floor(Config.BARRACAS.VENDA_SEGUNDOS * Economia.renda(carro) + 0.5)
end

--- Raridade que sai da fusão de 3 carros da raridade r (nil = não se funde: Secreto, Limitada ou inválida).
function Economia.fusaoResultado(r: number): number?
	if type(r) ~= "number" or r < 1 or r + 1 > Config.FUSAO.MAX_RESULTADO then return nil end
	return r + 1
end

--- Taxa da fusão que entrega a raridade rResultado: TAXA_SEGUNDOS × rendaBase (900 para Incomum … 120 mil para Secreto).
function Economia.taxaFusao(rResultado: number): number?
	local def = Config.RARIDADES[rResultado]
	if not def or rResultado < 2 or rResultado > Config.FUSAO.MAX_RESULTADO then return nil end
	return Config.FUSAO.TAXA_SEGUNDOS * def.rendaBase
end

--- Preço do bônus da barraca (Config.BOOSTS[id]) para renda total R: max(precoMin, precoR × R). nil = id desconhecido.
function Economia.precoBoost(id: string, R: number): number?
	local b = Config.BOOSTS[id]
	if not b then return nil end
	return math.max(b.precoMin, math.floor(b.precoR * math.max(R or 0, 0) + 0.5))
end

--- Bônus de renda da coleção para `completas` raridades completas: min(n × BONUS_POR_RARIDADE, TETO).
function Economia.bonusColecao(completas: number): number
	local c = Config.COLECAO
	return math.min(math.max(completas or 0, 0) * c.BONUS_POR_RARIDADE, c.TETO)
end

--- Velocidade de andar com os bônus somados (fração, ex. 0.30 + 0.15), teto Config.CARREGAR.BONUS_TETO.
function Economia.velocidade(base: number, bonus: number): number
	return base * (1 + math.min(math.max(bonus or 0, 0), Config.CARREGAR.BONUS_TETO))
end

--- Tempo mínimo plausível para levar um carro por `distancia` studs (anti-teleporte da entrega).
function Economia.tempoMinEntrega(distancia: number): number
	local K = Config.CARREGAR
	return distancia / (K.VELOCIDADE_NORMAL * (1 + K.BONUS_TETO) * K.FOLGA_VELOCIDADE)
end

return Economia

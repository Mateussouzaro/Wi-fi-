-- Roube um Carro: TODOS os números do jogo (design/brief.md). Ajuste aqui, nunca no código dos sistemas.
-- As contas ficam em Shared/Economia e Shared/Roubo (funções puras, tests/test_economia.lua e test_roubo_regras.lua).
-- Sem Instances: lido pelo servidor, pelo cliente e pelos testes.
local Config = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

--- As 8 raridades, na ordem do índice r (1 Comum … 8 Edição Limitada). chance em % (soma 100).
--- soEvento: só sai em evento (fora de evento a chance dela é tirada e o resto é normalizado).
Config.RARIDADES = {
	{ id = "comum", nome = "Comum", cor = rgb(200, 205, 215), chance = 50, precoBase = 100, rendaBase = 5, fx = "etiqueta" },
	{ id = "incomum", nome = "Incomum", cor = rgb(80, 220, 100), chance = 25, precoBase = 750, rendaBase = 15, fx = "brilho" },
	{ id = "raro", nome = "Raro", cor = rgb(60, 150, 255), chance = 13, precoBase = 3000, rendaBase = 40, fx = "anel" },
	{ id = "epico", nome = "Épico", cor = rgb(170, 80, 255), chance = 7, precoBase = 12000, rendaBase = 100, fx = "coluna_roxa" },
	{ id = "lendario", nome = "Lendário", cor = rgb(255, 190, 40), chance = 3.5, precoBase = 60000, rendaBase = 300, fx = "coluna_dourada", avisoServidor = true },
	{ id = "mitico", nome = "Mítico", cor = rgb(255, 60, 140), chance = 1.2, precoBase = 250000, rendaBase = 800, fx = "raios", avisoServidor = true },
	{ id = "secreto", nome = "Secreto", cor = rgb(25, 25, 35), cor2 = rgb(0, 255, 230), chance = 0.29, precoBase = 1200000, rendaBase = 2000, fx = "escuridao", avisoServidor = true },
	{ id = "limitada", nome = "Edição Limitada", cor = rgb(255, 80, 200), arcoIris = true, chance = 0.01, precoBase = 5000000, rendaBase = 5000, fx = "arco_iris", avisoServidor = true, soEvento = true },
}
Config.R = {} -- id -> índice ("lendario" -> 5)
for i, r in ipairs(Config.RARIDADES) do Config.R[r.id] = i end

--- As 9 categorias de forma (CarFormas, etapa D).
Config.CATEGORIAS = { "popular", "sedan", "suv", "esportivo", "supercarro", "hipercarro", "corrida", "classico", "secreto" }

Config.ECONOMIA = {
	RENDA_EXPOENTE = 0.8, -- renda = RENDA_BASE[r] × f^0,8
	BONUS_RENDA_POR_NIVEL = 0.10, -- upgrade "Bônus de renda"
	BONUS_POR_NIVEL_JOGADOR = 0.02, -- +2% por nível do jogador
	NIVEL_MAX_BONUS = 50,
	COFRE_TICK = 1, -- s
	COLETA_AUTO = 15, -- s
	OFFLINE_MAX = 7200, -- s (2 h)
	OFFLINE_FATOR = 0.25,
	DINHEIRO_INICIAL = 250,
	CARRO_PRESENTE = "bolinha",
}

Config.UPGRADES = {
	VAGAS_INICIAIS = 6,
	VAGAS_MAX = 20,
	VAGA_CUSTO_BASE = 400, -- vaga n: 400 × 2,2^(n−7)
	VAGA_CUSTO_FATOR = 2.2,
	-- expansão: nível 0 = sem expansão (teto = VAGAS_INICIAIS); compra P, M, G nessa ordem
	EXPANSAO = { { nome = "P", custo = 25000, teto = 10 }, { nome = "M", custo = 750000, teto = 15 }, { nome = "G", custo = 20000000, teto = 20 } },
	-- portão: nível 0 = sem trava; níveis 1..5 comprados nessa ordem
	PORTAO = {
		{ custo = 2000, trava = 30 }, { custo = 15000, trava = 45 }, { custo = 80000, trava = 60 },
		{ custo = 400000, trava = 75 }, { custo = 2000000, trava = 90 },
	},
	PORTAO_RECARGA = 20, -- s entre uma trava e a próxima
	BONUS_RENDA_MAX = 10,
	BONUS_RENDA_CUSTO_BASE = 5000, -- 5.000 × 3^nivel
	BONUS_RENDA_CUSTO_FATOR = 3,
	ESCUDO_CUSTO_MIN = 1000, -- max(1.000, 120 × renda/s)
	ESCUDO_CUSTO_SEGUNDOS = 120,
	ESCUDO_DURACAO = 120,
	ESCUDO_RECARGA = 600,
	ILUMINACAO = { { id = "neon_azul", custo = 1000 }, { id = "neon_rosa", custo = 5000 }, { id = "neon_verde", custo = 15000 }, { id = "neon_ouro", custo = 50000 } },
	DECORACAO = {
		{ id = "vaso", custo = 1000 }, { id = "placa_neon", custo = 2000 }, { id = "cone", custo = 3000 }, { id = "pneus", custo = 5000 },
		{ id = "bandeira", custo = 8000 }, { id = "luminaria", custo = 12000 }, { id = "sofa", custo = 18000 }, { id = "maquina_refri", custo = 25000 },
		{ id = "estatua", custo = 40000 }, { id = "fonte", custo = 60000 }, { id = "trofeu_prata", custo = 80000 }, { id = "trofeu_ouro", custo = 100000 },
	},
}

Config.ROUBO = {
	DISTANCIA_MAX = 12, -- studs do carro
	TEMPO_BASE = 3, -- tempo segurando = 3 + 0,5 × r + 0,5 × nivelPortao
	TEMPO_POR_RARIDADE = 0.5,
	TEMPO_POR_PORTAO = 0.5,
	VELOCIDADE_CARREGANDO = 0.7, -- fração da velocidade normal
	PRAZO_ENTREGA = 60,
	GOLPES_DONO = 2,
	GOLPES_OUTRO = 3,
	PROTECAO_VITIMA = 45,
	MESMA_VITIMA = 120,
	RECARGA_SUCESSO = 20,
	RECARGA_FALHA = 10,
	PROTECAO_NOVATO = 600, -- s de tempo total de jogo
	TEMPO_MIN_PARA_ROUBAR = 60,
	VELOCIDADE_MAX = 16, -- studs/s a pé (WalkSpeed padrão); entrega: distância/tempo ≤ VELOCIDADE_MAX × FOLGA_VELOCIDADE
	FOLGA_VELOCIDADE = 1.3,
}

Config.ANTIABUSO = { REMOTOS_POR_SEGUNDO = 10 }

Config.ESTEIRA = { INTERVALO = 4, VELOCIDADE = 8, COMPRIMENTO = 300, MAX_UNIDADES = 10, ETIQUETA_HZ = 10 }

--- Garantia: passados PITY_LIMITE carros sem raridade ≥ PITY_RARIDADE no servidor, o próximo é dessa raridade ou acima.
Config.PITY = { LIMITE = 150, RARIDADE = 5 }

Config.GARAGEM = { QUANTIDADE = 8, VAGAS = 20 }

--- Eventos em rodízio. mult: multiplica a chance da raridade (o excesso sai do Comum); fixa: chance absoluta em %;
--- multCategoria: peso da categoria ao escolher o carro dentro da raridade; renda: multiplica a renda.
Config.EVENTOS = {
	INTERVALO = 1200, -- 20 min entre inícios
	DURACAO = 300,
	AVISO_ANTES = 30,
	PREMIO_RENDA_SEGUNDOS = 60, -- 60 × renda/s no tapete do evento
	LISTA = {
		{ id = "noite_supercarros", nome = "Noite dos Supercarros", multCategoria = { supercarro = 3, hipercarro = 3 }, premio = "renda" },
		{ id = "carros_secretos", nome = "Evento de Carros Secretos", mult = { [7] = 5 }, premio = "sorteio_secreto", chanceSorteio = 0.01 },
		{ id = "dinheiro_dobro", nome = "Dinheiro em Dobro", renda = 2, premio = "conquista", conquista = "chuva_de_grana" },
		{ id = "lendarios", nome = "Veículos Lendários", mult = { [5] = 3, [6] = 3 }, premio = "renda" },
		{ id = "concessionaria_especial", nome = "Concessionária Especial", fixa = { [8] = 0.5 }, premio = "insignia", insignia = "concessionaria_especial" },
	},
}

Config.XP = {
	COMPRA_POR_R = 10,
	ROUBO_POR_R = 25,
	IMPEDIR = 30,
	POR_MINUTO = 5,
	NIVEL_BASE = 100, -- XP acumulado para o nível L: 100 × L^1,6
	NIVEL_EXPOENTE = 1.6,
}

Config.CONQUISTAS = {
	"primeira_compra", "primeiro_roubo", "primeiro_epico", "primeiro_lendario", "primeiro_mitico", "primeiro_secreto",
	"dez_roubos", "dez_defesas", "garagem_cheia", "um_milhao", "todos_comuns", "carro_de_evento",
}

return Config

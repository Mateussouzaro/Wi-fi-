-- Roube um Carro: TODOS os números do jogo (design/brief.md; v2: design/brief-v2.md, seções no fim). Ajuste aqui,
-- nunca no código dos sistemas. CONTRATO v2 (G1.0): nomes das seções e campos congelados; valores são de ajuste.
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
	VAGAS_INICIAIS = 6, -- v1 (geometria da garagem da v1). v2: Config.BASES.VAGAS_INICIAIS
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

-- =====================================================================================================================
-- v2 (design/brief-v2.md, design/plan-v2.md). Story: ROUBE-V2-G1.0. Contas em Shared/Arremesso, Shared/Faixas e
-- Shared/Economia (tests/test_arremesso_regras.lua).
-- =====================================================================================================================

--- Recursos da v1 desligados na v2 (módulos preservados, não ligados). Main.server/Boot não iniciam o que for false.
Config.RECURSOS = { esteira = false, compra = false, rouboPvP = false, escudo = false, travaPortao = false }

--- As 10 bases da v2 (saguão). GARAGEM/UPGRADES.VAGAS_INICIAIS acima continuam sendo a garagem da v1 (8 garagens,
--- 6 vagas) até o G1a (MapBuilder/GarageBuilder) e o G3 (PlayerData/Upgrades/Economia.custoVaga) lerem daqui.
--- VAGAS_INICIAIS = 8: decisão do dono (2026-12-08). EXPANSAO_INICIAL: nível dado ao jogador novo (a v1 dava 1 = P).
Config.BASES = { QUANTIDADE = 10, VAGAS_INICIAIS = 8, EXPANSAO_INICIAL = 0, MAX_PECAS = 312 }

--- Mapa v2 (plan-v2 §1 e §5).
Config.MAPA_V2 = { MAX_PECAS = 15000, RESERVA_CHAO = 600, REDE_VAZIO_Y = -40, STREAM_TIMEOUT = 5, PRACA_BARRACAS = 7 }

--- Corredor: 10 faixas × 40 studs (Z 0 → 400), largura 60. Faixa = tier. pesos[r] por índice de raridade (soma 100).
--- pesosEvento: usado na faixa enquanto há evento ativo (só a faixa 10 tem: a Limitada só sai lá).
Config.CORREDOR = {
	FAIXAS = 10,
	FAIXA_COMPRIMENTO = 40,
	COMPRIMENTO = 400,
	LARGURA = 60,
	Z0 = 0, -- Z local do início do corredor (a linha de arremesso fica em Z0)
	REAPARECE = 45, -- s depois de levado
	RESERVA = 20, -- s em que o ponto fica reservado ao arremessador
	ENCAIXE_RAIO = 8, -- studs: ponto livre mais próximo
	RECARGA_FAIXA_CHEIA = 2, -- s
	BIOMAS = {
		{ id = "grama", nome = "Grama", pontos = 6, pesos = { [1] = 90, [2] = 10 } },
		{ id = "praia", nome = "Praia", pontos = 6, pesos = { [1] = 50, [2] = 50 } },
		{ id = "deserto", nome = "Deserto", pontos = 6, pesos = { [2] = 80, [3] = 20 } },
		{ id = "floresta", nome = "Floresta", pontos = 5, pesos = { [3] = 85, [4] = 15 } },
		{ id = "neve", nome = "Neve", pontos = 5, pesos = { [3] = 40, [4] = 60 } },
		{ id = "lava", nome = "Lava", pontos = 5, pesos = { [4] = 85, [5] = 15 } },
		{ id = "neon", nome = "Cidade neon", pontos = 5, pesos = { [5] = 90, [6] = 10 } },
		{ id = "doces", nome = "Doces", pontos = 4, pesos = { [5] = 40, [6] = 60 } },
		{ id = "cogumelos", nome = "Cogumelos", pontos = 4, pesos = { [6] = 90, [7] = 10 } },
		{ id = "espaco", nome = "Espaço", pontos = 4, pesos = { [7] = 100 }, pesosEvento = { [7] = 97, [8] = 3 } },
	},
}

--- Medidor e voo da chave: p(t) = 100 × (1 − |1 − 2·frac(t/CICLO)|); d = D_MIN + (p/100)^EXPOENTE × D_ALCANCE;
--- p ≥ PERFEITA_P → d + PERFEITA_BONUS; d ≤ D_MAX.
Config.ARREMESSO = {
	CICLO = 1.2,
	CICLO_TUTORIAL = 1.8,
	TUTORIAL_ARREMESSOS = 3,
	D_MIN = 10,
	D_ALCANCE = 390,
	EXPOENTE = 1.3,
	PERFEITA_P = 94,
	PERFEITA_BONUS = 15,
	D_MAX = 399,
	TOLERANCIA_TEMPO = 0.3, -- s: soltar(tCliente) aceito se |tCliente − agora| ≤ isto
	CHAVES_ATIVAS = 1,
	XP = 2,
}

--- Lona: cor = Config.RARIDADES[r].cor (cor2 no Secreto). Revelação dura REVELACAO s (o jogador já pode andar).
Config.LONA = { REVELACAO = 1.5 }

--- Pegar e carregar (Carregar.luau). Entrega válida se tempo ≥ distância / (VELOCIDADE_NORMAL × (1 + BONUS_TETO) × FOLGA).
Config.CARREGAR = {
	PEGAR_SEGURAR = 0.5,
	PEGAR_DISTANCIA = 8,
	ESCALA = 0.35,
	WALKSPEED = 14,
	VELOCIDADE_NORMAL = 16,
	BONUS_TETO = 0.45, -- bônus de velocidade somados, teto +45%
	FOLGA_VELOCIDADE = 1.3,
	XP_ENTREGA_POR_R = 10,
}

--- Dono (NPC): velocidade = VEL_BASE + VEL_POR_TIER × faixa (18..36).
Config.DONO = {
	DISTANCIA_CARRO = 6,
	AGGRO = 25,
	SUSTO = 1.5,
	VEL_BASE = 16,
	VEL_POR_TIER = 2,
	PEGA = 4,
	COLEIRA = 45,
	ATORDOA = 2,
	HZ = 10,
	MAX_PERSEGUINDO = 10,
}

--- Sniper da polícia: poleiros nos telhados das faixas 3, 6 e 9; cada um cobre as faixas [de, ate]. Faixa 1 sem sniper.
Config.SNIPER = {
	POLEIROS = { { faixa = 3, de = 2, ate = 4 }, { faixa = 6, de = 5, ate = 7 }, { faixa = 9, de = 8, ate = 10 } },
	LASER = 1.5,
	ATORDOA = 1.2,
	IMPULSO = 60,
	RECARGA = 6,
	IMUNE = 3,
	HZ = 10,
}

-- G2 (Story: ROUBE-V2-G2): ajustes do loop (arremesso, carga, dono, sniper) lidos pelos serviços e pelo cliente.
Config.LOOP = {
	LINHA_RAIO = 22, -- studs da marca de arremesso: o medidor só abre perto da linha
	MEDIDOR_MAX = 10, -- s: medidor aberto sem soltar expira
	ARREMESSO_RECARGA = 0.6, -- s entre um arremesso e o próximo
	VOO_VEL = 170, VOO_MIN = 0.7, VOO_MAX = 1.8, VOO_ALTURA = 0.22, -- voo da chave no cliente (altura = fração da distância)
	CAMERA_SEGURA = 0.8, -- s em que a câmera fica no pouso antes de voltar ao jogador
	CARRO_ALTURA = 4.6, -- studs acima da HumanoidRootPart: carro erguido sobre a cabeça
	ENTREGA_HZ = 10, -- conferências de entrega/velocidade por segundo
	DONO_VOLTA_VEL = 12, DONO_PRONTO = 2.5, DONO_VOLTA_MAX = 15, -- volta ao ponto: velocidade, raio de chegada, teto (s)
	SNIPER_CIMA = 0.35, -- fração vertical do empurrão do tiro
	ETIQUETA_DISTANCIA = 80, -- studs: etiqueta de raridade sobre a lona
}

--- Barracas da praça (7). venda = VENDA_SEGUNDOS × renda/s do carro. Rastros e pinturas: preço fixo.
Config.BARRACAS = {
	LISTA = { "vender", "fusao", "rastros", "bonus", "lanches", "pinturas", "robux" },
	VENDA_SEGUNDOS = 120,
	RASTROS = {
		{ id = "fumaca", custo = 2000 }, { id = "faisca", custo = 10000 }, { id = "folhas", custo = 50000 },
		{ id = "bolhas", custo = 150000 }, { id = "fogo", custo = 500000 }, { id = "neon", custo = 1500000 },
		{ id = "estrelas", custo = 5000000 }, { id = "arco_iris", custo = 20000000 },
	},
	PINTURAS = {
		{ id = "vermelho", cor = rgb(220, 50, 50), custo = 1000 }, { id = "azul", cor = rgb(50, 110, 230), custo = 5000 },
		{ id = "verde", cor = rgb(60, 190, 90), custo = 10000 }, { id = "roxo", cor = rgb(150, 70, 220), custo = 25000 },
		{ id = "dourado", cor = rgb(255, 190, 40), custo = 50000 }, { id = "preto", cor = rgb(30, 30, 38), custo = 100000 },
	},
	PINTURA_ALVOS = { "cerca", "vagas" },
}

--- Bônus da barraca: preço = max(PRECO_MIN, PRECO_R × R), R = renda/s total do jogador.
Config.BOOSTS = {
	velocidade = { mult = 0.30, duracao = 180, precoMin = 500, precoR = 60 },
	ima = { duracao = 300, precoMin = 400, precoR = 30 },
	renda2x = { mult = 2, duracao = 300, precoMin = 1500, precoR = 150 },
}

--- Lanches: um por vez (o novo substitui o atual), DURACAO s.
Config.LANCHES = {
	DURACAO = 60,
	LISTA = {
		pastel = { custo = 100, pulo = 0.40 },
		acai = { custo = 200, velocidade = 0.15 },
		cachorro_quente = { custo = 300, medidorLento = 0.25, janelaPerfeita = 10 }, -- janela perfeita p ≥ 100 − 10
		sorvete = { custo = 250, atordoamento = -0.40 },
	},
}

--- Fusão: ENTRADA carros da mesma raridade r → 1 sorteado de r+1 (r+1 ≤ MAX_RESULTADO). Taxa = TAXA_SEGUNDOS × rendaBase.
Config.FUSAO = { ENTRADA = 3, TAXA_SEGUNDOS = 60, MAX_RESULTADO = 7, XP = 25 }

--- Coleção (álbum de 36): completar uma raridade = insígnia + BONUS_POR_RARIDADE de renda permanente (teto TETO).
--- Decisão do dono (2026-12-08): +5% por raridade completa.
Config.COLECAO = { BONUS_POR_RARIDADE = 0.05, TETO = 0.40, XP_PRIMEIRO_MODELO = 50 }

--- Robux v2 (os ids ficam só em config/ids.json).
Config.ROBUX_V2 = { VAGAS_VIP = 4, PACOTE_DINHEIRO_R = 600, RENDA2X_PRODUTO = 900 }

-- =====================================================================================================================
-- Loja da praça (G3, Story: ROUBE-V2-G3; brief-v2 §4). Barracas.luau / Fusao.luau / UI BarracasUI e Colecao.
-- =====================================================================================================================
Config.LOJA = {
	RAIO_TAPETE = 4.5, -- studs (horizontal) do centro do tapete: pisou = abre a barraca
	RAIO_SAIR = 14, -- studs: mais longe que isto o painel fecha (cliente) e o servidor esquece o "em cima do tapete"
	DISTANCIA_COMPRA = 16, -- studs do tapete para comprar/vender/fundir (+ AntiAbuso.AJUSTES.FOLGA_DISTANCIA)
	PROMPT_DISTANCIA = 10,
	PASSO = 0.25, -- s entre passos do serviço (tapetes, buffs, ímã, rastro, pintura)
	PINTURA_REAPLICA = 2, -- s: repinta a base (uma vaga nova volta com a cor padrão)
	IMA_INTERVALO = 3, -- s entre coletas automáticas do ímã
	BOOST_ACUMULO_MAX = 3, -- comprar de novo soma a duração, até BOOST_ACUMULO_MAX × duração restante
	APLICAR_VELOCIDADE = true, -- false: o Carregar (G2) é o único a mexer no WalkSpeed/pulo
	PULO_ALTURA = 7.2, -- JumpHeight padrão do Roblox (pastel: × (1 + pulo))
	PULO_POTENCIA = 50, -- JumpPower padrão (× raiz(1 + pulo): a altura cresce com o quadrado)
	PACOTE_DINHEIRO_MIN = 5000, -- produto "Pacote de dinheiro" = max(MIN, ROBUX_V2.PACOTE_DINHEIRO_R × renda/s)
	RASTRO = { VIDA = 0.7, LARGURA = 1.4, ALTURA = 0.9 },
	RASTRO_CORES = {
		fumaca = { rgb(200, 200, 210), rgb(120, 120, 130) }, faisca = { rgb(255, 230, 90), rgb(255, 120, 30) },
		folhas = { rgb(120, 220, 90), rgb(40, 140, 60) }, bolhas = { rgb(150, 230, 255), rgb(255, 160, 230) },
		fogo = { rgb(255, 220, 60), rgb(255, 50, 20) }, neon = { rgb(0, 255, 230), rgb(140, 60, 255) },
		estrelas = { rgb(255, 255, 255), rgb(255, 210, 60) }, arco_iris = { rgb(255, 60, 60), rgb(60, 140, 255) },
	},
}

--- Barraca Robux (brief-v2 §4). preco = Robux mostrado; id SÓ em config/ids.json (0 = "Em breve", nada é vendido).
--- O escudo NÃO entra (roubo entre jogadores desligado: Config.RECURSOS.escudo = false).
Config.LOJA_ROBUX = {
	{ chave = "vagas_vip", tipo = "passe", preco = 199, icone = "🅿️" },
	{ chave = "ima_eterno", tipo = "passe", preco = 149, icone = "🧲" },
	{ chave = "chave_de_ouro", tipo = "passe", preco = 79, icone = "🔑" },
	{ chave = "dinheiro_dobro", tipo = "produto", preco = 49, icone = "💸" },
	{ chave = "pacote_dinheiro", tipo = "produto", preco = 99, icone = "💰" },
}

-- =====================================================================================================================
-- v3 (Story: ROUBE-V3-VOO): voo até a chave, sem dono NPC, um sniper só com cobertura. Só acréscimos (arquivo
-- compartilhado com o agente do mapa).
-- =====================================================================================================================

--- DonoNPC desligado na v3 (módulo preservado; Boot não o inicia). vooChave = o jogador voa até a chave.
Config.RECURSOS.donoNPC = false
Config.RECURSOS.vooChave = true

--- Voo do jogador até a chave (ServerStorage/Modules/VooChave + Shared/Voo): começa quando a chave pousa (duração do voo
--- da chave = Config.LOOP.VOO_*), dura DUR_MIN + dist × DUR_POR_STUD s (teto DUR_MAX), arco de altura
--- dist × ALTURA_FRACAO (entre ALTURA_MIN e ALTURA_MAX). Pousa a POUSO_RECUO studs do ponto, do lado da plataforma
--- (≤ Config.CARREGAR.PEGAR_DISTANCIA) e pega o carro sozinho (revelação da lona ali mesmo).
Config.VOO = {
	DUR_MIN = 1.2, DUR_MAX = 2.0, DUR_POR_STUD = 0.002, -- s; 400 studs = 2,0 s
	ALTURA_FRACAO = 0.18, ALTURA_MIN = 8, ALTURA_MAX = 45, -- studs
	POUSO_RECUO = 7, -- studs do ponto até onde os pés tocam (o carro tem 12,6 de comprimento)
	DECOLA = 0.15, POUSA = 0.85, -- fração do voo: pose de decolagem / de pouso
	INCLINACAO = 1.2, -- rad: corpo deitado para a frente no meio do voo (braços para a frente)
	RESPONSIVIDADE = 200, FORCA = 1e7, -- AlignPosition/AlignOrientation (rígidos)
	DESVIO_MAX = 10, -- studs fora do arco: o servidor recoloca o personagem (anti-trava)
	QUADRIL_R6 = 2, -- studs do chão à base da HumanoidRootPart quando HipHeight = 0 (R6)
	SONDA = 60, -- studs acima/abaixo do ponto para achar o chão do pouso
	GRUPO = "Voando", -- grupo de colisão que não colide com nada durante o voo
	FOV = 84, -- campo de visão da câmera durante o voo (cliente)
}

--- Sniper v3: UM poleiro (torre alta) cobre o corredor todo até ALCANCE studs do olho. Com a linha bloqueada (cobertura =
--- peça com colisão ou marcada COBERTURA_TAG) a mira some em PERDE s e a carga do laser zera.
Config.SNIPER.ALCANCE = 420 -- torre no fim (olho ~ (0, 29, 401)): cobre até a linha de arremesso; base e praça ficam fora (fora do corredor)
Config.SNIPER.PERDE = 0.6
Config.SNIPER.COBERTURA_TAG = "Cobertura"
Config.SNIPER.RAIOS_MAX = 6 -- peças sem colisão (decoração) atravessadas por tiro antes de desistir

-- =====================================================================================================================
-- Efeitos e animações (Story: ROUBE-BONITO-FX): só visual, só no cliente (StarterPlayerScripts/UI/Efeitos e Juice).
-- Tudo some sozinho (Debris + limpeza no passo) e há um teto de efeitos vivos para o celular. Só acréscimos.
-- =====================================================================================================================
Config.FX = {
	MAX_ATIVOS = 60, -- peças/emissores de efeito vivos ao mesmo tempo (o resto é ignorado)
	DISTANCIA = 220, -- studs: efeitos de outros jogadores só perto da câmera
	QUALIDADE = { alto = 1, medio = 0.7, baixo = 0.45 }, -- multiplicador de partículas por Graficos.nivel
	-- arremesso
	CHAVE_GIRO = 16, -- rad/s: a chave gira no ar
	CHAVE_BRILHO = 10, -- partículas de brilho por segundo na argola
	PERFEITO_FOV = 10, PERFEITO_FOV_T = 0.4, -- graus a mais e volta (s)
	PERFEITO_RAIOS = 12, PERFEITO_T = 0.7, PERFEITO_PULSO = 0.28, -- raios do estouro na tela, duração, clarão
	ANEL_RAIO = 14, ANEL_T = 0.5, -- anel de impacto no pouso da chave
	-- voo
	VOO_FOV_SOBE = 0.25, VOO_FOV_DESCE = 0.8, -- fração do voo: rampa do campo de visão até Config.VOO.FOV e volta
	NUVEM_INTERVALO = 0.09, NUVEM_TAM = 3.2, NUVEM_T = 0.7, -- nuvenzinhas atrás de quem voa
	CHOQUE_RAIO = 20, CHOQUE_T = 0.55, -- onda de choque no pouso
	TREMOR = 0.8, TREMOR_T = 0.35, -- studs e s do tremor da câmera no pouso
	SUAVIZAR = true, -- cada cliente redesenha o voo de TODOS pelo arco (atributos VooDe/VooAte/VooInicio/VooFim)
	-- revelação
	LONA_ONDA = 0.45, -- rad: a lona tremula enquanto voa
	FEIXES_MIN_R = 5, FEIXES = 4, FEIXE_ALT = 70, FEIXE_GIRO = 1.4, -- feixes de luz do Lendário para cima
	BRILHOS_BASE = 2, BRILHOS_POR_R = 1.5, -- partículas/s que ficam no carro carregado (por raridade)
	NOME_T = 3.2, -- s do nome do carro em 3D sobre a cabeça
	CAMERA_SEGURA = 0.7, -- s: a câmera segura no carro revelado (jogador local)
	-- carregar
	BALANCO_AMP = 0.5, BALANCO_FREQ = 9, BALANCO_INCLINA = 0.07, -- studs, rad/s, rad
	SUOR_TAXA = 5, -- gotas por segundo carregando
	POEIRA_PASSO = 0.28, POEIRA_VEL = 5, -- s entre poeirinhas de passo; velocidade mínima (studs/s)
	-- sniper
	LASER_DE = rgb(255, 225, 40), LASER_ATE = rgb(255, 25, 35), -- cor da carga: amarelo -> vermelho
	LASER_BRILHO = 1.6, -- largura (studs) do brilho do laser na carga cheia
	TRACO_T = 0.18, FAISCAS = 16, -- traço do tiro e faíscas do acerto
	FLASH_ACERTO = 0.35, -- transparência do clarão vermelho da tela no acerto
	VINHETA_MAX = 0.25, -- transparência mínima da vinheta vermelha (carga cheia)
	COBERTURA_RAIO = 26, -- studs: cobertura mais próxima ganha o brilho verde quando escondido
	-- entrega
	QUEDA_ALT = 16, QUEDA_T = 0.9, -- o carro cai na vaga e quica
	MOEDAS = 22, CONFETE = 40, POPUP_T = 2.6, -- moedas/confete e o "+$/s" em 3D
	-- barracas
	VORTICE_T = 1.4, VORTICE_PECAS = 10, VENDA_MOEDAS = 18, RASTRO_BRILHO_T = 1.2,
	-- personagem
	COMEMORA_T = 2.4, -- s do aceno/comemoração depois de entregar
}

return Config

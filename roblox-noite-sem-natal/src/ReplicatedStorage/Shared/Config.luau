-- NOITE SEM NATAL: todos os números de jogo (Story: NOITE-FATIA). Ajuste aqui, nunca no código.
-- Fonte do design: o pedido do dono (fatia vertical do Capítulo 1 "A Chegada", Região 1 "Vila do Natal").
local Config = {}

Config.RODADA = {
	MAX_JOGADORES = 3, -- a partida é de 1 a 3 (pedido do dono, NOITE-LOBBY); garantido pela sala do lobby + Partida.extras
	CONTAGEM = 10, -- s de contagem depois que a votação passa
	CONTAGEM_TODOS = 4, -- s quando todos votaram
	FRACAO_VOTOS = 0.5, -- fração mínima de votos "Começar" (arredonda para cima, mínimo 1)
	ESPERA_FIM = 14, -- s na tela de fim antes de voltar ao saguão
}

Config.JOGADOR = {
	ANDAR = 12, -- WalkSpeed
	CORRER = 21,
	ESTAMINA_MAX = 100,
	ESTAMINA_GASTO = 20, -- por s correndo
	ESTAMINA_VOLTA = 13, -- por s parado/andando
	ESTAMINA_ESPERA = 1.2, -- s sem correr antes de recuperar
	ESTAMINA_MIN = 12, -- precisa disto para voltar a correr depois de esgotar
	VEL_MOVENDO = 3, -- studs/s: abaixo disto está parado (não faz barulho)
}

Config.LANTERNA = {
	BATERIA_MAX = 100,
	GASTO = 1.0, -- por s ligada (100 s de luz)
	PILHA = 50, -- quanto uma pilha recarrega
	ALCANCE = 62, -- NOITE-MEDO: noite mais escura, cone mais longo e fechado (a lanterna importa mais)
	ANGULO = 46,
	BRILHO = 3.4,
	COR = { 255, 236, 200 },
	HALO = { ALCANCE = 20, ANGULO = 100, BRILHO = 0.45 }, -- segunda SpotLight larga e fraca (luz que vaza em volta do cone)
	PISCA_BATERIA = 20, -- abaixo disto (%) a luz falha de leve (cliente)
}

Config.CAIDO = {
	JANELA = 35, -- s para ser reanimado antes de "apagar" (vira espectador)
	SEGURAR = 3, -- s segurando o prompt para reanimar
	DIST = 9, -- distância máxima do reanimador
	ESTAMINA_VOLTA = 40, -- estamina ao levantar
	PROTECAO = 4, -- s em que o Sombra ignora quem acabou de levantar
}

Config.SOMBRA = {
	TICK = 0.1, -- IA a 10 Hz
	ESCALA = 0.86, -- v3: o rig tem ~12 unidades (~10,4 studs em pé; ~11 com o gorro); as portas têm 8,1
	VEL = { IDLE = 0, PATROL = 7.5, INVESTIGATE = 10.5, CHASE = 16, SEARCH = 8.5, RETURN = 9.5, STALK = 8, ARRANQUE = 23 },
	GIRO = 6, -- rad/s
	VISAO = {
		ALCANCE = 62, -- studs
		ALCANCE_LANTERNA = 105, -- lanterna ligada: visto de mais longe
		ANGULO = 120, -- cone total (graus)
		PERTO = 9, -- dentro disto, vê em 360° (com linha de visão)
		LANTERNA_360 = 30, -- a luz da lanterna é notada em 360° até aqui
		TAXA = 1.6, -- suspeita/s a curta distância
		TAXA_LANTERNA = 2.0, -- multiplicador com a lanterna ligada
		TAXA_CORRENDO = 1.4,
		ESQUECER = 0.35, -- suspeita/s que cai sem ver ninguém
		INVESTIGAR = 0.35, -- suspeita mínima que vira INVESTIGATE quando o alvo some
		ALTURA_OLHO = 6.4,
	},
	AUDICAO = { CORRER = 46, PORTA = 38, ITEM = 42, ESCONDERIJO = 26, ANDAR = 10, PAREDE = 0.55 },
	PERDER = 3.5, -- s sem ver o alvo na perseguição -> SEARCH
	PEGAR = 4.6, -- studs: alcance do bote
	PEGAR_PAUSA = 2.2, -- s parado depois de pegar alguém
	IDLE = { 2.5, 5.5 },
	INVESTIGAR_OLHAR = 3.5, -- s olhando em volta no ponto do barulho
	BUSCA = { DURACAO = 16, RAIO = 34, CHANCE = 0.4, CHANCE_VIU = 1.0, OLHAR = 2.6, MAX_ESCONDERIJOS = 3 },
	CHEGOU = 3.2, -- studs: chegou ao destino
	REPATH = 0.6, -- s entre recálculos na perseguição
	PRESO = { JANELA = 2.0, DIST = 1.2, TENTATIVAS = 3 },
	PORTA_DIST = 7,
	ENTRAR_CASA = 0.55, -- chance de a patrulha entrar numa casa
	LIMITE_Z_SUL = 188, -- nunca passa disto para o sul (saguão)
	-- agente do PathfindingService: sonda real (production/qa/noite-portas-sonda.json) achou 20/20 portas com 1,5/5 e só
	-- 6/20 com 2,2/7,2 (as portas têm 3,9-4,5 de vão; o navmesh é de 4 studs). O corpo passa agachado (AnimSombra).
	PATH = { RAIO = 1.5, ALTURA = 5, ESPACO = 5 },
	AGACHAR = { DIST = 4.2, MAX = 0.75 }, -- v3 (10,5 studs): dobra-se inteiro para passar nas portas de 8,1; -- studs da porta onde ele se curva; inclinação máxima (rad) do tronco
}

Config.RESPIRAR = {
	DURACAO = 5.5, -- s que o jogador precisa aguentar
	DURACAO_VIU = 7.5, -- se o Sombra viu o jogador se esconder
	ZONA = { 0.34, 0.66 }, -- faixa segura do medidor
	DERIVA = 0.55, -- quanto o medidor foge por s
	DERIVA_VIU = 0.8,
	SEGURAR = 0.9, -- quanto segurar o botão empurra por s
	FORA_MAX = 1.1, -- s fora da faixa = falhou
	FOLGA_REDE = 1.5,
}

Config.OBJETIVOS = { CHAVES = 3, PAGINAS = 3, DIST_PEGAR = 11, PILHAS = 4 }

Config.MEDO = {
	INTERVALO = { 38, 75 }, -- s entre eventos no começo
	INTERVALO_FIM = { 18, 36 }, -- quando a tensão chega ao máximo
	TENSAO_TEMPO = 720, -- s para a tensão subir só pelo tempo
	PESOS = { piscar = 4, risada = 2, porta = 3, silhueta = 2, sino = 2 },
	DIST_MIN = 35, -- eventos longe o bastante para não parecerem bugs
	DIST_MAX = 110,
}

Config.MUNDO = {
	X = { -200, 200 }, -- limites jogáveis
	Z = { -252, 246 },
	BORDA_FLORESTA = 64, -- floresta além do limite
	ALTURA_PAREDE = 80,
	PINHEIROS = 118,
	CHAO_SOB_PISO = -2, -- altura da coluna sob o piso térreo (superfície = h + 2 na sonda): a neve não cobre o assoalho
	ORCAMENTO_PARTES = 4200, -- log no Diagnostico; o smoke falha acima disto
}

-- Lobby e salas (Story: NOITE-LOBBY). Um lugar, dois modos (Shared/Modo): servidor público = lobby com 4 ônibus;
-- cada ônibus é uma sala de 1 a 3 que viaja junta para um servidor reservado (a partida). Números de rede/tempo:
-- a sala muda de estado no servidor a 10 Hz; o HUD recebe um evento só quando a sala muda (a contagem corre no
-- cliente a partir de `fim` no relógio do servidor), ~150 B por mudança por membro; a placa é texto replicado.
Config.SALAS = {
	N = 4, -- ônibus no lobby
	MAX = 3, -- jogadores por sala (e por partida)
	MIN = 1, -- sozinho também viaja
	CONTAGEM = 20, -- s de contagem quando o 1º entra
	ENTROU = 10, -- s: quem entra garante pelo menos isto de contagem (estende, não reinicia: ninguém prende a sala entrando e saindo)
	CHEIA = 5, -- s: sala cheia (3/3) parte em no máximo isto
	TRAVA = 20, -- s travada esperando o Roblox levar os jogadores; vencida com gente aqui = falhou
	REPETIR = 8, -- s de contagem depois de uma viagem que falhou
	TENTATIVAS = 3, -- chamadas de TeleportAsync/ReserveServer antes de desistir
	ESPERA_TENTATIVA = 1.5, -- s entre tentativas (dobra a cada uma)
	REENTRAR = 2, -- s depois de sair antes de poder entrar de novo (anti-spam da placa)
	TICK = 0.1, -- s: verificação das zonas dos ônibus
	LIMITE_ACOES = 8, -- pedidos/s por jogador no lobby
}
Config.PARTIDA = {
	ESPERA_CHEGADA = 20, -- s esperando a sala inteira chegar; depois começa com quem chegou
	CONTAGEM = 3, -- s de "Começando em..." quando a sala chegou
	VOLTA_AUTO = 15, -- s na tela de resultado antes de voltar ao lobby sozinho
	VOLTA_REPETIR = 10, -- s entre novas tentativas de voltar ao lobby
}

-- "Pegou" (Story: NOITE-PEGOU): o Sombra agarra, levanta, morde (máscara da mandíbula) e o corpo se desfaz em pedaços
-- (estilo clássico do Roblox, sem sangue nem gore). Depois a regra de sempre: CAÍDO (colegas reanimam) no lugar onde caiu.
Config.PEGOU = {
	AGARRAR = 0.7, -- s: estica o braço direito, agarra e levanta a vítima até o peito
	MORDER = 1.1, -- s: vira a vítima para a máscara, troca para a mandíbula e morde
	SOLTAR = 0.7, -- s: corte para preto, o corpo se desfaz e cai
	TIMEOUT = 4.0, -- s: trava de segurança, a sequência nunca passa disto
	MAO = { 0.7, 9.9, -5.4 }, -- ponto da mão direita no espaço do modelo (sem escala; v3 medido no rig: sombra_pose.py)
	MASCARA = { 0.3, 9.55, -2.6 }, -- centro da máscara no espaço do modelo (sem escala): a vítima olha para ela
	SOLTAR_DIST = 3.2, -- studs à frente dos pés do Sombra onde o corpo cai
	RESTOS = 8, -- s até os pedaços sumirem
	IMPULSO = 12, -- studs/s dos pedaços ao se desfazer
	ESPIRITO = 0.6, -- transparência do corpo caído depois de devorado (volta ao normal ao levantar)
	PAUSA = 0.6, -- s parado depois de soltar, antes de voltar à IA
	TELA = 2.0, -- s da tela "O SOMBRA TE PEGOU"
	ZOOM = { DIST = 2.4, TEMPO = 0.35 }, -- câmera da vítima: studs na frente da máscara; s do corte
	TREMOR = { VITIMA = 0.06, PERTO = 0.03, RAIO = 80, DURACAO = 0.8 }, -- rad de tremor da câmera; colegas sentem até RAIO studs
	CORACAO_PARADO = 4.5, -- s em que o coração da vítima fica em silêncio
}

-- NOITE-MEDO: diretor de tensão (Shared/Diretor, servidor, por partida). Tensão 0..100 pelos pesos abaixo; ciclo
-- CALMA -> TENSAO -> SILENCIO -> PICO -> ALIVIO com recargas: nunca há sustos em sequência. Escala com o progresso
-- (chaves/páginas): calma mais curta, assombrações mais frequentes, limiar do pico mais baixo.
Config.DIRETOR = {
	PESOS = { DIST = 38, VISTO = 14, PERSEGUICAO = 30, SOZINHO = 10, PROGRESSO = 14, SEM_SUSTO = 12 }, -- soma > 100 (satura)
	PERTO = 12, LONGE = 95, -- studs: proximidade do Sombra (1 em PERTO, 0 em LONGE)
	SEM_SUSTO_MAX = 100, -- s sem nenhum evento para o peso SEM_SUSTO encher
	SUBIR = 0.8, DESCER = 0.12, -- fração/s com que o valor segue o alvo (sobe rápido, desce devagar)
	CALMA = { 28, 46 }, CALMA_FIM = { 12, 22 }, -- s de calma (começo / progresso 1)
	TENSAO_MAX = { 75, 45 }, -- s máximos de construção antes do pico (começo / fim)
	LIMIAR_PICO = { 70, 52 }, -- tensão que dispara o pico (começo / fim)
	LIMIAR_SUSTO = 40, -- tensão mínima para um susto oportuno (página pega, janela)
	SILENCIO = { 2.5, 4 }, -- s de silêncio antes do pico
	PICO = 9, -- s de pico (lua vermelha); dura enquanto houver perseguição
	ALIVIO = { 16, 26 }, -- s de alívio (sem eventos, tensão cai)
	EVENTO = { 10, 17 }, EVENTO_FIM = { 5, 9 }, -- s entre assombrações na TENSAO (começo / fim)
	RECARGA_GLOBAL = 4, -- s mínimos entre quaisquer dois eventos
	RECARGA = { luzes = 26, bonecos = 40, boneca = 34, caixinha = 45, porta = 22, radio = 50, telhado = 28, estrela = 120, sino_falso = 26,
		risada = 32, silhueta = 40, sussurro = 18, correntes = 36, treno = 60, brinquedo = 38, vigiar = 55 },
	PESOS_EVENTO = { luzes = 3, bonecos = 2, boneca = 2, caixinha = 2, porta = 3, radio = 2, telhado = 3, estrela = 1, sino_falso = 3,
		risada = 1, silhueta = 1, sussurro = 3, correntes = 2, treno = 1, brinquedo = 2, vigiar = 2 },
	SUSTOS = { normal = 1, alta = 2 }, -- sustos (jumpscares) por partida
	SUSTO_INTERVALO = 150, -- s mínimos entre dois sustos
	SUSTO_INICIO = 75, -- s de partida antes do 1º susto possível
	OPORTUNIDADE = 8, -- s: janela do susto depois de pegar uma página
	ESPREITA_CHANCE = 0.6, -- chance de o Sombra espreitar alguém em cada fase de TENSAO
	ARRANQUE = { CHANCE = 0.5, MAX = 2 }, -- arrancada no começo de uma perseguição do pico (rara, com aviso)
	ALTA = { RITMO = 0.75, LIMIAR = 8 }, -- "Intensidade do medo: Alta": intervalos x0,75 e limiar do pico -8
}
-- espreitar (STALK), aparições e sustos (NOITE-MEDO)
Config.ESPREITA = {
	MIN = 20, MAX = 46, -- studs do jogador onde ele fica espreitando
	OLHAR_COS = 0.8, -- cos do ângulo entre a câmera do jogador e o Sombra para contar como "olhando" (~37°)
	DURACAO = { 18, 32 }, -- s de uma espreita
	PERTO = 9, -- studs: o jogador chegou perto demais -> perseguição
	LUZ = 14, -- studs: evita pontos iluminados (postes/luzes acesas)
	RECALC = 1.0, -- s entre escolhas do ponto
	TELEGRAFO = 0.9, -- s parado rasgando a máscara com o sino acelerado antes da arrancada
	ARRANQUE = 1.3, -- s da arrancada (VEL.ARRANQUE)
	LEMBRAR = 0.9, -- chance de checar o último esconderijo usado numa busca
	RONDA_LEMBRA = 0.35, -- chance de a ronda passar pela casa do último esconderijo
	VIGIAR = 4.0, -- s máximos na janela
	SOME_VISTO = 0.4, -- s depois de visto até sumir
	SUSTO_ATRAS = 3.0, -- studs atrás do jogador
	SUSTO_ESPERA = 7, -- s esperando o jogador se virar
	SUSTO_MOSTRA = 0.7, -- s visível depois do susto
	JANELA_DIST = 9, -- studs de uma janela para a oportunidade de susto "bate na janela"
	DECOY = { MIN = 34, MAX = 56, ABERTURA = 0.7 }, -- sino falso: do lado oposto ao Sombra (abertura em rad)
}
Config.SOMBRA.ESPREITA = Config.ESPREITA -- a IA (SombraIA) recebe Config.SOMBRA
Config.SOMBRA.LEMBRAR = Config.ESPREITA.LEMBRAR
-- atmosfera no cliente (NOITE-MEDO)
Config.ATMOSFERA = {
	FOV = 70, FOV_PERTO = 61, FOV_DIST = 40, -- FOV encolhe quando ele está a menos de FOV_DIST
	GEADA_DIST = 24, -- geada nas bordas da tela abaixo disto
	CORACAO_DIST = 55,
	NEVOA = { 0.04, 0.22 }, -- densidade extra da Atmosphere (tensão 0 / 100)
	DESSATURAR = -0.45, FRIO = { 190, 210, 255 }, -- ColorCorrection extra com tensão 100
	RESPIRAR = 0.0035, -- rad da oscilação da câmera (respiração)
	ABAFAR = { ALTO = -24, MEIO = -10, BAIXO = 2 }, -- dB do EqualizerSoundEffect escondido
	CAIXINHA_DIST = 60, -- studs: a caixinha desafina e desacelera com o Sombra a menos disto
}
-- câmera em primeira pessoa (NOITE-CAMERA, "a câmera fica desestabilizando"): efeitos calculados do zero a cada quadro,
-- aplicados UMA vez depois da câmera do Roblox e removidos antes do próximo quadro (nunca acumulam). Shared/Camera.efeitos.
Config.CAMERA = {
	NIVEIS = { normal = 1, baixo = 0.5, desligado = 0 }, -- configuração "Balanço da câmera"
	PADRAO = "baixo",
	BOB = 0.07, BOB_LADO = 0.035, -- studs de balanço andando (vertical / lateral) no nível Normal
	BOB_CORRER = 1.3, -- multiplicador correndo
	BOB_VEL = 16, -- studs/s em que o balanço chega ao máximo
	BOB_SUAVE = 6, -- 1/s: o balanço entra e sai suave (sem tranco ao parar/andar)
	PASSO = 4.2, -- studs entre passos (o ritmo do balanço e o som dos passos)
	RESPIRAR = 0.0012, -- rad (quase invisível); x(1 + tensão) e correndo x1,5
	FOV = 70, FOV_APERTO = 6, FOV_DIST = 30, -- graus a menos (máx.) com ele a menos de FOV_DIST studs
	FOV_SUAVE = 3, -- 1/s
	TREMOR_MAX = 0.035, -- rad: teto do tremor de eventos (o "pegou" perto, susto)
	TRANCO = 0.06, TRANCO_FOV = 5, TRANCO_DUR = 0.45, -- o susto: inclina e aperta e some depressa
	TRANSICAO = 0.4, -- s: troca de câmera (esconderijo/pegou/caído -> primeira) sem salto
	-- vinheta vermelha de perigo: só perto de verdade (invisível com ele longe)
	VINHETA = { LONGE = 38, PERTO = 8, MAX = 0.75, CACA = 0.2, CACA_DIST = 45 },
}

-- NOITE-SOMBRA-V3: a presença do Sombra (Shared/Presenca + AnimSombra + Sombra.client). Só corpo, luz e som: a IA, a
-- detecção e as velocidades NÃO mudam (o rastejar é troca de postura na mesma velocidade da perseguição).
Config.PRESENCA = {
	-- espasmos "stop-motion": a cabeça/dedos pulam para um ângulo, seguram e voltam de estalo (s entre eles; rad)
	TIQUE = { MIN = 1.2, MAX = 5.0, MIN_CACA = 0.7, MAX_CACA = 2.4, DUR = { 0.08, 0.24 }, CABECA = 0.38, DEDOS = 0.55, OMBRO = 0.18 },
	ESTATUA = { CHANCE = 0.55, DUR = { 3.0, 7.5 }, INTERVALO = { 4.0, 10.0 } }, -- parado: perfeitamente imóvel e volta de uma vez
	INCLINAR = { MAX = 1.5, TEMPO = 2.4, DIST = 45, COS = 0.5 }, -- rad (~86°) ao te observar; s para chegar; studs; cone dele
	TORTO = 0.2, -- rad: o pescoço quebrado de sempre
	TAMBORILAR = { VEL = 6.5, AMP = 0.4 }, -- toques/s e rad das garras tamborilando parado
	-- perseguição de quatro: decide uma vez por perseguição (depois do aviso), levanta perto ou depois de MAX s
	RASTEJAR = { CHANCE = 0.45, MIN_DIST = 24, LEVANTAR = 13, MAX = 9, BOB = -3.6 },
	SUSSURRO = { RAIO = 20, VOL = 0.5, COS_VISTO = 0.6 }, -- studs; volume máx; cone da câmera em que ele conta como visto
	-- "ele está olhando": depois de correr, ao olhar para trás ele está parado sob um poste apagado; na próxima olhada sumiu
	OLHAR = { CORRIDA = 2.0, JANELA = 4.0, DIST = { 38, 90 }, ATRAS_COS = 0.3, CHANCE = 0.3, RECARGA = 70, MAX = 2, DUR = 16,
		SOME = 0.4, DIST_SOMBRA = 45 },
	LUZ = {
		OLHOS = { COR = { 255, 22, 16 }, ALCANCE = 6, BRILHO = 2.0, CACA = 3.2 }, -- Neon + PointLight pequena (não ilumina o corpo)
		MASCARA = { COR = { 255, 70, 40 }, ALCANCE = 3.5, BRILHO = 0.8 }, -- rachaduras "acendem" na luz da lanterna
		CONTORNO = { COR = { 150, 176, 224 }, TRANSP = 0.88 }, -- aro frio da lua: silhueta contra a névoa (Highlight)
		LANTERNA = { PISCAR = 0.3, ALCANCE = 1.0 }, -- brilho mínimo (fração) ao piscar; fração do Range da lanterna
	},
	SONS = { RESPIRAR = 0.6, CORRENTES = 0.3, ESTALO = 0.9, DEDOS = 0.4, AVISO = 1.2, ROLL = { 6, 70 } },
}

return Config

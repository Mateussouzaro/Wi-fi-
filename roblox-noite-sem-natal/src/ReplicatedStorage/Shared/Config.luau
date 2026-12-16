-- NOITE SEM NATAL: todos os números de jogo (Story: NOITE-FATIA). Ajuste aqui, nunca no código.
-- Fonte do design: o pedido do dono (fatia vertical do Capítulo 1 "A Chegada", Região 1 "Vila do Natal").
local Config = {}

Config.RODADA = {
	MAX_JOGADORES = 4,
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
	ALCANCE = 48,
	ANGULO = 58,
	BRILHO = 2.4,
	COR = { 255, 236, 200 },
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
	ESCALA = 0.86, -- o rig tem 9,8 studs com o gorro; as portas têm 8,1
	VEL = { IDLE = 0, PATROL = 7.5, INVESTIGATE = 10.5, CHASE = 16, SEARCH = 8.5, RETURN = 9.5 },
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
	AGACHAR = { DIST = 3.2, MAX = 0.32 }, -- studs da porta onde ele se curva; inclinação máxima (rad) do tronco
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

-- "Pegou" (Story: NOITE-PEGOU): o Sombra agarra, levanta, morde (máscara da mandíbula) e o corpo se desfaz em pedaços
-- (estilo clássico do Roblox, sem sangue nem gore). Depois a regra de sempre: CAÍDO (colegas reanimam) no lugar onde caiu.
Config.PEGOU = {
	AGARRAR = 0.7, -- s: estica o braço direito, agarra e levanta a vítima até o peito
	MORDER = 1.1, -- s: vira a vítima para a máscara, troca para a mandíbula e morde
	SOLTAR = 0.7, -- s: corte para preto, o corpo se desfaz e cai
	TIMEOUT = 4.0, -- s: trava de segurança, a sequência nunca passa disto
	MAO = { 0.7, 5.4, -3.0 }, -- ponto da mão direita no espaço do modelo (sem escala): peito, à frente
	MASCARA = { 0, 7.0, -1.2 }, -- centro da máscara no espaço do modelo (sem escala): a vítima olha para ela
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

return Config

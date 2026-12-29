-- Config: TODOS os números do LAST BUS num lugar só (Story: LASTBUS-BASE). Distâncias em studs, tempos em segundos.
-- 1 "quilômetro" do jogo = 400 studs. x = frente da estrada, z = direita, y = altura.
local C = {}

C.NOME = "LAST BUS"
C.SUBTITULO = "Abasteça. Sobreviva. Não deixe ninguém para trás."
C.KM = 400
C.MAX_JOGADORES = 12

-- destinos --------------------------------------------------------------------------------------------------------------
-- curta = treino até o abrigo provisório do km 10; longa = a viagem inteira. VEL: velocidade do Devorador pela posição DELE (km);
-- LONGE: mais longe que isto do ônibus ele aperta o passo, para não sair do horizonte
C.VIAGENS = {
	curta = { ABRIGO = "abrigo", LITROS_KM = 4, DESGASTE_KM = 6.5, LONGE = 1900, VEL = { { km = -99, v = 14 }, { km = 5, v = 16.5 }, { km = 8, v = 20 } } },
	longa = { ABRIGO = "refugio", LITROS_KM = 2, DESGASTE_KM = 1.6, LONGE = 3000, VEL = { { km = -99, v = 14 }, { km = 5, v = 16.5 }, { km = 8, v = 20 }, { km = 12, v = 21 }, { km = 25, v = 22 },
		{ km = 40, v = 23 }, { km = 55, v = 24 }, { km = 70, v = 25 }, { km = 85, v = 26 }, { km = 95, v = 28 } } },
}

-- terminal: as salas ----------------------------------------------------------------------------------------------------
-- Uma plataforma = uma sala = um ônibus. O servidor do terminal recebe mais gente que uma viagem; cada sala viaja para um servidor só dela.
C.SALAS = {
	QUANTAS = 8, -- plataformas do terminal (a peça 3D tem oito baias)
	MAX = C.MAX_JOGADORES,
	PADRAO = 4, -- tamanho sugerido ao criar
	TRAJETOS = { "curta", "longa" }, TRAJETO = "longa", -- destinos que o anfitrião escolhe (C.VIAGENS) e o que já vem marcado
	CONTAGEM = 5, -- o anfitrião mandou partir
	CHEIA = 10, -- lotou: sai sozinha depois disto, se ninguém cancelar
	JA = 3, -- viagem de uma pessoa só
	TRAVA = 45, -- o Roblox tem este tempo para levar a turma; depois a sala reabre
	PARADO = 150, -- anfitrião sem mexer em nada com gente esperando: passa a vez
	AMIGO_VALE = 60, -- segundos que a resposta "são amigos?" do Roblox fica guardada
	CODIGO_VALE = 150, -- segundos que um código vale na lista que os terminais dividem; quem tem sala aberta renova
	CODIGO_ESPERA = 1.5, -- entre uma tentativa de código e outra: ninguém varre os números
	VOLTA_JUNTO = 2.5, -- no fim da viagem, quem escolhe o terminal quase junto volta para o mesmo servidor
	ESPERA_TURMA = 25, -- no servidor da viagem, quanto se espera por quem ainda está chegando
}

-- partida -------------------------------------------------------------------------------------------------------------
C.PARTIDA = {
	SIRENE_SOZINHA = 120, -- na rodoviária, o tornado começa a andar sozinho depois deste tempo com gente no lugar
	FIM_TELA = 28, -- resultado na tela antes de voltar para a rodoviária sozinho
	PARADO_SAIU = 45, -- motorista sem mexer em nada (e o ônibus parado fora de parada) perde o volante
	GALAO_PERTO = 420, -- sem diesel na estrada: galão mais longe que isto não conta, aparece outro na beira da pista
	DESTINO = "curta", -- viagem marcada quando ninguém escolheu (testes; no jogo o Boot marca C.SALAS.TRAJETO)
	OBJETIVO_DIESEL = 20, -- litros que a primeira parada pede
	DIESEL_FOLGA = 1.15, DIESEL_RESERVA = 3, -- as outras pedem o que falta para chegar à seguinte, com esta folga
	PORTAO_SEGURA = 45, -- segundos que o portão do túnel do km 10 segura o Devorador, contados de quando ele encosta
	PORTAO_CEDE = 12, -- aviso antes de o portão arrebentar
	PORTAO_SEGUNDOS = 7,
	PORTAO_AUTOMATICO = 14, -- com todo mundo dentro, fecha sozinho depois disto
}

-- ônibus --------------------------------------------------------------------------------------------------------------
C.ONIBUS = {
	VMAX = 62, -- studs/s com motor original
	VMAX_RE = 16,
	ACEL = 11.5, -- arranque
	FREIO = 34,
	FREIO_MOTOR = 2.2,
	ARRASTO_LIN = 0.035,
	ARRASTO_LATERAL = 5.5, -- quanto a carroceria resiste a escorregar de lado
	GIRO_RAIO = 46, -- raio mínimo em baixa velocidade
	GIRO_LATERAL = 27, -- aceleração lateral máxima na curva (limita o giro em alta velocidade)
	GIRO_SUAVE = 3.4, -- quão depressa o volante responde
	VENTO_GIRO = 0.006, -- quanto uma rajada também gira o ônibus
	MOLA = 9.0, -- suspensão: frequência (rad/s)
	AMORTECE = 0.85,
	RESSINCRONIZA = 0.35, -- rad: se a física discordar do rumo guardado, vale a física
	INCLINA_CURVA = 0.030,
	INCLINA_FREIO = 0.018,
	KMH = 1.32, -- studs/s -> km/h do painel
	MARCHAS = { { ate = 11, forca = 1.0 }, { ate = 22, forca = 0.86 }, { ate = 35, forca = 0.68 }, { ate = 49, forca = 0.5 }, { ate = 64, forca = 0.38 } },
	DENSIDADE = 0.7,
	-- diesel
	TANQUE = 100,
	DIESEL_INICIAL = 22,
	LITROS_PARADO = 0.018, -- por segundo com o motor ligado
	GALAO = 20,
	-- estado das peças: 100 = perfeito, 0 = quebrado
	DANO_BATIDA = 1.1, -- por stud/s acima do limiar
	BATIDA_LIMIAR = 16,
	PNEU_FURADO_VMAX = 0.55,
	MOTOR_RUIM_VMAX = 0.5,
	TEMP_NORMAL = 82,
	TEMP_FERVE = 118,
	PORTA_VMAX = 6, -- acima disto as portas não abrem; embarcar correndo é permitido até EMBARQUE_VMAX
	EMBARQUE_VMAX = 11,
	PORTA_ABERTA_VMAX = 9, -- com a porta aberta o ônibus só rasteja: dá para pular dentro correndo
	CAPOTA_BATIDA = 38, -- perda de velocidade numa batida só que pode tombar o ônibus
	CAPOTA_CHANCE = 0.4,
	DESVIRAR = 14, -- segundos-pessoa de empurrão para desvirar
	MOTOR_INICIAL = 72,
	PNEU_INICIAL = 85,
	BATERIA_INICIAL = 80,
	BATERIA_FAROL = 0.05, -- por segundo com o farol aceso e o motor desligado
	AGUA_INICIAL = 48, -- filtro de água do ônibus
	CURATIVOS_INICIAL = 3,
	ESTOQUE_INICIAL = { agua = 2, comida = 2, atadura = 1 }, -- lanche que já está no ônibus: cozinheiro e médico têm serviço na primeira perna
	ESTOQUE_POR = 3, -- e mais uma água e uma comida a cada tantas pessoas além da primeira
	TORQUE = 6e7, -- quanto a direção segura a carroceria
	RESPOSTA = 20,
	VALIDA_VMAX = 95, -- o servidor desfaz movimento acima disto
	BUZINA_DUPLA = 1.2, -- duas buzinadas dentro deste tempo = chamada
}

-- direção automática: quem dirige só acelera e freia (Shared/Caminho e o Piloto do aparelho) ------------------------------------
C.PILOTO = {
	HORIZONTE = 312, -- até onde o caminho é planejado, em studs
	HORIZONTE_MIN = 224, -- falta menos que isto: planeja mais
	CAMADAS = 5, -- passos do plano por quadro da física, para a conta não pesar no celular
	CONFERE_S = 0.15, -- de quanto em quanto tempo olha se algo caiu no caminho
	FREADA = 9.5, -- freada contada para parar no lugar marcado
	TUNEL = 34, -- onde o ônibus para dentro do túnel, depois do portão
	PRESO_S = 1.2, -- com o pé embaixo e sem sair do lugar: dá ré sozinho até ter espaço
	ESTACIONOU = 45, -- parou com o freio de mão a menos disto do lugar marcado: vale como parada feita
	GENTE_V = 5, GENTE_PARA = 32, GENTE_ATE = 170, -- gente a pé na frente: até GENTE_PARA studs do centro do ônibus já se está a GENTE_V
	RUMO_DE = 90, RUMO_LONGE = 1100, RUMO_ATE = 34, -- a escolha da bifurcação aparece depois de sair da rodoviária (nas outras, a esta distância) e fecha um pouco antes da divisão
	PARADA_DE = 640, PARADA_ATE = 150, RESGATE_ATE = 95, -- parar ou seguir: de quanto até quanto antes do lugar
	RAJADA_V = 26, RAJADA_FAIXA = 42, RAJADA_MIN = 0.22, -- em pista livre, acima desta velocidade o vento de lado vence parte do volante automático
	RAJADA_LIVRE = 14, RAJADA_JUSTO = 7, RAJADA_APERTO_V = 36, RAJADA_CHEGA = 2.2, RAJADA_SAI = 2.5, -- com menos espaço que isto do lado para onde o vento empurra, ele segura firme, chega para o
	-- outro lado e alivia o pé
}

-- O Devorador ---------------------------------------------------------------------------------------------------------
C.TORNADO = {
	INICIO = -1500, -- studs atrás do marco zero
	LONGE_FATOR = 1.7, -- quanto aperta o passo quando fica longe demais (Config.VIAGENS: VEL e LONGE)
	RONDA = 12, -- quanto passa do ônibus antes de parar em cima dele
	RAIO_NUCLEO = 62, -- dentro disto ninguém fica de pé
	RAIO_VENTO = 340, -- começa a empurrar gente
	RAIO_DANO = 210, -- começa a machucar o ônibus
	DANO_ONIBUS = 5.5, -- por segundo, encostado no núcleo
	DANO_PESSOA = 9,
	RAIO_ESTRAGO = { 420, 260, 130, 20 }, -- distância (ao longo da estrada) em que cada estágio de destruição acontece
	AVISO_ETA = 60, -- Última chamada
	CHAMADA_CRITICA = 25,
}

-- perigos da estrada: quando o ônibus passa de `s`, um dos `tipos` é sorteado. Todos avisam antes e têm uma saída ------------
C.PERIGOS = {
	{ s = 520, tipos = { "rajada" }, forca = 0.6 },
	{ s = 1130, tipos = { "raio", "vaca" } },
	{ s = 1480, tipos = { "rajada", "vaca", "raio" }, forca = 0.75 },
	{ s = 2090, tipos = { "granizo" } },
	{ s = 2330, tipos = { "rajada" }, forca = 1 },
	{ s = 2560, tipos = { "raio", "carro" } },
	{ s = 2790, tipos = { "vaca", "carro" } },
	{ s = 3080, tipos = { "rajada" }, forca = 1.15 },
	{ s = 3230, tipos = { "raio" } },
	{ s = 3420, tipos = { "carro", "granizo" } },
	{ s = 3560, tipos = { "apagao" } },
	{ s = 3620, tipos = { "rajada", "raio" }, forca = 1.3 },
	-- região 2: campo aberto (as boiadas têm lugar marcado no mapa: C.BOIADA)
	{ s = 4330, tipos = { "rajada" }, forca = 0.9 },
	{ s = 4640, tipos = { "vaca", "raio" } },
	{ s = 5190, tipos = { "poeirao" } },
	{ s = 5570, tipos = { "rajada", "raio" }, forca = 1 },
	{ s = 5930, tipos = { "tornadinho" } },
	{ s = 6330, tipos = { "rajada", "carro" }, forca = 1.1 },
	{ s = 7330, tipos = { "granizo", "raio" } },
	{ s = 7590, tipos = { "rajada" }, forca = 1.2 },
	{ s = 7860, tipos = { "poeirao", "tornadinho" } },
	{ s = 8540, tipos = { "raio", "carro" } },
	{ s = 8800, tipos = { "tornadinho" } },
	{ s = 9110, tipos = { "granizo", "poeirao" } },
	{ s = 9330, tipos = { "rajada" }, forca = 1.35 },
	{ s = 9500, tipos = { "raio", "carro" } },
}
C.PERIGO = {
	AVISO = 3, -- segundos entre o aviso e o golpe
	AVISO_ESPECIALISTA = 3, -- a mais, com meteorologista a bordo
	AVISO_MAX = 8, -- somando quem mais avisa (sobreviventes)
	RAJADA = 17, -- aceleração lateral, studs/s²
	RAJADA_DUR = 2.2,
	GRANIZO_DUR = 13,
	GRANIZO_VEL = 42, -- acima disto o granizo amassa e fura pneu
	GRANIZO_DANO = 1.6, -- por segundo
	GRANIZO_FURA = 0.05, -- chance por segundo
	GRANIZO_PESSOA = 2.2,
	ATRASO = 90, -- sorteio de posição para cada partida, em studs
	TENTA_POSTES = 5, -- quantos postes experimenta até achar um que caia sem fechar a estrada
}
-- boiada: espera no acostamento em lugares marcados do mapa; atravessa quando o ônibus chega perto. A buzina abre caminho (Shared/BoiadaRegra)
C.BOIADA = {
	POR_VIAGEM = 2, -- em quantos dos lugares marcados ela aparece
	BOIS = { 6, 8 }, -- mínimo e máximo
	VEL = 5.2, VARIA = 1.6, CORRE = 17, -- studs/s andando e assustados
	FICA = 32.5, -- lateral em que esperam (a cerca fica em 39,5 e o asfalto acaba bem antes)
	DISPARA = 215, DISPARA_V = 3.1, -- começam a atravessar a esta distância, mais tantos segundos de estrada na velocidade do ônibus
	BUZINA = 430, -- de até onde escutam a buzina: mais longe que o aviso, para valer desde a primeira buzinada
	SEGURA = 17, -- depois do susto, quem não tinha entrado na pista espera isto (dá para o ônibus chegar e passar)
	DANO = 5, FREIA = 0.45, -- bater num boi: amassa a frente e perde velocidade (o boi foge)
}
-- poeirão: cortina de poeira. Devagar e de farol aceso não acontece nada
C.POEIRAO = { DUR = 11, VEL = 34, VEL_FAROL = 52, DANO = 0.9, FURA = 0.03 } -- dano por segundo: três poeirões sem tirar o pé custam um terço do casco
-- tornado menor: atravessa a estrada na frente do ônibus. É só esperar passar (Shared/TornadinhoRegra)
C.TORNADINHO = { ALCANCE = 150, VEL = 30, RAIO = 26, NA_FRENTE = 330, DANO = 7, EMPURRA = 15, ZIGUE = 16 }

-- serviço que a parada pede além do diesel ------------------------------------------------------------------------------
-- radiador: a mangueira solta depois da entrada da região 2. Até a parada o motor aguenta; saindo de lá sem água, ele ferve e o ônibus anda menos
C.RADIADOR = {
	DEPOIS = 330, -- studs depois do começo da região
	LITROS = { 30, 40, 50, 50, 60, 60, 80, 80, 80, 100, 100, 100 }, -- pelo tamanho do grupo
	BALDE = 10, GARRAFA = 5, MANGUEIRA = 6, -- litros por balde, por garrafa e por segundo de mangueira
	PERDE_VMAX = 0.45, -- seco de tudo, o ônibus perde este tanto da velocidade
	CALOR = 36, -- graus a mais no painel
	MANGUEIRA_ALCANCE = 46, -- da torre até a traseira do ônibus
}

-- sobrevivência (0 a 100) ---------------------------------------------------------------------------------------------
C.VIDA = {
	FOME_INICIAL = 70,
	SEDE_INICIAL = 65,
	ENERGIA_INICIAL = 100,
	FOME_POR_S = 0.075,
	SEDE_POR_S = 0.10,
	AVISO = 35,
	CRITICO = 15,
	DANO_ZERADO = 1.1, -- vida por segundo com fome ou sede zeradas
	REGENERA = 0.55, -- vida por segundo com fome e sede acima do aviso
	SANGRA = 0.7,
	CORRE_GASTA = 7.5,
	CORRE_CARGA = 5, -- a mais, carregando peso
	DESCANSA = 9,
	DESCANSA_SENTADO = 16,
	SOLO_CONSUMO = 0.7, -- sozinho gasta menos
	CAIDO_SEGUNDOS = 50, -- caído, tempo até o vento levar para o próximo ponto de resgate
	CAIDO_SOLO = 6, -- sozinho levanta depois disto (uma vez por trecho)
	LEVANTA_VIDA = 35,
}
C.ANDAR = { NORMAL = 16, CORRE = 22, CARGA = 11.5, CARGA_CORRE = 14.5, AMIGO = 9, FRACO = 10.5 }
C.DENTRO = { ANDA = 9.5, CORRE = 12.5, CARGA = 7, FRACO = 6, ENVIA = 1 / 12 } -- andando no corredor do ônibus; ENVIA = intervalo entre os avisos de posição
C.MOCHILA = 4
C.MOCHILA_EXPLORADOR = 6
C.ALCANCE = 9 -- distância máxima para usar qualquer coisa
C.FOLGA = 5 -- tolerância do servidor

-- câmera (só no aparelho) -----------------------------------------------------------------------------------------------
C.CAMERA = {
	ATRAS = { dist = 33, alto = 13.5, mira = 7, volta = 2.2, perto = 20, longe = 52 }, -- motorista, por fora
	CABINE = { x = -3.7, y = 8.75, z = -18.55, fov = 76, volta = 1.4 },
	DENTRO = { dist = 6.8, alto = 1.9, perto = 0.5, longe = 9, caixa = { 5.55, 5.3, 10.35, -22.2, 22.4 } }, -- caixa: |x|, y mín., y máx., z mín., z máx.
	ASSISTE = { dist = 46, alto = 20 },
	FOV = 70, FOV_CORRIDA = 7, -- a mais, em velocidade máxima
	TOQUE = 0.0068, MOUSE = 0.0052, CONTROLE = 2.6, -- rad por pixel / por segundo
	TREME = { TORNADO = 0.55, BATIDA = 1.1, MOTOR = 0.012, CAI = 2.4 }, -- studs e segundos
}

-- sobreviventes das paradas (quem são: Shared/GenteDados; o que fazem: ServerStorage/Modules/Sobreviventes) ------------------------------------
C.GENTE = {
	POR_PARADA = 2, GRUPO = 6, -- quantos esperam em cada parada; a partir de GRUPO jogadores, um a mais
	MAX = 6, -- a bordo ao mesmo tempo (o cachorro não conta): sempre sobra banco para os 12 jogadores
	APARECE = 420, -- studs antes da parada em que passam a existir
	ALCANCE = 11, ANDA = 13, LARGA = 80, -- para conversar; studs/s até o ônibus; distância do ônibus em que desistem
	SOBE = 7.5, -- studs/s nos degraus e no corredor
	COME = 150, FALTAS = 2, TENTA = 20, -- segundos entre refeições; refeições perdidas até ir embora; nova tentativa com fome
	PAPO = { 38, 70 }, SILENCIO = 4, -- segundos entre conversas soltas; entre duas falas quaisquer
	COMECO = 12, MAGOA = 60, -- segundos entre subir e a primeira ajuda; quem foi revistado à toa demora isto a mais
	TRAZ = { zefa = { "comida" }, bento = { "agua", "coxinha" }, socorro = { "atadura", "atadura" }, tiao = { "sucata", "sucata" }, abdias = { "correia" }, valdo = { "agua" }, iris = { "coxinha" }, genival = { "galao" } },
	CAFE = { DURA = 110, GASTA = 0.45 }, PRATOS = 2, COZINHA = 9, -- Dona Zefa: café em cada parada (segundos em que correr cansa só esta fração); pratos a mais; segundos para cozinhar sozinha
	CURA = { CADA = 14, VIDA = 20, ABAIXO = 85, LEVANTA = 6 }, -- Socorro
	OFICINA = { CADA = 8, MOTOR = 6, MOTOR_ATE = 85, CASCO = 2, CASCO_ATE = 70 }, -- Seu Tião
	AVISO = { abdias = 2.5, caramelo = 1.5 }, -- segundos a mais antes de cada perigo (vale o maior)
	FURTO = { CADA = 60, COMECO = 25, MAX = 5 }, TROCA = { "agua", "comida" }, -- Valdo; o que ele dá por uma sucata depois de pego
	LATARIA = { CADA = 5, PARADO = 3, PARADO_ATE = 85, ANDANDO = 1, ANDANDO_ATE = 60 }, CONFISSAO = { "remedio", "atadura" }, -- Nunes
	PREVISAO = 28, -- Íris
	DIESEL = 0.9, -- Genival: fração do consumo
	ESCONDIDO = { S = 8960, DESVIO = 24, ITENS = { "galao", "comida", "agua", "sucata" } }, -- o que ele guardou na beira da estrada
	ACHADOS = { "agua", "comida", "sucata", "remedio", "coxinha" }, -- Bento, uma vez por parada: dois do que mais falta
	CARINHO = { CADA = 45, VIDA = 6 }, -- Caramelo
	REENCONTRO = { VIDA = 20, XP = 30 }, -- a avó e o neto no mesmo ônibus: vale para a equipe toda
}

-- resgate -------------------------------------------------------------------------------------------------------------
C.RESGATE = {
	RAIO_PARADA = 46, -- o ônibus parado a esta distância do sinalizador recolhe
	VEL = 9,
	ESPERA = 8, -- segundos no rádio antes de aparecer no próximo ponto
	AJUDA_RADIO = 22, -- intervalo da ajuda pelo rádio
}

-- experiência ---------------------------------------------------------------------------------------------------------
C.XP = {
	KM = 12, CHEGOU = 150, RESGATE = 60, ABASTECE = 35, CONSERTA = 30, CURA = 25, COZINHA = 15, ITEM = 4, ULTIMO = 40, EQUIPE_COMPLETA = 80, ACOLHE = 15, SOBREVIVENTE = 40,
	-- nível n custa 80·(n-1)² no total
	nivel = function(xp) return math.floor(1 + math.sqrt(math.max(0, xp) / 80)) end,
	para = function(n) return 80 * (n - 1) * (n - 1) end,
}

-- frases rápidas do pedido --------------------------------------------------------------------------------------------
C.FRASES = { "VOLTA PRO ÔNIBUS!", "ACHEI DIESEL!", "PRECISO DE AJUDA!", "FALTA UM!", "PODE IR!" }
C.FRASE_INTERVALO = 1.5

-- detalhe de longe ------------------------------------------------------------------------------------------------------
-- até quantos studs se desenha uma malha, por raiz da área dela, em cada qualidade (leve, média, alta). 40 = some com uns 160 pixels numa tela de 720
C.DETALHE = { 19, 40, 90 }

-- som -------------------------------------------------------------------------------------------------------------------
C.SOM = {
	COMPRESSOR = { LIMIAR = -14, RAZAO = 5, ATAQUE = 0.01, SOLTA = 0.15 },
	ABAFA = { MEDIO = -5, AGUDO = -17 }, -- a rua ouvida de dentro do ônibus fechado, em dB
	MAX = { 24, 34, 48 }, -- sons ao mesmo tempo por qualidade (leve, média, alta)
	MIN_DIST = 12,
	VARIA = 0.05,
	MOTOR = { LENTA = 640, MAXIMA = 2600, TOM = { motor_lento = 640, motor_giro = 1680 } }, -- giros por minuto; TOM = giro da gravação
	TORNADO = { LONGE = 1800, PERTO = 170 }, -- distância em que o ronco começa e em que está no máximo
	PASSO = { ALCANCE = 60, PASSADA = 4.4, MEU = 0.65 },
	RADIO_FOLGA = 5, -- segundos calado entre duas falas do rádio
}

return C

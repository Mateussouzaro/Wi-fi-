-- FACELESS: todos os números do jogo (Story: FACELESS-SISTEMAS). Ajuste aqui, nunca no código. Medidas em studs e segundos.
-- Os do monstro e das salas partem dos valores já provados em jogo no projeto anterior (agente 1,5/5 atravessou 20 de 20 portas).
local Config = {}

Config.RODADA = { MAX = 4, MIN = 1, ESPERA_CHEGADA = 25, INTRO = 9, VOLTA_AUTO = 25, VOLTA_REPETIR = 10 }

Config.JOGADOR = {
	ANDAR = 10, CORRER = 18, AGACHADO = 5.5, CAIDO = 2.4, -- WalkSpeed
	PULO = 5, -- JumpHeight
	ALTURA_AGACHADO = -1.7, -- CameraOffset ao agachar
	FOLEGO_MAX = 100, FOLEGO_GASTO = 16, FOLEGO_VOLTA = 13, FOLEGO_ESPERA = 1.1, FOLEGO_MIN = 18, FOLEGO_PULO = 8,
	VEL_MOVENDO = 2, -- abaixo disto está parado (não faz barulho)
	VIDA_MAX = 100, VIDA_VOLTA = 1.4, VIDA_ESPERA = 18, -- recupera por s depois de tantos s sem apanhar
	VEL_MAX = 34, -- studs/s: acima disto por vários tiques o servidor devolve o jogador (anti-teleporte)
	FUNDO = -40, FORA_Y = -80, NASCER_MAX = 40, -- abaixo de FUNDO caiu do mapa e volta ao último chão firme; FORA_Y = onde fica o corpo de quem só assiste; NASCER_MAX = s até soltar quem espera o hotel ficar pronto
}

Config.LANTERNA = {
	BATERIA_MAX = 100, GASTO = 0.62, RECARGA = 40, ALCANCE = 58, ANGULO = 48, BRILHO = 3.2, COR = { 255, 238, 206 },
	HALO = { ALCANCE = 18, ANGULO = 100, BRILHO = 0.4 }, PISCA = 18,
}

Config.CAIDO = { PROTEGIDO = 1.2, JANELA = 45, SEGURAR = 4, DIST = 8, VIDA_VOLTA = 50, PROTECAO = 5, SEGUNDO_FOLEGO = 1, SEGUNDO_S = 6, -- sozinho levanta uma vez
	-- renascimentos da loja: INFINITO_S = s até quem tem o infinito levantar; ULTIMA_S = com todos no chão, quanto a partida espera por alguém que queira
	-- usar um; ULTIMA_COMPRA = a espera (uma vez por queda) de quem abriu a janela de compra do Roblox
	INFINITO_S = 8, ULTIMA_S = 14, ULTIMA_COMPRA = 30 }

-- prender a respiração enquanto ele revista: ar dura AR_S segundos, volta em VOLTA_S; soltar mais que FOLGA segundos entrega
Config.RESPIRAR = { AR_S = 7, VOLTA_S = 8, MIN = 0.3, AVISO = 1.1, DURACAO = { 2.4, 4.2 }, FOLGA = 0.6, VAZIO = 1.6 }

Config.INVENTARIO = { BATERIAS = 3, FUSIVEIS = 3 } -- quanto cabe

Config.INTERAGIR = { DIST = 11, CHAVE = 0.3, GERADOR = 3.2, FUSIVEL = 0.35, COLOCAR = 0.8, GRAVACAO = 0.4, ALAVANCA = 0.2, DOC = 0.2, MOVEL = 0.5, LIMITE = 25 } -- s segurando; ações/s aceitas

Config.CAPITULO = {
	GERADORES = 2, GRAVACOES = 3, CODIGO = 3, -- fusíveis: um por zona de HotelDados.ZONAS
	GRAVACAO_S = 9, -- duração de cada fita na tela
	ELEVADOR_ESPERA = 12, -- s depois do código até a cabine descer (ou logo que todos os vivos entrarem)
	ELEVADOR_FECHA = 1.6, ELEVADOR_DESCE = 7, ELEVADOR_VOLTA = 9, -- s: grade fechando, descida, até a cabine voltar para quem ficou
	PORTAO_S = 14, PORTAO_SOLO = 9, PORTAO_VOLTA = 0.35, PORTAO_PROVOCA = 0.35, -- s segurando para abrir (sozinho é mais curto); fração/s que fecha solto; a partir daqui ele vem
	APAGA_DEPOIS = 2.4, -- s entre pegar a chave e a luz cair
	FUGA_S = 60, -- s para os outros saírem depois do primeiro
	SAIDA_X = 141,
	FALA_S = 6.5,
}

-- dificuldade: multiplicadores sobre os números daqui
-- imita = no saguão o reflexo falso também pisca a lanterna, só que tarde demais
Config.DIFICULDADES = {
	hospede = { ordem = 1, vel = 0.92, audicao = 0.85, visao = 0.85, dano = 50, bateria = 0.8, baterias = 12, busca = 0.75, recompensa = 1 },
	insone = { ordem = 2, vel = 1, audicao = 1, visao = 1, dano = 60, bateria = 1, baterias = 9, busca = 1, recompensa = 1.5 },
	pesadelo = { ordem = 3, vel = 1.08, audicao = 1.2, visao = 1.15, dano = 100, bateria = 1.25, baterias = 6, busca = 1.25, recompensa = 2.2, imita = true },
}
Config.DIFICULDADE_PADRAO = "hospede"

Config.MONSTRO = {
	TICK = 0.1, ALTURA = 10, GIRO = 5.5,
	VEL = { OCULTO = 0, IDLE = 0, PATROL = 7, INVESTIGATE = 9.5, CHASE = 15.9, SEARCH = 8, RETURN = 8.5, FINGIR = 7, FUNDO = 0, ESPIAR = 0, RASTEJAR = 3.2, DUTO = 4.2, ARRANQUE = 20 },
	VISAO = { ALCANCE = 52, ALCANCE_LANTERNA = 86, AGACHADO = 0.6, ANGULO = 116, PERTO = 6.5, LANTERNA_360 = 20, TAXA = 1.5, TAXA_LANTERNA = 1.7, TAXA_CORRENDO = 1.35, ESQUECER = 0.35, INVESTIGAR = 0.35, ALTURA_OLHO = 7.4 },
	AUDICAO = { ANDAR = 11, CORRER = 40, AGACHADO = 0, PULO = 20, PORTA = 24, PORTA_QUIETA = 8, ITEM = 14, GERADOR = 120, TECLADO = 80, ELEVADOR = 200, PORTAO = 200, ALARME = 160, PANELA = 46, ESCONDERIJO = 18, GRADE = 28, DUTO = 24, PAINEL = 30, VIDRO = 46, REVIVER = 16, PAREDE = 0.6, ANDAR_DIFERENTE = 0.55, SALA_ALTURA = 8 },
	-- PEGAR_LADO: braço esticado por cima do móvel, só quando não cabe onde a pessoa está. RENTE: quem some de vista a menos de DIST dele não o
	-- engana: na mesma sala ele ouve onde está (até PERDER), em outra só por S segundos
	PERDER = 3.4, PEGAR = 4.4, PEGAR_LADO = 7.6, RENTE = { DIST = 9, S = 1 }, PEGAR_PAUSA = 2.6, REACAO = 0.35, IDLE = { 2, 4.5 }, INVESTIGAR_OLHAR = 3.2,
	BUSCA = { DURACAO = 15, RAIO = 30, CHANCE = 0.3, CHANCE_VIU = 1, POR_USO = 0.22, CHANCE_MAX = 0.9, OLHAR = 2.4, MAX_ESCONDERIJOS = 3 },
	LEMBRAR = 0.9, -- peso, na ronda, de cada vez que um esconderijo foi usado: ele passa lá e revista
	FINGIR = { CHANCE = 0.45, DURACAO = { 7, 13 }, DIST = { 12, 26 }, VOLTA = 5, CERTEZA = 0.35 }, -- finge que foi embora: passos que se afastam, espera calado, volta a VOLTA studs/s e revista com CERTEZA a mais
	CHEGOU = 3, REPATH = 0.5,
	-- sem sair do lugar por JANELA s: pula o ponto a menos de PERTO studs ou refaz a rota, até TENTATIVAS vezes; depois é "sem caminho"
	PRESO = { JANELA = 0.5, PERTO = 2.2, TENTATIVAS = 3 },
	PORTA_DIST = 6.5, PORTA_PAUSA = 0.85, PORTA_PAUSA_CACA = 0.4,
	LUZES = { ALCANCE = 45, PASSO = 0.16, SEGUNDOS = { 5, 9 }, RECARGA = 22, CHANCE_RONDA = 0.12 }, -- apaga, uma depois da outra, as luzes do trecho onde está
	FUNDO = { MIN = 26, MAX = 70, SEGUNDOS = 6, VISTO = 1.1, PERTO = 18 }, -- aparição no fundo do corredor
	-- porta entreaberta: DIST do jogador à porta, VAO = quanto do vão ele precisa enxergar; ABRE = fração da folha, LONGE = distância dele à porta
	-- quando está na frente dela (a folha abre para o jogador) ou atrás
	ESPIAR = { PERTO = 9, VISTO = 1.4, SEGUNDOS = { 6, 10 }, DIST = { 8, 34 }, VAO = 0.8, FRENTE = { ABRE = 0.5, LONGE = 2 }, ATRAS = { ABRE = 0.5, LONGE = 4 }, ENTREABRE_S = 1.8 },
	-- passagem de manutenção: s de preparo quando já começa lá dentro, s lá dentro, espera pela boca livre; peso na ronda e recarga; DIST do jogador à boca
	-- quando é o diretor que pede; LIVRE = ninguém mais perto da saída que isto; FRENTE e FUNDO = pontos na frente da porta e dentro do buraco
	RASTEJAR = { PREPARO = 2.4, DENTRO = { 4, 8 }, ESPERA = 6, MAX = 9, PESO = 1.2, RECARGA = 70, DIST = { 16, 48 }, LIVRE = 11, FRENTE = 5, FUNDO = 8, PORTA_S = 0.9 },
	-- alguém na ventilação. PERTO: a até tantos studs de uma boca ele se ajoelha nela e enfia o braço (BOCA s, alcança BRACO studs, pega depois de REACAO s);
	-- mais fundo, ou com a chance ENTRA depois do braço, entra por outra ponta, a LONGE studs ou mais de quem está lá dentro, e só se essa pessoa ainda
	-- tiver por onde sair (VEL.DUTO é sempre menor que JOGADOR.AGACHADO). PEGA: alcance lá dentro; SENTE, OUVE: a que distância percebe quem está parado
	-- e quem se mexe; FRENTE, AJOELHA: quanto antes da parede para e se ajoelha; GRADE, GRADE_S: a que distância e em quanto tempo arranca a grade;
	-- ANDANDO, DENTRO: s até desistir; PESO e RECARGA da travessia na ronda; BARULHO: força de um som na sala que o faz largar a boca
	DUTO = { PERTO = 14, BOCA = { 3, 4.5 }, BRACO = 6, REACAO = 0.7, ENTRA = 0.75, LONGE = 20, PEGA = 5.4, SENTE = 8, OUVE = 45, FRENTE = 5, AJOELHA = 1.2,
		GRADE = 3, GRADE_S = 0.8, ANDANDO = 40, DENTRO = 70, PESO = 0.5, RECARGA = 110, BARULHO = 0.45 },
	PATH = { RAIO = 1.5, ALTURA = 5, ESPACO = 5, CUSTO_PORTA = 1.5, LADOS = 6 }, -- LADOS: quantos lugares vizinhos ele tenta quando não cabe no ponto
	-- corpo sólido (Shared/Colisao): cilindro de RAIO studs, dos pés + DEGRAU aos pés + ALTO. Os ombros têm 1 stud de cada lado. DEGRAU: a escada sobe
	-- 0,7 por stud, e a beira do patamar a 1,6 dos pés não pode segurar (nenhum móvel tem o tampo entre 0,9 e 1,4)
	-- PASSADA: anda em pedaços deste tamanho para nada ficar no meio; ENCOSTA: em linha reta, o corpo precisa caber até a tantos studs da pessoa
	CORPO = { RAIO = 1.1, ALTO = 7.5, DEGRAU = 1.25, PASSADA = 0.45, ENCOSTA = 2.5 },
	-- rota própria (Modules/Rotas): abaixo de FOLGA studs de espaço cada stud custa até 1 + APERTO vezes mais (o meio do corredor deixa os braços livres);
	-- MOLE = custo a mais por cima de entulho, a menos de MOLE_RAIO dele; LADO = até onde procura um lugar vizinho quando não cabe no ponto; a mais de CHEGA
	-- dele, parou "ao lado" (PEGAR_LADO)
	ROTA = { FOLGA = 2.7, LARGO = 3, APERTO = 2.5, APERTO_CACA = 0.4, MOLE = 7, MOLE_RAIO = 0.4, LADO = 9, CHEGA = 2 },
	AGACHAR = { DIST = 4.6 }, -- perto de uma porta ele se dobra para caber no vão
	MOLA = 14, -- quão rápido o corpo do cliente segue o do servidor
}

-- corpo dele no aparelho (Shared/AnimMonstro, MonstroVisual): passada em studs, quão rápido cada pose assenta, joelho no meio do passo (graus)
-- ventilação (HotelDados.DUTOS): só se anda agachado. GRADE_*: s segurando para tirar a grade; SOLEIRA: a menos disto de uma boca aberta quem está
-- agachado não levanta; ALTURA: CameraOffset lá dentro (o vão tem 4,5)
Config.DUTO = {
	GRADE_FORA = 1.4, GRADE_DENTRO = 0.5, GRADE_S = 0.9, SOLEIRA = 1.6, ALTURA = -2.9, DICA = 2.6, AVISO = 6, -- DICA: a esta distância da boca quem está de pé lê "agache-se"
}
-- passagens secretas e o laboratório. *_SEGURAR: s segurando o botão; *_S: s do movimento. TANQUE: ESPERA s depois de ler o caderno, todos a LONGE
-- studs ou mais e ninguém olhando (OLHAR = cosseno do meio cone); SILENCIO entre o estouro e os passos; PEGADA = comprimento de cada decalque
Config.SEGREDO = {
	PAINEL_SEGURAR = 1, PAINEL_S = 3.6, FUNDO_SEGURAR = 0.6, FUNDO_S = 1.3,
	TANQUE = { ESPERA = 5, LONGE = 9, OLHAR = 0.35, SILENCIO = 1.6, PASSOS_S = 8, PEGADA = 7 },
}

Config.CORPO_MONSTRO = {
	PASSO = 4.1, PASSO_CORRENDO = 6.2, CORRE = { 9.5, 13 }, SEGUE = 9, SEGUE_RAPIDO = 20, JOELHO = 24, JOELHO_CORRENDO = 44, SOBE = 0.14, VOO = 0.35, -- VOO = quanto do pé no ar é descontado correndo (o resto é o salto da passada)
	AGACHAR = { TRONCO = 13, PESCOCO = -8, JOELHO = 22 }, RASTEJO = { PASSO = 1.25, BRACO = 20, PERNA = 14, OLHO = 5, DUTO = 1.7, OLHO_DUTO = 2.9, TATEIA = { OMBRO = 7, BRACO = 9, COTOVELO = 26, MAO = 22, DEDO = 24 } }, OLHAR_MAX = 62, TIQUE = { 5, 14 }, LONGE = 70, MIRA = 0.86, SUSTO = { S = 1.05, DIST = 3.5, ENGOLE = 1.9, PERTO = 1.15, FOV = 48, LUZ = { BRILHO = 1.7, ALCANCE = 9, COR = { 255, 226, 208 } } }, -- a câmera começa a DIST da garganta, avança ENGOLE e nunca passa de PERTO; LUZ = sem ela, no breu, só os dentes apareceriam
	-- ENCOSTO (Shared/Encosto): braços, cabeça e coluna param no que é sólido. ALCANCE = até onde a mão chega; FOLGA = espessura de cada parte (FLOR = o rosto
	-- aberto); ENTRA e SAI = velocidade (1/s) com que se desvia e com que volta à animação; VAO = perto de uma porta os braços se fecham até caber
	ENCOSTO = { CORPO = { DEGRAU = 0.5, ALTO = 10 }, ALCANCE = 6.4, FOLGA = { BRACO = 0.18, OMBROS = 0.85, PEITO = 0.5, CABECA = 0.55, FLOR = 0.85 }, TORNOZELO = 0.35, ENTRA = 45, SAI = 9,
		VAO = { DIST = 7, LADO = 1.4 }, LONGE = 70 }, -- LONGE = a esta distância de quem olha, não vale a conta
	-- rosto: mola de abrir e de fechar, quanto abre na caçada, fenda enquanto procura, tremor e ondulação (graus) das pétalas abertas, atraso (s) de cada uma
	FLOR = { MOLA = 190, FREIO = 15, MOLA_FECHA = 46, FREIO_FECHA = 14, CACA = 0.94, FENDA = 0.09, TREMOR = 0.022, ONDA = 5, ATRASO = { LD = 0, RD = 0.05, G = 0.06, L = 0.11, R = 0.16, U = 0.22 } },
}

-- diretor de tensão: calma -> tensão -> pico -> alívio; nunca dois sustos colados
Config.DIRETOR = {
	PESOS = { DIST = 38, PERSEGUICAO = 34, VISTO = 12, SOZINHO = 10, PROGRESSO = 16, SEM_EVENTO = 12 }, PERTO = 12, LONGE = 90, SEM_EVENTO_MAX = 90,
	SUBIR = 0.8, DESCER = 0.12, CALMA = { 24, 40 }, CALMA_FIM = { 10, 18 }, TENSAO_MAX = { 70, 40 }, LIMIAR_PICO = { 68, 50 }, PICO = 10, ALIVIO = { 14, 22 },
	EVENTO = { 11, 18 }, EVENTO_FIM = { 6, 10 }, RECARGA_GLOBAL = 4,
	RECARGA = { luzes = 24, fundo = 55, telefone = 80, porta = 26, passos = 24, elevador = 60, batidas = 34, tv = 45, sussurro = 22, gerador = 70, carro = 600, espiar = 50, passagem = 110,
		panelas = 70, monta_carga = 150, lavadora = 120, lencois = 90, cozinha = 80, cadeira = 60, piano = 95 },
	PESOS_EVENTO = { luzes = 3, fundo = 3, telefone = 2, porta = 3, passos = 3, elevador = 1, batidas = 2, tv = 1, sussurro = 3, gerador = 1, carro = 6, espiar = 4, passagem = 3,
		panelas = 3, monta_carga = 4, lavadora = 4, lencois = 6, cozinha = 5, cadeira = 5, piano = 2 }, -- estes só com alguém no cômodo
	ALARME_S = 7, -- quanto o alarme do carro toca
	MIN_JOGADOR = 30, -- s de partida antes da primeira aparição
	-- restaurante, cozinha e lavanderia. MONTA: s subindo e s com a folha aberta. VULTO: a silhueta atrás do lençol (studs de quem vê, studs atrás do pano, s até
	-- sumir). CADEIRA: studs que ela se afasta da mesa, distância mínima de quem está na sala. JANTAR: studs da porta em que as vozes começam, da mesa em que calam
	COMODOS = {
		PANELA_CAI = 0.25, MONTA = { SOBE = 6.5, ABERTA = 9 }, LAVADORAS = { "lavadora_1", "lavadora_3" }, LAVA_S = 11, VULTO = { DIST = { 7, 28 }, ATRAS = 1.5, S = 10, PANO = 8 },
		CADEIRA = { AFASTA = 1.3, LONGE = 7 }, PIANO = { ALCANCE = 90, S = 1.5 },
		JANTAR = { PORTA = 9, MESA = 8, S = { 4, 6 }, ALCANCE = 60, MESAS = { "mesa_1", "mesa_2", "mesa_3", "mesa_4", "banquete" } },
	},
}

Config.VOZ = { HZ = 5, PISO = 0.012, NIVEIS = { 0.03, 0.09, 0.2 }, RAIO = { 12, 26, 42 }, REPETE = 0.35 } -- só um nível 0-3 sai do aparelho, nunca áudio; REPETE = quem continua falando confirma a cada tantos segundos

-- megafone: grátis e de todos, no saguão e na partida (Shared/MegafoneRegra, Modules/Megafone, cliente Megafone e Eco)
Config.MEGAFONE = {
	FRASES = { "alo", "aqui", "corre", "socorro", "vem", "sirene" }, -- na ordem dos botões
	RAIO = { alo = 90, aqui = 90, corre = 100, socorro = 110, vem = 130, sirene = 170 }, -- até onde ELE ouve cada uma (studs, antes das paredes)
	VOZ = { 45, 75, 110 }, -- falando no microfone com ele erguido, por nível de volume
	ESPERA = { FRASE = 2.6, SIRENE = 14, DEPOIS = 2 }, PEDIDOS = 10, -- s entre frases, entre sirenes e a mais depois da sirene; pedidos por segundo
	BARULHO = 1.2, OUVIU = 20, -- s que o barulho fica no ar; s entre dois avisos de "ele ouviu você"
	IMITA = { CHANCE = 0.35, ESPERA = 50, ATRASO = { 3, 6 }, DIST = { 34, 240 }, VEL = 0.72 }, -- às vezes ELE repete a frase, mais grave, de onde estiver
	ALCANCE = 260, MINIMO = 16, -- o som das gravações: some a ALCANCE studs e é cheio até MINIMO
	-- a voz do microfone: corneta (Hz), ronco, eco (s entre as repetições, quanto volta), quanto dura depois de baixar e o volume por distância
	ECO = { GRAVE = 480, AGUDO = 3600, TAPADO = 1250, MEDIO = { 1700, 9, 1.2 }, RONCO = 0.38, ATRASO = 0.28, VOLTA = 0.44, MOLHADO = -4, SALA = { 2.4, -11 }, GANHO = 1.5, CAUDA = 4,
		DIST = { [0] = 1, [14] = 1, [60] = 0.5, [140] = 0.2, [260] = 0 }, LADO = { [0] = 1, [90] = 0.8, [180] = 0.55 },
		MEU = { VOLUME = 0.6, LIMIAR = -38, RAZAO = 9, ATAQUE = 0.005, SOLTA = 0.3 } }, -- o meu próprio eco: baixo enquanto falo, para o celular não apitar
	-- na mão esquerda: o meu (studs a partir da câmera, tamanho, graus) e o dos outros (tamanho, folga)
	MAO = { POS = { -0.72, -0.53, -1.02 }, GUARDADA = { -0.25, -1.2, 0.4 }, TAM = 0.4, GIRO = { 4, -7, 3 }, COLEGA = 0.72, LABIO = 0.14 }, -- LABIO: do bocal à boca de quem fala
}

-- elevadores do lobby (Shared/Salas): segundos da contagem, da entrada de mais alguém, de sala cheia, do "descer já", da trava e da nova tentativa
Config.SALAS = { MAX = 4, MIN = 1, CONTAGEM = 30, ENTROU = 10, CHEIA = 5, JA = 3, TRAVA = 25, REPETIR = 8, TENTATIVAS = 3, ESPERA_TENTATIVA = 1.5, REENTRAR = 2, LIMITE_ACOES = 8 }
-- CABINE = meia largura e profundidade (a partir do centro da cabine) que contam como estar dentro; FOLGA = quanto além disso para contar que saiu
Config.LOBBY = { MAX = 10, ANDAR = 14, CABINE = { 3.8, 3.4 }, FOLGA = 0.7, GRADE_S = 1.1, AMIZADE_S = 60, DECALQUES = { DENSIDADE = 0.16, PISO = 0.1, TETO = 0.12, HISTORIA = { hall = { "mao_1" } } } }

Config.RECOMPENSA = { FUGA = 25, OBJETIVO = 3, DOC = 2, DERROTA = 4, TEMPO = { ATE = 1500, BONUS = 10 }, SEM_CAIR = 8, IMITACAO = 10, LAB = 8 }
-- loja "Achados e perdidos" (regras em Shared/LojaRegra, servidor em Modules/Loja). preco = Robux (quem cobra é o Roblox; tools/criar_robux.py cria os
-- produtos com este preço); conta e n = o que um avulso soma ao saldo; fichas = também se troca pelas fichas ganhas jogando
Config.LOJA = {
	ORDEM = { "radar", "lanterna", "corrida", "renascer", "vip", "skins", "renascer1", "pilhas3", "megafone" },
	ITENS = {
		radar = { preco = 30 }, lanterna = { preco = 45 }, corrida = { preco = 60 }, renascer = { preco = 75 }, vip = { preco = 99 }, skins = { preco = 35 },
		renascer1 = { preco = 15, conta = "renascer", n = 1, fichas = 120 }, pilhas3 = { preco = 10, conta = "pilhas", n = 3, fichas = 40 }, megafone = { gratis = true },
	},
	DEVOLVE = 10, PEDIDOS = 6, -- fichas por Robux se uma compra fixa chegar repetida; pedidos aceitos por segundo
	RADAR = { ALCANCE = 95, PASSO = 0.35, VALE = 1.2, BIP = { 0.22, 1.7 }, PERTO = 12 }, -- studs; s entre leituras; s que uma leitura vale; s entre bipes (colado nele, no limite); studs do bipe mais rápido
	CORRIDA = { GASTO = 0.68, VOLTA = 1.4, CORRER = 19.5 }, -- fôlego gasto e recuperado (vezes o normal) e velocidade
	LANTERNA = { ALCANCE = 80, ANGULO = 58, BRILHO = 4.3, GASTO = 0.6, COR = { 255, 244, 224 } }, -- GASTO = vezes a bateria normal
	VIP = { FICHAS = 2, PILHAS = 1 }, -- vezes as fichas da partida; baterias no bolso ao começar
}
Config.DADOS = { LOJA = "FacelessJogador_v1", TENTATIVAS = 4, ESPERA = 1.5, AUTO = 120, RELER = 15, ESPERA_COMPRA = 25 } -- ESPERA_COMPRA: s que um recibo aguarda a leitura dos dados

-- decalques e detalhes: marcas por 10 studs de parede, por 100 studs² de piso e de teto; HISTORIA = pistas com lugar garantido
Config.DECALQUES = {
	DENSIDADE = 0.55, PISO = 0.35, TETO = 0.45,
	HISTORIA = { q107 = { "arranhoes_1", "arranhoes_2" }, q107h = { "maos_arrastadas" }, corredor_b = { "mao_1", "arranhoes_2", "pegadas" }, tecnico_b = { "maos_arrastadas", "pegadas" }, escada_servico = { "mao_1" }, q103 = { "mao_1" },
		emerg_patamar = { "maos_arrastadas" }, porao = { "arranhoes_1" }, restaurante = { "mao_1" }, cozinha = { "arranhoes_2", "mao_1" }, lavanderia = { "maos_arrastadas", "pegadas" }, estacionamento = { "pegadas" }, q108 = { "arranhoes_1" }, laboratorio = { "maos_arrastadas", "arranhoes_2" } },
}
Config.ESTRAGO = { B = 0.16, C = 0.04 } -- fração dos módulos de parede danificados (quando a malha existe)

-- câmera em primeira pessoa: efeitos calculados do zero a cada quadro (Shared/Camera), nunca acumulam
Config.CAMERA = {
	NIVEIS = { normal = 1, baixo = 0.5, desligado = 0 }, PADRAO = "baixo", BOB = 0.075, BOB_LADO = 0.035, BOB_CORRER = 1.3, BOB_VEL = 14, BOB_SUAVE = 6, PASSO = 4.4, RESPIRAR = 0.0012,
	FOV = 72, FOV_APERTO = 7, FOV_CORRER = 3, FOV_DIST = 28, FOV_SUAVE = 3, TREMOR_MAX = 0.035, TRANCO = 0.06, TRANCO_FOV = 5, TRANCO_DUR = 0.45, TRANSICAO = 0.4,
	VINHETA = { LONGE = 36, PERTO = 8, MAX = 0.75, CACA = 0.2, CACA_DIST = 45 },
	FOV_LOBBY = 70, ZOOM_LOBBY = { 6, 16 }, ZOOM_CAIDO = { 4, 9 }, ZOOM_ASSISTIR = { 5, 12 },
	ESCONDERIJO = { armario = { YAW = 30, PITCH = 16 }, cama = { YAW = 55, PITCH = 13 } }, -- até onde dá para olhar lá de dentro (graus)
	OLHAR = { MOUSE = 0.0042, TOQUE = 0.0075, CONTROLE = 1.9, HZ = 6 }, -- rad por px, rad por px, rad/s; envios por s da direção do olhar
	PAREDE = 0.45, -- terceira pessoa: distância que a câmera guarda da parede
}

-- lençóis do varal (Comodos): quanto cada um cede para quem passa, a que distância do pano; VULTO = a silhueta atrás dele: s até se formar, ângulo (graus) e s de
-- lanterna que a apagam, distância mínima do pano e quanto dá para ver de lado sem achar o truque
Config.VARAL = { FORCA = 0.95, PERTO = 1.7, HZ = 15, CADA = 0.7, VULTO = { FORMA = 0.9, ANGULO = 15, LUZ_S = 0.18, ALCANCE = 44, PERTO = 3, LADO = 1.5, FUNDO = 0.88, SOMBRA = 0.3 } }

-- mão com a lanterna em primeira pessoa (studs, a partir da câmera) e passos; recolhe quando a parede está a menos de RECOLHE. DOBRA = o antebraço desce do pulso (graus para baixo e para fora; quanto entra na mão, em alturas dele): reto para trás ele tapava o canto da tela
Config.MAO = { POS = { 0.62, -0.62, -1.15 }, GUARDADA = { 0.2, -1.1, 0.35 }, LARGURA = 0.34, DOBRA = { 45, 12, 0.15 }, LANTERNA = 0.6, RECOLHE = 2.5, SOBE = 7, ATRASO = 16, MIRA = 26, SEGUE = 20,
	PALMA = { LANTERNA = { { 0.02, -0.05, 0.1 }, { 90, 0, 0 } }, MEGAFONE = { { 0, 0, -0.1 }, { 90, 0, 0 } } }, -- a mão do avatar encosta aberta: lugar e giro (inclina, vira, rola)
	LUVA = { LARGURA = 0.36, DOBRA = { Right = { 40, 0, 0.15, 0.15 }, Left = { 45, 24, 0.12, 0.2 } }, LANTERNA = { { 0, 0.085, 0.12 }, { 15, 0, -110 } }, MEGAFONE = { { 0, 0, 0 }, { 90, 0, 0 } },
		CABO = { 0, 0.275, 0.45 }, COLEGA = -25 } } -- a de uniforme fecha em volta: largura do punho, dobra do pulso (graus, graus, encaixe na manga, desvio), lugar e giro; CABO = onde se pega na lanterna, na medida dela; COLEGA = quanto ela cruza a palma dos outros
Config.PASSOS = { CORRENDO = 5.8, AGACHADO = 3, ALCANCE = 70, VOLUME = { andar = 0.8, correr = 1.25, agachado = 0.28 }, MEU = 0.7, POSE = 8 } -- passada em studs; fatores de volume; POSE = rapidez das poses

-- abertura: tomadas da câmera no saguão (p = posição, m = mira, começo e fim) e a hora de cada fala; a última volta aos olhos do jogador
Config.ABERTURA = {
	TOMADAS = {
		{ de = 0, ate = 3.4, p0 = { -14, 17.5, 46 }, p1 = { -7, 14, 45 }, m0 = { 3, 11, 20 }, m1 = { 0, 8.5, 6 }, fov = 66 },
		{ de = 3.4, ate = 6.2, p0 = { -9, 5.6, 43.5 }, p1 = { -11, 5.1, 41 }, m0 = { -22, 4.4, 34.5 }, m1 = { -22, 4.2, 33 }, fov = 52 },
		{ de = 6.2, ate = 9, olhos = true },
	},
	FALAS = { 0.7, 3.7, 6.5 },
	-- fim: uma tomada parada por trás da conta (de fora do hotel para quem fugiu; do saguão para quem ficou) e quando a conta aparece
	FIM = {
		fugiu = { p0 = { 134, 1.5, 20 }, p1 = { 137.5, 1.7, 20 }, m0 = { 174, 8, 21 }, m1 = { 174, 8.4, 21 }, fov = 62, s = 26 },
		ficou = { p0 = { -8.5, 4.4, 44 }, p1 = { -7.5, 4.6, 40 }, m0 = { 0, 10, 8 }, m1 = { 0, 10.5, 8 }, fov = 62, s = 26 },
	},
	CONTA_S = 3.6,
}

-- som: quantos tocam ao mesmo tempo, abafado atrás de parede, camadas de fundo por zona (multiplicam o volume da tabela Sons) e sons ao longe
Config.SOM = {
	MAX = { toque = 24, mesa = 40 }, MIN_DIST = 7, VARIA = 0.04, PAREDE = { GRAVE = 0, MEDIO = -5, AGUDO = -14, VOLUME = 0.7, CADA = 0.25 },
	REDUZIDO = { MESTRE = 0.6, SUSTO = 0.5 }, COMPRESSOR = { LIMIAR = -14, RAZAO = 6, ATAQUE = 0.005, SOLTA = 0.15 }, SUSTOS_FORTES = 2, ZUMBIDOS = 4, LOUCA = { DIST = 15, CADA = { 6, 11 } },
	LONGE = { ESPERA = { 18, 50 }, DIST = { 24, 60 } }, TENSAO = { LONGE = 62, PERTO = 14 }, CORACAO = { DIST = 42, VEL = { 0.75, 1.35 } }, CACA_DIST = 90, FOLEGO = 22, CHAPA_LEGENDA = 75,
	TANQUE = { 5, 11 }, -- s entre uma bolha e outra no tanque do laboratório
	ZONAS = {
		saguao = { reverb = "Hallway", fundo = "ambiente_hotel", chuva = 1, vento = 0, longe = { predio = 5, janela = 2, tubo_geme = 1 } },
		corredor = { reverb = "CarpettedHallway", fundo = "ambiente_hotel", chuva = 0.4, vento = 0, longe = { predio = 6, carrinho = 1.5, tubo_geme = 1.5, socos_porta = 1 } },
		quarto = { reverb = "LivingRoom", fundo = "ambiente_quarto", chuva = 0.6, vento = 0, longe = { predio = 5, janela = 3, tabua = 1 } },
		banheiro = { reverb = "Bathroom", fundo = "ambiente_quarto", chuva = 0.25, vento = 0, longe = { gota = 6, tubo_geme = 3, predio = 1 } },
		salao = { reverb = "LivingRoom", fundo = "ambiente_hotel", chuva = 0.8, vento = 0, longe = { predio = 5, janela = 3, tabua = 2 } },
		cozinha = { reverb = "StoneRoom", fundo = "ambiente_hotel", chuva = 0.2, vento = 0, longe = { gota = 5, tubo_geme = 3, metal_longe = 1 } },
		escada = { reverb = "StoneCorridor", fundo = "ambiente_subsolo", chuva = 0.1, vento = 0.7, longe = { metal_longe = 3, predio = 2, tubo_geme = 2 } },
		subsolo = { reverb = "StoneCorridor", fundo = "ambiente_subsolo", chuva = 0, vento = 0.2, longe = { metal_longe = 4, tubo_geme = 4, gota = 3 } },
		garagem = { reverb = "ParkingLot", fundo = "ambiente_subsolo", chuva = 0.25, vento = 1, longe = { metal_longe = 5, gota = 2, tubo_geme = 1 } },
		laboratorio = { reverb = "StoneRoom", fundo = "ambiente_subsolo", chuva = 0, vento = 0, longe = { gota = 4, tubo_geme = 3, metal_longe = 1 } },
		duto = { reverb = "SewerPipe", fundo = "ambiente_subsolo", chuva = 0, vento = 0.6, longe = { tubo_geme = 4, metal_longe = 3 } },
		fora = { reverb = "Alley", fundo = "ambiente_subsolo", chuva = 1.6, vento = 1.2, longe = { metal_longe = 1 } },
	},
}

-- qualidade gráfica: luzes acesas, quantas com sombra, distância das luzes, nível dos decalques, efeitos de tela
Config.QUALIDADE = {
	baixa = { luzes = 14, halos = 14, halo = 1, sombras = 1, dist = 60, marcas = 1, efeitos = 0, neblina = 1.15 },
	media = { luzes = 18, halos = 22, halo = 0.8, sombras = 3, dist = 80, marcas = 2, efeitos = 1, neblina = 1 },
	alta = { luzes = 30, halos = 36, halo = 0.6, sombras = 6, dist = 110, marcas = 3, efeitos = 2, neblina = 1 },
	ultra = { luzes = 48, halos = 56, halo = 0.5, sombras = 10, dist = 150, marcas = 3, efeitos = 3, neblina = 1 },
}
Config.QUADROS_MIN = 27 -- por segundo: abaixo disto por 6 s a qualidade automática desce um nível
-- ESPERA = segundos, depois de o lugar carregar, que não contam (todo celular engasga enquanto baixa o hotel); acima de BOM por SUBIR s volta um nível, VOLTAS vezes no máximo
Config.QUADROS = { ESPERA = 20, BOM = 48, SUBIR = 20, VOLTAS = 2 }
Config.QUALIDADE_PADRAO = { toque = "media", mesa = "alta" }
Config.BRILHO = 1.6 -- exposição entre o mínimo e o máximo da barra "Brilho" (o meio é a luz como foi desenhada)

Config.AMBIENTE = {
	Ambient = { 18, 20, 27 }, OutdoorAmbient = { 22, 27, 38 }, Brightness = 0.6, ClockTime = 0.4, Exposicao = 0, Difusa = 0.16, Especular = 0.9,
	Atmosfera = { Density = 0.36, Offset = 0.1, Color = { 62, 62, 74 }, Decay = { 26, 24, 32 }, Haze = 2.1, Glare = 0 },
	Cor = { Contrast = 0.04, Saturation = -0.2, Brightness = 0, Tint = { 252, 248, 244 } }, Bloom = { Intensity = 0.55, Size = 26, Threshold = 1.35 },
}

-- o lobby ainda tem luz: só o que muda em relação à noite do hotel
Config.AMBIENTE_LOBBY = {
	Ambient = { 44, 46, 58 }, Exposicao = -0.1, Difusa = 0.2, Atmosfera = { Density = 0.22, Offset = 0.1, Color = { 72, 67, 64 }, Decay = { 38, 35, 34 }, Haze = 1.4, Glare = 0 },
	Cor = { Contrast = 0.02, Saturation = -0.22, Brightness = 0, Tint = { 255, 246, 236 } },
}

-- luz no ar (LuzNoAr). HALO: até onde aparece e quantos studs à frente da lâmpada; FEIXE de luar: queda em graus, largura na janela e no piso, comprimento
-- máximo, quanto se vê; RAIO: um por JANELA s com esta CHANCE, ATRASO do trovão (perto, longe), LUZ que entra e ALCANCE dela, VISTA = brilho do céu
Config.AR = {
	HALO = { DIST = 85, FRENTE = 0.8 }, FEIXE = { ANGULO = 40, LARG = { 4.6, 7.5 }, MAX = 34, VISTO = 0.16 },
	RAIO = { JANELA = 34, CHANCE = 0.72, ATRASO = { 0.5, 2.6 }, LUZ = 5, ALCANCE = 44, VISTA = 5 },
}

-- o que cada aparelho mostra do hotel: ambientes fora de vista somem depois de ESPERA s, no máximo POR_QUADRO partes por quadro
Config.VISTA = { ESPERA = 1.5, POR_QUADRO = 400, HZ = 8, BRILHO_ITEM = 28, LUZ_SOBE = 9, ACENDE_ATE = 0.9 }

-- ele com a aparência de um colega, para quem se afastou do grupo: studs longe de todos, alcance de onde aparece, perto = descobriu; segundos no ar, entre
-- uma e outra, da frase repetida. RODA = a etapa do saguão, entre o código e o elevador (Shared/ReflexoRegra)
Config.IMITACAO = { LIGADA = true, ISOLADO = 45, DIST = { 24, 60 }, PERTO = 10, DUR = 18, PAUSA = 150, REPETE = 6, RODA = {
	QUANTOS = 4, LONGE = 5, APAGA = 1.4, ESPERA = 2.5, -- figuras; studs livres em volta de cada pessoa; s no escuro antes delas; s até poder apontar
	SEGURAR = 1.2, DIST = 9, CHANCES = 3, LIMITE = 150, -- botão de apontar (s segurando, studs); erros até o elevador abrir sozinho; s por roda
	ATRASO = { 0.15, 0.45 }, TARDE = { 1.1, 1.6 }, -- s que o reflexo leva para obedecer; o falso, no pesadelo
	DICA = 16, FALA = 26, REPETE = 9, ANDA = 45, INCLINA = 70, INCLINA_S = 20, ADIANTA = 25, -- s de roda até cada sinal do falso; cada erro adianta todos
	ANDA_PASSO = 3.5, ANDA_PERTO = 8, ANDA_CADA = 5, -- chega mais perto enquanto ninguém olha: studs, até onde, a cada s
	SURGE = { 14, 22 }, GRITO = 2.4, CASTIGO = { 14, 45 }, VOLTA = 12, -- erraram: distância mínima e ideal de onde ele surge, s de grito parado, s de caçada
	REVELA = 2.6, RESPIRO = 14, -- acertaram: s com o rosto liso à mostra; s de folga até ele voltar a rondar
	GIRO = 3.6, BRILHO = 0.65, HALO = { ALCANCE = 8, BRILHO = 0.35, COR = { 168, 186, 214 } }, SURGE_S = 0.8 } } -- no aparelho: rad/s, feixe delas, contorno frio no escuro, s aparecendo

-- admins (UserId): o dono e o amigo escolhido por ele. Só eles veem o botão de susto (Modules/Admin, PainelAdmin). ESPERA = s entre um pedido e outro do mesmo admin; ALVO = s até a mesma pessoa
-- poder levar outro; PROTEGE = s em que ele não vê quem está com a tela tomada
Config.ADMIN = { IDS = { 7901217110, 7955189654 }, ESPERA = 1.5, ALVO = 8, PROTEGE = 4 }
-- o susto (Fantasma), em segundos: a luz APAGA, ESCURO sem nada, ele LISO e parado (e a cabeça tomba em INCLINA), o BOTE, a CARA aberta, a tela preta de VOLTA, a luz que CLAREIA.
-- DIST = studs da câmera à garganta: quando a luz volta, antes do bote (chega devagar), no fim do bote, no fim. VAZIO = altura da caixa preta onde a câmera fica, longe do hotel
Config.FANTASMA = {
	APAGA = 0.09, ESCURO = 0.6, LISO = 0.7, INCLINA = 0.28, BOTE = 0.17, CARA = 0.95, VOLTA = 0.5, CLAREIA = 0.9, DIST = { 4.5, 3.9, 1.7, 0.8 }, FOV = { 56, 50 }, FALHA = { 0.1, 0.17 },
	VAZIO = -64, CAIXA = 26, TREME = 0.055, DEPRESSA = 1.7, LUZ = { BRILHO = { 1.8, 2.6 }, ALCANCE = 11, COR = { 255, 226, 208 } },
}

Config.LIMITES = { PARTES = 14000 } -- o smoke falha acima disto

return Config

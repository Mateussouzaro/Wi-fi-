-- Textos: tudo o que o jogador lê, em português e inglês, lado a lado (Story: FACELESS-SISTEMAS). O servidor só manda chaves e números; o
-- cliente escreve no idioma dele. {a} {b} {n} {quem} são trocados pelos valores. Cada linha: chave = { português, inglês }.
local T = {}
T.IDIOMAS = { "pt", "en" }

T.TEXTOS = {
	-- geral
	subtitulo = { "HOTEL BLACKWOOD · DESDE 1911", "HOTEL BLACKWOOD · SINCE 1911" }, jogar = { "ENTRAR", "ENTER" }, voltar = { "Voltar", "Back" }, fechar = { "Fechar", "Close" }, sim = { "Sim", "Yes" }, nao = { "Não", "No" },
	menu_jogar = { "Descer ao saguão", "Go down to the lobby" }, menu_config = { "Configurações", "Settings" }, menu_ajuda = { "Como sobreviver", "How to survive" }, menu_diario = { "Arquivo do hotel", "Hotel archive" }, menu_loja = { "Loja", "Shop" },
	menu_frase = { "Ele já teve um rosto. Agora quer o seu.", "It had a face once. Now it wants yours." }, fones = { "Melhor com fones, no escuro.", "Best with headphones, in the dark." },
	sair_partida = { "Voltar ao lobby", "Back to the lobby" }, carregando = { "Preparando o quarto…", "Preparing your room…" }, conta_aviso = { "Terror sem sangue. Há sustos: dá para reduzir em Configurações.", "Bloodless horror. There are scares: you can tone them down in Settings." },

	-- fala de abertura e fim
	intro_1 = { "Hotel Blackwood. Fechado desde 14 de novembro de 1997.", "Hotel Blackwood. Closed since November 14, 1997." },
	intro_2 = { "Vocês entraram em {n}…", "{n} of you walked in…" }, intro_2_so = { "Você entrou só…", "You walked in alone…" },
	intro_3 = { "…mas {m} vão sair.", "…but {m} will walk out." },
	fim_conta = { "Entraram: {a}.   Saíram: {b}.", "Walked in: {a}.   Walked out: {b}." },
	conta_titulo = { "CONTA DO HÓSPEDE", "GUEST BILL" }, conta_tempo = { "Tempo no hotel", "Time in the hotel" }, conta_dif = { "Diária", "Room rate" }, continuar = { "Voltar ao jogo", "Back to the game" },
	sair_certeza = { "Sair agora? A partida continua sem você.", "Leave now? The match goes on without you." },
	n_1 = { "um", "One" }, n_2 = { "dois", "Two" }, n_3 = { "três", "Three" }, n_4 = { "quatro", "Four" }, n_5 = { "cinco", "Five" },

	-- objetivos
	obj_titulo = { "O QUE FAZER", "WHAT TO DO" }, obj_chave = { "Ache a chave de serviço no térreo", "Find the service key on the ground floor" }, obj_energia = { "Desça pela escada de serviço e ligue os geradores  {a}/{b}", "Take the service stairs down and start the generators  {a}/{b}" },
	obj_fusiveis = { "Ache os fusíveis  {a}/{b}\n{f}", "Find the fuses  {a}/{b}\n{f}" }, zona_andar = { "· quartos do 1º andar", "· 1st-floor rooms" }, zona_cozinha = { "· restaurante ou cozinha", "· restaurant or kitchen" }, zona_subsolo = { "· lavanderia ou porão", "· laundry or basement" }, zona_chao = { "· no chão, onde alguém caiu", "· on the floor, where someone fell" }, obj_caixa = { "Leve os fusíveis à caixa do saguão  {a}/{b}", "Take the fuses to the lobby fuse box  {a}/{b}" },
	obj_gravacoes = { "Assista às fitas na sala de segurança  {a}/{b}", "Watch the tapes in the security room  {a}/{b}" }, obj_codigo = { "Digite o código no elevador 2", "Enter the code at elevator 2" }, obj_elevador = { "Entre no elevador", "Get into the elevator" },
	obj_imitacao = { "Um dos reflexos não obedece. Aponte qual", "One reflection does not obey. Point it out" }, obj_castigo = { "Ele está solto. Fuja ou se esconda", "It is loose. Run or hide" },
	obj_fuga = { "Segure a alavanca do portão da garagem", "Hold the garage gate lever" }, obj_corra = { "CORRA! Suba a rampa", "RUN! Up the ramp" }, obj_espera = { "Esperando a equipe chegar…", "Waiting for the team…" },
	achou_chave = { "{quem} achou a chave de serviço", "{quem} found the service key" }, achou_fusivel = { "{quem} achou um fusível", "{quem} found a fuse" }, ligou_gerador = { "{quem} ligou um gerador", "{quem} started a generator" },
	pos_fusivel = { "{quem} colocou os fusíveis", "{quem} placed the fuses" }, codigo_certo = { "O elevador 2 está subindo", "Elevator 2 is coming up" },
	apagao = { "A luz caiu. Alguma coisa acordou.", "The power is out. Something woke up." }, energia = { "A energia voltou. A luz não é mais a mesma.", "The power is back. The light is not the same." },
	leg_fusiveis = { "Um fusível nos quartos, um no restaurante ou na cozinha, um na lavanderia ou no porão.", "One fuse in the rooms, one in the restaurant or kitchen, one in the laundry or basement." },
	mural = { "Todos os fios levam ao recorte do meio, gasto de tanto puxarem. Atrás dele a parede é oca.", "Every thread leads to the middle clipping, worn from pulling. Behind it the wall is hollow." },
	tampa = { "Um rosto de gesso, ainda morno. Liso como um prato.", "A plaster face, still warm. Smooth as a plate." }, final = { "ELE OUVIU O PORTÃO", "IT HEARD THE GATE" }, portao_aberto = { "O portão abriu", "The gate is open" },

	-- botões do mundo
	ac_abrir = { "Abrir", "Open" }, ac_fechar = { "Fechar", "Close" }, ac_trancada = { "Trancada", "Locked" }, ac_pegar = { "Pegar", "Take" }, ac_ler = { "Ler", "Read" }, ac_ligar = { "Ligar", "Start" }, ac_colocar = { "Colocar fusíveis", "Place fuses" },
	ac_assistir = { "Assistir", "Watch" }, ac_digitar = { "Digitar código", "Enter code" }, ac_segurar = { "Segurar", "Hold" }, ac_atender = { "Atender", "Answer" }, ac_examinar = { "Examinar", "Look" }, ac_reviver = { "Levantar", "Help up" }, ac_esconder = { "Esconder-se", "Hide" }, ac_tocar = { "Tocar", "Ring" }, ac_apontar = { "Apontar", "Accuse" }, ac_destrancar = { "Destrancar", "Unlock" }, ac_procurar = { "Procurar", "Search" }, ac_levantar = { "Levantar", "Lift" }, ac_empurrar = { "Empurrar", "Push" }, ob_reflexo = { "{nome}", "{nome}" },
	ob_porta = { "Porta", "Door" }, ob_quarto = { "Quarto {nome}", "Room {nome}" }, ob_chave = { "Chave de serviço", "Service key" }, ob_fusivel = { "Fusível", "Fuse" }, ob_bateria = { "Bateria", "Battery" }, ob_documento = { "Papel", "Paper" }, ob_gerador = { "Gerador", "Generator" },
	ob_caixa_fusiveis = { "Caixa de fusíveis", "Fuse box" }, ob_fita = { "Fita de segurança", "Security tape" }, ob_teclado = { "Painel do elevador", "Elevator panel" }, ob_alavanca = { "Alavanca do portão", "Gate lever" }, ob_telefone = { "Telefone", "Telephone" },
	ob_relogio = { "Relógio parado", "Stopped clock" }, ob_colega = { "{nome}", "{nome}" }, ob_cama = { "Debaixo da cama", "Under the bed" }, ob_armario = { "Armário", "Wardrobe" }, ob_mesa = { "Debaixo da mesa", "Under the table" }, ob_geladeira = { "Geladeira", "Refrigerator" }, ob_lavadora = { "Lavadora", "Washing machine" }, ob_secadora = { "Secadora", "Dryer" }, ob_lencois = { "Pilha de lençóis", "Pile of sheets" }, ob_tampa = { "A tampa do 13º prato", "The 13th plate's lid" }, ob_sino = { "Campainha da recepção", "Reception bell" }, ob_livro_hospedes = { "Livro de hóspedes", "Guest book" }, ob_grade = { "Grade da ventilação", "Ventilation grille" }, ob_mural = { "Mural de recortes", "Wall of clippings" }, ob_painel = { "Parede oca", "Hollow wall" }, ob_gaveta = { "Gaveta", "Drawer" },

	-- avisos
	av_ocupado = { "Já tem alguém aí", "Someone is already in there" }, av_bolso_cheio = { "Bolso cheio", "Pockets full" }, av_bateria = { "Bateria guardada", "Battery stored" }, av_sem_fusivel = { "Você não tem fusível", "You have no fuse" }, av_ja_segura = { "Alguém já está segurando", "Someone is already holding it" },
	av_recarregou = { "Bateria trocada", "Battery replaced" }, av_cheia = { "A bateria ainda está boa", "The battery is still good" }, av_sem_reserva = { "Sem bateria de reserva", "No spare battery" }, av_recarregue = { "Lanterna sem carga: troque a bateria", "Flashlight dead: replace the battery" }, av_sem_bateria = { "Lanterna sem carga", "Flashlight dead" },
	av_tranca_chave = { "Trancada. Precisa da chave de serviço", "Locked. Needs the service key" }, av_tranca_energia = { "Trava elétrica. Sem energia", "Electric lock. No power" }, av_tranca_fusiveis = { "Trava elétrica. Faltam os fusíveis do térreo", "Electric lock. The ground-floor fuses are missing" },
	av_tranca_final = { "Emperrada pelo outro lado", "Jammed from the other side" }, av_tranca_fechada = { "Não abre", "It won't open" }, av_tranca_dentro = { "Trancada por dentro", "Locked from the inside" }, av_destrancou = { "O trinco cedeu. Agora abre dos dois lados", "The latch gave way. Now it opens from both sides" }, av_vazio = { "Nada aqui", "Nothing here" },
	av_tranca_energia_duto = { "A grade só solta com a ventilação ligada. Sem energia", "The grille only releases with the ventilation on. No power" }, av_tranca_fusiveis_duto = { "A grade só solta com a ventilação do térreo. Faltam os fusíveis", "The grille needs the ground-floor ventilation. The fuses are missing" },
	av_duto_agache = { "Agache para entrar no duto", "Crouch to get into the duct" }, av_duto_baixo = { "Baixo demais para ficar de pé", "Too low to stand up" }, av_passagem = { "A parede correu: dá no quarto ao lado", "The wall slid away: it leads to the next room" }, av_fundo = { "O fundo do armário cedeu. Tem uma sala atrás dele", "The back of the wardrobe gave way. There is a room behind it" },
	av_viagem_falhou = { "A viagem falhou. Tentando de novo…", "Travel failed. Trying again…" }, av_viagem = { "Voltando ao lobby…", "Going back to the lobby…" },
	av_sala_cheia = { "Elevador cheio", "Elevator full" }, av_sala_travada = { "O elevador já está descendo", "The elevator is already moving" }, av_so_amigos = { "Só amigos de quem chamou este elevador", "Friends of the host only" }, av_capitulo_fechado = { "Capítulo ainda fechado", "Chapter not open yet" }, av_so_lider = { "Só quem chamou o elevador escolhe", "Only the host can choose" },

	-- legendas de som (para quem joga sem som)
	som_batidas = { "[batidas numa porta trancada]", "[knocking on a locked door]" }, som_passos_atras = { "[passos atrás de você]", "[footsteps behind you]" }, som_sussurro = { "[alguém sussurra o seu nome]", "[someone whispers your name]" }, som_estatica = { "[estática de TV]", "[TV static]" },
	som_elevador_ding = { "[sino do elevador]", "[elevator bell]" }, som_grito = { "[ele viu alguém]", "[it saw someone]" }, som_porta = { "[uma porta range]", "[a door creaks]" }, som_telefone = { "[telefone tocando]", "[telephone ringing]" }, som_perto = { "[respiração pesada, perto]", "[heavy breathing, close]" }, som_alarme_carro = { "[alarme de carro]", "[car alarm]" }, som_armario = { "[um armário se abre]", "[a wardrobe opens]" }, som_perseguicao = { "[passos descalços, correndo]", "[bare feet, running]" }, som_gerador = { "[gerador ligando]", "[generator starting]" },
	som_panelas = { "[panelas batendo sozinhas]", "[pans clanking on their own]" }, som_panela_cai = { "[uma panela cai no chão]", "[a pan crashes to the floor]" }, som_monta_carga = { "[o monta-cargas está subindo]", "[the dumbwaiter is coming up]" }, som_monta_sino = { "[sininho do monta-cargas]", "[dumbwaiter bell]" },
	som_lavadora = { "[uma lavadora ligou sozinha]", "[a washing machine turned itself on]" }, som_cadeira_arrasta = { "[uma cadeira se arrasta]", "[a chair drags across the floor]" }, som_piano_nota = { "[uma nota solta no piano]", "[a stray note on the piano]" }, som_jantar_fantasma = { "[vozes e talheres, baixinho]", "[voices and cutlery, very faint]" },
	som_louca = { "[a louça treme na prateleira]", "[the china rattles on its shelf]" }, som_vaivem = { "[a porta da cozinha balança]", "[the kitchen door swings]" }, som_lencol = { "[um lençol se mexe]", "[a sheet stirs]" },
	som_grade = { "[uma grade de metal se solta]", "[a metal grille comes loose]" }, som_painel_corre = { "[uma parede corre para o lado]", "[a wall slides aside]" }, som_vidro_estoura = { "[vidro estourando]", "[glass bursting]" }, som_passos_molhados = { "[passos molhados indo embora]", "[wet footsteps walking away]" },
	som_porta_devagar = { "[uma porta se abre bem devagar]", "[a door opens very slowly]" }, som_ele_unhas = { "[unhas raspando madeira]", "[nails scraping wood]" }, som_ele_duto = { "[algo se arrasta dentro da parede]", "[something crawls inside the wall]" }, som_ele_boca = { "[uma mão raspa a chapa, procurando]", "[a hand scrapes the metal, searching]" }, som_ele_grade_duto = { "[a porta de manutenção se abre]", "[the maintenance door opens]" },

	-- telefone e relógio
	tel_mudo = { "Mudo. Mas alguém respira do outro lado.", "Dead line. But someone is breathing on the other end." }, tel_1 = { "“Recepção? Tem alguém no meu quarto usando a minha voz.”", "“Front desk? Someone in my room is using my voice.”" }, tel_2 = { "“Conte de novo. Conte de novo. Conte de novo.”", "“Count again. Count again. Count again.”" },
	tel_3 = { "“O mensageiro já levou as malas. Agora veio buscar o resto.”", "“The bellhop already took the bags. Now it came for the rest.”" }, tel_4 = { "“Não acendam a luz para ele. Ele vem pela luz.”", "“Don't shine a light at it. It follows the light.”" }, tel_5 = { "Do outro lado, a sua própria voz diz: “alô?”", "On the other end, your own voice says: “hello?”" },
	relogio = { "Os ponteiros pararam às {a} horas.", "The hands stopped at {a} o'clock." },

	-- esconderijo, vida e morte
	esc_sair = { "Sair", "Get out" }, esc_fundo = { "segure: empurrar o fundo", "hold: push the back" }, esc_segure = { "PRENDA A RESPIRAÇÃO", "HOLD YOUR BREATH" }, esc_dica = { "Segure o botão até ele ir embora", "Keep holding until it leaves" }, esc_viu = { "ELE VIU VOCÊ ENTRAR", "IT SAW YOU HIDE" }, esc_passou = { "Ele foi embora. Será?", "It left. Did it?" }, achou = { "ELE ACHOU VOCÊ", "IT FOUND YOU" },
	caido = { "VOCÊ CAIU", "YOU ARE DOWN" }, caido_dica = { "Alguém precisa levantar você  {a}s", "Someone has to help you up  {a}s" }, caido_so = { "Levante…", "Get up…" }, caiu = { "{quem} caiu!", "{quem} is down!" }, levantou = { "{por} levantou {quem}", "{por} helped {quem} up" }, levantou_so = { "Você se levantou. Não haverá outra vez.", "You got up. There won't be a second time." },
	morreu = { "{quem} ficou no hotel", "{quem} stayed at the hotel" }, morto = { "O HOTEL FICOU COM VOCÊ", "THE HOTEL KEPT YOU" }, assistindo = { "Assistindo {quem}", "Watching {quem}" }, trocar = { "Trocar", "Switch" }, fugiu = { "VOCÊ SAIU", "YOU GOT OUT" }, fugiu_dica = { "Esperando quem ficou lá dentro", "Waiting for those still inside" },
	alguem_fugiu = { "{quem} saiu! O portão fecha em {s}s", "{quem} got out! The gate closes in {s}s" },

	-- resultado
	vitoria = { "CHECK-OUT", "CHECK-OUT" }, derrota = { "ESTADIA PRORROGADA", "STAY EXTENDED" }, vitoria_frase = { "Alguém saiu junto. Olhe bem para quem está do seu lado.", "Someone left with you. Look closely at whoever is next to you." }, derrota_frase = { "O livro da recepção tem uma assinatura nova. É a sua letra.", "There is a new signature in the register. It's your handwriting." },
	premio_fuga = { "Saiu do hotel", "Left the hotel" }, premio_tempo = { "Antes do amanhecer", "Before dawn" }, premio_sem_cair = { "Sem cair nenhuma vez", "Never went down" }, premio_tentativa = { "Tentativa", "Attempt" }, premio_objetivos = { "Objetivos", "Objectives" }, premio_docs = { "Papéis lidos", "Papers read" }, premio_imitacao = { "Achou a imitação", "Found the imitation" }, premio_lab = { "Achou o laboratório", "Found the laboratory" },
	premio_total = { "FICHAS", "TOKENS" }, tempo = { "Tempo {a}", "Time {a}" }, volta_em = { "Volta ao lobby em {a}s", "Back to the lobby in {a}s" }, fichas = { "{a} fichas", "{a} tokens" },

	-- HUD e botões de toque
	hud_folego = { "FÔLEGO", "STAMINA" }, hud_bateria = { "LANTERNA", "FLASHLIGHT" }, hud_vida = { "VIDA", "HEALTH" }, bt_correr = { "Correr", "Run" }, bt_agachar = { "Agachar", "Crouch" }, bt_pular = { "Pular", "Jump" }, bt_lanterna = { "Luz", "Light" }, bt_bateria = { "Trocar", "Swap" }, bt_soltar = { "Soltar", "Let go" }, bt_config = { "Menu", "Menu" },
	fuga_segura = { "SEGURE  {a}%", "HOLD  {a}%" }, inv_fusivel = { "Fusível", "Fuse" }, inv_chave = { "Chave", "Key" }, tecla_segurar = { "segure", "hold" },

	-- teclado do elevador e fitas
	tec_titulo = { "ELEVADOR 2", "ELEVATOR 2" }, tec_dica = { "Três fitas. Três números.", "Three tapes. Three numbers." }, tec_errado = { "CÓDIGO ERRADO", "WRONG CODE" }, tec_limpar = { "Limpar", "Clear" }, tec_ok = { "OK", "OK" }, tec_faltam = { "Você ainda não tem os três números", "You don't have all three numbers yet" },
	tec_numeros = { "ANOTADO", "WRITTEN DOWN" }, cam_sinal = { "SEM SINAL", "NO SIGNAL" }, cam_saguao = { "SAGUÃO", "LOBBY" }, cam_corredor = { "1º ANDAR", "1ST FLOOR" }, cam_quarto = { "QUARTO 104", "ROOM 104" }, cam_geradores = { "GERADORES", "GENERATORS" }, cam_garagem = { "GARAGEM", "GARAGE" }, cam_seguranca = { "SEGURANÇA", "SECURITY" },
	fita_n = { "FITA {i}", "TAPE {i}" }, fita_1_a = { "SAGUÃO · 14/11/1997", "LOBBY · 11/14/1997" }, fita_1_b = { "O relógio do saguão parou às {v}. Foi quando ele assinou o livro.", "The lobby clock stopped at {v}. That is when it signed the register." },
	fita_2_a = { "1º ANDAR · 14/11/1997", "1ST FLOOR · 11/14/1997" }, fita_2_b = { "Quarto 10{v}. A porta abriu por dentro. Não havia hóspede.", "Room 10{v}. The door opened from the inside. There was no guest." },
	fita_3_a = { "SAGUÃO · HOJE", "LOBBY · TODAY" }, fita_3_b = { "Esta é desta noite. Conte quem entrou… conte de novo: {v}.", "This one is from tonight. Count who came in… count again: {v}." }, fita_anotou = { "Número {i} anotado: {v}", "Number {i} written down: {v}" }, fita_perdeu = { "A fita parou. Ninguém estava olhando.", "The tape stopped. No one was watching." },

	-- lobby
	lb_boasvindas = { "Entre num elevador para descer", "Step into an elevator to go down" }, lb_vazio = { "LIVRE", "FREE" }, lb_descendo = { "DESCENDO", "GOING DOWN" }, lb_comeca = { "Desce em {a}s", "Leaves in {a}s" }, lb_hall = { "Hall dos elevadores", "Elevator hall" }, lb_quadro = { "DESCE EM {a}", "LEAVES IN {a}" }, lb_vaga = { "vaga", "open" }, lb_convidar = { "Convidar amigos", "Invite friends" }, lb_sair = { "Sair do elevador", "Leave the elevator" }, lb_ja = { "Descer já", "Leave now" }, lb_lider = { "Você chamou o elevador: escolha", "You called the elevator: choose" }, lb_esperando = { "{quem} escolhe", "{quem} is choosing" },
	lb_capitulo = { "Capítulo", "Chapter" }, lb_dif = { "Dificuldade", "Difficulty" }, lb_amigos = { "Só amigos", "Friends only" }, lb_todos = { "Aberto", "Open" }, lb_em_breve = { "EM BREVE", "COMING SOON" }, lb_sala = { "ELEVADOR {a}", "ELEVATOR {a}" }, lb_viajando = { "As portas se fecharam", "The doors have closed" },
	dif_hospede = { "Hóspede", "Guest" }, dif_insone = { "Insone", "Sleepless" }, dif_pesadelo = { "Pesadelo", "Nightmare" }, dif_hospede_d = { "Ele demora a perceber.", "It is slow to notice." }, dif_insone_d = { "Ele ouve melhor. Menos baterias.", "It hears better. Fewer batteries." }, dif_pesadelo_d = { "Um golpe derruba. Quase sem luz.", "One hit takes you down. Barely any light." },
	cap_1 = { "Check-in", "Check-in" }, cap_2 = { "Serviço de quarto", "Room service" }, cap_3 = { "O décimo terceiro hóspede", "The thirteenth guest" }, cap_4 = { "Abaixo do subsolo", "Below the basement" }, cap_5 = { "Check-out", "Check-out" },

	-- configurações
	cf_titulo = { "CONFIGURAÇÕES", "SETTINGS" }, cf_idioma = { "Idioma", "Language" }, cf_qualidade = { "Gráficos", "Graphics" }, cf_brilho = { "Brilho", "Brightness" }, cf_balanco = { "Balanço da câmera", "Camera sway" }, cf_reduzir = { "Reduzir clarões e sustos", "Reduce flashes and scares" }, cf_sons = { "Reduzir sons altos", "Reduce loud sounds" }, cf_legendas = { "Legendas", "Subtitles" }, cf_volume = { "Volume", "Volume" }, cf_musica = { "Música", "Music" }, cf_sensibilidade = { "Sensibilidade", "Sensitivity" },
	cf_voz = { "Ele sempre ouve você", "It always hears you" }, cf_megafone = { "Voz pronta do megafone", "Megaphone recorded voice" }, op_grave = { "Grave", "Deep" }, op_aguda = { "Aguda", "High" }, cf_voz_d = { "“Ele sempre ouve você”: sua voz o atrai até sem o megafone. Só o volume sai do aparelho; nada é gravado.", "“It always hears you”: your voice draws it even without the megaphone. Only loudness leaves your device; nothing is recorded." }, cf_voz_nao = { "Voz indisponível nesta conta ou aparelho.", "Voice is not available on this account or device." },
	op_auto = { "Automático", "Automatic" }, op_pt = { "Português", "Português" }, op_en = { "English", "English" }, op_baixa = { "Baixa", "Low" }, op_media = { "Média", "Medium" }, op_alta = { "Alta", "High" }, op_ultra = { "Ultra", "Ultra" }, op_baixo = { "Suave", "Subtle" }, op_normal = { "Normal", "Normal" }, op_desligado = { "Desligado", "Off" },

	-- megafone (mg_: o botão; mg_…_t: a fala inteira, na legenda) e o microfone (mic_)
	mg_alo = { "ALÔ?", "HELLO?" }, mg_aqui = { "POR AQUI", "THIS WAY" }, mg_corre = { "CORRE!", "RUN!" }, mg_socorro = { "SOCORRO!", "HELP!" }, mg_vem = { "VEM ME PEGAR", "COME GET ME" }, mg_sirene = { "SIRENE", "SIREN" },
	mg_alo_t = { "“Alô? Tem alguém aí?”", "“Hello? Is anybody there?”" }, mg_aqui_t = { "“Por aqui! Venham comigo!”", "“This way! Come with me!”" }, mg_corre_t = { "“Corre, corre! Ele está vindo!”", "“Run! It's coming!”" },
	mg_socorro_t = { "“Socorro! Preciso de ajuda!”", "“Help! I need help!”" }, mg_vem_t = { "“Ei, você! Vem me pegar!”", "“Hey, you! Come and get me!”" }, mg_sirene_t = { "[sirene de mão]", "[hand siren]" },
	mg_legenda = { "{quem}, no megafone: {fala}", "{quem}, on the megaphone: {fala}" }, mg_imita = { "Longe, a mesma voz: {fala}", "Far away, the same voice: {fala}" }, mg_ouviu = { "Ele ouviu você. E está vindo.", "It heard you. And it is coming." },
	mg_agora_nao = { "Agora não dá para erguer o megafone.", "You can't raise the megaphone right now." }, mg_dica = { "Megafone grátis: toque nele e fale. Ele ouve de longe.", "Free megaphone: tap it and talk. It hears from afar." },
	mg_dica_tecla = { "Megafone grátis: aperte G e fale. Ele ouve de longe.", "Free megaphone: press G and talk. It hears from afar." },
	mic_tit = { "MICROFONE", "MICROPHONE" }, mic_ligado = { "Microfone ligado", "Microphone on" }, mic_ligado_d = { "Pode falar: o botão acende com a sua voz. Com o megafone erguido ela sai com eco, e ele ouve de longe.", "Go ahead and talk: the button lights up with your voice. With the megaphone raised it comes out with an echo, and it hears you from afar." },
	mic_mudo = { "Microfone desligado", "Microphone off" }, mic_mudo_d = { "Toque no botão do microfone para ligar de novo.", "Tap the microphone button to turn it back on." },
	mic_fechado = { "O microfone do Roblox está desligado", "The Roblox microphone is off" }, mic_fechado_d = { "Toque no desenho do microfone no topo da tela, ao lado do menu do Roblox. Ele começa sempre desligado.", "Tap the microphone icon at the top of the screen, next to the Roblox menu. It always starts off." },
	mic_servidor = { "A voz está desligada neste jogo", "Voice is off in this game" }, mic_servidor_d = { "O Roblox só liga a voz em lugares de até 100 pessoas. O dono do jogo precisa mudar esse número.", "Roblox only turns voice on in places for up to 100 people. The owner of the game has to change that number." },
	mic_servidor_adm = { "Este lugar aceita {n} pessoas e o Roblox só liga a voz com 100 ou menos. No painel do jogo: Configurações, Lugares, o lugar com a estrela, Acesso. Troque {n} por 10 e salve.", "This place allows {n} people and Roblox only turns voice on with 100 or fewer. On the game's dashboard: Settings, Places, the starred place, Access. Change {n} to 10 and save." },
	mic_conta = { "A sua conta está sem voz", "Voice is off on your account" }, mic_conta_d = { "Nas configurações do Roblox, em Privacidade, ligue o chat de voz. Ele pede idade confirmada, 13 anos ou mais. Depois entre no jogo de novo.", "In the Roblox settings, under Privacy, turn on voice chat. It requires a verified age, 13 or older. Then join the game again." },
	mic_espera = { "O microfone ainda não chegou", "The microphone hasn't arrived yet" }, mic_espera_d = { "Deixe o Roblox usar o microfone do aparelho, saia do jogo e entre de novo.", "Let Roblox use your device's microphone, leave the game and join again." },
	mic_sem = { "Sem microfone? O megafone tem frases prontas e uma sirene. Ele ouve do mesmo jeito.", "No microphone? The megaphone has ready-made lines and a siren. It hears those too." },

	-- como sobreviver
	aj_1 = { "Correr faz barulho. O megafone, muito mais. Agachar, nenhum.", "Running is loud. The megaphone is much louder. Crouching is silent." }, aj_2 = { "A lanterna mostra o caminho para você e você para ele.", "Your flashlight shows you the way, and shows it you." }, aj_3 = { "Esconda-se antes que ele veja. Se ele parar na sua frente, prenda a respiração.", "Hide before it sees you. If it stops in front of you, hold your breath." },
	aj_4 = { "Ele lembra dos esconderijos usados e finge que foi embora.", "It remembers used hiding places and pretends to leave." }, aj_5 = { "Quem cai pode ser levantado. Fiquem perto.", "Anyone who falls can be helped up. Stay close." }, aj_teclas = { "WASD andar · Shift correr · C agachar · F lanterna · R bateria · E usar · G megafone · V microfone", "WASD move · Shift run · C crouch · F flashlight · R battery · E use · G megaphone · V microphone" },
	aj_controle = { "L3 correr · B agachar · Y lanterna · X usar · A pular · ◄ megafone", "L3 run · B crouch · Y flashlight · X use · A jump · ◄ megaphone" },

	-- arquivo (documentos): título e texto
	doc_livro = { "Livro da recepção", "Reception register" }, doc_livro_t = { "14 de novembro de 1997. Doze hóspedes, doze chaves entregues. Às seis, treze desceram para o café. Conferi três vezes. Todos eles tinham um rosto que eu conhecia.", "November 14, 1997. Twelve guests, twelve keys handed out. At six, thirteen came down for breakfast. I checked three times. Every one of them had a face I knew." },
	doc_hospedes = { "Bilhete dobrado", "Folded note" }, doc_hospedes_t = { "Se ouvir passos sem sapato, entre no armário e feche a porta. Ele para e escuta. Não respire. Conte até cinco depois que ele sair. Depois conte de novo.", "If you hear bare footsteps, get in the wardrobe and close the door. It stops and listens. Don't breathe. Count to five after it leaves. Then count again." },
	doc_gerente = { "Memorando da gerência", "Management memo" }, doc_gerente_t = { "Troquei o código do elevador de carga. São três números e cada um está numa fita: a hora em que o relógio parou, o quarto onde começou e quantos saíram. Quem não assistiu, não desce.", "I changed the freight elevator code. Three numbers, one on each tape: the hour the clock stopped, the room where it began, and how many left. If you haven't watched, you don't go down." },
	doc_malas = { "Etiquetas de bagagem", "Luggage tags" }, doc_malas_t = { "Treze malas no porão. Doze etiquetas com nome. A última diz só MENSAGEIRO, e está vazia. Pelo peso, nunca esteve.", "Thirteen suitcases in the basement. Twelve tags with names. The last one just says BELLHOP, and it is empty. By the weight, it never was." },
	doc_noivos = { "Cartão da lua de mel", "Honeymoon card" }, doc_noivos_t = { "Meu amor, você foi buscar gelo às duas e voltou às duas e dez. Às duas e quinze bateram na porta. Era você, com o gelo.", "My love, you went for ice at two and came back at ten past. At a quarter past there was a knock. It was you, with the ice." },
	doc_desenho = { "Desenho de criança", "Child's drawing" }, doc_desenho_t = { "Quatro bonecos de mãos dadas: eu, mamãe, papai e papai. O segundo papai não tem rosto. Embaixo, em giz vermelho: “ele carrega a gente”.", "Four figures holding hands: me, mommy, daddy and daddy. The second daddy has no face. Below, in red crayon: “it carries us”." },
	doc_jornalista = { "Bloco de anotações", "Notebook" }, doc_jornalista_t = { "Terceira noite. Ele desiste rápido demais. Ouvi os passos indo embora e saí. Os passos tinham ido. Ele não.", "Third night. It gives up too quickly. I heard the footsteps leave and came out. The footsteps had left. It hadn't." },
	doc_ultima_noite = { "Papel de parede arranhado", "Scratched wallpaper" }, doc_ultima_noite_t = { "A luz não assusta ele. A luz mostra onde a gente está. Apaguei a lanterna e ele passou a um palmo de mim. Tinha cheiro de mala fechada.", "Light doesn't scare it. Light shows it where we are. I turned off my flashlight and it passed a hand's width from me. It smelled like a closed suitcase." },
	doc_espelhos = { "Pedido à camareira", "Note to housekeeping" }, doc_espelhos_t = { "Por favor, cubram todos os espelhos do 108. Um dos reflexos chega atrasado. Ontem ele nem veio: ficou do lado de cá.", "Please cover every mirror in 108. One of the reflections arrives late. Yesterday it didn't come at all: it stayed on this side." },
	doc_mesa = { "Comanda da mesa 13", "Table 13 order slip" }, doc_mesa_t = { "Mesa posta para doze. O garçom trouxe treze pratos. Ninguém reclamou. Ninguém lembra quem pediu.", "Table laid for twelve. The waiter brought thirteen plates. Nobody complained. Nobody remembers who ordered." },
	doc_cozinha = { "Bilhete do cozinheiro", "The cook's note" }, doc_cozinha_t = { "O monta-cargas sobe sozinho às três. Sempre vazio. Ontem trouxe o meu avental dobrado. Eu estava de avental.", "The dumbwaiter comes up on its own at three. Always empty. Last night it brought my apron, folded. I was wearing my apron." },
	doc_lavanderia = { "Rol da lavanderia", "Laundry list" }, doc_lavanderia_t = { "104: dois lençóis. 106: dois lençóis. Sem quarto: um uniforme de mensageiro, sem nome, molhado por dentro. Ele pediu para deixar pendurado. Disse que veste depois.", "104: two sheets. 106: two sheets. No room: one bellhop uniform, no name, wet on the inside. He asked me to leave it hanging. He said he will put it on later." },
	doc_lab = { "Caderno do retratista", "The portraitist's notebook" }, doc_lab_t = { "Tirei doze moldes. Toda noite um amanhece mais liso, como se uma mão passasse por cima. Ele não rouba o rosto: ensaia. No espelho erra sempre a mesma coisa. Não obedece.", "I took twelve casts. Every night one is smoother by morning, as if a hand had wiped it. It does not steal a face: it rehearses. In the mirror it always gets one thing wrong. It does not obey." },
	arq_escolha = { "Escolha um papel da lista.", "Pick a paper from the list." }, arq_falta = { "Ainda não encontrado", "Not found yet" }, arq_conta = { "{a} de {b} papéis", "{a} of {b} papers" },

	-- a etapa do saguão (reflexo_*), as frases dele com a cara de um colega (imita_*) (a loja está logo depois)
	reflexo_tit = { "UM A MAIS", "ONE TOO MANY" }, reflexo_sub = { "Reflexo obedece. Ele, não.", "Reflections obey. It does not." }, reflexo_dica = { "Pisque a lanterna ou agache: reflexo faz igual.", "Blink your flashlight or crouch: a reflection does the same." },
	reflexo_certo = { "ERA ELE", "IT WAS THIS ONE" }, reflexo_certo_sub = { "{quem} achou a imitação. O elevador abriu.", "{quem} found the imitation. The elevator is open." }, reflexo_errado = { "ERA SÓ UM REFLEXO", "IT WAS ONLY A REFLECTION" },
	reflexo_errado_sub = { "Agora ele vem. Chances: {n}", "Now it is coming. Tries left: {n}" }, reflexo_tempo = { "ELE CANSOU DE ESPERAR", "IT GOT TIRED OF WAITING" }, reflexo_fim_sub = { "O elevador abriu, mas ele vem junto. CORRA", "The elevator opened, but it is coming too. RUN" },
	imita_r1 = { "sou eu. pode abrir.", "it's me. you can open." }, imita_r2 = { "o falso é o outro.", "the fake is the other one." }, imita_r3 = { "não me aponte. por favor.", "don't point at me. please." },
	-- o botão de susto dos admins
	adm_tit = { "SERVIÇO DE QUARTO", "ROOM SERVICE" }, adm_sub = { "Escolha quem recebe a visita dele.", "Pick who gets a visit from it." }, adm_assustar = { "Assustar", "Scare" }, adm_todos = { "Assustar todos", "Scare everyone" },
	adm_mim = { "Testar em mim", "Try it on me" }, adm_so = { "Só você está aqui. Teste em você.", "Only you are here. Try it on yourself." }, adm_foi = { "Ele está indo até {quem}.", "It is on its way to {quem}." },
	adm_foi_n = { "Ele está indo até {n} pessoas.", "It is on its way to {n} people." }, adm_ok = { "{quem} levou o susto!", "{quem} got scared!" }, adm_reduzido = { "{quem} usa sustos reduzidos: só a luz apagou.", "{quem} has scares reduced: only the lights went out." },
	adm_ocupado = { "{quem} não pode agora. Tente daqui a pouco.", "{quem} can't right now. Try again soon." }, adm_carregando = { "Para {quem} foi só o grito: o corpo dele ainda está carregando.", "{quem} only got the scream: its body is still loading." },
	adm_espera = { "Calma: espere alguns segundos.", "Easy: wait a few seconds." }, adm_ninguem = { "Essa pessoa já saiu.", "That person has left." }, adm_filme = { "Na abertura e no fim da partida, não.", "Not during the opening or the ending." },
	imita_rotulo = { "MENSAGEM DO JOGO", "GAME MESSAGE" }, imita_1 = { "aqui, achei um fusível", "over here, I found a fuse" }, imita_2 = { "pode vir, ele já foi", "come on, it's gone" }, imita_3 = { "fica perto de mim", "stay close to me" },
	-- a loja "Achados e perdidos" (loja_*: a tela; lj_*: cada item, com o nome e o que faz; of_*: a oferta de quem caiu; rd_*: o radar)
	loja_tit = { "ACHADOS E PERDIDOS", "LOST AND FOUND" }, loja_sub = { "O que os hóspedes deixaram para trás", "What the guests left behind" }, loja_seu = { "Já é seu", "Owned" }, loja_gratis = { "DE GRAÇA", "FREE" },
	loja_preco = { "{n} Robux", "{n} Robux" }, loja_comprar = { "COMPRAR · {n} ROBUX", "BUY · {n} ROBUX" }, loja_trocar = { "OU {n} FICHAS", "OR {n} TOKENS" }, loja_fichas = { "{n} fichas", "{n} tokens" }, loja_tem = { "Você tem {n}", "You have {n}" },
	loja_testar = { "TESTAR", "TRY IT" }, loja_parar = { "PARAR TESTE", "STOP TEST" }, loja_testando = { "Em teste (admin)", "On trial (admin)" }, loja_usar = { "É só jogar: já está valendo.", "Just play: it is already on." },
	loja_novo = { "{item}: agora é seu!", "{item}: now it is yours!" }, loja_guardado = { "Guardado: {item}. Você tem {n}.", "Stored: {item}. You have {n}." }, loja_repetido = { "Você já tinha {item}. A compra virou {n} fichas.", "You already had {item}. The purchase became {n} tokens." },
	loja_sem_fichas = { "Faltam {n} fichas.", "You need {n} more tokens." }, loja_teste = { "Teste de admin ligado: {item}", "Admin test on: {item}" }, loja_teste_fim = { "Teste de admin desligado: {item}", "Admin test off: {item}" },
	loja_gravando = { "Compra recebida. Gravando…", "Purchase received. Saving…" }, loja_demora = { "O Roblox guardou a sua compra: ela chega sozinha em instantes, ou quando você voltar ao jogo.", "Roblox is holding your purchase: it will arrive on its own shortly, or when you come back." },
	loja_erro = { "O Roblox não abriu a compra. Tente de novo.", "Roblox did not open the purchase. Try again." },
	lj_radar = { "Radar do monstro", "Monster radar" }, lj_radar_d = { "O ponteiro mostra de que lado ele está, em que andar e a que distância, até {m} metros. Apita mais rápido quando ele chega perto. Não enxerga a imitação.", "The needle shows which side it is on, which floor and how far, up to {m} meters. Beeps faster as it gets closer. It cannot see the imitation." },
	lj_lanterna = { "Lanterna especial", "Special flashlight" }, lj_lanterna_d = { "A lanterna de busca do vigia: luz mais branca, mais forte e que chega mais longe. A mesma pilha dura {p}% mais.", "The watchman's search light: whiter, stronger and with a longer reach. The same battery lasts {p}% longer." },
	lj_corrida = { "Corrida aprimorada", "Better running" }, lj_corrida_d = { "Você corre um pouco mais rápido, cansa menos e recupera o fôlego antes.", "You run a little faster, tire less and catch your breath sooner." },
	lj_renascer = { "Renascimentos infinitos", "Infinite revives" }, lj_renascer_d = { "Caiu? O relógio volta e você levanta sozinho depois de {s} segundos. Quantas vezes precisar, em toda partida.", "Down? The watch goes back and you get up on your own after {s} seconds. As many times as you need, every match." },
	lj_vip = { "VIP do Blackwood", "Blackwood VIP" }, lj_vip_d = { "Fichas em dobro no fim de cada partida, uma pilha extra no bolso ao começar, o megafone dourado e o traje de Hóspede de Honra.", "Double tokens at the end of every match, a spare battery at the start, the golden megaphone and the Guest of Honor outfit." },
	lj_skins = { "Uniformes do hotel", "Hotel uniforms" }, lj_skins_d = { "Quatro uniformes de 1997: mensageiro, governanta, zelador e gerente. Troque quando quiser. Muda só a aparência.", "Four 1997 uniforms: bellhop, housekeeper, janitor and manager. Swap whenever you like. Changes your looks only." },
	-- o guarda-roupa (gr_*: a tela; tr_*: cada traje)
	gr_tit = { "GUARDA-ROUPA", "WARDROBE" }, gr_sub = { "Todos veem a sua roupa. A imitação também.", "Everyone sees your outfit. So does the imitation." }, gr_abrir = { "ESCOLHER A ROUPA", "CHOOSE AN OUTFIT" }, gr_ver = { "VER TODOS", "SEE THEM ALL" }, gr_honra = { "VER O TRAJE", "SEE THE OUTFIT" },
	gr_vestindo = { "VESTINDO", "WEARING" }, gr_vestir = { "VESTIR", "WEAR" }, gr_vip = { "SÓ PARA VIP", "VIP ONLY" }, gr_skins = { "4 por {n} Robux", "4 for {n} Robux" },
	tr_propria = { "Minha roupa", "My outfit" }, tr_mensageiro = { "Mensageiro", "Bellhop" }, tr_governanta = { "Governanta", "Housekeeper" }, tr_zelador = { "Zelador", "Janitor" }, tr_gerente = { "Gerente", "Manager" }, tr_honra = { "Hóspede de honra", "Guest of honor" },
	lj_renascer1 = { "1 renascimento", "1 revive" }, lj_renascer1_d = { "Sais de cheiro. Caiu, ou já ficou para trás? Levante na hora. Fica guardado até você usar.", "Smelling salts. Down, or already left behind? Get up right away. It is kept until you use it." },
	lj_pilhas3 = { "3 pilhas reserva", "3 spare batteries" }, lj_pilhas3_d = { "Quando o bolso esvazia, a lanterna usa estas. Ficam guardadas até você usar, em qualquer partida.", "When your pocket runs out, the flashlight uses these. They are kept until used, in any match." },
	lj_megafone = { "Megafone", "Megaphone" }, lj_megafone_d = { "De graça para todo mundo. Erga e fale no microfone: a voz ecoa pelo hotel, e ele escuta. Sem microfone, use as frases.", "Free for everyone. Raise it and speak into your microphone: your voice echoes through the hotel, and it hears you. No microphone? Use the phrases." },
	of_levantar = { "LEVANTAR AGORA", "GET UP NOW" }, of_voltar = { "VOLTAR PARA A PARTIDA", "RETURN TO THE MATCH" }, of_tem = { "você tem {n}", "you have {n}" }, of_infinito = { "O relógio volta em {a}s", "The watch goes back in {a}s" },
	of_ultima = { "TODOS CAÍRAM", "EVERYONE IS DOWN" }, of_ultima_d = { "A partida acaba em {a}s", "The match ends in {a}s" }, of_desistir = { "DEIXAR ACABAR", "LET IT END" }, of_esperando = { "Esperando a compra…", "Waiting for the purchase…" },
	levantou_inf = { "O relógio voltou. Você está de pé.", "The watch went back. You are on your feet." }, renasceu = { "Os sais fizeram efeito. De pé!", "The smelling salts worked. On your feet!" }, renasceu_outro = { "{quem} voltou!", "{quem} is back!" },
	rd_nada = { "sem sinal", "no signal" }, rd_m = { "{n} m", "{n} m" }, premio_vip = { "VIP: fichas em dobro", "VIP: double tokens" }, ac_ver = { "Ver", "Look" }, ob_achados = { "achados e perdidos", "lost and found" },
}
-- letreiros do mundo: o servidor escreve em português; cada aparelho em inglês troca o seu
T.PLACAS = { ["ACESSO RESTRITO"] = "RESTRICTED ACCESS", ["ACHADOS E PERDIDOS"] = "LOST AND FOUND", ["DEPÓSITO"] = "STORAGE", ["ELEVADORES"] = "ELEVATORS", ["GARAGEM"] = "GARAGE", ["GERÊNCIA"] = "MANAGEMENT", ["CHAPELARIA"] = "CLOAKROOM", ["COZINHA"] = "KITCHEN", ["LAVANDERIA"] = "LAUNDRY", ["HOTEL BLACKWOOD"] = "HOTEL BLACKWOOD", ["ELEVADOR 1"] = "ELEVATOR 1", ["ELEVADOR 2"] = "ELEVATOR 2", ["ELEVADOR 3"] = "ELEVATOR 3", ["ELEVADOR 4"] = "ELEVATOR 4", ["HÁ VAGAS"] = "VACANCY",
	["MANUTENÇÃO"] = "MAINTENANCE", ["RECEPÇÃO"] = "RECEPTION", ["RESTAURANTE"] = "RESTAURANT", ["ROUPARIA"] = "LINEN ROOM", ["SAÍDA"] = "EXIT", ["SEGURANÇA"] = "SECURITY", ["SÓ FUNCIONÁRIOS"] = "STAFF ONLY" }
T.DOCS = { "doc_livro", "doc_gerente", "doc_hospedes", "doc_noivos", "doc_desenho", "doc_jornalista", "doc_ultima_noite", "doc_espelhos", "doc_malas", "doc_lavanderia", "doc_mesa", "doc_cozinha", "doc_lab" }

--- idioma a usar: a escolha do jogador ou o do aparelho ("pt-br" -> pt; qualquer outro -> en)
function T.idioma(escolha, localidade)
	if escolha == "pt" or escolha == "en" then return escolha end
	return type(localidade) == "string" and localidade:lower():sub(1, 2) == "pt" and "pt" or "en"
end

--- texto da chave no idioma, com {nome} trocado por v.nome; chave que não existe volta como "?chave" (os testes procuram)
function T.t(idioma, chave, v)
	local l = T.TEXTOS[chave]
	local s = l and l[idioma == "pt" and 1 or 2] or "?" .. tostring(chave)
	if v then
		s = s:gsub("{(%w+)}", function(k)
			local x = v[k]
			if x == nil then return "" end
			return tostring(x)
		end)
	end
	return s
end

--- número por extenso (1 a 5) para a fala de abertura
function T.numero(idioma, n) return T.TEXTOS["n_" .. n] and T.t(idioma, "n_" .. n) or tostring(n) end

--- maiúsculas com acento (string.upper só conhece o alfabeto sem acento)
local ALTAS = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ú"] = "Ú", ["ç"] = "Ç" }
function T.alto(s) return (s:upper():gsub("\195[\128-\191]", ALTAS)) end

--- m:ss
function T.tempo(s) return string.format("%d:%02d", math.floor(s / 60), math.floor(s % 60)) end

return T

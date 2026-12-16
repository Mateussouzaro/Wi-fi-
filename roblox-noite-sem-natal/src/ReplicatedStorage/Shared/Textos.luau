-- NOITE SEM NATAL: textos do jogo em português (Story: NOITE-FATIA). Diário do Prefeito: história ORIGINAL da vila
-- e do Sombra.
local T = {}

T.TITULO = "NOITE SEM NATAL"
T.CAPITULO = "Capítulo 1: A Chegada"
T.REGIAO = "Vila do Natal"

T.DIARIO = {
	{
		titulo = "Diário do Prefeito, 21 de dezembro",
		texto = "A neve não parou o dia inteiro. À meia-noite os sinos da igreja tocaram sozinhos, e não havia ninguém na torre.\n\n"
			.. "As crianças falam de um homem alto, de casaco cor de vinho, que deixa presentes rasgados nas portas. "
			.. "Pedi ao delegado que vigiasse a praça e disse a todos que era brincadeira de algum forasteiro.\n\nEu queria acreditar nisso.",
	},
	{
		titulo = "Diário do Prefeito, 23 de dezembro",
		texto = "Hoje o presente estava na MINHA porta. Dentro, só uma máscara de porcelana rachada, com um sorriso costurado em linha vermelha.\n\n"
			.. "Os mais velhos lembraram da lenda: no Natal em que a vila esquece de acender a árvore, O Sombra vem cobrar. "
			.. "Ele não quer brinquedos. Quer quem fica acordado.\n\n"
			.. "Tranquei o portão da prefeitura e escondi as três chaves de latão nas casas dos vizinhos, para que ninguém o deixasse entrar.",
	},
	{
		titulo = "Diário do Prefeito, noite de Natal",
		texto = "A árvore apagou às onze. Ouvi o sino no cinto dele descendo a rua principal, casa por casa.\n\n"
			.. "Quem se escondeu e prendeu a respiração ainda está aqui. Quem correu, eu não vi mais.\n\n"
			.. "Vou subir na torre do relógio. Se o relógio bater meia-noite com a vila acesa, talvez ele vá embora.\n\n"
			.. "Se você está lendo isto: não deixe as luzes morrerem.",
	},
}

T.DICAS = {
	saguao = "Seu ônibus quebrou na entrada da vila. Vote em COMEÇAR quando o grupo estiver pronto.",
	inicio = "Ouça o sino. Se ele tocar perto, esconda-se.",
	lanterna = "A lanterna ajuda a enxergar, mas ele vê a luz de longe.",
	correr = "Correr faz barulho e gasta fôlego.",
	esconder = "Guarda-roupas e camas escondem você. Se ele procurar, prenda a respiração.",
	caido = "Você caiu! Um amigo pode te levantar.",
	espera = "Rodada em andamento. Você entra na próxima.",
}

T.CREDITOS = {
	"NOITE SEM NATAL",
	"Um jogo original de terror natalino.",
	"Direção e ideia: o dono do projeto",
	"Modelagem, programação e áudio procedural: equipe do estúdio",
	"O Sombra é um personagem original.",
	"Obrigado por jogar!",
}

T.FIM_VITORIA = { titulo = "FIM DO CAPÍTULO 1", sub = "O relógio bateu meia-noite... e as luzes morreram.", rodape = "Continua no Capítulo 2." }
T.PEGOU = { titulo = "O SOMBRA TE PEGOU", sub = "Os amigos ainda podem te levantar..." }
T.FIM_DERROTA = { titulo = "A VILA FICOU EM SILÊNCIO", sub = "O Sombra levou todos vocês.", rodape = "Voltando ao ônibus..." }

T.AVISOS = {
	faltam_chaves = "O portão está trancado. Faltam chaves.",
	longe = "Chegue mais perto.",
	ocupado = "Já tem alguém escondido aí.",
	chave = "Chave de latão encontrada!",
	pilha = "Pilhas! A lanterna recarregou.",
	portao = "O portão da prefeitura se abriu.",
	pagina = "Página do diário encontrada.",
	reviveu = "Você levantou um amigo!",
	sem_bateria = "A bateria acabou.",
}

return T

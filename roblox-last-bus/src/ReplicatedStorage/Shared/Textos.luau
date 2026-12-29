-- Textos: o que o rádio fala, as dicas e a ajuda (PURO). A chave de cada fala do rádio é também o nome do trecho gravado em
-- Shared/Sons.radio_voz (tools/audio/proprio.py). Story: LASTBUS-INTERFACE
local Config = require(script.Parent.Config)
local T = {}
T.RADIO_NOME = "Rádio Estrada"

-- falas do rádio: [chave] = texto. As que começam por "papo" saem quando alguém liga o rádio da rodoviária ou do ônibus
T.RADIO = {
	papo1 = "Aqui é a Rádio Estrada. Se você está ouvindo, parabéns: ainda tem pilha.",
	papo2 = "A Defesa Civil informa: o abrigo no fim da estrada está aberto. Tragam casaco e juízo.",
	papo3 = "O tornado ganhou nome: O Devorador. Quem batizou já saiu da cidade.",
	papo4 = "Previsão do tempo: piora. Depois, piora mais um pouco.",
	papo5 = "O posto da avenida tem diesel. Só não tem frentista, que ele não é bobo.",
	papo6 = "Se o seu telhado passou voando por aqui, favor retirar na recepção.",
	papo7 = "Caiu um raio no milharal do vale. Estão servindo pipoca.",
	partiu = "Tem um ônibus saindo da rodoviária! Vai com fé, piloto. E com o freio de mão solto, de preferência.",
	bifurcacao = "Atenção na bifurcação: esquerda tem posto, direita tem mercado e oficina. Os dois têm diesel. Nenhum tem tempo.",
	parou = "Ônibus parado não é ponto turístico, minha gente. Acha o diesel e volta!",
	chegando = "Ele está chegando. Se as folhas começaram a andar sozinhas, essa é a sua deixa.",
	perto = "Ele está perto! Larga a coxinha e corre pro ônibus!",
	aqui = "Está em cima de vocês! Vai, vai, vai!",
	apagao = "Acabou a luz na avenida. Quem tem lanterna, tem amigo.",
	poste = "Caiu um poste bem na entrada! Procurem outra saída.",
	chamada = "Última chamada! Quem não embarcar vai viajar de tornado.",
	todos = "Todo mundo a bordo? Então pisa!",
	ficou = "Ficou gente pra trás! Tem um ponto de resgate mais à frente. Ninguém desiste de ninguém.",
	abastecido = "Tanque com diesel! Agora é só não parar pra tirar foto.",
	reserva = "Diesel na reserva. Olho na beira da pista, que alguém sempre larga um galão.",
	granizo = "Vem granizo aí. Se tiver gema, não é granizo.",
	gente = "Tem gente esperando carona na próxima parada. Conversem antes: tem lugar para uns, e tem história mal contada.",
	tunel10 = "Túnel do quilômetro dez à frente. Quem quiser respirar, entra e fecha o portão. A estrada continua do outro lado.",
	segurou = "O portão segurou! Vocês têm menos de um minuto: comam, bebam e remendem o que der.",
	cede = "O portão vai ceder! Todo mundo pro ônibus, e saiam pelo outro lado!",
	regiao2 = "Acabou a cidade. Daqui pra frente é roça, boi e poeira. E ele, claro.",
	radiador = "Esse vapor aí atrás é o radiador, gente. Na próxima parada, ponham água, ou o ônibus vira chaleira.",
	bifurcacao2 = "Bifurcação na roça: esquerda vai pela fazenda, direita vai pela cooperativa. As duas têm água e diesel.",
	boiada = "Boi na pista! Buzina aí, que boi também tem pressa.",
	poeirao = "Vem um paredão de poeira. Farol aceso e pé leve, que ninguém enxerga nada.",
	tornadinho = "Olha o filhote dele atravessando a estrada! Deixa passar, que ele não pede licença.",
	fervendo = "Esse motor está fervendo! Sem água no radiador, o ônibus não passa de bicicleta.",
	vaca = "Recebemos o relato de uma vaca voando. Repito: uma vaca.",
	tombou = "O ônibus tombou! Desce todo mundo e empurra junto, que ele volta.",
	tunel = "Estou vendo o farol de vocês! O túnel está aberto, entrem, entrem!",
	portao = "Fecha, fecha, fecha!",
	vitoria = "Conseguiram! Tem cobertor e café fraco pra todo mundo.",
	derrota = "Perdemos o sinal do ônibus. Se alguém estiver ouvindo, tenta de novo. A gente espera.",
}
T.PAPO = { "papo1", "papo2", "papo3", "papo4", "papo5", "papo6", "papo7" }

-- sobreviventes: botões da conversa e avisos (as falas deles estão em GenteDados)
T.GENTE = {
	opcoes = { vem = "VEM COM A GENTE", revista = "REVISTAR", nao = "AGORA NÃO", desce = "PEDIR PARA DESCER", carinho = "FAZER CARINHO", troca = "TROCAR 1 SUCATA", fecha = "ATÉ JÁ" },
	cheio = "NÃO CABE MAIS NINGUÉM: SÃO %d A BORDO",
	subiu = "%s SUBIU NO ÔNIBUS",
	flagra = { nunes = "%s DESCOBRIU: NUNES NÃO É MILITAR", valdo = "%s PEGOU VALDO COM AS PROVISÕES" },
	reencontro = "ZEFA E BENTO SE REENCONTRARAM!",
	cafe = "CAFÉ DE %s: CORRA MAIS SEM CANSAR",
	curou = "%s CUIDOU DE VOCÊ",
	achados = "%s ACHOU %s",
	porta = { "Abre a porta, gente!", "Toc, toc! Tem alguém aí?", "A porta, por favor!" },
	sumiu = { "Engraçado... tinha mais %s no estoque, não tinha?", "Alguém pegou %s? O estoque diminuiu sozinho.", "De novo: agora faltou %s. Isso não é o vento." },
	abrigou = "Quem ficou na parada se trancou no porão. Estão todos bem.",
	escondido = "Escuta: mais à frente, na beira da pista, eu guardei um galão e uns mantimentos. Se der tempo, para.",
}

-- dicas que aparecem uma vez por sessão: { texto no toque, texto no teclado, texto no controle } ou um texto só
T.DICAS = {
	embarcar = "Abra a porta do ônibus e entre andando. O quadro de profissões fica na parede da rodoviária.",
	dentro = "Dá para andar pelo corredor com o ônibus em movimento. Segure firme nas curvas!",
	dirigir = { "Ligue o MOTOR, solte o FREIO DE MÃO e segure ACELERA. O ônibus vira sozinho.", "R liga o motor, ESPAÇO solta o freio de mão, W acelera. O ônibus vira sozinho.", "↑ liga o motor, A solta o freio de mão, RT acelera. O ônibus vira sozinho." },
	fora = "O vento avisa antes: folhas, placas, vidros, telhas. Quando a chapa voar, corra para o ônibus.",
	galao = "Galão ocupa as duas mãos. Leve ao bocal do ônibus ou passe para um amigo que esteja mais perto.",
	sangra = "Você está com uma ferida aberta: use uma atadura ou peça ajuda a quem estiver perto.",
	fome = "Coma alguma coisa. Na cozinha do ônibus a comida rende para todos.",
	sede = "Beba água. Tem no filtro do ônibus e em garrafas.",
	caido = "Os amigos podem te levantar ou te carregar no ombro até o ônibus.",
	banco = "Descansar num banco recupera energia.",
	mochila = { "Toque num item da mochila para usar, dar a um amigo ou largar.", "V escolhe o item da mochila: E usa, F dá a um amigo e G larga.", "← escolhe o item da mochila: X usa, Y dá a um amigo e B larga." },
	mangueira = "Com o registro aberto, um segura a mangueira atrás do ônibus e os outros cuidam do diesel.",
	gente = "Tem gente ali! Chegue perto e converse. Quem subir ajuda na viagem, mas come e ocupa um banco.",
	manual = "Câmbio manual: + sobe a marcha, − reduz. Perto do limite de giro o motor não puxa.",
}

-- Como jogar: { ícone, título, texto }
T.AJUDA = {
	{ "volante", "O ÔNIBUS É A CASA", "Quem dirige só acelera e freia: ele vira sozinho. Os outros cuidam do motor, da comida e do radar." },
	{ "galao", "PAREM E ABASTEÇAM", "O diesel não chega até o abrigo. Parem nas paradas do radar, achem um galão e despejem no bocal." },
	{ "tornado", "ELE NÃO PARA", "O radar mostra quanto tempo falta. Ônibus parado perde distância o tempo todo." },
	{ "buzina", "ÚLTIMA CHAMADA", "Duas buzinadas chamam a turma. O painel mostra quem falta. Dá para entregar o galão pela porta." },
	{ "coracao", "NINGUÉM FICA PARA TRÁS", "Levante ou carregue quem caiu. Quem o vento levar aparece num ponto de resgate mais à frente." },
	{ "pessoa", "QUEM CABE NO ÔNIBUS?", "Sobreviventes esperam nas paradas. Cada um ajuda de um jeito, mas come e ocupa banco. Repare nas pistas: nem todos dizem a verdade." },
	{ "abrigo", "ENTREM NO TÚNEL", "Parem lá dentro e puxem a alavanca amarela para fechar o portão." },
}

T.FIM = {
	vitoria = { "CHEGARAM VIVOS!", "O portão fechou e ele passou reto." },
	onibus = { "O DEVORADOR LEVOU O ÔNIBUS", "Dizem que ele foi visto três cidades adiante. Ainda buzinando." },
	todos = { "NINGUÉM FICOU DE PÉ", "O vento venceu desta vez. O ônibus continua lá, esperando motorista." },
}
-- por que o terminal recusou (chaves de SalasRegra)
T.SALAS = {
	ocupada = "Este ônibus já tem uma turma", invalido = "Não deu para fazer isso", ja = "Você já está nesta sala", vazia = "Esta sala ainda não foi criada", saiu = "Este ônibus já está de partida",
	cheia = "Sala cheia", fora = "O anfitrião tirou você desta sala", amigos = "Sala só para amigos do anfitrião. Peça o código", nenhuma = "Você não está em uma sala", dono = "Só o anfitrião da sala faz isso",
	saindo = "O ônibus está de partida. Cancele para mudar", gente = "Tem mais gente na sala do que isso", codigo = "Ninguém está usando este código agora", espere = "Calma: espere um instante e tente de novo",
	lotado = "Todos os ônibus estão ocupados. Entre em uma sala", falhou = "O Roblox não conseguiu levar vocês. Tente de novo", dentro = "Saia da sala primeiro",
}

--- O recado da tela final enquanto a estrada não está inteira. km = onde esta viagem acaba
--- Nome dos destinos (sala do lobby e mapa da viagem).
T.TRAJETO = { curta = "VIAGEM CURTA", longa = "VIAGEM LONGA" }
function T.demo(km) return "Fim da demonstração: este é o abrigo provisório do km " .. km .. ". A estrada até o km 100 vem nas próximas etapas." end

--- Dica no formato do aparelho. aparelho = "toque" | "teclado" | "controle"
function T.dica(chave, aparelho)
	local d = T.DICAS[chave]
	if type(d) == "table" then return d[aparelho == "toque" and 1 or aparelho == "controle" and 3 or 2] end
	return d
end

local ACENTOS = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ú"] = "Ú", ["ü"] = "Ü", ["ç"] = "Ç", ["ñ"] = "Ñ" }
--- Distância em studs como se lê na tela: perto em metros, longe em quilômetros da estrada ("120 m", "1,2 km").
function T.longe(studs)
	if studs > 300 then return (string.format("%.1f", studs / Config.KM):gsub("%.", ",")) .. " km" end
	return math.floor(studs / 2.8 + 0.5) .. " m"
end
--- Maiúsculas com acento (string.upper só conhece letras sem acento).
function T.maiusculo(s) return (string.gsub(string.upper(s or ""), "[%z\1-\127\194-\253][\128-\191]*", ACENTOS)) end
local LISOS = {}
for menor, maior in pairs(ACENTOS) do
	local base = ({ A = "ÁÀÂÃ", E = "ÉÊ", I = "Í", O = "ÓÔÕ", U = "ÚÜ", C = "Ç", N = "Ñ" })
	for letra, lista in pairs(base) do
		if string.find(lista, maior, 1, true) then LISOS[maior], LISOS[menor] = letra, string.lower(letra) end
	end
end
--- Nome de pessoa para avisos: até `n` letras (padrão 14), com reticências.
function T.curto(nome, n)
	nome, n = nome or "", n or 14
	local t = utf8.len(nome) or #nome
	if t <= n then return nome end
	return string.sub(nome, 1, (utf8.offset(nome, n) or n) - 1) .. "…"
end
--- Sem acento, como nos letreiros de lâmpada dos ônibus (a letra de pontinhos espreme as maiúsculas acentuadas).
function T.semAcento(s) return (string.gsub(s or "", "[%z\1-\127\194-\253][\128-\191]*", LISOS)) end

return T

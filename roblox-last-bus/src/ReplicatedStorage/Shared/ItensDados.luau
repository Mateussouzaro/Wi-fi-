-- ItensDados: tudo o que se pega, para que serve e onde nasce (PURO). Story: LASTBUS-PARTIDA
-- maos = ocupa as duas mãos (não corre direito, dá para passar adiante); senão vai na mochila.
local I = {}

I.ITENS = {
	galao = { nome = "Galão de diesel", curto = "DIESEL", maos = true, peca = "item_galao", cor = 0xE0A92C, uso = "Despeje no bocal do ônibus: +20 L" },
	pneu = { nome = "Pneu de ônibus", curto = "PNEU", maos = true, peca = "item_pneu", cor = 0x4A4A4C, uso = "Troca um pneu furado" },
	bateria = { nome = "Bateria", curto = "BATERIA", maos = true, peca = "item_bateria", cor = 0xB23A2E, uso = "Recupera a parte elétrica" },
	balde = { nome = "Balde de água", curto = "BALDE", maos = true, peca = "item_balde", cor = 0x6FB3D9, uso = "Despeje no radiador, na traseira do ônibus: +10 L" },
	agua = { nome = "Garrafa de água", curto = "ÁGUA", peca = "item_agua", cor = 0x4DA3D9, sede = 45, uso = "Mata a sede. Também serve para o radiador" },
	comida = { nome = "Feijão e bolacha", curto = "COMIDA", peca = "item_comida", cor = 0xC98A3A, fome = 40, uso = "Mata a fome. Na cozinha rende para todos" },
	coxinha = { nome = "Coxinha", curto = "COXINHA", peca = "item_coxinha", cor = 0xD9962E, fome = 60, energia = 40, vida = 10, uso = "Levanta até defunto" },
	remedio = { nome = "Kit médico", curto = "REMÉDIO", peca = "item_remedio", cor = 0xD8433A, vida = 65, estanca = true, uso = "Cura bem" },
	atadura = { nome = "Atadura", curto = "ATADURA", peca = "item_atadura", cor = 0xEFEBDD, vida = 25, estanca = true, uso = "Estanca e cura um pouco" },
	ferramenta = { nome = "Caixa de ferramentas", curto = "FERRAMENTA", peca = "item_ferramenta", cor = 0xB53A2B, uso = "Todo conserto fica mais rápido. Não gasta" },
	sucata = { nome = "Sucata", curto = "SUCATA", peca = "item_sucata", cor = 0x9A5B34, uso = "Remenda a lataria e as janelas" },
	correia = { nome = "Correia do motor", curto = "CORREIA", peca = "item_correia", cor = 0x3A3A3C, uso = "Conserta o motor de vez" },
	lanterna = { nome = "Lanterna", curto = "LANTERNA", peca = "item_lanterna", cor = 0xF2D27A, uso = "Ilumina sozinha quando escurece" },
	sinalizador = { nome = "Sinalizador", curto = "SINAL", peca = "item_sinalizador", cor = 0xE5382A, uso = "Marca você no mapa de todos por 40 s" },
	radio = { nome = "Peça de rádio", curto = "RÁDIO", peca = "item_radio", cor = 0x58C48A, raro = true, uso = "São três. Alguém está transmitindo..." },
}
I.ORDEM = { "galao", "pneu", "bateria", "balde", "agua", "comida", "coxinha", "remedio", "atadura", "ferramenta", "sucata", "correia", "lanterna", "sinalizador", "radio" }
-- os que o estoque do ônibus guarda por contagem (os de mão viajam nas cargas)
I.ESTOQUE = { "agua", "comida", "coxinha", "remedio", "atadura", "sucata", "correia", "sinalizador" }

-- lugares onde itens nascem, por móvel: { x, y, z } no sistema do Roblox da própria peça (frente = -Z). `busca` = precisa procurar dentro
I.VAGAS = {
	gondola_a = { { -5, 0.1, -3.4 }, { 5, 0.1, -3.2 } }, gondola_b = { { -6, 0.1, -3.2 }, { 4, 0.1, 3.4 } }, gondola_c = { { 1, 0.1, -3.3 } }, gondola_tombada = { { 5, 0.1, 3.6 } },
	caixa_mercado = { { 0, 3.85, 1 } }, bancada_oficina = { { -3.2, 3.65, -0.4 }, { 3.0, 3.65, -0.4 } }, banca_fruta = { { -2, 0.1, -2.6 } }, mesa_bar = { { 0, 3.05, 0 } },
	pallet_caixas = { { 0, 0.1, -3.4 } }, estante_pecas = { { 0, 0.1, -2.6 } }, compressor = { { 0, 0.1, -3.0 } },
	mesa_roca = { { 4.6, 0.1, 0 } }, fardo_pilha = { { 0, 0.1, -5.6 } }, sacaria_a = { { 0, 0.1, -3.6 } }, sacaria_b = { { 0, 0.1, -3.6 } }, latoes = { { 1.2, 0.1, -5.4 } },
	prateleira_agro = { { 3.2, 0.1, -3.4 } }, carroca = { { 5.6, 0.1, -4 } }, sofa_velho = { { 0, 0.1, -3.2 } }, cama_simples = { { -3.2, 0.1, -1 } },
}
I.BUSCA = {
	geladeira = { "PROCURAR NA GELADEIRA", { 0, 3, -2.2 } }, freezer = { "PROCURAR NO FREEZER", { 0, 3.6, -2.4 } }, estante_estoque = { "REVIRAR A PRATELEIRA", { 0, 3, -2.8 } },
	pallet_caixas = { "ABRIR AS CAIXAS", { 0, 3, -2.8 } }, estante_pecas = { "PROCURAR PEÇAS", { 0, 3, -1.8 } }, maquina_lanche = { "SACUDIR A MÁQUINA", { 0, 3, -2.2 } },
	geladeira_casa = { "PROCURAR NA GELADEIRA", { 0, 3, -3.7 } }, guarda_louca = { "ABRIR O GUARDA-LOUÇA", { 0, 3, -2.7 } }, guarda_roupa = { "REVIRAR O GUARDA-ROUPA", { 0, 3, -2.6 } },
	tulha_ferramentas = { "VASCULHAR AS FERRAMENTAS", { 0, 3.4, -1.6 } }, galinheiro = { "PROCURAR OVOS", { 0, 3, 4.4 } }, arquivo_aco = { "ABRIR O ARQUIVO", { 0, 3.2, -4.4 } },
	mesa_escritorio = { "OLHAR AS GAVETAS", { 0, 3, -4.4 } }, prateleira_agro = { "REVIRAR A PRATELEIRA", { -1.6, 3, -2.8 } },
}

-- o que nasce em cada lugar. fixo = garantido (nunca falta o mínimo); sorteio = pesos por vaga livre; porGente = mais água e comida por jogador acima de 2
I.LUGARES = {
	rodoviaria = { fixo = { "agua", "comida", "atadura", "lanterna" }, vagas = 3, pesos = { agua = 3, comida = 3, sucata = 2, sinalizador = 1 } },
	posto = {
		fixo = { "agua", "comida", "sucata", "correia", "pneu" },
		porGente = true, vagas = 5, pesos = { agua = 4, comida = 3, coxinha = 2, sucata = 3, sinalizador = 1, atadura = 2, bateria = 1 },
	},
	mercado = {
		fixo = { "agua", "agua", "comida", "comida", "remedio", "atadura" },
		porGente = true, vagas = 9, pesos = { agua = 5, comida = 5, coxinha = 2, remedio = 1, atadura = 2, sinalizador = 1, lanterna = 1 },
	},
	oficina = { fixo = { "galao", "galao", "correia", "ferramenta", "sucata", "pneu" }, vagas = 3, pesos = { sucata = 4, correia = 1, bateria = 2, galao = 1 } },
	fazenda = {
		fixo = { "comida", "comida", "agua", "atadura", "sucata", "pneu" },
		porGente = true, vagas = 7, pesos = { agua = 3, comida = 5, coxinha = 1, sucata = 3, atadura = 2, lanterna = 1, remedio = 1 },
	},
	cooperativa = {
		fixo = { "agua", "correia", "ferramenta", "sucata", "sucata", "pneu" },
		porGente = true, vagas = 6, pesos = { agua = 3, comida = 2, sucata = 4, correia = 1, bateria = 1, sinalizador = 1, remedio = 1, atadura = 1 },
	},
}
I.EXTRA_POR_JOGADOR = { "agua", "comida" } -- a cada jogador além do segundo

--- Sorteia a lista de itens de um lugar. `sorte()` devolve 0..1.
function I.sorteia(lugar, nJogadores, sorte)
	local L = I.LUGARES[lugar]
	if not L then return {} end
	local r = {}
	for _, k in ipairs(L.fixo) do table.insert(r, k) end
	local chaves, total = {}, 0
	for _, k in ipairs(I.ORDEM) do
		if L.pesos[k] then
			table.insert(chaves, k)
			total = total + L.pesos[k]
		end
	end
	for _ = 1, L.vagas do
		local x = sorte() * total
		for _, k in ipairs(chaves) do
			x = x - L.pesos[k]
			if x <= 0 then
				table.insert(r, k)
				break
			end
		end
	end
	if L.porGente then
		for i = 3, nJogadores do table.insert(r, I.EXTRA_POR_JOGADOR[(i % #I.EXTRA_POR_JOGADOR) + 1]) end
	end
	return r
end

return I

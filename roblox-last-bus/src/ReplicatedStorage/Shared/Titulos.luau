-- Titulos: o prêmio engraçado de cada um no fim da viagem (PURO). stats = números de Jogadores.stats. Story: LASTBUS-PARTIDA
local T = {}

T.LISTA = {
	{ id = "cnh", titulo = "QUEM DEU A CNH?", frase = "%d batidas. O poste não se mexeu, viu?", campo = "batidas", minimo = 2 },
	{ id = "milagre", titulo = "MECÂNICO DO MILAGRE", frase = "%d consertos com barbante e fé.", campo = "consertos", minimo = 1 },
	{ id = "anjo", titulo = "ANJO DA GUARDA", frase = "Tirou %d do vento. Capa não inclusa.", campo = "resgates", minimo = 1 },
	{ id = "ultimo", titulo = "ÚLTIMO A EMBARCAR", frase = "Subiu com o ônibus andando. De novo.", campo = "ultimo", minimo = 1 },
	{ id = "frentista", titulo = "FRENTISTA DO ANO", frase = "%d litros. Esqueceu de calibrar o pneu.", campo = "litros", minimo = 10 },
	{ id = "chef", titulo = "MASTERCHEF DO APOCALIPSE", frase = "%d pratos feitos na curva.", campo = "pratos", minimo = 1 },
	{ id = "coracao", titulo = "SEMPRE CABE MAIS UM", frase = "Acolheu %d pessoa(s) e não cobrou passagem.", campo = "acolheu", minimo = 2 },
	{ id = "burro", titulo = "MULA DE CARGA", frase = "Carregou %d trambolhos no braço.", campo = "pesados", minimo = 2 },
	{ id = "doutor", titulo = "PLANTÃO SEM FIM", frase = "%d curativos. Sem convênio.", campo = "curas", minimo = 1 },
	{ id = "buzina", titulo = "BUZINA DE OURO", frase = "%d buzinadas. O bairro agradece.", campo = "buzinas", minimo = 6 },
	{ id = "volante", titulo = "BRAÇO NA JANELA", frase = "Dirigiu %d segundos sem dar carona.", campo = "dirigiu", minimo = 40 },
	{ id = "sacola", titulo = "SACOLEIRO PROFISSIONAL", frase = "Achou %d coisas. Metade era dele.", campo = "itens", minimo = 4 },
	{ id = "vento", titulo = "PASSAGEIRO DO VENTO", frase = "Voou %d vez(es) sem passagem.", campo = "resgatado", minimo = 1 },
	{ id = "maratona", titulo = "MARATONISTA DE CHINELO", frase = "Correu %d metros atrás do ônibus.", campo = "andou", minimo = 700, divide = 3.6 },
	{ id = "fiscal", titulo = "ALFÂNDEGA DO CORREDOR", frase = "Revistou %d bolsas. Achou bala de hortelã.", campo = "revistas", minimo = 2 },
	{ id = "prosa", titulo = "BOA PROSA", frase = "Puxou %d conversas. O ônibus que esperasse.", campo = "conversas", minimo = 4 },
	{ id = "locutor", titulo = "LOCUTOR DA VIAGEM", frase = "Mandou %d recados no grito.", campo = "frases", minimo = 5 },
	{ id = "faztudo", titulo = "PAU PRA TODA OBRA", frase = "Fez %d serviços e não cobrou nenhum.", campo = "tarefas", minimo = 3 },
}
T.PADRAO = {
	{ titulo = "TURISTA", frase = "Veio pela paisagem. Que paisagem." },
	{ titulo = "DORMIU NO PONTO", frase = "Acordou no abrigo e perguntou se já chegou." },
	{ titulo = "SÓ OLHANDO", frase = "Alguém precisava ver tudo isso acontecer." },
	{ titulo = "COPILOTO DE BANCO", frase = "Freou junto em todas as curvas." },
	{ titulo = "FISCAL DO CORREDOR", frase = "Conferiu se todo mundo estava em pé. Estava." },
	{ titulo = "A JANELA É MINHA", frase = "Garantiu o melhor lugar e não largou mais." },
	{ titulo = "TORCIDA ORGANIZADA", frase = "Gritou \"vai, vai, vai\" por dez quilômetros." },
	{ titulo = "BANCO DE RESERVAS", frase = "Estava prontíssimo. Só faltou alguém chamar." },
}

--- lista = { { id, stats }, ... } -> { [id] = { titulo, frase } }. Cada título sai uma vez; ganha quem tem o maior número.
function T.escolhe(lista)
	local r, livre = {}, {}
	for _, q in ipairs(lista) do table.insert(livre, q) end
	for _, t in ipairs(T.LISTA) do
		local melhor, valor, onde = nil, 0, nil
		for i, q in ipairs(livre) do
			local v = q.stats[t.campo] or 0
			if v >= t.minimo and v > valor then melhor, valor, onde = q, v, i end
		end
		if melhor then
			r[melhor.id] = { titulo = t.titulo, frase = string.find(t.frase, "%d", 1, true) and string.format(t.frase, math.floor(valor / (t.divide or 1) + 0.5)) or t.frase }
			table.remove(livre, onde)
		end
	end
	for i, q in ipairs(livre) do
		local p = T.PADRAO[(i - 1) % #T.PADRAO + 1]
		r[q.id] = { titulo = p.titulo, frase = p.frase }
	end
	return r
end

return T

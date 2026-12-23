-- HotelDados: a planta do Hotel Blackwood em dados (Story: FACELESS-SISTEMAS). Nada aqui toca o mundo: Shared/Planta transforma
-- estes dados em paredes, pisos, portas, móveis, colisões e pontos; ServerStorage/Modules/Hotel constrói; tests/test_planta.lua
-- confere. Medidas em studs, de eixo a eixo, malha de 5 (design/kit.md). x = leste, z = sul, y = altura do piso pronto.
--
-- Itens: { chave, lado = "N|S|L|O", c = coordenada ao longo da parede } encosta na parede do ambiente (frente para dentro);
--        { chave, x =, z =, r = "N|S|L|O" ou graus } fica solto, com a frente virada para r.
--   y = altura acima do piso do ambiente; d = afastamento extra da parede; e = "b"/"c" estrago; id = nome para o jogo achar;
--   cima = { { chave, dx =, dz =, r =, y = } } põe em cima do móvel (coordenadas locais dele); livre = true não conta como obstáculo.
-- Nos quartos os lados são P (porta), F (fundo), E (esquerda), D (direita) e a posição é u (para a direita) e p (para dentro).
local D = {}

D.S, D.T, D.P = -14, 0, 14 -- subsolo, térreo, 1º andar
D.PE = 12 -- pé-direito de uma fileira de parede

--------------------------------------------------------------------------------------------------------------- ambientes
-- parede/piso/teto = acabamento (Shared/Acabamentos); luz = circuito; som = tipo de passo
D.AMBIENTES = {
	{ id = "saguao", nome = "Saguão", en = "Grand Lobby", x0 = -30, z0 = 0, x1 = 30, z1 = 50, y = 0, alt = 26, parede = "saguao", piso = "ladrilho_saguao", teto = "teto_madeira", luz = "terreo", som = "azulejo",
		plataformas = { { x0 = -30, z0 = 0, x1 = -20, z1 = 20, y = 14, esp = 2, piso = "carpete_vinho" }, { x0 = 20, z0 = 0, x1 = 30, z1 = 20, y = 14, esp = 2, piso = "carpete_vinho" },
			{ x0 = -10, z0 = 0, x1 = 10, z1 = 10, y = 7, esp = 7, piso = "taco", lado = "mogno" }, { x0 = -20, z0 = 0, x1 = -10, z1 = 10, y = 7, esp = 7, lado = "mogno", base = true },
			{ x0 = 10, z0 = 0, x1 = 20, z1 = 10, y = 7, esp = 7, lado = "mogno", base = true } },
		lances = { { x = -5, z = 20, y = 0, r = "N", tipo = "nobre" }, { x = 5, z = 20, y = 0, r = "N", tipo = "nobre" },
			{ x = -10, z = 5, y = 7, r = "O", tipo = "nobre" }, { x = 10, z = 5, y = 7, r = "L", tipo = "nobre" } } },
	{ id = "escritorio", nome = "Escritório da gerência", en = "Manager's Office", x0 = -55, z0 = 20, x1 = -30, z1 = 45, y = 0, alt = 12, parede = "escritorio", piso = "taco", teto = "teto_gesso", luz = "terreo", som = "madeira" },
	{ id = "seguranca", nome = "Sala de segurança", en = "Security Room", x0 = 30, z0 = 0, x1 = 55, z1 = 20, y = 0, alt = 12, parede = "concreto", piso = "cimento", teto = "concreto", luz = "seguranca", som = "concreto" },
	{ id = "elevador1", nome = "Elevador 1", en = "Elevator 1", x0 = 30, z0 = 25, x1 = 40, z1 = 35, y = 0, alt = 12, parede = "concreto", piso = "cimento", teto = "concreto", luz = "elevador", som = "metal", tecnico = true },
	{ id = "elevador2", nome = "Elevador 2", en = "Elevator 2", x0 = 30, z0 = 35, x1 = 40, z1 = 45, y = 0, alt = 12, parede = "concreto", piso = "cimento", teto = "concreto", luz = "elevador", som = "metal", tecnico = true },
	{ id = "elevador2s", nome = "Elevador 2", en = "Elevator 2", x0 = 30, z0 = 35, x1 = 40, z1 = 45, y = -14, alt = 12, parede = "concreto", piso = "cimento", teto = "concreto", luz = "elevador", som = "metal", tecnico = true },
	{ id = "escada_servico", nome = "Escada de serviço", en = "Service Stairs", x0 = -30, z0 = -10, x1 = 0, z1 = 0, y = -14, alt = 26, parede = "concreto", piso = "cimento", teto = "concreto", luz = "subsolo", som = "concreto",
		pisos = { { x0 = -30, z0 = -10, x1 = -20, z1 = 0, y = 0 } },
		lances = { { x = 0, z = -5, y = -14, r = "O", tipo = "concreto" }, { x = -10, z = -5, y = -7, r = "O", tipo = "concreto" } } },
	{ id = "corredor_a", nome = "Corredor do 1º andar", en = "First Floor Hallway", x0 = -30, z0 = -10, x1 = 80, z1 = 0, y = 14, alt = 12, parede = "corredor", piso = "carpete_vinho", teto = "teto_gesso", luz = "andar", som = "carpete" },
	{ id = "corredor_b", nome = "Corredor do 1º andar", en = "First Floor Hallway", x0 = 70, z0 = -60, x1 = 80, z1 = -10, y = 14, alt = 12, parede = "corredor", piso = "carpete_vinho", teto = "teto_gesso", luz = "andar", som = "carpete" },
	{ id = "emerg_alta", nome = "Escada de emergência", en = "Emergency Stairs", x0 = 70, z0 = -90, x1 = 80, z1 = -60, y = 0, alt = 26, parede = "concreto", piso = "cimento", teto = "concreto", luz = "subsolo", som = "concreto",
		pisos = { { x0 = 70, z0 = -70, x1 = 80, z1 = -60, y = 14 } },
		lances = { { x = 75, z = -90, y = 0, r = "S", tipo = "concreto" }, { x = 75, z = -80, y = 7, r = "S", tipo = "concreto" } } },
	{ id = "emerg_patamar", nome = "Escada de emergência", en = "Emergency Stairs", x0 = 60, z0 = -100, x1 = 80, z1 = -90, y = 0, alt = 12, parede = "concreto", piso = "cimento", teto = "concreto", luz = "subsolo", som = "concreto" },
	{ id = "emerg_baixa", nome = "Escada de emergência", en = "Emergency Stairs", x0 = 60, z0 = -90, x1 = 70, z1 = -60, y = -14, alt = 26, parede = "concreto", piso = "cimento", teto = "concreto", luz = "subsolo", som = "concreto",
		pisos = { { x0 = 60, z0 = -70, x1 = 70, z1 = -60, y = -14 } },
		lances = { { x = 65, z = -70, y = -14, r = "N", tipo = "concreto" }, { x = 65, z = -80, y = -7, r = "N", tipo = "concreto" } } },
	{ id = "tecnico_a", nome = "Corredor técnico", en = "Maintenance Corridor", x0 = 0, z0 = -10, x1 = 70, z1 = 0, y = -14, alt = 12, parede = "tecnico", piso = "lajota", teto = "concreto", luz = "subsolo", som = "azulejo" },
	{ id = "tecnico_b", nome = "Corredor técnico", en = "Maintenance Corridor", x0 = 60, z0 = -60, x1 = 70, z1 = -10, y = -14, alt = 12, parede = "tecnico", piso = "lajota", teto = "concreto", luz = "subsolo", som = "azulejo" },
	{ id = "geradores", nome = "Sala dos geradores", en = "Generator Room", x0 = 0, z0 = -40, x1 = 30, z1 = -10, y = -14, alt = 12, parede = "concreto", piso = "cimento", teto = "teto_ondulado", luz = "subsolo", som = "concreto" },
	{ id = "porao", nome = "Porão", en = "Cellar", x0 = 30, z0 = -40, x1 = 60, z1 = -10, y = -14, alt = 12, parede = "concreto", piso = "cimento", teto = "teto_ondulado", luz = "subsolo", som = "concreto" },
	{ id = "estacionamento", nome = "Estacionamento", en = "Parking Garage", x0 = 40, z0 = 0, x1 = 120, z1 = 60, y = -14, alt = 12, parede = "concreto", piso = "cimento", teto = "concreto", luz = "garagem", som = "concreto" },
	{ id = "rampa", nome = "Rampa de saída", en = "Exit Ramp", x0 = 120, z0 = 10, x1 = 150, z1 = 30, y = -14, alt = 26, parede = "concreto", piso = "cimento", teto = false, luz = "garagem", som = "concreto", aberto = { L = true }, fora = true,
		pisos = {}, rampas = { { x0 = 120, z0 = 10, x1 = 150, z1 = 30, y0 = -14, y1 = 0 } } },
}

----------------------------------------------------------------------------------------------------------------- vãos
-- eixo "x": parede em x = pos, centro z = c; eixo "z": parede em z = pos, centro x = c. y = piso do vão.
-- tipo porta (5 x 8,5) | arco (8 x 10,5) | janela (5 x 7 a 2,5) | vazio (sem parede; larg).
-- porta = modelo; frente = lado de quem vê a maçaneta/número; tranca = chave | energia | fusiveis | final | fechada
D.VAOS = {
	{ id = "principal", eixo = "z", pos = 50, c = 0, y = 0, tipo = "arco", porta = "porta_principal", frente = "N", tranca = "fechada", fixa = true, fora = true },
	{ id = "escritorio", eixo = "x", pos = -30, c = 25, y = 0, tipo = "porta", porta = "porta_servico", frente = "L", placa = "GERÊNCIA" },
	{ id = "restaurante", eixo = "x", pos = -30, c = 10, y = 0, tipo = "porta", porta = "porta_servico", frente = "L", tranca = "fechada", placa = "RESTAURANTE", fora = true },
	{ id = "servico", eixo = "z", pos = 0, c = -25, y = 0, tipo = "porta", porta = "porta_servico", frente = "S", tranca = "chave", placa = "SÓ FUNCIONÁRIOS" },
	{ id = "seguranca", eixo = "x", pos = 30, c = 10, y = 0, tipo = "porta", porta = "porta_seguranca", frente = "O", tranca = "fusiveis", placa = "SEGURANÇA" },
	{ id = "elev1", eixo = "x", pos = 30, c = 30, y = 0, tipo = "arco", moldura = "O" },
	{ id = "elev2", eixo = "x", pos = 30, c = 40, y = 0, tipo = "arco", moldura = "O" },
	{ id = "elev2s", eixo = "x", pos = 40, c = 40, y = -14, tipo = "arco", moldura = "L" },
	{ id = "mez_o", eixo = "z", pos = 0, c = -25, y = 14, tipo = "arco" },
	{ id = "mez_l", eixo = "z", pos = 0, c = 25, y = 14, tipo = "arco" },
	{ id = "serv_base", eixo = "x", pos = 0, c = -5, y = -14, tipo = "vazio", larg = 10 },
	{ id = "l_andar", eixo = "z", pos = -10, c = 75, y = 14, tipo = "vazio", larg = 10 },
	{ id = "q102", eixo = "z", pos = -10, c = -5, y = 14, tipo = "porta", porta = "porta_quarto", frente = "S", tranca = "fechada", numero = 102, fora = true },
	{ id = "q105", eixo = "z", pos = -10, c = 55, y = 14, tipo = "porta", porta = "porta_quarto", frente = "S", tranca = "fechada", numero = 105, fora = true, e = "b" },
	{ id = "manutencao", eixo = "x", pos = 70, c = -45, y = 14, tipo = "porta", porta = "porta_servico", frente = "L", tranca = "fechada", placa = "MANUTENÇÃO", fora = true, boca = true },
	{ id = "rouparia", eixo = "x", pos = 80, c = -50, y = 14, tipo = "porta", porta = "porta_servico", frente = "O", tranca = "fechada", placa = "ROUPARIA", fora = true, e = "b" },
	{ id = "emergencia", eixo = "z", pos = -60, c = 75, y = 14, tipo = "porta", porta = "porta_corta_fogo", frente = "S", tranca = "energia", placa = "SAÍDA", e = "c" },
	{ id = "emerg_n1", eixo = "z", pos = -90, c = 75, y = 0, tipo = "vazio", larg = 10 },
	{ id = "emerg_n2", eixo = "z", pos = -90, c = 65, y = 0, tipo = "vazio", larg = 10 },
	{ id = "emerg_rua", eixo = "z", pos = -100, c = 70, y = 0, tipo = "porta", porta = "porta_corta_fogo", frente = "S", tranca = "fechada", placa = "SAÍDA", fora = true },
	{ id = "emerg_sub", eixo = "z", pos = -60, c = 65, y = -14, tipo = "porta", porta = "porta_corta_fogo", frente = "S" },
	{ id = "l_tecnico", eixo = "z", pos = -10, c = 65, y = -14, tipo = "vazio", larg = 10 },
	{ id = "geradores", eixo = "z", pos = -10, c = 15, y = -14, tipo = "arco" },
	{ id = "porao", eixo = "z", pos = -10, c = 45, y = -14, tipo = "porta", porta = "porta_servico", frente = "S", placa = "DEPÓSITO" },
	{ id = "ger_porao", eixo = "x", pos = 30, c = -30, y = -14, tipo = "porta", porta = "porta_servico", frente = "O", e = "b" },
	{ id = "manutencao_s", eixo = "x", pos = 70, c = -40, y = -14, tipo = "porta", porta = "porta_servico", frente = "O", tranca = "fechada", placa = "MANUTENÇÃO", fora = true, boca = true, e = "b" },
	{ id = "laboratorio", eixo = "x", pos = 60, c = -50, y = -14, tipo = "porta", porta = "porta_seguranca", frente = "L", tranca = "fechada", placa = "ACESSO RESTRITO", fora = true },
	{ id = "corta_fogo", eixo = "z", pos = 0, c = 55, y = -14, tipo = "porta", porta = "porta_corta_fogo", frente = "N", tranca = "final", placa = "GARAGEM" },
	{ id = "portao", eixo = "x", pos = 120, c = 20, y = -14, tipo = "vazio", larg = 20, portao = true },
	-- janelas (sempre para fora)
	{ id = "j_s1", eixo = "z", pos = 50, c = -20, y = 0, tipo = "janela" }, { id = "j_s2", eixo = "z", pos = 50, c = 20, y = 0, tipo = "janela" },
	{ id = "j_s3", eixo = "z", pos = 50, c = -15, y = 14, tipo = "janela" }, { id = "j_s4", eixo = "z", pos = 50, c = 0, y = 14, tipo = "janela" }, { id = "j_s5", eixo = "z", pos = 50, c = 15, y = 14, tipo = "janela" },
	{ id = "j_o1", eixo = "x", pos = -30, c = 30, y = 14, tipo = "janela" }, { id = "j_o2", eixo = "x", pos = -30, c = 40, y = 14, tipo = "janela" },
	{ id = "j_esc", eixo = "z", pos = 45, c = -40, y = 0, tipo = "janela" },
	{ id = "j_ca", eixo = "x", pos = -30, c = -5, y = 14, tipo = "janela" },
}

--------------------------------------------------------------------------------------------------------- móveis por ambiente
D.ITENS = {
	saguao = {
		{ "coluna_saguao", x = -15, z = 25, r = "N" }, { "coluna_saguao", x = 15, z = 25, r = "N" }, { "coluna_saguao", x = -15, z = 42.5, r = "N" }, { "coluna_saguao", x = 15, z = 42.5, r = "N" },
		{ "balcao_recepcao", x = -21.5, z = 33.5, r = "L", id = "balcao", cima = { { "sino_recepcao", dx = 2, dz = -0.6 }, { "telefone", dx = -5, dz = 0.2, r = 180 }, { "abajur", dx = 7.5, dz = 0 }, { "vela", dx = -8.2, dz = -0.4 },
			{ "documento", dx = -1.5, dz = 0.3, r = 12, id = "doc_livro" } } },
		{ "painel_chaves", lado = "O", c = 36, y = 6.4, id = "painel_chaves" }, { "placa_latao", lado = "O", c = 36, y = 9.15, texto = "RECEPÇÃO" },
		{ "cadeira_escritorio", x = -26.4, z = 38, r = 110 }, { "arquivo", lado = "O", c = 41.5 }, { "arquivo", lado = "O", c = 43.7, e = "b" },
		{ "tapete_saguao", x = 0, z = 35, r = "N", livre = true }, { "mesa_redonda", x = 0, z = 35.5, r = "N", cima = { { "vela", dx = 0.4, dz = 0.3 }, { "jornais", dx = -0.3, dz = 0, r = 30, esc = 0.6 } } },
		{ "poltrona", x = -5.2, z = 35.5, r = "L" }, { "poltrona", x = 5.2, z = 35.8, r = 80, e = "b" }, { "poltrona", x = 0.3, z = 41, r = 8 },
		{ "lustre", x = 0, z = 34, teto = true }, { "carrinho_malas", x = 9.5, z = 45.6, r = 65, id = "carrinho" }, { "malas", x = 15.4, z = 47.8, r = 20 }, { "malas", x = -7.5, z = 47.4, r = 160 },
		{ "relogio_carrilhao", lado = "L", c = 22.2, id = "relogio" }, { "planta_morta", x = -27, z = 47.6, r = 40 }, { "planta_morta", x = 26.6, z = 47.4, r = 200 },
		{ "quadro_b", lado = "N", c = 0, y = 21.8, esc = 1.4, luz = true }, { "vela", x = -8.2, z = 1.8, y = 7, r = 30, livre = true }, { "vela", x = -7.4, z = 1.4, y = 7, r = 0, livre = true, esc = 0.8 }, { "vela", x = 8.3, z = 1.7, y = 7, r = 70, livre = true }, { "placa_saida", lado = "S", c = 0, y = 11.4, esc = 0.8 },
		{ "arandela", lado = "S", c = -9, y = 7.5 }, { "arandela", lado = "S", c = 9, y = 7.5 }, { "arandela", lado = "O", c = 18.4, y = 7.5 }, { "arandela", lado = "O", c = 48, y = 7.5 },
		{ "arandela", lado = "L", c = 48.2, y = 7.5 }, { "arandela", lado = "L", c = 17.6, y = 7.5 }, { "arandela", lado = "N", c = -8, y = 13 }, { "arandela", lado = "N", c = 8, y = 13 },
		{ "luz_emergencia", lado = "S", c = -13.5, y = 9.4 }, { "luz_emergencia", lado = "O", c = 3, y = 9.4 }, { "luz_emergencia", lado = "L", c = 3.4, y = 9.4 },
		-- alcova oeste (porta de serviço e restaurante) e alcova leste (fusíveis e segurança)
		{ "extintor", lado = "O", c = 2.4, y = 4 }, { "malas", lado = "O", c = 16.8 }, { "caixa_fusiveis", lado = "N", c = 25, y = 5, id = "caixa_fusiveis" }, { "tubo_vertical", x = 28.4, z = 1.6, r = "N" },
		{ "cadeira", x = 21.6, z = 2.4, r = 215 }, { "elevador_teclado", lado = "L", c = 46.2, y = 6.9, id = "teclado" }, { "placa_latao", lado = "L", c = 35, y = 9.3, d = 0.31, texto = "ELEVADORES", esc = 0.5 },
		{ "entulho", x = -14.5, z = 15.4, r = 30, livre = true }, { "jornais", x = 12, z = 31, r = 70, livre = true }, { "jornais", x = -9, z = 28, r = 15, livre = true }, { "poca", x = 22, z = 38, r = 0, livre = true },
		-- balaustradas da escadaria e do mezanino
		{ "balaustrada_lance", x = -10, z = 20, y = 0, r = "N", estrutura = true }, { "balaustrada_lance", x = 10, z = 20, y = 0, r = "N", estrutura = true },
		{ "balaustrada_lance", x = -10, z = 10, y = 7, r = "O", estrutura = true }, { "balaustrada_lance", x = 10, z = 10, y = 7, r = "L", estrutura = true },
		{ "balaustrada_10", x = -20, z = 15, y = 14, r = "L", estrutura = true }, { "balaustrada_10", x = -25, z = 20, y = 14, r = "S", estrutura = true },
		{ "balaustrada_10", x = 20, z = 15, y = 14, r = "O", estrutura = true }, { "balaustrada_10", x = 25, z = 20, y = 14, r = "S", estrutura = true, e = "b" },
		{ "pilar_balaustrada", x = -10, z = 20, y = 0, r = "N", estrutura = true }, { "pilar_balaustrada", x = 10, z = 20, y = 0, r = "N", estrutura = true },
		{ "pilar_balaustrada", x = -10, z = 10, y = 7, r = "N", estrutura = true }, { "pilar_balaustrada", x = 10, z = 10, y = 7, r = "N", estrutura = true },
		{ "pilar_balaustrada", x = -20, z = 10, y = 14, r = "N", estrutura = true }, { "pilar_balaustrada", x = -20, z = 20, y = 14, r = "N", estrutura = true },
		{ "pilar_balaustrada", x = 20, z = 10, y = 14, r = "N", estrutura = true }, { "pilar_balaustrada", x = 20, z = 20, y = 14, r = "N", estrutura = true },
		-- mezanino
		{ "comoda", lado = "O", c = 14.5, y = 14, cima = { { "abajur", dx = 1.4 }, { "documento", dx = -1.2, r = 20, id = "doc_hospedes" } } }, { "quadro_a", lado = "O", c = 6, y = 21.7 },
		{ "poltrona", x = 27.5, z = 17.2, y = 14, r = "O" }, { "quadro_a", lado = "L", c = 8, y = 21.7 }, { "planta_morta", x = 28, z = 11.5, y = 14, r = 10 },
		{ "luz_emergencia", lado = "N", c = -18, y = 23 }, { "luz_emergencia", lado = "N", c = 18, y = 23 },
	},
	escritorio = {
		{ "mesa_escritorio", x = -43.5, z = 33, r = "L", id = "mesa_gerente", cima = { { "abajur", dx = 2.6, dz = -0.7 }, { "telefone", dx = -2.4, dz = 0.2, r = 180 }, { "maquina_escrever", dx = 0.3, dz = 0.3, r = 180 }, { "documento", dx = -0.9, dz = -1, r = 200, id = "doc_gerente" } } },
		{ "cadeira_escritorio", x = -47.6, z = 33.2, r = "L" }, { "poltrona", x = -37, z = 35.6, r = 80 }, { "estante", lado = "O", c = 27 }, { "estante", lado = "O", c = 34, e = "b" }, { "arquivo", lado = "S", c = -51.5 }, { "arquivo", lado = "S", c = -49.2 },
		{ "cofre", x = -52.4, z = 39.6, r = "L" }, { "guarda_roupa", lado = "N", c = -47, esconde = true }, { "cortina", lado = "S", c = -40, y = 5.6 }, { "quadro_b", lado = "O", c = 40.8, y = 6.6 }, { "quadro_a", lado = "N", c = -39.5, y = 6.4 },
		{ "planta_morta", x = -32.6, z = 42.4, r = 0 }, { "arandela", lado = "N", c = -35.6, y = 7.5 }, { "arandela", lado = "S", c = -45.2, y = 7.5 }, { "luminaria_teto", x = -42.5, z = 32.5, teto = true }, { "luz_emergencia", lado = "L", c = 33, y = 9.4 },
		{ "jornais", x = -38, z = 27, r = 60, livre = true }, { "vela", x = -53.6, z = 21.6, r = 0, livre = true },
	},
	seguranca = {
		{ "monitores", lado = "L", c = 10, y = 7.6, id = "monitores" }, { "mesa_seguranca", lado = "L", c = 10, d = 0.3, id = "mesa_seguranca", cima = { { "gravador_fita", dx = 3.5, dz = -0.6, y = -0.78, id = "gravador" }, { "telefone", dx = -3.9, dz = -0.6, y = -0.78 }, { "fita_video", dx = -2.2, dz = -0.6, y = -0.78, r = 20 } } },
		{ "cadeira_escritorio", x = 47.4, z = 12.4, r = 250 }, { "armario_metal", lado = "N", c = 34, esconde = true }, { "armario_metal", lado = "N", c = 38, e = "b" }, { "arquivo", lado = "S", c = 34.5 }, { "arquivo", lado = "S", c = 37, e = "b" },
		{ "prateleira_metal", lado = "S", c = 45 }, { "quadro_eletrico", lado = "N", c = 45, y = 5.4 }, { "extintor", lado = "O", c = 3.4, y = 4 }, { "lampada_tubular", x = 37, z = 10, r = "O", teto = true }, { "lampada_tubular", x = 48, z = 10, r = "O", teto = true },
		{ "luz_emergencia", lado = "O", c = 16.6, y = 9.4 }, { "mural_jornais", lado = "S", c = 38.2, y = 8.6, esc = 0.7 }, { "caixas", x = 52, z = 17.2, r = "N", e = "b" }, { "jornais", x = 41, z = 8, r = 100, livre = true },
	},
	elevador1 = { { "elevador_cabine", x = 35, z = 30, r = "O", y = 0, e = "b", id = "cabine1", estrutura = true } },
	elevador2 = { { "elevador_cabine", x = 35, z = 40, r = "O", y = 0, id = "cabine_t", estrutura = true } },
	elevador2s = { { "elevador_cabine", x = 35, z = 40, r = "O", y = 0, id = "cabine_s", estrutura = true } },
	escada_servico = {
		{ "luz_emergencia", lado = "O", c = -5, y = 23.4 }, { "extintor", lado = "O", c = -2.2, y = 18 }, { "tubo_vertical", x = -28.4, z = -8.4, y = 14, r = "N" }, { "lampada_tubular", x = -20, z = -5, r = "N", teto = true }, { "lampada_tubular", x = -6, z = -5, r = "N", teto = true },
		{ "corrimao_lance", x = 0, z = -9.2, y = 0, r = "O", estrutura = true }, { "corrimao_lance", x = -10, z = -9.2, y = 7, r = "O", estrutura = true }, { "luz_emergencia", lado = "N", c = -9, y = 16 }, { "quadro_eletrico", lado = "N", c = -22.6, y = 19 },
	},
	corredor_a = {
		{ "arandela", lado = "N", c = -15, y = 7.5 }, { "arandela", lado = "N", c = 5, y = 7.5, e = "b" }, { "arandela", lado = "N", c = 25, y = 7.5 }, { "arandela", lado = "N", c = 45, y = 7.5 }, { "arandela", lado = "N", c = 65, y = 7.5, e = "b" },
		{ "arandela", lado = "S", c = -14, y = 7.5 }, { "arandela", lado = "S", c = 14, y = 7.5 }, { "arandela", lado = "S", c = 38, y = 7.5 }, { "arandela", lado = "S", c = 63, y = 7.5 },
		{ "luminaria_teto", x = -10, z = -5, teto = true }, { "luminaria_teto", x = 20, z = -5, teto = true, e = "b" }, { "luminaria_teto", x = 50, z = -5, teto = true },
		{ "comoda", lado = "S", c = -4, id = "comoda_corredor", cima = { { "telefone", dx = 1.2, id = "telefone_corredor" }, { "planta_morta", dx = -1.4, esc = 0.45 } } }, { "poltrona", lado = "S", c = 4.6, e = "b" }, { "quadro_b", lado = "S", c = -4, y = 7.4 }, { "quadro_a", lado = "N", c = -11.6, y = 6.6 },
		{ "quadro_a", lado = "N", c = 41.4, y = 6.6 }, { "quadro_b", lado = "S", c = 8.4, y = 6.8 }, { "carrinho_lavanderia", lado = "N", c = 45.8 }, { "malas", lado = "N", c = 25 }, { "extintor", lado = "S", c = 42.6, y = 4 }, { "comoda", lado = "S", c = 62.8, e = "b", cima = { { "abajur", dx = 0.8 } } },
		{ "espelho", lado = "L", c = -5, y = 6.2, id = "espelho_corredor" }, { "cortina", lado = "O", c = -5, y = 5.6 }, { "luz_emergencia", lado = "S", c = 33, y = 9.6 }, { "luz_emergencia", lado = "N", c = -19, y = 9.6 }, { "luz_emergencia", lado = "L", c = -8, y = 9.6 },
		{ "placa_latao", lado = "N", c = 65, y = 10.4, texto = "101 – 108", esc = 0.6 }, { "entulho", x = 1.5, z = -6.2, r = 10, livre = true, e = "b" }, { "jornais", x = 29, z = -3, r = 45, livre = true }, { "jornais", x = 66, z = -6, r = 130, livre = true },
	},
	corredor_b = {
		{ "arandela", lado = "O", c = -18, y = 7.5 }, { "arandela", lado = "L", c = -20, y = 7.5 }, { "arandela", lado = "O", c = -34, y = 7.5, e = "b" }, { "arandela", lado = "L", c = -40, y = 7.5 }, { "arandela", lado = "O", c = -55, y = 7.5 }, { "luminaria_teto", x = 75, z = -32, teto = true },
		{ "carrinho_malas", x = 72.8, z = -26, r = "N" }, { "cadeira", lado = "O", c = -53 }, { "quadro_a", lado = "O", c = -30, y = 6.6 }, { "quadro_b", lado = "L", c = -15, y = 6.6 }, { "comoda", lado = "L", c = -40.6, cima = { { "vela", dx = 1 } } }, { "extintor", lado = "L", c = -57, y = 4 },
		{ "placa_saida", lado = "N", c = 75, y = 10.4, esc = 0.8 }, { "luz_emergencia", lado = "L", c = -36.6, y = 9.6 }, { "luz_emergencia", lado = "O", c = -57.6, y = 9.6 }, { "jornais", x = 76, z = -46, r = 20, livre = true }, { "entulho", x = 73.4, z = -38, r = 95, livre = true },
	},
	emerg_alta = { { "corrimao_lance", x = 79.2, z = -90, y = 0, r = "S", estrutura = true }, { "corrimao_lance", x = 79.2, z = -80, y = 7, r = "S", estrutura = true }, { "luz_emergencia", lado = "L", c = -64, y = 23 }, { "lampada_tubular", x = 75, z = -74, r = "L", teto = true }, { "extintor", lado = "L", c = -67, y = 18 } },
	emerg_patamar = { { "luz_emergencia", lado = "S", c = 70, y = 9.6 }, { "placa_saida", lado = "N", c = 70, y = 10.4, esc = 0.8 }, { "entulho", x = 70, z = -96.4, r = 0, livre = true }, { "caixas", x = 62.6, z = -97.4, r = "N" }, { "barril", x = 78, z = -98, r = 0 }, { "lampada_tubular", x = 70, z = -94, r = "O", teto = true, e = "b" } },
	emerg_baixa = { { "corrimao_lance", x = 60.8, z = -70, y = 0, r = "N", estrutura = true }, { "corrimao_lance", x = 60.8, z = -80, y = 7, r = "N", estrutura = true }, { "luz_emergencia", lado = "O", c = -64, y = 9 }, { "lampada_tubular", x = 65, z = -70, r = "L", teto = true } },
	tecnico_a = {
		{ "tubos_10", x = 5, z = -8.4, r = "N", teto = true }, { "tubos_10", x = 15, z = -8.4, r = "N", teto = true }, { "tubos_10", x = 25, z = -8.4, r = "N", teto = true, e = "b" }, { "tubos_10", x = 35, z = -8.4, r = "N", teto = true }, { "tubos_10", x = 45, z = -8.4, r = "N", teto = true }, { "tubos_10", x = 55, z = -8.4, r = "N", teto = true },
		{ "lampada_tubular", x = 8, z = -5, r = "N", teto = true }, { "lampada_tubular", x = 24, z = -5, r = "N", teto = true, e = "b" }, { "lampada_tubular", x = 40, z = -5, r = "N", teto = true }, { "lampada_tubular", x = 56, z = -5, r = "N", teto = true }, { "luz_emergencia", lado = "S", c = 16, y = 9.4 }, { "luz_emergencia", lado = "N", c = 34, y = 9.4 }, { "luz_emergencia", lado = "L", c = -5, y = 9.4 },
		{ "quadro_eletrico", lado = "S", c = 10, y = 5.4 }, { "prateleira_metal", lado = "S", c = 31 }, { "carrinho_lavanderia", lado = "S", c = 41 }, { "barril", x = 36.6, z = -2.1, r = 0 }, { "armario_metal", lado = "N", c = 23, esconde = true }, { "caixas", x = 66.8, z = -3.2, r = 10 }, { "extintor", lado = "N", c = 38.4, y = 4 },
		{ "placa_saida", lado = "S", c = 55, y = 10.4, esc = 0.8 }, { "poca", x = 31, z = -5.5, r = 0, livre = true }, { "poca", x = 12, z = -4, r = 40, livre = true, esc = 0.7 }, { "jornais", x = 49, z = -6, r = 10, livre = true },
	},
	tecnico_b = {
		{ "tubos_10", x = 61.6, z = -20, r = "O", teto = true }, { "tubos_10", x = 61.6, z = -30, r = "O", teto = true }, { "tubos_10", x = 61.6, z = -40, r = "O", teto = true }, { "tubos_10", x = 61.6, z = -50, r = "O", teto = true, e = "b" }, { "lampada_tubular", x = 65, z = -22, r = "O", teto = true }, { "lampada_tubular", x = 65, z = -44, r = "O", teto = true, e = "b" },
		{ "luz_emergencia", lado = "O", c = -33, y = 9.4 }, { "luz_emergencia", lado = "L", c = -56, y = 9.4 }, { "armario_metal", lado = "O", c = -38, esconde = true }, { "barril", x = 68, z = -24, r = 0 }, { "barril", x = 67.9, z = -27.4, r = 0 }, { "caixas", x = 62.6, z = -43.6, r = 0, e = "b" }, { "quadro_eletrico", lado = "L", c = -17, y = 5.4 }, { "tubo_vertical", x = 68.6, z = -58.4, r = "N" },
		{ "poca", x = 65.5, z = -35, r = 20, livre = true }, { "carrinho_lavanderia", lado = "L", c = -50, d = 0.2 },
	},
	geradores = {
		{ "gerador", x = 8.6, z = -34.6, r = "S", id = "gerador1" }, { "gerador", x = 21, z = -34.6, r = "S", id = "gerador2" }, { "tanque", x = 4, z = -21, r = "N" }, { "tanque", x = 5.2, z = -13.8, r = "O", e = "b" }, { "quadro_eletrico", lado = "N", c = 15, y = 6, id = "quadro_geral" },
		{ "tubo_vertical", x = 1.6, z = -38.4, r = "N" }, { "tubo_vertical", x = 28.4, z = -38.4, r = "N" }, { "tubos_10", x = 6, z = -28, r = "N", teto = true }, { "tubos_10", x = 16, z = -28, r = "N", teto = true }, { "tubos_10", x = 25, z = -20, r = "O", teto = true }, { "armario_metal", lado = "L", c = -20, esconde = true }, { "prateleira_metal", lado = "L", c = -13.6, esc = 0.75 },
		{ "barril", x = 24.4, z = -12.4, r = 0 }, { "barril", x = 21, z = -12.4, r = 30 }, { "lampada_tubular", x = 9, z = -24, r = "N", teto = true }, { "lampada_tubular", x = 21, z = -24, r = "N", teto = true }, { "lampada_tubular", x = 15, z = -14, r = "N", teto = true, e = "b" }, { "luz_emergencia", lado = "S", c = 5, y = 9.4 }, { "luz_emergencia", lado = "N", c = 27, y = 9.4 },
		{ "extintor", lado = "L", c = -23.8, y = 4 }, { "poca", x = 13, z = -28, r = 0, livre = true }, { "jornais", x = 24, z = -16, r = 0, livre = true },
	},
	porao = {
		{ "caldeira", x = 54.6, z = -34.6, r = "S", id = "caldeira" }, { "prateleira_metal", x = 46, z = -27, r = "L" }, { "prateleira_metal", x = 40.4, z = -21.4, r = "S", e = "b" }, { "prateleira_metal", lado = "L", c = -17.8 }, { "caixas", x = 41.6, z = -37, r = 5 }, { "caixas", x = 46.2, z = -36.8, r = 80, e = "b" }, { "guarda_roupa", lado = "N", c = 35, esconde = true },
		{ "malas", x = 32.6, z = -13, r = 0 }, { "malas", x = 36, z = -12.6, r = 90 }, { "carrinho_malas", x = 53, z = -13.6, r = 80 }, { "carrinho_lavanderia", x = 56.6, z = -24.4, r = "O" }, { "barril", x = 57.8, z = -11.9, r = 0 }, { "armario_metal", lado = "O", c = -18, esconde = true },
		{ "lampada_tubular", x = 40, z = -28, r = "N", teto = true, e = "b" }, { "lampada_tubular", x = 51, z = -20, r = "N", teto = true }, { "luz_emergencia", lado = "S", c = 38, y = 9.4 }, { "tubos_10", x = 40, z = -38.4, r = "N", teto = true }, { "tubos_10", x = 50, z = -38.4, r = "N", teto = true }, { "espelho", lado = "S", c = 51.4, y = 5, e = "b" },
		{ "documento", x = 32.6, z = -13, y = 2.38, r = 30, id = "doc_malas", livre = true }, { "entulho", x = 52, z = -28, r = 0, livre = true },
	},
	estacionamento = {
		{ "coluna_concreto", x = 60, z = 20, r = "N" }, { "coluna_concreto", x = 80, z = 20, r = "N", e = "b" }, { "coluna_concreto", x = 100, z = 20, r = "N" }, { "coluna_concreto", x = 60, z = 40, r = "N" }, { "coluna_concreto", x = 80, z = 40, r = "N" }, { "coluna_concreto", x = 100, z = 40, r = "N" },
		{ "carro_a", x = 72, z = 10, r = "S", e = "b" }, { "carro_b", x = 91, z = 10.4, r = "S" }, { "carro_a", x = 47.5, z = 51, r = "N" }, { "carro_a", x = 66, z = 50.4, r = 172 }, { "carro_b", x = 79, z = 50, r = "N" }, { "carro_a", x = 84, z = 30, r = 62, e = "b" },
		{ "guarita", x = 105, z = 54, r = "N", id = "guarita" }, { "alavanca_portao", x = 98.6, z = 55.6, r = "N", id = "alavanca" }, { "cancela", x = 113.4, z = 36, r = "N", e = "b", livre = true }, { "cone", x = 111, z = 28, r = 0, livre = true }, { "cone", x = 109.5, z = 13, r = 0, livre = true }, { "cone", x = 92, z = 27, r = 30, livre = true },
		{ "barril", x = 117.6, z = 57.4, r = 0 }, { "barril", x = 114, z = 57.4, r = 50 }, { "caixas", x = 43.4, z = 3.4, r = 0 }, { "caixas", x = 117, z = 3.6, r = 15, e = "b" }, { "armario_metal", lado = "N", c = 103, esconde = true }, { "extintor", lado = "O", c = 30, y = 4 }, { "carrinho_malas", x = 46, z = 33, r = 30 },
		{ "lampada_tubular", x = 50, z = 30, r = "N", teto = true }, { "lampada_tubular", x = 70, z = 30, r = "N", teto = true, e = "b" }, { "lampada_tubular", x = 90, z = 30, r = "N", teto = true }, { "lampada_tubular", x = 110, z = 30, r = "N", teto = true }, { "lampada_tubular", x = 50, z = 10, r = "N", teto = true }, { "lampada_tubular", x = 100, z = 52, r = "N", teto = true }, { "lampada_tubular", x = 70, z = 52, r = "N", teto = true },
		{ "tubos_10", x = 45, z = 24, r = "N", teto = true }, { "tubos_10", x = 55, z = 24, r = "N", teto = true }, { "tubos_10", x = 65, z = 24, r = "N", teto = true }, { "tubos_10", x = 75, z = 24, r = "N", teto = true }, { "luz_emergencia", lado = "S", c = 57, y = 9.4 }, { "luz_emergencia", lado = "N", c = 80, y = 9.4 }, { "luz_emergencia", lado = "L", c = 40, y = 9.4 },
		{ "placa_saida", lado = "L", c = 34, y = 9.6 }, { "poca", x = 56, z = 30, r = 0, livre = true }, { "poca", x = 97, z = 31, r = 60, livre = true }, { "jornais", x = 70, z = 34, r = 0, livre = true }, { "entulho", x = 113, z = 47, r = 0, livre = true },
	},
	rampa = { { "cone", x = 127, z = 13, y = 3.3, r = 0, livre = true }, { "luz_emergencia", lado = "N", c = 126, y = 9 }, { "luz_emergencia", lado = "S", c = 140, y = 16 } },
}

------------------------------------------------------------------------------------------------------------------ quartos
-- Cada quarto: canto da porta, orientação (para onde se entra) e largura 20 ou 25. Shared/Planta cria hall, quarto e banheiro.
-- tinta = tom do papel; piso; itens (quarto e hall) e banho (banheiro) no referencial local (u, p).
D.QUARTOS = {
	{ id = "q101", numero = 101, x = -30, z = -10, entra = "N", larg = 20, tema = "lua de mel", tinta = { 186, 142, 138 }, piso = "carpete_quarto", som = "carpete",
		itens = { { "cama_casal", lado = "D", c = 18, esconde = true, id = "cama_101" }, { "criado_mudo", lado = "D", c = 12.8, id = "criado_101", cima = { { "vela", dx = 0.4 }, { "vela", dx = -0.5, dz = 0.3 } } }, { "guarda_roupa", lado = "E", c = 20.4, esconde = true },
			{ "comoda", lado = "E", c = 14, id = "comoda_101", cima = { { "vela", dx = -1.6 }, { "documento", dx = 0.6, r = 15, id = "doc_noivos" } } }, { "espelho", lado = "E", c = 14, y = 7 }, { "cortina", lado = "F", c = 10, y = 5.6 }, { "arandela", lado = "D", c = 12.8, y = 7.5 },
			{ "quadro_b", lado = "D", c = 18, y = 6.85 }, { "luminaria_teto", u = 10, p = 17.5, teto = true }, { "luminaria_teto", u = 5, p = 5, teto = true }, { "malas", lado = "E", c = 6.7 } },
		banho = { { "banheira", u = 17.2, p = 5, r = "P" }, { "pia", lado = "P", c = 12.4, id = "pia_101" }, { "espelho", lado = "P", c = 12.4, y = 6 }, { "vaso_sanitario", lado = "F", c = 14.2 }, { "luminaria_teto", u = 14, p = 5, teto = true } } },
	{ id = "q103", numero = 103, x = 10, z = -10, entra = "N", larg = 20, tema = "crianças", tinta = { 150, 168, 178 }, piso = "taco", som = "madeira",
		itens = { { "cama_solteiro", lado = "D", c = 12.8, esconde = true, id = "cama_103a" }, { "cama_solteiro", lado = "D", c = 21.3, id = "cama_103b", esconde = true, e = "b" }, { "criado_mudo", lado = "D", c = 17.2, id = "criado_103", cima = { { "abajur" } } }, { "guarda_roupa", lado = "E", c = 20.6, esconde = true }, { "brinquedos", u = 6.4, p = 14.5, r = 30, livre = true, id = "brinquedos" },
			{ "comoda", lado = "E", c = 14.1, id = "comoda_103", cima = { { "tv_antiga", id = "tv_103" } } }, { "cortina", lado = "F", c = 10, y = 5.6, e = "b" }, { "quadro_a", lado = "E", c = 7.4, y = 6 }, { "quadro_a", lado = "D", c = 17.5, y = 7.4 }, { "luminaria_teto", u = 10, p = 17.5, teto = true }, { "luminaria_teto", u = 5, p = 5, teto = true, e = "b" }, { "documento", u = 7.8, p = 17, r = 40, livre = true, id = "doc_desenho" } },
		banho = { { "banheira", u = 17.35, p = 5, r = "P" }, { "cortina_box", u = 15.1, p = 5, r = "P", livre = true }, { "pia", lado = "P", c = 12.4, id = "pia_103" }, { "espelho", lado = "P", c = 12.4, y = 6, e = "b" }, { "vaso_sanitario", lado = "F", c = 13.85 }, { "luminaria_teto", u = 14, p = 5, teto = true, e = "b" } } },
	{ id = "q104", numero = 104, x = 30, z = -10, entra = "N", larg = 20, tema = "alagado", tinta = { 128, 142, 122 }, piso = "carpete_quarto", som = "molhado", molhado = true, tetoE = "c",
		itens = { { "cama_casal", lado = "E", c = 18.6, esconde = true, e = "b", id = "cama_104" }, { "criado_mudo", lado = "E", c = 13.4, id = "criado_104" }, { "guarda_roupa", lado = "D", c = 21, esconde = true, e = "b" }, { "comoda", lado = "D", c = 14.4, e = "b", id = "comoda_104" }, { "cadeira", u = 14.2, p = 11.9, r = 200, e = "b" },
			{ "cortina", lado = "F", c = 10, y = 5.6, e = "b" }, { "arandela", lado = "E", c = 13, y = 7.5, e = "b" }, { "entulho", u = 12.6, p = 20.6, r = 0, livre = true }, { "poca", u = 12, p = 17, livre = true }, { "poca", u = 5, p = 7, livre = true, esc = 0.8 }, { "luminaria_teto", u = 5, p = 5, teto = true, e = "b" }, { "quadro_b", lado = "D", c = 14.4, y = 6.85 } },
		banho = { { "banheira", u = 17.2, p = 5, r = "P", e = "b", cheia = true }, { "pia", lado = "P", c = 12.4, id = "pia_104", e = "b" }, { "vaso_sanitario", lado = "F", c = 14.2 }, { "poca", u = 13, p = 5, livre = true, esc = 0.7 }, { "luminaria_teto", u = 14, p = 5, teto = true } } },
	{ id = "q106", numero = 106, x = 55, z = 0, entra = "S", larg = 25, tema = "jornalista", tinta = { 176, 150, 104 }, piso = "taco", som = "madeira",
		itens = { { "cama_solteiro", lado = "D", c = 14.4, esconde = true, id = "cama_106" }, { "criado_mudo", lado = "D", c = 18.4, id = "criado_106", cima = { { "abajur" } } }, { "guarda_roupa", lado = "E", c = 21, esconde = true }, { "mesa_escritorio", u = 19.4, p = 22.3, r = "F", id = "mesa_106", cima = { { "maquina_escrever", dz = 0.3, r = 180 }, { "abajur", dx = 2.6 }, { "documento", dx = -1.9, dz = 0.2, r = 160, id = "doc_jornalista" } } },
			{ "mural_jornais", lado = "E", c = 14.4, y = 6.4 }, { "malas", lado = "E", c = 6.7 }, { "quadro_b", lado = "E", c = 6.7, y = 7.2 }, { "caixas", u = 3.8, p = 16.4, r = 8, e = "b", esc = 0.7 }, { "cadeira", u = 9.4, p = 22, r = 40 }, { "cortina", lado = "F", c = 10, y = 5.6 }, { "jornais", u = 11, p = 16, livre = true, r = 40 }, { "jornais", u = 7, p = 13, livre = true, r = 80 }, { "luminaria_teto", u = 12, p = 17.5, teto = true }, { "luminaria_teto", u = 5, p = 5, teto = true }, { "arandela", lado = "D", c = 18.4, y = 7.5 } },
		banho = { { "banheira", u = 22, p = 5, r = "P" }, { "pia", lado = "P", c = 14.4, id = "pia_106" }, { "espelho", lado = "P", c = 14.4, y = 6 }, { "vaso_sanitario", lado = "F", c = 16 }, { "luminaria_teto", u = 16, p = 5, teto = true } } },
	{ id = "q107", numero = 107, x = 80, z = 0, entra = "S", larg = 25, tema = "barricado", tinta = { 142, 116, 92 }, piso = "carpete_quarto", som = "carpete", arranhado = true,
		itens = { { "cama_casal", lado = "D", c = 19.4, esconde = true, e = "b", id = "cama_107" }, { "guarda_roupa", lado = "E", c = 14.4, esconde = true, e = "b" }, { "comoda", u = 3.6, p = 20.8, r = 70, e = "b", id = "comoda_107" }, { "criado_mudo", u = 11.6, p = 13.2, r = 130, id = "criado_107" }, { "cadeira", u = 14.8, p = 12.6, r = 20, e = "b" }, { "poltrona", u = 9.4, p = 21.6, r = 150, e = "b" },
			{ "malas", u = 22.4, p = 12.6, r = 30 }, { "caixas", lado = "E", c = 7, esc = 0.6 }, { "jornais", u = 5, p = 6, livre = true, r = 12 }, { "cortina", lado = "F", c = 15, y = 5.6, e = "b" }, { "quadro_a", lado = "D", c = 13, y = 6.6 }, { "entulho", u = 13, p = 17, livre = true }, { "luminaria_teto", u = 12, p = 17.5, teto = true, e = "b" }, { "luminaria_teto", u = 5, p = 5, teto = true }, { "documento", u = 15.4, p = 15.4, livre = true, r = 100, id = "doc_ultima_noite" } },
		banho = { { "banheira", u = 22, p = 5, r = "P", e = "b" }, { "cortina_box", u = 19.7, p = 5, r = "P", livre = true }, { "pia", lado = "P", c = 14.4, id = "pia_107", e = "b" }, { "espelho", lado = "P", c = 14.4, y = 6, e = "b" }, { "vaso_sanitario", lado = "F", c = 16 }, { "luminaria_teto", u = 16, p = 5, teto = true } } },
	{ id = "q108", numero = 108, x = 80, z = -35, entra = "L", larg = 25, tema = "espelhos", tinta = { 134, 122, 148 }, piso = "taco", som = "madeira",
		itens = { { "cama_casal", lado = "E", c = 18.4, esconde = true, id = "cama_108" }, { "criado_mudo", lado = "E", c = 13.2, id = "criado_108", cima = { { "vela" } } }, { "guarda_roupa", lado = "D", c = 21, esconde = true }, { "comoda", lado = "D", c = 14.6, id = "comoda_108", cima = { { "caixa_musica", dx = 1 } } }, { "espelho", lado = "D", c = 14.6, y = 7 },
			{ "lencol_espelho", lado = "F", c = 3.6, y = 5.4 }, { "espelho", lado = "F", c = 17, y = 5.6 }, { "cadeira", u = 15.6, p = 20.4, r = -14 }, { "cadeira", u = 12.6, p = 19.4, r = -30 }, { "cortina", lado = "F", c = 10, y = 5.6 }, { "lencol_espelho", lado = "E", c = 7.4, y = 5.4 }, { "luminaria_teto", u = 12, p = 17.5, teto = true }, { "luminaria_teto", u = 5, p = 5, teto = true, e = "b" }, { "documento", u = 18.8, p = 18, livre = true, r = 10, id = "doc_espelhos" } },
		banho = { { "banheira", u = 22, p = 5, r = "P" }, { "pia", lado = "P", c = 14.4, id = "pia_108" }, { "lencol_espelho", lado = "P", c = 14.4, y = 6.4 }, { "vaso_sanitario", lado = "F", c = 16 }, { "luminaria_teto", u = 16, p = 5, teto = true } } },
}

------------------------------------------------------------------------------------------------------- pontos do jogo
-- em = id do móvel (dx, dy, dz no referencial dele; dy a partir do topo da caixa) ou x, z e y absolutos do nível.
D.NASCER = { { x = -4, z = 46 }, { x = 0, z = 46 }, { x = 4, z = 46 }, { x = 0, z = 43.8 } }
D.CHAVE = { -- onde a chave de serviço pode estar
	{ em = "balcao", dx = 5, dy = -1.18, dz = 1.2 }, { em = "painel_chaves", dx = -2, dy = -5.55, dz = -0.6 }, { em = "mesa_gerente", dx = 1.6, dz = 1 }, { em = "carrinho", dx = 0.95, dy = -4.99, dz = -0.1 },
}
D.FUSIVEIS = { -- por quarto: três quartos sorteados, um lugar em cada
	q101 = { { em = "criado_101", dx = 0.1, dz = -0.6 }, { em = "comoda_101", dx = 2, dz = 0 }, { em = "pia_101", dx = 0, dy = -0.65, dz = 0 } },
	q103 = { { em = "brinquedos", dx = 2.1, dy = -1.2, dz = 0.3 }, { em = "criado_103", dx = -0.6, dz = -0.62 }, { em = "pia_103", dx = 0, dy = -0.65, dz = 0 } },
	q104 = { { em = "criado_104", dx = 0, dz = 0 }, { em = "comoda_104", dx = -1.2, dz = 0 }, { em = "pia_104", dx = 0, dy = -0.65, dz = 0 } },
	q106 = { { em = "mesa_106", dx = -2.8, dz = -0.6 }, { em = "criado_106", dx = -0.8, dz = -0.4 }, { em = "pia_106", dx = 0, dy = -0.65, dz = 0 } },
	q107 = { { em = "criado_107", dx = 0, dz = 0 }, { em = "comoda_107", dx = 1, dz = 0 }, { em = "pia_107", dx = 0, dy = -0.65, dz = 0 } },
	q108 = { { em = "criado_108", dx = -0.7, dz = -0.4 }, { em = "comoda_108", dx = -1.4, dz = 0 }, { em = "pia_108", dx = 0, dy = -0.65, dz = 0 } },
}
D.BATERIAS = { { em = "balcao", dx = -7, dy = -1.18, dz = 0.9 }, { em = "mesa_gerente", dx = -1.1, dz = 1 }, { em = "comoda_corredor", dx = -0.2, dz = 0 }, { em = "criado_101", dx = -0.6, dz = -0.6 }, { em = "comoda_103", dx = -2.1, dz = 0 }, { em = "mesa_106", dx = 1.4, dz = -0.6 },
	{ em = "comoda_107", dx = -1.4, dz = 0 }, { em = "comoda_108", dx = 0, dz = 0.4 }, { em = "mesa_seguranca", dx = 1.5, dy = -0.71, dz = -0.7 }, { sala = "geradores", x = 12, z = -14 }, { sala = "porao", x = 50, z = -26 }, { sala = "tecnico_b", x = 66, z = -47 } }

-- nós de patrulha (o caminho entre eles é do PathfindingService) e fundos de corredor para aparições
D.NOS = {
	{ id = "saguao_s", sala = "saguao", x = -8, z = 30 }, { id = "saguao_l", sala = "saguao", x = 22, z = 30 }, { id = "alcova_o", sala = "saguao", x = -25, z = 12 }, { id = "alcova_l", sala = "saguao", x = 24, z = 12 }, { id = "recepcao", sala = "saguao", x = -26, z = 30 },
	{ id = "escritorio", sala = "escritorio", x = -37, z = 26 }, { id = "mez_o", sala = "saguao", x = -25, z = 8, y = 14 }, { id = "mez_l", sala = "saguao", x = 25, z = 7, y = 14 },
	{ id = "ca_o", sala = "corredor_a", x = -20, z = -5 }, { id = "ca_1", sala = "corredor_a", x = 0, z = -4.6 }, { id = "ca_2", sala = "corredor_a", x = 20, z = -5 }, { id = "ca_3", sala = "corredor_a", x = 40, z = -4 }, { id = "ca_4", sala = "corredor_a", x = 60, z = -5 }, { id = "ca_l", sala = "corredor_a", x = 75, z = -5 },
	{ id = "cb_1", sala = "corredor_b", x = 76, z = -26 }, { id = "cb_2", sala = "corredor_b", x = 75, z = -52 }, { id = "tec_1", sala = "tecnico_a", x = 6, z = -5 }, { id = "tec_2", sala = "tecnico_a", x = 26, z = -5.4 }, { id = "tec_3", sala = "tecnico_a", x = 50, z = -5 }, { id = "tec_4", sala = "tecnico_b", x = 65, z = -20 }, { id = "tec_5", sala = "tecnico_b", x = 65, z = -45 },
	{ id = "ger", sala = "geradores", x = 15, z = -25 }, { id = "porao_1", sala = "porao", x = 42, z = -15 }, { id = "porao_2", sala = "porao", x = 51, z = -23 }, { id = "seg", sala = "seguranca", x = 42, z = 10 }, { id = "patamar", sala = "emerg_patamar", x = 70, z = -93.4 },
	{ id = "gar_1", sala = "estacionamento", x = 55, z = 28 }, { id = "gar_2", sala = "estacionamento", x = 90, z = 42 }, { id = "gar_3", sala = "estacionamento", x = 110, z = 22 },
}
D.FUNDOS = { -- onde ele pode "aparecer no fundo do corredor": posição e para onde olha
	{ id = "oeste", sala = "corredor_a", x = -26, z = -5, r = "L" }, { id = "leste", sala = "corredor_a", x = 76, z = -4.6, r = "O" }, { id = "norte", sala = "corredor_b", x = 75, z = -56, r = "S" }, { id = "mezanino", sala = "saguao", x = 22.8, z = 17.6, y = 14, r = "S" },
	{ id = "tecnico", sala = "tecnico_a", x = 4, z = -5, r = "L" }, { id = "tecnico_norte", sala = "tecnico_b", x = 65, z = -56, r = "S" }, { id = "mezanino_o", sala = "saguao", x = -25, z = 17.4, y = 14, r = "S" },
}
-- onde os reflexos ficam de pé na etapa do saguão: piso livre, à vista de quem está na frente do elevador 2, a 6 studs ou mais um do outro
D.REFLEXOS = {
	{ sala = "saguao", x = 11, z = 36 }, { sala = "saguao", x = 18, z = 33 }, { sala = "saguao", x = 24.5, z = 31.5 }, { sala = "saguao", x = 12.5, z = 29.5 }, { sala = "saguao", x = 5, z = 30 },
	{ sala = "saguao", x = 21, z = 26 }, { sala = "saguao", x = 20, z = 20 }, { sala = "saguao", x = 7, z = 23 }, { sala = "saguao", x = 19.5, z = 39.8 },
}
-- passagens de manutenção: só ele cabe. Entra de quatro por uma boca (vão com boca = true, sempre trancado) e sai pela outra
D.PASSAGENS = { { id = "poco", bocas = { "manutencao", "manutencao_s" } } }
D.MONSTRO = { inicio = { sala = "corredor_b", x = 75, z = -50 }, final = { sala = "tecnico_a", x = 55, z = -5 } }
D.SAIDA = { x = 141, z0 = 10, z1 = 30 } -- cruzar x = 141 na rampa = escapou

---------------------------------------------------------------------------------------------- reservas da etapa 2b
-- Lugar guardado para o que ainda não existe. NADA aqui é montado: tests/test_reservas.lua soma isto à planta de hoje, prova que tudo cabe e que
-- nenhuma peça do hotel invade. Na 2b: juntar AMBIENTES e VAOS às listas de cima, tirar o "fora" dos vãos de ABRIR e aplicar MOVER.
-- Os acabamentos são provisórios (os do kit de hoje).
D.RESERVAS = {
	AMBIENTES = {
		{ id = "restaurante", nome = "Restaurante", en = "Restaurant", x0 = -80, z0 = -20, x1 = -30, z1 = 20, y = 0, alt = 12, parede = "saguao", piso = "taco", teto = "teto_madeira", luz = "terreo", som = "madeira" },
		{ id = "cozinha", nome = "Cozinha", en = "Kitchen", x0 = -70, z0 = -50, x1 = -30, z1 = -20, y = 0, alt = 12, parede = "tecnico", piso = "lajota", teto = "concreto", luz = "terreo", som = "azulejo" },
		{ id = "lavanderia", nome = "Lavanderia", en = "Laundry", x0 = -35, z0 = -50, x1 = 0, z1 = -20, y = -14, alt = 12, parede = "tecnico", piso = "lajota", teto = "concreto", luz = "subsolo", som = "azulejo" },
		{ id = "laboratorio", nome = "Laboratório", en = "Laboratory", x0 = 25, z0 = -75, x1 = 60, z1 = -40, y = -14, alt = 12, parede = "tecnico", piso = "lajota", teto = "concreto", luz = "subsolo", som = "azulejo" },
	},
	ABRIR = { "restaurante", "laboratorio" }, -- portas que já existem e hoje dão para fora
	VAOS = {
		{ id = "cozinha_o", eixo = "z", pos = -20, c = -60, y = 0, tipo = "porta", porta = "porta_servico", frente = "S", placa = "COZINHA" },
		{ id = "cozinha_l", eixo = "z", pos = -20, c = -40, y = 0, tipo = "porta", porta = "porta_servico", frente = "S", placa = "COZINHA" },
		{ id = "rest_servico", eixo = "x", pos = -30, c = -5, y = 0, tipo = "porta", porta = "porta_servico", frente = "O", tranca = "chave", placa = "SÓ FUNCIONÁRIOS" }, -- patamar da escada de serviço
		{ id = "lavanderia", eixo = "x", pos = 0, c = -30, y = -14, tipo = "porta", porta = "porta_servico", frente = "L", placa = "LAVANDERIA" },
		{ id = "lab_secreta", eixo = "z", pos = -40, c = 35, y = -14, tipo = "porta", semFolha = true, secreta = "guarda_roupa" }, -- fundo falso do guarda-roupa do porão
		{ id = "q106_107", eixo = "x", pos = 55, c = 15, y = 14, tipo = "porta", semFolha = true, secreta = "mural_jornais" }, -- atrás do mural do jornalista; papel de parede rasgado no 107
	},
	-- caixa de 5 x 5 (vão livre de 4,5); y = piso; pontos no eixo do duto. Só se anda agachado: a colisão agachada precisa cair para menos de 4,4
	DUTOS = {
		LADO = 5,
		BOCAS = { { id = "duto_cozinha", amb = "cozinha", eixo = "x", pos = -30, c = -25, y = 0 }, { id = "duto_seguranca", amb = "seguranca", eixo = "z", pos = 0, c = 50, y = 0 },
			{ id = "duto_lavanderia", amb = "lavanderia", eixo = "z", pos = -20, c = -30, y = -14 } },
		TRECHOS = {
			{ id = "duto_cozinha", { -30, 0, -25 }, { 5, 0, -25 }, { 5, 0, -15 } },
			{ id = "duto_seguranca", { 5, 0, -15 }, { 5, 0, -5 }, { 50, 0, -5 }, { 50, 0, 0 } },
			{ id = "duto_lavanderia", { 5, 0, -15 }, { -2.5, 0, -15 }, { -27.5, -14, -15 }, { -30, -14, -15 }, { -30, -14, -20 } },
		},
	},
	-- móveis de hoje que saem da frente: { ambiente, chave, mudança } (false = vira o disfarce da passagem)
	MOVER = {
		{ "escada_servico", "extintor", { lado = "N", c = -26.2 } }, { "porao", "guarda_roupa", false }, { "q106", "mural_jornais", false }, { "q106", "caixas", { u = 7.6 } },
		{ "q107", "cama_casal", { c = 20.2 } }, { "q107", "quadro_a", { c = 20.2, y = 8.4 } }, { "q107", "malas", { u = 2.3, p = 14.4, r = 90, y = 9 } }, -- em cima do guarda-roupa
	},
}

return D

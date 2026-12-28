-- LobbyDados: o hall dos elevadores, onde todos se encontram antes de descer (Story: FACELESS-SISTEMAS). Mesmo formato de Shared/HotelDados
-- (Planta e Hotel montam os dois). Quatro elevadores na parede norte; recepção a oeste, sala de espera a leste, porta da rua ao sul.
-- Aqui a luz ainda está acesa: é o mesmo hotel que se encontra apagado lá embaixo. Ids de ambiente diferentes dos do hotel de propósito
-- (Shared/Visibilidade não os conhece e nada se esconde). Cabine i = item "cabine<i>" no ambiente "cab<i>", vão "el<i>".
local D = {}
D.T = 0
D.PE = 12
D.ELEVADORES = { -25, -10, 10, 25 } -- centro de cada um ao longo da parede

D.AMBIENTES = {
	{ id = "hall", nome = "Hall dos elevadores", en = "Elevator Hall", x0 = -30, z0 = 0, x1 = 30, z1 = 40, y = 0, alt = 26, parede = "saguao", piso = "ladrilho_saguao", teto = "teto_madeira", luz = "terreo", som = "azulejo" },
}
D.VAOS = {
	{ id = "rua", eixo = "z", pos = 40, c = 0, y = 0, tipo = "arco", porta = "porta_principal", frente = "N", tranca = "fechada", fixa = true, fora = true },
	{ id = "bar", eixo = "x", pos = 30, c = 5, y = 0, tipo = "porta", porta = "porta_servico", frente = "O", tranca = "fechada", placa = "CHAPELARIA", fora = true },
	{ id = "gerencia", eixo = "x", pos = -30, c = 10, y = 0, tipo = "porta", porta = "porta_servico", frente = "L", tranca = "fechada", placa = "GERÊNCIA", fora = true },
	{ id = "j1", eixo = "z", pos = 40, c = -20, y = 0, tipo = "janela" }, { id = "j2", eixo = "z", pos = 40, c = 20, y = 0, tipo = "janela" },
	{ id = "j3", eixo = "z", pos = 40, c = -15, y = 14, tipo = "janela" }, { id = "j4", eixo = "z", pos = 40, c = 0, y = 14, tipo = "janela" }, { id = "j5", eixo = "z", pos = 40, c = 15, y = 14, tipo = "janela" },
	{ id = "j6", eixo = "x", pos = -30, c = 20, y = 14, tipo = "janela" }, { id = "j7", eixo = "x", pos = 30, c = 20, y = 14, tipo = "janela" },
}
D.ITENS = {
	hall = {
		{ "tapete_saguao", x = 0, z = 20, r = "N", livre = true }, { "lustre", x = 0, z = 20, teto = true },
		{ "coluna_saguao", x = -17.5, z = 8, r = "N" }, { "coluna_saguao", x = 17.5, z = 8, r = "N" }, { "coluna_saguao", x = -13, z = 35, r = "N" }, { "coluna_saguao", x = 13, z = 35, r = "N" },
		-- entre os elevadores: o rádio que toca a valsa, o quadro e o nome da casa
		{ "comoda", lado = "N", c = 0, id = "movel_radio", cima = { { "caixa_musica", dx = 0.1, dz = -0.1, id = "radio" }, { "abajur", dx = -1.7, dz = 0.1 }, { "vela", dx = 1.8, dz = -0.2 } } },
		{ "quadro_b", lado = "N", c = 0, y = 7.8, esc = 1.3 }, { "placa_latao", lado = "N", c = 0, y = 17.6, texto = "HOTEL BLACKWOOD", esc = 1.55 },
		{ "arandela", lado = "N", c = -17.5, y = 7.5 }, { "arandela", lado = "N", c = 17.5, y = 7.5 },
		-- recepção
		{ "balcao_recepcao", x = -21.5, z = 26.5, r = "L", id = "balcao", cima = { { "sino_recepcao", dx = 2, dz = -0.95, id = "sino" }, { "telefone", dx = -5, dz = -0.96, r = 180 }, { "abajur", dx = 7.5, dz = -0.96 }, { "vela", dx = -8.2, dz = -0.96 },
			{ "documento", dx = -1.5, dz = -0.96, r = 94, id = "livro" },
			-- achados e perdidos: a loja
			{ "bandeja_achados", dx = 4.85, dz = -0.94, id = "achados" }, { "radar", dx = 3.8, dz = -0.68, y = 0.07, esc = 0.6, r = 10 }, { "relogio_bolso", dx = 5.98, dz = -0.62, y = 0.07, esc = 0.68, r = -8 },
			{ "sais", dx = 5.0, dz = -0.62, y = 0.07, esc = 0.85 }, { "chave_honra", dx = 5.72, dz = -1.15, y = 0.07, esc = 0.48, r = 5 }, { "lanterna_especial", dx = 4.3, dz = -1.2, y = 0.09, esc = 0.6, r = 80 },
			{ "tenis", dx = -3.2, dz = -0.94, esc = 0.6, r = 16 }, { "placa_latao", dx = 4.85, dz = -1.36, y = -1.98, esc = 0.8, texto = "ACHADOS E PERDIDOS", id = "placa_achados" } } },
		{ "painel_chaves", lado = "O", c = 26.5, y = 6.4 }, { "placa_latao", lado = "O", c = 26.5, y = 10.6, texto = "RECEPÇÃO" },
		{ "cadeira_escritorio", x = -26.2, z = 30, r = 100 }, { "arquivo", lado = "O", c = 33.4 }, { "arquivo", lado = "O", c = 35.6, e = "b" }, { "cofre", x = -28, z = 18.6, r = "L" },
		{ "arandela", lado = "O", c = 16, y = 7.5 }, { "arandela", lado = "O", c = 37.8, y = 7.5 },
		-- sala de espera
		{ "mesa_redonda", x = 20.5, z = 23, r = "N", cima = { { "vela", dx = 0.5, dz = 0.4 }, { "jornais", dx = -0.4, dz = -0.1, r = 24, esc = 0.55 } } },
		{ "poltrona", x = 15.4, z = 23.4, r = 88 }, { "poltrona", x = 20.2, z = 28.4, r = 5 }, { "poltrona", x = 21, z = 17.6, r = 176, e = "b" },
		{ "estante", lado = "L", c = 14 }, { "relogio_carrilhao", lado = "L", c = 19, id = "relogio" }, { "comoda", lado = "L", c = 24, cima = { { "tv_antiga", dx = 0, dz = 0, id = "tv" } } },
		{ "estante", lado = "L", c = 30.4, e = "b" }, { "arandela", lado = "L", c = 9.3, y = 7.5 }, { "arandela", lado = "L", c = 34.6, y = 7.5 }, { "mural_jornais", lado = "L", c = 24, y = 8.4, esc = 0.7 },
		-- porta da rua
		{ "placa_saida", lado = "S", c = 0, y = 11.4, esc = 0.8 }, { "arandela", lado = "S", c = -8.6, y = 7.5 }, { "arandela", lado = "S", c = 8.6, y = 7.5 },
		{ "cortina", lado = "S", c = -20, y = 5.6 }, { "cortina", lado = "S", c = 20, y = 5.6 }, { "cortina", lado = "S", c = -15, y = 19.6 }, { "cortina", lado = "S", c = 0, y = 19.6 }, { "cortina", lado = "S", c = 15, y = 19.6 },
		{ "carrinho_malas", x = 8, z = 34.4, r = 65, id = "carrinho" }, { "malas", x = -7.6, z = 36.8, r = 160 }, { "malas", x = 22.4, z = 36.4, r = 205 }, { "planta_morta", x = -17.5, z = 2.6, r = 20 }, { "planta_morta", x = 17.5, z = 2.6, r = 250 }, { "planta_morta", x = 27, z = 36.6, r = 200 },
		{ "planta_morta", x = -4.4, z = 2.4, r = 70 }, { "planta_morta", x = 4.4, z = 2.4, r = 130 }, { "extintor", lado = "O", c = 4.4, y = 4 },
		{ "quadro_a", lado = "O", c = 10, y = 20.4, esc = 1.5 }, { "quadro_a", lado = "O", c = 31, y = 20.4, esc = 1.5 }, { "quadro_a", lado = "L", c = 10, y = 20.4, esc = 1.5 }, { "quadro_a", lado = "L", c = 31, y = 20.4, esc = 1.5 },
		{ "jornais", x = 6.4, z = 11, r = 70, livre = true }, { "jornais", x = -11.6, z = 28.6, r = 15, livre = true },
	},
}
-- os quatro elevadores: poço, vão com moldura (a grade fecha na descida), cabine e placa com o número
for i, c in ipairs(D.ELEVADORES) do
	table.insert(D.AMBIENTES, { id = "cab" .. i, nome = "Elevador " .. i, en = "Elevator " .. i, x0 = c - 5, z0 = -10, x1 = c + 5, z1 = 0, y = 0, alt = 12, parede = "concreto", piso = "cimento", teto = "concreto", luz = "elevador", som = "metal", tecnico = true })
	table.insert(D.VAOS, { id = "el" .. i, eixo = "z", pos = 0, c = c, y = 0, tipo = "arco", moldura = "S" })
	D.ITENS["cab" .. i] = { { "elevador_cabine", x = c, z = -5, r = "S", y = 0, id = "cabine" .. i, estrutura = true } }
	table.insert(D.ITENS.hall, { "placa_latao", lado = "N", c = c, y = 14.9, texto = "ELEVADOR " .. i, esc = 0.9, id = "placa_el" .. i })
end

D.NASCER = {}
for i = 0, 9 do table.insert(D.NASCER, { x = -6 + (i % 5) * 3, z = i < 5 and 31.5 or 28.5 }) end
-- câmera do menu de entrada: do balcão para os elevadores, bem devagar (vai e volta)
D.MENU = { p0 = { -7.5, 8.6, 36.5 }, p1 = { 7.5, 7.4, 31 }, m0 = { 4, 8.4, 2 }, m1 = { -5, 7.6, 2 }, fov = 66, s = 40 }

return D

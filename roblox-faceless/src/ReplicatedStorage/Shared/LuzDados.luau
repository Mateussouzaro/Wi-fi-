-- LuzDados: que luz cada peça do kit tem (Story: FACELESS-SISTEMAS). parte = grupo que acende; circuito = nil usa o do ambiente.
-- Circuitos: terreo, andar, subsolo, seguranca, garagem, elevador (ligados pelo capítulo); emergencia (só acesa com a energia do lugar
-- desligada); sempre (vela, luar, fornalha); carro (só com o alarme daquele carro disparado, atributo Alarme do modelo). O cliente (LuzesCliente) acende, faz piscar e escolhe as sombras.
local C = Color3.fromRGB
local AMBAR, QUENTE, FRIA, LUA, VELA = C(255, 180, 94), C(255, 206, 150), C(206, 230, 214), C(124, 156, 196), C(255, 160, 74)
local L = {
	arandela = { parte = "LuzCupula", alcance = 17, brilho = 1.25, cor = AMBAR },
	lustre = { parte = "LuzVelas", alcance = 44, brilho = 1.8, cor = AMBAR, unica = true, dy = -6, sombra = true },
	luminaria_teto = { parte = "LuzVidro", alcance = 25, brilho = 1.15, cor = QUENTE, sombra = true },
	lampada_tubular = { parte = "LuzTubo", alcance = 27, brilho = 1.1, cor = FRIA, unica = true, sombra = true },
	luz_emergencia = { parte = "LuzVidro", alcance = 17, brilho = 0.9, cor = C(255, 96, 66), unica = true, circuito = "emergencia" },
	placa_saida = { parte = "LuzVidro", alcance = 9, brilho = 0.7, cor = C(96, 220, 140), circuito = "sempre", texto = "SAÍDA" },
	abajur = { parte = "LuzCupula", alcance = 14, brilho = 1, cor = AMBAR },
	vela = { parte = "LuzChama", alcance = 12, brilho = 1, cor = VELA, circuito = "sempre", pisca = "vela" },
	luz_quadro = { parte = "LuzTubo", tipo = "SpotLight", alcance = 15, brilho = 1.5, angulo = 110, cor = AMBAR, circuito = "sempre", montada = true }, -- haste de latão em cima da pintura (montada em Hotel, não é peça do kit)
	janela = { parte = "LuzVidro", tipo = "SpotLight", alcance = 34, brilho = 1.7, angulo = 78, cor = LUA, circuito = "sempre", vidro = C(70, 92, 124), sombra = true },
	elevador_cabine = { parte = "LuzTeto", alcance = 13, brilho = 1, cor = AMBAR, circuito = "elevador" },
	elevador_teclado = { parte = "LuzVisor", alcance = 6, brilho = 0.6, cor = C(120, 240, 150), circuito = "elevador" },
	monitores = { parte = "Tela", alcance = 15, brilho = 0.9, cor = C(150, 180, 200), unica = true, circuito = "seguranca", pisca = "tv", dz = -2.4 },
	tv_antiga = { parte = "Tela", alcance = 11, brilho = 0.9, cor = C(150, 170, 200), pisca = "tv" },
	caldeira = { parte = "LuzBoca", alcance = 17, brilho = 1.3, cor = C(255, 110, 44), circuito = "sempre", pisca = "vela" },
	carro_b = { parte = "LuzFarol", tipo = "SpotLight", alcance = 50, brilho = 3, angulo = 60, cor = QUENTE, circuito = "carro", pisca = "alarme" },
	carro_a = { parte = "LuzFarol", semLuz = true, cor = QUENTE, circuito = "carro", pisca = "alarme" },
	-- só a peça acesa, sem luz de verdade (estado do capítulo): cor conforme o atributo Estado do modelo (0 = cor, 1 = cor2)
	gerador = { parte = "LuzPainel", semLuz = true, cor = C(200, 40, 30), cor2 = C(90, 230, 110), circuito = "estado" },
	caixa_fusiveis = { parte = "LuzEstado", semLuz = true, cor = C(200, 40, 30), cor2 = C(90, 230, 110), circuito = "estado" },
	alavanca_portao = { parte = "LuzEstado", semLuz = true, cor = C(200, 40, 30), cor2 = C(90, 230, 110), circuito = "estado" },
	poste_rua = { parte = "LuzVidro", alcance = 34, brilho = 1.9, cor = QUENTE, circuito = "sempre", sombra = true },
	letreiro_rua = { parte = "LuzNeon", alcance = 26, brilho = 1.7, cor = C(255, 78, 52), circuito = "sempre", unica = true, dy = 9, dz = -4 },
	porta_seguranca = { parte = "LuzTranca", semLuz = true, cor = C(200, 40, 30), cor2 = C(90, 230, 110), circuito = "estado" },
	quadro_eletrico = { parte = "LuzPainel", semLuz = true, cor = C(200, 150, 40) },
	mesa_seguranca = { parte = "LuzPainel", semLuz = true, cor = C(230, 170, 60), circuito = "seguranca" }, gravador_fita = { parte = "LuzPainel", semLuz = true, cor = C(230, 60, 40), circuito = "seguranca" },
}
return L

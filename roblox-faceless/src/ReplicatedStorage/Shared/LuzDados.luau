-- LuzDados: que luz cada peça do kit tem (Story: FACELESS-SISTEMAS). parte = grupo que acende; circuito = nil usa o do ambiente.
-- Circuitos: terreo, andar, subsolo, seguranca, garagem, elevador (ligados pelo capítulo); emergencia (só acesa com a energia do lugar
-- desligada); sempre (vela, luar, fornalha); carro (só com o alarme daquele carro disparado, atributo Alarme do modelo); ligada (atributo Ligada do modelo). O cliente (LuzesCliente) acende, faz piscar e escolhe as sombras.
local C = Color3.fromRGB
-- cor = a da luz; vidro = a da peça acesa (neon). A tela do Roblox satura: a luz 255,180,94 da versão 12 deixou o mármore laranja vivo e a cúpula
-- amarelo-limão nos prints do dono. Por isso as luzes são quase brancas e o vidro é mais escuro e pálido do que se quer ver.
-- aneis = luzes menores no mesmo lugar. No celular (medido no print, tools/modelagem/celular.py) uma luz clareia tudo por igual até quase o fim do
-- alcance: uma só vira um disco chapado; duas ou três, uma dentro da outra, fazem a claridade cair aos poucos e deixam escuro entre as lâmpadas.
-- halo = brilho macio no ar em volta da peça acesa: diâmetro em studs e força. ceu = por ela entram o luar e o relâmpago (LuzNoAr).
-- pri = studs de vantagem na escolha das luzes que ficam ligadas (a cabine do elevador é o destino: acende antes das outras).
local AMBAR, QUENTE, FRIA, LUA, VELA = C(255, 196, 134), C(255, 220, 182), C(214, 232, 220), C(134, 162, 210), C(255, 184, 116)
local CUPULA, LEITOSO = C(202, 160, 111), C(214, 184, 142)
local L = {
	arandela = { parte = "LuzCupula", halo = { tam = 7, forca = 0.7 }, alcance = 15, brilho = 0.3, cor = AMBAR, vidro = CUPULA, aneis = { { alcance = 8.5, brilho = 0.45 }, { alcance = 4.5, brilho = 0.5 } } },
	lustre = { parte = "LuzVelas", halo = { tam = 18, forca = 0.42 }, alcance = 42, brilho = 0.3, cor = C(255, 210, 166), vidro = C(232, 194, 146), unica = true, dy = -6, sombra = true, aneis = { { alcance = 27, brilho = 0.5, cor = C(255, 203, 150) } } },
	lustre_jantar = { parte = "LuzVelas", halo = { tam = 12, forca = 0.42 }, alcance = 34, brilho = 0.26, cor = C(255, 210, 166), vidro = C(232, 194, 146), unica = true, dy = -4, sombra = true, aneis = { { alcance = 21, brilho = 0.42, cor = C(255, 203, 150) } } },
	luminaria_teto = { parte = "LuzVidro", halo = { tam = 9, forca = 0.5 }, alcance = 21, brilho = 0.16, cor = QUENTE, vidro = LEITOSO, sombra = true, aneis = { { alcance = 14, brilho = 0.26 } } },
	lampada_tubular = { parte = "LuzTubo", halo = { tam = 10, forca = 0.42 }, alcance = 26, brilho = 0.18, cor = FRIA, vidro = C(186, 206, 194), unica = true, sombra = true, aneis = { { alcance = 15.5, brilho = 0.3 } } },
	luz_emergencia = { parte = "LuzVidro", halo = { tam = 7, forca = 0.8 }, alcance = 16, brilho = 0.32, cor = C(255, 104, 80), vidro = C(208, 66, 48), unica = true, circuito = "emergencia", aneis = { { alcance = 9, brilho = 0.55 } } },
	placa_saida = { parte = "LuzVidro", halo = { tam = 5, forca = 0.42 }, alcance = 9, brilho = 0.6, cor = C(130, 220, 162), vidro = C(84, 148, 108), circuito = "sempre", texto = "SAÍDA" },
	abajur = { parte = "LuzCupula", halo = { tam = 6.5, forca = 0.62 }, alcance = 12, brilho = 0.3, cor = AMBAR, vidro = C(188, 146, 100), aneis = { { alcance = 6.5, brilho = 0.7 } } },
	vela = { parte = "LuzChama", halo = { tam = 3.4, forca = 0.75 }, alcance = 10, brilho = 0.3, cor = VELA, circuito = "sempre", pisca = "vela", aneis = { { alcance = 5.5, brilho = 0.6 } } },
	luz_quadro = { parte = "LuzTubo", tipo = "SpotLight", alcance = 15, brilho = 1.5, angulo = 110, cor = AMBAR, vidro = CUPULA, circuito = "sempre", montada = true }, -- haste de latão em cima da pintura (montada em Hotel, não é peça do kit)
	janela = { parte = "LuzVidro", ceu = true, tipo = "SpotLight", alcance = 24, brilho = 0.5, pri = -12, angulo = 78, cor = LUA, circuito = "sempre", vidro = C(30, 38, 52), sombra = true }, -- a vista da noite vem por cima (Modules/Telas)
	elevador_cabine = { parte = "LuzTeto", alcance = 12, brilho = 0.75, cor = C(255, 226, 190), vidro = LEITOSO, circuito = "elevador", pri = 30 },
	elevador_teclado = { parte = "LuzVisor", alcance = 6, brilho = 0.6, cor = C(120, 240, 150), circuito = "elevador" },
	monitores = { parte = "Tela", alcance = 15, brilho = 0.9, cor = C(150, 180, 200), unica = true, circuito = "seguranca", pisca = "tv", dz = -2.4 },
	tv_antiga = { parte = "Tela", alcance = 11, brilho = 0.9, cor = C(150, 170, 200), pisca = "tv" },
	caldeira = { parte = "LuzBoca", halo = { tam = 8, forca = 0.5 }, alcance = 17, brilho = 1.3, cor = C(255, 132, 72), vidro = C(226, 104, 44), circuito = "sempre", pisca = "vela" },
	carro_b = { parte = "LuzFarol", tipo = "SpotLight", alcance = 50, brilho = 3, angulo = 60, cor = QUENTE, vidro = C(236, 214, 180), circuito = "carro", pisca = "alarme" },
	carro_a = { parte = "LuzFarol", semLuz = true, cor = QUENTE, vidro = C(236, 214, 180), circuito = "carro", pisca = "alarme" },
	-- laboratório e dutos: o foco da mesa, a água do tanque (acesa por si, mesmo sem energia) e a sala que vaza pela chapa rasgada
	luz_cirurgica = { parte = "LuzVidro", halo = { tam = 9, forca = 0.5 }, alcance = 24, brilho = 0.22, cor = FRIA, vidro = C(186, 206, 194), unica = true, dy = -3.4, sombra = true, aneis = { { alcance = 14, brilho = 0.42 } } },
	tanque_vidro = { parte = "LuzAgua", halo = { tam = 10, forca = 0.34 }, alcance = 15, brilho = 0.3, cor = C(150, 214, 188), vidro = C(66, 108, 92), unica = true, circuito = "sempre", aneis = { { alcance = 8.5, brilho = 0.5 } } },
	duto_fresta = { parte = "LuzFresta", alcance = 8, brilho = 0.3, cor = FRIA, vidro = C(150, 166, 156), unica = true, aneis = { { alcance = 4.5, brilho = 0.45 } } },
	-- só a peça acesa, sem luz de verdade (estado do capítulo): cor conforme o atributo Estado do modelo (0 = cor, 1 = cor2)
	gerador = { parte = "LuzPainel", semLuz = true, cor = C(200, 40, 30), cor2 = C(90, 230, 110), circuito = "estado" },
	caixa_fusiveis = { parte = "LuzEstado", semLuz = true, cor = C(200, 40, 30), cor2 = C(90, 230, 110), circuito = "estado" },
	alavanca_portao = { parte = "LuzEstado", semLuz = true, cor = C(200, 40, 30), cor2 = C(90, 230, 110), circuito = "estado" },
	monta_carga = { parte = "LuzEstado", semLuz = true, cor = C(70, 26, 18), cor2 = C(240, 150, 60), circuito = "estado" },
	lavadora_industrial = { parte = "LuzPainel", semLuz = true, cor = C(240, 170, 70), circuito = "ligada" }, secadora = { parte = "LuzPainel", semLuz = true, cor = C(200, 60, 40) }, calandra = { parte = "LuzPainel", semLuz = true, cor = C(200, 60, 40) },
	poste_rua = { parte = "LuzVidro", halo = { tam = 14, forca = 0.5 }, alcance = 34, brilho = 1.9, cor = QUENTE, vidro = LEITOSO, circuito = "sempre", sombra = true },
	letreiro_rua = { parte = "LuzNeon", halo = { tam = 24, forca = 0.4 }, alcance = 26, brilho = 1.7, cor = C(255, 78, 52), circuito = "sempre", unica = true, dy = 9, dz = -4 },
	porta_seguranca = { parte = "LuzTranca", semLuz = true, cor = C(200, 40, 30), cor2 = C(90, 230, 110), circuito = "estado" },
	quadro_eletrico = { parte = "LuzPainel", semLuz = true, cor = C(200, 150, 40) },
	radar = { parte = "LuzVisor", semLuz = true, cor = C(96, 214, 122), circuito = "sempre" }, -- exposto no balcão da loja
	mesa_seguranca = { parte = "LuzPainel", semLuz = true, cor = C(230, 170, 60), circuito = "seguranca" }, gravador_fita = { parte = "LuzPainel", semLuz = true, cor = C(230, 60, 40), circuito = "seguranca" },
}
return L

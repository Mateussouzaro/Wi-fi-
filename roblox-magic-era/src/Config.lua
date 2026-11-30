-- Config (ModuleScript in ReplicatedStorage): every gameplay number of MAGIC ERA in one place,
-- shared by the server (rules) and the client (HUD, effects). Design record: design/gdd/*.md.
-- Positions are studs on the map (x, z); the server puts them on the ground.

local C = {}
local RGB = Color3.fromRGB

C.VERSAO = "0.7.0"
C.ATUALIZACOES = {
	{ "0.7.0", "Visual novo da interface: botões inclinados coloridos com contorno, pontilhado e brilho que passa, botões redondos de combate, barras inclinadas, menu em blocos com ícones grandes, painéis com fita dourada." },
	{ "0.6.1", "Loja de Robux (💎): VIP Cavaleiro, Moedas em Dobro, Mochila Grande, Asas Mágicas, moedas e Poção de Experiência." },
	{ "0.6.0", "Etapa 2 — Combate: ataque pesado (💥) que arremessa, atordoa e quebra a guarda; travar alvo (🎯); inimigos piscam e recuam a cada golpe e caem ao ser derrotados; Cavaleiros Corrompidos levantam a guarda; botões organizados para não cobrir o pulo em nenhum celular." },
	{ "0.5.0", "Etapa 1 — Gráficos: sombras reais, áreas escuras corrigidas, nascer e pôr do sol, noite azulada, tempestades com raios, vento nas árvores e na grama, pólen de dia e vaga-lumes à noite, qualidade Baixo/Médio/Alto controlando sombras, vento e partículas." },
	{ "0.4.2", "Praça dos Cavaleiros numa clareira calçada (nada de pedras em volta), botões longe do pulo do Roblox, luz com mais contraste." },
	{ "0.4.1", "Correção: os painéis (menu, mapa, inventário...) não ficam mais apagados atrás de uma camada escura; símbolos que apareciam como quadradinhos trocados." },
	{ "0.4.0", "Visual novo: logo, menu principal, retrato do HUD, ícones de magias, mapa ilustrado de Aurélia, ícones de itens, insígnias dos ranks, capitães dos esquadrões, grimório e efeitos mágicos do pacote visual oficial." },
	{ "0.3.1", "Praça dos Cavaleiros num campo aberto: chegada, Templo do Grimório e NPCs sem nada no caminho." },
	{ "0.3.0", "Templo do Grimório na vila e a seta dourada que guia até ele e até o objetivo de cada missão." },
	{ "0.2.0", "Grimórios de 1 a 5 folhas e 18 atributos mágicos, 72 magias com efeitos próprios, combate com combos, esquiva e bloqueio, inimigos e o Golem Ancestral, missões da história, esquadrões, obeliscos de teletransporte, inventário e salvamento." },
	{ "0.1.0", "O reino de Aurélia: a vila do rio, a floresta e as colinas." },
}
C.CREDITOS = {
	"Mapa e modelos 3D: \"Slavic World Free\" por EmacEArt",
	"Jogo, sistemas e efeitos: MAGIC ERA",
	"Arte do pacote visual (logo, menu, HUD, mapa, ícones, personagens, cenários): MAGIC ERA",
	"Animações e sons padrão: Roblox",
}

-- ------------------------------------------------------------------ grimoires (leaves)
-- chance = roll weight; mana / dano multiply the caster's mana pool and spell damage
C.FOLHAS = {
	{ n = 1, nome = "Uma folha", raridade = "Comum", chance = 40, mana = 1.00, dano = 1.00, cor = RGB(190, 190, 190) },
	{ n = 2, nome = "Duas folhas", raridade = "Incomum", chance = 30, mana = 1.08, dano = 1.04, cor = RGB(90, 200, 120) },
	{ n = 3, nome = "Três folhas", raridade = "Raro", chance = 20, mana = 1.16, dano = 1.08, cor = RGB(80, 150, 255) },
	{ n = 4, nome = "Quatro folhas", raridade = "Épico", chance = 8.5, mana = 1.25, dano = 1.13, cor = RGB(190, 90, 255) },
	{ n = 5, nome = "Cinco folhas", raridade = "Lendário", chance = 1.5, mana = 1.35, dano = 1.18, cor = RGB(255, 190, 60) },
}

C.RARIDADES = {
	Comum = { cor = RGB(200, 200, 200), ordem = 1 },
	Incomum = { cor = RGB(90, 210, 110), ordem = 2 },
	Raro = { cor = RGB(70, 150, 255), ordem = 3 },
	["Épico"] = { cor = RGB(190, 90, 255), ordem = 4 },
	["Lendário"] = { cor = RGB(255, 180, 50), ordem = 5 },
	["Mítico"] = { cor = RGB(255, 70, 110), ordem = 6 },
}

-- ------------------------------------------------------------------ magic attributes
-- Spell kinds the engine knows (server rules in Combate, visuals in Efeitos):
--   projetil  {dano, vel, alcance, raio, qtd?, abertura?}   flies straight, hits the first enemy
--   area      {dano, alcance, raio, atraso, ticks?, intervalo?} lands on the aimed point
--   aura      {dano, raio, ticks, intervalo}                pulses around the caster
--   linha     {dano, comprimento, largura}                  instant strike in front
--   investida {dano, distancia, largura}                    the caster dashes, hits on the way
--   escudo    {valor, duracao}                              absorbs damage
--   cura      {valor, raio}                                 heals the caster and allies near
--   teleporte {alcance, dano, raio}                         blinks to the aimed point, hits there
-- Status (efeito): queima {dps, dur}, lento {pct, dur}, atordoa {dur}, congela {dur},
--   puxa {forca}, empurra {forca}, drena {pct}, anula {} (breaks shields, +50% on magical foes)
-- Slots: 1 basic, 2 special, 3 special (level 5), 4 ultimate (level 10). Costs/cooldowns per slot.
C.SLOT_NIVEL = { 1, 1, 5, 10 }
C.SLOT_NOME = { "Básico", "Especial", "Técnica", "Suprema" }

local function A(t) return t end
C.ATRIBUTOS = {
	A({ id = "fogo", nome = "Fogo", raridade = "Comum", cor = RGB(255, 110, 40), cor2 = RGB(255, 215, 90), forma = "esfera", particula = "fogo",
		desc = "Chamas que queimam o inimigo com o tempo.",
		magias = {
			{ nome = "Bola de Fogo", tipo = "projetil", mana = 6, cd = 0.9, dano = 16, vel = 120, alcance = 110, raio = 3, efeito = { queima = { dps = 3, dur = 3 } } },
			{ nome = "Leque de Chamas", tipo = "projetil", mana = 20, cd = 6, dano = 11, vel = 100, alcance = 70, raio = 3, qtd = 5, abertura = 40, efeito = { queima = { dps = 3, dur = 2 } } },
			{ nome = "Pilar Ígneo", tipo = "area", mana = 28, cd = 10, dano = 36, alcance = 70, raio = 12, atraso = 0.6, efeito = { queima = { dps = 5, dur = 3 } } },
			{ nome = "Sol Carmesim", tipo = "area", mana = 60, cd = 35, dano = 125, alcance = 80, raio = 28, atraso = 1.4, efeito = { queima = { dps = 8, dur = 4 } } },
		} }),
	A({ id = "agua", nome = "Água", raridade = "Comum", cor = RGB(60, 150, 255), cor2 = RGB(180, 235, 255), forma = "gota", particula = "brilho",
		desc = "Correntes que empurram, puxam e curam aliados.",
		magias = {
			{ nome = "Projétil d'Água", tipo = "projetil", mana = 6, cd = 0.9, dano = 15, vel = 130, alcance = 110, raio = 3, efeito = { empurra = { forca = 25 } } },
			{ nome = "Chicote Aquático", tipo = "linha", mana = 20, cd = 6, dano = 28, comprimento = 40, largura = 7, efeito = { puxa = { forca = 35 } } },
			{ nome = "Bênção da Nascente", tipo = "cura", mana = 28, cd = 12, valor = 40, raio = 22 },
			{ nome = "Maremoto do Dragão", tipo = "area", mana = 60, cd = 35, dano = 115, alcance = 70, raio = 30, atraso = 1.2, efeito = { lento = { pct = 40, dur = 3 } } },
		} }),
	A({ id = "vento", nome = "Vento", raridade = "Comum", cor = RGB(140, 255, 200), cor2 = RGB(235, 255, 245), forma = "lamina", particula = "fumaca",
		desc = "Lâminas rápidas e investidas no ar.",
		magias = {
			{ nome = "Lâmina de Vento", tipo = "projetil", mana = 5, cd = 0.8, dano = 14, vel = 170, alcance = 120, raio = 3 },
			{ nome = "Corte Cruzado", tipo = "projetil", mana = 20, cd = 6, dano = 14, vel = 160, alcance = 90, raio = 3, qtd = 3, abertura = 25 },
			{ nome = "Rajada Ascendente", tipo = "investida", mana = 28, cd = 9, dano = 30, distancia = 45, largura = 9, efeito = { empurra = { forca = 40 } } },
			{ nome = "Tornado Celeste", tipo = "area", mana = 60, cd = 35, dano = 24, alcance = 70, raio = 20, atraso = 0.5, ticks = 6, intervalo = 0.5, efeito = { puxa = { forca = 25 } } },
		} }),
	A({ id = "terra", nome = "Terra", raridade = "Comum", cor = RGB(160, 115, 70), cor2 = RGB(210, 180, 130), forma = "cubo", particula = "poeira",
		desc = "Rochas pesadas, muralhas e tremores.",
		magias = {
			{ nome = "Pedra Arremessada", tipo = "projetil", mana = 6, cd = 1.0, dano = 19, vel = 95, alcance = 90, raio = 3.5 },
			{ nome = "Muralha de Rocha", tipo = "escudo", mana = 20, cd = 10, valor = 70, duracao = 6 },
			{ nome = "Espinhos da Terra", tipo = "linha", mana = 28, cd = 9, dano = 34, comprimento = 45, largura = 9, efeito = { atordoa = { dur = 0.8 } } },
			{ nome = "Punho do Titã", tipo = "area", mana = 60, cd = 35, dano = 130, alcance = 60, raio = 24, atraso = 1.2, efeito = { atordoa = { dur = 1.5 } } },
		} }),
	A({ id = "plantas", nome = "Plantas", raridade = "Comum", cor = RGB(90, 200, 80), cor2 = RGB(255, 170, 215), forma = "petala", particula = "petalas",
		desc = "Vinhas que prendem e flores que curam.",
		magias = {
			{ nome = "Semente Explosiva", tipo = "projetil", mana = 6, cd = 0.9, dano = 15, vel = 110, alcance = 100, raio = 4 },
			{ nome = "Vinhas Aprisionadoras", tipo = "area", mana = 20, cd = 7, dano = 18, alcance = 60, raio = 14, atraso = 0.4, efeito = { congela = { dur = 1.6 } } },
			{ nome = "Flor da Vida", tipo = "cura", mana = 28, cd = 12, valor = 38, raio = 24 },
			{ nome = "Jardim Ancestral", tipo = "area", mana = 60, cd = 35, dano = 24, alcance = 60, raio = 26, atraso = 0.6, ticks = 5, intervalo = 0.6, efeito = { drena = { pct = 30 } } },
		} }),
	A({ id = "relampago", nome = "Relâmpago", raridade = "Incomum", cor = RGB(255, 240, 90), cor2 = RGB(170, 215, 255), forma = "raio", particula = "faisca",
		desc = "Velocidade pura e choques que paralisam.",
		magias = {
			{ nome = "Faísca", tipo = "projetil", mana = 5, cd = 0.7, dano = 13, vel = 240, alcance = 120, raio = 2.5, efeito = { lento = { pct = 20, dur = 1 } } },
			{ nome = "Passo Trovejante", tipo = "investida", mana = 20, cd = 6, dano = 26, distancia = 50, largura = 8 },
			{ nome = "Corrente Elétrica", tipo = "linha", mana = 28, cd = 9, dano = 36, comprimento = 55, largura = 6, efeito = { atordoa = { dur = 0.7 } } },
			{ nome = "Julgamento do Trovão", tipo = "area", mana = 60, cd = 35, dano = 122, alcance = 80, raio = 26, atraso = 1.0, efeito = { atordoa = { dur = 1.2 } } },
		} }),
	A({ id = "gelo", nome = "Gelo", raridade = "Incomum", cor = RGB(150, 220, 255), cor2 = RGB(245, 252, 255), forma = "estilhaco", particula = "neve",
		desc = "Estilhaços que desaceleram e prisões de gelo.",
		magias = {
			{ nome = "Estilhaço de Gelo", tipo = "projetil", mana = 6, cd = 0.9, dano = 14, vel = 140, alcance = 110, raio = 3, efeito = { lento = { pct = 30, dur = 2 } } },
			{ nome = "Rajada Glacial", tipo = "projetil", mana = 20, cd = 6, dano = 12, vel = 130, alcance = 80, raio = 3, qtd = 4, abertura = 30, efeito = { lento = { pct = 30, dur = 2 } } },
			{ nome = "Prisão de Gelo", tipo = "area", mana = 28, cd = 11, dano = 22, alcance = 60, raio = 12, atraso = 0.5, efeito = { congela = { dur = 2.0 } } },
			{ nome = "Inverno Eterno", tipo = "aura", mana = 60, cd = 35, dano = 30, raio = 30, ticks = 4, intervalo = 0.7, efeito = { lento = { pct = 50, dur = 3 } } },
		} }),
	A({ id = "cristal", nome = "Cristal", raridade = "Incomum", cor = RGB(200, 140, 255), cor2 = RGB(255, 225, 255), forma = "estilhaco", particula = "brilho",
		desc = "Lanças cristalinas e armaduras reluzentes.",
		magias = {
			{ nome = "Lança de Cristal", tipo = "projetil", mana = 6, cd = 1.0, dano = 18, vel = 140, alcance = 115, raio = 3 },
			{ nome = "Armadura de Cristal", tipo = "escudo", mana = 20, cd = 10, valor = 75, duracao = 7 },
			{ nome = "Chuva de Cristais", tipo = "area", mana = 28, cd = 9, dano = 14, alcance = 70, raio = 16, atraso = 0.5, ticks = 3, intervalo = 0.4 },
			{ nome = "Catedral de Cristal", tipo = "area", mana = 60, cd = 35, dano = 125, alcance = 70, raio = 26, atraso = 1.3, efeito = { atordoa = { dur = 1.0 } } },
		} }),
	A({ id = "correntes", nome = "Correntes", raridade = "Incomum", cor = RGB(200, 205, 220), cor2 = RGB(110, 255, 225), forma = "corrente", particula = "faisca",
		desc = "Elos mágicos que prendem e arrastam.",
		magias = {
			{ nome = "Corrente Lançada", tipo = "projetil", mana = 6, cd = 1.0, dano = 16, vel = 150, alcance = 100, raio = 3, efeito = { puxa = { forca = 35 } } },
			{ nome = "Amarras", tipo = "area", mana = 20, cd = 8, dano = 15, alcance = 60, raio = 10, atraso = 0.3, efeito = { congela = { dur = 1.8 } } },
			{ nome = "Chicote de Elos", tipo = "linha", mana = 28, cd = 8, dano = 32, comprimento = 42, largura = 8 },
			{ nome = "Cárcere Infinito", tipo = "area", mana = 60, cd = 35, dano = 110, alcance = 70, raio = 24, atraso = 1.0, efeito = { congela = { dur = 2.5 } } },
		} }),
	A({ id = "luz", nome = "Luz", raridade = "Raro", cor = RGB(255, 245, 190), cor2 = RGB(255, 210, 110), forma = "lanca", particula = "brilho",
		desc = "A magia mais rápida: flechas e passos de luz.",
		magias = {
			{ nome = "Flecha de Luz", tipo = "projetil", mana = 5, cd = 0.8, dano = 15, vel = 280, alcance = 140, raio = 2.5 },
			{ nome = "Passo da Luz", tipo = "teleporte", mana = 20, cd = 7, dano = 22, alcance = 55, raio = 10 },
			{ nome = "Cura Radiante", tipo = "cura", mana = 28, cd = 12, valor = 45, raio = 24 },
			{ nome = "Espadas do Sol", tipo = "area", mana = 60, cd = 35, dano = 33, alcance = 80, raio = 26, atraso = 0.6, ticks = 4, intervalo = 0.35 },
		} }),
	A({ id = "trevas", nome = "Trevas", raridade = "Raro", cor = RGB(120, 60, 190), cor2 = RGB(40, 10, 60), forma = "esfera", particula = "sombra",
		desc = "Sombras que drenam a vida dos inimigos.",
		magias = {
			{ nome = "Esfera Sombria", tipo = "projetil", mana = 6, cd = 1.0, dano = 17, vel = 110, alcance = 105, raio = 3.5, efeito = { drena = { pct = 15 } } },
			{ nome = "Mão das Sombras", tipo = "area", mana = 20, cd = 7, dano = 26, alcance = 60, raio = 12, atraso = 0.5, efeito = { puxa = { forca = 30 } } },
			{ nome = "Manto Noturno", tipo = "escudo", mana = 28, cd = 12, valor = 60, duracao = 6 },
			{ nome = "Eclipse Abissal", tipo = "area", mana = 60, cd = 35, dano = 130, alcance = 70, raio = 28, atraso = 1.5, efeito = { drena = { pct = 20 } } },
		} }),
	A({ id = "espelhos", nome = "Espelhos", raridade = "Raro", cor = RGB(220, 240, 255), cor2 = RGB(150, 195, 255), forma = "espelho", particula = "brilho",
		desc = "Reflexos que se multiplicam e confundem.",
		magias = {
			{ nome = "Reflexo Cortante", tipo = "projetil", mana = 6, cd = 0.9, dano = 16, vel = 150, alcance = 110, raio = 3 },
			{ nome = "Prisma Refletor", tipo = "escudo", mana = 20, cd = 10, valor = 65, duracao = 6 },
			{ nome = "Labirinto de Espelhos", tipo = "aura", mana = 28, cd = 10, dano = 16, raio = 18, ticks = 3, intervalo = 0.5, efeito = { lento = { pct = 30, dur = 2 } } },
			{ nome = "Mil Reflexos", tipo = "projetil", mana = 60, cd = 35, dano = 20, vel = 170, alcance = 100, raio = 4, qtd = 9, abertura = 90 },
		} }),
	A({ id = "mercurio", nome = "Mercúrio", raridade = "Raro", cor = RGB(195, 200, 212), cor2 = RGB(240, 242, 250), forma = "gota", particula = "brilho",
		desc = "Metal líquido: balas, chuvas e domos.",
		magias = {
			{ nome = "Bala de Mercúrio", tipo = "projetil", mana = 6, cd = 0.9, dano = 18, vel = 190, alcance = 115, raio = 2.5 },
			{ nome = "Chuva Metálica", tipo = "area", mana = 20, cd = 7, dano = 13, alcance = 70, raio = 15, atraso = 0.4, ticks = 3, intervalo = 0.35 },
			{ nome = "Domo de Mercúrio", tipo = "escudo", mana = 28, cd = 12, valor = 85, duracao = 6 },
			{ nome = "Lanças Prateadas", tipo = "projetil", mana = 60, cd = 35, dano = 24, vel = 180, alcance = 110, raio = 3.5, qtd = 7, abertura = 60 },
		} }),
	A({ id = "espacial", nome = "Espacial", raridade = "Épico", cor = RGB(100, 70, 220), cor2 = RGB(190, 150, 255), forma = "esfera", particula = "estrelas",
		desc = "Dobra o espaço: portais e distorções.",
		magias = {
			{ nome = "Fenda Espacial", tipo = "projetil", mana = 6, cd = 0.9, dano = 17, vel = 150, alcance = 120, raio = 3 },
			{ nome = "Portal", tipo = "teleporte", mana = 20, cd = 7, dano = 22, alcance = 75, raio = 10 },
			{ nome = "Distorção", tipo = "area", mana = 28, cd = 9, dano = 30, alcance = 70, raio = 14, atraso = 0.4, efeito = { puxa = { forca = 30 } } },
			{ nome = "Colapso Dimensional", tipo = "area", mana = 60, cd = 35, dano = 135, alcance = 80, raio = 30, atraso = 1.6, efeito = { puxa = { forca = 40 } } },
		} }),
	A({ id = "gravidade", nome = "Gravidade", raridade = "Épico", cor = RGB(110, 50, 160), cor2 = RGB(210, 130, 255), forma = "esfera", particula = "sombra",
		desc = "Esmaga e atrai tudo ao redor.",
		magias = {
			{ nome = "Esfera Gravitacional", tipo = "projetil", mana = 6, cd = 1.0, dano = 16, vel = 110, alcance = 105, raio = 3.5, efeito = { lento = { pct = 30, dur = 2 } } },
			{ nome = "Esmagar", tipo = "area", mana = 20, cd = 7, dano = 32, alcance = 60, raio = 14, atraso = 0.6, efeito = { atordoa = { dur = 0.8 } } },
			{ nome = "Singularidade", tipo = "area", mana = 28, cd = 10, dano = 11, alcance = 70, raio = 18, atraso = 0.4, ticks = 4, intervalo = 0.4, efeito = { puxa = { forca = 30 } } },
			{ nome = "Queda dos Céus", tipo = "area", mana = 60, cd = 35, dano = 138, alcance = 80, raio = 28, atraso = 1.6, efeito = { atordoa = { dur = 1.5 } } },
		} }),
	A({ id = "sangue", nome = "Sangue", raridade = "Épico", cor = RGB(190, 20, 45), cor2 = RGB(255, 90, 100), forma = "lamina", particula = "sangue",
		desc = "Lâminas rubras que roubam vida.",
		magias = {
			{ nome = "Lâmina Rubra", tipo = "projetil", mana = 6, cd = 0.9, dano = 16, vel = 150, alcance = 105, raio = 3, efeito = { drena = { pct = 20 } } },
			{ nome = "Lanças de Sangue", tipo = "projetil", mana = 20, cd = 6, dano = 14, vel = 150, alcance = 90, raio = 3, qtd = 3, abertura = 20, efeito = { drena = { pct = 15 } } },
			{ nome = "Pacto Sanguíneo", tipo = "cura", mana = 28, cd = 12, valor = 50, raio = 0 },
			{ nome = "Maré Escarlate", tipo = "aura", mana = 60, cd = 35, dano = 32, raio = 26, ticks = 4, intervalo = 0.5, efeito = { drena = { pct = 25 } } },
		} }),
	A({ id = "tempo", nome = "Tempo", raridade = "Lendário", cor = RGB(255, 215, 120), cor2 = RGB(120, 220, 255), forma = "relogio", particula = "estrelas",
		desc = "Desacelera, pausa e volta o tempo.",
		magias = {
			{ nome = "Projétil Temporal", tipo = "projetil", mana = 6, cd = 0.9, dano = 15, vel = 140, alcance = 115, raio = 3, efeito = { lento = { pct = 40, dur = 2 } } },
			{ nome = "Pausa", tipo = "area", mana = 20, cd = 9, dano = 14, alcance = 60, raio = 14, atraso = 0.3, efeito = { congela = { dur = 2.2 } } },
			{ nome = "Retorno", tipo = "cura", mana = 28, cd = 14, valor = 60, raio = 0 },
			{ nome = "Mundo Parado", tipo = "aura", mana = 60, cd = 40, dano = 115, raio = 34, ticks = 1, intervalo = 0.5, efeito = { congela = { dur = 3.0 } } },
		} }),
}
-- unlocked by the story mission "O Grimório Sem Cor"; costs no mana (longer cooldowns instead)
C.ANTIMAGIA = { id = "antimagia", nome = "Anti-Magia", raridade = "Mítico", cor = RGB(25, 25, 30), cor2 = RGB(200, 30, 40), forma = "espada", particula = "sombra",
	desc = "Não tem mana: anula escudos e fere magos e chefes com mais força.",
	magias = {
		{ nome = "Corte Anulador", tipo = "linha", mana = 0, cd = 1.1, dano = 20, comprimento = 18, largura = 10, efeito = { anula = {} } },
		{ nome = "Investida Negra", tipo = "investida", mana = 0, cd = 7, dano = 30, distancia = 45, largura = 9, efeito = { anula = {} } },
		{ nome = "Rebater", tipo = "escudo", mana = 0, cd = 12, valor = 90, duracao = 3 },
		{ nome = "Lâmina do Vazio", tipo = "area", mana = 0, cd = 45, dano = 145, alcance = 40, raio = 22, atraso = 1.0, efeito = { anula = {} } },
	} }
C.ANTIMAGIA_NIVEL = 11 -- level for the mission (8 with a five-leaf grimoire)
C.ANTIMAGIA_NIVEL_5F = 8
C.ATRIBUTO_PESO = { Comum = 12, Incomum = 6, Raro = 3, ["Épico"] = 1.1, ["Lendário"] = 0.7 }

function C.atributo(id)
	if id == "antimagia" then return C.ANTIMAGIA end
	for _, a in ipairs(C.ATRIBUTOS) do if a.id == id then return a end end
	return nil
end

-- ------------------------------------------------------------------ character
C.PERSONAGEM = {
	vidaBase = 100, vidaNivel = 15, vidaVit = 10,
	manaBase = 100, manaNivel = 8, manaEsp = 8,
	regenBase = 6, regenEsp = 0.3, -- mana per second
	danoNivel = 0.06, danoPoder = 0.025, danoForca = 0.04,
	pontosNivel = 3, nivelMax = 50,
}
function C.xpPara(nivel) return math.floor(80 * nivel ^ 1.6) end
function C.vidaMax(nivel, vit) local P = C.PERSONAGEM return P.vidaBase + P.vidaNivel * (nivel - 1) + P.vidaVit * vit end
function C.manaMax(nivel, esp, folhas)
	local P = C.PERSONAGEM
	local f = C.FOLHAS[folhas or 1] or C.FOLHAS[1]
	return math.floor((P.manaBase + P.manaNivel * (nivel - 1) + P.manaEsp * esp) * f.mana)
end

C.MOVIMENTO = {
	andar = 16, correr = 28, pulo = 50,
	puloDuploNivel = 2, planarNivel = 4, vooNivel = 15, vooNivelVento = 6,
	planarQueda = 10, planarVel = 34,
	vooVel = 46, vooMana = 6, -- mana per second while flying
}

C.COMBATE = {
	combo = { 6, 7, 11 }, comboAlcance = 9, comboIntervalo = 0.32, comboReset = 1.2, comboEmpurra = 30,
	esquivaCd = 1.1, esquivaInvul = 0.4, esquivaDist = 26,
	bloqueioReducao = 0.75, bloqueioPerfeito = 0.3, contraAtordoa = 1.2,
	aereoDano = 1.25, -- combo hits in the air (falling) do more
	critChance = 0.08, critMult = 1.6,
	-- the heavy attack: a slow, wide blow that throws back, stuns and breaks guards
	pesadoCd = 2.6, pesadoPreparo = 0.35, pesadoAlcance = 12, pesadoMult = 1.8, pesadoEmpurra = 45, pesadoAtordoa = 0.6,
	-- corrupted knights raise their guard: less damage from everything but the heavy attack
	guardaReducao = 0.6, guardaDur = 1.4, guardaCd = 6,
	recuo = 10, -- every hit pushes a normal enemy back a little
}

-- ------------------------------------------------------------------ ranks and squads
C.RANKS = {
	{ nome = "Novato", meritos = 0 },
	{ nome = "Cavaleiro Júnior", meritos = 150 },
	{ nome = "Cavaleiro Intermediário", meritos = 500 },
	{ nome = "Cavaleiro Sênior", meritos = 1200 },
	{ nome = "Vice-capitão", meritos = 2500 },
	{ nome = "Capitão", meritos = 5000 },
}
function C.rank(meritos)
	local r = 1
	for i, k in ipairs(C.RANKS) do if meritos >= k.meritos then r = i end end
	return r, C.RANKS[r].nome
end
C.ESQUADRAO_NIVEL = 3
C.ESQUADROES = {
	{ id = "grifos", nome = "Grifos Dourados", cor = RGB(255, 200, 60), simbolo = "⭐", bonus = "xp", valor = 0.05, lider = "Capitã Seraphine", desc = "+5% de experiência" },
	{ id = "corvos", nome = "Corvos de Ferro", cor = RGB(70, 72, 85), simbolo = "⚔", bonus = "forca", valor = 0.08, lider = "Capitão Dorian", desc = "+8% de dano corpo a corpo" },
	{ id = "fenix", nome = "Fênix Carmesim", cor = RGB(220, 50, 50), simbolo = "🔥", bonus = "magia", valor = 0.05, lider = "Capitã Ignis", desc = "+5% de dano mágico" },
	{ id = "lobos", nome = "Lobos de Prata", cor = RGB(190, 200, 220), simbolo = "🌙", bonus = "vida", valor = 0.08, lider = "Capitão Varek", desc = "+8% de vida" },
	{ id = "serpentes", nome = "Serpentes de Jade", cor = RGB(40, 170, 110), simbolo = "🐍", bonus = "regen", valor = 0.15, lider = "Capitã Nyssa", desc = "+15% de regeneração de mana" },
}
function C.esquadrao(id) for _, e in ipairs(C.ESQUADROES) do if e.id == id then return e end end end

-- ------------------------------------------------------------------ places (studs; y from the ground)
-- the Knights' Plaza: a paved clearing north of the village (map pieces inside it removed, ground flattened)
C.PRACA = { x = -96, z = -160, r = 40 }
C.SPAWN = { -96, -128 } -- the south side of the plaza, facing the temple
C.NPCS = {
	{ id = "liora", nome = "Capitã Liora", papel = "Missões da história", pos = { -120, -142 }, cor = RGB(70, 90, 160) },
	{ id = "mercador", nome = "Mercador Bram", papel = "Loja de equipamentos", pos = { -126, -170 }, cor = RGB(140, 90, 50) },
	{ id = "quadro", nome = "Quadro dos Esquadrões", papel = "Entrar em um esquadrão", pos = { -66, -170 }, cor = RGB(110, 80, 50) },
	{ id = "mestre", nome = "Mestre Orvin", papel = "Pontos de atributo e treino", pos = { -72, -142 }, cor = RGB(90, 50, 120) },
}
C.OBELISCOS = {
	{ id = "vila", nome = "Praça dos Cavaleiros", pos = { -96, -192 } },
	{ id = "ponte", nome = "Margem do Rio", pos = { 124, 4 } },
	{ id = "colina", nome = "Aldeia da Colina", pos = { 235, -211 } },
	{ id = "leste", nome = "Planície Leste", pos = { 245, 245 } },
	{ id = "clareira", nome = "Clareira Antiga", pos = { -191, 231 } },
}
C.ALTAR_NEGRO = { -351, 337 }
C.TEMPLO = { -96, -160 } -- the Temple of the Grimoire, centre of the plaza: new knights receive their grimoire here

-- the illustrated map of the visual pack (434 x 304 px): world points pinned to the places drawn on it;
-- everything in between follows the nearest pins (inverse-distance weighting)
C.MAPA_IMAGEM = { w = 434, h = 304, pontos = {
	{ 92, 20, 366, 156 }, -- Margem do Rio
	{ 235, -175, 403, 34 }, -- Montanhas (Aldeia da Colina)
	{ 213, 237, 371, 229 }, -- Planície Leste
	{ -191, 231, 148, 232 }, -- Clareira Antiga
	{ -110, -20, 233, 94 }, -- Vila de Aurélia
	{ -96, -160, 228, 58 }, -- Praça dos Cavaleiros
	{ -280, -250, 80, 40 }, -- Floresta Proibida
	{ -324, -288, 40, 28 }, -- arena do Golem
	{ -40, 314, 255, 285 }, -- sul
	{ -343, 329, 30, 288 }, -- altar negro
} }
-- world (x, z) -> (0..1, 0..1) on the map picture
function C.noMapa(x, z)
	local M = C.MAPA_IMAGEM
	local function base(px, pz) return 0.05 + 0.9 * (px + 372) / 748, 0.05 + 0.9 * (pz + 372) / 748 end
	local bu, bv = base(x, z)
	local su, sv, sw = 0, 0, 0
	for _, p in ipairs(M.pontos) do
		local d2 = (x - p[1]) ^ 2 + (z - p[2]) ^ 2
		local pu, pv = base(p[1], p[2])
		local du, dv = p[3] / M.w - pu, p[4] / M.h - pv
		if d2 < 1 then return p[3] / M.w, p[4] / M.h end
		local w = 1 / d2
		su, sv, sw = su + du * w, sv + dv * w, sw + w
	end
	return math.clamp(bu + su / sw, 0.02, 0.98), math.clamp(bv + sv / sw, 0.02, 0.98)
end

-- ------------------------------------------------------------------ enemies
-- dano/vida grow per level above the first of the type (INIMIGO_DANO_NIVEL / INIMIGO_VIDA_NIVEL)
C.INIMIGOS = {
	lobo = { nome = "Lobo da Névoa", nivel = { 1, 3 }, vida = 70, dano = 7, vel = 18, alcance = 6, aggro = 55, cd = 1.6, preparo = 0.45, xp = 20, moedas = 5, forma = "lobo", cor = RGB(110, 115, 130), olhos = RGB(120, 220, 255) },
	javali = { nome = "Javali de Pedra", nivel = { 3, 5 }, vida = 140, dano = 12, vel = 16, alcance = 7, aggro = 45, cd = 2.2, preparo = 0.7, investida = 30, xp = 40, moedas = 9, forma = "javali", cor = RGB(120, 100, 80), olhos = RGB(255, 140, 60) },
	bandido = { nome = "Mago Bandido", nivel = { 5, 8 }, vida = 150, dano = 14, vel = 14, alcance = 55, aggro = 70, cd = 2.4, preparo = 0.7, distancia = true, magico = true, xp = 65, moedas = 15, forma = "humano", cor = RGB(90, 50, 120), olhos = RGB(220, 120, 255) },
	cavaleiro = { nome = "Cavaleiro Corrompido", nivel = { 7, 11 }, vida = 300, dano = 20, vel = 15, alcance = 8, aggro = 60, cd = 2.0, preparo = 0.6, xp = 110, moedas = 25, forma = "humano", armadura = true, cor = RGB(50, 50, 60), olhos = RGB(255, 60, 60) },
	golem = { nome = "Golem Ancestral", nivel = { 10, 10 }, vida = 12000, dano = 35, vel = 12, alcance = 20, aggro = 90, cd = 3.0, preparo = 1.1, chefe = true, magico = true, xp = 1500, moedas = 500, forma = "golem", cor = RGB(95, 100, 90), olhos = RGB(120, 255, 170), renascer = 120 },
}
C.ZONAS = {
	{ tipo = "lobo", centro = { -198, -66 }, raio = 40, qtd = 6 }, -- an open field south-west of the plaza
	{ tipo = "lobo", centro = { -60, 210 }, raio = 50, qtd = 4 },
	{ tipo = "javali", centro = { -300, 110 }, raio = 50, qtd = 5 },
	{ tipo = "bandido", centro = { 200, 250 }, raio = 70, qtd = 6 },
	{ tipo = "cavaleiro", centro = { 270, -10 }, raio = 55, qtd = 5 },
	{ tipo = "golem", centro = { -324, -288 }, raio = 1, qtd = 1 }, -- an open arena in the north-west corner
}
C.INIMIGO_RENASCER = 20
C.INIMIGO_VIDA_NIVEL = 0.2 -- life per level above the type's first
C.INIMIGO_DANO_NIVEL = 0.12
C.CHEFE_CONTROLE = 0.4 -- bosses take 40% of stun/freeze/slow durations
C.CHEFE_IMUNE = 4 -- and cannot be stunned again for 4 s after one ends
C.INIMIGO_LONGE = 130 -- leash: past this from home it walks back

-- ------------------------------------------------------------------ items
-- bonus keys: forca (melee), poder (spells), vit (life), espirito (mana), vel (speed)
C.ITENS = {
	espada_treino = { nome = "Espada de Treino", slot = "arma", raridade = "Comum", bonus = { forca = 2 }, preco = 50 },
	lamina_cavaleiro = { nome = "Lâmina do Cavaleiro", slot = "arma", raridade = "Incomum", bonus = { forca = 5 }, preco = 300 },
	sabre_runico = { nome = "Sabre Rúnico", slot = "arma", raridade = "Raro", bonus = { forca = 9, poder = 3 } },
	espada_aurora = { nome = "Espada da Aurora", slot = "arma", raridade = "Épico", bonus = { forca = 14, poder = 6 } },
	lamina_real = { nome = "Lâmina Real de Aurélia", slot = "arma", raridade = "Lendário", bonus = { forca = 20, poder = 10 } },
	fio_vazio = { nome = "Fio do Vazio", slot = "arma", raridade = "Mítico", bonus = { forca = 30, poder = 15 } },
	gibao = { nome = "Gibão de Couro", slot = "armadura", raridade = "Comum", bonus = { vit = 3 }, preco = 60 },
	cota_malha = { nome = "Cota de Malha", slot = "armadura", raridade = "Incomum", bonus = { vit = 6 }, preco = 350 },
	armadura_runica = { nome = "Armadura Rúnica", slot = "armadura", raridade = "Raro", bonus = { vit = 10, espirito = 2 } },
	placas_guardiao = { nome = "Placas do Guardião", slot = "armadura", raridade = "Épico", bonus = { vit = 15, espirito = 4 } },
	egide_dourada = { nome = "Égide Dourada", slot = "armadura", raridade = "Lendário", bonus = { vit = 22, espirito = 6 } },
	capa_viajante = { nome = "Capa de Viajante", slot = "capa", raridade = "Comum", bonus = { espirito = 2 }, preco = 80 },
	manto_mago = { nome = "Manto do Mago", slot = "capa", raridade = "Raro", bonus = { espirito = 6, poder = 3 } },
	capa_estelar = { nome = "Capa Estelar", slot = "capa", raridade = "Épico", bonus = { espirito = 9, poder = 5 } },
	botas_couro = { nome = "Botas de Couro", slot = "botas", raridade = "Comum", bonus = { vel = 1 }, preco = 60 },
	botas_vento = { nome = "Botas do Vento", slot = "botas", raridade = "Raro", bonus = { vel = 3 } },
	botas_aladas = { nome = "Botas Aladas", slot = "botas", raridade = "Lendário", bonus = { vel = 5, espirito = 4 } },
	anel_cobre = { nome = "Anel de Cobre", slot = "acessorio", raridade = "Comum", bonus = { poder = 2 }, preco = 80 },
	amuleto_mana = { nome = "Amuleto de Mana", slot = "acessorio", raridade = "Incomum", bonus = { espirito = 4 }, preco = 400 },
	brinco_runico = { nome = "Brinco Rúnico", slot = "acessorio", raridade = "Raro", bonus = { poder = 6 } },
	coroa_cristal = { nome = "Coroa de Cristal", slot = "acessorio", raridade = "Épico", bonus = { poder = 10, espirito = 5 } },
	olho_dragao = { nome = "Olho do Dragão", slot = "acessorio", raridade = "Mítico", bonus = { poder = 18, espirito = 10 } },
}
C.SLOTS = { "arma", "armadura", "capa", "botas", "acessorio" }
C.SLOT_TITULO = { arma = "Arma", armadura = "Armadura", capa = "Capa", botas = "Botas", acessorio = "Acessório" }
C.LOJA = { "espada_treino", "gibao", "botas_couro", "capa_viajante", "anel_cobre", "lamina_cavaleiro", "cota_malha", "amuleto_mana" }
C.INVENTARIO_MAX = 40
C.INVENTARIO_MAX_PASSE = 80 -- with the "Mochila Grande" pass

-- ------------------------------------------------------------------ Robux shop (ids in RobuxIds)
C.ROBUX = {
	passes = {
		vip = { nome = "VIP Cavaleiro", icone = "👑", preco = 199, desc = "+25% de XP e moedas, nome dourado e capa dourada.", xp = 0.25, moedas = 0.25 },
		moedas2x = { nome = "Moedas em Dobro", icone = "💰", preco = 149, desc = "O dobro de moedas dos inimigos e das missões.", moedas = 1 },
		mochila = { nome = "Mochila Grande", icone = "🎒", preco = 79, desc = "Inventário de 40 para 80 espaços." },
		asas = { nome = "Asas Mágicas", icone = "🕊", preco = 99, desc = "Voo mágico desde o nível 1." },
	},
	produtos = {
		saco = { nome = "Saco de Moedas", icone = "💰", preco = 25, desc = "500 moedas.", moedas = 500 },
		bau = { nome = "Baú de Moedas", icone = "💰", preco = 99, desc = "3000 moedas.", moedas = 3000 },
		pocaoxp = { nome = "Poção de Experiência", icone = "⭐", preco = 49, desc = "XP em dobro por 30 minutos.", minutos = 30 },
	},
	ordem = { "vip", "moedas2x", "mochila", "asas", "saco", "bau", "pocaoxp" },
}
C.VENDA = { Comum = 10, Incomum = 40, Raro = 120, ["Épico"] = 300, ["Lendário"] = 800, ["Mítico"] = 2000 }
-- drop chance per kill and which items each enemy can drop
C.DROPS = {
	lobo = { chance = 0.12, itens = { "espada_treino", "gibao", "botas_couro", "anel_cobre", "capa_viajante" } },
	javali = { chance = 0.15, itens = { "lamina_cavaleiro", "cota_malha", "amuleto_mana", "botas_couro" } },
	bandido = { chance = 0.18, itens = { "manto_mago", "brinco_runico", "sabre_runico", "amuleto_mana" } },
	cavaleiro = { chance = 0.2, itens = { "sabre_runico", "armadura_runica", "botas_vento", "brinco_runico", "espada_aurora" } },
	golem = { chance = 0.5, itens = { "espada_aurora", "placas_guardiao", "capa_estelar", "coroa_cristal", "lamina_real", "egide_dourada", "botas_aladas" } }, -- the mythic items come with the dungeons
}

-- ------------------------------------------------------------------ story missions (in order)
-- tipo: magias (cast N spells), matar (alvo = enemy type or "qualquer"), obeliscos (activate N), coletar (the black grimoire)
C.MISSOES = {
	{ id = "treino", capitulo = "Cap. 1 — O Despertar do Grimório", nome = "Primeiras Magias", tipo = "magias", qtd = 8, xp = 80, moedas = 40, meritos = 20,
		fala = "Então o grimório escolheu você! Mostre-me do que é capaz: lance 8 magias." },
	{ id = "lobos", capitulo = "Cap. 1 — O Despertar do Grimório", nome = "Lobos na Estrada", tipo = "matar", alvo = "lobo", qtd = 5, xp = 150, moedas = 60, meritos = 40,
		fala = "Lobos da Névoa atacam os viajantes a sudoeste da praça. Derrote 5 deles." },
	{ id = "obeliscos", capitulo = "Cap. 1 — O Despertar do Grimório", nome = "Os Obeliscos Antigos", tipo = "obeliscos", qtd = 3, xp = 300, moedas = 80, meritos = 50,
		fala = "Obeliscos de pedra guardam caminhos mágicos. Desperte 3 deles e poderá viajar entre eles." },
	{ id = "javalis", capitulo = "Cap. 1 — O Despertar do Grimório", nome = "Pele de Pedra", tipo = "matar", alvo = "javali", qtd = 5, xp = 400, moedas = 100, meritos = 60,
		fala = "Os Javalis de Pedra das colinas do sudoeste estão furiosos. Acalme 5 deles." },
	{ id = "bandidos", capitulo = "Cap. 2 — Sombras na Fronteira", nome = "Magos Sem Lei", tipo = "matar", alvo = "bandido", qtd = 6, xp = 700, moedas = 160, meritos = 90,
		fala = "Magos bandidos roubam grimórios na planície do leste, além do rio. Detenha 6." },
	{ id = "cavaleiros", capitulo = "Cap. 2 — Sombras na Fronteira", nome = "Armaduras Vazias", tipo = "matar", alvo = "cavaleiro", qtd = 5, xp = 1000, moedas = 240, meritos = 120, nivel = 7,
		fala = "Cavaleiros corrompidos marcham perto da aldeia da colina. Derrote 5." },
	{ id = "golem", capitulo = "Cap. 2 — Sombras na Fronteira", nome = "O Golem Ancestral", tipo = "matar", alvo = "golem", qtd = 1, xp = 1500, moedas = 700, meritos = 300, nivel = 9,
		fala = "Algo despertou no extremo noroeste do reino, numa clareira de pedra. Reúna aliados e derrote o Golem Ancestral." },
	{ id = "grimorio_negro", capitulo = "Cap. 3 — O Grimório Sem Cor", nome = "O Grimório Sem Cor", tipo = "coletar", qtd = 1, xp = 800, moedas = 300, meritos = 200, nivel = 11, antimagia = true,
		fala = "No canto sudoeste do reino há um altar com um grimório negro, sem cor e sem mana. Dizem que ele só aceita quem não teme o vazio..." },
}
C.CACADA = { nome = "Caçada do Reino", tipo = "matar", alvo = "qualquer", qtd = 8, xp = 300, moedas = 120, meritos = 60,
	fala = "Sempre há trabalho para um cavaleiro: derrote 8 inimigos em qualquer região." }

-- ------------------------------------------------------------------ world
C.DIA_MINUTOS = 20
-- the hour (0-24) after `segundos` of game time: days 6h-19h at normal speed, nights twice as fast;
-- the first players see the morning (8h)
function C.hora(segundos)
	local DIA = C.DIA_MINUTOS * 60
	local dia, noite = 13 / 24 * DIA, 11 / 24 * DIA / 2
	local s = (segundos + (8 - 6) / 24 * DIA) % (dia + noite)
	if s < dia then return 6 + 13 * s / dia end
	return (19 + 11 * (s - dia) / noite) % 24
end
C.CLIMA = { { id = "limpo", peso = 5 }, { id = "nublado", peso = 2 }, { id = "chuva", peso = 2 }, { id = "neblina", peso = 1 }, { id = "tempestade", peso = 1 } }
C.CLIMA_DURACAO = { 240, 480 }
C.SALVAR_INTERVALO = 120

return C

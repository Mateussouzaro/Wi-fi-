-- Wild Waters: TODOS os valores de jogo ajustáveis (data-driven). Story: WILD-FATIA (fatia vertical: rio, doca, barco).
-- Unidades: studs, segundos, studs/s. 1 stud ≈ 0,28 m. Nenhum módulo deve ter números de jogo fora daqui.
local Config = {}

--- Água do rio (Terrain). NIVEL é múltiplo de 4 (grade de voxels): a superfície fica exatamente na borda do voxel.
Config.AGUA = {
	NIVEL = 0, -- superfície do rio principal
	NIVEL_ALTO = 16, -- poço acima da cachoeira
	COR = Color3.fromRGB(20, 72, 60), -- verde-esmeralda profundo (WILD-REGIAO1-FIX; provisório)
	TRANSPARENCIA = 0.62, -- mostra o leito claro na beira; o fundo escuro (lama) dá o tom das partes fundas
	REFLEXO = 0.3, -- reflete céu e montanhas sem virar espelho branco (era 0.55)
	ONDA_TAMANHO = 0.3, -- Terrain.WaterWaveSize (0..1 stud)
	ONDA_VELOCIDADE = 9, -- Terrain.WaterWaveSpeed (ciclos por minuto)
}

--- Ondas procedurais usadas na flutuação: mesma amplitude e frequência que as ondas visuais do Terrain
--- (amplitude total = ONDA_TAMANHO / 2; frequência = ONDA_VELOCIDADE / 60 Hz). Três componentes somadas.
Config.ONDAS = {
	COMPONENTES = {
		{ peso = 0.55, comprimento = 18, direcao = 0.3 },
		{ peso = 0.3, comprimento = 11, direcao = 1.9 },
		{ peso = 0.15, comprimento = 6.5, direcao = -1.1 },
	},
}

--- Região 1, "Rio Esmeralda": primeiro trecho jogável (600 x 400) e moldura de montanhas em volta.
Config.MUNDO = {
	SEMENTE = 7417,
	JOGAVEL = { X = 300, Z = 200 }, -- meia-largura da área jogável
	MOLDURA = { X = 420, Z = 340, X1 = 1050 }, -- meia-largura do terreno (X1 = borda leste: WILD-REGIAO2, o lago vai até lá)
	VOXEL = 4,
	FUNDO_Y = -28, -- nada de terreno abaixo disto
	BLOCO = 16, -- colunas por bloco de WriteVoxels (16 x 16 colunas = 64 x 64 studs)
	RIO = {
		-- centro do rio: z = Σ a·sin(x/p + f)
		CURVAS = { { a = 58, p = 95, f = 0.6 }, { a = 22, p = 41, f = 1.7 } },
		LARGURA = 48, LARGURA_VAR = 12, LARGURA_P = 70,
		PROF = 11, PROF_VAR = 5, PROF_P = 57, -- profundidade máxima (poços fundos e corredeiras rasas)
		RASO = 1.6, -- profundidade na borda da água
		DESLOCAR_FUNDO = 0.35, -- o ponto mais fundo vai para a margem de fora da curva
	},
	MARGEM = { ALTURA = 3, LARGURA_LAMA = 22, LARGURA_ROCHA = 7, CURVA_ROCHA = 0.004 },
	MORROS = { ALTURA = 26, ESCALA = 150, INICIO = 30 },
	MONTANHAS = { ALTURA = 135, Z0 = 165, Z1 = 330, X0 = 330, X1 = 420, ESCALA = 90 },
	CACHOEIRA = { X = -252, LARGURA_X = 10, FIM_POCO_ALTO = -300, PAREDE = 30 }, -- degrau de NIVEL_ALTO para NIVEL
	LIMITE_BARCO = { X0 = -236, X1 = 1000 }, -- paredes invisíveis (X1: além da margem leste do lago, WILD-REGIAO2)
	PONTOS_AGUA = { -200, -120, -40, 60, 140, 220, 280 }, -- x dos pontos do smoke (centro do rio deve ter água)
}

--- Vegetação (Parts ancoradas; posições determinísticas pela SEMENTE).
Config.VEGETACAO = {
	ARVORES = 150, PINHEIROS_FRACAO = 0.45, ARBUSTOS = 110, JUNCOS = 90, PEDRAS = 70, NINFEIAS = 26,
	DIST_MIN_ARVORE = 9, MAX_DECLIVE = 0.55, LIVRE_DOCA = 34,
}

--- Doca: na margem norte (+Z) em DOCA.X; o deck entra na água até a cabeça em T.
Config.DOCA = {
	X = 120, LARGURA = 7, TERRA = 12, AGUA = 24, ALTURA = 2.2, TABUA = 0.9, VAO = 0.12,
	CABECA = { LARGURA = 18, FUNDO = 8 },
	POSTE_PASSO = 5, POSTE_FUNDO = -7,
	TERRA_SPAWN = 6, -- comprimento do SpawnLocation (o começo do deck em terra)
	VAGAS = 4, VAGA_PASSO = 7, VAGA_AFASTAR = 3.6, VAGA_Z = 16, -- vagas ao lado do deck (jusante), proa para o rio
	-- WILD-BARCOS: barco maior que o jon14 entra na vaga pela borda esquerda e pela popa (a popa fica onde a do jon14
	-- fica); a vaga serve se a pegada (FOLGA em volta) não bate no píer/cabeça em T nem em outro barco e o fundo tem
	-- FUNDO_LIVRE de água embaixo; senão desliza para o rio de 1 em 1 stud até DESLIZAR_MAX.
	VAGA_FOLGA = 0.6, VAGA_FUNDO_LIVRE = 0.3, VAGA_DESLIZAR_MAX = 14,
}

--- Barco inicial (jon14) e física. Pontos de amostragem no fundo do casco (local; frente = -Z).
Config.BARCO = {
	NOME = "jon14",
	CASCO = Vector3.new(5.2, 1.4, 14), -- caixa de colisão (o fundo fica em y local 0)
	DENSIDADE = 0.32,
	ASSENTO = Vector3.new(-1.2, 1.72, 6.3), -- topo do banco de trás (piloto na cana do leme)
	PASSAGEIRO = Vector3.new(0, 1.72, -3.5), -- topo do banco da frente (Seat do passageiro, WILD-EXPERIENCIA)
	PIVO_MOTOR = Vector3.new(0, 1.75, 7.36),
	HUB_HELICE = Vector3.new(0, -0.44, 8.18),
	PONTOS = {
		Vector3.new(-2.0, 0, -5.5), Vector3.new(2.0, 0, -5.5),
		Vector3.new(-2.4, 0, 0), Vector3.new(2.4, 0, 0),
		Vector3.new(-2.4, 0, 6.2), Vector3.new(2.4, 0, 6.2),
	},
	CALADO = 0.5, -- profundidade do fundo no equilíbrio
	SUBMERSO_MAX = 2.0, -- acima disto o empuxo de um ponto para de crescer
	AMORTECIMENTO = 0.75, -- razão de amortecimento vertical (1 = crítico)
	VMAX = 36, -- velocidade máxima à frente (≈ 36 km/h)
	VMAX_RE = 9,
	ACEL = 14, -- aceleração do motor com acelerador 1 (studs/s²)
	ARRASTO_LIN = 0.12, -- 1/s; o quadrático sai de ACEL = LIN·VMAX + QUAD·VMAX²
	ARRASTO_LATERAL = 2.6, -- quilha: mata a derrapagem lateral (1/s)
	GIRO_MAX = 0.9, -- rad/s
	GIRO_V = 14, -- abaixo desta velocidade o giro cai
	GIRO_MIN = 0.25,
	ONDA_GANHO = 1.0, -- quanto a inclinação da água vira pitch/roll
	PROA_SOBE = 0.07, -- rad de proa levantada na velocidade máxima
	INCLINAR_CURVA = 0.09, -- rad de inclinação para dentro da curva
	INCLINACAO_MAX = 0.3, -- rad (nunca vira)
	ALINHAR = { TORQUE = 4e6, RESPOSTA = 18 },
	RESSINCRONIZAR = 0.6, -- rad: se o rumo real desviar mais que isso (colisão), o alvo volta ao real
	VELOCIDADE_SUSPEITA = 1.6, -- x VMAX: o servidor toma a física de volta
	MOTOR_ANGULO = 0.6, -- rad que o motor de popa gira com o leme
	HELICE_RPS = 28, -- voltas por segundo com acelerador 1
	SOM = { VOLUME = 0.55, PITCH_MIN = 0.75, PITCH_MAX = 1.6 },
	RASTRO = { ESPUMA = 38, ONDULACAO = 7, BORRIFO = 45, BORRIFO_INICIO = 0.55 }, -- partículas/s na VMAX
}

--- Spawner (um barco por jogador).
Config.SPAWNER = { MAX_SERVIDOR = 16, ESPERA = 4, SENTAR = false, DIST_PROMPT = 12 } -- SENTAR: WILD-EXPERIENCIA usa o prompt Embarcar; WILD-BARCOS: DIST_PROMPT x comprimento/14 nos barcos maiores

--- Câmera de perseguição do barco (cliente).
Config.CAMERA = { ATRAS = 24, ALTURA = 8, OLHAR_FRENTE = 10, SUAVE = 5, FOV = 70, FOV_VEL = 10 }

-- =====================================================================================================================
-- WILD-PESCA (Story: WILD-PESCA): loop de pesca, espécies, raridades, venda, progresso, cardumes, vara.
-- Fonte: design/peixes-venda-raridade.md (classes, cores, chances, multiplicadores, fórmula do preço). Os números de
-- peso/comprimento/briga são o primeiro passe de balanceamento (ajustar no playtest).
-- =====================================================================================================================

--- Raridades (design/peixes-venda-raridade.md). chance em %; mult = multiplicador do preço; xp = multiplicador de XP.
Config.RARIDADES = {
	{ id = "comum", nome = "Comum", cor = Color3.fromRGB(178, 184, 190), chance = 55, mult = 1, xp = 1 },
	{ id = "incomum", nome = "Incomum", cor = Color3.fromRGB(92, 204, 108), chance = 25, mult = 1.5, xp = 1.5 },
	{ id = "raro", nome = "Raro", cor = Color3.fromRGB(70, 152, 245), chance = 12, mult = 3, xp = 2.5 },
	{ id = "epico", nome = "Épico", cor = Color3.fromRGB(172, 92, 235), chance = 5, mult = 8, xp = 5 },
	{ id = "lendario", nome = "Lendário", cor = Color3.fromRGB(245, 192, 58), chance = 2.5, mult = 25, xp = 12 },
	{ id = "mitico", nome = "Mítico", cor = Color3.fromRGB(232, 62, 62), chance = 0.45, mult = 80, xp = 30 },
	{ id = "secreto", nome = "Secreto", cor = Color3.fromRGB(255, 255, 255), chance = 0.05, mult = 300, xp = 80, arcoIris = true },
}

--- Regiões de pesca. A rolagem de raridade só considera as classes que têm espécie na região (chances renormalizadas).
--- WILD-REGIAO2: cada região tem zonas retangulares em x E z (x0, x1, z0, z1); sem zona = fora do mapa.
--- misty_lake (id mantido: espécies e saves) aparece como "Lago da Névoa"; começa no meio do estreito.
Config.REGIOES = {
	rio_esmeralda = { nome = "Rio Esmeralda", zonas = { { x0 = -460, x1 = 330, z0 = -400, z1 = 400 } } },
	misty_lake = { nome = "Lago da Névoa", zonas = { { x0 = 330, x1 = 1100, z0 = -400, z1 = 400 } } },
	wild_forest = { nome = "Wild Forest", zonas = {} }, -- ainda não existe no mapa
	deep_waters = { nome = "Deep Waters", zonas = {} }, -- ainda não existe no mapa
}
Config.REGIAO_PADRAO = "rio_esmeralda"

-- WILD-PEIXES (Story: WILD-PEIXES): cada espécie tem a SUA malha (Ids.modelos.peixe_<chave>, Approved). Faixas reais de
-- peso (kg) e comprimento (cm), classe de raridade e nado vêm de assets/exportado/<chave>_info.json via
-- Shared/PeixesDados (gerado pelo build.py): os designers ajustam lá (ou aqui, em cima do dado). Fonte das classes:
-- design/peixes-venda-raridade.md (Mítico = 1 por região, Secreto = noite/chuva).
local PeixesDados = require(script.Parent.PeixesDados)
local CLASSE = { ["Comum"] = 1, ["Incomum"] = 2, ["Raro"] = 3, ["Épico"] = 4, ["Lendário"] = 5, ["Mítico"] = 6, ["Secreto"] = 7 }

--- Espécie a partir do info da malha. regioes = { [regiao] = peso da espécie ali } (1 = nativa; < 1 = visitante,
--- chance menor; "*" = todas as regiões). condicao = "noite_ou_chuva" (só sai à noite ou na chuva, Config.PESCA.NOITE /
--- CHUVA_MIN). base = preço (moedas) no peso médio. briga: forca (puxão), folego (s na zona verde),
--- corrida = { chance por s, forca extra, duracao s, linha studs/s }. visual: modelo (Ids.modelos), brilho (cor do
--- emissivo: SurfaceAppearance se a textura veio no upload; senão PointLight + núcleo Neon), transparencia do corpo,
--- corReserva (só o peixe de Parts quando o LoadAsset falha), compartilha (outra espécie com a mesma malha).
local function especie(id, modelo, t)
	local d = PeixesDados[modelo]
	assert(d, "PeixesDados sem " .. modelo .. " (rode python3 build.py)")
	t.id = id
	t.nome = t.nome or d.nome
	t.raridade = t.raridade or CLASSE[d.raridade]
	t.peso = t.peso or { d.peso[1], d.peso[2] }
	t.comp = t.comp or { d.comprimento[1], d.comprimento[2] }
	t.visual = t.visual or {}
	t.visual.modelo = modelo
	return t
end

Config.ESPECIES = {
	especie("carpa", "peixe_carpa", { nome = "Carpa", regioes = { rio_esmeralda = 1 }, base = 55,
		briga = { forca = 0.5, folego = 7, corrida = { chance = 0.12, forca = 0.35, duracao = 1.4, linha = 3 } },
		visual = { corReserva = Color3.fromRGB(150, 120, 70) } }),
	especie("bagre", "peixe_bagre", { nome = "Bagre", regioes = { rio_esmeralda = 1, deep_waters = 1 }, base = 50,
		briga = { forca = 0.45, folego = 6, corrida = { chance = 0.1, forca = 0.3, duracao = 1.2, linha = 2.5 } },
		visual = { corReserva = Color3.fromRGB(120, 112, 96) } }),
	-- truta e lúcio são de Misty Lake / Wild Forest; até essas regiões existirem o rio também tem (peso 0,3: raros)
	especie("truta", "peixe_truta", { nome = "Truta arco-íris", regioes = { misty_lake = 1, rio_esmeralda = 0.3 }, base = 48,
		briga = { forca = 0.5, folego = 7, corrida = { chance = 0.22, forca = 0.38, duracao = 1.0, linha = 4 } },
		visual = { corReserva = Color3.fromRGB(196, 170, 150) } }),
	especie("black_bass", "peixe_black_bass", { nome = "Black bass", regioes = { rio_esmeralda = 1 }, base = 52,
		briga = { forca = 0.55, folego = 7.5, corrida = { chance = 0.2, forca = 0.4, duracao = 1.1, linha = 3.5 } },
		visual = { corReserva = Color3.fromRGB(110, 150, 90) } }),
	especie("salmao", "peixe_salmao", { nome = "Salmão", regioes = { misty_lake = 1 }, base = 55,
		briga = { forca = 0.6, folego = 9, corrida = { chance = 0.25, forca = 0.45, duracao = 1.5, linha = 5 } },
		visual = { corReserva = Color3.fromRGB(230, 150, 130) } }),
	especie("lucio", "peixe_lucio", { nome = "Lúcio", regioes = { wild_forest = 1, rio_esmeralda = 0.3 }, base = 56,
		briga = { forca = 0.62, folego = 8.5, corrida = { chance = 0.28, forca = 0.5, duracao = 0.9, linha = 5 } },
		visual = { corReserva = Color3.fromRGB(140, 160, 100) } }),
	-- Esturjão comum (Épico, Deep Waters): ainda sem malha própria; usa a malha do Esturjão Ancestral (mesma família,
	-- sem tingir) com as faixas antigas. Fica na lista porque há saves com esturjões (Esquema recusa espécie desconhecida).
	especie("esturjao", "peixe_esturjao_ancestral", { nome = "Esturjão", raridade = 4, regioes = { deep_waters = 1 },
		peso = { 8, 120 }, comp = { 100, 270 }, base = 30,
		briga = { forca = 0.68, folego = 12, corrida = { chance = 0.2, forca = 0.5, duracao = 2.0, linha = 4 } },
		visual = { compartilha = "esturjao_ancestral", corReserva = Color3.fromRGB(110, 110, 120) } }),
	especie("koi_dourada", "peixe_koi_dourada", { nome = "Carpa koi dourada", regioes = { rio_esmeralda = 1 }, base = 20,
		briga = { forca = 0.62, folego = 10, corrida = { chance = 0.25, forca = 0.5, duracao = 1.5, linha = 4.5 } },
		visual = { corReserva = Color3.fromRGB(255, 196, 60) } }),
	-- Míticos: um por região, PRESOS à região (não saem no rio)
	especie("truta_espectral", "peixe_truta_espectral", { regioes = { misty_lake = 1 }, base = 12,
		briga = { forca = 0.66, folego = 10, corrida = { chance = 0.3, forca = 0.5, duracao = 1.2, linha = 5.5 } },
		visual = { brilho = Color3.fromRGB(150, 230, 255), transparencia = 0.2, corReserva = Color3.fromRGB(170, 220, 240) } }),
	especie("lucio_musgoso", "peixe_lucio_musgoso", { regioes = { wild_forest = 1 }, base = 12,
		briga = { forca = 0.7, folego = 11, corrida = { chance = 0.3, forca = 0.55, duracao = 1.0, linha = 5.5 } },
		visual = { corReserva = Color3.fromRGB(80, 120, 60) } }),
	especie("esturjao_ancestral", "peixe_esturjao_ancestral", { regioes = { deep_waters = 1 }, base = 14,
		briga = { forca = 0.72, folego = 14, corrida = { chance = 0.18, forca = 0.55, duracao = 2.2, linha = 4.5 } },
		visual = { corReserva = Color3.fromRGB(90, 86, 80) } }),
	-- Secreto: em qualquer região, só à noite ou na chuva
	especie("peixe_aurora", "peixe_peixe_aurora", { regioes = { ["*"] = 1 }, condicao = "noite_ou_chuva", base = 6,
		briga = { forca = 0.6, folego = 9, corrida = { chance = 0.3, forca = 0.45, duracao = 1.1, linha = 5 } },
		visual = { brilho = Color3.fromRGB(120, 255, 200), corReserva = Color3.fromRGB(120, 255, 200) } }),
}

--- Visual dos peixes (cliente). STUD_M = metros por stud (peixe de comp cm = comp / 100 / STUD_M studs).
--- VITRINE: câmera do cartão a DIST x comprimento do peixe (FOV 30), um pouco acima (ALTURA x comprimento).
--- BRILHO: PointLight dos emissivos (alcance x comprimento) e núcleo Neon (fração das dimensões; só com transparência).
Config.PEIXES = {
	STUD_M = 0.28,
	VITRINE = { DIST = 1.75, ALTURA = 0.12, FOV = 30 },
	BRILHO = { FORCA = 1.6, ALCANCE = 3.5, LUZ = 1.4, NUCLEO = 0.5, NUCLEO_TRANSP = 0.35, EMISSIVO = 2.5 },
	ANUNCIO_MIN = 5, -- Lendário+: anúncio no servidor (chat + faixa)
	VFX_MIN = 6, -- Mítico+: explosão de partículas no pescador (todos veem) e contorno do cartão
	VFX = { PARTICULAS = 70, DURACAO = 4, LUZ = 3, ALCANCE = 16 },
}

--- Loop de pesca (servidor autoritativo; tempos em s, distâncias em studs).
Config.PESCA = {
	-- lance
	CARGA_T = 1.1, -- s para a força ir de 0 a 1 (depois volta: vai e vem enquanto segura)
	FORCA_MIN = 0.12, -- soltar antes disto = lance fraco mínimo
	DIST_MIN = 6, DIST_MAX = 36, -- alcance do lance (força 0 -> 1), na horizontal a partir do personagem
	ALTURA_PONTA = 6, -- altura da ponta da vara acima do HumanoidRootPart no lance (arco)
	ARCO_ALTURA = 0.35, -- altura do arco = ARCO_ALTURA * distância
	VOO_T = { 0.55, 1.25 }, -- tempo de voo da boia (dist mín -> máx)
	PROF_MIN = 0.4, -- profundidade mínima de água no ponto (senão "raso")
	-- espera e mordidas
	ESPERA = { 4, 11 }, -- s até a fisgada (uniforme)
	MORDIDAS = { 1, 3 }, -- mordiscadas antes da fisgada
	SOMBRA_ANTES = 2.2, -- s antes da 1ª mordiscada em que a sombra do peixe aparece
	JANELA = 1.25, -- s para tocar PUXAR depois da fisgada
	PERDEU_ISCA_ESPERA = { 3, 7 }, -- perdeu a janela: o peixe solta a isca e outro vem depois disto
	-- briga (Pesca.passoBriga). Tensão 0..1; zona verde VERDE; >= 1 arrebenta; abaixo de VERDE[1] por FOLGA_T s: escapa.
	VERDE = { 0.3, 0.78 },
	FOLGA_T = 2.6,
	RESPOSTA = 2.4, -- 1/s: velocidade com que a tensão vai ao alvo
	ALVO_SEGURA = 0.42, -- tensão-alvo segurando (+ puxão do peixe)
	ALVO_SOLTO = 0.05, -- tensão-alvo solto (+ puxão do peixe * SOLTO_PUXAO)
	SOLTO_PUXAO = 0.35,
	PUXAO_PESO = 0.35, -- puxão cresce com (peso/peso médio)^PUXAO_PESO
	RECOLHER = 3.4, -- studs/s de linha recolhida segurando (cai com o fôlego do peixe)
	SOLTA_LINHA = 1.1, -- studs/s que o peixe leva solto
	CANSA_VERDE = 1.0, -- fôlego gasto por s na zona verde (/ folego da espécie)
	CANSA_FORA = 0.35,
	POUSO = 2.5, -- distância (studs) em que o peixe é tirado da água
	LINHA_MAX = 70, -- distância máxima: passou disto, a linha acaba e o peixe escapa
	ENVIO_HZ = 10, -- estados da briga por s para o dono
	SEGURA_T = 3.2, -- s da pose segurando o peixe depois de pegar
	LIMITE_REQ = 0.15, -- s mínimos entre pedidos do mesmo jogador
	XP_BASE = 10, -- XP por peixe = XP_BASE * raridade.xp * (peso/médio)^0.5
	-- WILD-PEIXES: condição "noite_ou_chuva" (Peixe Aurora). Noite = Lighting.ClockTime >= NOITE[1] ou < NOITE[2];
	-- chuva = Ambiente.chuva(tempo do servidor) >= CHUVA_MIN.
	NOITE = { 18.5, 5.5 },
	CHUVA_MIN = 0.3,
}

--- Ciclo dia/noite (Story: WILD-TEMPO-ECONOMIA). O SERVIDOR manda a hora: s do ciclo = (tempo do servidor + DESLOCAMENTO)
--- % CICLO, gravado em workspace "TempoDia" (s) e "Hora" (ClockTime) a cada ENVIO s; o cliente interpola o ClockTime.
--- FASES em ordem: s = duração real, de = ClockTime no começo (a fase vai até o de da próxima; a última volta em 24 h).
--- Dia longo, noite curta: 20 min = nascer 100 s + dia 660 s + pôr 100 s + noite 340 s.
--- LUZ = quadros-chave por hora (interpolação linear com volta em 24 h) das propriedades que o ciclo controla:
--- brilho = Lighting.Brightness, exposicao = ExposureCompensation, amb/ext = Ambient/OutdoorAmbient (RGB). O dia é a luz
--- do build.py (2,4 / 0 / 61,64,66 / 120,125,128). Noite de lua clara: ambientes altos e azulados (jogável no celular).
--- CHUVA (Ambiente.chuva 0..1): brilho x (1 - BRILHO x chuva), exposição + EXPOSICAO x chuva, ambientes CINZA x chuva para o cinza.
--- LUZES = lampiões e luzes das lojas (atributo LuzNoturna) acesos de LUZES[1] até LUZES[2] ou com chuva >= LUZES_CHUVA.
--- VAGALUMES = janela (cheio de [1]+RAMPA até [2]-RAMPA), TAXA partículas/s por ponto x (1 - chuva), XS = margens.
Config.TEMPO = {
	CICLO = 1200,
	DESLOCAMENTO = 0,
	FASES = {
		{ id = "nascer", s = 100, de = 5.0 },
		{ id = "dia", s = 660, de = 7.0 },
		{ id = "por", s = 100, de = 17.0 },
		{ id = "noite", s = 340, de = 19.0 },
	},
	ENVIO = 0.5,
	LUZ = {
		{ h = 4.6, brilho = 1.3, exposicao = 0.5, amb = { 66, 74, 100 }, ext = { 104, 116, 152 } },
		{ h = 6.0, brilho = 1.8, exposicao = 0.25, amb = { 98, 80, 72 }, ext = { 172, 128, 104 } },
		{ h = 7.6, brilho = 2.4, exposicao = 0, amb = { 61, 64, 66 }, ext = { 120, 125, 128 } },
		{ h = 16.4, brilho = 2.4, exposicao = 0, amb = { 61, 64, 66 }, ext = { 120, 125, 128 } },
		{ h = 17.9, brilho = 1.9, exposicao = 0.15, amb = { 100, 76, 66 }, ext = { 176, 120, 94 } },
		{ h = 19.4, brilho = 1.3, exposicao = 0.5, amb = { 66, 74, 100 }, ext = { 104, 116, 152 } },
	},
	CHUVA = { BRILHO = 0.3, EXPOSICAO = -0.1, CINZA = 0.35 },
	LUZES = { 18.0, 6.5 },
	LUZES_CHUVA = 0.6,
	VAGALUMES = { 19.0, 5.0 }, VAGALUMES_RAMPA = 0.75, VAGALUMES_TAXA = 4,
	VAGALUMES_XS = { 40, 80, 100, 140, 160, 200 },
	CLIENTE = { CORRECAO = 1.5, SALTO = 30 }, -- 1/s de correção para a hora do servidor; erro > SALTO s = pula
	LUA = { TAMANHO = 14, ESTRELAS = 3000 }, -- Sky criado só se o lugar não tiver um (lua da textura padrão)
}

--- Peso: kg = mín + (máx - mín) * u^ASSIMETRIA (u uniforme): peixes pequenos são comuns, troféus raros.
--- Peso médio da espécie = mín + (máx - mín) / (ASSIMETRIA + 1) (é o "peso médio" do preço).
Config.PESO = { ASSIMETRIA = 2.2, CASAS = 2 }

--- Venda no peixeiro (design: preço = base × (peso / peso médio) × multiplicador da raridade). Validado no servidor.
Config.VENDA = {
	DIST = 14, -- studs do peixeiro para vender
	EXIGE_PEIXEIRO = true, -- false = vender de qualquer lugar pelo inventário
	PROTEGER_RARIDADE = 3, -- "Vender tudo" com proteção pula favoritos e raridade >= Raro
	BONUS_EVENTO = 1, -- multiplicador de evento (1 = sem evento)
	-- WILD-TEMPO-ECONOMIA (design/economia.md): preço = base × (peso / peso médio)^EXP_PESO × mult × bônus. EXP_PESO < 1
	-- achata a faixa (carpa 1-30 kg: o peixe pequeno ainda vale algo, o troféu vale mais sem explodir).
	EXP_PESO = 0.5,
}

--- Inventário e progresso.
Config.INVENTARIO = { MAX = 60 }
Config.NIVEL = { BASE = 60, EXP = 1.45, MAX = 99 } -- XP do nível n para n+1 = BASE * n^EXP
Config.SAVE = { AUTO = 60, LOJA = "WildWaters_v1" } -- autosave a cada AUTO s se mudou

--- Vara inicial (Tool) e molinete. Malha: Ids.modelos.vara (Blender, tools/modelagem/vara_param.py); reserva de Parts.
Config.VARA = {
	NOME = "Vara de bambu", -- nome da Tool na mochila
	TENSAO = 1, -- multiplicador da tensão suportada (molinetes melhores > 1)
	RECOLHER = 1, -- multiplicador do recolhimento
	SEGMENTOS = { 0.5, 2.0, 3.5, 4.95, 6.4 }, -- bases/ponta dos Seg1..4 ao longo da vara (igual ao vara_param.py)
	ENVERGAR = { 0.06, 0.1, 0.16, 0.24 }, -- rad por segmento com tensão 1 (a ponta enverga mais)
	INCLINACAO = math.rad(38), -- a vara sobe para a frente na mão (VERIFICAR no Studio: Tool.Grip)
	CORES = { Cabo = Color3.fromRGB(176, 132, 86), Porta = Color3.fromRGB(34, 34, 36), Molinete = Color3.fromRGB(70, 76, 84),
		Seg1 = Color3.fromRGB(28, 52, 40), Seg2 = Color3.fromRGB(28, 52, 40), Seg3 = Color3.fromRGB(28, 52, 40), Seg4 = Color3.fromRGB(220, 220, 214) },
	LINHA = { COR = Color3.fromRGB(236, 240, 228), LARGURA = 0.035, TREMOR = 0.18 },
}

--- Cardumes visíveis (só no cliente). ZONAS = x do centro de cada região de cardume ao longo do rio.
Config.CARDUMES = {
	ZONAS = { -180, -90, 20, 118, 150, 250 }, -- 118 = ao lado da doca (x = 120), visível do píer
	ZONAS_LAGO = { { x = 520, z = 40 }, { x = 650, z = -40 }, { x = 760, z = 20 }, { x = 470, z = -30 } }, -- WILD-REGIAO2 (x, z)
	POR_ZONA = { 6, 12 },
	RAIO = 26, -- meia-extensão (x) da zona
	MARGEM = 6, -- distância mínima das margens
	PROF = { 0.7, 1.8 }, -- profundidade do nado (abaixo do nível; raso o bastante para ver da doca)
	VEL = { 2.5, 4.5 },
	LOD_LONGE = 170, -- além disto (da câmera) a zona some
	LOD_MEIO = 80, -- além disto: atualiza a 10 Hz e sem nado dos ossos
	SEMENTE = 913,
	-- WILD-PEIXES: cada zona mostra as espécies da sua região (sorteio pela chance; condição de noite/chuva fora). A zona
	-- PIER.ZONA (ao lado da doca) tem POR_ESPECIE de CADA espécie do rio, para o jogador ver todas. COMP = fração da
	-- faixa de comprimento da espécie dos peixes de cardume (pequenos/médios; os troféus ficam para a vara).
	PIER = { ZONA = 4, POR_ESPECIE = 2 },
	COMP = { 0.1, 0.55 },
}

-- =====================================================================================================================
-- WILD-EXPERIENCIA (Story: WILD-EXPERIENCIA): o que o jogador sente no celular. Spawn no píer, câmera que não atravessa
-- a doca nem o casco, embarque/desembarque seguro, mira automática na água, dica da primeira vez, UI longe dos
-- controles do Roblox. Shared/Experiencia usa estes números.
-- =====================================================================================================================
Config.EXPERIENCIA = {
	SPAWN_Z = 3, -- o SpawnLocation fica no píer, SPAWN_Z studs além da borda da água (olhando para o rio, -Z)
	CAMERA = {
		MIN_ZOOM = 6, MAX_ZOOM = 42, -- sem primeira pessoa (entrava no casco) e sem câmera longe demais
		OCLUSAO = "Zoom", -- Enum.DevCameraOcclusionMode.Zoom: a câmera encosta em vez de atravessar
		ACIMA_AGUA = 1.2, -- a câmera nunca desce abaixo de NIVEL + isto (nada de câmera debaixo do píer)
		FOLGA_CASCO = 0.6, -- folga em volta da caixa do casco: dentro dela a câmera sobe para fora
	},
	SAIDA = {
		DIST_DOCA = 14, -- saiu do barco a até isto do píer: vai para o píer; senão fica em pé no convés
		DECK = Vector3.new(0, 3.7, -1), -- HumanoidRootPart no convés (local ao centro do Casco), entre os bancos
		ALTURA = 3.1, -- HumanoidRootPart acima do deck do píer
		ACIMA_CONVES = 3.0, -- WILD-BARCOS: HumanoidRootPart acima do topo da caixa de colisão (o DECK do jon14 = 0,7 + 3,0)
		BORDA = 1.2, -- distância mínima da borda do píer
	},
	MIRA = { PASSO_ANGULO = 15, PASSO_FORCA = 0.1 }, -- busca da água mais perto quando o lance cai em terra
	ENTRADA_MORTA = 0.08, -- zona morta do analógico ao dirigir
	-- UI: botões do Roblox no celular (PlayerModule): pulo pequeno (tela com menor eixo <= 500 px) ou grande
	PULO = { MENOR = 500, PEQUENO = { DIREITA = 95, ALTURA = 90, TAM = 70 }, GRANDE = { DIREITA = 170, ALTURA = 210, TAM = 120 } },
	ANALOGICO = { LARGURA = 0.4, TOPO = 0.45 }, -- área do analógico dinâmico (fração da tela, canto inferior esquerdo)
}

-- =====================================================================================================================
-- WILD-LOJAS (Story: WILD-LOJAS): loja de barcos e loja de pesca (varas, molinetes, iscas) + itens VIP por Robux.
-- Fonte: design/loja-pedido.md. Primeiro passe de balanceamento (ajustar no playtest). Regras em Shared/Loja.
-- preco = moedas (0 = item inicial, já é do jogador). robux = { tipo = "passe" | "produto", chave = id em config/ids.json
-- (passes/produtos), preco = Robux SUGERIDO (o preço real vem do Roblox) }. Id 0 = "Em breve": não compra, nunca erra.
-- Barcos: modelo = chave em assets/modelos/ids.json (Ids.modelos); sem id -> "Chegando em breve" (não compra nem nasce).
--   vmax studs/s, acel studs/s², giro rad/s, estab 0..1 (inclina menos), assentos (piloto + passageiros; WILD-BARCOS: com
--   malha, os bancos do modelo mandam — Loja.assentos), carga (peixes
--   guardados no barco: mostrado no card; ainda sem regra), casco = caixa de colisão (nil = a do jon14; WILD-BARCOS: com Shared/BarcosDados, a caixa do modelo), cor = reserva/prévia.
-- Varas e molinetes: alcance (x DIST_MAX do lance), tensao (x tensão suportada), recolher (x velocidade do molinete),
--   sorte (+ peso das raridades altas: Pesca.pesosRaridade). Iscas: pacotes consumíveis (1 por fisgada), sorte e
--   especies = { id = multiplicador da chance da espécie }, regioes = onde a sorte vale (nil = todas).
-- =====================================================================================================================
Config.LOJA = {
	ISCA_MAX = 999, -- iscas de um tipo no estoque
	RECIBOS_GUARDADOS = 60, -- recibos de Robux lembrados no save do jogador (idempotência)
	RECIBOS_LOJA = "WildWaters_recibos", -- DataStore do registro de recibos (auditoria)
	BARCOS = {
		{ id = "jon14", nome = "Jon 14", desc = "Bote de alumínio inicial", preco = 0, modelo = "jon14",
			vmax = 36, acel = 14, giro = 0.9, estab = 0.5, assentos = 2, carga = 10, cor = Color3.fromRGB(64, 84, 62) },
		{ id = "canoa", nome = "Canoa de madeira", desc = "Leve e ágil nas curvas", preco = 2000, modelo = "barco_canoa",
			vmax = 30, acel = 12, giro = 1.15, estab = 0.35, assentos = 2, carga = 8, cor = Color3.fromRGB(150, 96, 56),
			casco = Vector3.new(3.6, 1.2, 14) },
		{ id = "cabine", nome = "Barco com cabine", desc = "Cabine pequena e estável", preco = 8000, modelo = "barco_cabine",
			vmax = 40, acel = 13, giro = 0.8, estab = 0.75, assentos = 4, carga = 25, cor = Color3.fromRGB(226, 226, 218),
			casco = Vector3.new(6.4, 1.8, 18) },
		{ id = "lancha", nome = "Lancha de pesca", desc = "Bass boat rápida", preco = 35000, modelo = "barco_lancha",
			vmax = 54, acel = 22, giro = 1.0, estab = 0.65, assentos = 3, carga = 20, cor = Color3.fromRGB(176, 40, 44),
			casco = Vector3.new(6, 1.5, 18) },
		{ id = "traineira", nome = "Traineira", desc = "Barco profissional, muita carga", preco = 75000, modelo = "barco_traineira",
			vmax = 42, acel = 12, giro = 0.65, estab = 0.95, assentos = 6, carga = 60, cor = Color3.fromRGB(40, 70, 120),
			casco = Vector3.new(8, 2.4, 24) },
		{ id = "vip_esportiva", nome = "Lancha esportiva VIP", desc = "A mais rápida do rio", vip = true, modelo = "barco_vip_esportiva",
			robux = { tipo = "passe", chave = "vip_esportiva", preco = 399 },
			vmax = 60, acel = 26, giro = 1.15, estab = 0.75, assentos = 3, carga = 25, cor = Color3.fromRGB(250, 190, 40),
			casco = Vector3.new(6, 1.5, 19) },
		{ id = "vip_exploracao", nome = "Barco de exploração VIP", desc = "Estável, 4 lugares", vip = true, modelo = "barco_vip_exploracao",
			robux = { tipo = "passe", chave = "vip_exploracao", preco = 499 },
			vmax = 48, acel = 18, giro = 0.9, estab = 1.0, assentos = 5, carga = 50, cor = Color3.fromRGB(32, 120, 110),
			casco = Vector3.new(7.5, 2.2, 22) },
	},
	-- cores = tinta da malha da vara (Seg = Seg1..3, Ponta = Seg4); escala = tamanho da vara
	VARAS = {
		{ id = "vara_bambu", nome = "Vara de bambu", preco = 0, alcance = 1, tensao = 1, recolher = 1, sorte = 0, escala = 1,
			cores = { Cabo = Color3.fromRGB(176, 132, 86), Seg = Color3.fromRGB(28, 52, 40), Ponta = Color3.fromRGB(220, 220, 214) } },
		{ id = "vara_fibra", nome = "Vara de fibra", preco = 800, alcance = 1.12, tensao = 1.08, recolher = 1.05, sorte = 0.08, escala = 1.04,
			cores = { Cabo = Color3.fromRGB(60, 60, 64), Seg = Color3.fromRGB(40, 110, 200), Ponta = Color3.fromRGB(236, 236, 236) } },
		{ id = "vara_carbono", nome = "Vara de carbono", preco = 3000, alcance = 1.25, tensao = 1.18, recolher = 1.12, sorte = 0.3, escala = 1.08,
			cores = { Cabo = Color3.fromRGB(150, 30, 34), Seg = Color3.fromRGB(26, 26, 30), Ponta = Color3.fromRGB(220, 50, 50) } },
		{ id = "vara_titanio", nome = "Vara de titânio", preco = 12000, alcance = 1.4, tensao = 1.3, recolher = 1.2, sorte = 0.5, escala = 1.12,
			cores = { Cabo = Color3.fromRGB(40, 44, 50), Seg = Color3.fromRGB(178, 186, 196), Ponta = Color3.fromRGB(90, 200, 240) } },
		{ id = "vara_mestre", nome = "Vara do mestre", preco = 45000, alcance = 1.55, tensao = 1.45, recolher = 1.3, sorte = 0.8, escala = 1.18,
			cores = { Cabo = Color3.fromRGB(70, 40, 24), Seg = Color3.fromRGB(230, 176, 40), Ponta = Color3.fromRGB(255, 240, 180) } },
	},
	MOLINETES = {
		{ id = "molinete_basico", nome = "Molinete básico", preco = 0, tensao = 1, recolher = 1, sorte = 0, cor = Color3.fromRGB(70, 76, 84) },
		{ id = "molinete_rapido", nome = "Molinete rápido", preco = 1500, tensao = 1, recolher = 1.2, sorte = 0.02, cor = Color3.fromRGB(40, 120, 210) },
		{ id = "molinete_forte", nome = "Molinete forte", preco = 4500, tensao = 1.2, recolher = 1.1, sorte = 0.08, cor = Color3.fromRGB(190, 60, 40) },
		{ id = "molinete_pro", nome = "Molinete pro", preco = 18000, tensao = 1.3, recolher = 1.3, sorte = 0.15, cor = Color3.fromRGB(30, 30, 34) },
		{ id = "molinete_lendario", nome = "Molinete lendário", vip = true, robux = { tipo = "passe", chave = "molinete_lendario", preco = 249 },
			tensao = 1.4, recolher = 1.45, sorte = 0.08, cor = Color3.fromRGB(245, 192, 58) },
	},
	-- preco = moedas pelo pacote de `pacote` iscas
	ISCAS = {
		{ id = "isca_minhoca", nome = "Minhoca", preco = 50, pacote = 10, sorte = 0.05, icone = "ic_sorte" },
		{ id = "isca_camarao", nome = "Camarão", preco = 150, pacote = 10, sorte = 0.1, especies = { bagre = 2, esturjao = 1.5 }, icone = "ic_sorte" },
		{ id = "isca_artificial", nome = "Isca artificial", preco = 150, pacote = 10, sorte = 0.15,
			especies = { black_bass = 2, lucio = 2, truta = 1.5 }, regioes = { "rio_esmeralda" }, icone = "ic_alvo" },
		{ id = "isca_salmao", nome = "Ova de salmão", preco = 500, pacote = 10, sorte = 0.2, especies = { salmao = 2.5, truta = 1.5 }, icone = "ic_estrela" },
		{ id = "isca_dourada", nome = "Isca dourada", vip = true, pacote = 10, robux = { tipo = "produto", chave = "isca_dourada", preco = 49 },
			sorte = 0.25, especies = { koi_dourada = 2 }, icone = "ic_sorte_ouro" }, -- VIP = conveniência (design/economia.md)
	},
	-- máximo de cada barra de status no card (a barra cheia)
	BARRAS = { vmax = 60, acel = 26, giro = 1.2, estab = 1, alcance = 1.6, tensao = 1.5, recolher = 1.5, sorte = 0.4 },
	-- lojas no mundo (ao lado da doca): distância do prompt
	PROMPT_DIST = 10,
}

return Config

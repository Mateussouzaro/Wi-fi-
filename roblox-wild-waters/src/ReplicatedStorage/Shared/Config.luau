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
	MOLDURA = { X = 420, Z = 340 }, -- meia-largura do terreno total (montanhas ao fundo)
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
	LIMITE_BARCO = { X0 = -236, X1 = 292 }, -- paredes invisíveis no rio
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
Config.SPAWNER = { MAX_SERVIDOR = 16, ESPERA = 4, SENTAR = false, DIST_PROMPT = 12 } -- SENTAR: WILD-EXPERIENCIA usa o prompt Embarcar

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

--- Regiões de pesca. A rolagem de raridade só considera as classes que têm espécie na região (chances renormalizadas):
--- Mítico e Secreto ainda não têm espécie, então hoje não saem (TODO design: 1 mítico por região + secreto de evento).
Config.REGIOES = {
	rio_esmeralda = { nome = "Rio Esmeralda", x0 = -300, x1 = 300 },
	deep_waters = { nome = "Deep Waters", x0 = 1e9, x1 = 1e9 }, -- ainda não existe no mapa
}
Config.REGIAO_PADRAO = "rio_esmeralda"

--- As 8 espécies (exemplos da tabela do design). peso em kg (mín, máx); comp = K do comprimento: cm = K * kg^(1/3);
--- base = preço base (moedas) no peso médio; briga: forca (puxão), folego (estamina, s de briga na zona verde),
--- corrida = { chance por s, forca extra, duracao s, linha studs/s }.
--- visual: modelo "carpa" (a ÚNICA malha final). As outras 7 usam a carpa TINGIDA e ESCALADA como substituta
--- TEMPORÁRIA (temporario = true): trocar pela malha própria em visual.modelo quando ela existir.
Config.ESPECIES = {
	{ id = "carpa", nome = "Carpa", raridade = 1, regioes = { "rio_esmeralda" }, peso = { 1.5, 12 }, comp = 37.8, base = 20,
		briga = { forca = 0.5, folego = 7, corrida = { chance = 0.12, forca = 0.35, duracao = 1.4, linha = 3 } },
		visual = { modelo = "carpa", temporario = false, cor = nil, escala = 1 } },
	{ id = "bagre", nome = "Bagre", raridade = 1, regioes = { "rio_esmeralda" }, peso = { 0.5, 6 }, comp = 43.6, base = 18,
		briga = { forca = 0.45, folego = 6, corrida = { chance = 0.1, forca = 0.3, duracao = 1.2, linha = 2.5 } },
		visual = { modelo = "carpa", temporario = true, cor = Color3.fromRGB(120, 112, 96), escala = 1.1 } },
	{ id = "truta", nome = "Truta", raridade = 2, regioes = { "rio_esmeralda" }, peso = { 0.3, 4 }, comp = 42.3, base = 30,
		briga = { forca = 0.5, folego = 7, corrida = { chance = 0.22, forca = 0.38, duracao = 1.0, linha = 4 } },
		visual = { modelo = "carpa", temporario = true, cor = Color3.fromRGB(196, 170, 150), escala = 0.9 } },
	{ id = "black_bass", nome = "Black bass", raridade = 2, regioes = { "rio_esmeralda" }, peso = { 0.4, 5 }, comp = 39.3, base = 32,
		briga = { forca = 0.55, folego = 7.5, corrida = { chance = 0.2, forca = 0.4, duracao = 1.1, linha = 3.5 } },
		visual = { modelo = "carpa", temporario = true, cor = Color3.fromRGB(110, 150, 90), escala = 0.95 } },
	{ id = "salmao", nome = "Salmão", raridade = 3, regioes = { "rio_esmeralda", "deep_waters" }, peso = { 2, 18 }, comp = 44, base = 45,
		briga = { forca = 0.6, folego = 9, corrida = { chance = 0.25, forca = 0.45, duracao = 1.5, linha = 5 } },
		visual = { modelo = "carpa", temporario = true, cor = Color3.fromRGB(230, 150, 130), escala = 1.25 } },
	{ id = "lucio", nome = "Lúcio", raridade = 3, regioes = { "rio_esmeralda" }, peso = { 1, 15 }, comp = 50.4, base = 42,
		briga = { forca = 0.62, folego = 8.5, corrida = { chance = 0.28, forca = 0.5, duracao = 0.9, linha = 5 } },
		visual = { modelo = "carpa", temporario = true, cor = Color3.fromRGB(140, 160, 100), escala = 1.3 } },
	{ id = "esturjao", nome = "Esturjão", raridade = 4, regioes = { "rio_esmeralda", "deep_waters" }, peso = { 8, 120 }, comp = 54.7, base = 60,
		briga = { forca = 0.68, folego = 12, corrida = { chance = 0.2, forca = 0.5, duracao = 2.0, linha = 4 } },
		visual = { modelo = "carpa", temporario = true, cor = Color3.fromRGB(110, 110, 120), escala = 2.2 } },
	{ id = "koi_dourada", nome = "Carpa koi dourada", raridade = 5, regioes = { "rio_esmeralda" }, peso = { 2, 16 }, comp = 37.8, base = 55,
		briga = { forca = 0.62, folego = 10, corrida = { chance = 0.25, forca = 0.5, duracao = 1.5, linha = 4.5 } },
		visual = { modelo = "carpa", temporario = true, cor = Color3.fromRGB(255, 196, 60), escala = 1.15 } },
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
	POR_ZONA = { 6, 12 },
	RAIO = 26, -- meia-extensão (x) da zona
	MARGEM = 6, -- distância mínima das margens
	PROF = { 0.7, 1.8 }, -- profundidade do nado (abaixo do nível; raso o bastante para ver da doca)
	VEL = { 2.5, 4.5 },
	LOD_LONGE = 170, -- além disto (da câmera) a zona some
	LOD_MEIO = 80, -- além disto: atualiza a 10 Hz e sem nado dos ossos
	SEMENTE = 913,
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
		BORDA = 1.2, -- distância mínima da borda do píer
	},
	MIRA = { PASSO_ANGULO = 15, PASSO_FORCA = 0.1 }, -- busca da água mais perto quando o lance cai em terra
	ENTRADA_MORTA = 0.08, -- zona morta do analógico ao dirigir
	-- UI: botões do Roblox no celular (PlayerModule): pulo pequeno (tela com menor eixo <= 500 px) ou grande
	PULO = { MENOR = 500, PEQUENO = { DIREITA = 95, ALTURA = 90, TAM = 70 }, GRANDE = { DIREITA = 170, ALTURA = 210, TAM = 120 } },
	ANALOGICO = { LARGURA = 0.4, TOPO = 0.45 }, -- área do analógico dinâmico (fração da tela, canto inferior esquerdo)
}

return Config

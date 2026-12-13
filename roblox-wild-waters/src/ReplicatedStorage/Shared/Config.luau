-- Wild Waters: TODOS os valores de jogo ajustáveis (data-driven). Story: WILD-FATIA (fatia vertical: rio, doca, barco).
-- Unidades: studs, segundos, studs/s. 1 stud ≈ 0,28 m. Nenhum módulo deve ter números de jogo fora daqui.
local Config = {}

--- Água do rio (Terrain). NIVEL é múltiplo de 4 (grade de voxels): a superfície fica exatamente na borda do voxel.
Config.AGUA = {
	NIVEL = 0, -- superfície do rio principal
	NIVEL_ALTO = 16, -- poço acima da cachoeira
	COR = Color3.fromRGB(26, 74, 64), -- verde-azulado profundo (rio de águas claras com algas)
	TRANSPARENCIA = 0.45,
	REFLEXO = 0.55,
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
Config.SPAWNER = { MAX_SERVIDOR = 16, ESPERA = 4, SENTAR = true, DIST_PROMPT = 12 }

--- Câmera de perseguição do barco (cliente).
Config.CAMERA = { ATRAS = 24, ALTURA = 8, OLHAR_FRENTE = 10, SUAVE = 5, FOV = 70, FOV_VEL = 10 }

return Config

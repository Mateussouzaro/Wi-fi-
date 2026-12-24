-- Wild Waters: a cara da Região 1 "Rio Esmeralda" em DADOS (Story: WILD-REGIAO1-FIX). Cores dos materiais do Terrain,
-- faixas da margem (cascalho -> campo com grama -> chão de floresta), leito do rio por profundidade, corredeiras,
-- neve dos picos, efeitos da água e o ciclo de chuva. Separado de Shared/Config para não mexer no arquivo compartilhado.
-- Cores e tempos são PROVISÓRIOS (tirados das referências do dono); o art-director decide os finais.
local Ambiente = {}

--- Terrain:SetMaterialColor (RGB). Verdes frios de rio de montanha; cascalho cinza-quente; neve quase branca.
Ambiente.CORES = {
	Grass = { 92, 122, 56 }, LeafyGrass = { 70, 94, 48 }, Ground = { 92, 80, 60 }, Limestone = { 132, 126, 114 },
	Sand = { 150, 136, 106 }, Mud = { 56, 50, 40 }, Rock = { 104, 106, 104 }, Slate = { 82, 86, 88 }, Snow = { 236, 240, 246 },
}

--- Nome lógico -> material REAL do Terrain. "Pebble" não é material de Terrain (o WriteVoxels troca em silêncio e o
--- SetMaterialColor dá "Invalid terrain material", visto no servidor real): o cascalho é Limestone tingido de cinza.
Ambiente.MATERIAL = { Pebble = "Limestone" }

--- Margem de dentro da curva, a partir da linha d'água (studs): cascalho/areia, depois campo de grama, depois floresta.
Ambiente.MARGEM = { CASCALHO = 6, CAMPO = 30, CHAO_FLORESTA = 0.62 } -- CHAO_FLORESTA: fbm acima disto = Ground (folhiço)

--- Leito por profundidade (studs abaixo do nível): raso claro (areia/cascalho) -> médio -> fundo escuro (lama/rocha).
Ambiente.LEITO = { RASO = 1.8, MEIO = 4.2, FUNDO = 7, ROCHA_FUNDO = 0.64 }

--- Corredeiras: trechos rasos e rochosos com espuma (x0..x1, profundidade no centro). Rampas de RAMPA studs.
Ambiente.CORREDEIRAS = { { x0 = -208, x1 = -160, prof = 3.0 }, { x0 = 234, x1 = 272, prof = 2.4,
	-- WILD-REGIAO2: canal fundo no meio (meia-largura, borda de rampa, profundidade): a espuma fica nos lados
	canal = { meia = 8, borda = 5, prof = 4.4 } } }
Ambiente.CORREDEIRA_RAMPA = 10

--- Neve só nos picos da moldura: acima de ALTURA ± RUIDO (studs); ROCHA = abaixo disto a encosta da montanha ainda é campo.
Ambiente.NEVE = { ALTURA = 112, RUIDO = 14, ROCHA = 62 }

--- Prateleira de cascalho sob o píer: o leito sobe até POSTE_FUNDO + FOLGA para as estacas entrarem no fundo.
Ambiente.PIER = { FOLGA = 0.8, MARGEM = 4 }

--- Efeitos da água (partículas baratas; números por emissor). Orçamento: ~40 emissores, < 600 partículas vivas.
Ambiente.EFEITOS = {
	ESPUMA = { POR_CORREDEIRA = 5, TAXA = 5, VIDA = { 2, 3.2 }, TAMANHO = { 2.5, 7 } },
	BORRIFO = { POR_CORREDEIRA = 3, TAXA = 7 },
	ONDULACAO = { MAX = 14, TAXA = 0.7, VIDA = 2.4, TAMANHO = { 0.8, 4.5 } },
	CACHOEIRA_BORRIFO = 26,
}

--- Ciclo de chuva (igual para todos: função do tempo do servidor). CICLO s; chove entre INICIO e FIM (fração do ciclo),
--- com RAMPA de entrada/saída. Cliente: gotas em volta da câmera, respingos e anéis na água, nuvens mais fechadas.
Ambiente.CLIMA = {
	CICLO = 900, INICIO = 0.58, FIM = 0.8, RAMPA = 0.04,
	NUVENS_SOL = { COBERTURA = 0.6, DENSIDADE = 0.45 }, NUVENS_CHUVA = { COBERTURA = 0.9, DENSIDADE = 0.82 },
	GOTAS = 320, RESPINGOS = 110, ANEIS = 50, RAIO = 55, ALTURA = 42,
}

--- Intensidade da chuva em [0, 1] no tempo t (segundos do servidor). Pura.
function Ambiente.chuva(t)
	local C = Ambiente.CLIMA
	local f = (t % C.CICLO) / C.CICLO
	if f < C.INICIO or f > C.FIM then return 0 end
	local a = math.min((f - C.INICIO) / C.RAMPA, (C.FIM - f) / C.RAMPA, 1)
	return a * a * (3 - 2 * a)
end

--- WILD-REGIAO2: clima por região (Regiao.client mistura SÓ Atmosphere Density/Haze/Color e a cor da água no cliente;
--- ClockTime/Brightness/Ambient são do ciclo dia/noite). rio_esmeralda = os valores do build.py. Lago: névoa leve o dia
--- todo (até o ciclo existir). Valores PROVISÓRIOS: o art-director decide. TEMPO = s da mistura; FAIXA = s do aviso.
Ambiente.REGIOES_CLIMA = {
	rio_esmeralda = { densidade = 0.27, haze = 1.3, cor = { 196, 211, 222 }, agua = { 20, 72, 60 } },
	misty_lake = { densidade = 0.36, haze = 2.4, cor = { 206, 214, 218 }, agua = { 34, 70, 74 } },
	TEMPO = 4, FAIXA = 3.5,
}

function Ambiente.cor(nome)
	local c = Ambiente.CORES[nome]
	return Color3.fromRGB(c[1], c[2], c[3])
end

return Ambiente

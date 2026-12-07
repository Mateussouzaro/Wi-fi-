-- Efeitos de drift e turbo: os números e as contas (sem Instances), para o StarterPlayerScripts/EfeitosCarro.client
-- e para os testes (tests/test_efeitos.lua). Tudo o que dá para ajustar está nas tabelas em MAIÚSCULAS abaixo.
--
--   fumaça dos pneus   o carro anda de lado (deriva), freia forte (rodas girando ao contrário) ou sai patinando
--   marcas no chão     pedaços escuros no caminho das rodas de trás, que somem em MARCA.VIDA segundos
--   chamas no escape   pé no fundo em giro alto; com turbo maiores e com núcleo azul, com biturbo mais ainda
--   estouro            clarão e faíscas ao tirar o pé em alta (o mesmo momento do estalo do DriveController)
--
-- Unidades: velocidades em studs/s (a HUD mostra como km/h), tempos em segundos, tamanhos em studs.
local Shared = script.Parent
local Pecas = require(Shared.Pecas)
local PecasCarro = require(Shared.PecasCarro)

local EfeitosCarro = {}

-- ===================================================================================== ajustes

--- Deriva: o ângulo entre a frente do carro e para onde ele está indo (no plano do chão).
EfeitosCarro.DERIVA = {
	VEL_MIN = 22, -- abaixo desta velocidade não há fumaça de deriva (manobrar devagar não solta fumaça)
	VEL_PLENA = 70, -- a partir desta velocidade a velocidade não limita mais a fumaça
	ANGULO_MIN = 9, -- graus de escorregamento para começar (curva normal fica abaixo disto)
	ANGULO_PLENO = 35, -- graus: fumaça máxima
}

--- Largada: pé no fundo saindo do lugar, o pneu patina um pouco (fumaça leve, sem marca).
EfeitosCarro.LARGADA = {
	ACELERADOR_MIN = 0.85, -- acelerador (0..1) para contar como "pé no fundo"
	VEL_MAX = 25, -- acima disto o carro já pegou tração: acabou a largada
	FORCA = 0.4, -- intensidade da fumaça parado (vai a 0 em VEL_MAX)
}

--- Freada: o acelerador contra o movimento (o DriveController gira as rodas ao contrário: elas patinam).
EfeitosCarro.FREADA = {
	ACELERADOR_MIN = 0.5, -- quanto do acelerador ao contrário conta como freada forte
	VEL_MIN = 30, -- freada devagar não solta fumaça
	VEL_PLENA = 110, -- fumaça máxima a partir desta velocidade
	FORCA = 0.85, -- intensidade máxima da fumaça de freada
}

--- Freio de mão (DRIFT, Shared/Controles): o motorista segura o DRIFT e as rodas de trás perdem aderência. O
--- DriveController põe no assento (atributo "Drift", só no cliente dele) quanto o DRIFT está pegando (0..1); com ele,
--- a fumaça e as marcas saem mesmo antes de o carro escorregar de lado.
EfeitosCarro.FREIO_DE_MAO = {
	VEL_MIN = 25, -- studs/s para a frente (a mesma de Controles.DRIFT.VEL_MIN)
	VEL_PLENA = 70, -- fumaça máxima a partir desta velocidade
	FORCA = 0.9, -- intensidade máxima (marca o chão: acima de MARCA.INTENSIDADE_MIN)
}

--- Fumaça dos pneus (um emissor em cada roda de trás).
EfeitosCarro.FUMACA = {
	TAXA_MAX = 34, -- partículas/s por roda com intensidade 1 e qualidade máxima
	TETO = 45, -- teto duro de partículas/s de um emissor, seja qual for a conta
	VIDA_MIN = 1.3, -- duração de cada nuvem (s)
	VIDA_MAX = 2.4,
	VEL_MIN = 2, -- velocidade com que a nuvem sai do pneu (studs/s)
	VEL_MAX = 6,
	ESPALHA = 40, -- abertura do jato (graus)
	SOBE = 3.5, -- aceleração para cima (studs/s²): a fumaça sobe devagar
	ARRASTO = 1.6, -- freio do ar: a nuvem para logo e fica para trás
	GIRO = 40, -- cada nuvem gira até isto (graus/s, para um lado ou para o outro)
	TAMANHO_INICIO = { 1.0, 2.2 }, -- tamanho ao nascer (intensidade 0 e 1)
	TAMANHO_MEIO = { 2.4, 5.0 }, -- no meio da vida
	TAMANHO_FIM = { 3.6, 8.5 }, -- no fim
	TRANSPARENCIA = { { 0, 0.55 }, { 0.12, 0.3 }, { 0.6, 0.62 }, { 1, 1 } }, -- {tempo 0..1, transparência}
	COR_INICIO = Color3.fromRGB(236, 236, 238), -- branco acinzentado
	COR_FIM = Color3.fromRGB(196, 198, 204),
	LUZ = 0.7, -- quanto a luz do mapa pinta a fumaça (LightInfluence)
	DEGRAUS = 5, -- o tamanho só é trocado quando a intensidade muda de degrau (menos trabalho por quadro)
	ACIMA_DO_CHAO = 0.45, -- o emissor fica um pouco acima do ponto em que o pneu toca o chão
}

--- Marcas de pneu no chão (peças finas e escuras, recicladas num anel).
EfeitosCarro.MARCA = {
	INTENSIDADE_MIN = 0.3, -- deriva/freada abaixo disto só faz fumaça
	LARGURA = 0.85, -- largura da marca (studs)
	ESPESSURA = 0.04,
	ALTURA = 0.03, -- centro da peça acima do chão (sem brigar com o asfalto)
	SOBRA = 0.12, -- cada pedaço passa um pouco do ponto, para não ficar fresta entre eles
	COR = Color3.fromRGB(22, 22, 24),
	TRANSP_INICIAL = 0.3, -- quão escura nasce (0 = preta opaca)
	VIDA = 6, -- some de vez depois disto (s)
	SEGURA = 0.35, -- fração da vida em que ela fica escura antes de começar a sumir
	PASSO_MIN = 0.6, -- a roda anda pelo menos isto entre dois pedaços
	PASSO_MAX = 8, -- mais que isto de uma vez (teleporte, carro remontado) quebra a linha
	MAX = 240, -- teto duro de pedaços no Workspace (qualidade máxima)
	RAIO_EXTRA = 2.5, -- o raio para achar o chão vai do centro da roda até raio + isto para baixo
}

--- Chamas no escape: pé no fundo e "giro alto" (fração da velocidade máxima do carro).
EfeitosCarro.CHAMAS = {
	ACELERADOR_MIN = 0.8, -- abaixo disto, sem chamas
	RAZAO_MIN = 0.5, -- fração da velocidade máxima em que começam
	RAZAO_PLENA = 0.9, -- e em que ficam no máximo
	TREMOR_MIN = 0.55, -- a chama pisca: cada atualização usa entre isto e 1 da taxa
	TETO = 60, -- teto duro de partículas/s de um emissor de chama
	VIDA = { 0.08, 0.16 }, -- uma língua de fogo dura pouco (taxa x vida: ~2 línguas vivas por ponteira no normal)
	VEL = { 9, 16 }, -- velocidade para trás (studs/s), multiplicada pelo tamanho do estilo
	ESPALHA = 7, -- graus
	GIRO = 8, -- a língua entorta até isto (graus) para um lado ou para o outro
	--- Tamanho da língua ao longo da vida {tempo 0..1, studs}, multiplicado pelo tamanho do estilo: a do
	--- biturbo chega a ~1,5 stud, a normal a ~0,8 (menor que isso some na tela do celular).
	TAMANHO = { { 0, 0.5 }, { 0.35, 0.95 }, { 1, 0.2 } },
	TRANSPARENCIA = { { 0, 0.05 }, { 0.6, 0.35 }, { 1, 1 } }, -- {tempo 0..1, transparência}
	--- O núcleo azul do turbo: uma chama menor (TAMANHO), mais curta (VIDA) e quase branca no começo, por cima.
	NUCLEO = { TAMANHO = 0.55, VIDA = 0.7, TRANSPARENCIA = 0.1, COR_QUENTE = Color3.fromRGB(235, 245, 255), ZOFFSET = 0.15 },
	--- Por turbo instalado (Pecas: turbo, biturbo). forca: intensidade máxima; tamanho: escala da língua;
	--- taxa: partículas/s com intensidade 1; cores: do começo ao fim da língua; nucleo: cor do núcleo (só turbo);
	--- luz: cor da luz no chão; faiscas: faíscas/s junto com as chamas.
	estilos = {
		normal = {
			forca = 0.6,
			tamanho = 0.85,
			taxa = 36,
			cores = { Color3.fromRGB(255, 214, 120), Color3.fromRGB(255, 128, 28), Color3.fromRGB(170, 38, 6) },
			nucleo = nil,
			luz = Color3.fromRGB(255, 140, 50),
			faiscas = 0,
		},
		turbo = {
			forca = 0.82,
			tamanho = 1.2,
			taxa = 46,
			cores = { Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 136, 36), Color3.fromRGB(190, 48, 10) },
			nucleo = Color3.fromRGB(120, 170, 255),
			luz = Color3.fromRGB(255, 160, 90),
			faiscas = 3,
		},
		biturbo = {
			forca = 1,
			tamanho = 1.55,
			taxa = 54,
			cores = { Color3.fromRGB(255, 236, 180), Color3.fromRGB(255, 146, 40), Color3.fromRGB(205, 56, 12) },
			nucleo = Color3.fromRGB(95, 150, 255),
			luz = Color3.fromRGB(190, 170, 255),
			faiscas = 7,
		},
	},
}

--- Estouro ao tirar o pé. Os três primeiros são os mesmos do estalo do DriveController (ESTALO_VELOCIDADE e o
--- intervalo de 0,6 s), para o clarão sair no mesmo quadro do estalo do escapamento da Oficina.
EfeitosCarro.ESTOURO = {
	ACELERADOR_ANTES = 0.5, -- o acelerador estava acima disto...
	SOLTO = 0, -- ...e agora está nisto ou abaixo
	VEL_MIN = 60, -- só acima desta velocidade (para a frente)
	INTERVALO = 0.6, -- segundos entre dois estouros do mesmo carro
	CLARAO = 1, -- clarões por ponteira
	FAISCAS = { normal = 4, turbo = 7, biturbo = 11 }, -- faíscas por ponteira
	ESCAPE = 1.5, -- o escapamento da Oficina estoura mais (multiplica as faíscas; +1 clarão)
	LUZ = 4, -- brilho da luz no instante do estouro
}

--- Clarão do estouro: um brilho curto na boca de cada ponteira (tamanho multiplicado pelo do estilo de chama).
EfeitosCarro.CLARAO = {
	CORES = { Color3.fromRGB(255, 248, 225), Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 110, 30) },
	TRANSPARENCIA = { { 0, 0 }, { 0.5, 0.25 }, { 1, 1 } }, -- {tempo 0..1, transparência}
	TAMANHO = { { 0, 0.6 }, { 0.25, 1.9 }, { 1, 0.5 } }, -- {tempo 0..1, studs}: abre rápido e apaga
	VIDA = { 0.07, 0.12 }, -- segundos: uns 6 quadros a 60 fps
	VEL = { 0.5, 2.5 }, -- studs/s para trás
	ZOFFSET = 0.2, -- desenhado um pouco à frente da ponteira
}

--- Faíscas do estouro (e junto com as chamas do turbo): riscos que caem, freiam e ficam para trás.
EfeitosCarro.FAISCA = {
	CORES = { Color3.fromRGB(255, 240, 190), Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 90, 20) },
	TRANSPARENCIA = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }, -- {tempo 0..1, transparência}
	TAMANHO = { { 0, 0.16 }, { 1, 0.04 } }, -- {tempo 0..1, studs}
	VIDA = { 0.25, 0.55 }, -- segundos
	VEL = { 18, 34 }, -- studs/s para trás
	ESPALHA = 26, -- graus
	GRAVIDADE = 45, -- studs/s² para baixo
	ARRASTO = 1, -- freio do ar
	HERANCA = 0.5, -- quanto da velocidade do carro a faísca leva (VelocityInheritance)
}

--- Calor: um tremor quase invisível no escape depois de acelerar forte (só nas qualidades altas).
EfeitosCarro.CALOR = {
	TAXA = 9, -- partículas/s
	DURA = 1.5, -- segundos depois das chamas
	TRANSPARENCIA = 0.88,
	COR = Color3.fromRGB(255, 244, 228),
	TAMANHO = { { 0, 0.5 }, { 1, 1.8 } }, -- {tempo 0..1, studs}: abre enquanto sobe
	VIDA = { 0.4, 0.7 }, -- segundos
	VEL = { 2, 4 }, -- studs/s para trás
	SOBE = 5, -- studs/s² para cima: o ar quente sobe
	HERANCA = 0.2, -- quanto da velocidade do carro leva
}

--- Luz das chamas (uma por carro, no meio das ponteiras).
EfeitosCarro.LUZ = {
	ALCANCE = 9,
	BRILHO = 2.2, -- com intensidade 1
}

--- Aceleração do carro (para quem não manda o acelerador pelo assento).
EfeitosCarro.ACELERACAO = {
	SUAVE = 0.35, -- média móvel por atualização (0..1: quanto pesa a nova medida)
	ZONA = 25, -- studs/s² abaixo disto não conta
	PLENA = 70, -- studs/s² que contam como pé no fundo
}

--- Qualidade gráfica do Roblox (Configurações > Qualidade gráfica; 0 = automático) e o que cada uma pode gastar.
EfeitosCarro.QUALIDADE = {
	DESLIGA_ATE = 1, -- nível 1: nenhum efeito
	AUTOMATICO = 5, -- o automático conta como este nível (celular médio)
	ESCALA_MIN = 0.3, -- escala das taxas no nível 2 (no 10 é 1)
	ALCANCE = 250, -- studs da câmera até o carro, na qualidade máxima
	ALCANCE_MIN = 140, -- no nível 2
	CARROS_MIN = 3, -- carros com efeito ao mesmo tempo no nível 2 (os mais perto)
	CARROS_MAX = 10, -- no nível 10
	HZ_BAIXO = 15, -- atualizações por segundo: níveis 2-4
	HZ_MEDIO = 20, -- 5-7
	HZ_ALTO = 30, -- 8-10
	LUZ_A_PARTIR = 6, -- luz das chamas a partir deste nível
	CALOR_A_PARTIR = 6, -- calor no escape a partir deste nível
	NUCLEO_A_PARTIR = 3, -- núcleo azul do turbo a partir deste nível
	RELER = 2, -- de quanto em quanto tempo a qualidade é lida de novo (s)
	DESBOTAR = 0.2, -- de quanto em quanto tempo as marcas são desbotadas (s)
}

--- Ponteiras de fábrica medidas com tools/medir_traseiras.py (referencial do modelo: centro entre as rodas, na
--- altura do centro delas, frente = -Z). Carro sem medida usa as do escapamento duplo (PecasCarro.escape).
EfeitosCarro.ESCAPE_FABRICA = {
	["Sora GT"] = { Vector3.new(-1.87, -0.22, 9.05) },
	["Mustero Mach"] = { Vector3.new(-2.39, 0.33, 9.65), Vector3.new(2.44, 0.33, 9.65) },
	["Superbo"] = { Vector3.new(-1.36, -0.37, 9.9) },
}
--- O carro de blocos (reserva, se o modelo do pacote não carregar): as saídas no difusor.
EfeitosCarro.SAIDAS_BLOCO = { Vector3.new(-1.6, 0.25, 7.65), Vector3.new(1.6, 0.25, 7.65) }

--- Texturas do próprio Roblox, usadas se a nossa não existir (ainda não enviada) ou não carregar (em moderação ou
--- recusada). A marca sem textura é só a peça escura.
EfeitosCarro.TEXTURAS_RESERVA = {
	fumaca = "rbxasset://textures/particles/smoke_main.dds",
	chama = "rbxasset://textures/particles/fire_main.dds",
	faisca = "rbxasset://textures/particles/sparkles_main.dds",
	clarao = "rbxasset://textures/particles/explosion01_core_main.dds",
	marca = nil,
}

-- ===================================================================================== contas

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

-- 0 em a, 1 em b, reto no meio (a < b)
local function rampa(x: number, a: number, b: number): number
	return clamp01((x - a) / (b - a))
end

--- Deriva de um carro: velocidade (mundo) e frente (LookVector). Devolve a intensidade (0..1), o ângulo de
--- escorregamento em graus e a velocidade no plano do chão. Cresce com o ângulo e com a velocidade.
function EfeitosCarro.deriva(velocidade: Vector3, frente: Vector3): (number, number, number)
	local f = Vector3.new(frente.X, 0, frente.Z)
	local v = Vector3.new(velocidade.X, 0, velocidade.Z)
	local rapidez = v.Magnitude
	if f.Magnitude < 0.2 or rapidez < 1e-3 then
		return 0, 0, rapidez
	end
	f = f.Unit
	local lateral = math.abs(v.X * -f.Z + v.Z * f.X) -- componente de lado
	local angulo = math.deg(math.asin(math.clamp(lateral / rapidez, 0, 1)))
	local D = EfeitosCarro.DERIVA
	local i = rampa(angulo, D.ANGULO_MIN, D.ANGULO_PLENO) * rampa(rapidez, D.VEL_MIN, D.VEL_PLENA)
	return i, angulo, rapidez
end

--- Largada: acelerador (-1..1) e velocidade para a frente. Fumaça leve só saindo do lugar com o pé no fundo.
function EfeitosCarro.largada(acelerador: number, velFrente: number): number
	local L = EfeitosCarro.LARGADA
	if acelerador < L.ACELERADOR_MIN or velFrente < -2 or velFrente >= L.VEL_MAX then
		return 0
	end
	return L.FORCA * (1 - math.max(velFrente, 0) / L.VEL_MAX)
end

--- Freada: acelerador contra o movimento em alta. Cresce com a velocidade, até FREADA.FORCA.
function EfeitosCarro.freada(acelerador: number, velFrente: number): number
	local F = EfeitosCarro.FREADA
	if math.abs(velFrente) < F.VEL_MIN or acelerador * math.sign(velFrente) > -F.ACELERADOR_MIN then
		return 0
	end
	return F.FORCA * rampa(math.abs(velFrente), F.VEL_MIN, F.VEL_PLENA)
end

--- Freio de mão: perda de aderência da traseira (0..1, atributo "Drift" do assento; nil = 0) e velocidade para a
--- frente. Cresce com as duas, até FREIO_DE_MAO.FORCA.
function EfeitosCarro.freioDeMao(perda: any, velFrente: number): number
	local F = EfeitosCarro.FREIO_DE_MAO
	if type(perda) ~= "number" or perda <= 0 or velFrente < F.VEL_MIN then
		return 0
	end
	return F.FORCA * clamp01(perda) * rampa(velFrente, F.VEL_MIN, F.VEL_PLENA)
end

--- Intensidade da fumaça dos pneus (0..1): a maior das três causas (a largada nunca passa de LARGADA.FORCA).
function EfeitosCarro.fumaca(deriva: number, largada: number, freada: number): number
	return clamp01(math.max(deriva, math.min(largada, EfeitosCarro.LARGADA.FORCA), freada))
end

--- Se as rodas de trás riscam o chão: deriva ou freada fortes (largada não risca).
function EfeitosCarro.marca(deriva: number, _largada: number, freada: number): boolean
	return math.max(deriva, freada) >= EfeitosCarro.MARCA.INTENSIDADE_MIN
end

--- Partículas/s de um emissor de fumaça, já com a escala da qualidade e o teto.
function EfeitosCarro.taxaFumaca(intensidade: number, escala: number): number
	if intensidade <= 0 then
		return 0
	end
	local F = EfeitosCarro.FUMACA
	return math.min(F.TETO, F.TAXA_MAX * clamp01(intensidade) * escala)
end

--- Tamanho da nuvem ao nascer, no meio e no fim da vida (studs), para a intensidade.
function EfeitosCarro.tamanhoFumaca(intensidade: number): { number }
	local F = EfeitosCarro.FUMACA
	local i = clamp01(intensidade)
	local function t(par)
		return par[1] + (par[2] - par[1]) * i
	end
	return { t(F.TAMANHO_INICIO), t(F.TAMANHO_MEIO), t(F.TAMANHO_FIM) }
end

--- Chamas: acelerador (-1..1), fração da velocidade máxima e o turbo instalado ("turbo", "biturbo" ou nil).
--- Devolve a intensidade (0..1) e o estilo (CHAMAS.estilos.*).
function EfeitosCarro.chamas(acelerador: number, razao: number, turbo: string?): (number, any)
	local C = EfeitosCarro.CHAMAS
	local estilo = (turbo and C.estilos[turbo]) or C.estilos.normal
	local i = rampa(acelerador, C.ACELERADOR_MIN, 1) * rampa(razao, C.RAZAO_MIN, C.RAZAO_PLENA)
	return estilo.forca * i, estilo
end

--- Partículas/s de um emissor de chama.
function EfeitosCarro.taxaChama(intensidade: number, estilo, escala: number): number
	if intensidade <= 0 then
		return 0
	end
	return math.min(EfeitosCarro.CHAMAS.TETO, estilo.taxa * intensidade * escala)
end

--- Estouro: o acelerador estava acima de ACELERADOR_ANTES e foi a SOLTO ou menos, andando para a frente acima de
--- VEL_MIN. (O intervalo entre estouros fica com quem chama.)
function EfeitosCarro.estouro(antes: number, agora: number, velFrente: number): boolean
	local B = EfeitosCarro.ESTOURO
	return antes > B.ACELERADOR_ANTES and agora <= B.SOLTO and velFrente > B.VEL_MIN
end

--- Quantos clarões e faíscas por ponteira num estouro.
function EfeitosCarro.estouroForca(turbo: string?, temEscape: boolean, escala: number): (number, number)
	local B = EfeitosCarro.ESTOURO
	local f = B.FAISCAS[turbo or "normal"] or B.FAISCAS.normal
	local clarao = B.CLARAO
	if temEscape then
		f = f * B.ESCAPE
		clarao = clarao + 1
	end
	return clarao, math.max(1, math.floor(f * escala + 0.5))
end

--- O acelerador de um carro: o do assento (ThrottleFloat). Se o carro é de outro jogador e o assento chega
--- zerado, a aceleração do carro (média) serve de pista: forte para a frente conta como pé no fundo.
function EfeitosCarro.acelerador(throttle: number?, aceleracao: number, remoto: boolean): number
	local t = type(throttle) == "number" and throttle or 0
	if t ~= 0 or not remoto then
		return t
	end
	local A = EfeitosCarro.ACELERACAO
	if aceleracao < A.ZONA then
		return 0
	end
	return clamp01(aceleracao / A.PLENA)
end

--- O turbo instalado num carro: o atributo "Turbo" do assento, se houver; senão a conta inversa da
--- velocidade/força do assento (CarBuilder grava Pecas.desempenho em TopSpeed/Torque): procura a combinação de
--- motor e turbo que dá exatamente esses números. Sem resposta única, nil (sem turbo).
function EfeitosCarro.turboDoCarro(def, vel: number?, forca: number?, atributo: any): string?
	if atributo == "turbo" or atributo == "biturbo" then
		return atributo
	end
	if not def or type(vel) ~= "number" or type(forca) ~= "number" then
		return nil
	end
	local motores = { Pecas.ORIGINAL }
	for id in Pecas.opcoes.motor do
		table.insert(motores, id)
	end
	local turbos = { Pecas.ORIGINAL }
	for id in Pecas.opcoes.turbo do
		table.insert(turbos, id)
	end
	local achado, varios = nil, false
	for _, m in motores do
		for _, t in turbos do
			local v, f = Pecas.desempenho(def, { motor = m, turbo = t })
			if v == vel and f == forca then
				if achado ~= nil and achado ~= t then
					varios = true
				end
				achado = t
			end
		end
	end
	if varios or achado == nil or achado == Pecas.ORIGINAL then
		return nil
	end
	return achado
end

--- Nível da qualidade gráfica (0 = automático, 1..10) a partir do valor de UserGameSettings.SavedQualityLevel
--- (o EnumItem, o texto dele ou um número).
function EfeitosCarro.nivelQualidade(valor: any): number
	if type(valor) == "number" then
		return math.clamp(math.floor(valor), 0, 10)
	end
	local texto = string.match(tostring(valor), "QualityLevel(%d+)")
	local n = texto and tonumber(texto)
	return n and math.clamp(n, 0, 10) or 0
end

--- O que os efeitos podem gastar num nível de qualidade (nil = desligados): escala das taxas, marcas, alcance,
--- quantos carros, atualizações por segundo e se há luz, calor e núcleo do turbo.
function EfeitosCarro.orcamento(nivel: number)
	local Q = EfeitosCarro.QUALIDADE
	if nivel == 0 then
		nivel = Q.AUTOMATICO
	end
	if nivel <= Q.DESLIGA_ATE then
		return nil
	end
	local k = clamp01((nivel - 2) / 8)
	local hz = Q.HZ_MEDIO
	if nivel <= 4 then
		hz = Q.HZ_BAIXO
	elseif nivel >= 8 then
		hz = Q.HZ_ALTO
	end
	return {
		nivel = nivel,
		escala = Q.ESCALA_MIN + (1 - Q.ESCALA_MIN) * k,
		marcas = math.floor(EfeitosCarro.MARCA.MAX * (0.25 + 0.75 * k) + 0.5),
		alcance = Q.ALCANCE_MIN + (Q.ALCANCE - Q.ALCANCE_MIN) * k,
		carros = math.floor(Q.CARROS_MIN + (Q.CARROS_MAX - Q.CARROS_MIN) * k + 0.5),
		hz = hz,
		luz = nivel >= Q.LUZ_A_PARTIR,
		calor = nivel >= Q.CALOR_A_PARTIR,
		nucleo = nivel >= Q.NUCLEO_A_PARTIR,
	}
end

--- Se um carro a esta distância da câmera ganha efeitos.
function EfeitosCarro.noAlcance(distancia: number, orc): boolean
	return orc ~= nil and distancia <= orc.alcance
end

--- Decide o pedaço de marca de uma roda: "inicio" (primeiro ponto), "espera" (andou pouco: junta com o
--- próximo), "marca" (um pedaço do ponto anterior até aqui) ou "quebra" (pulou: começa outra linha). Devolve
--- também a distância.
function EfeitosCarro.segmento(anterior: Vector3?, atual: Vector3): (string, number)
	if not anterior then
		return "inicio", 0
	end
	local d = (atual - anterior).Magnitude
	local M = EfeitosCarro.MARCA
	if d < M.PASSO_MIN then
		return "espera", d
	elseif d > M.PASSO_MAX then
		return "quebra", d
	end
	return "marca", d
end

--- Transparência de uma marca com esta idade (s): escura no começo, some até MARCA.VIDA.
function EfeitosCarro.opacidadeMarca(idade: number): number
	local M = EfeitosCarro.MARCA
	if idade >= M.VIDA then
		return 1
	end
	local k = rampa(idade, M.VIDA * M.SEGURA, M.VIDA)
	return M.TRANSP_INICIAL + (1 - M.TRANSP_INICIAL) * k
end

--- Saídas do escape de um carro sem o escapamento da Oficina, no referencial do modelo (lista de Vector3): as de
--- fábrica medidas, ou as do escapamento duplo (as mesmas contas de PecasCarro.escape). descida: quanto a
--- suspensão da Oficina baixou a carroceria (atributo "Descida" do modelo).
function EfeitosCarro.saidas(nomeModelo: string?, geo, descida: number?): { Vector3 }
	local baixa = Vector3.new(0, -(type(descida) == "number" and descida or 0), 0)
	local lista = {}
	local medidas = nomeModelo and EfeitosCarro.ESCAPE_FABRICA[nomeModelo]
	if medidas then
		for _, p in medidas do
			table.insert(lista, p + baixa)
		end
	elseif geo then
		local enc = PecasCarro.ENCAIXE[nomeModelo] or {}
		local track = math.abs(geo.wheels.RL.pos.X)
		local fim = (enc.traseira or geo.hi.Z) + 0.07
		local y = geo.lo.Y + 0.55
		for _, lado in { -1, 1 } do
			table.insert(lista, Vector3.new(lado * track * 0.62, y, fim) + baixa)
		end
	else
		for _, p in EfeitosCarro.SAIDAS_BLOCO do
			table.insert(lista, p + baixa)
		end
	end
	return lista
end

--- As texturas a usar: as nossas (ImagensLivro.efeito_*, tools/arte_efeitos.py) quando existem e não falharam
--- (falhas[id] = true: em moderação ou recusada), senão as de TEXTURAS_RESERVA.
function EfeitosCarro.texturas(imagens, falhas): { [string]: string? }
	local out = {}
	for _, nome in { "fumaca", "chama", "faisca", "clarao", "marca" } do
		local id = imagens and imagens["efeito_" .. nome]
		if id and not (falhas and falhas[id]) then
			out[nome] = id
		else
			out[nome] = EfeitosCarro.TEXTURAS_RESERVA[nome]
		end
	end
	return out
end

-- ===================================================================================== anel

--- Anel (fila com capacidade): quando enche, o mais velho sai. É o que limita as marcas no chão.
local Anel = {}
Anel.__index = Anel

function EfeitosCarro.anel(capacidade: number)
	return setmetatable({ cap = math.max(0, math.floor(capacidade)), buf = {}, ini = 1, n = 0 }, Anel)
end

function Anel.tamanho(self): number
	return self.n
end

function Anel.cheio(self): boolean
	return self.n >= self.cap
end

--- Põe um item; devolve o que saiu para caber (ou nil).
function Anel.por(self, item: any): any
	if self.cap == 0 then
		return item
	end
	if self.n < self.cap then
		self.buf[(self.ini + self.n - 1) % self.cap + 1] = item
		self.n += 1
		return nil
	end
	local velho = self.buf[self.ini]
	self.buf[self.ini] = item
	self.ini = self.ini % self.cap + 1
	return velho
end

function Anel.maisVelho(self): any
	if self.n == 0 then
		return nil
	end
	return self.buf[self.ini]
end

--- Tira e devolve o mais velho.
function Anel.tirar(self): any
	if self.n == 0 then
		return nil
	end
	local velho = self.buf[self.ini]
	self.buf[self.ini] = nil
	self.ini = self.ini % self.cap + 1
	self.n -= 1
	return velho
end

--- Lista dos itens, do mais velho ao mais novo (uma cópia: pode mexer no anel enquanto percorre).
function Anel.cada(self): { any }
	local lista = {}
	for k = 0, self.n - 1 do
		table.insert(lista, self.buf[(self.ini + k - 1) % self.cap + 1])
	end
	return lista
end

--- Troca a capacidade; devolve a lista dos que saíram (os mais velhos).
function Anel.capacidade(self, nova: number): { any }
	local fora = {}
	local itens = self:cada()
	nova = math.max(0, math.floor(nova))
	while #itens > nova do
		table.insert(fora, table.remove(itens, 1))
	end
	self.cap, self.buf, self.ini, self.n = nova, {}, 1, 0
	for k = 1, #itens do
		self:por(itens[k])
	end
	return fora
end

return EfeitosCarro

-- Articulacoes: como cada parte móvel do kit se move, no referencial da peça (design/kit.md) (Story: FACELESS-SISTEMAS).
-- O servidor só grava no modelo o alvo de 0 a 1 (atributo com o nome do grupo) e a duração (<grupo>_s); quem anima é o cliente, liso
-- e sem tráfego. A malha do servidor fica sempre fechada; a colisão que importa é uma caixa à parte (Modules/Portas).
local A = {}

-- treme = quanto a parte vibra enquanto o modelo tem o atributo Ligada
local function gira(eixo, x, y, z, graus, treme) return { tipo = "gira", eixo = eixo, c = Vector3.new(x, y, z), max = math.rad(graus), treme = treme } end
local function desliza(x, y, z) return { tipo = "desliza", d = Vector3.new(x, y, z) } end
-- corre: primeiro recua d1, até t = k, e depois desliza d2 por dentro da parede
local function corre(a, b, k) return { tipo = "corre", d1 = a, d2 = b, k = k } end
-- mola: t vai de -1 a 1 e passa do ponto. F e B = rigidez e freio quando alguém empurra; f e b quando volta sozinha (balança até parar)
local function mola(eixo, x, y, z, graus, f, b, F, B) return { tipo = "mola", eixo = eixo, c = Vector3.new(x, y, z), max = math.rad(graus), f = f, b = b, F = F or 130, B = B or 19 } end
local FOLHA = { Folha = gira("Y", 2.35, 0, 0, 100) } -- dobradiça à esquerda de quem olha a frente; abre para +Z
local GAVETA = { Gaveta = desliza(0, 0, -1.2) }

A.DEFS = {
	porta_quarto = FOLHA, porta_banheiro = FOLHA, porta_servico = FOLHA, porta_seguranca = FOLHA, porta_corta_fogo = FOLHA,
	guarda_roupa = { PortaE = gira("Y", 2.3, 0, -1.4, -105), PortaD = gira("Y", -2.3, 0, -1.4, 105) }, armario_metal = { Porta = gira("Y", 1.7, 0, -1.3, -105) },
	criado_mudo = GAVETA, comoda = GAVETA, arquivo = { Gaveta = desliza(0, 0, -1.8) }, mesa_escritorio = { Gaveta = desliza(0, 0, 1.2) }, balcao_recepcao = { Gaveta = desliza(0, 0, 1.2) },
	guarda_roupa_fundo = { PortaE = gira("Y", 2.3, 0, -1.4, -105), PortaD = gira("Y", -2.3, 0, -1.4, 105), Fundo = gira("Y", -2.2, 0, 1.45, -92) }, -- o Fundo abre para o laboratório
	parede_quarto_passagem = { Painel = corre(Vector3.new(0, 0, 0.36), Vector3.new(-4.5, 0, 0), 0.2) }, duto_grade = { Grade = gira("Y", 2.2, 0, -0.58, -105) }, bancada_lab = GAVETA,
	cofre = { Porta = gira("Y", 1.1, 0, -1.14, -100) }, caixa_fusiveis = { Tampa = gira("Y", 1.45, 0, -0.85, -115) },
	gerador = { Alavanca = gira("X", 3.4, 3.2, -1.6, -55), Ventoinha = { tipo = "roda", eixo = "X", c = Vector3.new(-4.6, 3, 0), vel = 9 } },
	alavanca_portao = { Haste = gira("X", 0, 2.6, 0, -70) }, portao_garagem = { Folha = desliza(0, 10, 0) },
	elevador_cabine = { GradeFrente = { tipo = "sanfona", x = 3.6, min = 0.14 }, GradeTras = { tipo = "sanfona", x = 3.6, min = 0.14 } },
	elevador_moldura = { Ponteiro = gira("Z", 0, 10.3, -0.75, 110) }, relogio_carrilhao = { Pendulo = { tipo = "pendulo", eixo = "Z", c = Vector3.new(0, 6.4, -0.4), max = math.rad(7), periodo = 2.2 } },
	porta_cozinha = { Folha = mola("Y", 2.37, 0, 0, 98, 34, 2.1) }, -- vaivém: +1 abre para +Z, -1 para -Z
	geladeira_industrial = { Porta = gira("Y", 2.36, 0, -1.6, -105) }, monta_carga = { Folha = desliza(0, 3.4, 0) },
	lavadora_industrial = { Porta = gira("Y", 1.75, 0, -2.06, -112, 0.016) }, secadora = { PortaA = gira("Y", 1.57, 0, -1.96, -108), PortaB = gira("Y", 1.57, 0, -1.96, -108) },
	varal_lencois = { Pano1 = mola("X", 0, -0.62, 0, 15, 5.2, 1.05), Pano2 = mola("X", 0, -0.62, 0, 15, 4.6, 1), Pano3 = mola("X", 0, -0.62, 0, 15, 5.6, 1.1) },
	panelas_teto = { Fixo = mola("X", 0, 0, 0, 7, 21, 0.75) }, calha_porta = { Folha = gira("X", 0, -1.16, 0, 62) },
	mesa_banquete = { Tampa = { tipo = "leva", d = Vector3.new(-1.42, -0.05, 0), h = 1.2 } }, -- sobe, passa por cima do prato e pousa ao lado
	caixa_musica = { Tampa = gira("X", 0, 0.5, 0.45, 75) },
}

local function eixo(e, a)
	if e == "X" then return CFrame.Angles(a, 0, 0) elseif e == "Y" then return CFrame.Angles(0, a, 0) end
	return CFrame.Angles(0, 0, a)
end

--- CFrame a aplicar antes da posição de repouso da parte; t = 0 (fechado) a 1 (aberto); para "roda"/"pendulo" t é o tempo em s
function A.cf(def, t)
	if def.tipo == "corre" then return CFrame.new(def.d1 * math.min(t / def.k, 1) + def.d2 * math.max((t - def.k) / (1 - def.k), 0)) end
	if def.tipo == "desliza" then return CFrame.new(def.d * t) elseif def.tipo == "leva" then return CFrame.new(def.d * t) * CFrame.new(0, def.h * math.sin(math.pi * t), 0) end
	local a = 0
	if def.tipo == "gira" or def.tipo == "mola" then a = def.max * t elseif def.tipo == "roda" then a = def.vel * t elseif def.tipo == "pendulo" then a = def.max * math.sin(t * 2 * math.pi / def.periodo) else return CFrame.new() end
	return CFrame.new(def.c) * eixo(def.eixo, a) * CFrame.new(-def.c)
end

--- um passo de dt segundos de uma mola: posição t, velocidade v e alvo para (0 = solta) -> t, v
function A.mola(def, t, v, para, dt)
	local f, b = def.f, def.b
	if para ~= 0 then f, b = def.F, def.B end
	local n = math.max(1, math.ceil(math.min(dt, 0.25) / 0.01))
	local h = math.min(dt, 0.25) / n
	for _ = 1, n do
		v = v + ((para - t) * f - v * b) * h
		t = math.clamp(t + v * h, -1.15, 1.15)
	end
	return t, v
end

--- grade sanfonada: x da barra (repouso) -> x recolhido
function A.sanfona(def, x, t) return def.x - (def.x - x) * (1 - (1 - def.min) * t) end

--- suavização da abertura (0 a 1): sai rápido e assenta
function A.suave(t)
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) ^ 3
end

--- "Folha__mogno" -> "Folha"
function A.grupo(nome) return nome:match("^(.-)__") or nome end
--- "Folha__metal_pintado__5B2220" -> "metal_pintado" (nil quando a parte não tem material da biblioteca)
function A.material(nome)
	local resto = nome:match("^.-__(.+)$")
	return resto and (resto:match("^(.-)__%x%x%x%x%x%x$") or resto) or nil
end

return A

-- Articulacoes: como cada parte móvel do kit se move, no referencial da peça (design/kit.md) (Story: FACELESS-SISTEMAS).
-- O servidor só grava no modelo o alvo de 0 a 1 (atributo com o nome do grupo) e a duração (<grupo>_s); quem anima é o cliente, liso
-- e sem tráfego. A malha do servidor fica sempre fechada; a colisão que importa é uma caixa à parte (Modules/Portas).
local A = {}

local function gira(eixo, x, y, z, graus) return { tipo = "gira", eixo = eixo, c = Vector3.new(x, y, z), max = math.rad(graus) } end
local function desliza(x, y, z) return { tipo = "desliza", d = Vector3.new(x, y, z) } end
local FOLHA = { Folha = gira("Y", 2.35, 0, 0, 100) } -- dobradiça à esquerda de quem olha a frente; abre para +Z
local GAVETA = { Gaveta = desliza(0, 0, -1.2) }

A.DEFS = {
	porta_quarto = FOLHA, porta_banheiro = FOLHA, porta_servico = FOLHA, porta_seguranca = FOLHA, porta_corta_fogo = FOLHA,
	guarda_roupa = { PortaE = gira("Y", 2.3, 0, -1.4, -105), PortaD = gira("Y", -2.3, 0, -1.4, 105) }, armario_metal = { Porta = gira("Y", 1.7, 0, -1.3, -105) },
	criado_mudo = GAVETA, comoda = GAVETA, arquivo = { Gaveta = desliza(0, 0, -1.8) }, mesa_escritorio = { Gaveta = desliza(0, 0, 1.2) }, balcao_recepcao = { Gaveta = desliza(0, 0, 1.2) },
	cofre = { Porta = gira("Y", 1.1, 0, -1.14, -100) }, caixa_fusiveis = { Tampa = gira("Y", 1.45, 0, -0.85, -115) },
	gerador = { Alavanca = gira("X", 3.4, 3.2, -1.6, -55), Ventoinha = { tipo = "roda", eixo = "X", c = Vector3.new(-4.6, 3, 0), vel = 9 } },
	alavanca_portao = { Haste = gira("X", 0, 2.6, 0, -70) }, portao_garagem = { Folha = desliza(0, 10, 0) },
	elevador_cabine = { GradeFrente = { tipo = "sanfona", x = 3.6, min = 0.14 }, GradeTras = { tipo = "sanfona", x = 3.6, min = 0.14 } },
	elevador_moldura = { Ponteiro = gira("Z", 0, 10.3, -0.75, 110) }, relogio_carrilhao = { Pendulo = { tipo = "pendulo", eixo = "Z", c = Vector3.new(0, 6.4, -0.4), max = math.rad(7), periodo = 2.2 } },
	caixa_musica = { Tampa = gira("X", 0, 0.5, 0.45, 75) },
}

local function eixo(e, a)
	if e == "X" then return CFrame.Angles(a, 0, 0) elseif e == "Y" then return CFrame.Angles(0, a, 0) end
	return CFrame.Angles(0, 0, a)
end

--- CFrame a aplicar antes da posição de repouso da parte; t = 0 (fechado) a 1 (aberto); para "roda"/"pendulo" t é o tempo em s
function A.cf(def, t)
	if def.tipo == "desliza" then return CFrame.new(def.d * t) end
	local a = 0
	if def.tipo == "gira" then a = def.max * t elseif def.tipo == "roda" then a = def.vel * t elseif def.tipo == "pendulo" then a = def.max * math.sin(t * 2 * math.pi / def.periodo) else return CFrame.new() end
	return CFrame.new(def.c) * eixo(def.eixo, a) * CFrame.new(-def.c)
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

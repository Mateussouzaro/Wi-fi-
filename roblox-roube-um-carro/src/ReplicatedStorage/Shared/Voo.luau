-- Voo até a chave (v3; Story: ROUBE-V3-VOO): contas puras do voo do jogador, usadas pelo servidor
-- (ServerStorage/Modules/VooChave move o personagem) e pelo cliente (UI/Voo e UI/Poses desenham a pose e o rastro).
-- Ajustes em Config.VOO. Testes: tests/test_v3_voo.lua.
--
-- Máquina de estados do voo (tabela explícita):
--   livre  --chave aceita (Arremesso.soltar reservou um ponto)--> espera   (controles travados; a chave voa)
--   espera --a chave pousou---------------------------------> voando   (servidor dono da física, arco)
--   espera --personagem sumiu/morreu, saiu------------------> livre
--   voando --chegou (u ≥ 1): pousa EXATO no destino, pega----> livre
--   voando --personagem sumiu/morreu, saiu------------------> livre
local Config = require(script.Parent.Config)

local Voo = {}

Voo.TRANSICOES = {
	livre = { espera = true },
	espera = { voando = true, livre = true },
	voando = { livre = true },
}

--- A transição de -> para está na tabela?
function Voo.pode(de: string, para: string): boolean
	return Voo.TRANSICOES[de] ~= nil and Voo.TRANSICOES[de][para] == true
end

--- Duração do voo da CHAVE (o mesmo cálculo do UI/Medidor): dist / LOOP.VOO_VEL entre VOO_MIN e VOO_MAX.
function Voo.duracaoChave(dist: number): number
	local L = Config.LOOP
	return math.clamp(dist / L.VOO_VEL, L.VOO_MIN, L.VOO_MAX)
end

--- Duração do voo do JOGADOR: DUR_MIN + dist × DUR_POR_STUD, entre DUR_MIN e DUR_MAX (s).
function Voo.duracao(dist: number): number
	local V = Config.VOO
	return math.clamp(V.DUR_MIN + dist * V.DUR_POR_STUD, V.DUR_MIN, V.DUR_MAX)
end

--- Altura do arco: dist × ALTURA_FRACAO entre ALTURA_MIN e ALTURA_MAX (studs).
function Voo.altura(dist: number): number
	local V = Config.VOO
	return math.clamp(dist * V.ALTURA_FRACAO, V.ALTURA_MIN, V.ALTURA_MAX)
end

--- Suavização (smoothstep) de u em 0..1: sai devagar, acelera, freia no pouso.
function Voo.suave(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

--- Onde os pés tocam: POUSO_RECUO studs do ponto, no plano, na direção de `de` (a plataforma). ponto = chão do ponto.
function Voo.destino(ponto: Vector3, de: Vector3): Vector3
	local d = Vector3.new(de.X - ponto.X, 0, de.Z - ponto.Z)
	if d.Magnitude < 1e-3 then return ponto end
	return ponto + d.Unit * math.min(Config.VOO.POUSO_RECUO, d.Magnitude)
end

--- Posição no arco em u (0..1): reta suavizada de -> ate + parábola de altura h. u ≥ 1 = ate EXATO.
function Voo.posicao(de: Vector3, ate: Vector3, h: number, u: number): Vector3
	if u >= 1 then return ate end
	if u <= 0 then return de end
	local e = Voo.suave(u)
	return de:Lerp(ate, e) + Vector3.new(0, 4 * h * e * (1 - e), 0)
end

--- Inclinação do corpo para a frente (rad) em u: sobe na decolagem, fica no ar, volta a 0 no pouso.
function Voo.inclinacao(u: number): number
	local V = Config.VOO
	if u <= 0 or u >= 1 then return 0 end
	if u < V.DECOLA then return V.INCLINACAO * Voo.suave(u / V.DECOLA) end
	if u > V.POUSA then return V.INCLINACAO * (1 - Voo.suave((u - V.POUSA) / (1 - V.POUSA))) end
	return V.INCLINACAO
end

--- Fase do voo em u: "decola" | "ar" | "pousa" | "fim".
function Voo.fase(u: number): string
	local V = Config.VOO
	if u >= 1 then return "fim" end
	if u < V.DECOLA then return "decola" end
	if u > V.POUSA then return "pousa" end
	return "ar"
end

--- CFrame da HumanoidRootPart em u: posição no arco, olhando para o destino (no plano), deitado INCLINACAO para a frente.
function Voo.cframe(de: Vector3, ate: Vector3, h: number, u: number): CFrame
	local pos = Voo.posicao(de, ate, h, u)
	local frente = Vector3.new(ate.X - de.X, 0, ate.Z - de.Z)
	if frente.Magnitude < 1e-3 then frente = Vector3.new(0, 0, 1) end
	return CFrame.lookAt(pos, pos + frente.Unit) * CFrame.Angles(-Voo.inclinacao(u), 0, 0)
end

--- Progresso do voo (0..1) pelo relógio do servidor, ou nil se ainda não decolou.
function Voo.progresso(inicio: number?, fim: number?, agora: number): number?
	if not (inicio and fim) or fim <= inicio or agora < inicio then return nil end
	return math.clamp((agora - inicio) / (fim - inicio), 0, 1)
end

return Voo

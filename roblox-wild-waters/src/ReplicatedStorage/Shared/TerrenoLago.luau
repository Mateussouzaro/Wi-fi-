-- Wild Waters: o relevo da Região 2 "Lago da Névoa" (id misty_lake) como FUNÇÕES PURAS. Story: WILD-REGIAO2.
-- O Shared/Terreno chama TerrenoLago.coluna(x, z, Terreno) para x >= DADOS.X0, então a flutuação do barco, o lance e a
-- vegetação usam o mesmo lago (Terreno.coluna / aguaEm / superficie). Sem require do Terreno (sem ciclo): as funções
-- do rio (centro, largura, profundidade, fbm, suave) chegam pelo argumento T.
-- Forma: o rio entra num estreito (~70 studs entre paredões, beiral de caminhada na margem norte, x ~306..400) que
-- abre numa bacia ~500 x 380 centrada em (640, 0), com baías rasas (juncos/ninféias), praia de pedra, ilhas com
-- floresta, falésia a nordeste e a moldura de montanhas com neve até X_FIM. Números PROVISÓRIOS (o level/art decide).
local Config = require(script.Parent.Config)
local Amb = require(script.Parent.Ambiente)
local M, A = Config.MUNDO, Config.AGUA
local TerrenoLago = {}

local sqrt, abs, atan2, exp, cos, sin = math.sqrt, math.abs, math.atan2 or math.atan, math.exp, math.cos, math.sin
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
local function suave(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function lerp(a, b, t) return a + (b - a) * t end

--- Dados do lago (studs). X0: começa o domínio do lago (o rio vale até aqui); BLEND: costura de alturas com o rio.
TerrenoLago.DADOS = {
	X0 = 286, BLEND = 20,
	ESTREITO = { XA = 306, XB = 400, Z1 = -10, LARGURA = 54, PROF = 8, PAREDAO = 38, BEIRAL = 9, BEIRAL_Y = 2.4 },
	CENTRO = { X = 640, Z = 0 }, EIXOS = { X = 250, Z = 190 }, PROF = 16, RAMPA = 85,
	-- baías rasas (ângulo a partir do centro, +Z = norte): lobo da margem, raio e profundidade máxima
	BAIAS = { { ang = 1.25, lobo = 50, raio = 70, prof = 2.6 }, { ang = -2.15, lobo = 42, raio = 60, prof = 2.4 } },
	PRAIA = { ang = -0.75, meia = 0.32, largura = 26 }, -- praia de pedra (cascalho) a sudeste
	FALESIA = { ang = 0.62, meia = 0.3, altura = 34 }, -- falésia a nordeste
	-- ilhas: centro, raio, altura; "chale" tem a cabana e o trapiche
	ILHAS = { { x = 700, z = 62, r = 38, h = 9, nome = "chale" }, { x = 560, z = -92, r = 30, h = 12, nome = "bosque" },
		{ x = 800, z = -58, r = 14, h = 5, nome = "pedra" }, { x = 765, z = 128, r = 19, h = 7, nome = "ilhota" } },
	-- clareira plana da pousada (chegada) na margem oeste, ao norte da boca do estreito
	POUSADA = { X = 392, Z = 70, RAIO = 18, BORDA = 12, Y = 2.4 },
	-- doca da pousada (píer ao longo de +X em Z) e o poço fundo das vagas ao norte dele (Modules/Lago)
	DOCA = { X0 = 404, X1 = 436, Z = 70, LARGURA = 7, ALTURA = 2.2, POCO = { x0 = 414, x1 = 476, z0 = 58, z1 = 108, prof = 4.6 } },
	CHALE = { RAIO = 10, BORDA = 6, Y = 6 }, -- plataforma plana da cabana no centro da ilha "chale"
	X_FIM = 1050, MONTANHA = { E0 = 45, E1 = 210 },
}
local L = TerrenoLago.DADOS
local E = L.ESTREITO

--- O ponto (x) é do domínio do lago?
function TerrenoLago.dominio(x) return x >= L.X0 end

--- Centro (z) e largura da água do estreito em x (igual ao rio até XA; Hermite até Z1 em XB; reto depois).
function TerrenoLago.estreito(x, T)
	if x <= E.XA then return T.centro(x), T.largura(x) end
	local w = lerp(T.largura(E.XA), E.LARGURA, suave(E.XA, E.XB, x))
	if x >= E.XB then return E.Z1, w end
	local Lx = E.XB - E.XA
	local t = (x - E.XA) / Lx
	local p0, m0 = T.centro(E.XA), (T.centro(E.XA + 1) - T.centro(E.XA - 1)) / 2 * Lx
	local t2, t3 = t * t, t * t * t
	return (2 * t3 - 3 * t2 + 1) * p0 + (t3 - 2 * t2 + t) * m0 + (-2 * t3 + 3 * t2) * E.Z1, w
end

--- Raio da margem do lago no ângulo a (elipse com ondulação + lobos das baías).
function TerrenoLago.raio(a)
	local ex, ez = L.EIXOS.X, L.EIXOS.Z
	local r = ex * ez / sqrt((ez * cos(a)) ^ 2 + (ex * sin(a)) ^ 2)
	r = r * (1 + 0.06 * sin(3 * a + 1) + 0.035 * sin(5 * a + 2))
	for _, b in ipairs(L.BAIAS) do
		local d = (a - b.ang + math.pi) % (2 * math.pi) - math.pi
		r = r + b.lobo * exp(-(d / 0.22) ^ 2)
	end
	return r
end

local function difAng(a, b) return abs((a - b + math.pi) % (2 * math.pi) - math.pi) end

--- Forma: e = distância (studs) até a borda da água (< 0 dentro d'água) e o que há ali.
--- -> e, info { estreito: bool, ilha: tabela|nil, ang, zc, w }
function TerrenoLago.forma(x, z, T)
	local zc, w = TerrenoLago.estreito(x, T)
	local eE = x <= E.XB + 70 and abs(z - zc) - w / 2 or 1e9
	local dx, dz = x - L.CENTRO.X, z - L.CENTRO.Z
	local ang = atan2(dz, dx)
	local eL = sqrt(dx * dx + dz * dz) - TerrenoLago.raio(ang)
	local e = math.min(eE, eL)
	local info = { estreito = eE < eL, ang = ang, zc = zc, w = w }
	if e < 0 then
		for _, il in ipairs(L.ILHAS) do
			local ri = il.r * (0.88 + 0.24 * T.fbm(x / 23 + il.x, z / 23))
			local ei = sqrt((x - il.x) ^ 2 + (z - il.z) ^ 2) - ri
			if -ei > e then e, info.ilha, info.dentro = -ei, il, ri end
		end
	end
	return e, info
end

--- Distância da margem (studs; negativa dentro d'água): vegetação e testes.
function TerrenoLago.distMargem(x, z, T) return (TerrenoLago.forma(x, z, T)) end

--- Peso da clareira da pousada (0..1).
function TerrenoLago.pousada(x, z)
	local P = L.POUSADA
	return 1 - suave(P.RAIO, P.RAIO + P.BORDA, sqrt((x - P.X) ^ 2 + (z - P.Z) ^ 2))
end

--- Coluna (x, z) no domínio do lago -> h, material (nome lógico), agua (nível ou nil), info.
function TerrenoLago.coluna(x, z, T)
	local fbm = T.fbm
	local e, info = TerrenoLago.forma(x, z, T)
	local nivel = A.NIVEL
	local R = M.RIO
	local h, mat, agua
	local praia = difAng(info.ang, L.PRAIA.ang) < L.PRAIA.meia and not info.estreito
	if e < 0 then
		local dist = -e
		local d
		if info.estreito then
			local P = lerp(T.profundidade(math.min(x, L.X0 + L.BLEND)), E.PROF, suave(L.X0, E.XA + 30, x))
			d = R.RASO + (P - R.RASO) * suave(0, info.w / 2, dist) ^ 0.8
		else
			d = R.RASO + (L.PROF - R.RASO) * suave(0, L.RAMPA, dist) ^ 0.8
			for _, b in ipairs(L.BAIAS) do
				local rb = TerrenoLago.raio(b.ang) - b.lobo * 0.3
				local bx, bz = L.CENTRO.X + cos(b.ang) * rb, L.CENTRO.Z + sin(b.ang) * rb
				local wb = 1 - suave(b.raio * 0.6, b.raio, sqrt((x - bx) ^ 2 + (z - bz) ^ 2))
				if wb > 0 then d = lerp(d, math.min(d, b.prof + fbm(x / 8, z / 8) * 1.2), wb) end
			end
		end
		d = d + (fbm(x / 9, z / 9) - 0.5) * 1.2
		local PO = L.DOCA.POCO
		local wp = suave(PO.x0 - 6, PO.x0, x) * (1 - suave(PO.x1, PO.x1 + 6, x)) * suave(PO.z0 - 6, PO.z0, z) * (1 - suave(PO.z1, PO.z1 + 6, z))
		if wp > 0 then d = math.max(d, lerp(d, PO.prof, wp)) end
		h = nivel - math.max(d, 0.6)
		agua = nivel
		d = nivel - h
		local LE = Amb.LEITO
		if praia and d < 5 then mat = fbm(x / 5, z / 5) > 0.4 and "Pebble" or "Sand"
		elseif d > LE.FUNDO then mat = fbm(x / 11 + 3, z / 11) > LE.ROCHA_FUNDO and "Rock" or "Mud"
		elseif d > LE.MEIO then mat = fbm(x / 14, z / 14) > 0.5 and "Ground" or "Mud"
		elseif d > LE.RASO then mat = fbm(x / 9, z / 9) > 0.45 and "Mud" or "Ground"
		else mat = fbm(x / 7 + 9, z / 7) > 0.5 and "Sand" or "Pebble" end
		return h, mat, agua, { lago = true, e = e, estreito = info.estreito, ilha = info.ilha and info.ilha.nome }
	end
	local AN = Amb.NEVE
	if info.ilha then
		local il = info.ilha
		h = nivel - R.RASO + (R.RASO + il.h * (0.75 + 0.5 * fbm(x / 19, z / 19))) * suave(0, info.dentro * 0.6, e)
		if il.nome == "chale" then
			local C = L.CHALE
			h = lerp(h, C.Y, 1 - suave(C.RAIO, C.RAIO + C.BORDA, sqrt((x - il.x) ^ 2 + (z - il.z) ^ 2)))
		end
		mat = e < 3 and (fbm(x / 5, z / 5) > 0.5 and "Pebble" or "Sand") or (fbm(x / 13, z / 13) > 0.55 and "LeafyGrass" or "Grass")
		return h, mat, nil, { lago = true, e = e, ilha = il.nome }
	end
	local largura = praia and L.PRAIA.largura or 14
	h = nivel - R.RASO + (R.RASO + M.MARGEM.ALTURA) * suave(0, largura, e)
	local MO = M.MORROS
	h = h + MO.ALTURA * (fbm(x / MO.ESCALA, z / MO.ESCALA) - 0.25) * suave(MO.INICIO, MO.INICIO + 120, e)
	-- paredões do estreito: beiral plano na margem norte, paredão direto na sul
	local wc = suave(E.XA, E.XA + 24, x) * (1 - suave(E.XB - 10, E.XB + 25, x))
	local penhasco = 0
	if wc > 0 then
		local norte = z > info.zc
		local p0 = norte and E.BEIRAL or 1
		penhasco = E.PAREDAO * (0.8 + 0.4 * fbm(x / 17, z / 17)) * suave(p0, p0 + 7, e) * wc
		if norte and e < E.BEIRAL + 1 then h = lerp(h, E.BEIRAL_Y, wc * suave(0.5, 2.5, e)) end
	end
	-- falésia do lago (nordeste)
	local fa = L.FALESIA
	local wf = not info.estreito and (1 - suave(fa.meia * 0.6, fa.meia, difAng(info.ang, fa.ang))) or 0
	penhasco = penhasco + fa.altura * wf * suave(2, 10, e)
	h = h + penhasco
	-- montanhas: pela distância da margem do lago, pelas bordas da moldura e (perto do rio) pelas do Rio Esmeralda
	local MT = M.MONTANHAS
	local wl = suave(E.XA, E.XB + 40, x)
	local fm = math.max(suave(L.MONTANHA.E0, L.MONTANHA.E1, e) * wl, suave(L.X_FIM - 170, L.X_FIM - 10, x),
		suave(MT.Z0, MT.Z1, abs(z)) * (1 - wl), suave(M.MOLDURA.Z - 90, M.MOLDURA.Z, abs(z)))
	h = h + MT.ALTURA * fm * (0.45 + 0.55 * fbm(x / MT.ESCALA + 30, z / MT.ESCALA))
	local cl = TerrenoLago.pousada(x, z) * suave(0.5, 3, e)
	h = lerp(h, L.POUSADA.Y, cl)
	if h < nivel + 0.4 and e > 1 then h = nivel + 0.6 end -- nada de poça solta em terra
	local AM = Amb.MARGEM
	if cl > 0.5 then mat = "Grass"
	elseif penhasco > 6 then mat = fbm(x / 6, z / 6) > 0.5 and "Slate" or "Rock"
	elseif wc > 0.3 and z > info.zc and e < E.BEIRAL + 1 then mat = "Pebble" -- o beiral (caminho)
	elseif fm > 0.55 and h > AN.ROCHA then
		if h > AN.ALTURA + (fbm(x / 30 + 7, z / 30) - 0.5) * 2 * AN.RUIDO then mat = "Snow"
		else mat = fbm(x / 20, z / 20) > 0.5 and "Slate" or "Rock" end
	elseif praia and e < largura then mat = fbm(x / 5 + 2, z / 5) > 0.35 and "Pebble" or "Sand"
	elseif e < AM.CASCALHO then mat = fbm(x / 5 + 2, z / 5) > 0.58 and "Sand" or "Pebble"
	elseif e < AM.CAMPO then mat = "Grass"
	else
		local fl = fbm(x / 17 + 4, z / 17)
		mat = fl > AM.CHAO_FLORESTA and "Ground" or (fl > 0.42 and "LeafyGrass" or "Grass")
	end
	return h, mat, nil, { lago = true, e = e, penhasco = penhasco }
end

--- Pontos de checagem: água funda no estreito e no lago (smoke e testes).
function TerrenoLago.pontosAgua(T)
	local t = {}
	for _, x in ipairs({ 330, 370, 420 }) do table.insert(t, Vector3.new(x, A.NIVEL - 2, (TerrenoLago.estreito(x, T)))) end
	for _, p in ipairs({ { 520, 40 }, { 640, 0 }, { 700, -60 }, { 820, 40 } }) do table.insert(t, Vector3.new(p[1], A.NIVEL - 2, p[2])) end
	return t
end

--- Rota do barco do píer do Rio Esmeralda até o lago: lista de { x, z } (centro do rio -> estreito -> lago).
function TerrenoLago.rota(T, x0, passo)
	local t = {}
	passo = passo or 2
	for x = x0 or Config.DOCA.X, E.XB + 60, passo do table.insert(t, { x, (TerrenoLago.estreito(x, T)) }) end
	return t
end

return TerrenoLago

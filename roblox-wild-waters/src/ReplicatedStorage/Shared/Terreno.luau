-- Wild Waters: o relevo da Região 1 "Rio Esmeralda" como FUNÇÕES PURAS (servidor monta os voxels; cliente e servidor
-- usam a mesma superfície da água na flutuação). Story: WILD-FATIA. Valores em Shared/Config (MUNDO, AGUA, ONDAS).
-- Rio sinuoso ao longo de X; profundidade com poços e corredeiras; margem de fora da curva rochosa e íngreme, de dentro
-- lamacenta e suave; morros atrás e montanhas na moldura; degrau da cachoeira em CACHOEIRA.X (poço alto a montante).
local Config = require(script.Parent.Config)
local M, A = Config.MUNDO, Config.AGUA
local Terreno = {}

local sin, cos, floor, abs, sqrt = math.sin, math.cos, math.floor, math.abs, math.sqrt
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
local function suave(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function lerp(a, b, t) return a + (b - a) * t end
Terreno.suave = suave

-- ruído de valor determinístico (igual em Lua 5.3 e Luau: só sin e floor)
local function hash(ix, iz)
	local s = sin(ix * 127.1 + iz * 311.7 + M.SEMENTE * 0.013) * 43758.5453
	return s - floor(s)
end
local function ruido(x, z)
	local ix, iz = floor(x), floor(z)
	local fx, fz = x - ix, z - iz
	local ux, uz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
	local a, b = hash(ix, iz), hash(ix + 1, iz)
	local c, d = hash(ix, iz + 1), hash(ix + 1, iz + 1)
	return lerp(lerp(a, b, ux), lerp(c, d, ux), uz)
end
--- fbm em [0, 1] (3 oitavas)
function Terreno.fbm(x, z)
	return (ruido(x, z) * 0.57 + ruido(x * 2.03 + 17, z * 2.03 + 5) * 0.29 + ruido(x * 4.1 + 3, z * 4.1 + 41) * 0.14)
end
local fbm = Terreno.fbm

local R = M.RIO
--- z do centro do rio em x
function Terreno.centro(x)
	local z = 0
	for _, c in ipairs(R.CURVAS) do z = z + c.a * sin(x / c.p + c.f) end
	return z
end
--- curvatura (z'' do centro): > 0 = o centro da curva fica em +Z (margem de fora em -Z)
function Terreno.curvatura(x)
	local k = 0
	for _, c in ipairs(R.CURVAS) do k = k - c.a / (c.p * c.p) * sin(x / c.p + c.f) end
	return k
end
function Terreno.largura(x) return R.LARGURA + R.LARGURA_VAR * sin(x / R.LARGURA_P + 2) end
local CX, CL = M.CACHOEIRA.X, M.CACHOEIRA.LARGURA_X / 2
--- nível da água do trecho (poço alto a montante da cachoeira); nil dentro do degrau
function Terreno.nivel(x)
	if x < CX - CL then return A.NIVEL_ALTO end
	if x <= CX + CL then return nil end
	return A.NIVEL
end
local function nivelBase(x) -- nível contínuo (para as margens no degrau)
	return lerp(A.NIVEL_ALTO, A.NIVEL, suave(CX - CL, CX + CL, x))
end
function Terreno.profundidade(x)
	local p = R.PROF + R.PROF_VAR * sin(x / R.PROF_P + 0.4)
	p = p + 6 * math.exp(-((x - (CX + 22)) / 16) ^ 2) -- poço de mergulho embaixo da cachoeira
	return p
end

local D = Config.DOCA
--- peso da clareira da doca (0..1), só na margem norte
local function clareira(x, z, e, s)
	if s <= 0 then return 0 end
	return (1 - suave(D.LARGURA * 1.6, D.LARGURA * 3.2, abs(x - D.X))) * (1 - suave(18, 34, e))
end

--- Coluna (x, z) -> h (altura da superfície sólida), material (nome do Enum.Material), agua (nível ou nil), info.
function Terreno.coluna(x, z)
	local zc, w = Terreno.centro(x), Terreno.largura(x)
	local meia = w / 2
	local s = (z - zc) / meia
	local k = Terreno.curvatura(x)
	local nb = nivelBase(x)
	local nivel = Terreno.nivel(x)
	local desloc = -(k >= 0 and 1 or -1) * R.DESLOCAR_FUNDO * math.min(1, abs(k) / M.MARGEM.CURVA_ROCHA)
	local ladoFora = (s > 0) == (desloc > 0) and abs(desloc) > R.DESLOCAR_FUNDO * 0.35
	local degrau = x >= CX - CL and x <= CX + CL
	local h, mat, agua
	if abs(s) < 1 then
		local u = s >= desloc and (s - desloc) / (1 - desloc) or (s - desloc) / (1 + desloc)
		local p = Terreno.profundidade(x)
		local d = R.RASO + (p - R.RASO) * (1 - u * u) ^ 0.9
		d = d + (fbm(x / 9, z / 9) - 0.5) * 1.4
		if degrau then
			local t = (x - (CX - CL)) / (2 * CL)
			h = lerp(A.NIVEL_ALTO - 1.5, A.NIVEL - 3, t) - (1 - u * u) * 1.5
			mat = "Rock"
		else
			h = nivel - d
			agua = nivel
			if d > 5 then mat = "Mud"
			elseif d > 2.4 then mat = fbm(x / 14, z / 14) > 0.52 and "Ground" or "Pebble"
			else mat = fbm(x / 7 + 9, z / 7) > 0.45 and "Sand" or "Pebble" end
		end
	else
		local e = (abs(s) - 1) * meia -- distância da borda da água
		local largura = ladoFora and M.MARGEM.LARGURA_ROCHA or M.MARGEM.LARGURA_LAMA
		local cl = clareira(x, z, e, s)
		largura = lerp(largura, 10, cl)
		h = nb - R.RASO + (R.RASO + M.MARGEM.ALTURA) * suave(0, largura, e)
		-- morros atrás da margem
		local MO = M.MORROS
		h = h + MO.ALTURA * (fbm(x / MO.ESCALA, z / MO.ESCALA) - 0.25) * suave(MO.INICIO, MO.INICIO + 120, e)
		-- paredes do cânion da cachoeira
		h = h + M.CACHOEIRA.PAREDE * math.exp(-((x - CX) / 40) ^ 2) * suave(2, 26, e)
		-- montanhas da moldura
		local MT = M.MONTANHAS
		local fm = math.max(suave(MT.Z0, MT.Z1, abs(z)), suave(MT.X0, MT.X1, abs(x)))
		h = h + MT.ALTURA * fm * (0.45 + 0.55 * fbm(x / MT.ESCALA + 30, z / MT.ESCALA))
		-- clareira da doca: chão plano logo abaixo do deck
		h = lerp(h, D.ALTURA - 0.4, cl)
		local acima = h - nb
		if acima < 1.3 and e < largura then
			mat = ladoFora and (fbm(x / 6, z / 6) > 0.5 and "Slate" or "Rock") or "Mud"
		elseif cl > 0.5 then
			mat = "Ground"
		elseif fm > 0.55 and h > 55 then
			mat = fbm(x / 20, z / 20) > 0.5 and "Slate" or "Rock"
		elseif ladoFora and e < largura * 1.6 then
			mat = "Rock"
		else
			mat = fbm(x / 23 + 4, z / 23) > 0.5 and "LeafyGrass" or "Grass"
		end
		if not degrau and nivel and h < nivel then agua = nivel end
	end
	return h, mat, agua, { s = s, curvatura = k, ladoFora = ladoFora, degrau = degrau }
end

--- Nível da água parada em (x, z) ou nil (terra, degrau da cachoeira).
function Terreno.aguaEm(x, z)
	local _, _, agua = Terreno.coluna(x, z)
	return agua
end

-- ondas: amplitude e frequência das ondas visuais do Terrain (Config.ONDAS)
local OMEGA = 2 * math.pi * A.ONDA_VELOCIDADE / 60
--- deslocamento da onda (studs) em (x, z, t); |onda| <= ONDA_TAMANHO / 2
function Terreno.onda(x, z, t)
	local y = 0
	for _, c in ipairs(Config.ONDAS.COMPONENTES) do
		local kk = 2 * math.pi / c.comprimento
		y = y + c.peso * sin(kk * (x * cos(c.direcao) + z * sin(c.direcao)) - OMEGA * t)
	end
	return y * A.ONDA_TAMANHO / 2
end
--- superfície da água com onda em (x, z, t), ou nil fora da água
function Terreno.superficie(x, z, t)
	local a = Terreno.aguaEm(x, z)
	if not a then return nil end
	return a + Terreno.onda(x, z, t)
end

--- Pontos de checagem: centro do rio em cada x de MUNDO.PONTOS_AGUA (smoke e testes).
function Terreno.pontosAgua()
	local t = {}
	for _, x in ipairs(M.PONTOS_AGUA) do table.insert(t, Vector3.new(x, A.NIVEL - 2, Terreno.centro(x))) end
	return t
end

--- Margem norte (+Z) da água em x: z da borda da largura do rio.
function Terreno.margemNorte(x) return Terreno.centro(x) + Terreno.largura(x) / 2 end

return Terreno

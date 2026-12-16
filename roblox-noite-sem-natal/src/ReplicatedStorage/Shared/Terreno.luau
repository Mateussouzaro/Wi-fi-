-- NOITE SEM NATAL: chão da Região 1 (Story: NOITE-FATIA), função PURA coluna(x, z) -> altura, material.
-- Neve fofa (+0,8) nos quintais, ruas limpas de asfalto com montes de neve nas bordas, praça de pedra, calçadas até as
-- portas, chão plano sob as casas, e morros de neve na floresta além do limite.
local Terreno = {}
local Mapa = require(script.Parent.Mapa)
local Config = require(script.Parent.Config)

Terreno.RES = 4
Terreno.BASE = -8 -- fundo do terreno
local function ruido(x, z)
	return math.sin(x * 0.071 + z * 0.023) * 0.5 + math.sin(x * 0.019 - z * 0.057 + 1.7) * 0.6 + math.sin((x + z) * 0.13) * 0.18
end
Terreno.ruido = ruido

local pegadas = nil
local construcoes = nil
local function cons()
	if not construcoes then
		construcoes = {}
		for _, b in ipairs(Mapa.construcoes()) do
			local info = require(script.Parent.VilaDados)[b.tipo]
			local s = info.tamanho_studs_roblox
			-- pisos do térreo (Collision_Floors abaixo de 4 studs: casa, varanda, degrau): a coluna fica abaixo deles, senão o
			-- terreno (superfície = h + 2) cobre o assoalho (sonda real: chão a 2,0 dentro das casas, piso a 1,05-1,65)
			local pisos = {}
			for _, c in ipairs(Mapa.caixas(b.tipo)) do
				if c.parte == "Collision_Floors" and c.cf.Y < 4 then
					table.insert(pisos, { cf = b.cf * c.cf, x = math.max(0.5, c.tamanho.X / 2 - 0.5), z = math.max(0.5, c.tamanho.Z / 2 - 0.5) })
				end
			end
			table.insert(construcoes, { cf = b.cf, sx = s[1] / 2 + 1.5, sz = s[3] / 2 + 1.5, portas = Mapa.portas(b), pisos = pisos })
		end
		local pf = { cf = CFrame.new(Mapa.IGREJA.x, 0, Mapa.IGREJA.z), sx = 20, sz = 34, portas = {}, pisos = {} }
		table.insert(construcoes, pf)
	end
	return construcoes
end

--- altura da superfície e nome do material na coluna (x, z)
function Terreno.coluna(x, z)
	local C = Config.MUNDO
	local fora = math.max(C.X[1] - x, x - C.X[2], C.Z[1] - z, z - C.Z[2], 0)
	if fora > 0 then
		return 0.8 + math.min(fora, 60) * 0.12 + math.max(0, ruido(x, z)) * math.min(fora, 30) * 0.18, "Snow"
	end
	for _, b in ipairs(cons()) do
		local l = b.cf:PointToObjectSpace(Vector3.new(x, 0, z))
		if math.abs(l.X) <= b.sx and math.abs(l.Z) <= b.sz then
			for _, pi in ipairs(b.pisos) do
				local lp = pi.cf:PointToObjectSpace(Vector3.new(x, pi.cf.Y, z))
				if math.abs(lp.X) <= pi.x and math.abs(lp.Z) <= pi.z then return Config.MUNDO.CHAO_SOB_PISO, "Ground" end
			end
			return 0, "Ground"
		end
		for _, p in ipairs(b.portas) do
			-- calçada da porta até a rua
			local d = Vector3.new(x - p.fora.X, 0, z - p.fora.Z)
			if d.Magnitude < 3.2 then return 0.1, "Pavement" end
		end
	end
	local dp = math.sqrt((x - Mapa.PRACA.x) ^ 2 + (z - Mapa.PRACA.z) ^ 2)
	if dp <= Mapa.PRACA.raio then
		return (dp < 15 and 0.3 or 0.1), dp < 15 and "Snow" or "Cobblestone"
	end
	local d, larg = Mapa.distRua(x, z)
	if d <= larg / 2 then return 0, "Asphalt" end
	if d <= larg / 2 + 3.5 then
		-- monte de neve empurrado pelo limpa-neve
		local t = (d - larg / 2) / 3.5
		return 0.8 + math.sin(t * math.pi) * (1.2 + 0.4 * ruido(x * 2, z * 2)), "Snow"
	end
	if dp <= Mapa.PRACA.raio + 4 then return 0.6, "Snow" end
	return 0.8 + math.max(0, ruido(x, z)) * 0.9, "Snow"
end

--- cores dos materiais (SetMaterialColor): neve azulada da noite, asfalto molhado, pedra fria
Terreno.CORES = {
	Snow = { 214, 224, 238 }, Asphalt = { 58, 60, 66 }, Cobblestone = { 112, 116, 124 }, Pavement = { 120, 122, 128 }, Ground = { 80, 72, 64 },
}

--- reinicia o cache (testes)
function Terreno._reiniciar() construcoes, pegadas = nil, nil end

return Terreno

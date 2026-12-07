-- CarFormas (etapa D): as 9 bases de categoria e as variantes dos 36 carros.
--   CarFormas.BASES[categoria] = { malha = assetId (0 = ainda não enviada), comprimento, asaPadrao, faixaPadrao }
--     malha: modelo 3D gerado por tools/modelagem/carro_param.py (fonte dos ids: assets/modelos/ids.json).
--   CarFormas.variante(def) -> { base, asa, faixa, aro ("A"|"B"), corAro ("escuro"|"cromado"|"detalhe") }
--     determinística pela posição do carro dentro da categoria no catálogo.
--   CarFormas.build(def, variante, esc) -> Model (forma de Parts de reserva, sem malha; ≤ 60 peças)
--     Model com "Corpo" (PrimaryPart, centro no chão em CFrame.new()) e rodas "Roda_FL/FR/RL/RR".
local RS = game:GetService("ReplicatedStorage")
local CarCatalog = require(RS.Shared.CarCatalog)

local CarFormas = {}

-- comprimento: comprimento do carro no jogo (studs, escala 1); a malha é escalada para ele.
CarFormas.BASES = {
	popular = { malha = 72428335441759, comprimento = 10.5, asaPadrao = false, faixaPadrao = false },
	sedan = { malha = 112712624545898, comprimento = 12.5, asaPadrao = false, faixaPadrao = false },
	suv = { malha = 136330579991566, comprimento = 12.5, asaPadrao = true, faixaPadrao = false },
	esportivo = { malha = 108656286296018, comprimento = 12, asaPadrao = true, faixaPadrao = false },
	supercarro = { malha = 77320140443871, comprimento = 12.5, asaPadrao = true, faixaPadrao = false },
	hipercarro = { malha = 134233984655986, comprimento = 13, asaPadrao = true, faixaPadrao = false },
	corrida = { malha = 124153164517514, comprimento = 12.5, asaPadrao = true, faixaPadrao = true },
	classico = { malha = 91340559764852, comprimento = 12.5, asaPadrao = false, faixaPadrao = true },
	secreto = { malha = 112328918276046, comprimento = 13, asaPadrao = true, faixaPadrao = false },
}

-- Forma de Parts por categoria (escala 1, studs): L, W largura, H altura do corpo, C altura da cabine,
-- ci/cf início e fim da cabine (fração do comprimento, 0 = frente), R raio da roda, chao, asa.
local P = {
	popular = { L = 10.5, W = 5.4, H = 2.0, C = 1.6, ci = 0.3, cf = 0.95, R = 0.95, chao = 0.5 },
	sedan = { L = 12.5, W = 5.6, H = 2.0, C = 1.4, ci = 0.33, cf = 0.82, R = 1.0, chao = 0.5 },
	suv = { L = 12.5, W = 6.0, H = 2.6, C = 1.7, ci = 0.28, cf = 0.97, R = 1.25, chao = 0.9 },
	esportivo = { L = 12, W = 5.8, H = 1.7, C = 1.1, ci = 0.38, cf = 0.85, R = 1.05, chao = 0.4 },
	supercarro = { L = 12.5, W = 6.0, H = 1.6, C = 1.0, ci = 0.32, cf = 0.88, R = 1.05, chao = 0.35 },
	hipercarro = { L = 13, W = 6.2, H = 1.5, C = 0.9, ci = 0.33, cf = 0.85, R = 1.1, chao = 0.35 },
	corrida = { L = 12.5, W = 6.2, H = 1.7, C = 1.0, ci = 0.36, cf = 0.82, R = 1.1, chao = 0.3 },
	classico = { L = 12.5, W = 5.6, H = 2.0, C = 1.2, ci = 0.42, cf = 0.86, R = 0.95, chao = 0.55 },
	secreto = { L = 13, W = 6.2, H = 1.4, C = 0.9, ci = 0.34, cf = 0.86, R = 1.1, chao = 0.35 },
}
CarFormas.PROPORCOES = P

local CORES_ARO = { "escuro", "cromado", "detalhe" }

--- Parâmetros de variante do carro (base + peças). k = posição do carro entre os da mesma categoria.
function CarFormas.variante(def)
	local base = CarFormas.BASES[def.categoria] and def.categoria or "popular"
	local k = 0
	for _, c in ipairs(CarCatalog.lista) do
		if c.categoria == def.categoria then
			k = k + 1
			if c.id == def.id then break end
		end
	end
	local b = CarFormas.BASES[base]
	return {
		base = base,
		asa = (k % 3 == 0) ~= b.asaPadrao, -- cada 3º carro inverte a asa padrão da base
		faixa = (k % 2 == 0) ~= b.faixaPadrao,
		aro = (k % 2 == 1) and "A" or "B",
		corAro = CORES_ARO[(k - 1) % 3 + 1],
		k = k,
	}
end

local function parte(m, nome, tam, cf, cor, mat)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.Parent = m
	return p
end

local PRETO = Color3.fromRGB(20, 20, 24)
local VIDRO = Color3.fromRGB(25, 32, 45)

--- Forma de reserva em Parts (≤ 60 peças), centro no chão em CFrame.new(), frente = -Z.
function CarFormas.build(def, v, esc)
	esc = esc or 1
	v = v or CarFormas.variante(def)
	local p = P[v.base]
	local L, W, H, C, R, chao = p.L * esc, p.W * esc, p.H * esc, p.C * esc, p.R * esc, p.chao * esc
	local cor, det = def.cores.principal, def.cores.detalhe
	local m = Instance.new("Model")
	m.Name = def.id
	local yC = chao + H / 2
	local corpo = parte(m, "Corpo", Vector3.new(W, H, L), CFrame.new(0, yC, 0), cor)
	corpo.CanCollide = true
	-- frente em cunha (capô) e traseira
	local nariz = Instance.new("WedgePart")
	nariz.Name = "Nariz"
	nariz.Size = Vector3.new(W * 0.98, H * 0.5, L * 0.14)
	nariz.CFrame = CFrame.new(0, chao + H * 0.75, -L / 2 - L * 0.07 + 0.01) -- rampa virada para a frente (-Z)
	nariz.Color, nariz.Material, nariz.CanCollide = cor, Enum.Material.SmoothPlastic, false
	nariz.Parent = m
	-- cabine: vidro + teto
	local zi, zf = -L / 2 + p.ci * L, -L / 2 + p.cf * L
	local cl = zf - zi
	parte(m, "Vidro", Vector3.new(W * 0.8, C, cl * 0.86), CFrame.new(0, chao + H + C / 2, (zi + zf) / 2), VIDRO, Enum.Material.Glass).Transparency = 0.2
	parte(m, "Teto", Vector3.new(W * 0.82, 0.18 * esc, cl * 0.62), CFrame.new(0, chao + H + C, (zi + zf) / 2 + cl * 0.06), cor)
	local para = Instance.new("WedgePart")
	para.Name = "ParaBrisa"
	para.Size = Vector3.new(W * 0.8, C, cl * 0.22)
	para.CFrame = CFrame.new(0, chao + H + C / 2, zi - cl * 0.1 + 0.02)
	para.Color, para.Material, para.Transparency, para.CanCollide = VIDRO, Enum.Material.Glass, 0.2, false
	para.Parent = m
	-- faróis e lanternas (Neon)
	for _, s in ipairs({ -1, 1 }) do
		parte(m, "Farol", Vector3.new(W * 0.22, 0.22 * esc, 0.12 * esc), CFrame.new(s * W * 0.33, chao + H * 0.72, -L / 2 - 0.05), Color3.fromRGB(235, 248, 255), Enum.Material.Neon)
		parte(m, "Lanterna", Vector3.new(W * 0.24, 0.2 * esc, 0.12 * esc), CFrame.new(s * W * 0.33, chao + H * 0.75, L / 2 + 0.05), Color3.fromRGB(255, 40, 55), Enum.Material.Neon)
	end
	parte(m, "Grade", Vector3.new(W * 0.4, H * 0.3, 0.1 * esc), CFrame.new(0, chao + H * 0.4, -L / 2 - 0.05), PRETO)
	if v.faixa then
		for _, s in ipairs({ -1, 1 }) do
			parte(m, "Faixa", Vector3.new(W * 0.1, 0.06 * esc, L * 0.98), CFrame.new(s * W * 0.12, chao + H + 0.03, 0), det)
		end
	end
	if v.asa then
		parte(m, "Asa", Vector3.new(W * 0.9, 0.12 * esc, 0.9 * esc), CFrame.new(0, chao + H + 0.7 * esc, L / 2 - 0.6 * esc), PRETO)
		for _, s in ipairs({ -1, 1 }) do
			parte(m, "AsaSuporte", Vector3.new(0.12 * esc, 0.7 * esc, 0.3 * esc), CFrame.new(s * W * 0.3, chao + H + 0.35 * esc, L / 2 - 0.6 * esc), PRETO)
		end
	end
	if v.base == "hipercarro" or v.base == "secreto" then
		for _, s in ipairs({ -1, 1 }) do
			parte(m, "NeonLateral", Vector3.new(0.08 * esc, 0.12 * esc, L * 0.7), CFrame.new(s * (W / 2 + 0.03), chao + H * 0.3, 0), det, Enum.Material.Neon)
		end
	end
	-- rodas (cilindro: eixo X)
	local corAro = v.corAro == "cromado" and Color3.fromRGB(210, 212, 220) or v.corAro == "detalhe" and det or Color3.fromRGB(40, 40, 46)
	local eixos = { { "F", -L / 2 + 0.19 * L }, { "R", -L / 2 + 0.8 * L } }
	for _, e in ipairs(eixos) do
		for _, s in ipairs({ { "L", -1 }, { "R", 1 } }) do
			local x = s[2] * (W / 2 - 0.35 * esc)
			local roda = parte(m, "Roda_" .. e[1] .. s[1], Vector3.new(0.8 * esc, 2 * R, 2 * R), CFrame.new(x, R, e[2]), PRETO)
			roda.Shape = Enum.PartType.Cylinder
			local aro = parte(m, "Aro_" .. e[1] .. s[1], Vector3.new(0.82 * esc, 1.3 * R, 1.3 * R), CFrame.new(x + s[2] * 0.02, R, e[2]), corAro, Enum.Material.Metal)
			aro.Shape = Enum.PartType.Cylinder
		end
	end
	m.PrimaryPart = corpo
	return m
end

return CarFormas

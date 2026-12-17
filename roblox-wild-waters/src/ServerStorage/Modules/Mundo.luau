-- Wild Waters: monta a Região 1 "Rio Esmeralda" no Terrain em tempo de execução (Terrain:WriteVoxels a partir das
-- funções puras de Shared/Terreno), a água do Terrain (cor, transparência, reflexo, ondas), a cachoeira (cunha de água +
-- névoa e espuma de partículas) e as paredes invisíveis que seguram o barco no trecho. Story: WILD-FATIA.
-- Nunca toca em Lighting.Technology nem em Terrain.Decoration: o servidor ao vivo recusa os dois vindos de script (só o
-- build.py grava no arquivo do lugar). WILD-REGIAO1-FIX: a linha `terrain.Decoration = true` em Mundo.agua quebrava o
-- passo "mundo" ANTES do WriteVoxels no jogo publicado (a sessão de Luau Execution aceita e o smoke passava): o celular
-- via o céu por baixo da doca. Agora o terreno é escrito primeiro e cada parte do mundo roda protegida.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Terreno = require(RS.Shared.Terreno)
local Amb = require(RS.Shared.Ambiente)
local M, A = Config.MUNDO, Config.AGUA
local Mundo = {}

local VOX = M.VOXEL
local MAT = {} -- nome -> Enum.Material (resolvido uma vez)
local function mat(n)
	local m = MAT[n]
	if not m then
		m = Enum.Material[Amb.MATERIAL[n] or n]
		MAT[n] = m
	end
	return m
end
local SUB = { Mud = "Mud", Sand = "Sand", Pebble = "Ground", Ground = "Ground", Grass = "Ground", LeafyGrass = "Ground",
	Rock = "Rock", Slate = "Slate", Snow = "Rock" }

--- Cores dos materiais do Terrain (Shared/Ambiente.CORES; Terrain:SetMaterialColor é permitido em script).
function Mundo.cores(terrain)
	for nome in pairs(Amb.CORES) do terrain:SetMaterialColor(Enum.Material[nome], Amb.cor(nome)) end
end

--- Escreve os voxels de uma área (studs, alinhada à grade de 4). area = { x0, x1, z0, z1 } (padrão: moldura inteira).
--- espera: função chamada entre blocos (task.wait no jogo; nil nos testes). -> { blocos, voxels, agua }
function Mundo.terreno(terrain, area, espera)
	area = area or { -M.MOLDURA.X, M.MOLDURA.X1 or M.MOLDURA.X, -M.MOLDURA.Z, M.MOLDURA.Z }
	local n = M.BLOCO
	local r = { blocos = 0, voxels = 0, agua = 0 }
	local AR, AGUA = mat("Air"), mat("Water")
	for bx = area[1], area[2] - 1, n * VOX do
		for bz = area[3], area[4] - 1, n * VOX do
			local nx = math.min(n, math.floor((area[2] - bx) / VOX))
			local nz = math.min(n, math.floor((area[4] - bz) / VOX))
			local cols, topo = {}, M.FUNDO_Y + VOX
			for i = 1, nx do
				cols[i] = {}
				for k = 1, nz do
					local h, m, ag = Terreno.coluna(bx + (i - 0.5) * VOX, bz + (k - 0.5) * VOX)
					cols[i][k] = { h, m, ag }
					topo = math.max(topo, h, ag or -1e9)
				end
			end
			local y0 = M.FUNDO_Y
			local ny = math.ceil((topo - y0) / VOX) + 1
			local mats, occ = {}, {}
			for i = 1, nx do
				mats[i], occ[i] = {}, {}
				for j = 1, ny do
					mats[i][j], occ[i][j] = {}, {}
					local yb = y0 + (j - 1) * VOX
					for k = 1, nz do
						local c = cols[i][k]
						local o = math.clamp((c[1] - yb) / VOX, 0, 1)
						if c[3] and yb < c[3] and o < 0.5 then
							mats[i][j][k], occ[i][j][k] = AGUA, 1
							r.agua += 1
						elseif o > 0 then
							mats[i][j][k], occ[i][j][k] = mat(c[1] - yb <= 2 * VOX and c[2] or (SUB[c[2]] or "Rock")), o
						else
							mats[i][j][k], occ[i][j][k] = AR, 0
						end
					end
				end
			end
			local reg = Region3.new(Vector3.new(bx, y0, bz), Vector3.new(bx + nx * VOX, y0 + ny * VOX, bz + nz * VOX))
			terrain:WriteVoxels(reg, VOX, mats, occ)
			r.blocos += 1
			r.voxels += nx * ny * nz
			if espera and r.blocos % 3 == 0 then espera() end
		end
	end
	return r
end

--- Água do Terrain (Config.AGUA). A grama animada (Terrain.Decoration) vem do arquivo do lugar (build.py).
function Mundo.agua(terrain)
	terrain.WaterColor = A.COR
	terrain.WaterTransparency = A.TRANSPARENCIA
	terrain.WaterReflectance = A.REFLEXO
	terrain.WaterWaveSize = A.ONDA_TAMANHO
	terrain.WaterWaveSpeed = A.ONDA_VELOCIDADE
end

local function parte(pai, nome, tam, cf, props)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = pai
	return p
end

local function emissor(pai, nome, props)
	local e = Instance.new("ParticleEmitter")
	e.Name = nome
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	for k, v in pairs(props) do e[k] = v end
	e.Parent = pai
	return e
end

--- Cachoeira: cunha de água do NIVEL_ALTO ao NIVEL no degrau, névoa na base e espuma caindo.
function Mundo.cachoeira(terrain, pai)
	local C = M.CACHOEIRA
	local x = C.X
	local z = Terreno.centro(x)
	local w = Terreno.largura(x) * 0.8
	local alt = A.NIVEL_ALTO - A.NIVEL
	-- a cunha sobe para -X (montante): o "fundo" alto da WedgePart (+Z local) aponta para -X
	local cf = CFrame.new(x, A.NIVEL + alt / 2, z) * CFrame.Angles(0, -math.pi / 2, 0)
	terrain:FillWedge(cf, Vector3.new(w, alt, C.LARGURA_X), Enum.Material.Water)
	local f = Instance.new("Folder")
	f.Name = "Cachoeira"
	local base = parte(f, "Nevoa", Vector3.new(4, 1, w), CFrame.new(x + C.LARGURA_X / 2 + 3, A.NIVEL + 0.5, z),
		{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	emissor(base, "Nevoa", { Rate = 14, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(2, 5),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 14) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(235, 242, 240)), SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, 1.5, 0), LightInfluence = 0.8, RotSpeed = NumberRange.new(-20, 20),
		Rotation = NumberRange.new(0, 360) })
	local queda = parte(f, "Queda", Vector3.new(2, 1, w * 0.9), CFrame.new(x - C.LARGURA_X / 2, A.NIVEL_ALTO + 0.3, z),
		{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	emissor(queda, "Espuma", { Rate = 22, Lifetime = NumberRange.new(1, 1.4), Speed = NumberRange.new(6, 9),
		EmissionDirection = Enum.NormalId.Right, Acceleration = Vector3.new(0, -40, 0),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.5) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(245, 250, 250)), SpreadAngle = Vector2.new(8, 8), LightInfluence = 0.9 })
	f.Parent = pai
	return f
end

--- Paredes invisíveis no rio (limite do trecho jogável para o barco).
function Mundo.limites(pai)
	local f = Instance.new("Folder")
	f.Name = "Limites"
	local X0 = M.LIMITE_BARCO.X0
	parte(f, "Limite", Vector3.new(2, 40, Terreno.largura(X0) + 40), CFrame.new(X0, A.NIVEL + 10, Terreno.centro(X0)),
		{ Transparency = 1, CanQuery = false, CanTouch = false })
	-- WILD-REGIAO2: o leste agora é o fim do lago (a margem já fecha a água; a parede é a garantia)
	parte(f, "Limite", Vector3.new(2, 60, 2 * M.MOLDURA.Z), CFrame.new(M.LIMITE_BARCO.X1, A.NIVEL + 20, 0),
		{ Transparency = 1, CanQuery = false, CanTouch = false })
	f.Parent = pai
	return f
end

--- Monta tudo. -> { model = Folder "Mundo", terreno = resumo }
--- Céu (WILD-AMBIENTE): céu padrão do Roblox (sem Sky: o rbxl.py não grava Content e um cubo de HDRI tem a orientação
--- das faces sem como conferir aqui) + Atmosphere do build.py + nuvens dinâmicas do Terrain, fim de tarde nublado.
Mundo.CEU = { COBERTURA = Amb.CLIMA.NUVENS_SOL.COBERTURA, DENSIDADE = Amb.CLIMA.NUVENS_SOL.DENSIDADE,
	COR = Color3.fromRGB(250, 250, 252) } -- WILD-REGIAO1-FIX: dia claro; o Clima.client fecha as nuvens na chuva
function Mundo.ceu(terrain)
	local c = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	c.Cover = Mundo.CEU.COBERTURA
	c.Density = Mundo.CEU.DENSIDADE
	c.Color = Mundo.CEU.COR
	c.Enabled = true
	c.Parent = terrain
	return c
end

function Mundo.construir(pai, opts)
	opts = opts or {}
	local terrain = workspace.Terrain
	local f = pai:FindFirstChild("Mundo") or Instance.new("Folder")
	f.Name = "Mundo"
	f.Parent = pai
	local erros = {}
	local function tenta(nome, fn, ...)
		local ok, r = pcall(fn, ...)
		if not ok then
			table.insert(erros, nome .. ": " .. tostring(r))
			warn("[Mundo] " .. nome .. ": " .. tostring(r))
		end
		return r
	end
	local r = tenta("terreno", Mundo.terreno, terrain, opts.area, opts.espera)
	tenta("agua", Mundo.agua, terrain)
	tenta("cores", Mundo.cores, terrain)
	tenta("ceu", Mundo.ceu, terrain)
	tenta("cachoeira", Mundo.cachoeira, terrain, f)
	tenta("limites", Mundo.limites, f)
	local ef = tenta("efeitos", function() return require(script.Parent.AguaEfeitos).construir(f, pai) end)
	-- WILD-REGIAO2: pousada, doca com spawner, cabana da ilha e névoa do Lago da Névoa (depois do terreno)
	local lago = tenta("lago", function() return require(script.Parent.Lago).construir(f) end)
	if type(r) == "table" then
		r.efeitos = ef
		r.lago = type(lago) == "table" and { origem = lago.origem, nevoa = lago.nevoa } or nil
	end
	-- o Boot registra o erro no Diagnostico, mas só depois de tudo o que deu para montar já estar no mundo
	if #erros > 0 then error(table.concat(erros, " | "), 0) end
	return { model = f, terreno = r }
end

return Mundo

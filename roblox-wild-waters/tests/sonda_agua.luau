-- Wild Waters: sonda numérica do terreno, da água e da luz num servidor real (Luau Execution sobre uma versão Saved).
-- Story: WILD-REGIAO1-FIX. Rodar: python3 tools/testar_no_roblox.py <u> <p> <versao> --script tests/sonda_agua.luau
--   --saida wild-agua-diagnostico.json   (grava production/qa/wild-agua-diagnostico.json com a linha PROBE_JSON).
-- Só lê e mede; chama Boot.iniciar({ teste = true, vegetacaoJa = true }) (contagens da vegetação e do chão por raycast).
local HttpService = game:GetService("HttpService")
local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local R = { erros = {} }
local function seguro(nome, f)
	local ok, e = xpcall(f, debug.traceback)
	if not ok then table.insert(R.erros, nome .. ": " .. tostring(e)) print("ERRO " .. nome .. ": " .. tostring(e)) end
end
local function v(x)
	local t = typeof(x)
	if t == "Color3" then return { math.floor(x.R * 255 + 0.5), math.floor(x.G * 255 + 0.5), math.floor(x.B * 255 + 0.5) } end
	if t == "EnumItem" or t == "Instance" or t == "Vector3" then return tostring(x) end
	return x
end
local function props(obj, nomes)
	local t = {}
	for _, n in ipairs(nomes) do
		local ok, x = pcall(function() return obj[n] end)
		t[n] = ok and v(x) or ("ilegível: " .. tostring(x))
	end
	return t
end

-- 1. antes do boot: o que o arquivo do lugar trouxe
seguro("antes", function()
	local tr = workspace.Terrain
	R.antes = {
		servidorPronto = workspace:GetAttribute("ServidorPronto") == true,
		terrenos = #(function() local l = {} for _, c in ipairs(workspace:GetChildren()) do if c:IsA("Terrain") then table.insert(l, c) end end return l end)(),
		celulas = tr:CountCells(),
		workspace = props(workspace, { "StreamingEnabled", "StreamingMinRadius", "StreamingTargetRadius", "StreamOutBehavior",
			"ModelStreamingBehavior", "StreamingIntegrityMode" }),
		lighting = props(Lighting, { "Brightness", "ClockTime", "TimeOfDay", "ExposureCompensation", "EnvironmentDiffuseScale",
			"EnvironmentSpecularScale", "GlobalShadows", "ShadowSoftness", "Ambient", "OutdoorAmbient", "ColorShift_Top",
			"GeographicLatitude", "FogEnd" }),
		filhosLighting = {},
	}
	for _, c in ipairs(Lighting:GetChildren()) do
		local p = { classe = c.ClassName }
		if c:IsA("Atmosphere") then p.v = props(c, { "Density", "Offset", "Haze", "Glare", "Color", "Decay" })
		elseif c:IsA("ColorCorrectionEffect") then p.v = props(c, { "Enabled", "Brightness", "Contrast", "Saturation", "TintColor" })
		elseif c:IsA("BloomEffect") then p.v = props(c, { "Enabled", "Intensity", "Size", "Threshold" })
		elseif c:IsA("SunRaysEffect") then p.v = props(c, { "Enabled", "Intensity", "Spread" }) end
		R.antes.filhosLighting[c.Name] = p
	end
end)

-- 2. boot (o mesmo Boot do Main.server; a sessão de Luau Execution não roda os Scripts do lugar sozinha)
local t0 = os.clock()
while os.clock() - t0 < 8 and workspace:GetAttribute("ServidorPronto") ~= true do task.wait(0.5) end
R.autoRun = workspace:GetAttribute("ServidorPronto") == true
local H
seguro("boot", function()
	H = require(SS.Modules.Boot).iniciar({ teste = true, vegetacaoJa = true })
	local veg = H.diagnostico.vegetacao
	R.vegetacao = veg and { instancias = veg.instancias, malhas = veg.malhas, tris = veg.tris, arvores = veg.arvores + veg.pinheiros,
		abetos = veg.especies.abeto, betulas = veg.especies.betula, juncos = veg.juncos, ninfeias = veg.ninfeias,
		samambaias = veg.samambaias, pedras = veg.pedras, chao = veg.chao } or nil
	local D = SS:WaitForChild("Diagnostico", 20):Invoke()
	R.boot = { passos = D.passos, erros = D.erros, terreno = D.terreno, s = math.floor((os.clock() - t0) * 10) / 10 }
end)

-- 3. depois do boot: água, cores dos materiais, histograma do material visível (topo de cada coluna)
local Config = require(RS.Shared.Config)
local Terreno = require(RS.Shared.Terreno)
seguro("agua", function()
	local tr = workspace.Terrain
	R.agua = props(tr, { "WaterColor", "WaterTransparency", "WaterReflectance", "WaterWaveSize", "WaterWaveSpeed", "Decoration", "GrassLength" })
	R.celulas = tr:CountCells()
	R.coresMateriais = {}
	for _, n in ipairs({ "Grass", "LeafyGrass", "Ground", "Mud", "Sand", "Limestone", "Rock", "Slate", "Snow", "Glacier", "Basalt", "Limestone" }) do
		local ok, c = pcall(function() return tr:GetMaterialColor(Enum.Material[n]) end)
		R.coresMateriais[n] = ok and v(c) or "erro"
	end
end)

local function histograma(x0, x1, z0, z1, passo)
	local tr = workspace.Terrain
	local h, n, errado = {}, 0, { aguaEmTerra = 0, terraNoRio = 0, rasoSeco = 0, vazio = 0 }
	local y0, y1 = Config.MUNDO.FUNDO_Y, 200
	for bx = x0, x1 - 1, 64 do
		for bz = z0, z1 - 1, 64 do
			local ex, ez = math.min(bx + 64, x1), math.min(bz + 64, z1)
			local reg = Region3.new(Vector3.new(bx, y0, bz), Vector3.new(ex, y1, ez)):ExpandToGrid(4)
			local mats, occ = tr:ReadVoxels(reg, 4)
			local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
			for i = 1, sx, passo do
				for k = 1, sz, passo do
					local top = Enum.Material.Air
					for j = sy, 1, -1 do
						if mats[i][j][k] ~= Enum.Material.Air and occ[i][j][k] > 0 then top = mats[i][j][k] break end
					end
					local nome = top.Name
					h[nome] = (h[nome] or 0) + 1
					n += 1
					local x, z = reg.CFrame.Position.X - reg.Size.X / 2 + (i - 0.5) * 4, reg.CFrame.Position.Z - reg.Size.Z / 2 + (k - 0.5) * 4
					local _, _, ag = Terreno.coluna(x, z)
					if top == Enum.Material.Air then errado.vazio += 1
					elseif ag and top ~= Enum.Material.Water and Terreno.coluna(x, z) < ag - 2 then errado.terraNoRio += 1
					elseif ag and top ~= Enum.Material.Water and Terreno.coluna(x, z) < ag - 0.5 then errado.rasoSeco += 1
					elseif not ag and top == Enum.Material.Water then errado.aguaEmTerra += 1 end
				end
			end
		end
	end
	return { colunas = n, topo = h, divergencias = errado }
end
seguro("histograma", function()
	local DX = Config.DOCA.X
	R.histDoca = histograma(DX - 64, DX + 64, -96, 96, 1)
	local MO = Config.MUNDO.MOLDURA
	R.histTudo = histograma(-MO.X, MO.X, -MO.Z, MO.Z, 2)
end)

-- 4. scripts do lugar e quem mexe no Lighting
seguro("scripts", function()
	R.identidade = (function() local ok = pcall(function() return game:GetService("CoreGui"):GetChildren() end) return ok and "elevada (lê CoreGui)" or "jogo" end)()
	local n = 0
	for _, d in ipairs(game:GetDescendants()) do if d:IsA("LocalScript") or d:IsA("Script") then n += 1 end end
	R.scripts = n
end)
print("PROBE_JSON " .. HttpService:JSONEncode(R))
return 0

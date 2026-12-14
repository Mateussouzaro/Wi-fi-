-- Wild Waters: cardumes visíveis no rio (SÓ no cliente, Story: WILD-PESCA). Config.CARDUMES: em cada zona (x ao longo
-- do rio) de 6 a 12 peixes (semente fixa) nadam em volta de um líder que passeia pela zona; o z fica dentro da água
-- com MARGEM das margens (Terreno.centro/largura) e a profundidade em PROF. Espécies sorteadas pela raridade (as 7 não
-- carpa são a carpa tingida, TEMPORÁRIA). LOD: zona além de LOD_LONGE some (Parent = nil, sem atualizar); além de
-- LOD_MEIO atualiza a 10 Hz e sem o nado dos ossos.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(RS.Shared.Config)
local Terreno = require(RS.Shared.Terreno)
local Pesca = require(RS.Shared.Pesca)
local Peixes = require(script.Parent:WaitForChild("PescaUI"):WaitForChild("Peixes"))
local C = Config.CARDUMES
RS:WaitForChild("Modelos"):WaitForChild("Carpa")

local pasta = Instance.new("Folder")
pasta.Name = "Cardumes"
pasta.Parent = workspace
local rnd = Random.new(C.SEMENTE)
local zonas = {}
for zi, x0 in ipairs(C.ZONAS) do
	local z = { x0 = x0, peixes = {}, fase = rnd:NextNumber() * 100, pasta = Instance.new("Folder"), acum = 0 }
	z.pasta.Name = "Zona" .. zi
	local n = rnd:NextInteger(C.POR_ZONA[1], C.POR_ZONA[2])
	for i = 1, n do
		local px = Pesca.rolarPeixe(Pesca.regiaoEm(x0), function() return rnd:NextNumber() end)
		local m, ossos = Peixes.criar(px.especie, rnd:NextNumber(0.75, 1.15))
		if m then
			m.Parent = z.pasta
			table.insert(z.peixes, { m = m, ossos = ossos, off = Vector3.new(rnd:NextNumber(-5, 5), rnd:NextNumber(0, 1), rnd:NextNumber(-3, 3)),
				fase = rnd:NextNumber() * 10, vel = rnd:NextNumber(C.VEL[1], C.VEL[2]), prof = rnd:NextNumber(C.PROF[1], C.PROF[2]),
				pos = nil, i = i })
		end
	end
	table.insert(zonas, z)
end

local function dentroDaAgua(x, z, prof)
	local zc, w = Terreno.centro(x), Terreno.largura(x)
	local meia = math.max(1, w / 2 - C.MARGEM)
	z = math.clamp(z, zc - meia, zc + meia)
	local nivel = Terreno.nivel(x) or Config.AGUA.NIVEL
	local h = Terreno.coluna(x, z)
	local y = math.max(nivel - prof, h + 0.6)
	return Vector3.new(x, math.min(y, nivel - 0.5), z)
end

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local t = os.clock()
	for _, z in ipairs(zonas) do
		local dz = Vector3.new(z.x0, 0, Terreno.centro(z.x0))
		local dist = (Vector3.new(cam.CFrame.Position.X, 0, cam.CFrame.Position.Z) - dz).Magnitude
		if dist > C.LOD_LONGE then
			z.pasta.Parent = nil
		else
			z.pasta.Parent = pasta
			z.acum += dt
			local longe = dist > C.LOD_MEIO
			if not longe or z.acum >= 0.1 then
				local passo = z.acum
				z.acum = 0
				local lx = z.x0 + math.sin((t + z.fase) * 0.11) * C.RAIO
				local lz = Terreno.centro(lx) + math.sin((t + z.fase) * 0.23) * Terreno.largura(lx) * 0.22
				for _, f in ipairs(z.peixes) do
					local onda = Vector3.new(math.sin(t * 0.7 + f.fase) * 2, 0, math.cos(t * 0.5 + f.fase) * 1.5)
					local alvo = dentroDaAgua(lx + f.off.X + onda.X, lz + f.off.Z + onda.Z, f.prof + f.off.Y)
					local pos = f.pos or alvo
					local d = alvo - pos
					local nv = d.Magnitude > 0.05 and pos + d.Unit * math.min(d.Magnitude, f.vel * passo) or pos
					nv = dentroDaAgua(nv.X, nv.Z, f.prof + f.off.Y)
					local dir = nv - pos
					local cf
					if dir.Magnitude > 0.01 then
						cf = CFrame.lookAt(nv, nv + Vector3.new(dir.X, 0, dir.Z))
						f.cf = cf
					else
						cf = f.cf or CFrame.new(nv)
					end
					f.pos = nv
					local extra = nil
					if not longe then extra = Peixes.nadar(f.ossos, t + f.fase, 1) end
					f.m:PivotTo(extra and cf * extra or cf)
				end
			end
		end
	end
end)

-- Wild Waters: cardumes visíveis no rio (SÓ no cliente, Story: WILD-PESCA, WILD-PEIXES). Config.CARDUMES: em cada zona
-- (x ao longo do rio) de 6 a 12 peixes (semente fixa) nadam em volta de um líder que passeia pela zona; o z fica dentro
-- da água com MARGEM das margens e a profundidade em PROF. WILD-PEIXES: cada peixe é a malha da SUA espécie (molde do
-- servidor, Peixes.criar), sorteada pelas chances da região da zona (sem os de condição: o Secreto não aparece em
-- cardume); a zona PIER (ao lado da doca) tem POR_ESPECIE de cada espécie do rio. Tamanho = fração COMP da faixa real.
-- LOD: zona além de LOD_LONGE some (Parent = nil, sem atualizar); além de LOD_MEIO atualiza a 10 Hz e sem nado dos ossos.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(RS.Shared.Config)
local Terreno = require(RS.Shared.Terreno)
local Pesca = require(RS.Shared.Pesca)
local Peixes = require(script.Parent:WaitForChild("PescaUI"):WaitForChild("Peixes"))
local C = Config.CARDUMES
RS:WaitForChild("Modelos"):WaitForChild("Peixes")

local pasta = Instance.new("Folder")
pasta.Name = "Cardumes"
pasta.Parent = workspace
local rnd = Random.new(C.SEMENTE)
local function u() return rnd:NextNumber() end

--- Espécies da zona: no píer, POR_ESPECIE de cada espécie do rio (sem condição); nas outras, sorteio da região.
local function especiesDaZona(zi, x0, z0)
	local regiao = Pesca.regiaoEm(x0, z0)
	local t = {}
	if zi == C.PIER.ZONA then
		for _, e in ipairs(Config.ESPECIES) do
			if Pesca.pesoRegiao(e, regiao) > 0 and Pesca.condicaoOk(e, nil) then
				for _ = 1, C.PIER.POR_ESPECIE do table.insert(t, e.id) end
			end
		end
	else
		for _ = 1, rnd:NextInteger(C.POR_ZONA[1], C.POR_ZONA[2]) do table.insert(t, Pesca.rolarPeixe(regiao, u).especie) end
	end
	return t
end

local zonas = {}
-- WILD-REGIAO2: zonas do rio (x) + zonas do lago ({ x, z }: o líder passeia em volta do ponto, não pelo centro do rio)
local listaZonas = {}
for _, x0 in ipairs(C.ZONAS) do table.insert(listaZonas, { x0 }) end
for _, q in ipairs(C.ZONAS_LAGO or {}) do table.insert(listaZonas, { q.x, q.z }) end
for zi, zz in ipairs(listaZonas) do
	local x0 = zz[1]
	local z = { x0 = x0, z0 = zz[2], peixes = {}, fase = rnd:NextNumber() * 100, pasta = Instance.new("Folder"), acum = 0 }
	z.pasta.Name = "Zona" .. zi
	for i, esp in ipairs(especiesDaZona(zi, x0, zz[2])) do
		local cm = Peixes.compNaFaixa(esp, rnd:NextNumber(C.COMP[1], C.COMP[2]))
		local m, ossos = Peixes.criar(esp, Peixes.escalaComp(esp, cm))
		if m then
			m.Parent = z.pasta
			table.insert(z.peixes, { m = m, ossos = ossos, esp = esp, off = Vector3.new(rnd:NextNumber(-5, 5), rnd:NextNumber(0, 1), rnd:NextNumber(-3, 3)),
				fase = rnd:NextNumber() * 10, vel = rnd:NextNumber(C.VEL[1], C.VEL[2]), prof = rnd:NextNumber(C.PROF[1], C.PROF[2]),
				pos = nil, i = i })
		end
	end
	table.insert(zonas, z)
end

local dentroDaAgua = Peixes.dentroDaAgua

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local t = os.clock()
	for _, z in ipairs(zonas) do
		local dz = Vector3.new(z.x0, 0, z.z0 or Terreno.centro(z.x0))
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
				local lz = z.z0 and z.z0 + math.sin((t + z.fase) * 0.23) * C.RAIO
					or Terreno.centro(lx) + math.sin((t + z.fase) * 0.23) * Terreno.largura(lx) * 0.22
				for _, f in ipairs(z.peixes) do
					local onda = Vector3.new(math.sin(t * 0.7 + f.fase) * 2, 0, math.cos(t * 0.5 + f.fase) * 1.5)
					local alvo = dentroDaAgua(lx + f.off.X + onda.X, lz + f.off.Z + onda.Z, f.prof + f.off.Y, z.z0 and z.x0, z.z0)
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
					if not longe then extra = Peixes.nadar(f.ossos, t + f.fase, 1, f.esp) end
					f.m:PivotTo(extra and cf * extra or cf)
				end
			end
		end
	end
end)

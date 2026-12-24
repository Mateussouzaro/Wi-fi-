-- Runs EfeitosCarro.client (the real script, in the mock) through four scenes on the asphalt next to the Encontro
-- and prints what tests/render_efeitos.js needs to draw them, as one JSON line starting with "CENAS ":
--   deriva   a Sora GT drifting in a circle: tyre smoke and the skid marks it leaves
--   turbo    a Mistral W16 (quad exhaust, biturbo, stage 3) flat out at 93 % of its top speed: flames, heat, sparks
--   estouro  the same car lifting off at 140 studs/s: the backfire flash and spark burst
--   lado     three cars held in place side by side at 93 % of top speed: no turbo, turbo, biturbo
-- Per emitter: its settings and, at every update, where its attachment was, whether it emitted and how much; the
-- Emit() bursts; the car parts and the skid marks at the moment of the picture; the camera.
-- node tests/run_t.js tests/dump_efeitos.lua > efeitos.txt   (after luau2lua.py and fixture_carros.py)
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local ss = game:GetService("ServerStorage")
local shared_ = Instance.new("Folder")
shared_.Name = "Shared"
shared_.Parent = rs
for _, n in ipairs({ "Palette", "CarCatalog", "CarPaint", "CarGeometry", "ImagensLivro", "Pecas", "PecasCarro", "Aparencia", "EfeitosCarro" }) do
	MODULE(shared_, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
local models = Instance.new("Folder")
models.Name = "CarModels"
models.Parent = rs
dofile(L .. "carmodels.lua")(models)
local mods = Instance.new("Folder")
mods.Name = "Modules"
mods.Parent = ss
MODULE(mods, "CarBuilder", L .. "ServerStorage/Modules/CarBuilder.lua")
MODULE(mods, "MapBuilder", L .. "ServerStorage/Modules/MapBuilder.lua")
local CarBuilder = require(mods.CarBuilder)
local CarCatalog = require(shared_.CarCatalog)
local CarGeometry = require(shared_.CarGeometry)
local C = require(mods.MapBuilder).CLEARVIEW_MEET
local G = C.Y -- the mall lot is flat at the Encontro's height (tests/cena_mapa.py)

local players = game:GetService("Players")
local eu = Instance.new("Player")
eu.UserId = 1
eu.Parent = players
players.LocalPlayer = eu
local cam = Instance.new("Camera")
cam.CFrame = CFrame.new(C.X + 170, G + 40, C.Z + 60)
workspace.CurrentCamera = cam
UserSettings = function()
	return { GetService = function() return { SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel10 } end }
end
workspace.Raycast = function(_, o, d)
	if o.Y > G and o.Y + d.Y <= G then
		return { Position = Vector3.new(o.X, G, o.Z), Normal = Vector3.new(0, 1, 0) }
	end
	return nil
end
local carros = Instance.new("Folder")
carros.Name = "Cars"
carros.Parent = workspace

local function carro(id, pecas, x, z)
	local def = CarCatalog.byId[id]
	local m, seat = CarBuilder.build(def, CFrame.new(C.X + x, G + CarGeometry[def.model].radius + 0.3, C.Z + z), nil, pecas)
	m:SetAttribute("OwnerUserId", 2)
	seat:SetAttribute("OwnerUserId", 2)
	seat.ThrottleFloat = 0
	m.Parent = carros
	return m, seat
end

shared = {}
local scr = Instance.new("LocalScript")
scr:SetAttribute("Teste", true)
RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/EfeitosCarro.lua", scr)
local K = shared.EfeitosTeste
local function S() return K.estado() end

-- ---------------------------------------------------------------- JSON
local function num(x) return string.format("%.4f", x) end
local json
local function lista(t)
	local out = {}
	for i, v in ipairs(t) do out[i] = json(v) end
	return "[" .. table.concat(out, ",") .. "]"
end
json = function(v)
	local tv = type(v)
	if tv == "number" then return num(v) end
	if tv == "boolean" then return tostring(v) end
	if tv == "string" then return '"' .. v:gsub('[%c"\\]', " ") .. '"' end
	if tv == "table" then
		if v.__v3 then return "[" .. num(v.X) .. "," .. num(v.Y) .. "," .. num(v.Z) .. "]" end
		if v.__cf then return lista({ v:GetComponents() }) end
		if v.R and v.G and v.B and not v.__type then return lista({ v.R, v.G, v.B }) end
		if #v > 0 or next(v) == nil then return lista(v) end
		local out = {}
		for k, x in pairs(v) do table.insert(out, '"' .. k .. '":' .. json(x)) end
		table.sort(out)
		return "{" .. table.concat(out, ",") .. "}"
	end
	return "null"
end

-- settings of a ParticleEmitter as the render wants them (the mock keeps NumberSequence & co. as their arguments)
local function nseq(s)
	local out = {}
	for _, k in ipairs(s.args[1]) do table.insert(out, { k.args[1], k.args[2] }) end
	return out
end
local function cseq(s)
	if s.args[2] then return { { 0, s.args[1] }, { 1, s.args[2] } } end
	local out = {}
	for _, k in ipairs(s.args[1]) do table.insert(out, { k.args[1], k.args[2] }) end
	return out
end
local function textura(e)
	for nome, id in pairs(S().texturas) do
		if id == e.Texture then return nome end
	end
	return "?"
end
local function ajustes(e)
	return {
		tex = textura(e), le = e.LightEmission or 0, vida = e.Lifetime.args, vel = e.Speed.args,
		espalha = e.SpreadAngle and { e.SpreadAngle.X, e.SpreadAngle.Y } or { 0, 0 },
		dir = tostring(e.EmissionDirection):gsub("^.*%.", ""), acel = e.Acceleration or Vector3.new(0, 0, 0),
		arrasto = e.Drag or 0, preso = e.LockedToPart == true, herda = e.VelocityInheritance or 0,
		paralelo = tostring(e.Orientation or ""):find("VelocityParallel") ~= nil,
		giro = e.Rotation and e.Rotation.args or { 0, 0 }, giroVel = e.RotSpeed and e.RotSpeed.args or { 0, 0 },
		cor = cseq(e.Color), transp = nseq(e.Transparency),
	}
end

-- ---------------------------------------------------------------- recording
local cenas = {}
local atual = nil
local ids = {}
local function idDe(e)
	if not ids[e] then
		ids[e] = #atual.emissores + 1
		local a = e.Parent
		table.insert(atual.emissores, { id = ids[e], nome = e.Name, aj = ajustes(e), amostras = {} })
		-- bursts (estouro) are recorded too
		rawget(e, "_p").Emit = function(_, n)
			if atual then table.insert(atual.rajadas, { t = atual.t, id = ids[e], n = n }) end
		end
		local _ = a
	end
	return ids[e]
end
local function emissoresDe(c)
	local t = {}
	for _, r in ipairs(c.rodas) do table.insert(t, r.emissor) end
	for _, s in ipairs(c.saidas) do
		table.insert(t, s.chama)
		if s.nucleo then table.insert(t, s.nucleo) end
		table.insert(t, s.clarao)
		table.insert(t, s.faisca)
	end
	if c.calor then table.insert(t, c.calor) end
	return t
end
local function comecar(nome, modelos)
	ids = {}
	atual = { nome = nome, t = 0, emissores = {}, rajadas = {}, modelos = modelos }
	cenas[nome] = atual
	for _, m in ipairs(modelos) do
		local c = S().carros[m]
		if c and c.pronto then
			for _, e in ipairs(emissoresDe(c)) do idDe(e) end
		end
	end
end
local function gravar()
	for _, m in ipairs(atual.modelos) do
		local c = S().carros[m]
		if c and c.pronto then
			local vel = c.assento.AssemblyLinearVelocity
			for _, e in ipairs(emissoresDe(c)) do
				local a = e.Parent
				local cf = a.Parent.CFrame * a.CFrame
				table.insert(atual.emissores[idDe(e)].amostras, { t = atual.t, cf = cf, on = e.Enabled == true, taxa = e.Rate or 0, tam = nseq(e.Size), v = vel })
			end
		end
	end
end
local function passo(dt)
	K.passo(dt)
	atual.t = atual.t + dt
	gravar()
end
-- the car's visible parts (meshes as their boxes) and its physical wheels as tyres
local function pecas(m)
	local out = {}
	local function dentro(d, nome)
		local p = d.Parent
		while p and p ~= m do
			if p.Name:find(nome) then return true end
			p = p.Parent
		end
		return false
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			local roda = d.Name:find("^Wheel") ~= nil
			if roda or (d.Transparency < 1 and not dentro(d, "^Roda_")) then
				local col = roda and Color3.fromRGB(26, 26, 28) or d.Color
				table.insert(out, {
					cf = d.CFrame, s = d.Size, c = { math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5) },
					t = roda and 0 or d.Transparency, neon = d.Material == Enum.Material.Neon,
					forma = (d.ClassName == "Part" and tostring(d.Shape):gsub("^.*%.", "")) or d.ClassName,
				})
				if roda then -- the rim
					table.insert(out, { cf = d.CFrame, s = Vector3.new(d.Size.X + 0.04, d.Size.Y * 0.62, d.Size.Z * 0.62), c = { 190, 192, 198 }, t = 0, neon = false, forma = "Cylinder" })
				end
			end
		end
	end
	return out
end
local function marcas()
	local out = {}
	for _, rec in ipairs(S().marcas:cada()) do
		local p = rec.parte
		local d = p:FindFirstChild("Textura")
		table.insert(out, { cf = p.CFrame, s = p.Size, tr = d and d.Transparency or p.Transparency, tex = d ~= nil })
	end
	return out
end
-- only the drift scene keeps its skid marks: the later scenes happen within their 6 s life, elsewhere on the lot
local function fechar(camPos, camAlvo, fov, comMarcas)
	atual.pecas = {}
	for _, m in ipairs(atual.modelos) do
		for _, p in ipairs(pecas(m)) do table.insert(atual.pecas, p) end
	end
	atual.marcas = comMarcas and marcas() or {}
	atual.camera = { pos = camPos, alvo = camAlvo, fov = fov }
	atual.modelos = nil
	atual = nil
end
local function por(m, seat, pos, yaw, v, t)
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw), 0))
	seat.AssemblyLinearVelocity = v
	seat.ThrottleFloat = t
end

-- ================================================================ deriva: Sora GT em círculo, 38° de lado
do
	local m, seat = carro("marlin_rs", { escape = "duplo" }, 210, 0)
	local P = Vector3.new(C.X + 170, seat.Position.Y, C.Z) -- centre of the circle
	local R, v, slip = 38, 60, 38
	local ang = -0.6
	local function mover(dt)
		ang = ang + dt * v / R
		local pos = P + Vector3.new(math.cos(ang) * R, 0, -math.sin(ang) * R)
		local dir = Vector3.new(-math.sin(ang), 0, -math.cos(ang))
		local yaw = math.deg(math.atan2(-dir.X, -dir.Z)) + slip
		por(m, seat, pos, yaw, dir * v, 0.7)
	end
	mover(0)
	K.passo(1 / 30) -- the car is seen and prepared
	comecar("deriva", { m })
	for _ = 1, 105 do
		mover(1 / 30)
		passo(1 / 30)
	end
	local cf = seat.CFrame
	local alvo = cf.Position + Vector3.new(-10, -1, 3)
	fechar(cf.Position + Vector3.new(19, 9.5, 30), alvo, 55, true)
	m:Destroy()
	K.passo(1 / 30)
end

-- ================================================================ turbo: Mistral W16 biturbo a 93 %
local M, sM = carro("mistral_w16", { escape = "quadruplo", turbo = "biturbo", motor = "estagio3" }, 215, -200)
do
	cam.CFrame = CFrame.new(C.X + 240, G + 20, C.Z - 100)
	local top = sM:GetAttribute("TopSpeed")
	local z = -200 -- ~280 studs in the 0.93 s below: it ends on the lot's asphalt (z < +180)
	local function mover(dt)
		z = z + dt * top * 0.93
		por(M, sM, Vector3.new(C.X + 215, sM.Position.Y, C.Z + z), 180, Vector3.new(0, 0, top * 0.93), 1) -- going +Z
		cam.CFrame = CFrame.new(C.X + 240, G + 20, C.Z + z - 40)
	end
	mover(0)
	for _ = 1, 4 do -- up to speed (not recorded)
		mover(1 / 30)
		K.passo(1 / 30)
	end
	comecar("turbo", { M })
	for _ = 1, 24 do
		mover(1 / 30)
		passo(1 / 30)
	end
	local p = sM.Position
	fechar(p + Vector3.new(-11, 4.5, -26), p + Vector3.new(0, -0.2, -7), 46)
end

-- ================================================================ estouro: tirando o pé a 140
do
	local z = -120
	local vel = 140
	local function mover(dt, t)
		z = z + dt * vel
		por(M, sM, Vector3.new(C.X + 215, sM.Position.Y, C.Z + z), 180, Vector3.new(0, 0, vel), t)
		cam.CFrame = CFrame.new(C.X + 240, G + 20, C.Z + z - 40)
	end
	mover(0, 1)
	for _ = 1, 30 do
		mover(1 / 30, 1)
		K.passo(1 / 30)
	end
	comecar("estouro", { M })
	for _ = 1, 12 do
		mover(1 / 60, 1)
		passo(1 / 60)
	end
	mover(1 / 60, 0) -- lifts off: the burst comes out in this frame
	passo(1 / 60)
	mover(1 / 60, 0) -- the picture is one frame later, while the flash (0.07-0.12 s) is still bright
	passo(1 / 60)
	local p = sM.Position
	fechar(p + Vector3.new(-10, 3.8, -22), p + Vector3.new(0, -0.3, -8), 46)
	M:Destroy()
	K.passo(1 / 30)
end

-- ================================================================ lado a lado: sem turbo, turbo, biturbo
-- (all three with the Oficina's tips, which stick out of the body: a factory tip sits inside the body mesh, and the
-- render draws a mesh as its bounding box, which would hide that flame)
do
	local lineup = {
		{ carro("solaris_gt", { escape = "duplo" }, 150, -95) },
		{ carro("pontis_g8", { escape = "duplo", turbo = "turbo" }, 162, -95) },
		{ carro("mistral_w16", { escape = "quadruplo", turbo = "biturbo" }, 174, -95) },
	}
	cam.CFrame = CFrame.new(C.X + 162, G + 15, C.Z - 50)
	local modelos = {}
	local function segurar()
		for i, par in ipairs(lineup) do
			local m, seat = par[1], par[2]
			local top = seat:GetAttribute("TopSpeed")
			por(m, seat, Vector3.new(C.X + 138 + 12 * i, seat.Position.Y, C.Z - 95), 180, Vector3.new(0, 0, top * 0.93), 1)
		end
	end
	for _, par in ipairs(lineup) do table.insert(modelos, par[1]) end
	segurar()
	for _ = 1, 20 do
		segurar()
		K.passo(1 / 30)
	end
	comecar("lado", modelos)
	for _ = 1, 12 do
		segurar()
		passo(1 / 30)
	end
	local meio = Vector3.new(C.X + 162, G, C.Z - 95)
	fechar(meio + Vector3.new(-12, 5, -28), meio + Vector3.new(2, 1.2, 0), 50)
end

print("CENAS " .. json({ centro = C, chao = G, cenas = cenas }))

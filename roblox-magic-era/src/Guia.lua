-- Guia (ModuleScript under the client LocalScript): the golden arrow.
-- Points to where the player should go: the Temple of the Grimoire while they have no grimoire,
-- then the goal of the current mission (the wolves' field, the next sleeping obelisk, the black
-- altar...). An arrow on the ground in front of the character turns towards the goal, a column of
-- light marks the goal from far away and the HUD shows its name and distance.
-- It also makes the small grimoires of the temple circle the giant book.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
local V = Vector3.new
local CF = CFrame.new
local plr = Players.LocalPlayer

local M = {}
M.ligado = true
local ctx = nil -- { estado() -> E, rotulo(texto or nil) }
local seta, farol, pasta = nil, nil, nil
local farolPos, farolBase = nil, 0
local raioParams = RaycastParams.new()
raioParams.FilterType = Enum.RaycastFilterType.Exclude
local OURO = Color3.fromRGB(255, 205, 80)

local function parte(tam, cor, forma)
	local p = Instance.new("Part")
	p.Size = tam
	p.Color = cor
	p.Material = Enum.Material.Neon
	if forma then p.Shape = forma end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

-- the arrow: a shaft and a chevron head (two bars meeting at the tip), lying flat, pointing along -Z
local function criarSeta()
	local m = Instance.new("Model")
	m.Name = "SetaGuia"
	local haste = parte(V(1.3, 0.3, 5), OURO)
	haste.Name = "Haste"
	haste.Parent = m
	for _, s in ipairs({ -1, 1 }) do
		local b = parte(V(1.3, 0.3, 4), OURO)
		b.Name = "Ponta"
		b:SetAttribute("Lado", s)
		b.Parent = m
	end
	m.Parent = pasta
	return m
end
local PONTA = CF(0, 0, -3.2) -- the tip
local ANG = math.rad(40)
local function posicionarSeta(cf)
	for _, p in ipairs(seta:GetChildren()) do
		if p.Name == "Haste" then
			p.CFrame = cf * CF(0, 0, -0.6)
		else
			local s = p:GetAttribute("Lado")
			-- from the tip, back and out at 40 degrees
			p.CFrame = cf * PONTA * CF(s * math.sin(ANG) * 2, 0, math.cos(ANG) * 2) * CFrame.Angles(0, ANG * s, 0)
		end
	end
end

local function criarFarol()
	local f = parte(V(220, 3, 3), OURO, Enum.PartType.Cylinder)
	f.Name = "FarolGuia"
	f.Transparency = 0.6
	f.Parent = pasta
	return f
end

local function maisPerto(lista, de)
	local melhor, md = nil, math.huge
	for _, x in ipairs(lista) do
		local d = (V(x.p.X, 0, x.p.Z) - V(de.X, 0, de.Z)).Magnitude
		if d < md then melhor, md = x, d end
	end
	return melhor
end

-- where to go now: returns (position, name) or nil
function M.alvo(E, de)
	if not E then return nil end
	if not E.atributo then
		local p = workspace:GetAttribute("TemploPos") or V(C.TEMPLO[1], 5, C.TEMPLO[2])
		return p, "Templo do Grimório", true
	end
	local m = E.missao
	if not m then return nil end
	if m.tipo == "matar" then
		-- a living enemy of the mission nearby: point at it (they stand on open ground)
		local pasta = workspace:FindFirstChild("Inimigos")
		if pasta then
			local perto, pd = nil, 260
			for _, e in ipairs(pasta:GetChildren()) do
				local tipo = e:GetAttribute("Tipo")
				local r = e:FindFirstChild("HumanoidRootPart")
				if r and tipo and (m.alvo == "qualquer" or tipo == m.alvo) then
					local d = (V(r.Position.X, 0, r.Position.Z) - V(de.X, 0, de.Z)).Magnitude
					if d < pd then perto, pd = e, d end
				end
			end
			if perto then
				local r = perto.HumanoidRootPart
				return r.Position, C.INIMIGOS[perto:GetAttribute("Tipo")].nome
			end
		end
		local lista = {}
		for _, z in ipairs(C.ZONAS) do
			if m.alvo == "qualquer" or z.tipo == m.alvo then
				table.insert(lista, { p = V(z.centro[1], 8, z.centro[2]), nome = C.INIMIGOS[z.tipo].nome })
			end
		end
		local z = maisPerto(lista, de)
		if z then return z.p, z.nome end
	elseif m.tipo == "obeliscos" then
		local lista = {}
		for _, o in ipairs(C.OBELISCOS) do
			if not (E.obeliscos and E.obeliscos[o.id]) then table.insert(lista, { p = V(o.pos[1], 8, o.pos[2]), nome = "Obelisco — " .. o.nome }) end
		end
		local o = maisPerto(lista, de)
		if o then return o.p, o.nome end
	elseif m.tipo == "coletar" then
		return V(C.ALTAR_NEGRO[1], 8, C.ALTAR_NEGRO[2]), "Altar do Grimório Negro"
	end
	return nil
end

function M.passo(agora0)
	local E = ctx.estado()
	local ch = plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local alvo, nome, chegada = nil, nil, false
	if hrp then alvo, nome, chegada = M.alvo(E, hrp.Position) end
	if hrp then
		local fora = { ch }
		for _, o in ipairs({ pasta, workspace:FindFirstChild("Inimigos") }) do table.insert(fora, o) end
		raioParams.FilterDescendantsInstances = fora
	end
	if not M.ligado or not alvo or not hrp then
		seta.Parent = nil
		farol.Parent = nil
		if E and E.atributo and E.missao and E.missao.tipo == "magias" then
			ctx.rotulo("✨ Use os botões de magia (" .. E.missao.prog .. "/" .. E.missao.qtd .. ")")
		else
			ctx.rotulo(nil)
		end
		return
	end
	local d = V(alvo.X - hrp.Position.X, 0, alvo.Z - hrp.Position.Z)
	local dist = d.Magnitude
	ctx.rotulo("» " .. nome .. " · " .. math.floor(dist / 3.3) .. " m" .. (chegada and dist < 22 and "  (toque no pedestal)" or ""))
	-- the beam of light stands on the first thing at the target (never inside a rock), and only from afar
	if dist > 45 then
		farol.Parent = pasta
		if not farolPos or (farolPos - alvo).Magnitude > 4 then
			farolPos = alvo
			local hit = workspace:Raycast(V(alvo.X, alvo.Y + 260, alvo.Z), V(0, -400, 0), raioParams)
			farolBase = hit and hit.Position.Y or alvo.Y
		end
		farol.CFrame = CF(alvo.X, farolBase + 110, alvo.Z) * CFrame.Angles(0, 0, math.rad(90))
	else
		farol.Parent = nil
	end
	if dist < 14 then
		seta.Parent = nil
		return
	end
	seta.Parent = pasta
	local dir = d.Unit
	local pe = hrp.Position - V(0, 2.6, 0) + dir * 8 + V(0, math.sin(agora0 * 4) * 0.25, 0)
	posicionarSeta(CF(pe, pe + dir))
end

-- the temple's small grimoires circle the giant book
local function orbitar(agora0)
	local cen = workspace:FindFirstChild("Cenario")
	local t = cen and cen:FindFirstChild("TemploDoGrimorio")
	local c = t and t:GetAttribute("Centro")
	if not c then return end
	for _, b in ipairs(t:GetChildren()) do
		local i = b.Name == "LivroOrbita" and b:GetAttribute("Indice")
		if i then
			local a = i / 10 * math.pi * 2 + agora0 * 0.6
			local p = c + V(math.cos(a) * 6.5, math.sin(agora0 * 1.7 + i) * 0.8 + (i % 3) * 0.9 - 1, math.sin(a) * 6.5)
			b.CFrame = CF(p, c) * CFrame.Angles(0, math.rad(90), math.sin(agora0 + i) * 0.3)
		end
	end
end

function M.iniciar(c)
	ctx = c
	pasta = Instance.new("Folder")
	pasta.Name = "Guia"
	pasta.Parent = workspace
	seta = criarSeta()
	farol = criarFarol()
	local acum = 0
	RunService.RenderStepped:Connect(function(dt)
		local agora0 = os.clock()
		acum = acum + dt
		orbitar(agora0)
		if seta.Parent or acum > 0.15 then
			acum = 0
			local ok, err = pcall(M.passo, agora0)
			if not ok then warn("guia: " .. tostring(err)) end
		end
	end)
end

return M

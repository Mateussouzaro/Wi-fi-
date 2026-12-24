-- Cidade (LocalScript): brings the Hong Kong city to life on each client.
-- Moves the taxis, buses, trams and boats in workspace.Transito along their routes
-- (all clients use the server clock, so everyone sees the traffic in the same place),
-- runs the traffic lights and the colour-changing neon crown.
-- Route attributes (set by the server): Rota "x,z;x,z;..." (or "x,z,y;..." for routes that go
-- up and down, like the Ponte Solaris), Vel (studs/s), Fase (0-1), Faixa (lane offset to the
-- LEFT of the direction: Hong Kong drives on the left), Y (height), VaiVem (back and forth
-- instead of a loop), Anda (a walking person: steps bounce), Voa (a gliding bird).
-- Also animates the car park's elevator cabin and the entry/exit barriers.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local camera = workspace.CurrentCamera
local player = Players.LocalPlayer
local trafficFolder = nil

local function parse(str)
	local pts = {}
	for chunk in string.gmatch(str or "", "[^;]+") do
		local n = {}
		for v in string.gmatch(chunk, "[%-%d%.]+") do table.insert(n, tonumber(v)) end
		if n[1] and n[2] then table.insert(pts, Vector3.new(n[1], n[3] or 0, n[2])) end
	end
	return pts
end

-- shift a polyline to the left of its direction (miter at the corners)
local function offsetPath(pts, d, closed)
	if d == 0 then return pts end
	local n = #pts
	local function left(a, b)
		local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Unit
		return Vector3.new(dir.Z, 0, -dir.X)
	end
	local out = {}
	for i = 1, n do
		local prev = pts[i - 1] or (closed and pts[n] or nil)
		local nxt = pts[i + 1] or (closed and pts[1] or nil)
		local lIn = prev and left(prev, pts[i]) or nil
		local lOut = nxt and left(pts[i], nxt) or nil
		local off
		if lIn and lOut then
			local m = lIn + lOut
			local dot = math.max(0.2, m.Unit:Dot(lOut))
			off = m.Unit * (d / dot)
		else
			off = (lIn or lOut) * d
		end
		out[i] = pts[i] + off
	end
	return out
end

-- a route turned into segments with cumulative length
local function build(pts, closed, pingpong)
	local seq = {}
	for _, p in ipairs(pts) do table.insert(seq, p) end
	if pingpong then
		for i = #pts - 1, 1, -1 do table.insert(seq, pts[i]) end
	elseif closed then
		table.insert(seq, pts[1])
	end
	local cum, total = { 0 }, 0
	for i = 2, #seq do
		total = total + (seq[i] - seq[i - 1]).Magnitude
		cum[i] = total
	end
	return { pts = seq, cum = cum, total = total }
end

local function pointAt(r, s)
	s = s % r.total
	local pts, cum = r.pts, r.cum
	local lo, hi = 1, #pts
	while hi - lo > 1 do
		local mid = math.floor((lo + hi) / 2)
		if cum[mid] <= s then lo = mid else hi = mid end
	end
	local segLen = cum[hi] - cum[lo]
	local t = segLen > 0 and (s - cum[lo]) / segLen or 0
	return pts[lo]:Lerp(pts[hi], t)
end

local movers = {}
local function register(m)
	if movers[m] or not m:IsA("Model") or not m:GetAttribute("Rota") then return end
	local raw = parse(m:GetAttribute("Rota"))
	if #raw < 2 then return end
	local pingpong = m:GetAttribute("VaiVem") == true
	local lane = m:GetAttribute("Faixa") or 0
	local route = build(offsetPath(raw, lane, not pingpong), not pingpong, pingpong)
	movers[m] = {
		route = route,
		vel = m:GetAttribute("Vel") or 40,
		fase = m:GetAttribute("Fase") or 0,
		y = (m:GetAttribute("Y") or 0) + 0.25,
		frame = math.random(0, 14),
		anda = m:GetAttribute("Anda") == true,
		voa = m:GetAttribute("Voa") == true,
	}
end

-- where a mover is at a given time (pure, used by the tests too)
local function placeAt(mv, now)
	local s = now * mv.vel + mv.fase * mv.route.total
	local p = pointAt(mv.route, s)
	local ahead = pointAt(mv.route, s + 7)
	local dir = ahead - p
	if Vector3.new(dir.X, 0, dir.Z).Magnitude < 0.01 then dir = Vector3.new(0, 0, -1) end
	local pos = p + Vector3.new(0, mv.y, 0)
	if mv.anda then
		-- steps: a small bounce and sway
		pos = pos + Vector3.new(0, math.abs(math.sin(now * 7 + mv.fase * 20)) * 0.3, 0)
	elseif mv.voa then
		pos = pos + Vector3.new(0, math.sin(now * 0.9 + mv.fase * 10) * 2, 0)
	end
	-- on the bridge ramps the vehicle pitches with the road (routes with heights)
	local cf = CFrame.lookAt(pos, pos + dir)
	if mv.voa then cf = cf * CFrame.Angles(0, 0, math.sin(now * 0.7 + mv.fase * 6) * 0.25) end
	return cf
end

task.spawn(function()
	local folder = workspace:WaitForChild("Transito", 60)
	if not folder then return end
	trafficFolder = folder
	for _, m in ipairs(folder:GetChildren()) do register(m) end
	folder.ChildAdded:Connect(register)
	folder.ChildRemoved:Connect(function(m) movers[m] = nil end)
end)

-- traffic lights and the neon crown (looked up once the map has arrived)
local lights, crowns = {}, {}
local elevators, gates = {}, {}
local machineSeen = setmetatable({}, { __mode = "k" })
local function addMachine(d, tries)
	if machineSeen[d] then return end
	if (d.Name == "CabineElevador" or d.Name == "Cancela") and d:IsA("Model") and not (d.PrimaryPart or d:FindFirstChild("Braco")) then
		-- (streaming: the model can arrive a moment before its parts)
		if (tries or 0) < 10 then task.delay(1, function() addMachine(d, (tries or 0) + 1) end) end
		return
	end
	if d.Name == "CabineElevador" and d:IsA("Model") and d.PrimaryPart and d:GetAttribute("Base") then
		machineSeen[d] = true
		local lv = {}
		for v in string.gmatch(d:GetAttribute("Niveis") or "", "[%-%d%.]+") do table.insert(lv, tonumber(v)) end
		if #lv >= 2 then table.insert(elevators, { root = d.PrimaryPart, base = d:GetAttribute("Base"), lv = lv }) end
	elseif d.Name == "Cancela" and d:IsA("Model") and d:GetAttribute("Pivo") then
		local arm = d:FindFirstChild("Braco")
		if arm then
			machineSeen[d] = true
			table.insert(gates, { arm = arm, pivot = d:GetAttribute("Pivo"), dir = d:GetAttribute("Dir") or 1, len = d:GetAttribute("Comp") or 16, centre = d:GetAttribute("Centro"), a = 0 })
		end
	end
end
-- (with streaming the map arrives piece by piece: everything is picked up as it streams in;
-- pieces that stream out are dropped from the lists)
local function classify(d)
	if d.Name == "Semaforo" and d:IsA("BasePart") then
		table.insert(lights, { part = d, group = d:GetAttribute("Grupo") or "A" })
	elseif d.Name == "CoroaNeon" and d:IsA("BasePart") then
		table.insert(crowns, d)
	elseif d.Name == "CabineElevador" or d.Name == "Cancela" then
		addMachine(d)
	end
end
task.spawn(function()
	local mapa = workspace:WaitForChild("Mapa", 60)
	if not mapa then return end
	mapa.DescendantAdded:Connect(classify)
	for _, d in ipairs(mapa:GetDescendants()) do classify(d) end
end)
local function prune(list, alive)
	for i = #list, 1, -1 do
		if not alive(list[i]) then table.remove(list, i) end
	end
end
-- 24 s cycle: group A green 9 s, yellow 3 s, red 12 s; group B the opposite
local function lightState(group, t)
	local c = t % 24
	if group == "B" then c = (c + 12) % 24 end
	if c < 9 then return "g" elseif c < 12 then return "y" end
	return "r"
end
local lastLightUpdate = 0

-- elevator: visits the floors up and down (all clients follow the server clock)
local TRAVEL, DWELL = 3.5, 3
local function elevatorY(lv, t)
	local stops = {}
	for i = 1, #lv do table.insert(stops, i) end
	for i = #lv - 1, 2, -1 do table.insert(stops, i) end
	local leg = TRAVEL + DWELL
	local cycle = #stops * leg
	local u = t % cycle
	local i = math.floor(u / leg) + 1
	local from, to = lv[stops[i]], lv[stops[i % #stops + 1]]
	local w = u - (i - 1) * leg
	if w < DWELL then return from end
	local k = (w - DWELL) / TRAVEL
	return from + (to - from) * (0.5 - math.cos(k * math.pi) / 2)
end
-- barriers: open while someone (on foot or driving) is near the gate
local function gateTarget(g)
	if not g.centre then return 0 end
	for _, plr in ipairs(Players:GetPlayers()) do
		local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			local d = hrp.Position - g.centre
			if Vector3.new(d.X, 0, d.Z).Magnitude < 24 and math.abs(d.Y) < 10 then return 1 end
		end
	end
	return 0
end
local function gateCFrame(g)
	return g.pivot * CFrame.Angles(0, 0, g.dir * g.a * math.rad(84)) * CFrame.new(g.dir * g.len / 2, 0, 0)
end
local lastMachine = os.clock()

RunService.RenderStepped:Connect(function()
	local now = workspace:GetServerTimeNow()
	-- "Trânsito animado" switched off in the settings: hide the vehicles on this device
	local trafficOn = player == nil or player:GetAttribute("CfgTransito") ~= false
	if trafficFolder then
		local want = trafficOn and workspace or nil
		if trafficFolder.Parent ~= want then trafficFolder.Parent = want end
	end
	local camPos = camera.CFrame.Position
	for m, mv in pairs(movers) do
		if not trafficOn then
			-- nothing to move
		elseif m.Parent then
			mv.frame = mv.frame + 1
			local pivot = m:GetPivot().Position
			-- near vehicles move every frame, far ones a few times a second (phone CPU)
			if not mv.placed or (pivot - camPos).Magnitude < 650 or mv.frame % 15 == 0 then
				mv.placed = true
				local cf = placeAt(mv, now)
				local root = m.PrimaryPart
				if root and root.Anchored then
					-- one anchored root with everything welded to it: moving it moves the vehicle
					root.CFrame = cf * root.PivotOffset:Inverse()
				else
					m:PivotTo(cf)
				end
			end
		else
			movers[m] = nil
		end
	end
	-- car park machines
	local clk = os.clock()
	local dt = math.min(0.1, clk - lastMachine)
	lastMachine = clk
	for _, e in ipairs(elevators) do
		if e.root.Parent then e.root.CFrame = e.base + Vector3.new(0, elevatorY(e.lv, now), 0) end
	end
	prune(elevators, function(e) return e.root.Parent ~= nil end)
	prune(gates, function(g) return g.arm.Parent ~= nil end)
	for _, g in ipairs(gates) do
		local target = gateTarget(g)
		if g.a ~= target then
			g.a = target > g.a and math.min(target, g.a + dt * 1.4) or math.max(target, g.a - dt * 0.9)
			if g.arm.Parent then g.arm.CFrame = gateCFrame(g) end
		end
	end
	if now - lastLightUpdate > 0.25 then
		lastLightUpdate = now
		prune(lights, function(l) return l.part.Parent ~= nil end)
		prune(crowns, function(c) return c.Parent ~= nil end)
		for _, l in ipairs(lights) do
			local st = lightState(l.group, now)
			l.r = l.r or l.part:FindFirstChild("Vermelho")
			l.y = l.y or l.part:FindFirstChild("Amarelo")
			l.g = l.g or l.part:FindFirstChild("Verde")
			if l.r then l.r.Transparency = st == "r" and 0 or 0.75 end
			if l.y then l.y.Transparency = st == "y" and 0 or 0.75 end
			if l.g then l.g.Transparency = st == "g" and 0 or 0.75 end
		end
		for _, c in ipairs(crowns) do
			c.Color = Color3.fromHSV((now / 20) % 1, 0.7, 1)
		end
	end
end)

-- ---------------------------------------------------------------- car PULSE / DANCE
-- Cars with the attribute "Pulse" (set by the server, which also holds them still) bounce
-- here, on every client, with Catalogo.pulsoOffset. A player's car: its DriveSeat is
-- anchored and the body is welded to it, so moving the seat moves the body while the
-- wheels stay on the ground. A display car (every part anchored) moves as a whole.
-- A player lying/sitting on that car (PoseAncora linked to it) moves with it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalogo = require(ReplicatedStorage:WaitForChild("Catalogo"))
local pulsing = {} -- car -> state
local function pulseDelta(car)
	local st = pulsing[car]
	return st and st.delta or nil
end
local function scanPulse()
	local found = {}
	local function scan(folder)
		if not folder then return end
		for _, m in ipairs(folder:GetChildren()) do
			if m:IsA("Model") and m:GetAttribute("Pulse") then found[m] = true end
		end
	end
	scan(workspace)
	scan(workspace:FindFirstChild("Mapa"))
	for car in pairs(found) do
		if not pulsing[car] then
			local seat = car:FindFirstChild("DriveSeat")
			local base = car:GetAttribute("PulseBase")
			if seat and base then
				-- a display car has every part anchored: here, on this device only, its parts
				-- are welded to the seat and released, so moving the seat moves the whole car
				-- (one part per frame instead of hundreds: no stutter on phones)
				local welded = {}
				for _, p in ipairs(car:GetDescendants()) do
					if p:IsA("BasePart") and p ~= seat and p.Anchored then
						local w = Instance.new("WeldConstraint")
						w.Part0 = seat
						w.Part1 = p
						w.Parent = seat
						p.Anchored = false
						table.insert(welded, { p = p, w = w })
					end
				end
				local y1, y2 = Catalogo.extentAlong(car, Vector3.new(0, 1, 0))
				pulsing[car] = { seat = seat, base = base, welded = welded, H = y2 - y1, anchors = {} }
			end
		end
	end
	for car, st in pairs(pulsing) do
		if not found[car] then
			-- back to rest
			if car.Parent and st.seat.Parent then st.seat.CFrame = st.base end
			for _, e in ipairs(st.welded) do
				if e.p.Parent then e.p.Anchored = true end
				e.w:Destroy()
			end
			for a, cf in pairs(st.anchors) do if a.Parent then a.CFrame = cf end end
			pulsing[car] = nil
		end
	end
end
task.spawn(function()
	while true do
		pcall(scanPulse)
		task.wait(0.5)
	end
end)
-- bound at Camera+5: runs every frame before the Modo Cinema camera (Camera+10)
RunService:BindToRenderStep("PulsoCarros", Enum.RenderPriority.Camera.Value + 5, function()
	if next(pulsing) == nil then return end
	local now = workspace:GetServerTimeNow()
	for car, st in pairs(pulsing) do
		if car.Parent and st.seat.Parent then
			local mode = car:GetAttribute("Pulse")
			local off = Catalogo.pulsoOffset(mode, now - (car:GetAttribute("PulseT0") or now), st.H)
			local target = st.base * off
			st.delta = target * st.base:Inverse()
			st.seat.CFrame = target
			-- posed players on this car
			for _, plr in ipairs(Players:GetPlayers()) do
				local a = plr.Character and plr.Character:FindFirstChild("PoseAncora")
				local link = a and a:FindFirstChild("Carro")
				if link and link.Value == car then
					st.anchors[a] = st.anchors[a] or a.CFrame
					a.CFrame = st.delta * st.anchors[a]
				end
			end
		end
	end
end)

-- exposed for the offline tests
_G.CidadeTeste = { offsetPath = offsetPath, build = build, pointAt = pointAt, placeAt = placeAt, register = register, movers = movers, lightState = lightState, scanPulse = scanPulse, pulsing = pulsing, pulseDelta = pulseDelta, parse = parse, elevatorY = elevatorY, addMachine = addMachine, elevators = elevators, gates = gates, gateCFrame = gateCFrame }

-- Cinema (LocalScript): "🎬 Modo Cinema" — recreates the reference clip (17.5 s, 7 shots)
-- with the player's own avatar lying on the hood of the nearest car:
--   1 0.00-1.70  low ground wide shot from the front-left, sliding sideways
--   2 1.70-3.97  front 3/4 at eye level, slow push-in
--   3 3.97-6.27  overhead on the hood (windscreen at the top of the screen)
--   4 6.27-8.60  straight behind, low, pushing in
--   5 8.60-10.90 side, at ground level, tracking along the car
--   6 10.90-13.43 low rear 3/4 with a tilted (dutch) camera
--   7 13.43-17.47 same framing, screen dimmed to ~24 % with the game logo and the
--                 player's @name in the middle (the reference shows a creator's tag there)
-- Hard cuts between shots, smooth sine movement inside each one. Shots are written in the
-- car's own frame (F forward, R right, U up; L/W/H its length, width and height), so they
-- fit any car. Started from the 😎 menu through the local BindableEvent "CinemaEvento".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Catalogo = require(ReplicatedStorage:WaitForChild("Catalogo"))

-- ---------------------------------------------------------------- the timeline (pure, tested)
local CUTS = { 0, 1.70, 3.967, 6.267, 8.60, 10.90, 13.433, 17.467 }
local DIM = 0.24 -- black overlay transparency: 24 % of the image shows through (reference luma 160 → 39)

local function ease(a)
	return 0.5 - 0.5 * math.cos(math.pi * math.clamp(a, 0, 1))
end

-- k = car frame { c (ground centre), f, r, u, L, W, H }
local function shotAt(t, k)
	local c, f, r, u, L, H = k.c, k.f, k.r, k.u, k.L, k.H
	local hood = c + f * (L * 0.24) + u * (k.hoodY and (k.hoodY - c.Y + 0.6) or H * 0.75)
	local mid = c + u * (H * 0.45)
	local shot = #CUTS - 1
	for i = 1, #CUTS - 1 do
		if t < CUTS[i + 1] then shot = i break end
	end
	local a = ease((t - CUTS[shot]) / (CUTS[shot + 1] - CUTS[shot]))
	local function lerp(p, q) return p:Lerp(q, a) end
	local pos, look, up, fov, roll, dim = nil, mid, u, 50, 0, 1
	if shot == 1 then
		pos = lerp(c + f * (3.4 * L) - r * (1.25 * L) + u * 1.4, c + f * (3.4 * L) - r * (1.6 * L) + u * 1.4)
		look = mid
		fov = 40
	elseif shot == 2 then
		pos = lerp(c + f * (1.55 * L) - r * (0.75 * L) + u * (H + 4), c + f * (1.4 * L) - r * (0.62 * L) + u * (H + 4.4))
		look = lerp(hood - r * 1.5, hood)
		fov = 55
	elseif shot == 3 then
		pos = lerp(hood + f * (0.32 * L) + u * (1.05 * L) - r * 0.8, hood + f * (0.26 * L) + u * (0.85 * L) + r * 0.4)
		look = hood
		up = -f -- the windscreen is at the top of the screen, the bumper at the bottom
		fov = 50
	elseif shot == 4 then
		pos = lerp(c - f * (1.45 * L) + u * 2.2, c - f * (1.15 * L) + u * 2.4)
		look = c + u * (H * 0.55)
		fov = 45
	elseif shot == 5 then
		local along = lerp(f * (0.25 * L), f * (-0.25 * L))
		pos = c - r * (2.7 * L) + along + u * 1.2
		look = c + along + u * (H * 0.5)
		fov = 50
	else
		-- shots 6 and 7: low rear-right 3/4, tilted; 7 holds the end of 6 and dims the screen
		local a6 = shot == 6 and a or 1
		pos = (c - f * (1.85 * L) + r * (1.35 * L) + u * 0.9):Lerp(c - f * (1.65 * L) + r * (1.2 * L) + u * 1.0, a6)
		look = c + u * (H * 0.6)
		roll = math.rad(-12)
		fov = 52
		if shot == 7 then dim = DIM end
	end
	-- the reference was filmed in portrait (9:16); on a landscape phone the same distance
	-- makes the car look tiny, so the camera comes closer (k.m, 1 = portrait)
	if k.m and k.m ~= 1 and shot ~= 3 then
		local scaled = look + (pos - look) * k.m
		-- never closer than ~one car length from the centre (shot 4 is already close)
		local flat = Vector3.new(scaled.X - c.X, 0, scaled.Z - c.Z)
		local minD = 0.95 * L
		if flat.Magnitude < minD and flat.Magnitude > 0.01 then
			scaled = Vector3.new(c.X, scaled.Y, c.Z) + flat.Unit * minD
		end
		pos = scaled
	end
	local cf = CFrame.lookAt(pos, look, up) * CFrame.Angles(0, 0, roll)
	return cf, fov, dim, shot
end

-- ---------------------------------------------------------------- the car around the player
local function extentAlong(m, axis)
	local lo, hi = math.huge, -math.huge
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local cf = p.CFrame
			local half = 0.5 * (math.abs(cf.RightVector:Dot(axis)) * p.Size.X + math.abs(cf.UpVector:Dot(axis)) * p.Size.Y + math.abs(cf.LookVector:Dot(axis)) * p.Size.Z)
			local d = p.Position:Dot(axis)
			lo = math.min(lo, d - half)
			hi = math.max(hi, d + half)
		end
	end
	return lo, hi
end
local function carFrame(m)
	-- same frame as the server's poses (longest side, hood height from the car's height)
	if m:FindFirstChild("DriveSeat") then return Catalogo.quadroDoCarro(m) end
	local seat = nil
	if not seat then return nil end
	local f = Vector3.new(seat.CFrame.LookVector.X, 0, seat.CFrame.LookVector.Z).Unit
	local u = Vector3.new(0, 1, 0)
	local r = f:Cross(u)
	local f1, f2 = extentAlong(m, f)
	local r1, r2 = extentAlong(m, r)
	local y1, y2 = extentAlong(m, u)
	local c = f * ((f1 + f2) / 2) + r * ((r1 + r2) / 2) + u * y1
	return { c = c, f = f, r = r, u = u, L = f2 - f1, W = r2 - r1, H = y2 - y1 }
end
local function nearestCar(pos, maxDist)
	local best, bd = nil, maxDist
	local function scan(folder)
		if not folder then return end
		for _, m in ipairs(folder:GetChildren()) do
			if m:IsA("Model") and m:FindFirstChild("DriveSeat") and not m:GetAttribute("Giro") then
				local d = (m:GetPivot().Position - pos).Magnitude
				if d < bd then best, bd = m, d end
			end
		end
	end
	scan(workspace)
	scan(workspace:FindFirstChild("Mapa"))
	return best
end

-- ---------------------------------------------------------------- overlay (dim + logo)
local gui = Instance.new("ScreenGui")
gui.Name = "Cinema"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 50
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")
local shade = Instance.new("Frame")
shade.Size = UDim2.new(1, 0, 1, 0)
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 1
shade.BorderSizePixel = 0
shade.Parent = gui
local logo = Instance.new("TextLabel")
logo.Size = UDim2.new(0, 360, 0, 60)
logo.Position = UDim2.new(0.5, -180, 0.5, -46)
logo.BackgroundTransparency = 1
logo.Text = "PORTO SOLARIS"
logo.Font = Enum.Font.GothamBlack
logo.TextSize = 40
logo.TextColor3 = Color3.new(1, 1, 1)
logo.Visible = false
logo.Parent = gui
local tag = logo:Clone()
tag.Size = UDim2.new(0, 360, 0, 26)
tag.Position = UDim2.new(0.5, -180, 0.5, 14)
tag.Font = Enum.Font.GothamBold
tag.TextSize = 18
tag.TextColor3 = Color3.fromRGB(255, 200, 60)
tag.Parent = gui
local skip = Instance.new("TextButton")
skip.Size = UDim2.new(0, 90, 0, 32)
skip.Position = UDim2.new(1, -104, 1, -46)
skip.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
skip.BackgroundTransparency = 0.4
skip.Text = "✕ Parar"
skip.TextColor3 = Color3.new(1, 1, 1)
skip.Font = Enum.Font.GothamBold
skip.TextSize = 14
skip.Parent = gui
Instance.new("UICorner", skip).CornerRadius = UDim.new(0, 10)

-- ---------------------------------------------------------------- run
local running = false
local stopFlag = false
skip.MouseButton1Click:Connect(function() stopFlag = true end)

local controls = nil
task.spawn(function()
	pcall(function() controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls() end)
end)

local msgGui = Instance.new("ScreenGui")
msgGui.Name = "CinemaAviso"
msgGui.ResetOnSpawn = false
msgGui.DisplayOrder = 49
msgGui.Parent = player.PlayerGui
local msg = Instance.new("TextLabel")
msg.Size = UDim2.new(0, 380, 0, 40)
msg.Position = UDim2.new(0.5, -190, 0, 70)
msg.BackgroundColor3 = Color3.fromRGB(14, 15, 18)
msg.BackgroundTransparency = 0.1
msg.TextColor3 = Color3.fromRGB(255, 200, 60)
msg.Font = Enum.Font.GothamBold
msg.TextSize = 15
msg.Visible = false
msg.Parent = msgGui
Instance.new("UICorner", msg).CornerRadius = UDim.new(0, 20)
local msgId = 0
local function notify(text)
	msgId = msgId + 1
	local my = msgId
	msg.Text = text
	msg.Visible = true
	task.delay(3, function() if msgId == my then msg.Visible = false end end)
end

local function play(pulseMode)
	pulseMode = (pulseMode == "dance") and "dance" or "pulse"
	if running then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local car = nearestCar(hrp.Position, 30)
	if not car then
		notify("🎬 Chegue perto de um carro para o Modo Cinema")
		return false
	end
	local k = carFrame(car)
	if not k then return false end
	running, stopFlag = true, false
	-- lie on the hood (server places the avatar; PosesCarro bends it)
	local pose = ReplicatedStorage:FindFirstChild("Pose")
	if pose and char:GetAttribute("Pose") ~= "deitar" then
		pose:FireServer("deitar")
		local t0 = os.clock()
		while char:GetAttribute("Pose") ~= "deitar" and os.clock() - t0 < 2 do task.wait() end
		task.wait(0.4)
	end
	-- the car pulses through the clip, like in the reference (unless it already dances)
	local pulsar = ReplicatedStorage:FindFirstChild("Pulsar")
	local startedPulse = false
	local before = car:GetAttribute("Pulse")
	if pulsar and before ~= pulseMode then
		pulsar:FireServer(car, pulseMode)
		startedPulse = true
	end
	-- hide every other screen and the touch controls while filming
	local hidden = {}
	for _, g in ipairs(player.PlayerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled then
			g.Enabled = false
			table.insert(hidden, g)
		end
	end
	if controls then pcall(function() controls:Disable() end) end
	gui.Enabled = true
	tag.Text = "@" .. player.Name
	local oldFov = camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable
	-- landscape screens: bring the camera closer (see shotAt)
	local vs = camera.ViewportSize
	local aspect = vs.Y > 0 and vs.X / vs.Y or 16 / 9
	k.m = math.clamp(math.sqrt((9 / 16) / aspect), 0.45, 1)
	-- lighter scene while filming: no moving traffic (restored at the end)
	local oldTraffic = player:GetAttribute("CfgTransito")
	player:SetAttribute("CfgTransito", false)
	-- things between the camera and the car are hidden on this device only
	local hiddenParts = {}
	local function hide(p)
		if hiddenParts[p] == nil then
			hiddenParts[p] = p.LocalTransparencyModifier
			p.LocalTransparencyModifier = 1
		end
	end
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local function clearView(camPos, targets)
		local ignore = { car, char }
		for p in pairs(hiddenParts) do table.insert(ignore, p) end
		rayParams.FilterDescendantsInstances = ignore
		for _, target in ipairs(targets) do
			for _ = 1, 6 do
				local dir = camPos - target
				local hit = workspace:Raycast(target, dir, rayParams)
				if not hit or not hit.Instance or hit.Instance:IsA("Terrain") then break end
				local part = hit.Instance
				-- another car: hide it whole; anything else: just that part
				local m = part:FindFirstAncestorOfClass("Model")
				if m and m ~= workspace and m:FindFirstChild("DriveSeat") then
					for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then hide(d) end end
				else
					hide(part)
				end
				table.insert(ignore, part)
				rayParams.FilterDescendantsInstances = ignore
			end
		end
	end
	-- the camera runs after the car's pulse every frame (Cidade binds the pulse at
	-- Camera+5), so camera and car always use the same frame's position: no jitter
	local start = os.clock()
	local done = Instance.new("BindableEvent")
	local finished = false
	RunService:BindToRenderStep("CinemaCam", Enum.RenderPriority.Camera.Value + 10, function()
		if finished then return end
		local t = os.clock() - start
		if stopFlag or t >= CUTS[#CUTS] then
			finished = true
			done:Fire()
			return
		end
		local cf, fov, dim, shot = shotAt(t, k)
		-- shots 3, 4 and 6: the camera rides with the bouncing car (as in the reference)
		local base = car:GetAttribute("PulseBase")
		if base and car:GetAttribute("Pulse") and (shot == 3 or shot == 4 or shot == 6) then
			local off = Catalogo.pulsoOffset(car:GetAttribute("Pulse"), workspace:GetServerTimeNow() - (car:GetAttribute("PulseT0") or 0), k.H)
			cf = (base * off * base:Inverse()) * cf
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = cf
		camera.FieldOfView = fov
		clearView(cf.Position, { k.c + k.u * (k.H * 0.5), k.c + k.f * (k.L * 0.24) + k.u * (k.H * 0.8) })
		shade.BackgroundTransparency = dim
		logo.Visible = dim < 1
		tag.Visible = dim < 1
	end)
	if not finished then done.Event:Wait() end
	RunService:UnbindFromRenderStep("CinemaCam")
	for p, ltm in pairs(hiddenParts) do if p.Parent then p.LocalTransparencyModifier = ltm end end
	player:SetAttribute("CfgTransito", oldTraffic)
	-- back to the game
	-- back to how the car was before the clip
	if startedPulse and pulsar and car.Parent then
		task.delay(0.5, function() pulsar:FireServer(car, before) end)
	end
	shade.BackgroundTransparency = 1
	logo.Visible, tag.Visible = false, false
	gui.Enabled = false
	camera.FieldOfView = oldFov
	camera.CameraType = Enum.CameraType.Custom
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then camera.CameraSubject = hum end
	for _, g in ipairs(hidden) do if g.Parent then g.Enabled = true end end
	if controls then pcall(function() controls:Enable() end) end
	running = false
	return true
end

local ev = Instance.new("BindableEvent")
ev.Name = "CinemaEvento"
ev.Event:Connect(function(mode) task.spawn(play, mode) end)
ev.Parent = player

-- exposed for the offline tests
_G.CinemaTeste = { shotAt = shotAt, CUTS = CUTS, DIM = DIM, carFrame = carFrame }

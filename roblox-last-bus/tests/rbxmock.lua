-- Minimal Roblox mock (copied from roblox-roube-um-carro/tests, extended at the end for Wild Waters: Terrain voxels):
-- Vector3/CFrame math, Instances with Parent/children/attributes, a few services.
-- Event connections are recorded but never fired; task.spawn/delay do not run.
local sqrt, cos, sin, abs = math.sqrt, math.cos, math.sin, math.abs
math.clamp = function(x, a, b) if x < a then return a elseif x > b then return b end return x end
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end -- (Luau has atan2)
math.sign = function(x) return x > 0 and 1 or (x < 0 and -1 or 0) end
WARNINGS = {}
warn = function(...)
	local t = {}
	for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end
	table.insert(WARNINGS, table.concat(t, " "))
	print("WARN", ...)
end
ERRORS = {}

-- ---------------------------------------------------------------- Vector3
local V3 = {}
V3.__index = function(v, k)
	if k == "Magnitude" then return sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) end
	if k == "Unit" then local m = sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) return Vector3.new(v.X / m, v.Y / m, v.Z / m) end
	return V3[k]
end
local function v3(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0, __v3 = true }, V3) end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V3.__mul = function(a, b)
	if type(a) == "number" then return v3(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b) if type(b) == "number" then return v3(a.X / b, a.Y / b, a.Z / b) end return v3(a.X / b.X, a.Y / b.Y, a.Z / b.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V3.__tostring = function(a) return string.format("%g, %g, %g", a.X, a.Y, a.Z) end
function V3.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function V3.Cross(a, b) return v3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function V3.Lerp(a, b, t) return a + (b - a) * t end
function V3.FuzzyEq(a, b, eps) eps = eps or 1e-5 return math.abs(a.X - b.X) <= eps and math.abs(a.Y - b.Y) <= eps and math.abs(a.Z - b.Z) <= eps end
Vector3 = { new = v3 }
Vector3.zero = v3(0, 0, 0)
Vector3.one = v3(1, 1, 1)
Vector2 = { new = function(x, y) return { X = x or 0, Y = y or 0 } end }

-- ---------------------------------------------------------------- CFrame (rotation matrix m[r][c])
local CF = {}
local function cf(p, m) return setmetatable({ p = p, m = m, __cf = true }, CF) end
local I = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }
local function mmul(a, b)
	local r = {}
	for i = 1, 3 do
		r[i] = {}
		for j = 1, 3 do r[i][j] = a[i][1] * b[1][j] + a[i][2] * b[2][j] + a[i][3] * b[3][j] end
	end
	return r
end
local function mvec(m, v) return v3(m[1][1] * v.X + m[1][2] * v.Y + m[1][3] * v.Z, m[2][1] * v.X + m[2][2] * v.Y + m[2][3] * v.Z, m[3][1] * v.X + m[3][2] * v.Y + m[3][3] * v.Z) end
local function mT(m) return { { m[1][1], m[2][1], m[3][1] }, { m[1][2], m[2][2], m[3][2] }, { m[1][3], m[2][3], m[3][3] } } end
CF.__index = function(c, k)
	if k == "Position" then return c.p end
	if k == "X" then return c.p.X end
	if k == "Y" then return c.p.Y end
	if k == "Z" then return c.p.Z end
	if k == "RightVector" then return v3(c.m[1][1], c.m[2][1], c.m[3][1]) end
	if k == "UpVector" then return v3(c.m[1][2], c.m[2][2], c.m[3][2]) end
	if k == "LookVector" then return v3(-c.m[1][3], -c.m[2][3], -c.m[3][3]) end
	if k == "Rotation" then return cf(v3(), c.m) end
	return CF[k]
end
CF.__mul = function(a, b)
	if b.__cf then return cf(a.p + mvec(a.m, b.p), mmul(a.m, b.m)) end
	return a.p + mvec(a.m, b)
end
CF.__add = function(a, b) return cf(a.p + b, a.m) end
CF.__sub = function(a, b) return cf(a.p - b, a.m) end
function CF.Lerp(a, b, t)
	if t >= 1 then return b end
	if t <= 0 then return a end
	local m = {}
	for i = 1, 3 do m[i] = {} for j = 1, 3 do m[i][j] = a.m[i][j] + (b.m[i][j] - a.m[i][j]) * t end end
	return cf(a.p + (b.p - a.p) * t, m)
end
-- a true 3x3 inverse (not the transpose): repeated PivotTo calls would otherwise square
-- the rounding error of the rotation every frame until the model's parts become NaN
local function minv(m)
	local a, b, c = m[1][1], m[1][2], m[1][3]
	local d, e, f = m[2][1], m[2][2], m[2][3]
	local g, h, i = m[3][1], m[3][2], m[3][3]
	local A, B, C = e * i - f * h, -(d * i - f * g), d * h - e * g
	local det = a * A + b * B + c * C
	if det == 0 then return mT(m) end
	local k = 1 / det
	return { { A * k, -(b * i - c * h) * k, (b * f - c * e) * k },
		{ B * k, (a * i - c * g) * k, -(a * f - c * d) * k },
		{ C * k, -(a * h - b * g) * k, (a * e - b * d) * k } }
end
function CF.Inverse(c) local t = minv(c.m) return cf(-mvec(t, c.p), t) end
function CF.PointToObjectSpace(c, v) return mvec(mT(c.m), v - c.p) end
function CF.PointToWorldSpace(c, v) return c * v end
function CF.VectorToWorldSpace(c, v) return mvec(c.m, v) end
function CF.VectorToObjectSpace(c, v) return mvec(mT(c.m), v) end
function CF.ToObjectSpace(c, o) return c:Inverse() * o end
function CF.ToWorldSpace(c, o) return c * o end
function CF.ToEulerAnglesYXZ(c)
	local m = c.m
	local x = math.asin(math.clamp(-m[2][3], -1, 1))
	local y = math.atan(m[1][3], m[3][3])
	local z = math.atan(m[2][1], m[2][2])
	return x, y, z
end
CF.ToOrientation = CF.ToEulerAnglesYXZ
function CF.GetComponents(c)
	local m = c.m
	return c.p.X, c.p.Y, c.p.Z, m[1][1], m[1][2], m[1][3], m[2][1], m[2][2], m[2][3], m[3][1], m[3][2], m[3][3]
end
local function rx(a) return { { 1, 0, 0 }, { 0, cos(a), -sin(a) }, { 0, sin(a), cos(a) } } end
local function ry(a) return { { cos(a), 0, sin(a) }, { 0, 1, 0 }, { -sin(a), 0, cos(a) } } end
local function rz(a) return { { cos(a), -sin(a), 0 }, { sin(a), cos(a), 0 }, { 0, 0, 1 } } end
local function lookAt(at, target, up)
	up = up or v3(0, 1, 0)
	local f = (target - at)
	if f.Magnitude < 1e-9 then return cf(at, I) end
	f = f.Unit
	local r = f:Cross(up)
	if r.Magnitude < 1e-6 then r = v3(1, 0, 0) else r = r.Unit end
	local u = r:Cross(f)
	return cf(at, { { r.X, u.X, -f.X }, { r.Y, u.Y, -f.Y }, { r.Z, u.Z, -f.Z } })
end
CFrame = {
	new = function(a, b, c, ...)
		if a == nil then return cf(v3(), I) end
		local r = { ... }
		if #r == 9 then -- CFrame.new(x, y, z, R00, R01, R02, R10, R11, R12, R20, R21, R22)
			return cf(v3(a, b, c), { { r[1], r[2], r[3] }, { r[4], r[5], r[6] }, { r[7], r[8], r[9] } })
		end
		if type(a) == "table" and a.__v3 then
			if b and b.__v3 then return lookAt(a, b) end
			return cf(a, I)
		end
		return cf(v3(a, b, c), I)
	end,
	Angles = function(x, y, z) return cf(v3(), mmul(mmul(rx(x), ry(y)), rz(z))) end,
	lookAt = lookAt,
	fromAxisAngle = function(e, a) -- e unitário, como no motor
		local c, s = cos(a), sin(a)
		local k = 1 - c
		return cf(v3(), { { c + e.X * e.X * k, e.X * e.Y * k - e.Z * s, e.X * e.Z * k + e.Y * s }, { e.Y * e.X * k + e.Z * s, c + e.Y * e.Y * k, e.Y * e.Z * k - e.X * s }, { e.Z * e.X * k - e.Y * s, e.Z * e.Y * k + e.X * s, c + e.Z * e.Z * k } })
	end,
	fromEulerAnglesYXZ = function(x, y, z) return cf(v3(), mmul(mmul(ry(y), rx(x)), rz(z))) end,
	fromMatrix = function(p, vx, vy, vz)
		vz = vz or vx:Cross(vy).Unit
		return cf(p, { { vx.X, vy.X, vz.X }, { vx.Y, vy.Y, vz.Y }, { vx.Z, vy.Z, vz.Z } })
	end,
}
CFrame.fromEulerAnglesXYZ = CFrame.Angles
CFrame.identity = cf(v3(), I)

-- ---------------------------------------------------------------- simple value types
local C3 = {}
C3.__index = C3
local function c3(r, g, b) return setmetatable({ R = r, G = g, B = b }, C3) end
function C3.Lerp(a, b, t) return c3(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end
C3.__eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end
function C3.ToHSV(c)
	local r, g, b = c.R, c.G, c.B
	local mx, mn = math.max(r, g, b), math.min(r, g, b)
	local d = mx - mn
	local h = 0
	if d > 0 then
		if mx == r then h = ((g - b) / d) % 6 elseif mx == g then h = (b - r) / d + 2 else h = (r - g) / d + 4 end
		h = h / 6
	end
	return h, mx > 0 and d / mx or 0, mx
end
Color3 = {
	new = function(r, g, b) return c3(r or 0, g or 0, b or 0) end, -- Color3.new() is black
	fromRGB = function(r, g, b) return c3(r / 255, g / 255, b / 255) end,
	fromHSV = function(h, s, v)
		local i = math.floor(h * 6) % 6
		local f = h * 6 - math.floor(h * 6)
		local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
		local t2 = ({ { v, t, p }, { q, v, p }, { p, v, t }, { p, q, v }, { t, p, v }, { v, p, q } })[i + 1]
		return c3(t2[1], t2[2], t2[3])
	end,
}
local function stub(name) return { new = function(...) return { __type = name, args = { ... } } end } end
ColorSequence, NumberSequence, NumberRange, NumberSequenceKeypoint, TweenInfo = stub("CS"), stub("NS"), stub("NR"), stub("NSK"), stub("TI")
-- PhysicalProperties: the arguments (like the other stubs) and the engine's field names (read back by DriveController)
PhysicalProperties = { new = function(d, f, e, fw, ew)
	return { __type = "PP", args = { d, f, e, fw, ew }, Density = d, Friction = f, Elasticity = e, FrictionWeight = fw, ElasticityWeight = ew }
end }
ColorSequenceKeypoint = stub("CSK")
UDim2 = { new = function(xs, xo, ys, yo)
	return { __type = "UDim2", args = { xs, xo, ys, yo }, X = { Scale = xs or 0, Offset = xo or 0 }, Y = { Scale = ys or 0, Offset = yo or 0 } }
end }
UDim2.fromOffset = function(x, y) return UDim2.new(0, x, 0, y) end
UDim2.fromScale = function(x, y) return UDim2.new(x, 0, y, 0) end
UDim = stub("UDim")
Rect = { new = function(...) return { __type = "Rect", args = { ... } } end }
RaycastParams = { new = function() return {} end }
OverlapParams = { new = function() return {} end }
-- Random: deterministic (an LCG) so tests give the same result every run
Random = { new = function(seed)
	local st = math.floor(seed or 12345) % 2147483647
	if st <= 0 then st = st + 2147483646 end
	local r = {}
	local function nxt() st = (st * 48271) % 2147483647 return st end
	function r:NextNumber(a, b) local x = nxt() / 2147483647 if a then return a + (b - a) * x end return x end
	function r:NextInteger(a, b) return a + nxt() % (b - a + 1) end
	return r
end }
Enum = setmetatable({
	RenderPriority = { First = { Value = 0 }, Input = { Value = 100 }, Camera = { Value = 200 }, Character = { Value = 300 }, Last = { Value = 2000 } },
}, { __index = function(_, k) return setmetatable({}, { __index = function(_, v) return k .. "." .. v end }) end })

-- ---------------------------------------------------------------- signals
-- like the engine: Disconnect really stops the handler (a flight that ended must not keep running)
local function conectar(sg, f)
	table.insert(sg.handlers, f)
	return { Disconnect = function() for i, h in ipairs(sg.handlers) do if h == f then table.remove(sg.handlers, i) break end end end }
end
local function signal()
	local sg = { handlers = {} }
	function sg:Connect(f) return conectar(self, f) end
	function sg:Once(f) return self:Connect(f) end
	function sg:Wait() end
	return sg
end
function FIRE(sg, ...)
	local lista = {}
	for i, f in ipairs(sg.handlers) do lista[i] = f end
	for _, f in ipairs(lista) do f(...) end
end

-- ---------------------------------------------------------------- Instances
local BASEPART = { Part = true, WedgePart = true, CornerWedgePart = true, MeshPart = true, TrussPart = true, VehicleSeat = true, Seat = true, SpawnLocation = true, UnionOperation = true }
local EVENTS = { Triggered = true, Changed = true, OnServerEvent = true, Event = true, PlayerAdded = true, PlayerRemoving = true, Heartbeat = true, Touched = true, ChildAdded = true, CharacterAdded = true, Completed = true,
	OnClientEvent = true, MouseButton1Click = true, MouseButton1Down = true, MouseButton1Up = true, MouseEnter = true, MouseLeave = true, InputBegan = true, InputEnded = true, InputChanged = true,
	TouchPinch = true, RenderStepped = true, Stepped = true, DescendantAdded = true, DescendantRemoving = true, Seated = true, Activated = true, Ended = true, FocusLost = true, AncestryChanged = true, ChildRemoved = true, Died = true,
	PromptGamePassPurchaseFinished = true, TouchStarted = true, TouchMoved = true, TouchEnded = true, LastInputTypeChanged = true, WindowFocusReleased = true, MenuOpened = true, Destroying = true }
local ESCUTA = {} -- sinais que descem pela árvore: só custam depois que alguém liga o primeiro
local Inst = {}
local ALL = {}
--- ("a|b"):split("|") do Luau
function string.split(s, sep)
	local r, i = {}, 1
	sep = sep or ","
	if sep == "" then for c in s:gmatch(".") do r[#r + 1] = c end return r end
	while true do
		local a, b = s:find(sep, i, true)
		r[#r + 1] = s:sub(i, (a or 0) - 1)
		if not a then return r end
		i = b + 1
	end
end
local function isA(o, c)
	if c == "Instance" then return true end
	if c == "BasePart" then return BASEPART[o.ClassName] == true end
	if c == "PVInstance" then return BASEPART[o.ClassName] == true or ({ Model = 1, WorldModel = 1, Tool = 1 })[o.ClassName] ~= nil end
	if c == "LayerCollector" then return ({ ScreenGui = 1, SurfaceGui = 1, BillboardGui = 1 })[o.ClassName] ~= nil end
	if c == "Constraint" then return ({ AlignOrientation = 1, AlignPosition = 1, AnimationConstraint = 1, BallSocketConstraint = 1, HingeConstraint = 1, LinearVelocity = 1, RigidConstraint = 1, SpringConstraint = 1, VectorForce = 1 })[o.ClassName] ~= nil end
	if c == "GuiObject" then return ({ Frame = 1, TextLabel = 1, TextButton = 1, TextBox = 1, ScrollingFrame = 1, ViewportFrame = 1, ImageLabel = 1, ImageButton = 1 })[o.ClassName] ~= nil end
	if c == "PostEffect" then return ({ BloomEffect = 1, SunRaysEffect = 1, ColorCorrectionEffect = 1, DepthOfFieldEffect = 1, BlurEffect = 1 })[o.ClassName] ~= nil end
	if c == "Light" then return ({ PointLight = 1, SpotLight = 1, SurfaceLight = 1 })[o.ClassName] ~= nil end
	if c == "Accoutrement" then return o.ClassName == "Accessory" or o.ClassName == "Hat" end
	if c == "GuiButton" then return o.ClassName == "TextButton" or o.ClassName == "ImageButton" end
	if c == "JointInstance" then return ({ Weld = 1, Motor6D = 1, ManualWeld = 1, Snap = 1, Glue = 1 })[o.ClassName] ~= nil end
	if c == "Model" then return o.ClassName == "Model" or o.ClassName == "WorldModel" end
	if c == "LuaSourceContainer" then return o.ClassName == "Script" or o.ClassName == "LocalScript" or o.ClassName == "ModuleScript" end
	if c == "Light" then return o.ClassName == "PointLight" or o.ClassName == "SpotLight" or o.ClassName == "SurfaceLight" end
	return o.ClassName == c
end
local meta = {}
meta.__index = function(o, k)
	local raw = rawget(o, "_p")
	if k == "Position" and raw.CFrame then return raw.CFrame.p end
	if (raw.ClassName == "Bone" or raw.ClassName == "Attachment") and (k == "WorldCFrame" or k == "WorldPosition") then -- osso: cadeia até a malha, sem o Transform (como no Roblox)
		local pai = raw.Parent and rawget(raw.Parent, "_p")
		local w = pai and (pai.ClassName == "Bone" and raw.Parent.WorldCFrame or pai.CFrame) or cf(v3(), I)
		w = w * (raw.CFrame or cf(v3(), I))
		return k == "WorldCFrame" and w or w.p
	end
	if raw[k] ~= nil then return raw[k] end
	if Inst[k] then return Inst[k] end
	if EVENTS[k] then local s = signal() raw[k] = s if k == "AncestryChanged" or k == "Destroying" then ESCUTA[k] = true end return s end
	-- like Roblox: obj.ChildName
	for _, c in ipairs(rawget(o, "_c")) do if c.Name == k then return c end end
	-- reading a member that does not exist errors in Roblox too (unless a child has that name)
	local allowed = VALID and VALID[raw.ClassName]
	if allowed and not allowed[k] and not READONLY[k] and type(k) == "string" then
		error(k .. " is not a valid member of " .. raw.ClassName .. ' "' .. tostring(raw.Name) .. '"', 2)
	end
	return nil
end
READONLY = {}
for w in string.gmatch("ClassName AbsoluteSize AbsolutePosition AbsoluteRotation TextBounds TextFits ContentText AssemblyRootPart AssemblyMass Mass ExtentsSize Occupant GuiState IsLoaded ResizableFaces", "%S+") do READONLY[w] = true end

-- ---------------------------------------------------------------- real property names
-- Setting a property that does not exist errors in Roblox ("X is not a valid member of Part"):
-- the mock does the same for the classes the map and the HUD create.
local function set(list) local t = {} for w in string.gmatch(list, "%S+") do t[w] = true end return t end
local COMMON = "Name Parent Archivable "
local BP = COMMON .. "Size CFrame Position Orientation Rotation Color BrickColor Material MaterialVariant Anchored CanCollide CanQuery CanTouch CastShadow Transparency Reflectance Shape TopSurface BottomSurface LeftSurface RightSurface FrontSurface BackSurface Massless PivotOffset Locked LocalTransparencyModifier AssemblyLinearVelocity AssemblyAngularVelocity Velocity RotVelocity CustomPhysicalProperties CollisionGroup RootPriority EnableFluidForces "
local GUI = COMMON .. "Size Position AnchorPoint BackgroundTransparency BackgroundColor3 BorderSizePixel BorderColor3 Visible ZIndex LayoutOrder Rotation AutomaticSize ClipsDescendants Active Selectable SizeConstraint Transparency Interactable "
local TXT = GUI .. "Text TextScaled RichText Font FontFace TextColor3 TextSize TextWrapped TextXAlignment TextYAlignment TextTransparency TextStrokeTransparency TextStrokeColor3 LineHeight MaxVisibleGraphemes TextTruncate AutoLocalize "
VALID = {
	Part = set(BP), WedgePart = set(BP), CornerWedgePart = set(BP), TrussPart = set(BP),
	SpawnLocation = set(BP .. "Duration Neutral TeamColor AllowTeamChangeOnTouch Enabled"),
	SurfaceGui = set(COMMON .. "AutoLocalize Face SizingMode PixelsPerStud LightInfluence CanvasSize AlwaysOnTop Adornee Brightness Enabled ZIndexBehavior ResetOnSpawn ClipsDescendants MaxDistance Active ZOffset ToolPunchThroughDistance"),
	BillboardGui = set(COMMON .. "Size StudsOffset StudsOffsetWorldSpace ExtentsOffset AlwaysOnTop MaxDistance LightInfluence Adornee Enabled ClipsDescendants SizeOffset Brightness ResetOnSpawn ZIndexBehavior Active DistanceLowerLimit DistanceUpperLimit"),
	TextLabel = set(TXT), TextButton = set(TXT .. "AutoButtonColor Modal Selected Style"),
	ProximityPrompt = set(COMMON .. "ObjectText ActionText HoldDuration MaxActivationDistance RequiresLineOfSight KeyboardKeyCode GamepadKeyCode Enabled Exclusivity ClickablePrompt Style UIOffset AutoLocalize"),
	ParticleEmitter = set(COMMON .. "Color LightEmission LightInfluence Size Transparency Speed SpreadAngle Acceleration Lifetime Rate Texture Enabled Rotation RotSpeed EmissionDirection Drag LockedToPart ZOffset Orientation VelocityInheritance Shape ShapeStyle ShapeInOut ShapePartial Squash TimeScale Brightness FlipbookLayout FlipbookMode FlipbookFramerate FlipbookStartRandom WindAffectsDrag VelocitySpread"),
	PointLight = set(COMMON .. "Color Range Brightness Shadows Enabled"),
	SurfaceAppearance = set(COMMON .. "Color AlphaMode EmissiveStrength EmissiveTint EmissiveMaskContent ColorMapContent"),
	Bone = set(COMMON .. "Position CFrame Orientation Transform WorldPosition WorldCFrame Axis SecondaryAxis Visible"),
	SpotLight = set(COMMON .. "Color Range Brightness Shadows Enabled Face Angle"),
	SurfaceLight = set(COMMON .. "Color Range Brightness Shadows Enabled Face Angle"),
	WeldConstraint = set(COMMON .. "Part0 Part1 Enabled"),
	Motor6D = set(COMMON .. "Part0 Part1 C0 C1 Transform Enabled MaxVelocity CurrentAngle DesiredAngle"),
	Attachment = set(COMMON .. "Position CFrame Orientation WorldPosition WorldCFrame Axis SecondaryAxis Visible"),
	Model = set(COMMON .. "PrimaryPart WorldPivot LevelOfDetail ModelStreamingMode"),
	Folder = set(COMMON),
	Texture = set(COMMON .. "Texture Face StudsPerTileU StudsPerTileV OffsetStudsU OffsetStudsV Color3 Transparency ZIndex"),
	Decal = set(COMMON .. "Texture Face Color3 Transparency ZIndex"),
	Frame = set(GUI .. "Style"),
	ScreenGui = set(COMMON .. "ResetOnSpawn IgnoreGuiInset DisplayOrder ZIndexBehavior Enabled ScreenInsets SafeAreaCompatibility ClipToDeviceSafeArea AutoLocalize"),
	ImageLabel = set(GUI .. "Image ImageColor3 ImageTransparency ScaleType SliceCenter SliceScale TileSize ImageRectOffset ImageRectSize ResampleMode"),
	ImageButton = set(GUI .. "Image ImageColor3 ImageTransparency ScaleType SliceCenter SliceScale TileSize ImageRectOffset ImageRectSize ResampleMode AutoButtonColor Modal Selected Style HoverImage PressedImage"),
	TextBox = set(TXT .. "PlaceholderText PlaceholderColor3 ClearTextOnFocus MultiLine TextEditable ShowNativeInput CursorPosition SelectionStart"),
	ScrollingFrame = set(GUI .. "CanvasSize CanvasPosition ScrollBarThickness ScrollingDirection AutomaticCanvasSize ScrollBarImageColor3 ScrollBarImageTransparency ElasticBehavior ScrollingEnabled VerticalScrollBarInset HorizontalScrollBarInset VerticalScrollBarPosition TopImage MidImage BottomImage"),
	ViewportFrame = set(GUI .. "CurrentCamera Ambient LightColor LightDirection ImageColor3 ImageTransparency"),
	UICorner = set(COMMON .. "CornerRadius"),
	UIStroke = set(COMMON .. "Color Thickness Transparency ApplyStrokeMode LineJoinMode Enabled"),
	UIScale = set(COMMON .. "Scale"),
	UIPadding = set(COMMON .. "PaddingTop PaddingBottom PaddingLeft PaddingRight"),
	UIGradient = set(COMMON .. "Color Transparency Rotation Offset Enabled"),
	UIListLayout = set(COMMON .. "Padding FillDirection HorizontalAlignment VerticalAlignment SortOrder Wraps ItemLineAlignment HorizontalFlex VerticalFlex"),
	UIGridLayout = set(COMMON .. "CellSize CellPadding FillDirection HorizontalAlignment VerticalAlignment SortOrder StartCorner FillDirectionMaxCells"),
	UIAspectRatioConstraint = set(COMMON .. "AspectRatio AspectType DominantAxis"),
	UISizeConstraint = set(COMMON .. "MinSize MaxSize"),
	UITextSizeConstraint = set(COMMON .. "MinTextSize MaxTextSize"),
	BlurEffect = set(COMMON .. "Size Enabled"),
	Highlight = set(COMMON .. "Adornee FillColor FillTransparency OutlineColor OutlineTransparency DepthMode Enabled"),
	Animation = set(COMMON .. "AnimationId"),
	StringValue = set(COMMON .. "Value"), IntValue = set(COMMON .. "Value"), NumberValue = set(COMMON .. "Value"), BoolValue = set(COMMON .. "Value"), CFrameValue = set(COMMON .. "Value"), ObjectValue = set(COMMON .. "Value"), Vector3Value = set(COMMON .. "Value"),
	Tool = set(COMMON .. "ToolTip CanBeDropped RequiresHandle Grip ManualActivationOnly Enabled TextureId"),
	Beam = set(COMMON .. "Attachment0 Attachment1 FaceCamera Width0 Width1 LightEmission LightInfluence Segments Color Transparency Texture TextureSpeed TextureLength TextureMode CurveSize0 CurveSize1 Enabled ZOffset Brightness"),
	Sound = set(COMMON .. "SoundId Looped Volume Playing IsPlaying PlaybackSpeed RollOffMaxDistance RollOffMinDistance TimePosition SoundGroup RollOffMode"),
	Camera = set(COMMON .. "CFrame FieldOfView CameraType CameraSubject Focus"),
	ColorCorrectionEffect = set(COMMON .. "Enabled TintColor Saturation Contrast Brightness"),
	RemoteEvent = set(COMMON), RemoteFunction = set(COMMON .. "OnServerInvoke OnClientInvoke"), BindableEvent = set(COMMON), BindableFunction = set(COMMON .. "OnInvoke"),
	-- the character ("Seu Personagem")
	WorldModel = set(COMMON .. "PrimaryPart WorldPivot"),
	Shirt = set(COMMON .. "ShirtTemplate Color3"),
	Pants = set(COMMON .. "PantsTemplate Color3"),
	ShirtGraphic = set(COMMON .. "Graphic Color3"),
	BodyColors = set(COMMON .. "HeadColor3 TorsoColor3 LeftArmColor3 RightArmColor3 LeftLegColor3 RightLegColor3 HeadColor TorsoColor LeftArmColor RightArmColor LeftLegColor RightLegColor"),
	Accessory = set(COMMON .. "AccessoryType AttachmentPoint"),
	SpecialMesh = set(COMMON .. "MeshType MeshId TextureId Scale Offset VertexColor"),
	HumanoidDescription = set(COMMON .. "HeadColor TorsoColor LeftArmColor RightArmColor LeftLegColor RightLegColor Face Head Torso LeftArm RightArm LeftLeg RightLeg Shirt Pants GraphicTShirt "
		.. "HairAccessory HatAccessory FaceAccessory NeckAccessory ShouldersAccessory FrontAccessory BackAccessory WaistAccessory AccessoryBlob "
		.. "BodyTypeScale DepthScale HeadScale HeightScale ProportionScale WidthScale "
		.. "ClimbAnimation FallAnimation IdleAnimation JumpAnimation MoodAnimation RunAnimation SwimAnimation WalkAnimation"),
}
--- o sinal em o e em tudo dentro dele, como o Roblox faz quando a árvore se move ou é destruída
function linhagem(o, sinal, ...)
	local s = rawget(o, "_p")[sinal]
	if s then FIRE(s, ...) end
	for _, c in ipairs({ table.unpack(rawget(o, "_c")) }) do linhagem(c, sinal, ...) end
end
--- avisa cada ancestral que escuta (só quem ligou o sinal paga por isso)
local function descendente(pai, o, sinal)
	while pai do
		local r = rawget(pai, "_p")
		if r[sinal] then
			local function desce(x)
				FIRE(r[sinal], x)
				for _, c in ipairs({ table.unpack(rawget(x, "_c")) }) do desce(c) end
			end
			desce(o)
		end
		pai = r.Parent
	end
end
meta.__newindex = function(o, k, v)
	local raw = rawget(o, "_p")
	-- WILD-REGIAO1-FIX: como o servidor ao vivo, um script não pode gravar Terrain.Decoration nem Lighting.Technology
	-- (só o arquivo do lugar, build.py). Foi isso que deixou o Rio Esmeralda sem terreno no jogo publicado.
	if (k == "Decoration" and raw.ClassName == "Terrain") or (k == "Technology" and raw.ClassName == "Lighting") then
		error("The current thread cannot write '" .. k .. "' (só no arquivo do lugar)", 2)
	end
	local allowed = VALID[raw.ClassName]
	if allowed and not allowed[k] then
		-- (test files may stub methods like FireServer; game code may not invent members)
		local src = debug.getinfo(2, "S").source or ""
		if not (type(v) == "function" and src:find("test_")) then
			error(tostring(k) .. " is not a valid member of " .. raw.ClassName, 2)
		end
	end
	if k == "Parent" then
		local old = raw.Parent
		if old == v then return end
		if old then
			descendente(old, o, "DescendantRemoving")
			local ch = rawget(old, "_c")
			for i, c in ipairs(ch) do if c == o then table.remove(ch, i) break end end
			local s = rawget(old, "_p").ChildRemoved
			if s then FIRE(s, o) end
		end
		raw.Parent = v
		if v then
			table.insert(rawget(v, "_c"), o)
			local s = rawget(v, "_p").ChildAdded
			if s then FIRE(s, o) end
			descendente(v, o, "DescendantAdded")
		end
		if ESCUTA.AncestryChanged then linhagem(o, "AncestryChanged", o, v) end
		return
	end
	-- the real engine rejects wrong types: catch them here too
	local function enumOf(kind) return type(v) == "string" and v:find("^" .. kind .. "%.") ~= nil end
	if k == "Material" and not enumOf("Material") then error("Material must be an Enum.Material, got " .. tostring(v), 2) end
	if k == "Shape" and o.ClassName ~= "ParticleEmitter" and not enumOf("PartType") then error("Shape must be an Enum.PartType, got " .. tostring(v), 2) end
	if k == "Face" and not enumOf("NormalId") then error("Face must be an Enum.NormalId, got " .. tostring(v), 2) end
	if (k == "Transparency" or k == "Reflectance") and BASEPART[raw.ClassName] and type(v) ~= "number" then error(k .. " must be a number", 2) end
	if (k == "Brightness" or k == "Range" or k == "Angle") and tostring(raw.ClassName):find("Light$") and type(v) ~= "number" then error(k .. " must be a number", 2) end
	if (k == "Anchored" or k == "CanCollide" or k == "CanQuery" or k == "CanTouch" or k == "CastShadow" or k == "Massless") and type(v) ~= "boolean" then error(k .. " must be a boolean", 2) end
	if k == "Position" and BASEPART[raw.ClassName] and (type(v) ~= "table" or not v.__v3) then error("Position must be a Vector3", 2) end
	if k == "Position" then
		local c = raw.CFrame or CFrame.new()
		raw.CFrame = cf(v, c.m)
		return
	end
	if k == "CFrame" and (type(v) ~= "table" or not v.__cf) then error("CFrame must be a CFrame, got " .. tostring(v), 2) end
	if raw.ClassName == "Attachment" and (k == "WorldCFrame" or k == "WorldPosition") then -- guarda no espaço da peça, como o Roblox
		local pai = raw.Parent and rawget(raw.Parent, "_p").CFrame or cf(v3(), I)
		raw.CFrame = pai:ToObjectSpace(k == "WorldCFrame" and v or cf(v, o.WorldCFrame.m))
		return
	end
	if k == "Size" and BASEPART[raw.ClassName] and (type(v) ~= "table" or not v.__v3) then error(k .. " must be a Vector3", 2) end
	if k == "Size" and BASEPART[raw.ClassName] and (v.X > 2048 or v.Y > 2048 or v.Z > 2048) then v = Vector3.new(math.min(v.X, 2048), math.min(v.Y, 2048), math.min(v.Z, 2048)) end -- a Roblox corta em silêncio
	if ((k == "Color" and BASEPART[raw.ClassName]) or k == "BackgroundColor3" or k == "TextColor3") and (type(v) ~= "table" or v.R == nil) then error(k .. " must be a Color3", 2) end
	local antes = raw[k]
	raw[k] = v
	-- like Roblox: GetPropertyChangedSignal fires when the value changes
	local sg = raw["_pc_" .. k]
	if sg and antes ~= v then FIRE(sg) end
end
meta.__tostring = function(o) return o.Name end
local function new(class)
	local o = setmetatable({ _p = { ClassName = class, Name = class, _attrs = {} }, _c = {} }, meta)
	if BASEPART[class] then
		o._p.Size = v3(4, 1, 2)
		o._p.CFrame = CFrame.new()
		o._p.Color = c3(0.64, 0.64, 0.65)
		o._p.Transparency = 0
		o._p.Material = "Material.Plastic"
		o._p.Anchored = false
		o._p.CanCollide = true
		o._p.AssemblyLinearVelocity = v3(0, 0, 0)
		if class == "Part" then o._p.Shape = "PartType.Block" end
	end
	if class == "Decal" or class == "Texture" then o._p.Transparency = 0 end -- the engine's default
	if not BASEPART[class] then
		o._p.AbsoluteSize = Vector2.new(600, 400)
		o._p.Visible = true
		if isA(o, "GuiObject") then o._p.ZIndex = 1 end -- the engine's default
	end
	table.insert(ALL, o)
	return o
end
Instance = { new = function(class, parent) local o = new(class) if parent then o.Parent = parent end return o end }
function Inst.IsA(o, c) return isA(o, c) end
function Inst.GetChildren(o) local t = {} for i, c in ipairs(rawget(o, "_c")) do t[i] = c end return t end
function Inst.GetDescendants(o)
	local out = {}
	local function r(x) for _, c in ipairs(rawget(x, "_c")) do table.insert(out, c) r(c) end end
	r(o)
	return out
end
function Inst.FindFirstChild(o, name, rec)
	for _, c in ipairs(rawget(o, "_c")) do if c.Name == name then return c end end
	if rec then for _, c in ipairs(rawget(o, "_c")) do local f = c:FindFirstChild(name, true) if f then return f end end end
	return nil
end
function Inst.FindFirstChildOfClass(o, cl) for _, c in ipairs(rawget(o, "_c")) do if c.ClassName == cl then return c end end end
function Inst.FindFirstChildWhichIsA(o, cl) for _, c in ipairs(rawget(o, "_c")) do if isA(c, cl) then return c end end end
function Inst.WaitForChild(o, name)
	local c = o:FindFirstChild(name)
	if not c then table.insert(ERRORS, "WaitForChild would hang: " .. o.Name .. "." .. name) end
	return c
end
function Inst.SetAttribute(o, k, v) rawget(o, "_p")._attrs[k] = v end
function Inst.GetAttribute(o, k) return rawget(o, "_p")._attrs[k] end
function Inst.GetPropertyChangedSignal(o, k) local raw = rawget(o, "_p") raw["_pc_" .. k] = raw["_pc_" .. k] or signal() return raw["_pc_" .. k] end
function Inst.GetAttributeChangedSignal(o, k) local raw = rawget(o, "_p") raw["_ac_" .. k] = raw["_ac_" .. k] or signal() return raw["_ac_" .. k] end
function Inst.Destroy(o)
	if ESCUTA.Destroying then linhagem(o, "Destroying") end
	o.Parent = nil
end
function Inst.ClearAllChildren(o) for _, c in ipairs(o:GetChildren()) do c.Parent = nil end end
local REFS = { "PrimaryPart", "Part0", "Part1", "Adornee", "Attachment0", "Attachment1" }
function Inst.Clone(o, mapa)
	local c = new(o.ClassName)
	local topo = mapa == nil
	mapa = mapa or {}
	mapa[o] = c
	for k, v in pairs(rawget(o, "_p")) do
		if k ~= "Parent" and k ~= "_attrs" then rawget(c, "_p")[k] = v end
	end
	for k, v in pairs(rawget(o, "_p")._attrs) do rawget(c, "_p")._attrs[k] = v end
	for _, ch in ipairs(rawget(o, "_c")) do Inst.Clone(ch, mapa).Parent = c end
	if topo then -- como no Roblox: referência para dentro da própria árvore passa a apontar para a cópia
		for _, n in pairs(mapa) do
			local p = rawget(n, "_p")
			for _, k in ipairs(REFS) do if p[k] ~= nil and mapa[p[k]] then p[k] = mapa[p[k]] end end
		end
	end
	return c
end
function Inst.GetPivot(o)
	if isA(o, "BasePart") then return o.CFrame end
	if o.PrimaryPart then return o.PrimaryPart.CFrame * (o.PrimaryPart.PivotOffset or CFrame.new()) end
	if rawget(o, "_p").WorldPivot then return rawget(o, "_p").WorldPivot end -- like Roblox: Model.WorldPivot
	local c = o:GetBoundingBox()
	return c
end
function Inst.PivotTo(o, target)
	if isA(o, "BasePart") then o.CFrame = target return end
	local cur = o:GetPivot()
	local delta = target * cur:Inverse()
	for _, d in ipairs(o:GetDescendants()) do if isA(d, "BasePart") then d.CFrame = delta * d.CFrame end end
	if rawget(o, "_p").WorldPivot then rawget(o, "_p").WorldPivot = target end
end
function Inst.GetBoundingBox(o)
	local lo, hi = v3(math.huge, math.huge, math.huge), v3(-math.huge, -math.huge, -math.huge)
	for _, d in ipairs(o:GetDescendants()) do
		if isA(d, "BasePart") then
			local c, s = d.CFrame, d.Size
			for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
				local p = c * v3(sx * s.X / 2, sy * s.Y / 2, sz * s.Z / 2)
				lo = v3(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
				hi = v3(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
			end end end
		end
	end
	return CFrame.new((lo + hi) / 2), hi - lo
end
function Inst.GetExtentsSize(o) local _, s = o:GetBoundingBox() return s end
function Inst.SetNetworkOwner() end
-- like Roblox: the humanoid sits on the seat (seat.Occupant, humanoid.SeatPart)
function Inst.Sit(seat, hum) if hum then rawget(seat, "_p").Occupant = hum hum.SeatPart = seat end end
function Inst.Play(o) local p = rawget(o, "_p") if p then p.IsPlaying = true end end
function Inst.Stop(o) local p = rawget(o, "_p") if p then p.IsPlaying = false end end
function Inst.Clear() end
-- WILD-REGIAO1-FIX: só materiais de Terrain (o servidor real recusa Pebble no SetMaterialColor e troca em silêncio no WriteVoxels)
local TERRENO_OK = {}
for n in ("Air Water Grass LeafyGrass Ground Mud Sand Sandstone Rock Slate Basalt Limestone Snow Glacier Ice Salt Asphalt Brick Cobblestone Concrete CrackedLava Pavement WoodPlanks"):gmatch("%S+") do TERRENO_OK["Material." .. n] = true end
local function terrMat(m, fn)
	if type(m) ~= "string" or not m:find("^Material%.") then error(fn .. ": material must be an Enum.Material, got " .. tostring(m), 3) end
	if not TERRENO_OK[m] then error(fn .. ": Invalid terrain material " .. m, 3) end
end
function Inst.FillBlock(self, c, size, mat)
	if type(c) ~= "table" or not c.__cf then error("FillBlock: CFrame expected", 2) end
	if type(size) ~= "table" or not size.__v3 then error("FillBlock: Vector3 size expected", 2) end
	terrMat(mat, "FillBlock")
end
function Inst.FillBall(self, c, r, mat)
	if type(c) ~= "table" or not c.__v3 then error("FillBall: Vector3 centre expected", 2) end
	if type(r) ~= "number" then error("FillBall: radius must be a number", 2) end
	terrMat(mat, "FillBall")
end
function Inst.FillCylinder() end
function Inst.FillWedge() end
function Inst.GetPlayers() return {} end
function Inst.GetPlayerFromCharacter() return nil end
-- a test that needs a DataStore sets MOCK_DATASTORE = function(name) return store end (test_robux); otherwise, as before
function Inst.GetDataStore(_, name)
	if MOCK_DATASTORE then return MOCK_DATASTORE(name) end
	error("DataStore not available in the mock")
end
function Inst.Create(_, obj, info, goal) return { Play = function() end, Cancel = function() end, Completed = signal() } end
function Inst.BindToClose() end
local guids = 0 -- HttpService:GenerateGUID, previsível nos testes (LAST BUS)
function Inst.GenerateGUID() guids = guids + 1 return string.format("00000000-0000-0000-0000-%012d", guids) end
-- like the engine: one binding per name, and Unbind really stops it
function Inst.BindToRenderStep(o, name, prio, fn)
	local raw = rawget(o, "_p")
	raw._rs = raw._rs or {}
	if raw._rs[name] then raw._rs[name].Disconnect() end
	raw._rs[name] = o.RenderStepped:Connect(fn)
end
function Inst.UnbindFromRenderStep(o, name)
	local raw = rawget(o, "_p")
	if raw._rs and raw._rs[name] then raw._rs[name].Disconnect() raw._rs[name] = nil end
end
function Inst.Raycast(_, origin, dir, params)
	-- NOITE-FATIA: filtro Exclude (linha de visão / chão do Sombra) = mundo vazio no mock
	if params and params.FilterType == "RaycastFilterType.Exclude" then return nil end
	-- hits the top of the highest part of the filtered model below the ray
	local best = nil
	for _, root in ipairs(params and params.FilterDescendantsInstances or {}) do
		local list = root:GetDescendants()
		table.insert(list, root)
		for _, d in ipairs(list) do
			if isA(d, "BasePart") then
				local cfp, s = d.CFrame.p, d.Size
				if math.abs(origin.X - cfp.X) <= s.X / 2 and math.abs(origin.Z - cfp.Z) <= s.Z / 2 then
					local top = cfp.Y + s.Y / 2
					if not best or top > best then best = top end
				end
			end
		end
	end
	return best and { Position = v3(origin.X, best, origin.Z), Distance = origin.Y - best } or nil
end
function Inst.GetServerTimeNow() return MOCK_TIME or 0 end
function Inst.FindFirstAncestorOfClass(o, cl) local p = o.Parent while p do if p.ClassName == cl then return p end p = p.Parent end return nil end
function Inst.FindFirstAncestor(o, name) local p = o.Parent while p do if p.Name == name then return p end p = p.Parent end return nil end
function Inst.IsDescendantOf(o, a) local p = o.Parent while p do if p == a then return true end p = p.Parent end return false end
function Inst.FireClient() end
function Inst.FireAllClients() end
function Inst.Fire() end
function Inst.Invoke() return true end

-- ---------------------------------------------------------------- the data model
game = new("DataModel")
rawget(game, "_p").IsLoaded = function() return true end -- só do jogo: em Sound e ImageLabel IsLoaded é propriedade
workspace = new("Workspace")
workspace.Name = "Workspace"
workspace.Parent = game
local terrain = new("Terrain")
terrain.Name = "Terrain"
terrain.Parent = workspace
local services = {}
function Inst.GetService(_, name)
	if name == "Workspace" then return workspace end
	if not services[name] then
		local s = new(name)
		s.Name = name
		s.Parent = game
		services[name] = s
	end
	return services[name]
end
-- modules: a test registers each converted file (tests/luau2lua.py) with MODULE(parent, name, path);
-- require() runs it once, with its own `script` (like Roblox), and returns what it returned.
MODULES = {}
function MODULE(parent, name, path)
	local m = new("ModuleScript")
	m.Name = name
	m.Parent = parent
	MODULES[m] = path
	return m
end
local cache = {}
require = function(m)
	if not MODULES[m] then error("require of a module the test did not register: " .. tostring(m and m.Name), 2) end
	if cache[m] == nil then
		local env = setmetatable({ script = m }, { __index = _G, __newindex = _G })
		local chunk = assert(loadfile(MODULES[m], "t", env))
		cache[m] = chunk()
	end
	return cache[m]
end
-- runs a converted LocalScript/Script file with its own `script`
function RUNSCRIPT(path, scr)
	local env = setmetatable({ script = scr or new("LocalScript") }, { __index = _G, __newindex = _G })
	return assert(loadfile(path, "t", env))()
end
table.find = table.find or function(t, v) for i, x in ipairs(t) do if x == v then return i end end return nil end
table.clone = table.clone or function(t) local c = {} for k, v in pairs(t) do c[k] = v end return c end
task = {
	spawn = function() end, delay = function() end, defer = function() end,
	wait = function() return 0 end,
}
wait = task.wait
tick = os.clock
typeof = function(v)
	if type(v) == "table" and rawget(v, "_p") then return "Instance" end
	if type(v) == "table" and v.__v3 then return "Vector3" end
	if type(v) == "table" and v.__cf then return "CFrame" end
	if type(v) == "table" and rawget(v, "_p") then return "Instance" end
	return type(v)
end

-- ---------------------------------------------------------------- dump
function DUMP(path)
	local out = {}
	for _, o in ipairs(workspace:GetDescendants()) do
		if isA(o, "BasePart") and o.Transparency < 1 then
			local c = o.CFrame
			local m = c.m
			local text = nil
			local extra = ""
			for _, g in ipairs(o:GetChildren()) do
				if g.ClassName == "SurfaceGui" then
					local textos = {}
					for _, t in ipairs(g:GetDescendants()) do
						if t.ClassName == "TextLabel" and t.Text then
							text = t.Text
							table.insert(textos, (tostring(t.Text):gsub('[\n"\\|]', " ")))
							if not extra:find('"tc"') then extra = extra .. string.format(',"tc":[%.3f,%.3f,%.3f]', t.TextColor3.R, t.TextColor3.G, t.TextColor3.B) end
						end
						if t.ClassName == "Frame" and not extra:find('"bg"') then extra = extra .. string.format(',"bg":[%.3f,%.3f,%.3f]', t.BackgroundColor3.R, t.BackgroundColor3.G, t.BackgroundColor3.B) end
						if t.ClassName == "ImageLabel" and not extra:find('"img"') then extra = extra .. ',"img":"' .. tostring(t.Image):gsub("%D", "") .. '"' end
					end
					extra = extra .. ',"fc":"' .. tostring(g.Face):gsub("^.*%.", "") .. '","txts":"' .. table.concat(textos, "|") .. '"'
				end
				if g.ClassName == "Texture" and not extra:find('"tx"') then
					extra = extra .. ',"tx":"' .. tostring(g.Texture):gsub("%D", "") .. '","tsu":' .. tostring(g.StudsPerTileU or 2)
				end
			end
			local light = nil
			for _, g in ipairs(o:GetChildren()) do
				if isA(g, "Light") then light = g.ClassName end
			end
			local tags = ""
			local anc = o.Parent
			while anc and anc ~= workspace do
				if anc.Name == "Transito" then tags = tags .. ',"tr":1' break end
				if anc.ClassName == "Model" and rawget(anc, "_p") and anc:FindFirstChild("DriveSeat") then tags = tags .. ',"car":1' break end
				anc = anc.Parent
			end
			if o.CanCollide == false then tags = tags .. ',"nc":1' end
			table.insert(out, string.format('{"c":"%s","n":"%s","sh":"%s","s":[%.3f,%.3f,%.3f],"p":[%.3f,%.3f,%.3f],"r":[%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f],"col":[%.3f,%.3f,%.3f],"m":"%s","t":%.2f,"rf":%.2f%s%s}',
				o.ClassName, tostring(o.Name):gsub('"', "'"), tostring(o.Shape or ""), o.Size.X, o.Size.Y, o.Size.Z, c.p.X, c.p.Y, c.p.Z,
				m[1][1], m[1][2], m[1][3], m[2][1], m[2][2], m[2][3], m[3][1], m[3][2], m[3][3],
				o.Color.R, o.Color.G, o.Color.B, tostring(o.Material), o.Transparency or 0, o.Reflectance or 0,
				text and (',"txt":"' .. tostring(text):gsub('[\n"\\]', " ") .. '"') or "", (light and (',"L":"' .. light .. '"') or "") .. tags .. extra))
		end
	end
	return "[" .. table.concat(out, ",\n") .. "]"
end


local grupos, separados = {}, {}
function Inst.RegisterCollisionGroup(_, n)
	if grupos[n] then error("Collision group already registered: " .. tostring(n)) end
	grupos[n] = true
end
function Inst.IsCollisionGroupRegistered(_, n) return grupos[n] == true end
function Inst.CollisionGroupSetCollidable(_, a, b, sim)
	for _, n in ipairs({ a, b }) do if n ~= "Default" and not grupos[n] then error("Collision group not found: " .. tostring(n)) end end
	separados[a .. "|" .. b], separados[b .. "|" .. a] = not sim or nil, not sim or nil
end
function Inst.CollisionGroupsAreCollidable(_, a, b) return not separados[a .. "|" .. b] end
function Inst.GetAttributeChangedSignal(o, k) local raw = rawget(o, "_p") raw["_ac_" .. k] = raw["_ac_" .. k] or (function() local sg = { handlers = {} } function sg:Connect(f) return conectar(self, f) end return sg end)() return raw["_ac_" .. k] end
function Inst.Emit() end
function Inst.AddAccessory(o, a) -- Humanoid: veste no personagem e solda no anexo de mesmo nome, como o Roblox
	assert(o.ClassName == "Humanoid" and (a.ClassName == "Accessory" or a.ClassName == "Hat"), "AddAccessory: Humanoid:AddAccessory(acessório)")
	a.Parent = o.Parent
end
function Inst.ScaleTo() end
function Inst.ScaleTo(o, f)
	local pv = o:GetPivot()
	for _, p in ipairs(o:GetDescendants()) do
		if isA(p, "BasePart") then
			local rel = pv:ToObjectSpace(p.CFrame)
			p.Size = p.Size * f
			p.CFrame = pv * cf(rel.p * f, rel.m)
			if p.PivotOffset then p.PivotOffset = cf(p.PivotOffset.p * f, p.PivotOffset.m) end
		elseif isA(p, "Attachment") and p.CFrame then -- os anexos encolhem junto, como no Roblox
			p.CFrame = cf(p.CFrame.p * f, p.CFrame.m)
		end
	end
end

-- ContextActionService: the bound actions are kept so a test can call them (ACAO(service, name) -> { fn, prio, teclas })
function Inst.BindActionAtPriority(o, nome, fn, _botao, prio, ...)
	local raw = rawget(o, "_p")
	raw._acoes = raw._acoes or {}
	raw._acoes[nome] = { fn = fn, prio = prio, teclas = { ... } }
end
function Inst.BindAction(o, nome, fn, botao, ...) Inst.BindActionAtPriority(o, nome, fn, botao, nil, ...) end
function Inst.UnbindAction(o, nome) local raw = rawget(o, "_p") if raw._acoes then raw._acoes[nome] = nil end end
function ACAO(servico, nome) local raw = rawget(servico, "_p") return raw._acoes and raw._acoes[nome] end

-- ---------------------------------------------------------------- additions for the graphics tier (Shared/Graficos)
table.clear = table.clear or function(t) for k in pairs(t) do t[k] = nil end end
EVENTS.GamepadConnected = true
EVENTS.GamepadDisconnected = true
EVENTS.PromptShown = true
EVENTS.PromptHidden = true
VALID.Camera.ViewportSize = true
-- pinhole projection like the engine's: (x px, y px, depth in studs), and whether it is inside the viewport
function Inst.WorldToViewportPoint(cam, p)
	local rel = cam.CFrame:PointToObjectSpace(p)
	local vs = rawget(cam, "_p").ViewportSize or Vector2.new(800, 600)
	local depth = -rel.Z
	if depth <= 1e-6 then return v3(0, 0, depth), false end
	local f = (vs.Y / 2) / math.tan(math.rad(rawget(cam, "_p").FieldOfView or 70) / 2)
	local x, y = vs.X / 2 + rel.X / depth * f, vs.Y / 2 - rel.Y / depth * f
	return v3(x, y, depth), x >= 0 and x <= vs.X and y >= 0 and y <= vs.Y
end
-- EfeitosCarro requires Shared.Graficos: tests written before it existed only register EfeitosCarro
local MODULE_ANTES = MODULE
function MODULE(parent, name, path)
	local m = MODULE_ANTES(parent, name, path)
	if name == "EfeitosCarro" and not parent:FindFirstChild("Graficos") then
		MODULE_ANTES(parent, "Graficos", (path:gsub("EfeitosCarro%.lua$", "Graficos.lua")))
	end
	return m
end

-- OTIM-C (additions): like Roblox, SetAttribute fires GetAttributeChangedSignal when the value changes;
-- GuiService:IsTenFootInterface() (GuiService._p.TenFoot or MOCK_TENFOOT); GetLastInputType also reads MOCK_ENTRADA; UserInputService:GetLastInputType();
-- ContextActionPriority values (Low 1000, Medium 2000, High 3000, as in the engine)
function Inst.SetAttribute(o, k, v)
	local raw = rawget(o, "_p")
	local antes = raw._attrs[k]
	raw._attrs[k] = v
	local sg = raw["_ac_" .. k]
	if sg and antes ~= v then FIRE(sg) end
end
function Inst.IsTenFootInterface(o) return rawget(o, "_p").TenFoot == true or MOCK_TENFOOT == true end
function Inst.GetLastInputType(o) return rawget(o, "_p").LastInputType or MOCK_ENTRADA or Enum.UserInputType.None end
rawset(Enum, "ContextActionPriority", { Low = { Value = 1000 }, Medium = { Value = 2000 }, Default = { Value = 2000 }, High = { Value = 3000 } })

-- OTIM-D: gamepad selection members on the GUI classes (Roblox has them on every GuiObject)
for _, cls in ipairs({ "TextButton", "ImageButton", "TextLabel", "Frame", "ScrollingFrame", "ImageLabel", "ViewportFrame", "TextBox" }) do
	for _, k in ipairs({ "SelectionImageObject", "NextSelectionUp", "NextSelectionDown", "NextSelectionLeft", "NextSelectionRight", "SelectionGroup",
		"SelectionBehaviorUp", "SelectionBehaviorDown", "SelectionBehaviorLeft", "SelectionBehaviorRight", "SelectionOrder" }) do
		if VALID[cls] then VALID[cls][k] = true end
	end
end

-- LOJA-2-4 (additions): MarketplaceService on the client. The prompts are recorded in MOCK_COMPRAS ({ tipo, id });
-- UserOwnsGamePassAsync answers MOCK_PASSES[id] == true and counts the calls in MOCK_CONSULTAS.
MOCK_COMPRAS, MOCK_PASSES, MOCK_CONSULTAS = {}, {}, 0
function Inst.PromptGamePassPurchase(_, _plr, id) table.insert(MOCK_COMPRAS, { "passe", id }) end
function Inst.PromptProductPurchase(_, _plr, id) table.insert(MOCK_COMPRAS, { "produto", id }) end
function Inst.UserOwnsGamePassAsync(_, _uid, id) MOCK_CONSULTAS = MOCK_CONSULTAS + 1 return MOCK_PASSES[id] == true end
EVENTS.PromptProductPurchaseFinished = true

-- ---------------------------------------------------------------- ROUBE-A (additions; joined from the Porto Solaris
-- and Chute e Rouba mocks): Players with simulated players, a DataStore in memory that can be told to fail, and
-- helpers for ProximityPrompts.
-- NOVO_JOGADOR(userId, nome) -> a Player in Players (fires PlayerAdded); SAIR(plr) removes it (fires PlayerRemoving).
-- DATASTORE_MEMORIA() -> store { dados = {}, falhar = 0 }; while falhar > 0 each call errors and falhar decreases
--   (falhar = math.huge: always fails). Use with MOCK_DATASTORE = function(nome) return store end.
-- PROMPT(prompt, plr) fires Triggered; PROMPT_SEGURAR(prompt, plr, true|false) fires PromptButtonHoldBegan/Ended.
EVENTS.PromptButtonHoldBegan = true
EVENTS.PromptButtonHoldEnded = true
EVENTS.PromptTriggered = true
VALID.Player = set(COMMON .. "UserId DisplayName Character AccountAge Team RespawnLocation CameraMinZoomDistance CameraMaxZoomDistance DevCameraOcclusionMode CameraMode DevTouchCameraMode DevComputerCameraMode")
local jogadores = {}
function Inst.GetPlayers(o)
	if o.ClassName ~= "Players" then return {} end
	local t = {}
	for i, p in ipairs(jogadores) do t[i] = p end
	return t
end
function Inst.GetPlayerByUserId(_, id) for _, p in ipairs(jogadores) do if p.UserId == id then return p end end end
function Inst.GetPlayerFromCharacter(_, ch) for _, p in ipairs(jogadores) do if ch ~= nil and p.Character == ch then return p end end end
function Inst.Kick(p) p._kicked = true end
function NOVO_JOGADOR(id, nome)
	local pl = game:GetService("Players")
	local p = new("Player")
	p.Name = nome or ("Jogador" .. tostring(id))
	p.UserId = id
	p.DisplayName = p.Name
	p.Parent = pl
	table.insert(jogadores, p)
	FIRE(pl.PlayerAdded, p)
	return p
end
function SAIR(p)
	for i, q in ipairs(jogadores) do if q == p then table.remove(jogadores, i) break end end
	FIRE(game:GetService("Players").PlayerRemoving, p)
	p.Parent = nil
end
local function copia(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = copia(x) end
	return t
end
function DATASTORE_MEMORIA()
	local st = { dados = {}, falhar = 0, chamadas = 0 }
	local function talvezFalhe()
		st.chamadas = st.chamadas + 1
		if st.falhar > 0 then
			st.falhar = st.falhar - 1
			error("DataStore falhou (simulado)", 3)
		end
	end
	function st:GetAsync(k) talvezFalhe() return copia(st.dados[k]) end
	function st:SetAsync(k, v) talvezFalhe() st.dados[k] = copia(v) end
	function st:RemoveAsync(k) talvezFalhe() local v = st.dados[k] st.dados[k] = nil return v end
	function st:UpdateAsync(k, f)
		talvezFalhe()
		local novo = f(copia(st.dados[k]))
		if novo ~= nil then st.dados[k] = copia(novo) end
		return copia(st.dados[k])
	end
	return st
end
function PROMPT(prompt, plr) FIRE(prompt.Triggered, plr) end
function PROMPT_SEGURAR(prompt, plr, comecou) FIRE(comecou and prompt.PromptButtonHoldBegan or prompt.PromptButtonHoldEnded, plr) end

-- ROUBE-V3-MAPA (additions): tags like Roblox (Instance:AddTag/HasTag/RemoveTag/GetTags; same store as
-- CollectionService:HasTag in a mock that has it). Stored in the instance's _p._tags set.
local function tagsDe(o) local raw = rawget(o, "_p") raw._tags = raw._tags or {} return raw._tags end
function Inst.AddTag(o, t) tagsDe(o)[t] = true end
function Inst.RemoveTag(o, t) tagsDe(o)[t] = nil end
function Inst.HasTag(o, t) return tagsDe(o)[t] == true end
function Inst.GetTags(o) local out = {} for t in pairs(tagsDe(o)) do table.insert(out, t) end table.sort(out) return out end

-- ---------------------------------------------------------------- Wild Waters (WILD-FATIA): Terrain voxels
-- Region3 alinhada à grade; WriteVoxels/ReadVoxels guardam voxels esparsos em VOXELS["i,j,k"] = { material, ocupação }
-- (índice = floor(coord / 4)); FillWedge só registra em TERRENO_LOG.cunhas. Erra como a engine em dimensões erradas.
Region3 = { new = function(a, b)
	local r = { __r3 = true, Min = a, Max = b, CFrame = CFrame.new((a + b) * 0.5), Size = b - a }
	function r.ExpandToGrid(self) return self end
	return r
end }
VOXELS, TERRENO_LOG = {}, { cunhas = {}, escritas = 0 }
local function idx(v) return math.floor(v / 4 + 0.5) end
function Inst.WriteVoxels(_, reg, res, mats, occ)
	if res ~= 4 then error("WriteVoxels: resolution must be 4", 2) end
	local nx, ny, nz = idx(reg.Size.X), idx(reg.Size.Y), idx(reg.Size.Z)
	if #mats ~= nx or #mats[1] ~= ny or #mats[1][1] ~= nz or #occ ~= nx then
		error(string.format("WriteVoxels: arrays %dx%dx%d != region %dx%dx%d", #mats, #mats[1], #mats[1][1], nx, ny, nz), 2)
	end
	local i0, j0, k0 = idx(reg.Min.X), idx(reg.Min.Y), idx(reg.Min.Z)
	for i = 1, nx do for j = 1, ny do for k = 1, nz do
		local m = mats[i][j][k]
		terrMat(m, "WriteVoxels")
		VOXELS[(i0 + i - 1) .. "," .. (j0 + j - 1) .. "," .. (k0 + k - 1)] = { m, occ[i][j][k] }
	end end end
	TERRENO_LOG.escritas = TERRENO_LOG.escritas + 1
end
function Inst.ReadVoxels(_, reg, res)
	local nx, ny, nz = idx(reg.Size.X), idx(reg.Size.Y), idx(reg.Size.Z)
	local i0, j0, k0 = idx(reg.Min.X), idx(reg.Min.Y), idx(reg.Min.Z)
	local mats, occ = { Size = Vector3.new(nx, ny, nz) }, { Size = Vector3.new(nx, ny, nz) }
	for i = 1, nx do
		mats[i], occ[i] = {}, {}
		for j = 1, ny do
			mats[i][j], occ[i][j] = {}, {}
			for k = 1, nz do
				local v = VOXELS[(i0 + i - 1) .. "," .. (j0 + j - 1) .. "," .. (k0 + k - 1)]
				mats[i][j][k], occ[i][j][k] = v and v[1] or "Material.Air", v and v[2] or 0
			end
		end
	end
	return mats, occ
end
MATERIAL_CORES = {}
function Inst.SetMaterialColor(_, m, c) terrMat(m, "SetMaterialColor") MATERIAL_CORES[m] = c end
function Inst.GetMaterialColor(_, m) return MATERIAL_CORES[m] end
function Inst.FillWedge(_, c, size, m)
	if type(c) ~= "table" or not c.__cf then error("FillWedge: CFrame expected", 2) end
	terrMat(m, "FillWedge")
	table.insert(TERRENO_LOG.cunhas, { c, size, m })
end

-- ---------------------------------------------------------------- FACELESS (acréscimos)
-- Content.fromUri; CollectionService de verdade (AddTag/RemoveTag/HasTag/GetTagged e sinais por etiqueta); classes novas com nomes conferidos.
Content = { fromUri = function(u) return { __type = "Content", Uri = u } end, none = { __type = "Content" } }
VALID.Decal = set(COMMON .. "Texture Face Color3 Transparency ZIndex NormalMapContent RoughnessMapContent MetalnessMapContent")
VALID.PathfindingModifier = set(COMMON .. "Label PassThrough")
VALID.EqualizerSoundEffect = set(COMMON .. "HighGain MidGain LowGain Enabled Priority")
VALID.ReverbSoundEffect = set(COMMON .. "DecayTime Density Diffusion DryLevel WetLevel Enabled Priority")
VALID.SoundGroup = set(COMMON .. "Volume")
VALID.BloomEffect = set(COMMON .. "Intensity Size Threshold Enabled")
VALID.Atmosphere = set(COMMON .. "Density Offset Color Decay Glare Haze")
VALID.AudioAnalyzer = set(COMMON .. "SpectrumEnabled WindowSize")
-- voz do microfone (Eco, Voz): cada classe só aceita o que o API-Dump lista; Active do microfone é só leitura (o Roblox liga)
VALID.AudioDeviceInput = set(COMMON .. "Player Muted Volume AccessType")
VALID.AudioDeviceOutput = set(COMMON .. "Player")
VALID.AudioFilter = set(COMMON .. "FilterType Frequency Q Gain Bypass")
VALID.AudioDistortion = set(COMMON .. "Level Bypass")
VALID.AudioFader = set(COMMON .. "Volume Bypass")
VALID.AudioEcho = set(COMMON .. "DelayTime Feedback WetLevel DryLevel RampTime Bypass")
VALID.AudioReverb = set(COMMON .. "DecayRatio DecayTime Density Diffusion DryLevel EarlyDelayTime HighCutFrequency LateDelayTime LowShelfFrequency LowShelfGain ReferenceFrequency WetLevel Bypass")
VALID.AudioCompressor = set(COMMON .. "Attack MakeupGain Ratio Release Threshold Bypass")
VALID.AudioEmitter = set(COMMON .. "AudioInteractionGroup SimulationFidelity AcousticSimulationEnabled")
VALID.AudioListener = set(COMMON .. "AudioInteractionGroup SimulationFidelity AcousticSimulationEnabled")
local function curva(nome, fim)
	Inst["Set" .. nome .. "Attenuation"] = function(o, c)
		if o.ClassName ~= "AudioEmitter" and o.ClassName ~= "AudioListener" then error("Set" .. nome .. "Attenuation is not a valid member of " .. o.ClassName, 2) end
		for d, v in pairs(c) do if type(d) ~= "number" or type(v) ~= "number" or d < 0 or d > fim or v < 0 or v > 1 then error("curva inválida: " .. tostring(d) .. " = " .. tostring(v), 2) end end
		rawget(o, "_p")["_" .. nome] = c
	end
end
curva("Distance", math.huge)
curva("Angle", 180)
VALID.Wire = set(COMMON .. "SourceInstance TargetInstance SourceName TargetName")
VALID.CanvasGroup = set(GUI .. "GroupColor3 GroupTransparency")
local TAG_ADD, TAG_DEL = {}, {}
local function sinalTag(t, k) t[k] = t[k] or signal() return t[k] end
local function noJogo(o) while o do if o == game then return true end o = o.Parent end return false end
local addI, remI, hasI = Inst.AddTag, Inst.RemoveTag, Inst.HasTag
local ETIQUETADOS = {} -- etiqueta -> objetos na ordem em que a receberam (percorrer o jogo inteiro a cada consulta deixava os testes lentos)
local function anotar(o, t)
	local l = ETIQUETADOS[t] or { tem = {} }
	ETIQUETADOS[t] = l
	if not l.tem[o] then
		l.tem[o] = true
		table.insert(l, o)
	end
end
function Inst.AddTag(o, a, b)
	if o.ClassName ~= "CollectionService" then addI(o, a) b, a = a, o else addI(a, b) end
	anotar(a, b)
	if TAG_ADD[b] and noJogo(a) then FIRE(TAG_ADD[b], a) end
end
function Inst.RemoveTag(o, a, b)
	if o.ClassName ~= "CollectionService" then remI(o, a) b, a = a, o else remI(a, b) end
	if TAG_DEL[b] then FIRE(TAG_DEL[b], a) end
end
function Inst.HasTag(o, a, b) if o.ClassName ~= "CollectionService" then return hasI(o, a) end return hasI(a, b) end
function Inst.GetTagged(_, t)
	local r = {}
	for _, o in ipairs(ETIQUETADOS[t] or {}) do if (rawget(o, "_p")._tags or {})[t] and noJogo(o) then table.insert(r, o) end end
	return r
end
-- como no Roblox: os sinais disparam quando o objeto etiquetado entra no jogo ou sai dele, com toda a árvore dele
local gravar = meta.__newindex
local function percorrer(o, sinais)
	for t in pairs(rawget(o, "_p")._tags or {}) do if sinais[t] then FIRE(sinais[t], o) end end
	for _, c in ipairs(rawget(o, "_c")) do percorrer(c, sinais) end
end
meta.__newindex = function(o, k, v)
	if k ~= "Parent" then return gravar(o, k, v) end
	local antes = noJogo(o)
	gravar(o, k, v)
	local agora = noJogo(o)
	if agora and not antes and rawget(o, "_p").ClassName == "Model" and o:FindFirstChildOfClass("Humanoid") then -- medido no Roblox: o Humanoid religa a colisão do tronco
		for _, n in ipairs({ "UpperTorso", "LowerTorso" }) do local p = o:FindFirstChild(n) if p then p.CanCollide = true end end
	end
	if antes ~= agora then percorrer(o, agora and TAG_ADD or TAG_DEL) end
end
-- a cópia tem etiquetas próprias e nenhuma conexão do original
local clonar = Inst.Clone
function Inst.Clone(o, mapa)
	local c = clonar(o, mapa)
	local p = rawget(c, "_p")
	if p._tags then
		p._tags = table.clone and table.clone(p._tags) or copia(p._tags)
		for t in pairs(p._tags) do anotar(c, t) end
	end
	for k in pairs(EVENTS) do p[k] = nil end
	return c
end
function Inst.GetInstanceAddedSignal(_, t) return sinalTag(TAG_ADD, t) end
function Inst.GetInstanceRemovedSignal(_, t) return sinalTag(TAG_DEL, t) end
-- cliente: propriedades conferidas no API-Dump e sinais que só o aparelho tem (tests/cliente_mock.lua usa)
for _, k in ipairs({ "TouchTap", "MenuClosed", "CharacterRemoving", "SelectionGained", "Loaded", "Idled", "PlaybackLoudnessChanged" }) do EVENTS[k] = true end
for w in string.gmatch("LocaleId MembershipType ReplicationFocus DevComputerMovementMode DevTouchMovementMode", "%S+") do VALID.Player[w] = true end
VALID.Camera.Focus = true
for w in string.gmatch("Volume Playing EmitterSize PlaybackRegionsEnabled PlaybackRegion PlayOnRemove TimeLength IsLoaded PlaybackLoudness AudioContent", "%S+") do VALID.Sound[w] = true end
VALID.CompressorSoundEffect = set(COMMON .. "Attack GainMakeup Ratio Release SideChain Threshold Enabled Priority")
VALID.PitchShiftSoundEffect = set(COMMON .. "Octave Enabled Priority")
VALID.TextButton.Modal, VALID.UIStroke.ZIndex, VALID.UIStroke.StrokeSizingMode, VALID.UIStroke.BorderStrokePosition = true, true, true, true
-- UDim2 soma, subtrai e interpola
local U2 = {}
U2.__add = function(a, b) return UDim2.new(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset) end
U2.__sub = function(a, b) return UDim2.new(a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset, a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset) end
local novoU2 = UDim2.new
UDim2.new = function(...) return setmetatable(novoU2(...), U2) end
-- cliente 3D: sinais, propriedades (conferidas no API-Dump pelo lint) e valores de fábrica
for _, k in ipairs({ "AttributeChanged", "CharacterAppearanceLoaded", "PromptShown", "PromptHidden", "PromptButtonHoldBegan", "PromptButtonHoldEnded" }) do EVENTS[k] = true end
local setAttr = Inst.SetAttribute
function Inst.SetAttribute(o, k, v)
	local antes = rawget(o, "_p")._attrs[k]
	setAttr(o, k, v)
	if antes ~= v and rawget(o, "_p").AttributeChanged then FIRE(rawget(o, "_p").AttributeChanged, k) end
end
getmetatable(CFrame.new()).__eq = function(a, b)
	if (a.p - b.p).Magnitude > 0 then return false end
	for i = 1, 3 do for j = 1, 3 do if a.m[i][j] ~= b.m[i][j] then return false end end end
	return true
end
local function vale(classes, nomes) for c in classes:gmatch("%S+") do if VALID[c] then for w in nomes:gmatch("%S+") do VALID[c][w] = true end end end end
vale("Decal Texture Part MeshPart WedgePart CornerWedgePart", "LocalTransparencyModifier")
vale("Part MeshPart", "PivotOffset AssemblyLinearVelocity Shape Reflectance")
vale("SurfaceGui BillboardGui", "Brightness LightInfluence PixelsPerStud SizingMode ClipsDescendants MaxDistance AlwaysOnTop Enabled Adornee Face Size StudsOffset ZIndexBehavior ResetOnSpawn")
vale("Humanoid", "RequiresNeck BreakJointsOnDeath EvaluateStateMachine PlatformStand DisplayDistanceType HealthDisplayType CameraOffset HipHeight FloorMaterial MoveDirection")
vale("Sound", "RollOffMode RollOffMinDistance RollOffMaxDistance SoundGroup PlaybackSpeed")
vale("Attachment", "WorldPosition WorldCFrame CFrame Position")
vale("ImageLabel", "IsLoaded")
vale("AudioAnalyzer", "RmsLevel PeakLevel")
local FABRICA = {
	Humanoid = { CameraOffset = Vector3.new(), HipHeight = 2 }, Motor6D = { Transform = CFrame.new() }, Bone = { Transform = CFrame.new() },
	Sound = { TimeLength = 1.5, PlaybackSpeed = 1, Volume = 0.5 }, Decal = { Transparency = 0 }, ImageLabel = { IsLoaded = true }, AudioAnalyzer = { RmsLevel = 0, PeakLevel = 0 }, SpotLight = { Shadows = false }, PointLight = { Shadows = false },
}
for _, c in ipairs({ "Part", "MeshPart", "WedgePart" }) do FABRICA[c] = { Transparency = 0, LocalTransparencyModifier = 0 } end
local novoAntes = Instance.new
Instance.new = function(c, pai)
	local o = novoAntes(c, pai)
	for k, v in pairs(FABRICA[c] or {}) do if rawget(o, "_p")[k] == nil then rawget(o, "_p")[k] = v end end
	return o
end
function Inst.GetAttributes(o) local t = {} for k, v in pairs(rawget(o, "_p")._attrs) do t[k] = v end return t end
do -- Vector2 com conta e tamanho; LayerCollector
	local W = {}
	local function v2(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, W) end
	W.__index = function(v, k)
		if k == "Magnitude" then return math.sqrt(v.X * v.X + v.Y * v.Y) end
		if k == "Unit" then local m = math.sqrt(v.X * v.X + v.Y * v.Y) return v2(v.X / m, v.Y / m) end
	end
	W.__add = function(a, b) return v2(a.X + b.X, a.Y + b.Y) end
	W.__sub = function(a, b) return v2(a.X - b.X, a.Y - b.Y) end
	W.__mul = function(a, b) if type(a) == "number" then a, b = b, a end return type(b) == "number" and v2(a.X * b, a.Y * b) or v2(a.X * b.X, a.Y * b.Y) end
	W.__div = function(a, b) return type(b) == "number" and v2(a.X / b, a.Y / b) or v2(a.X / b.X, a.Y / b.Y) end
	W.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
	Vector2 = { new = v2, zero = v2(0, 0), one = v2(1, 1) }
	local isaAntes = Inst.IsA
	function Inst.IsA(o, c)
		if c == "LayerCollector" then return ({ ScreenGui = 1, SurfaceGui = 1, BillboardGui = 1 })[o.ClassName] ~= nil end
		return isaAntes(o, c)
	end
end

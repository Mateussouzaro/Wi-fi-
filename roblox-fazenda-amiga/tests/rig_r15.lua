-- A blocky R15 avatar for the tests: the parts and the Motor6D joints the engine builds for a character
-- (names, Part0/Part1, C0/C1), and a solver that places the parts from the joints like the engine does.
local V = Vector3.new
local PECAS = {
	-- name, size, colour, joint name, parent part, C0 (in the parent), C1 (in the part)
	{ "LowerTorso", V(2, 0.4, 1), { 30, 60, 200 }, "Root", "HumanoidRootPart", V(0, -0.8, 0), V(0, 0, 0) },
	{ "UpperTorso", V(2, 1.6, 1), { 250, 210, 30 }, "Waist", "LowerTorso", V(0, 0.2, 0), V(0, -0.8, 0) },
	{ "Head", V(1.2, 1.2, 1.2), { 240, 190, 150 }, "Neck", "UpperTorso", V(0, 0.8, 0), V(0, -0.6, 0) },
	{ "RightUpperLeg", V(1, 1.2, 1), { 30, 60, 200 }, "RightHip", "LowerTorso", V(0.5, -0.2, 0), V(0, 0.6, 0) },
	{ "RightLowerLeg", V(0.9, 1.2, 0.9), { 245, 245, 245 }, "RightKnee", "RightUpperLeg", V(0, -0.6, 0), V(0, 0.6, 0) },
	{ "RightFoot", V(1, 0.4, 1.3), { 25, 25, 30 }, "RightAnkle", "RightLowerLeg", V(0, -0.6, 0), V(0, 0.2, 0.15) },
	{ "LeftUpperLeg", V(1, 1.2, 1), { 30, 60, 200 }, "LeftHip", "LowerTorso", V(-0.5, -0.2, 0), V(0, 0.6, 0) },
	{ "LeftLowerLeg", V(0.9, 1.2, 0.9), { 245, 245, 245 }, "LeftKnee", "LeftUpperLeg", V(0, -0.6, 0), V(0, 0.6, 0) },
	{ "LeftFoot", V(1, 0.4, 1.3), { 25, 25, 30 }, "LeftAnkle", "LeftLowerLeg", V(0, -0.6, 0), V(0, 0.2, 0.15) },
	{ "RightUpperArm", V(1, 1.2, 1), { 250, 210, 30 }, "RightShoulder", "UpperTorso", V(1, 0.6, 0), V(-0.5, 0.5, 0) },
	{ "RightLowerArm", V(0.9, 1.1, 0.9), { 240, 190, 150 }, "RightElbow", "RightUpperArm", V(0, -0.6, 0), V(0, 0.55, 0) },
	{ "LeftUpperArm", V(1, 1.2, 1), { 250, 210, 30 }, "LeftShoulder", "UpperTorso", V(-1, 0.6, 0), V(0.5, 0.5, 0) },
	{ "LeftLowerArm", V(0.9, 1.1, 0.9), { 240, 190, 150 }, "LeftElbow", "LeftUpperArm", V(0, -0.6, 0), V(0, 0.55, 0) },
}
function MONTAR_R15(ch, hrp)
	hrp.Size = V(2, 2, 1)
	hrp.Transparency = 1
	ch.PrimaryPart = hrp
	for _, d in ipairs(PECAS) do
		local p = Instance.new("Part")
		p.Name = d[1]
		p.Size = d[2]
		p.Color = Color3.fromRGB(d[3][1], d[3][2], d[3][3])
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = hrp.CFrame
		p.Parent = ch
		local mo = Instance.new("Motor6D")
		mo.Name = d[4]
		mo.Part0 = ch:FindFirstChild(d[5])
		mo.Part1 = p
		mo.C0 = CFrame.new(d[6])
		mo.C1 = CFrame.new(d[7])
		mo.Parent = p
	end
	RESOLVER_R15(ch)
end
-- the engine's joint solver: parents first, Part1 = Part0 * C0 * C1^-1
function RESOLVER_R15(ch)
	for _, d in ipairs(PECAS) do
		local p = ch:FindFirstChild(d[1])
		local mo = p and p:FindFirstChild(d[4])
		if mo then p.CFrame = mo.Part0.CFrame * mo.C0 * mo.C1:Inverse() end
	end
end
-- the angle (rad) a joint's C0 is turned from its rest C0 around the parent's X axis
function ANGULO_JUNTA(mo, base)
	local c = { (mo.C0 * base:Inverse()):GetComponents() }
	return math.atan2(c[11], c[12])
end

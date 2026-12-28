-- Corpos R15 de verdade (Story: FACELESS-SISTEMAS): tamanho das partes e anexos das juntas medidos dentro do Roblox com
-- CreateHumanoidModelFromDescriptionAsync em quatro proporções. O simulador não tem corpo; as poses de Shared/Pose são conferidas aqui.
local R = {
	{ nome = "normal", quadril = 2.192,
		partes = { Head = {1.159,1.182,1.161}, HumanoidRootPart = {2,2,1}, LeftFoot = {1.009,0.312,1.001}, LeftHand = {0.984,0.316,1.028}, LeftLowerArm = {1.001,1.118,1.002}, LeftLowerLeg = {0.993,1.301,0.973}, LeftUpperArm = {1.001,1.242,1.002}, LeftUpperLeg = {0.993,1.363,0.973}, LowerTorso = {1.991,0.401,1.004}, RightFoot = {1.009,0.312,1.001}, RightHand = {0.984,0.316,1.028}, RightLowerArm = {1.001,1.118,1.002}, RightLowerLeg = {0.993,1.301,0.973}, RightUpperArm = {1.001,1.242,1.002}, RightUpperLeg = {0.993,1.363,0.973}, UpperTorso = {1.943,1.698,1.004} },
		juntas = { { "LeftWrist", "LeftLowerArm", "LeftHand", {0,-0.532,0}, {0,0.132,0} }, { "RightWrist", "RightLowerArm", "RightHand", {0,-0.532,0}, {0,0.132,0} }, { "LeftElbow", "LeftUpperArm", "LeftLowerArm", {0,-0.355,0}, {0,0.275,0} }, { "RightElbow", "RightUpperArm", "RightLowerArm", {0,-0.355,0}, {0,0.275,0} }, { "LeftShoulder", "UpperTorso", "LeftUpperArm", {-0.972,0.598,0}, {0.501,0.419,0} }, { "RightShoulder", "UpperTorso", "RightUpperArm", {0.972,0.598,0}, {-0.501,0.419,0} }, { "LeftAnkle", "LeftLowerLeg", "LeftFoot", {0,-0.596,0}, {0,0.106,0} }, { "LeftKnee", "LeftUpperLeg", "LeftLowerLeg", {0,-0.449,0}, {0,0.413,0} }, { "Waist", "LowerTorso", "UpperTorso", {0,0.2,0}, {0,-0.849,0} }, { "LeftHip", "LowerTorso", "LeftUpperLeg", {-0.498,-0.2,0}, {0,0.471,0} }, { "RightAnkle", "RightLowerLeg", "RightFoot", {0,-0.596,0}, {0,0.106,0} }, { "RightKnee", "RightUpperLeg", "RightLowerLeg", {0,-0.449,0}, {0,0.413,0} }, { "Root", "HumanoidRootPart", "LowerTorso", {0,-1,0}, {0,-0.2,0} }, { "RightHip", "LowerTorso", "RightUpperLeg", {0.498,-0.2,0}, {0,0.471,0} }, { "Neck", "UpperTorso", "Head", {0,0.849,0}, {0,-0.576,0} } } },
	{ nome = "alto", quadril = 3.099,
		partes = { Head = {1.127,1.133,1.128}, HumanoidRootPart = {2,2.1,1}, LeftFoot = {1.079,0.399,1.129}, LeftHand = {1.066,0.37,1.231}, LeftLowerArm = {1.129,1.482,1.132}, LeftLowerLeg = {1.023,1.887,1.023}, LeftUpperArm = {1.129,1.647,1.132}, LeftUpperLeg = {1.023,1.924,1.023}, LowerTorso = {2.066,0.55,1.14}, RightFoot = {1.079,0.399,1.129}, RightHand = {1.066,0.37,1.231}, RightLowerArm = {1.129,1.482,1.132}, RightLowerLeg = {1.023,1.887,1.023}, RightUpperArm = {1.129,1.647,1.132}, RightUpperLeg = {1.023,1.924,1.023}, UpperTorso = {2.066,2.199,1.14} },
		juntas = { { "LeftWrist", "LeftLowerArm", "LeftHand", {0.001,-0.706,0}, {0.001,0.154,0} }, { "RightWrist", "RightLowerArm", "RightHand", {0,-0.706,0}, {0,0.154,0} }, { "LeftElbow", "LeftUpperArm", "LeftLowerArm", {0.001,-0.471,0}, {0.001,0.365,0} }, { "RightElbow", "RightUpperArm", "RightLowerArm", {0,-0.471,0}, {0,0.364,0} }, { "LeftShoulder", "UpperTorso", "LeftUpperArm", {-1.033,0.774,0}, {0.565,0.556,0} }, { "RightShoulder", "UpperTorso", "RightUpperArm", {1.033,0.774,0}, {-0.565,0.556,0} }, { "LeftAnkle", "LeftLowerLeg", "LeftFoot", {0,-0.865,0}, {0,0.136,0} }, { "LeftKnee", "LeftUpperLeg", "LeftLowerLeg", {0,-0.634,0}, {0,0.599,0} }, { "Waist", "LowerTorso", "UpperTorso", {0,0.275,0}, {0,-1.1,0} }, { "LeftHip", "LowerTorso", "LeftUpperLeg", {-0.517,-0.275,0}, {0,0.665,0} }, { "RightAnkle", "RightLowerLeg", "RightFoot", {0,-0.865,0}, {0,0.136,0} }, { "RightKnee", "RightUpperLeg", "RightLowerLeg", {0,-0.634,0}, {0,0.6,0} }, { "Root", "HumanoidRootPart", "LowerTorso", {0,-1.05,0}, {0,-0.275,0} }, { "RightHip", "LowerTorso", "RightUpperLeg", {0.516,-0.275,0}, {0,0.665,0} }, { "Neck", "UpperTorso", "Head", {0,1.1,0}, {0,-0.552,0} } } },
	{ nome = "baixo", quadril = 1.8,
		partes = { Head = {1.196,1.203,1.198}, HumanoidRootPart = {1.4,1.8,1}, LeftFoot = {0.7,0.27,1}, LeftHand = {0.7,0.27,1}, LeftLowerArm = {0.7,0.947,1}, LeftLowerLeg = {0.7,1.074,1}, LeftUpperArm = {0.7,1.052,1}, LeftUpperLeg = {0.7,1.095,1}, LowerTorso = {1.4,0.36,1}, RightFoot = {0.7,0.27,1}, RightHand = {0.7,0.27,1}, RightLowerArm = {0.7,0.947,1}, RightLowerLeg = {0.7,1.074,1}, RightUpperArm = {0.7,1.052,1}, RightUpperLeg = {0.7,1.095,1}, UpperTorso = {1.4,1.44,1} },
		juntas = { { "LeftWrist", "LeftLowerArm", "LeftHand", {0,-0.451,0}, {0,0.113,0} }, { "RightWrist", "RightLowerArm", "RightHand", {0,-0.451,0}, {0,0.113,0} }, { "LeftElbow", "LeftUpperArm", "LeftLowerArm", {0,-0.301,0}, {0,0.233,0} }, { "RightElbow", "RightUpperArm", "RightLowerArm", {0,-0.301,0}, {0,0.233,0} }, { "LeftShoulder", "UpperTorso", "LeftUpperArm", {-0.7,0.507,0}, {0.35,0.355,0} }, { "RightShoulder", "UpperTorso", "RightUpperArm", {0.7,0.507,0}, {-0.35,0.355,0} }, { "LeftAnkle", "LeftLowerLeg", "LeftFoot", {0,-0.492,0}, {0,0.092,0} }, { "LeftKnee", "LeftUpperLeg", "LeftLowerLeg", {0,-0.361,0}, {0,0.341,0} }, { "Waist", "LowerTorso", "UpperTorso", {0,0.18,0}, {0,-0.72,0} }, { "LeftHip", "LowerTorso", "LeftUpperLeg", {-0.35,-0.18,0}, {0,0.379,0} }, { "RightAnkle", "RightLowerLeg", "RightFoot", {0,-0.492,0}, {0,0.092,0} }, { "RightKnee", "RightUpperLeg", "RightLowerLeg", {0,-0.361,0}, {0,0.341,0} }, { "Root", "HumanoidRootPart", "LowerTorso", {0,-0.9,0}, {0,-0.18,0} }, { "RightHip", "LowerTorso", "RightUpperLeg", {0.35,-0.18,0}, {0,0.379,0} }, { "Neck", "UpperTorso", "Head", {0,0.72,0}, {0,-0.586,0} } } },
	{ nome = "esguio", quadril = 2.773,
		partes = { Head = {1.072,1.133,1.074}, HumanoidRootPart = {1.4,2.1,1}, LeftFoot = {0.721,0.357,1.004}, LeftHand = {0.663,0.37,1.094}, LeftLowerArm = {0.702,1.334,1.006}, LeftLowerLeg = {0.683,1.629,0.909}, LeftUpperArm = {0.702,1.482,1.006}, LeftUpperLeg = {0.683,1.79,0.909}, LowerTorso = {1.38,0.422,1.013}, RightFoot = {0.721,0.357,1.004}, RightHand = {0.663,0.37,1.094}, RightLowerArm = {0.702,1.334,1.006}, RightLowerLeg = {0.683,1.629,0.909}, RightUpperArm = {0.702,1.482,1.006}, RightUpperLeg = {0.683,1.79,0.909}, UpperTorso = {1.267,2.023,1.013} },
		juntas = { { "LeftWrist", "LeftLowerArm", "LeftHand", {0,-0.635,0}, {0,0.154,0} }, { "RightWrist", "RightLowerArm", "RightHand", {0,-0.635,0}, {0,0.154,0} }, { "LeftElbow", "LeftUpperArm", "LeftLowerArm", {0,-0.424,0}, {0,0.328,0} }, { "RightElbow", "RightUpperArm", "RightLowerArm", {0,-0.424,0}, {0,0.328,0} }, { "LeftShoulder", "UpperTorso", "LeftUpperArm", {-0.634,0.712,0}, {0.351,0.5,0} }, { "RightShoulder", "UpperTorso", "RightUpperArm", {0.634,0.712,0}, {-0.351,0.5,0} }, { "LeftAnkle", "LeftLowerLeg", "LeftFoot", {0,-0.747,0}, {0,0.121,0} }, { "LeftKnee", "LeftUpperLeg", "LeftLowerLeg", {0,-0.59,0}, {0,0.518,0} }, { "Waist", "LowerTorso", "UpperTorso", {0,0.211,0}, {0,-1.012,0} }, { "LeftHip", "LowerTorso", "LeftUpperLeg", {-0.345,-0.211,0}, {0,0.619,0} }, { "RightAnkle", "RightLowerLeg", "RightFoot", {0,-0.747,0}, {0,0.121,0} }, { "RightKnee", "RightUpperLeg", "RightLowerLeg", {0,-0.59,0}, {0,0.518,0} }, { "Root", "HumanoidRootPart", "LowerTorso", {0,-1.05,0}, {0,-0.211,0} }, { "RightHip", "LowerTorso", "RightUpperLeg", {0.345,-0.211,0}, {0,0.619,0} }, { "Neck", "UpperTorso", "Head", {0,1.012,0}, {0,-0.552,0} } } },
}
--- partes do corpo com as juntas giradas: transf = { [junta] = CFrame }, raiz = CFrame da HumanoidRootPart -> { nome = CFrame }
function DOBRAR(rig, transf, raiz)
	local r = {}
	local function anda(nome, cf)
		r[nome] = cf
		for _, j in ipairs(rig.juntas) do
			if j[2] == nome then anda(j[3], cf * CFrame.new(j[4][1], j[4][2], j[4][3]) * (transf[j[1]] or CFrame.new()) * CFrame.new(-j[5][1], -j[5][2], -j[5][3])) end
		end
	end
	anda("HumanoidRootPart", raiz)
	return r
end
--- quanto o corpo ocupa ao longo de um eixo do mundo -> menor, maior, nome da parte do menor, nome da do maior
function EXTREMOS(rig, r, eixo, so)
	local a, b, na, nb = math.huge, -math.huge, nil, nil
	for nome, cf in pairs(r) do
		if nome ~= "HumanoidRootPart" and (not so or so[nome]) then
			local t = rig.partes[nome]
			local m = (math.abs(cf.RightVector:Dot(eixo)) * t[1] + math.abs(cf.UpVector:Dot(eixo)) * t[2] + math.abs(cf.LookVector:Dot(eixo)) * t[3]) / 2
			local c = cf.Position:Dot(eixo)
			if c - m < a then a, na = c - m, nome end
			if c + m > b then b, nb = c + m, nome end
		end
	end
	return a, b, na, nb
end
--- põe em ch (que já tem HumanoidRootPart) os membros, os anexos e as juntas deste corpo -> ch
function MONTAR_R15(ch, rig)
	for nome, t in pairs(rig.partes) do
		if nome ~= "HumanoidRootPart" then
			local velho = ch:FindFirstChild(nome)
			if velho then velho:Destroy() end
			local p = Instance.new("MeshPart")
			p.Name, p.Size, p.Transparency = nome, Vector3.new(t[1], t[2], t[3]), 0
			p.Parent = ch
		end
	end
	for _, j in ipairs(rig.juntas) do
		local m = ch:FindFirstChild(j[1], true) or Instance.new("Motor6D")
		for i = 2, 3 do
			local a = Instance.new("Attachment")
			a.Name, a.CFrame = j[1] .. "RigAttachment", CFrame.new(j[i + 2][1], j[i + 2][2], j[i + 2][3])
			a.Parent = ch[j[i]]
		end
		m.Name, m.Part0, m.Part1, m.C0, m.C1, m.Transform = j[1], ch[j[2]], ch[j[3]], CFrame.new(j[4][1], j[4][2], j[4][3]), CFrame.new(j[5][1], j[5][2], j[5][3]), CFrame.new()
		m.Parent = ch[j[3]]
	end
	return POR_R15(ch, rig)
end
--- leva os membros para onde as juntas mandam agora e as cascas do uniforme atrás deles (o Roblox faz isso sozinho) -> ch
function POR_R15(ch, rig)
	local transf = {}
	for _, j in ipairs(rig.juntas) do
		local m = ch[j[3]]:FindFirstChild(j[1])
		transf[j[1]] = m and m.Transform or nil
	end
	for nome, cf in pairs(DOBRAR(rig, transf, ch.HumanoidRootPart.CFrame)) do ch[nome].CFrame = cf end
	for _, w in ipairs(ch:GetDescendants()) do if w:IsA("Weld") and w.Name == "Costura" then w.Part1.CFrame = w.Part0.CFrame * w.C0 end end
	return ch
end
return R

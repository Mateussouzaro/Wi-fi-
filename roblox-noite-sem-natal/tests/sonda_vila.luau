-- NOITE SEM NATAL: sonda somente-leitura do kit da vila num servidor real (Story: NOITE-FATIA).
-- python3 tools/sonda_no_roblox.py tests/sonda_vila.luau noite-vila-sonda.json
-- Para cada malha vila_*: classes, MeshParts (tamanho, posição, LookVector, TextureID, colisão), e o abeto do Wild Waters
-- (veg_arvores, mesmo criador). Também mede se Heartbeat roda na sessão e se o PathfindingService calcula um caminho.
local HttpService = game:GetService("HttpService")
local IS = game:GetService("InsertService")
local IDS = { vila_casa_vila = 92147921786219, vila_chale = 79602474617355, vila_loja = 82497057708006, vila_poste = 82550366920899,
	vila_cerca = 84227721797099, vila_banco = 130584816972097, vila_presente_embrulhado = 103930108861105,
	vila_arvore = 87481023555189, vila_boneco_neve = 117274433160039, vila_caminhonete = 89191096233814,
	vila_coreto = 127953091110268, vila_placa_vila = 110932100755143, vila_guirlanda = 74891124691205,
	vila_boneca = 70835190659657, vila_chave = 98114681899965, veg_arvores = 137098994480554 }
local function r3(v) return { math.floor(v.X * 1000 + 0.5) / 1000, math.floor(v.Y * 1000 + 0.5) / 1000, math.floor(v.Z * 1000 + 0.5) / 1000 } end
local R = { modelos = {} }
for k, id in pairs(IDS) do
	local r = {}
	R.modelos[k] = r
	local ok, m = pcall(function() return IS:LoadAsset(id) end)
	if not ok then r.erro = tostring(m) continue end
	local classes = {}
	for _, d in ipairs(m:GetDescendants()) do classes[d.ClassName] = (classes[d.ClassName] or 0) + 1 end
	r.classes = classes
	local partes = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			partes[d.Name] = { size = r3(d.Size), pos = r3(d.Position), look = r3(d.CFrame.LookVector), tex = d:IsA("MeshPart") and d.TextureID ~= "" or nil,
				pai = d.Parent.Name, cc = d.CanCollide, anc = d.Anchored, cf = d:IsA("MeshPart") and tostring(d.CollisionFidelity) or nil,
				dbl = d:IsA("MeshPart") and d.DoubleSided or nil, sa = d:FindFirstChildOfClass("SurfaceAppearance") ~= nil }
		end
	end
	r.partes = partes
	m:Destroy()
end
local n = 0
local c = game:GetService("RunService").Heartbeat:Connect(function() n += 1 end)
task.wait(1)
c:Disconnect()
R.heartbeats_1s = n
local ok, err = pcall(function()
	local chao = Instance.new("Part")
	chao.Anchored = true chao.Size = Vector3.new(200, 2, 200) chao.Position = Vector3.new(0, 999, 0) chao.Parent = workspace
	local muro = Instance.new("Part")
	muro.Anchored = true muro.Size = Vector3.new(2, 20, 120) muro.Position = Vector3.new(0, 1010, -20) muro.Parent = workspace
	local p = game:GetService("PathfindingService"):CreatePath({ AgentRadius = 2, AgentHeight = 8 })
	p:ComputeAsync(Vector3.new(-50, 1001, 0), Vector3.new(50, 1001, 0))
	R.path_status = tostring(p.Status)
	R.path_pontos = #p:GetWaypoints()
	chao:Destroy() muro:Destroy()
end)
if not ok then R.path_erro = tostring(err) end
print("PROBE_JSON " .. HttpService:JSONEncode(R))
return 0

--!nocheck
-- FACELESS: read-only probe of the uploaded monster in a real server (Story: FACELESS-MONSTRO). Nothing is saved.
-- python3 tools/modelagem/faceless_sonda.py tools/modelagem/faceless_sonda.luau assets/exportado/faceless_sonda.json ID=<asset> POSE=<json>
-- Lists mesh parts (size, skin, SurfaceAppearance), every bone's rest CFrame relative to the model root bone's part, then applies one
-- pose through Bone.Transform and reads TransformedWorldCFrame back.
local HttpService = game:GetService("HttpService")
local InsertService = game:GetService("InsertService")
local function comp(c)
	local t = { c:GetComponents() }
	for i, x in t do
		t[i] = math.floor(x * 1e5 + 0.5) / 1e5
	end
	return t
end
local R = { partes = {}, ossos = {}, pais = {}, posado = {} }
local ok, m = pcall(function()
	return InsertService:LoadAsset({{ID}})
end)
if not ok then
	R.erro = tostring(m)
else
	m.Parent = workspace
	local classes, ossos = {}, {}
	for _, d in m:GetDescendants() do
		classes[d.ClassName] = (classes[d.ClassName] or 0) + 1
		if d:IsA("MeshPart") then
			local p = { size = { d.Size.X, d.Size.Y, d.Size.Z }, cf = comp(d.CFrame), pele = d.HasSkinnedMesh, doisLados = d.DoubleSided, pai = d.Parent.Name }
			pcall(function()
				p.textura = d.TextureID
				p.transparencia = d.Transparency
				p.malha = d.MeshId
			end)
			local sa = d:FindFirstChildOfClass("SurfaceAppearance")
			if sa then
				p.sa = {}
				for _, nome in { "ColorMapContent", "NormalMapContent", "RoughnessMapContent", "MetalnessMapContent", "AlphaMode" } do
					local okp, val = pcall(function()
						return sa[nome]
					end)
					p.sa[nome] = okp and tostring(val) or "?"
				end
			end
			R.partes[d.Name] = p
		elseif d:IsA("Bone") then
			ossos[d.Name] = d
			R.ossos[d.Name] = comp(d.WorldCFrame)
			R.pais[d.Name] = d.Parent.Name
		end
	end
	R.classes = classes
	local e = m:GetExtentsSize()
	R.extents = { e.X, e.Y, e.Z }
	local pose = HttpService:JSONDecode([==[{{POSE}}]==])
	for nome, c in pose do
		if ossos[nome] then
			ossos[nome].Transform = CFrame.new(table.unpack(c))
		end
	end
	for nome in pose do
		if ossos[nome] then
			R.posado[nome] = comp(ossos[nome].TransformedWorldCFrame)
		end
	end
end
local s = HttpService:JSONEncode(R)
local n = math.ceil(#s / 3000)
for i = 1, n do
	print(string.format("SONDA %d/%d %s", i, n, string.sub(s, (i - 1) * 3000 + 1, i * 3000)))
end
return 0

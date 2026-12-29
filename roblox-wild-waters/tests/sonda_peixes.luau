-- Wild Waters: sonda das 11 malhas de peixe num servidor real (Story: WILD-PEIXES). Rodar: python3 tools/testar_no_roblox.py
-- <u> <p> <versao> --script tests/sonda_peixes.luau --saida wild-peixes-sonda.json. Mede ossos, SurfaceAppearance (máscara
-- emissiva), e para que lado a cauda anda girando os ossos em X/Y/Z local (Z = de lado: o eixo do NadoPeixe).
local HttpService = game:GetService("HttpService")
local IS = game:GetService("InsertService")
local IDS = { carpa = 111158134211886, black_bass = 126266766025698, truta = 123630440548878, salmao = 138681105627660,
	bagre = 117150337930168, lucio = 76465789132597, koi_dourada = 127601102307150, esturjao_ancestral = 135847878117336,
	truta_espectral = 102491841544357, lucio_musgoso = 86511118009116, peixe_aurora = 74164807793126 }
local R = {}
local function v3(v) return { math.floor(v.X * 1000 + 0.5) / 1000, math.floor(v.Y * 1000 + 0.5) / 1000, math.floor(v.Z * 1000 + 0.5) / 1000 } end
for k, id in pairs(IDS) do
	local r = {}
	R[k] = r
	local ok, m = pcall(function() return IS:LoadAsset(id) end)
	if not ok then r.erro = tostring(m) continue end
	local classes = {}
	for _, d in ipairs(m:GetDescendants()) do classes[d.ClassName] = (classes[d.ClassName] or 0) + 1 end
	r.classes = classes
	local mp = m:FindFirstChildWhichIsA("MeshPart", true)
	if not mp then continue end
	r.nome = mp.Name
	r.size = v3(mp.Size)
	r.transp = mp.Transparency
	r.skinned = pcall(function() return mp.HasSkinnedMesh end) and mp.HasSkinnedMesh or "?"
	local sa = mp:FindFirstChildOfClass("SurfaceAppearance")
	if sa then
		r.sa = {}
		for _, p in ipairs({ "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap", "AlphaMode", "EmissiveMaskContent", "EmissiveStrength", "EmissiveTint", "ColorMapContent" }) do
			local okp, val = pcall(function() return sa[p] end)
			r.sa[p] = okp and tostring(val) or ("ERR")
		end
	end
	mp.Anchored = true
	mp.CFrame = CFrame.new(0, 100, 0)
	mp.Parent = workspace
	local ossos = {}
	for _, d in ipairs(mp:GetDescendants()) do if d:IsA("Bone") then ossos[d.Name] = d end end
	r.ossos = {}
	for n, b in pairs(ossos) do r.ossos[n] = { pos = v3(b.Position), pai = b.Parent.Name, wpos = v3(b.WorldPosition) } end
	local tail = ossos.Tail
	if tail then
		local antes = tail.TransformedWorldCFrame.Position
		local res = {}
		for _, eixo in ipairs({ "X", "Y", "Z" }) do
			for _, b in pairs(ossos) do
				local a = 0.3
				b.Transform = eixo == "X" and CFrame.Angles(a, 0, 0) or eixo == "Y" and CFrame.Angles(0, a, 0) or CFrame.Angles(0, 0, a)
			end
			task.wait()
			res[eixo] = v3(tail.TransformedWorldCFrame.Position - antes)
			for _, b in pairs(ossos) do b.Transform = CFrame.new() end
		end
		r.deltaTail = res
	end
	mp:Destroy()
end
print("PROBE_JSON " .. HttpService:JSONEncode(R))
return 0

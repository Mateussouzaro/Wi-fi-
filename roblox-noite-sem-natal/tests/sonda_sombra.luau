-- NOITE SEM NATAL: sonda somente-leitura do Sombra num servidor real (Story: NOITE-SOMBRA).
-- python3 tools/sonda_no_roblox.py tests/sonda_sombra.luau noite-sombra-sonda.json
-- Carrega cada malha por InsertService, lista partes (tamanho, SurfaceAppearance), ossos (pai, posição no modelo,
-- LookVector/UpVector) e mede a orientação: para que lado fica a máscara em relação ao osso Head (frente esperada = -Z).
local HttpService = game:GetService("HttpService")
local IS = game:GetService("InsertService")
local IDS = { sombra_corpo = 95723610737348, mascara_costurada = 106259221587395, mascara_rasgando = 137390085606899,
	mascara_mandibula = 121479654498395, saco = 135588057145352 }
local function r3(v) return { math.floor(v.X * 1000 + 0.5) / 1000, math.floor(v.Y * 1000 + 0.5) / 1000, math.floor(v.Z * 1000 + 0.5) / 1000 } end
local R = {}
for k, id in pairs(IDS) do
	if id == 0 then continue end
	local r = {}
	R[k] = r
	local ok, m = pcall(function() return IS:LoadAsset(id) end)
	if not ok then r.erro = tostring(m) continue end
	local classes = {}
	for _, d in ipairs(m:GetDescendants()) do classes[d.ClassName] = (classes[d.ClassName] or 0) + 1 end
	r.classes = classes
	m.Parent = workspace
	local partes, ossos = {}, {}
	local base
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("MeshPart") then
			base = base or d
			local p = { size = r3(d.Size), pos = r3(d.Position), look = r3(d.CFrame.LookVector), up = r3(d.CFrame.UpVector),
				skinned = d.HasSkinnedMesh, textura = d.TextureID ~= "" }
			local sa = d:FindFirstChildOfClass("SurfaceAppearance")
			if sa then
				p.sa = {}
				for _, nome in ipairs({ "ColorMapContent", "NormalMapContent", "RoughnessMapContent", "MetalnessMapContent", "AlphaMode" }) do
					local okp, val = pcall(function() return sa[nome] end)
					p.sa[nome] = okp and tostring(val) ~= "" and tostring(val) or "?"
				end
			end
			partes[d.Name] = p
		elseif d:IsA("Bone") then
			ossos[d.Name] = { pai = d.Parent.Name, wpos = r3(d.WorldPosition), look = r3(d.WorldCFrame.LookVector), up = r3(d.WorldCFrame.UpVector) }
		end
	end
	r.partes = partes
	local n = 0 for _ in pairs(ossos) do n += 1 end
	r.nOssos = n
	if n > 0 then r.ossos = ossos end
	if ossos.Head and partes.Sombra_Mascara and ossos.HumanoidRootPart then
		local head = ossos.Head.wpos
		local mk = partes.Sombra_Mascara.pos
		r.mascara_menos_head = { mk[1] - head[1], mk[2] - head[2], mk[3] - head[3] }
		local foot = ossos.LeftFoot and ossos.LeftFoot.wpos
		local top = partes.Sombra_Gorro and partes.Sombra_Gorro.pos
		r.altura_head_menos_pe = foot and (head[2] - foot[2]) or nil
		local ext = m:GetExtentsSize()
		r.extents = r3(ext)
	end
	m:Destroy()
end
print("PROBE_JSON " .. HttpService:JSONEncode(R))
return 0

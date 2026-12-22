-- O kit enviado no mundo de mentira: ServerStorage/Kit com os mesmos modelos, partes, tamanhos e posições que o build.py grava no lugar.
local malhas = dofile("tests/_lua/kit_malhas.lua")
local pasta = Instance.new("Folder")
pasta.Name = "Kit"
for chave, partes in pairs(malhas) do
	local m = Instance.new("Model")
	m.Name = chave
	for _, q in ipairs(partes) do
		local p = Instance.new("MeshPart")
		p.Name, p.Size, p.CFrame = q.nome, Vector3.new(q.tam[1], q.tam[2], q.tam[3]), CFrame.new(q.pos[1], q.pos[2], q.pos[3])
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		if q.nome:find("__") then Instance.new("SurfaceAppearance").Parent = p end
		p.Parent = m
	end
	m.WorldPivot = CFrame.new()
	m.Parent = pasta
end
pasta.Parent = game:GetService("ServerStorage")
return malhas

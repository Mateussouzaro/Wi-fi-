-- NOITE SEM NATAL: muralha de pinheiros escuros em volta da vila (Story: NOITE-FATIA). Abetos do Wild Waters
-- (veg_arvores, malha NOSSA enviada pelo mesmo criador; a sonda real confirmou que carrega neste universo), em anel além
-- da cerca e alguns dentro do limite, longe das ruas. Reserva: pinheiro de Parts (cunhas) se a malha não carregar.
local Floresta = {}
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Mapa = require(RS.Shared.Mapa)

Floresta.ABETOS = { "Abeto1", "Abeto2", "Abeto3" }

--- posições determinísticas -> { x, z, escala, tipo }
function Floresta.posicoes(n, semente)
	local C = Config.MUNDO
	local r = Random.new(semente or 2412)
	local t = {}
	local tentativas = 0
	while #t < n and tentativas < n * 40 do
		tentativas += 1
		local x = r:NextNumber(C.X[1] - 58, C.X[2] + 58)
		local z = r:NextNumber(C.Z[1] - 58, C.Z[2] + 58)
		local fora = not Mapa.dentroDoMapa(x, z, 0)
		local borda = not Mapa.dentroDoMapa(x, z, 22)
		local ok = fora or (borda and Mapa.distRua(x, z) > 30)
		if ok and math.abs(x) < 30 and z > C.Z[2] - 10 then ok = false end -- estrada de chegada aberta para o ônibus
		if ok then
			for _, q in ipairs(t) do
				if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < 14 * 14 then ok = false break end
			end
		end
		if ok then table.insert(t, { x, z, r:NextNumber(0.55, 0.95), r:NextInteger(1, 3), r:NextNumber(0, math.pi * 2), dentro = not fora }) end
	end
	return t
end

local function pinheiroPartes(pasta, x, z, s)
	local cor = Color3.fromRGB(28, 44, 38)
	local tronco = Instance.new("Part")
	tronco.Anchored, tronco.Size, tronco.Color, tronco.Material = true, Vector3.new(1.4, 8, 1.4) * s, Color3.fromRGB(52, 40, 34), Enum.Material.Wood
	tronco.CFrame = CFrame.new(x, 4 * s, z)
	tronco.Parent = pasta
	for i = 0, 3 do
		local w = (14 - i * 3) * s
		local cone = Instance.new("Part")
		cone.Anchored, cone.Material, cone.Color = true, Enum.Material.Grass, cor
		cone.Shape = Enum.PartType.Ball
		cone.Size = Vector3.new(w, w * 0.7, w)
		cone.CFrame = CFrame.new(x, (8 + i * 6) * s, z)
		cone.CanCollide = false
		cone.Parent = pasta
		local neve = cone:Clone()
		neve.Material, neve.Color = Enum.Material.Snow, Color3.fromRGB(220, 230, 240)
		neve.Size = Vector3.new(w * 0.8, w * 0.25, w * 0.8)
		neve.CFrame = cone.CFrame * CFrame.new(0, w * 0.28, 0)
		neve.Parent = pasta
	end
end

function Floresta.construir(raiz, Modelos, esperar)
	local pasta = Instance.new("Folder")
	pasta.Name = "Floresta"
	pasta.Parent = raiz
	local molde = Modelos and Modelos.molde("veg_arvores")
	local abetos = {}
	if molde then
		for _, nome in ipairs(Floresta.ABETOS) do
			local p = molde:FindFirstChild(nome, true)
			if p and p:IsA("BasePart") then table.insert(abetos, p) end
		end
	end
	local info = { arvores = 0, malha = #abetos > 0, troncos = 0 }
	for i, q in ipairs(Floresta.posicoes(Config.MUNDO.PINHEIROS)) do
		local x, z, s = q[1], q[2], q[3]
		if #abetos > 0 then
			local base = abetos[(q[4] - 1) % #abetos + 1]
			local p = base:Clone()
			p.Size = base.Size * s
			p.CFrame = CFrame.new(x, p.Size.Y / 2 - 1.2, z) * CFrame.Angles(0, q[5], 0)
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.CastShadow = q.dentro == true
			p.Parent = pasta
			if q.dentro then
				local tronco = Instance.new("Part")
				tronco.Name = "TroncoColisao"
				tronco.Anchored, tronco.Transparency, tronco.Size = true, 1, Vector3.new(3 * s, 14, 3 * s)
				tronco.CFrame = CFrame.new(x, 7, z)
				tronco.Parent = pasta
				info.troncos += 1
			end
		else
			pinheiroPartes(pasta, x, z, s)
		end
		info.arvores += 1
		if esperar and i % 20 == 0 then esperar() end
	end
	return info
end

return Floresta

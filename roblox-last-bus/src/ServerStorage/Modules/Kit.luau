-- Kit: clona as peças 3D de ServerStorage/Kit já com o pivô certo e as colisões invisíveis (Story: LASTBUS-BASE).
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Dados = require(RS:WaitForChild("Shared"):WaitForChild("KitDados"))
local Kit = {}
local moldes, faltou = {}, {}

local NOME_COL = { [""] = "Col", chao = "Chao", leve = "Leve" }

--- Peça invisível de colisão a partir de uma linha de KitDados.
local function colisao(c)
	local p = Instance.new("Part")
	p.Name = NOME_COL[c[8]] or "Col"
	p.Anchored = true
	p.Transparency = 1
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.new(math.max(0.05, c[4]), math.max(0.05, c[5]), math.max(0.05, c[6]))
	p.CFrame = CFrame.new(c[1], c[2], c[3]) * CFrame.Angles(0, math.rad(c[7]), 0)
	return p
end

--- Modelo pronto para clonar (cache). nil se a peça não existe.
function Kit.molde(chave)
	local m = moldes[chave]
	if m then return m end
	local pasta = SS:FindFirstChild("Kit")
	local o = pasta and pasta:FindFirstChild(chave)
	if not o then
		if not faltou[chave] then
			faltou[chave] = true
			warn("[Kit] peça sem modelo: " .. tostring(chave))
		end
		return nil
	end
	m = o:Clone()
	m.WorldPivot = CFrame.new()
	for _, c in ipairs(Dados[chave] and Dados[chave].c or {}) do colisao(c).Parent = m end
	moldes[chave] = m
	return m
end

--- Clona e posiciona. -> Model ou nil
function Kit.poe(chave, cf, pai)
	local m = Kit.molde(chave)
	if not m then return nil end
	local c = m:Clone()
	c:PivotTo(cf)
	c.Parent = pai
	return c
end

--- Nomes de todas as peças.
function Kit.lista()
	local r = {}
	for k in pairs(Dados) do table.insert(r, k) end
	table.sort(r)
	return r
end

--- Pontos da peça no sistema dela: { CFrame, ... }
function Kit.pontos(chave, nome)
	local r = {}
	local d = Dados[chave]
	for _, p in ipairs(d and d.p[nome] or {}) do table.insert(r, CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(0, math.rad(p[4]), 0)) end
	return r
end

--- parte e material do nome "Parte__material__TOM"
function Kit.nome(n)
	local parte, resto = string.match(n, "^(.-)__(.+)$")
	if not parte then return n, "", nil end
	local material, tom = string.match(resto, "^(.-)__(.+)$")
	return parte, material or resto, tom
end

--- Pinta: troca o tom principal de parede de um prédio (a maior malha de "parede"). cor = Color3
function Kit.pinta(modelo, cor)
	local maior, area = nil, 0
	for _, d in ipairs(modelo:GetChildren()) do
		if d:IsA("MeshPart") then
			local _, mat, tom = Kit.nome(d.Name)
			local a = d.Size.X * d.Size.Y + d.Size.Y * d.Size.Z
			if mat == "parede" and tom and a > area then maior, area = tom, a end
		end
	end
	if not maior then return false end
	for _, d in ipairs(modelo:GetChildren()) do
		if d:IsA("MeshPart") then
			local _, mat, tom = Kit.nome(d.Name)
			if mat == "parede" and tom == maior then
				d.Color = cor
				local sa = d:FindFirstChildOfClass("SurfaceAppearance")
				if sa then sa.Color = cor end
			end
		end
	end
	return true
end

return Kit

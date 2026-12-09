-- CarBuilder (etapa D). CONTRATO CONGELADO (etapa A): a assinatura e o Model devolvido; Esteira, GarageService e
-- RouboService (C) só usam isto.
--
-- CarBuilder.build(def, cf: CFrame, opts?) -> Model
--   def: carro de CarCatalog; cf: centro do carro no chão, LookVector = frente.
--   opts = { escala: number? (1; 0,3 = miniatura nas costas do ladrão), ancorado: boolean? (true),
--            uid: string?, donoId: number?, girarRodas: boolean? (extensão D: gira as rodas enquanto existir) }
--   Model: Name = def.id; PrimaryPart = "Corpo" (BasePart); todas as partes sem colisão com jogador exceto Corpo;
--          atributos CarroId, Raridade e, se dados, Uid e DonoId (Remotes.ATRIBUTOS.CarroNaVaga).
--   Visual, em ordem: (1) malha própria do carro (Ids.malhas[def.visual.malha] ≠ 0);
--                     (2) malha da base da categoria (CarFormas.BASES[cat].malha ≠ 0), com a variante do carro;
--                     (3) forma de Parts de CarFormas. Se a malha não carregar, cai no passo seguinte.
--   Orçamento: ≤ 60 peças por carro (plan.md §4 D).
-- CarBuilder.temMalha(def) -> boolean   -- há id de malha publicado para este carro (malha própria)
-- EXTENSÃO ADITIVA (D): CarBuilder.malhaDe(def) -> (assetId, "carro"|"base") ou nil;
--   CarBuilder.girarRodas(model, angulo) gira as rodas do modelo (eixo X de cada roda);
--   CarBuilder.carregar(assetId) -> Model? (InsertService; troque nos testes por injeção).
local RS = game:GetService("ReplicatedStorage")
local Ids = require(RS.Shared.Ids)
local CarFormas = require(script.Parent.CarFormas)

local CarBuilder = {}

CarBuilder.TAMANHO = Vector3.new(6, 3, 12) -- caixa de referência (largura, altura, comprimento) na escala 1

local PRETO = Color3.fromRGB(20, 20, 24)
local CROMADO = Color3.fromRGB(210, 212, 220)
local ARO_ESCURO = Color3.fromRGB(40, 40, 46)

--- Há malha publicada para o carro?
function CarBuilder.temMalha(def): boolean
	local nome = def.visual and def.visual.malha
	return nome ~= nil and (Ids.malhas[nome] or 0) ~= 0
end

--- Id da malha a usar: a do carro, senão a da base da categoria; nil = forma de Parts.
function CarBuilder.malhaDe(def)
	if CarBuilder.temMalha(def) then return Ids.malhas[def.visual.malha], "carro" end
	local b = CarFormas.BASES[def.categoria]
	if b and (b.malha or 0) ~= 0 then return b.malha, "base" end
	return nil
end

local cache = {}
--- Carrega (uma vez por id) o modelo publicado. Servidor: InsertService:LoadAsset (dono do jogo = dono do asset).
function CarBuilder.carregar(id: number)
	if cache[id] ~= nil then return cache[id] or nil end
	local ok, res = pcall(function()
		return game:GetService("InsertService"):LoadAsset(id)
	end)
	cache[id] = (ok and res) or false
	return cache[id] or nil
end

local function partes(m)
	local l = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(l, d) end
	end
	return l
end

-- Pinta e ajusta uma peça da malha pelo nome (Body_<Material>, Opt_*, Wheel_XX_*).
local function vestir(p, def, v)
	local n = p.Name
	local cor, det = def.cores.principal, def.cores.detalhe
	if n:find("Carroceria") then p.Color = cor; p.Material = Enum.Material.SmoothPlastic
	elseif n:find("Detalhe") or n:find("Faixa") then p.Color = det
	elseif n:find("Vidro") then p.Material = Enum.Material.Glass; p.Transparency = 0.25; p.Color = Color3.fromRGB(25, 32, 45)
	elseif n:find("Farol") then p.Material = Enum.Material.Neon; p.Color = Color3.fromRGB(235, 248, 255)
	elseif n:find("Lanterna") then p.Material = Enum.Material.Neon; p.Color = Color3.fromRGB(255, 40, 55)
	elseif n:find("Neon") then p.Material = Enum.Material.Neon; p.Color = det
	elseif n:find("Cromado") then p.Material = Enum.Material.Metal; p.Color = CROMADO
	elseif n:find("Pinca") then p.Color = det
	elseif n:find("Rim") then p.Material = Enum.Material.Metal
		p.Color = v.corAro == "cromado" and CROMADO or v.corAro == "detalhe" and det or ARO_ESCURO
	elseif n:find("Tyre") or n:find("Acento") or n:find("Asa") then p.Color = PRETO
	end
end

-- Modelo a partir da malha: clona, descarta peças fora da variante, escala para o comprimento da base, centro no chão.
local function deMalha(def, id, v, esc)
	local tpl = CarBuilder.carregar(id)
	if not tpl then return nil end
	local m = Instance.new("Model")
	m.Name = def.id
	local lista = partes(tpl)
	local minP, maxP
	for _, p in ipairs(lista) do
		local n = p.Name
		local fora = (n:find("^Opt_Asa") and not v.asa) or (n:find("^Opt_Faixa") and not v.faixa)
			or (n:find("_RimB$") and v.aro ~= "B") or (n:find("_Rim$") and v.aro == "B")
		if not fora then
			local c = p:Clone()
			c.Parent = m
			local a, b = c.Position - c.Size / 2, c.Position + c.Size / 2
			minP = minP and Vector3.new(math.min(minP.X, a.X), math.min(minP.Y, a.Y), math.min(minP.Z, a.Z)) or a
			maxP = maxP and Vector3.new(math.max(maxP.X, b.X), math.max(maxP.Y, b.Y), math.max(maxP.Z, b.Z)) or b
		end
	end
	if not minP then return nil end
	local base = CarFormas.BASES[v.base]
	local s = esc * (base and base.comprimento or CarBuilder.TAMANHO.Z) / math.max(0.01, maxP.Z - minP.Z)
	local centro = Vector3.new((minP.X + maxP.X) / 2, minP.Y, (minP.Z + maxP.Z) / 2)
	for _, c in ipairs(partes(m)) do
		local rel = c.CFrame - c.Position
		c.Size = c.Size * s
		c.CFrame = CFrame.new((c.Position - centro) * s) * rel
		c.CanCollide = false
		vestir(c, def, v)
	end
	local tam = (maxP - minP) * s
	local corpo = Instance.new("Part")
	corpo.Name = "Corpo"
	corpo.Size = Vector3.new(tam.X * 0.9, tam.Y * 0.6, tam.Z * 0.95)
	corpo.CFrame = CFrame.new(0, tam.Y * 0.35, 0)
	corpo.Transparency = 1
	corpo.CanCollide = true
	corpo.Parent = m
	m.PrimaryPart = corpo
	return m
end

local girando = setmetatable({}, { __mode = "k" })

--- Rodas do modelo (peças cujo nome começa por Wheel_ ou Roda_/Aro_).
local function rodas(m)
	local l = {}
	for _, p in ipairs(partes(m)) do
		if p.Name:find("^Wheel_") or p.Name:find("^Roda_") or p.Name:find("^Aro_") then table.insert(l, p) end
	end
	return l
end

--- Gira as rodas em torno do próprio eixo X (lateral) pelo ângulo dado (radianos).
function CarBuilder.girarRodas(m, angulo: number)
	for _, p in ipairs(rodas(m)) do
		p.CFrame = p.CFrame * CFrame.Angles(angulo, 0, 0)
	end
end

--- Monta o carro.
function CarBuilder.build(def, cf: CFrame, opts)
	opts = opts or {}
	local esc = opts.escala or 1
	local v = CarFormas.variante(def)
	local id = CarBuilder.malhaDe(def)
	local m = id and deMalha(def, id, v, esc) or nil
	local visual = m and "malha" or "codigo"
	if not m then m = CarFormas.build(def, v, esc) end
	local ancorado = opts.ancorado ~= false
	local corpo = m.PrimaryPart
	for _, p in ipairs(partes(m)) do
		p.CFrame = cf * p.CFrame
		p.Anchored = ancorado
		if p ~= corpo then
			p.CanCollide = false
			if not ancorado then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = corpo, p
				w.Parent = p
			end
		end
	end
	m:SetAttribute("CarroId", def.id)
	m:SetAttribute("Raridade", def.raridade)
	m:SetAttribute("Visual", visual)
	if opts.uid then m:SetAttribute("Uid", opts.uid) end
	if opts.donoId then m:SetAttribute("DonoId", opts.donoId) end
	if opts.girarRodas and ancorado and not girando[m] then
		girando[m] = true
		local con
		con = game:GetService("RunService").Heartbeat:Connect(function(dt)
			if not m.Parent then con:Disconnect(); girando[m] = nil; return end
			CarBuilder.girarRodas(m, -dt * 8)
		end)
	end
	return m
end

return CarBuilder

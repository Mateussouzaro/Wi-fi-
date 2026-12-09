-- Cenario (Story: ROUBE-BONITO-MAPA): malhas esculpidas do mapa (arcos, palmeira, pinheiro, cristal, cogumelo,
-- pirulito, planeta, vulcão; tools/modelagem/cenario_param.py, ≤ 5 mil triângulos cada). Os ids vêm de
-- assets/modelos/ids.json ("cenario") -> build.py -> Ids.cenario; carregam como os carros (InsertService:LoadAsset,
-- uma vez por id). Se o id for 0 ou o carregamento falhar, quem chama recebe nil e monta a RESERVA de Parts.
--   Cenario.precarregar()                       -- carrega todas (sequencial, cada uma em pcall; nunca lança)
--   Cenario.tem(nome) -> boolean                -- há modelo carregado
--   Cenario.colocar(pai, nome, cf, op) -> Model? -- clona, escala e pinta; nil = sem malha (use a reserva)
--     op = { altura | largura | maior = studs, ancora = "pe" | "centro", pintura = { [Parte] = { cor, mat, t, oculto } },
--            sombra = bool?, tag = string? }
--   Cenario.ou(pai, nome, cf, op, reserva) -> Model, "malha" | "reserva"   -- reserva(m) monta as Parts num Model
--     "Reserva_<nome>" (atributo Reserva; recebe op.tag como a malha)
-- Peças de malha: ancoradas, sem colisão, sem toque e sem consulta (enfeite puro: não seguram tiro nem voo).
local RS = game:GetService("ReplicatedStorage")
local Ids = require(RS.Shared.Ids)

local Cenario = {}
Cenario.NOMES = { "arco", "palmeira", "pinheiro", "cristal", "cogumelo", "pirulito", "planeta", "vulcao" }
--- Partes esperadas em cada malha (nomes dos objetos no Blender = nomes das MeshParts).
Cenario.PARTES = {
	arco = { "Pedra_A", "Pedra_B", "Luz" },
	palmeira = { "Tronco", "Folhas", "Cocos" },
	pinheiro = { "Tronco", "Folhas", "Neve" },
	cristal = { "Base", "Cristal" },
	cogumelo = { "Caule", "Chapeu", "Pintas" },
	pirulito = { "Palito", "Espiral_A", "Espiral_B", "Miolo" },
	planeta = { "Planeta", "Faixas", "Crateras", "Anel" },
	vulcao = { "Rocha", "Lava" },
}

--- Carregador (troque nos testes): id -> Model com as MeshParts, ou erro.
function Cenario.carregador(id: number)
	return game:GetService("InsertService"):LoadAsset(id)
end

local modelos = {} -- nome -> Model | false
Cenario.modelos = modelos

function Cenario.id(nome: string): number
	return ((Ids.cenario or {})[nome]) or 0
end

--- Esquece o que foi carregado (testes).
function Cenario.limpar()
	for k in pairs(modelos) do modelos[k] = nil end
end

local function partes(m)
	local l = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(l, d) end
	end
	return l
end

--- Carrega uma malha (uma vez). -> Model? (nil sem id ou com falha; a falha fica em cache como false).
function Cenario.carregar(nome: string)
	if modelos[nome] ~= nil then return modelos[nome] or nil end
	local id = Cenario.id(nome)
	if id == 0 then modelos[nome] = false return nil end
	local ok, res = pcall(Cenario.carregador, id)
	modelos[nome] = (ok and res and #partes(res) > 0 and res) or false
	if not modelos[nome] then (warn or print)("[Cenario] malha " .. nome .. " não carregou; usando Parts: " .. tostring(res)) end
	return modelos[nome] or nil
end

function Cenario.precarregar()
	for _, n in ipairs(Cenario.NOMES) do Cenario.carregar(n) end
end

function Cenario.tem(nome: string): boolean
	return modelos[nome] ~= nil and modelos[nome] ~= false
end

function Cenario.colocar(pai: Instance, nome: string, cf: CFrame, op)
	local tpl = modelos[nome]
	if not tpl then return nil end
	op = op or {}
	local pintura = op.pintura or {}
	local m = Instance.new("Model")
	m.Name = "Malha_" .. nome
	m:SetAttribute("Cenario", nome)
	local minP, maxP
	local usadas = {}
	for _, p in ipairs(partes(tpl)) do
		local pt = pintura[p.Name]
		if not (pt and pt.oculto) then
			local a, b = p.Position - p.Size / 2, p.Position + p.Size / 2
			minP = minP and Vector3.new(math.min(minP.X, a.X), math.min(minP.Y, a.Y), math.min(minP.Z, a.Z)) or a
			maxP = maxP and Vector3.new(math.max(maxP.X, b.X), math.max(maxP.Y, b.Y), math.max(maxP.Z, b.Z)) or b
			table.insert(usadas, p)
		end
	end
	if not minP then return nil end
	local tam = maxP - minP
	local s = 1
	if op.altura then s = op.altura / math.max(0.01, tam.Y)
	elseif op.largura then s = op.largura / math.max(0.01, tam.X)
	elseif op.maior then s = op.maior / math.max(0.01, tam.X, tam.Y, tam.Z) end
	local ancora = op.ancora == "centro" and (minP + maxP) / 2 or Vector3.new((minP.X + maxP.X) / 2, minP.Y, (minP.Z + maxP.Z) / 2)
	for _, p in ipairs(usadas) do
		local c = p:Clone()
		local rot = p.CFrame - p.Position
		c.Size = p.Size * s
		c.CFrame = cf * CFrame.new((p.Position - ancora) * s) * rot
		c.Anchored = true
		c.CanCollide, c.CanTouch, c.CanQuery = false, false, false
		local pt = pintura[p.Name]
		if pt then
			if pt.cor then c.Color = pt.cor end
			if pt.mat then c.Material = pt.mat end
			if pt.t then c.Transparency = pt.t end
			if pt.mat == Enum.Material.Neon then c.CastShadow = false end
		end
		if op.sombra == false then c.CastShadow = false end
		if pt and pt.tag then c:AddTag(pt.tag) end
		c.Parent = m
	end
	m:SetAttribute("Escala", s)
	m.WorldPivot = cf
	if op.tag then m:AddTag(op.tag) end
	m.Parent = pai
	return m
end

function Cenario.ou(pai: Instance, nome: string, cf: CFrame, op, reserva)
	local m = Cenario.colocar(pai, nome, cf, op)
	if m then return m, "malha" end
	local r = Instance.new("Model")
	r.Name = "Reserva_" .. nome
	r:SetAttribute("Reserva", nome)
	reserva(r)
	r.WorldPivot = cf
	if op and op.tag then r:AddTag(op.tag) end
	r.Parent = pai
	return r, "reserva"
end

return Cenario

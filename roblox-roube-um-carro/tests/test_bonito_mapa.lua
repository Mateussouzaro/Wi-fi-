-- ROUBE-BONITO-MAPA: orçamento de peças e de emissores, malhas do cenário com reserva de Parts, tags de movimento e
-- luz por bioma. bash tests/run_all.sh test_bonito_mapa
dofile("tests/comum.lua")
MODULE(SHARED, "Clima", "tests/_lua/ReplicatedStorage/Shared/Clima.lua")
local Ids = require(SHARED.Ids)
local Clima = require(SHARED.Clima)
local Cen = require(MODS.Cenario)
local MB = require(MODS.MapBuilder)
local Corredor = require(MODS.Corredor)
local CAIXAS = dofile("tests/cenario_caixas.lua")
local LIMITE_PECAS, LIMITE_EMISSORES = 9000, 30

local porId = {}
for nome, id in pairs(Ids.cenario or {}) do porId[id] = nome end
--- carregador falso: Model com uma MeshPart por parte (caixa do Blender em eixos do Roblox)
local function falso(id)
	local nome = porId[id]
	if not nome then error("id desconhecido") end
	local m = Instance.new("Model")
	for parte, cx in pairs(CAIXAS[nome]) do
		local a, b = Vector3.new(cx[1][1], cx[1][2], cx[1][3]), Vector3.new(cx[2][1], cx[2][2], cx[2][3])
		local p = Instance.new("MeshPart")
		p.Name = parte
		p.Size = b - a
		p.CFrame = CFrame.new((a + b) / 2)
		p.CanCollide = true
		p.Parent = m
	end
	return m
end

local function contar(raiz)
	local n = { pecas = 0, emissores = 0, malhas = 0, reservas = 0, rateMax = 0, meshColide = 0, tags = {} }
	for _, d in ipairs(raiz:GetDescendants()) do
		if d:IsA("BasePart") then
			n.pecas = n.pecas + 1
			if d.ClassName == "MeshPart" and (d.CanCollide or d.CanQuery or d.CanTouch) then n.meshColide = n.meshColide + 1 end
		end
		if d.ClassName == "ParticleEmitter" then n.emissores = n.emissores + 1 n.rateMax = math.max(n.rateMax, d.Rate) end
		if d.ClassName == "Model" and d:GetAttribute("Cenario") then n.malhas = n.malhas + 1 end
		if d.ClassName == "Model" and d:GetAttribute("Reserva") then n.reservas = n.reservas + 1 end
		for _, t in ipairs({ "Pulsar", "Bandeira", "Girar" }) do if d:HasTag(t) then n.tags[t] = (n.tags[t] or 0) + 1 end end
	end
	return n
end

-- 1. ids das 8 malhas vieram de assets/modelos/ids.json
for _, nome in ipairs(Cen.NOMES) do check(Cen.id(nome) ~= 0, nome .. ": id da malha no Ids.cenario") end

-- 2. sem malha (carregador falha): tudo em Parts de reserva, mapa inteiro e dentro do orçamento
Cen.limpar()
Cen.carregador = function() error("sem rede (teste)") end
local pai1 = Instance.new("Folder")
pai1.Parent = workspace
local h1 = MB.v2(pai1)
check(#h1.erros == 0, "reserva: mapa sem erros (" .. table.concat(h1.erros, " | ") .. ")")
local n1 = contar(pai1)
check(n1.pecas <= LIMITE_PECAS, "reserva: " .. n1.pecas .. " peças ≤ " .. LIMITE_PECAS)
check(n1.malhas == 0 and n1.reservas >= 10 + 8, "reserva: nenhuma malha e " .. n1.reservas .. " reservas (arcos, enfeites, gigantes)")
check(n1.emissores >= 10 and n1.emissores <= LIMITE_EMISSORES, "emissores de ambiente: " .. n1.emissores .. " (≤ " .. LIMITE_EMISSORES .. ")")
check(n1.rateMax > 0 and n1.rateMax <= Corredor.RATE_MAX, "Rate de cada emissor ≤ " .. Corredor.RATE_MAX)
check((n1.tags.Pulsar or 0) > 0 and (n1.tags.Bandeira or 0) >= 20 and (n1.tags.Girar or 0) >= 1, "tags de movimento (Pulsar/Bandeira/Girar)")
for f, fx in ipairs(h1.corredor.faixas) do
	local arco = fx.model and fx.model:FindFirstChild("Enfeites") and fx.model.Enfeites:FindFirstChild("Arco")
	check(arco ~= nil and arco:FindFirstChild("Reserva_arco") ~= nil, "faixa " .. f .. ": arco de Parts quando a malha falha")
end
print("reserva:", n1.pecas, "peças,", n1.emissores, "emissores")

-- 3. com malha (carregador falso): as MeshParts entram no lugar das Parts, sem colisão nem consulta
Cen.limpar()
Cen.carregador = falso
Cen.precarregar()
for _, nome in ipairs(Cen.NOMES) do check(Cen.tem(nome), nome .. ": malha carregada") end
local pai2 = Instance.new("Folder")
pai2.Parent = workspace
local h2 = MB.v2(pai2)
check(#h2.erros == 0, "malha: mapa sem erros (" .. table.concat(h2.erros, " | ") .. ")")
local n2 = contar(pai2)
check(n2.pecas < n1.pecas and n2.pecas <= LIMITE_PECAS, "malha: " .. n2.pecas .. " peças (< reserva " .. n1.pecas .. ")")
check(n2.reservas == 0 and n2.malhas >= 10 + 8, "malha: " .. n2.malhas .. " malhas e nenhuma reserva")
check(n2.meshColide == 0, "MeshParts sem colisão, toque ou consulta")
check(n2.emissores == n1.emissores, "mesmos emissores com ou sem malha")
local arco = h2.corredor.faixas[1].model.Enfeites.Arco:FindFirstChild("Malha_arco")
check(arco ~= nil, "arco da faixa 1 é a malha")
if arco then
	local minX, maxX = math.huge, -math.huge
	for _, p in ipairs(arco:GetChildren()) do minX = math.min(minX, p.Position.X - p.Size.X / 2) maxX = math.max(maxX, p.Position.X + p.Size.X / 2) end
	near(maxX - minX, 2 * (Corredor.GEO.ARCO_RAIO + 2.5), 0.05, "arco escalado para a largura do arco de Parts")
	check(arco:FindFirstChild("Luz") and arco.Luz.Material == Enum.Material.Neon and arco.Luz:HasTag("Pulsar"), "Luz do arco em Neon e pulsando")
end
local neveFora, neveDentro = 0, 0
for _, d in ipairs(pai2:GetDescendants()) do
	if d.ClassName == "MeshPart" and d.Name == "Neve" then
		local a = d.Parent
		while a and not a:GetAttribute("Faixa") do a = a.Parent end
		local fx = a and h2.corredor.faixas[a:GetAttribute("Faixa")]
		if fx and fx.bioma == "neve" then neveDentro = neveDentro + 1 elseif fx then neveFora = neveFora + 1 end
	end
end
check(neveDentro > 0 and neveFora == 0, "neve nos pinheiros só no bioma neve (" .. neveDentro .. "/" .. neveFora .. ")")
Cen.limpar()
Cen.carregador = function() error("sem rede (teste)") end

-- 4. luz por bioma: claros de dia, escuros com neon; névoa leve
for id, c in pairs(Clima.BIOMAS) do
	for _, k in ipairs({ "hora", "brilho", "exposicao", "ambiente", "exterior", "saturacao", "contraste", "bloom", "raios", "estrelas", "glare" }) do
		check(c[k] ~= nil, id .. ": clima tem " .. k)
	end
	check(c.saturacao >= 0.2 and c.densidade <= 0.35, id .. ": cor saturada e névoa leve")
end
for _, id in ipairs({ "grama", "praia", "doces" }) do
	local c = Clima.BIOMAS[id]
	check(c.brilho >= 2 and c.hora % 24 >= 10 and c.hora % 24 <= 16, id .. ": claro (dia)")
end
for _, id in ipairs({ "espaco", "neon", "lava" }) do
	local c = Clima.BIOMAS[id]
	check(c.brilho <= 1.3 and c.bloom >= 1 and (c.hora % 24 >= 18 or c.hora % 24 <= 5), id .. ": escuro com neon brilhando")
end
local m = Clima.misturar(Clima.BIOMAS.neon, Clima.BIOMAS.espaco, 0.5)
near(m.hora, 23, 1e-6, "mistura da hora passa pela noite (22 -> 24)")
FIM()

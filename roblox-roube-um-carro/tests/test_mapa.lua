-- G1a (ROUBE-V2-G1a): mapa v2 (saguão com 10 bases, praça, plataforma, corredor). bash tests/run_all.sh test_mapa
-- Confere: 10 bases com todas as peças, spawn livre, 7 barracas com tapete, plataforma, poleiros, nada sobreposto,
-- orçamento de peças, distância portão -> linha (brief §5), seções isoladas (decor falhando deixa o essencial de pé;
-- essencial falhando usa a reserva) e nenhum acesso a Lighting.Technology.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local GB = require(MODS.GarageBuilder)
local MB = require(MODS.MapBuilder)
local function contar(raiz) local n = 0 for _, d in ipairs(raiz:GetDescendants()) do if d:IsA("BasePart") then n = n + 1 end end return n end

local h = MB.v2(workspace)
check(#h.erros == 0, "mapa sem erros (" .. tostring(h.erros[1]) .. ")")
check(#h.reservas == 0, "sem reserva")
check(h.model.Parent == workspace and h.model.Name == "Mapa", "Mapa parentado")
local total = contar(h.model)
print("pecas no mapa v2: " .. total)
check(total <= Config.MAPA_V2.MAX_PECAS and total >= 1500, "orçamento de peças (" .. total .. ")")
check(total <= 9000, "orçamento mobile da v3: ≤ 9000 peças (" .. total .. ")") -- ROUBE-V3-MAPA
check(type(MB.build) == "function", "MapBuilder.build (v1) continua")

-- bases
check(#h.bases == Config.BASES.QUANTIDADE and h.garagens == h.bases, "10 bases (Config.BASES) e garagens = bases")
local cores = {}
for i, b in ipairs(h.bases) do
	local m, tag = b.model, "base " .. i .. ": "
	check(m.Parent and m:IsDescendantOf(h.model) and m:GetAttribute("Indice") == i and b.indice == i, tag .. "model e índice")
	local n = contar(m)
	check(n <= Config.BASES.MAX_PECAS, tag .. "≤ " .. Config.BASES.MAX_PECAS .. " peças (" .. n .. ")")
	for _, nome in ipairs({ "Chao", "TapeteColeta", "TapeteEntrega", "TapeteEvento", "BotaoUpgrade", "Vitrine", "Portao", "Cerca", "Area", "Expansao", "CampoProtecao" }) do
		check(m:FindFirstChild(nome) ~= nil, tag .. "tem " .. nome)
	end
	for _, nome in ipairs({ "Pilar", "Arco", "Barreira", "Painel", "PlacaDinheiro", "Folha" }) do check(b.portao.model:FindFirstChild(nome) ~= nil, tag .. "portão tem " .. nome) end
	local abertas = 0
	for v = 1, Config.GARAGEM.VAGAS do
		local vg = b.vagas[v]
		check(vg and m:FindFirstChild("Vaga" .. v) == vg.part and GB.dentro(b, vg.cf.Position + Vector3.new(0, 2, 0)), tag .. "vaga " .. v .. " dentro")
		if vg.part:GetAttribute("Aberta") then abertas = abertas + 1 end
	end
	check(abertas == Config.BASES.VAGAS_INICIAIS, tag .. abertas .. " vagas abertas")
	check(b.placa:IsA("TextLabel") and b.placa.Text ~= "" and b.dinheiroGui.Text == "$0", tag .. "placa com nome e dinheiro")
	check(b.tapetes.entrega.Material == Enum.Material.Neon and b.tapetes.entrega.CanTouch and GB.dentro(b, b.tapetes.entrega.Position + Vector3.new(0, 1, 0)), tag .. "tapete de entrega brilhante, dentro")
	check(b.tapetes.coleta.CanTouch and b.tapetes.evento and b.painel and b.vitrine, tag .. "coleta, evento, painel, vitrine")
	check(not GB.dentro(b, b.entrada.Position), tag .. "entrada fora")
	local d = (b.entrada.Position - h.corredor.linha.cf.Position).Magnitude
	check(d <= 170, tag .. "portão a " .. math.floor(d) .. " studs da linha (≤ 170)")
	local pr = b.botaoUpgrade:FindFirstChild("Prompt")
	check(pr and pr.ClassName == "ProximityPrompt", tag .. "prompt de melhorias")
	local c = m:FindFirstChild("Cerca"):FindFirstChild("Friso").Color
	local k = string.format("%.2f,%.2f,%.2f", c.R, c.G, c.B)
	check(not cores[k], tag .. "cor única")
	cores[k] = true
	-- olha para o saguão
	check(b.model.PrimaryPart.CFrame.LookVector:Dot((Vector3.new(0, 0, -10) - b.model.PrimaryPart.Position).Unit) > 0.99, tag .. "portão virado para o centro")
end
-- compatibilidade com GarageService/Upgrades
local b1 = h.bases[1]
b1.expansao.setNivel(2)
check(b1.model:FindFirstChild("Tapume4") and not b1.model:FindFirstChild("Tapume3") and b1.expansao.nivel() == 2, "expansão troca o tapume")
b1.visual.setIluminacao(2)
b1.visual.setDecoracao({ Config.UPGRADES.DECORACAO[1].id, Config.UPGRADES.DECORACAO[3].id })
check(#b1.model.Iluminacao:GetChildren() > 0 and #b1.visual.decoracao() == 2, "iluminação e decoração")
b1.portao.setTrancado(true)
check(b1.portao.barreira.CanCollide and b1.model:GetAttribute("Trancada") == true, "setTrancado")
b1.portao.setTrancado(false)

-- spawn
check(h.spawnPart and h.spawnPart.ClassName == "SpawnLocation" and h.spawnPart:IsDescendantOf(h.model) and h.spawn, "SpawnLocation")
for _, d in ipairs(h.model:GetDescendants()) do
	if d:IsA("BasePart") and d.CanCollide and d ~= h.spawnPart and d.Position.Y > 0.5 then
		local rel = d.Position - h.spawnPart.Position
		if math.sqrt(rel.X ^ 2 + rel.Z ^ 2) < 9 then check(false, "spawn livre (bate em " .. (d.Parent and d.Parent.Name or "") .. "/" .. d.Name .. ")") end
	end
end

-- praça
local nb = 0
for k, id in ipairs(Config.BARRACAS.LISTA) do
	local br = h.barracas[id]
	nb = nb + 1
	local tag = "barraca " .. id .. ": "
	check(br and br.model.Name == "Barraca_" .. id, tag .. "model")
	check(br.tapete and br.tapete.Name == "Tapete" and br.tapete.CanTouch and br.tapete:GetAttribute("Barraca") == id, tag .. "tapete de pisar")
	check(br.model:FindFirstChild("Toldo") and br.model:FindFirstChild("Placa") and br.placa.Text ~= "", tag .. "toldo e placa")
	check(br.model.PrimaryPart.CFrame.LookVector:Dot((Vector3.new(0, 0, -10) - br.model.PrimaryPart.Position).Unit) > 0.99, tag .. "virada para o centro")
end
check(nb == Config.MAPA_V2.PRACA_BARRACAS, "7 barracas")
for _, nome in ipairs({ "Pastel", "Acai", "Salsicha", "Bola" }) do check(h.barracas.lanches.model:FindFirstChild(nome), "lanches: " .. nome) end

-- plataforma, corredor e poleiros
check(h.plataforma and h.plataforma.cf.Position.Z < 0 and h.plataforma.model:FindFirstChild("Marca"), "plataforma de arremesso antes da linha")
check(#h.telhados == 1 and h.telhados[1].part and h.telhados[1].part.Name == "Poleiro1" and h.telhados == h.corredor.telhados, "1 poleiro (torre) no handle")
local ncob = 0 for _, d in ipairs(h.model:GetDescendants()) do if d:IsA("BasePart") and d:HasTag("Cobertura") then ncob = ncob + 1 end end
check(ncob >= 30, "coberturas no mapa (" .. ncob .. ")")
local pts = 0 for _ in pairs(h.corredor.pontos) do pts = pts + 1 end
check(pts == 50 and #h.corredor.faixas == 10, "corredor no handle")

-- nada sobreposto (pegadas no plano XZ, separação por eixos)
local function cantos(p)
	local t = {}
	for _, s in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
		local q = p.CFrame * Vector3.new(s[1] * p.Size.X / 2, 0, s[2] * p.Size.Z / 2)
		table.insert(t, { q.X, q.Z })
	end
	return t
end
local function sobrepoe(a, b)
	local A, B = cantos(a), cantos(b)
	for _, P in ipairs({ A, B }) do
		for i = 1, 4 do
			local p1, p2 = P[i], P[i % 4 + 1]
			local nx, nz = p2[2] - p1[2], p1[1] - p2[1]
			local amin, amax, bmin, bmax = math.huge, -math.huge, math.huge, -math.huge
			for _, q in ipairs(A) do local v = q[1] * nx + q[2] * nz amin = math.min(amin, v) amax = math.max(amax, v) end
			for _, q in ipairs(B) do local v = q[1] * nx + q[2] * nz bmin = math.min(bmin, v) bmax = math.max(bmax, v) end
			if amax <= bmin + 1e-6 or bmax <= amin + 1e-6 then return false end
		end
	end
	return true
end
local pegadas = { h.corredor.area, h.plataforma.model.PrimaryPart, h.spawnPart }
for _, b in ipairs(h.bases) do table.insert(pegadas, b.model.Chao) end
for _, id in ipairs(Config.BARRACAS.LISTA) do table.insert(pegadas, h.barracas[id].model.PrimaryPart) end
for _, m in ipairs(h.corredor.predios) do table.insert(pegadas, m.PrimaryPart) end
table.insert(pegadas, h.corredor.torre.PrimaryPart)
check(#pegadas == 3 + 10 + 7 + 20 + 1, "pegadas")
for i = 1, #pegadas do for j = i + 1, #pegadas do
	if sobrepoe(pegadas[i], pegadas[j]) then check(false, "sobreposição: " .. (pegadas[i].Parent and pegadas[i].Parent.Name or "") .. "/" .. pegadas[i].Name .. " x " .. (pegadas[j].Parent and pegadas[j].Parent.Name or "") .. "/" .. pegadas[j].Name) end
end end

-- robustez 1: decoração inteira falhando de propósito -> essencial de pé, erros registrados
local pasta = Instance.new("Folder")
pasta.Parent = workspace
local e = MB.essencial(pasta)
check(#e.erros == 0 and #e.bases == 10 and e.spawnPart and e.corredor and e.plataforma, "essencial sozinho")
MB.decor(e, { falhar = { luz = true, corredor_decor = true, predios = true, praca = true, saguao = true, borda = true } })
check(#e.erros == 6, "6 seções de decor falharam e foram registradas (" .. #e.erros .. ")")
check(e.model.Parent == pasta and #e.bases == 10 and e.bases[10].model.Parent and e.spawnPart.Parent and e.corredor.pontos[50].part.Parent, "chão, spawn, bases e pontos de pé")
-- falhas dentro do corredor (enfeites e prédios por faixa) também viram erro, sem lançar
local e2 = MB.essencial(pasta)
MB.decor(e2, { falhar = { decor = true } })
check(#e2.erros == 10 and e2.barracas.vender and e2.telhados[1].part, "enfeites das faixas falhando: resto do decor monta")
-- decor(pai) também funciona (usa o último essencial)
check(MB.decor(pasta) == e2, "decor(pai) usa o último handle")

-- robustez 2: essencial falhando -> reserva (Baseplate, SpawnLocation, bases simples)
local r = MB.essencial(pasta, { falhar = { chao = true, spawn = true, bases = true, corredor = true, plataforma = true } })
check(#r.erros == 5, "5 seções essenciais falharam (" .. #r.erros .. ")")
local bp = r.model:FindFirstChild("Baseplate")
check(bp and bp.Size.X == Config.MAPA_V2.RESERVA_CHAO and bp.Anchored and bp.CanCollide, "Baseplate de reserva")
check(r.spawnPart and r.spawnPart.ClassName == "SpawnLocation", "SpawnLocation de reserva")
check(#r.bases == 10 and r.bases[1].simples and r.bases[1].vagas[8].part and r.bases[1].tapetes.entrega, "10 bases simples")
local nr = 0 for _, x in ipairs(r.reservas) do if x:find("^base") then nr = nr + 1 end end
check(nr == 10 and table.find(r.reservas, "chao") and table.find(r.reservas, "spawn"), "reservas registradas")
check(not r.reserva, "handle.reserva fica nil (o Boot usa para a reserva dele)")
-- uma base só falhando vira base simples, as outras ficam completas
local u = MB.essencial(pasta, { falhar = { base3 = true } })
check(#u.erros == 1 and u.bases[3].simples and not u.bases[4].simples and #u.reservas == 1, "base 3 simples, resto completo")

-- nenhum script do mapa toca Lighting.Technology (plan-v2 §1.4): armadilha de leitura e escrita no Lighting do mock
local Lighting = game:GetService("Lighting")
local props = rawget(Lighting, "_p")
local tocou = false
local velho = getmetatable(props)
props.Technology = nil
setmetatable(props, { __index = function(t, k) if k == "Technology" then tocou = true end return velho and velho.__index and (type(velho.__index) == "function" and velho.__index(t, k) or velho.__index[k]) or nil end,
	__newindex = function(t, k, v) if k == "Technology" then tocou = true end rawset(t, k, v) end })
MB.v2(Instance.new("Folder"))
MB.luz()
check(not tocou, "mapa não lê nem escreve Lighting.Technology")
Lighting.Technology = 1
check(tocou, "armadilha funciona")
setmetatable(props, velho)
-- recursos da v1 ligados (testes dos módulos preservados): essencial devolve o mapa da v1
LIGAR_V1()
local v1 = MB.essencial(Instance.new("Folder"))
check(v1.v1 and v1.esteira and #v1.garagens == 8 and #v1.erros == 0 and MB.decor(v1) == v1, "LIGAR_V1: mapa da v1")
FIM()

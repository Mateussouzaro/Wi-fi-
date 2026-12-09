-- ROUBE-V3-MAPA (antes G1a): corredor de 10 biomas no estilo v3. bash tests/run_all.sh test_corredor
-- Confere: 10 faixas com bioma, chão, pista e placa de tier; paredes em degraus com xadrez e enfeites; um arco por faixa
-- e um marco no céu por bioma (sem consulta); 50 pontos (6/5/4) livres; coberturas "Cobertura" (≥ 3 por bioma, 4–7 de
-- altura, colidíveis, fora dos carros, espaçadas); UMA torre (poleiro 1) que vê o corredor (só cobertura bloqueia) e
-- cada faixa tem cobertura que segura um raio da torre; seções isoladas.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Corr = require(MODS.Corredor)
local C = Config.CORREDOR
local G = Corr.GEO

local h = Corr.build(workspace, CFrame.new())
check(#h.erros == 0, "corredor sem erros (" .. tostring(h.erros[1]) .. ")")
check(h.model.Parent == workspace and h.model.Name == "Corredor", "model parentado")

local function partes(raiz) local t = {} for _, d in ipairs(raiz:GetDescendants()) do if d:IsA("BasePart") then table.insert(t, d) end end return t end
local function soVisual(raiz)
	for _, p in ipairs(partes(raiz)) do if p.CanQuery ~= false or p.CanCollide then return false, p.Name end end
	return true
end

-- faixas: bioma, chão com material e cor distintos, pista, placa de tier, arco, paredes e enfeites
local esperado = { "grama", "praia", "deserto", "floresta", "neve", "lava", "neon", "doces", "cogumelos", "espaco" }
local cores = {}
for f = 1, 10 do
	local fx = h.faixas[f]
	local tag = "faixa " .. f .. ": "
	check(fx.bioma == esperado[f] and fx.model and fx.model:GetAttribute("Bioma") == esperado[f], tag .. "bioma " .. esperado[f])
	check(fx.z1 - fx.z0 == C.FAIXA_COMPRIMENTO, tag .. "40 studs")
	local ch = fx.model:FindFirstChild("Chao")
	check(ch and ch.Size.X == C.LARGURA and ch.CanCollide, tag .. "chão colidível de 60")
	local k = string.format("%.2f%.2f%.2f%s", ch.Color.R, ch.Color.G, ch.Color.B, tostring(ch.Material))
	check(not cores[k], tag .. "chão com cor/material próprios")
	cores[k] = true
	local pista = fx.model:FindFirstChild("Pista")
	check(pista and pista.CanCollide and math.abs(pista.Position.Y + pista.Size.Y / 2 - G.PISTA_Y - 0.05) < 0.01 and pista.Size.X == G.PISTA, tag .. "pista central elevada")
	local listras = 0
	for _, p in ipairs(partes(fx.model.Piso)) do if p.Name == "Listra" and p.Material == Enum.Material.Neon then listras = listras + 1 end end
	check(listras == 2 and soVisual(fx.model.Piso), tag .. "2 listras acesas na pista, piso só visual")
	local en = fx.model:FindFirstChild("Enfeites")
	local placas = 0
	for _, d in ipairs(en and en:GetDescendants() or {}) do
		if d.Name == "Placa" and d:IsA("BasePart") then
			placas = placas + 1
			local r = d:GetAttribute("Raridade")
			check(d.Color == Config.RARIDADES[r].cor and r == Corr.raridadeDaFaixa(f), tag .. "placa na cor da raridade")
			check(d:FindFirstChildWhichIsA("SurfaceGui") ~= nil, tag .. "placa com texto")
		end
	end
	check(placas == 2, tag .. "2 placas de tier")
	-- arco temático na entrada: atravessa o corredor por cima, sem colisão nem consulta
	local arco = en and en:FindFirstChild("Arco")
	check(arco ~= nil, tag .. "arco")
	if arco then
		local xmin, xmax, ymax, ymin = math.huge, -math.huge, -math.huge, math.huge
		for _, p in ipairs(partes(arco)) do
			xmin, xmax = math.min(xmin, p.Position.X), math.max(xmax, p.Position.X)
			ymax, ymin = math.max(ymax, p.Position.Y), math.min(ymin, p.Position.Y)
			check(math.abs(p.Position.Z - (fx.z0 + G.ARCO_Z)) < 4, tag .. "arco na entrada da faixa")
		end
		check(xmin < -C.LARGURA / 2 and xmax > C.LARGURA / 2 and ymax > 38 and ymin > 6, tag .. "arco atravessa o corredor por cima")
		check(soVisual(arco) and #partes(arco) >= 28, tag .. "arco só visual e detalhado (" .. #partes(arco) .. ")")
	end
end
check(Corr.raridadeDaFaixa(1) == 1 and Corr.raridadeDaFaixa(6) == 4 and Corr.raridadeDaFaixa(10) == 7, "raridade da placa")

-- paredes em degraus: 20 modelos, 3 degraus subindo para fora, xadrez nas 2 cores, friso Neon, enfeites densos
check(#h.predios == 20, "20 paredes (10 faixas × 2 lados)")
for _, m in ipairs(h.predios) do
	local f = m:GetAttribute("Faixa")
	local T = Corr.TEMAS[h.faixas[f].bioma]
	local tag = "parede " .. m.Name .. f .. ": "
	local ant = 0
	for d = 1, 3 do
		local b = m:FindFirstChild("Degrau" .. d)
		check(b and b.CanCollide and b.Size.Y > ant and math.abs(b.Position.X) - b.Size.X / 2 >= C.LARGURA / 2 - 0.01, tag .. "degrau " .. d .. " mais alto e fora do corredor")
		ant = b and b.Size.Y or ant
	end
	local xa, xt, frisos = 0, 0, 0
	for _, p in ipairs(partes(m.Acabamento)) do
		if p.Name == "Xadrez" and p.Color == T.parede[2] then xa = xa + 1 end
		if p.Name == "XadrezTopo" and p.Color == T.topo[2] then xt = xt + 1 end
		if p.Name == "Friso" and p.Material == Enum.Material.Neon then frisos = frisos + 1 end
	end
	check(xa >= 6 and xt >= 6 and frisos == 3 and soVisual(m.Acabamento), tag .. "xadrez (" .. xa .. "+" .. xt .. ") e 3 frisos")
	local props = #partes(m.Enfeites)
	check(props >= 7 and soVisual(m.Enfeites), tag .. "enfeites no alto (" .. props .. ")")
	for _, p in ipairs(partes(m.Enfeites)) do
		if math.abs(p.Position.X) < C.LARGURA / 2 + 1 then check(false, tag .. "enfeite dentro do corredor: " .. p.Name) end
	end
end

-- marcos no céu: um por bioma, alto, sem consulta, cada um diferente
local nomes = {}
for f = 1, 10 do
	local mk = h.marcos[f]
	check(mk and mk.Name == "Marco_" .. esperado[f] and #partes(mk) >= 3, "marco do céu " .. esperado[f])
	if mk then
		check(soVisual(mk), "marco " .. f .. " só visual")
		local yb = math.huge
		for _, p in ipairs(partes(mk)) do yb = math.min(yb, p.Position.Y) end
		check(yb > 30, "marco " .. f .. " no céu (y ≥ " .. math.floor(yb) .. ")")
		nomes[partes(mk)[1].Name] = true
	end
end
local nn = 0 for _ in pairs(nomes) do nn = nn + 1 end
check(nn >= 8, "marcos com formas diferentes (" .. nn .. ")")

-- pontos: 50 (6/5/4), dentro do corredor e da faixa, com Part e Attachment, tapete acima da pista
local n, porFaixa = 0, {}
for id, pt in pairs(h.pontos) do
	n = n + 1
	porFaixa[pt.faixa] = (porFaixa[pt.faixa] or 0) + 1
	check(pt.part and pt.part.Name == "Ponto" .. id and pt.part:GetAttribute("PontoId") == id and pt.part:FindFirstChild("Carro"), "ponto " .. id .. ": part")
	check(pt.part.Position.Y + pt.part.Size.Y / 2 > G.PISTA_Y + 0.08, "ponto " .. id .. ": tapete visível acima da pista")
	check(math.abs(pt.pos.X) + 3 <= C.LARGURA / 2 and pt.pos.Z - 6 >= h.faixas[pt.faixa].z0 and pt.pos.Z + 6 <= h.faixas[pt.faixa].z1, "ponto " .. id .. ": carro inteiro na faixa")
end
check(n == 50, "50 pontos")
for f = 1, 10 do check(porFaixa[f] == ({ 6, 6, 6, 5, 5, 5, 5, 4, 4, 4 })[f], "faixa " .. f .. ": " .. tostring(porFaixa[f]) .. " pontos") end

-- segmento x caixa orientada (slab no espaço da peça)
local function cruza(p, a, b)
	local la, lb = p.CFrame:PointToObjectSpace(a), p.CFrame:PointToObjectSpace(b)
	local t0, t1 = 0, 1
	for _, ax in ipairs({ "X", "Y", "Z" }) do
		local s = p.Size[ax] / 2
		local o, d = la[ax], lb[ax] - la[ax]
		if math.abs(d) < 1e-9 then
			if o < -s or o > s then return false end
		else
			local u, v = (-s - o) / d, (s - o) / d
			if u > v then u, v = v, u end
			t0, t1 = math.max(t0, u), math.min(t1, v)
			if t0 > t1 then return false end
		end
	end
	return true
end
local solidas = {}
for _, d in ipairs(h.model:GetDescendants()) do
	if d:IsA("BasePart") and d.CanQuery ~= false and d.Transparency < 1 then table.insert(solidas, d) end
end
-- nenhum enfeite em cima de um ponto (o carro cabe)
for id, pt in pairs(h.pontos) do
	for _, s in ipairs(solidas) do
		if s.Name ~= "Chao" and s.Name ~= "Pista" and s.Name ~= "LinhaArremesso" and s.Name ~= "Xadrez" and s.Position.Y > 0.3 then
			local a, b = pt.cf.Position + Vector3.new(0, 1, 0), pt.cf.Position + Vector3.new(0, 4, 0)
			if cruza(s, a, b) then check(false, "ponto " .. id .. " livre (bate em " .. s.Name .. ")") end
		end
	end
end

-- coberturas: ≥ 3 por bioma, tag "Cobertura", 4–7 de altura, colidíveis e consultáveis, dentro do corredor, fora dos
-- tapetes dos carros e da linha de arremesso, e espaçadas (≤ 35 studs entre uma e a próxima ao longo do corredor)
local porBioma, zs = {}, {}
for _, d in ipairs(h.model:GetDescendants()) do
	if d:IsA("BasePart") and d:HasTag("Cobertura") then
		local f = d.Parent:GetAttribute("Faixa")
		porBioma[f] = (porBioma[f] or 0) + 1
		table.insert(zs, d.Position.Z)
		local tag = "cobertura " .. f .. "/" .. math.floor(d.Position.X) .. "," .. math.floor(d.Position.Z) .. ": "
		check(d.Size.Y >= 4 and d.Size.Y <= 7 and math.abs(d.Position.Y - d.Size.Y / 2) < 0.01, tag .. "4–7 de altura, no chão")
		check(d.CanCollide and d.CanQuery ~= false and d.Anchored and d.Transparency == 0, tag .. "colidível e consultável")
		check(math.abs(d.Position.X) + d.Size.X / 2 <= C.LARGURA / 2 and d.Position.Z - d.Size.Z / 2 > 3, tag .. "dentro do corredor, longe da linha")
		for _, pt in pairs(h.pontos) do
			local dx, dz = math.abs(pt.pos.X - d.Position.X), math.abs(pt.pos.Z - d.Position.Z)
			if dx < 4 + d.Size.X / 2 and dz < 6.5 + d.Size.Z / 2 then check(false, tag .. "em cima do carro do ponto " .. pt.id) end
		end
	end
end
for f = 1, 10 do check((porBioma[f] or 0) >= 3, esperado[f] .. ": " .. tostring(porBioma[f]) .. " coberturas (≥ 3)") end
table.sort(zs)
local maior = zs[1] or 999
for i = 2, #zs do maior = math.max(maior, zs[i] - zs[i - 1]) end
check(#zs >= 30 and maior <= 35 and C.Z0 + C.COMPRIMENTO - zs[#zs] <= 35, "coberturas a cada ≤ 35 studs (maior vão " .. maior .. ")")

-- torre: UM poleiro, no fim do corredor, alto, com Part + Attachment; só cobertura bloqueia a visão dos pontos
check(#h.telhados == 1, "1 poleiro (torre)")
local t = h.telhados[1]
check(t.faixa == C.FAIXAS and t.de and t.ate and t.de <= 2 and t.ate == C.FAIXAS, "poleiro na faixa 10 cobrindo 2..10")
check(t.part and t.part.Name == "Poleiro1" and t.attachment and t.attachment.Name == "Poleiro" and t.attachment.Parent == t.part, "Poleiro1 e attachment")
check(t.olho and t.olho.Y > 25 and t.olho.Z > C.Z0 + C.COMPRIMENTO and math.abs(t.olho.X) < 1, "olho no alto, no fim do corredor, no eixo")
check(math.abs(t.part.Position.Y + t.part.Size.Y / 2 - t.pos.Y) < 0.01, "pos no topo da sacada")
check(t.cf.LookVector:Dot(Vector3.new(0, 0, -1)) > 0.99, "sniper olha corredor abaixo")
check(h.torre and h.torre:FindFirstChild("Corpo") and h.torre.Corpo.Position.Y + h.torre.Corpo.Size.Y / 2 > t.pos.Y + 10, "torre alta")
local function bloqueio(a, b)
	for _, s in ipairs(solidas) do
		if s ~= t.part and not s:IsDescendantOf(h.torre) and cruza(s, a, b) then return s end
	end
end
local vistos, total = 0, 0
for _, pt in pairs(h.pontos) do
	if pt.faixa >= 2 then
		total = total + 1
		local s = bloqueio(t.olho, pt.cf.Position + Vector3.new(0, 3, 0))
		if s and not s:HasTag("Cobertura") then check(false, "visão do ponto " .. pt.id .. " bloqueada por " .. s.Parent.Name .. "/" .. s.Name) end
		if not s then vistos = vistos + 1 end
	end
end
check(total == 44 and vistos >= total / 2, "torre vê " .. vistos .. "/" .. total .. " pontos (o resto atrás de cobertura)")
for z = 10, 395, 15 do -- a pista inteira, no eixo, à vista (fora da cobertura do centro)
	local s = bloqueio(t.olho, Vector3.new(C.LARGURA / 2 - 13, 3, z))
	if s and not s:HasTag("Cobertura") then check(false, "pista em z " .. z .. " bloqueada por " .. s.Name) end
end
-- cada faixa: alguma cobertura segura o raio da torre até um ponto logo atrás dela (o jogador agachado ali)
for f = 1, 10 do
	local ok = false
	for _, c in ipairs(h.coberturas) do
		if c.faixa == f then
			local alvo = c.cf.Position + Vector3.new(0, 3, -(c.tam.Z / 2 + 1))
			if cruza(c.part, t.olho, alvo) then ok = true end
		end
	end
	check(ok, esperado[f] .. ": cobertura bloqueia o raio da torre")
end
check(h.linha.part and h.linha.part.Name == "LinhaArremesso" and h.linha.cf.Position.Z == 0, "linha de arremesso")

-- seções isoladas: decor e paredes falhando não derrubam o chão, os pontos, as coberturas nem a torre
local h2 = Corr.build(workspace, CFrame.new(500, 0, 0), { falhar = { decor = true, predios = true } })
check(#h2.erros == 20, "erros das 20 seções que falharam (" .. #h2.erros .. ")")
check(h2.faixas[10].model:FindFirstChild("Chao") and h2.pontos[50].part and h2.coberturas[1].part and h2.telhados[1].part, "chão, pontos, coberturas e torre de pé")
local h3 = Corr.build(workspace, CFrame.new(-500, 0, 0), { falhar = { faixa = true } })
check(#h3.erros >= 10 and h3.model.Parent == workspace and h3.pontos[1].cf, "faixas falhando: handle continua com os CFrames")
local h4 = Corr.build(workspace, CFrame.new(0, 0, 900), { falhar = { torre = true, ceu = true } })
check(#h4.erros == 2 and h4.telhados[1].cf and h4.telhados[1].olho and not h4.telhados[1].part, "torre falhando: só ela some")
FIM()

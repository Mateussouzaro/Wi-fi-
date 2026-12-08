-- Etapa B (ROUBE-B): mapa e 8 garagens. bash tests/run_all.sh test_mapa
-- Confere: 8 garagens com todas as peças, portão abre/fecha (TweenService), vagas e expansão, proteção, nada
-- sobreposto, nascimento livre e com caminho até cada garagem, orçamento de peças, luz.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local GB = require(MODS.GarageBuilder)
local MB = require(MODS.MapBuilder)

-- TweenService de teste: grava o pedido e aplica o fim (o mock não anima)
local TS = game:GetService("TweenService")
local tweens = {}
TS.Create = function(_, inst, info, props)
	return { Play = function()
		table.insert(tweens, { inst = inst, info = info, props = props })
		for k, v in pairs(props) do inst[k] = v end
	end }
end

local mapa = MB.build(workspace)
local function ehParte(o) return o:IsA("BasePart") end
local function contar(raiz) local n = 0 for _, d in ipairs(raiz:GetDescendants()) do if ehParte(d) then n = n + 1 end end return n end

-- caixa alinhada aos eixos (mundo) de uma peça
local function aabb(p)
	local c, s = p.CFrame, p.Size
	local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
		local q = c * Vector3.new(sx * s.X / 2, sy * s.Y / 2, sz * s.Z / 2)
		local v = { q.X, q.Y, q.Z }
		for i = 1, 3 do lo[i] = math.min(lo[i], v[i]) hi[i] = math.max(hi[i], v[i]) end
	end end end
	return lo, hi
end
local function sobrepoeXZ(a, b, folga)
	folga = folga or 0
	local alo, ahi = aabb(a)
	local blo, bhi = aabb(b)
	return alo[1] < bhi[1] - folga and blo[1] < ahi[1] - folga and alo[3] < bhi[3] - folga and blo[3] < ahi[3] - folga
end
local function dentroOBB(p, pos, eps)
	local r = p.CFrame:PointToObjectSpace(pos)
	local s = p.Size
	eps = eps or 0.05
	return math.abs(r.X) < s.X / 2 - eps and math.abs(r.Y) < s.Y / 2 - eps and math.abs(r.Z) < s.Z / 2 - eps
end

-- 1. orçamento de peças
local total = contar(mapa.model)
print("pecas no mapa: " .. total)
check(total <= 15000, "mapa com no máximo 15 mil peças (" .. total .. ")")
check(total >= 3000, "mapa não está vazio (" .. total .. " peças)")

-- 2. as 8 garagens e todas as partes
check(#mapa.garagens == 8, "8 garagens")
local cores = {}
for i, g in ipairs(mapa.garagens) do
	local m = g.model
	local tag = "garagem " .. i .. ": "
	local n = contar(m)
	check(n <= 400, tag .. "no máximo 400 peças (" .. n .. ")")
	for _, nome in ipairs({ "Chao", "Portao", "Painel", "PainelMoldura", "Letreiro", "LetreiroNeon", "PlacaDinheiro", "Vitrine",
		"TapeteColeta", "TapeteEvento", "BotaoUpgrade", "CampoProtecao", "Area", "Expansao", "Totem", "Entrada", "ParedeFundo" }) do
		check(m:FindFirstChild(nome) ~= nil, tag .. "tem " .. nome)
	end
	for _, nome in ipairs({ "Folha", "Borda", "Rolo", "Barreira", "LuzTrava" }) do check(g.portao.model:FindFirstChild(nome) ~= nil, tag .. "portão tem " .. nome) end
	for v = 1, 20 do check(m:FindFirstChild("Vaga" .. v) == g.vagas[v].part, tag .. "Vaga" .. v) end
	check(g.placa:IsA("TextLabel") and g.placa.Text ~= "", tag .. "placa do dono (TextLabel com texto)")
	check(g.dinheiroGui:IsA("TextLabel") and g.dinheiroGui.Text == "$0", tag .. "placa de dinheiro")
	check(g.painel:FindFirstChild("PainelGui") ~= nil, tag .. "painel com SurfaceGui")
	local pr = g.botaoUpgrade:FindFirstChild("Prompt")
	check(pr and pr.ClassName == "ProximityPrompt" and pr.ActionText == "Melhorias", tag .. "botão de melhorias com ProximityPrompt")
	check(g.vitrine:FindFirstChild("Malha_Vitrine") and m:FindFirstChild("Letreiro"):FindFirstChild("Malha_Letreiro"), tag .. "pontos de malha")
	check(g.area.Transparency == 1 and g.area.CanCollide == false and g.expansao.area.Transparency == 1, tag .. "caixas invisíveis")
	local c = m:FindFirstChild("LetreiroNeon").Color
	local k = string.format("%.2f,%.2f,%.2f", c.R, c.G, c.B)
	check(cores[k] == nil, tag .. "cor do time única")
	cores[k] = true
	-- entrada fica na frente do portão, olhando para a avenida
	check(not GB.dentro(g, g.entrada.Position) and math.abs(g.entrada.Position.X) < math.abs(g.area.Position.X), tag .. "entrada fora, do lado da avenida")
	check(g.model:GetAttribute("Indice") == i and g.model:GetAttribute("Trancada") == false, tag .. "atributos")
end

-- 3. portão animado
local g1 = mapa.garagens[1]
local folha, borda = g1.portao.model.Folha, g1.portao.model.Borda
check(g1.portao.aberto() == true and folha.Size.Y < 1, "portão começa aberto (enrolado)")
tweens = {}
g1.portao.setAberto(false)
check(#tweens == 2 and tweens[1].inst == folha and tweens[2].inst == borda, "fechar pede 2 tweens (folha e borda)")
check(tweens[1].info.args[1] == GB.PORTAO.TEMPO, "tween com a duração de GarageBuilder.PORTAO.TEMPO")
check(g1.portao.aberto() == false and near(folha.Size.Y, GB.PORTAO.ALTURA) and near(folha.Size.X, GB.PORTAO.LARGURA), "fechado: folha cobre o vão")
check(near(folha.Position.Y, 0.5 + GB.PORTAO.ALTURA / 2, 1e-4) and borda.Position.Y < 1.5, "fechado: folha e borda embaixo")
check(g1.model:GetAttribute("PortaoAberto") == false, "atributo PortaoAberto")
g1.portao.setAberto(true)
check(g1.portao.aberto() == true and folha.Size.Y < 1 and folha.Position.Y > GB.PORTAO.ALTURA, "abrir: folha enrola para cima")
g1.portao.setTrancado(true)
check(g1.portao.barreira.CanCollide == true and g1.portao.aberto() == false and g1.model:GetAttribute("Trancada") == true, "trancar: barreira colide e portão fecha")
check(g1.portao.model.LuzTrava.Color.R > 0.9 and g1.portao.model.LuzTrava.Color.G < 0.4, "trancar: luz vermelha")
g1.portao.setTrancado(false)
check(g1.portao.barreira.CanCollide == false and g1.portao.aberto() == true and g1.portao.model.LuzTrava.Color.G > 0.8, "destrancar: abre e luz verde")

-- 4. vagas, expansão, proteção
for i, g in ipairs(mapa.garagens) do
	local tag = "garagem " .. i .. ": "
	local abertas = 0
	for n, v in ipairs(g.vagas) do
		check(GB.dentro(g, v.cf.Position + Vector3.new(0, 2, 0)), tag .. "vaga " .. n .. " dentro")
		check(near(v.cf.LookVector.X, g.model.Chao.CFrame.LookVector.X, 1e-6) and near(v.cf.Position.Y, 0.5, 1e-6), tag .. "vaga " .. n .. " virada para a avenida, no piso")
		if v.part:GetAttribute("Aberta") then abertas = abertas + 1 end
		local rel = g.area.CFrame:PointToObjectSpace(v.cf.Position)
		check(math.abs(rel.X) + 5.5 <= GB.LARGURA / 2 - 1 and math.abs(rel.Z) + 7 <= GB.FUNDO / 2 - 1, tag .. "vaga " .. n .. " longe das paredes")
		for n2 = n + 1, #g.vagas do
			if sobrepoeXZ(v.part, g.vagas[n2].part) then check(false, tag .. "vagas " .. n .. " e " .. n2 .. " sobrepostas") end
		end
		for _, o in ipairs({ g.vitrine, g.tapetes.coleta, g.tapetes.evento, g.botaoUpgrade, g.painel }) do
			check(not sobrepoeXZ(v.part, o), tag .. "vaga " .. n .. " livre de " .. o.Name)
		end
	end
	check(abertas == Config.UPGRADES.VAGAS_INICIAIS, tag .. "6 vagas abertas")
	-- cada nível de expansão libera exatamente as fileiras do teto (6 / 10 / 15 / 20)
	for nivel = 0, 3 do
		g.expansao.setNivel(nivel)
		local teto = nivel == 0 and Config.UPGRADES.VAGAS_INICIAIS or Config.UPGRADES.EXPANSAO[nivel].teto
		local livres = 0
		for n = 1, 20 do if GB.fileira(n) <= nivel + 1 then livres = livres + 1 end end
		check(livres == teto, tag .. "expansão " .. nivel .. ": " .. teto .. " vagas")
		for fila = 2, 4 do
			check((g.model:FindFirstChild("Tapume" .. fila) ~= nil) == (fila == nivel + 2), tag .. "expansão " .. nivel .. ": tapume " .. fila)
		end
		check(g.expansao.nivel() == nivel and g.model:GetAttribute("Expansao") == nivel, tag .. "nivel()")
	end
	g.expansao.setNivel(0)
	for n = 7, 20 do check(GB.dentro({ area = g.expansao.area }, g.vagas[n].cf.Position + Vector3.new(0, 2, 0)) == (GB.fileira(n) >= 2), tag .. "área de expansão cobre a vaga " .. n) end
	check(g.protecao.ativa() == false and g.protecao.part.Transparency == 1 and g.protecao.part.CanCollide == false, tag .. "proteção desligada")
	g.protecao.setAtiva(true)
	check(g.protecao.ativa() and g.protecao.part.Transparency < 0.5 and g.model:GetAttribute("Protegida") == true, tag .. "proteção visível")
	g.protecao.setAtiva(false)
	check(g.protecao.part.Transparency == 1 and g.protecao.part.CanCollide == false, tag .. "proteção desliga")
end

-- 5. nada sobreposto
local gs = mapa.garagens
for i = 1, 8 do
	local lo, hi = aabb(gs[i].area)
	check(lo[1] > 30 or hi[1] < -30, "garagem " .. i .. " fora da avenida e calçadas")
	check(math.max(math.abs(lo[1]), math.abs(hi[1]), math.abs(lo[3]), math.abs(hi[3])) < 258, "garagem " .. i .. " dentro do chão")
	for j = i + 1, 8 do
		local _, hj = aabb(gs[j].area)
		check(not sobrepoeXZ(gs[i].area, gs[j].area), "garagens " .. i .. " e " .. j .. " separadas")
		if (i <= 4) == (j <= 4) and j == i + 1 then
			local ljo = aabb(gs[j].area)
			check(near(ljo[3] - hi[3], 20, 1e-6), "vão de 20 studs entre " .. i .. " e " .. j)
		end
		local _ = hj
	end
end
local nomesAreas = {}
for nome in pairs(mapa.areas) do table.insert(nomesAreas, nome) end
table.sort(nomesAreas)
check(#nomesAreas >= 6, "pelo menos 6 áreas")
for _, nome in ipairs({ "concessionaria", "secreta", "evento", "estacionamento", "oficina", "loja" }) do check(mapa.areas[nome] ~= nil, "área " .. nome) end
for a = 1, #nomesAreas do
	local pa = mapa.areas[nomesAreas[a]]
	check(pa.Transparency == 1 and pa.CanCollide == false, "área " .. nomesAreas[a] .. " invisível")
	for _, g in ipairs(gs) do check(not sobrepoeXZ(pa, g.area), "área " .. nomesAreas[a] .. " fora da garagem " .. g.indice) end
	for b = a + 1, #nomesAreas do check(not sobrepoeXZ(pa, mapa.areas[nomesAreas[b]]), "áreas " .. nomesAreas[a] .. " e " .. nomesAreas[b] .. " separadas") end
end
local temSecreta = false
for _, p in ipairs(mapa.proibidas) do if p == mapa.areas.secreta then temSecreta = true end end
check(temSecreta, "área secreta é proibida para quem carrega carro")

-- peças que colidem (fora as próprias garagens) não entram em garagem nenhuma
local colide, porGaragem = {}, {}
for _, d in ipairs(mapa.model:GetDescendants()) do
	if ehParte(d) and d.CanCollide and d.Transparency < 1 then
		local lo, hi = aabb(d)
		table.insert(colide, { p = d, lo = lo, hi = hi })
	end
end
for _, g in ipairs(gs) do porGaragem[g.model] = true end
local function daGaragem(p) local a = p.Parent while a do if porGaragem[a] then return a end a = a.Parent end end
local invasores = 0
for _, c in ipairs(colide) do
	local dono = daGaragem(c.p)
	if c.hi[2] > 0.6 then
		for _, g in ipairs(gs) do
			if dono ~= g.model and sobrepoeXZ(c.p, g.area, 0.01) then invasores = invasores + 1 print("invade", g.indice, c.p.Name) end
		end
	end
end
check(invasores == 0, "nenhuma peça de fora colide dentro de uma garagem")

-- 6. esteira
local e = mapa.esteira
check(e.comprimento == Config.ESTEIRA.COMPRIMENTO and near((e.inicio.Position - e.fim.Position).Magnitude, e.comprimento, 1e-6), "esteira: início e fim a 300 studs")
check(near(e.inicio.LookVector.Z, -1, 1e-6) and e.inicio.Position.Z > e.fim.Position.Z, "esteira anda do portal (+z) para o túnel (-z)")
local est = mapa.model.Esteira
check(est.Cinta and est.PilarPortal and est.LetreiroPortal and est.TunelTeto and est.PlacaFim, "esteira: cinta, portal com luzes e túnel do fim")
local rolos, arcos = 0, 0
for _, c in ipairs(est:GetChildren()) do if c.Name == "Rolo" then rolos = rolos + 1 elseif c.Name == "Viga" then arcos = arcos + 1 end end
check(rolos >= 60 and arcos >= 4, "esteira: " .. rolos .. " rolos e " .. arcos .. " arcos")

-- 7. nascimento: chão embaixo, praça livre (raio 15) e caminho livre até cada garagem
local sp = mapa.spawn.Position
check(near(mapa.spawn.LookVector.Z, 1, 1e-6) and sp.Z < -150, "nascimento no fim -z da avenida, olhando para +z")
check(mapa.model.Praca.Nascimento.ClassName == "SpawnLocation" and math.abs(mapa.model.Praca.Nascimento.Position.Z - sp.Z) < 1, "SpawnLocation no nascimento")
local livre = true
for _, c in ipairs(colide) do
	if c.hi[2] > 1.0 and c.lo[2] < 20 then
		local dx = math.max(c.lo[1] - sp.X, 0, sp.X - c.hi[1])
		local dz = math.max(c.lo[3] - sp.Z, 0, sp.Z - c.hi[3])
		if dx * dx + dz * dz < 15 * 15 then livre = false print("na praça:", c.p.Name) end
	end
end
check(livre, "praça do nascimento livre num raio de 15 studs")
-- grade espacial dos que colidem
local grade, CEL = {}, 16
local function chave(i, j) return i * 100000 + j end
for _, c in ipairs(colide) do
	for i = math.floor(c.lo[1] / CEL), math.floor(c.hi[1] / CEL) do
		for j = math.floor(c.lo[3] / CEL), math.floor(c.hi[3] / CEL) do
			local k = chave(i, j)
			grade[k] = grade[k] or {}
			table.insert(grade[k], c.p)
		end
	end
end
local function bloqueio(pos)
	for _, p in ipairs(grade[chave(math.floor(pos.X / CEL), math.floor(pos.Z / CEL))] or {}) do
		if dentroOBB(p, pos) then return p end
	end
end
local function caminho(pontos)
	for k = 1, #pontos - 1 do
		local a, b = pontos[k], pontos[k + 1]
		local d = (b - a).Magnitude
		for s = 0, math.ceil(d) do
			local q = a + (b - a) * (s / math.max(1, math.ceil(d)))
			for _, y in ipairs({ 2.5, 4.5 }) do
				local p = bloqueio(Vector3.new(q.X, y, q.Z))
				if p then return false, p.Name .. string.format(" em %.0f,%.0f", q.X, q.Z) end
			end
		end
	end
	return true
end
for i, g in ipairs(gs) do
	local lado = g.area.Position.X < 0 and -1 or 1
	local ent, vaga = g.entrada.Position, g.vagas[1].cf.Position
	local ok, onde = caminho({ sp, Vector3.new(lado * 25, 0, sp.Z), Vector3.new(lado * 25, 0, ent.Z), ent, vaga })
	check(ok, "garagem " .. i .. ": caminho livre do nascimento até a vaga 1" .. (onde and (" (bate em " .. onde .. ")") or ""))
end
-- trancada: a barreira (invisível) corta o caminho da entrada até a vaga
local function cruzaBarreira(g)
	local a, b = g.entrada.Position, g.vagas[1].cf.Position
	for s = 0, 100 do
		local q = a + (b - a) * (s / 100)
		if g.portao.barreira.CanCollide and dentroOBB(g.portao.barreira, Vector3.new(q.X, 3, q.Z), 0) then return true end
	end
	return false
end
g1.portao.setTrancado(true)
check(cruzaBarreira(g1), "garagem trancada: a barreira bloqueia a entrada")
g1.portao.setTrancado(false)
check(not cruzaBarreira(g1), "garagem destrancada: passagem livre")
local ok, onde = caminho({ sp, Vector3.new(25, 0, -190), Vector3.new(25, 0, 0), Vector3.new(0, 0, 0), Vector3.new(-25, 0, 0) })
check(ok, "nascimento -> avenida -> faixa de pedestre atravessa a esteira" .. (onde and (" (bate em " .. onde .. ")") or ""))

-- 8. luz
local Lighting = game:GetService("Lighting")
check(Lighting.ClockTime == 14 and Lighting.Brightness == 3, "luz do dia (ClockTime 14, Brightness 3)")
for _, cl in ipairs({ "Atmosphere", "Sky", "BloomEffect", "ColorCorrectionEffect" }) do
	check(Lighting:FindFirstChildOfClass(cl) ~= nil, "Lighting tem " .. cl)
end
check(Lighting:FindFirstChildOfClass("BloomEffect").Intensity == 0.4 and Lighting:FindFirstChildOfClass("ColorCorrectionEffect").Saturation == 0.2, "Bloom e ColorCorrection da direção de arte")
MB.build(workspace)
local n = 0
for _, c in ipairs(Lighting:GetChildren()) do if c.ClassName == "Atmosphere" then n = n + 1 end end
check(n == 1, "montar duas vezes não duplica a Atmosphere")
-- item 1 (acabamento): Área Secreta = hangar escuro com neon, porta de cofre, névoa, pedestais com holofote e "???"
do
	local a = mapa.model:FindFirstChild("AreaSecreta", true)
	local porta = a and a:FindFirstChild("PortaSecreta")
	check(porta and porta.Shape == Enum.PartType.Cylinder and porta:GetAttribute("Trancada") == true and porta.CanCollide, "porta de cofre redonda, trancada")
	check(porta and porta:FindFirstChildWhichIsA("PointLight") ~= nil, "porta com luz")
	local det, neon, arcos = 0, 0, 0
	for _, d in ipairs(a:GetChildren()) do
		if d:GetAttribute("PortaDetalhe") then det = det + 1 end
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then neon = neon + 1 end
		if d.Name == "Arco" then arcos = arcos + 1 end
	end
	check(det >= 8, "porta tem detalhes que andam junto (" .. det .. ")")
	check(neon >= 30, "hangar com faixas neon (" .. neon .. ")")
	check(arcos >= 7, "telhado em arco (" .. arcos .. " chapas)")
	local nev = a:FindFirstChild("Nevoa")
	check(nev and nev:FindFirstChild("Nevoa") and nev.Nevoa.ClassName == "ParticleEmitter" and nev:FindFirstChild("Brilhos"), "névoa e brilhos dentro")
	check(nev and nev.Transparency == 1 and nev.CanCollide == false, "emissor da névoa invisível e sem colisão")
	local ped = MB.pedestaisSecretos(mapa.model)
	check(#ped == 3, "3 pedestais")
	for k, cf in ipairs(ped) do check(dentroOBB(mapa.areas.secreta, cf.Position, 0.5), "pedestal " .. k .. " dentro da área secreta") end
	local holo = 0
	for _, d in ipairs(a:GetChildren()) do if d.Name == "Holofote" and d:FindFirstChildWhichIsA("SpotLight") then holo = holo + 1 end end
	check(holo == 3, "holofote em cada pedestal")
	local pl = a:FindFirstChild("PlacaSecreta")
	check(pl and pl:FindFirstChildWhichIsA("SurfaceGui") and pl.Gui.Texto.Text == "???", "placa \"???\" acesa")
	-- a vitrine de vidro da porta: o vão fica coberto pelo disco (diagonal do vão < diâmetro)
	local S = MB.SECRETA
	check(math.sqrt(2) * S.VAO < S.DISCO, "disco cobre o vão da porta")
end

-- item 4 (acabamento): Iluminacao e Decoracao mudam a garagem por nível, sem passar de 400 peças
do
	local g = mapa.garagens[2]
	local m = g.model
	local function luzes() local n = 0 for _, d in ipairs(m.Iluminacao:GetDescendants()) do if d.ClassName == "PointLight" then n = n + 1 end end return n end
	local function pecasDe(f) local n = 0 for _, d in ipairs(f:GetDescendants()) do if ehParte(d) then n = n + 1 end end return n end
	check(m:FindFirstChild("Iluminacao") and m:FindFirstChild("Decoracao") and g.visual, "garagem tem pastas Iluminacao/Decoracao e handle.visual")
	check(pecasDe(m.Iluminacao) == 0 and pecasDe(m.Decoracao) == 0, "nível 0: sem enfeites")
	local antes, antesLuz = 0, -1
	for n = 1, #Config.UPGRADES.ILUMINACAO do
		g.visual.setIluminacao(n)
		local p, l = pecasDe(m.Iluminacao), luzes()
		check(p > antes and l > antesLuz, "iluminação nível " .. n .. ": mais peças e mais luzes (" .. p .. ", " .. l .. ")")
		check(l >= 2 * n, "iluminação nível " .. n .. ": 2 luminárias por nível")
		local cor = GB.COR_ILUMINACAO[Config.UPGRADES.ILUMINACAO[n].id]
		check(cor ~= nil and m.Iluminacao:FindFirstChild("NeonChao").Color == cor, "iluminação nível " .. n .. ": cor do item")
		check(g.visual.iluminacao() == n and m:GetAttribute("NivelLuz") == n, "nível de luz guardado " .. n)
		antes, antesLuz = p, l
	end
	g.visual.setIluminacao(99)
	check(g.visual.iluminacao() == #Config.UPGRADES.ILUMINACAO, "iluminação limitada ao máximo")
	local ids, ant = {}, 0
	for k, it in ipairs(Config.UPGRADES.DECORACAO) do
		table.insert(ids, it.id)
		g.visual.setDecoracao(ids)
		check(m.Decoracao:FindFirstChild("Deco_" .. it.id) ~= nil, "decoração desenhada: " .. it.id)
		local p = pecasDe(m.Decoracao)
		check(p > ant, "decoração " .. k .. " itens: mais peças")
		ant = p
	end
	local posteres = 0
	for _, c in ipairs(m.Decoracao:GetChildren()) do if c.Name == "Poster" then posteres = posteres + 1 end end
	check(posteres == 4, "12 decorações: 4 pôsteres")
	-- enfeites não invadem as vagas
	for _, d in ipairs(m.Decoracao:GetDescendants()) do
		if ehParte(d) then
			for n = 1, Config.GARAGEM.VAGAS do
				local rel = g.vagas[n].cf:PointToObjectSpace(d.Position)
				check(not (math.abs(rel.X) < 5.5 and math.abs(rel.Z) < 7), "enfeite " .. d.Name .. " fora da vaga " .. n)
			end
		end
	end
	local total = contar(m)
	check(total <= 400, "garagem com tudo (luz máx + 12 enfeites): no máximo 400 peças (" .. total .. ")")
	print("pecas garagem max", total)
	g.visual.setDecoracao({ "vaso", "inexistente" })
	check(#g.visual.decoracao() == 1 and m.Decoracao:FindFirstChild("Deco_inexistente") == nil, "id desconhecido ignorado")
	g.visual.setIluminacao(0) g.visual.setDecoracao({})
	check(pecasDe(m.Iluminacao) == 0 and pecasDe(m.Decoracao) == 0, "volta ao nível 0 (garagem liberada)")
end

FIM()

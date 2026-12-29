-- FACELESS-SISTEMAS: a ventilação. O traçado não atravessa sala nenhuma, é um tubo fechado do começo ao fim, cabe quem está agachado e não cabe quem está
-- em pé, cada boca chega à sua sala, e nenhuma peça do hotel montado invade o tubo nem o laboratório.
dofile("tests/comum.lua")
dofile("tests/kit_falso.lua")
local D, Planta, Dutos = require(SHARED.HotelDados), require(SHARED.Planta), require(SHARED.Dutos)
local P = Planta.montar()
local T = P.dutos

-- 1. traçado: as peças do kit que a arte entregou, três ramos em estrela
local n = {}
for _, p in ipairs(T.pecas) do
	n[p.chave] = (n[p.chave] or 0) + 1
	check(p.rot ~= nil, p.chave .. " achou um giro que serve")
end
check((n.duto_reto or 0) + (n.duto_fresta or 0) == 17 and n.duto_fresta == 4, "17 retos, 4 deles com fresta (" .. tostring(n.duto_reto) .. " + " .. tostring(n.duto_fresta) .. ")")
check(n.duto_curva == 4 and n.duto_rampa == 5 and n.duto_t == 1, "4 curvas, 5 rampas e 1 encontro")
check(#T.ramos == 3, "três ramos")
local onde = {}
for _, p in ipairs(T.pecas) do onde[string.format("%s/%.0f/%.0f", p.chave, p.x, p.z)] = p end
for _, k in ipairs({ "5/-25", "5/-5", "50/-5", "-30/-15" }) do check(onde["duto_curva/" .. k] ~= nil, "curva em " .. k) end
check(onde["duto_t/5/-15"] ~= nil and onde["duto_t/5/-15"].rot == 180, "o encontro fica em (5, -15) com o ramal para oeste")
for i, x in ipairs({ -25, -20, -15, -10, -5 }) do
	local p = onde["duto_rampa/" .. x .. "/-15"]
	check(p and near(p.y, -14 + 2.8 * (i - 1)) and p.rot == 90, "rampa em x " .. x .. " sobe para leste a partir de y " .. (p and p.y or "?"))
end
local L = { duto_cozinha = 45, duto_lavanderia = 40, duto_seguranca = 60 }
for _, r in ipairs(T.ramos) do
	check(near(r.L, L[r.id]), r.id .. " tem " .. r.L .. " studs")
	local v = P.vaoPorId[r.id]
	local x, y, z, dx, dz = Dutos.ponto(r, 0)
	local a = Planta.salasDoVao(v)
	check(v.tipo == "duto" and v.porta == "duto_grade" and v.fora, r.id .. ": a boca é um vão de duto")
	check(near(x, v.eixo == "x" and v.pos or v.c) and near(z, v.eixo == "x" and v.c or v.pos) and near(y, v.y + 0.25), r.id .. " começa no vão da boca")
	local fx, fz = Planta.VET[v.frente][1], Planta.VET[v.frente][2]
	check(fx == -dx and fz == -dz, r.id .. ": a grade olha para a sala")
	check("duto_" .. a.id == r.id, r.id .. " chega a " .. a.id)
	check(Planta.sala(x + fx * 2, y + 1, z + fz * 2) == a, r.id .. ": na frente da boca é a sala")
	local fxm, fym, fzm = Dutos.ponto(r, r.L)
	check(near(fxm, 5) and near(fym, 0.25) and near(fzm, -15), r.id .. " acaba no nó")
end

-- 2. nenhum pedaço atravessa sala (com as lajes de 2)
local function bate(a, b, f) return a.x0 < b.x1 - f and b.x0 < a.x1 - f and a.y0 < b.y1 - f and b.y0 < a.y1 - f and a.z0 < b.z1 - f and b.z0 < a.z1 - f end
local tubo = {}
for _, c in ipairs(T.celulas) do
	local k = c.y0 == c.y1 and 1 or 5
	local emX = c.abre.L or c.abre.O
	for i = 1, k do -- rampa em fatias: o tubo é inclinado
		local f0, f1 = (i - 1) / k, i / k
		local r, s = Dutos.onde(T, (c.x0 + c.x1) / 2, (c.y0 + c.y1) / 2 + 2, (c.z0 + c.z1) / 2)
		local sobe = k > 1 and select(6, Dutos.ponto(r, s)) or 0
		local y = sobe >= 0 and c.y0 + (c.y1 - c.y0) * f0 or c.y1 - (c.y1 - c.y0) * f1
		local x0, x1, z0, z1 = c.x0, c.x1, c.z0, c.z1
		if k > 1 then if emX then x0, x1 = c.x0 + 5 * f0, c.x0 + 5 * f1 else z0, z1 = c.z0 + 5 * f0, c.z0 + 5 * f1 end end
		table.insert(tubo, { id = c.ramo, x0 = x0, x1 = x1, y0 = y, y1 = y + 5 + math.abs(c.y1 - c.y0) / k, z0 = z0, z1 = z1 })
	end
end
for _, a in ipairs(P.ambientes) do
	local v = { x0 = a.x0, x1 = a.x1, y0 = a.y - 2, y1 = a.y + a.alt + 2, z0 = a.z0, z1 = a.z1 }
	for _, d in ipairs(tubo) do check(not bate(v, d, 0.01), d.id .. " não atravessa " .. a.id) end
	v.y0, v.y1 = a.y, a.y + a.alt
	for _, c in ipairs(T.caixas) do check(not bate(v, { x0 = c.x - c.sx / 2, x1 = c.x + c.sx / 2, y0 = c.y - c.sy / 2, y1 = c.y + c.sy / 2, z0 = c.z - c.sz / 2, z1 = c.z + c.sz / 2 }, 0.01), "a chapa de " .. c.amb .. " fica fora de " .. a.id) end
end

-- 3. quem está dentro está num duto, e não numa sala
for _, r in ipairs(T.ramos) do
	for s = 0.5, r.L, 0.5 do
		local x, y, z = Dutos.ponto(r, s)
		local a = Planta.sala(x, y + 3, z)
		check(a and a.duto and (a == r or s > r.L - 2.6), r.id .. " " .. s .. ": sala do ponto é o ramo (" .. tostring(a and a.id) .. ")")
		local q, sq, d = Dutos.onde(T, x, y + 2, z)
		check(d < 0.01 and math.abs(Dutos.distancia(q, sq, r, s)) < 0.01, r.id .. " " .. s .. ": o lugar no eixo é achado de volta")
	end
end
local a, b, c = T.porId.duto_cozinha, T.porId.duto_seguranca, T.porId.duto_lavanderia
check(Dutos.distancia(a, 0, b, 0) == 105 and Dutos.distancia(a, 0, c, 0) == 85 and Dutos.distancia(b, 10, b, 25) == 15, "distância por dentro dos dutos")
local r, s = a, 40
for _ = 1, 40 do r, s = Dutos.andar(r, s, b, 50, 0.5) end
check(r == b and near(s, 50), "andar passa pelo nó e para no destino")
local tem = Planta.alcance("cozinha", function(v) return v.tipo == "duto" end)
check(tem.duto_cozinha and tem.duto_lavanderia and tem.lavanderia and tem.seguranca and not tem.restaurante, "pelos dutos a cozinha alcança a lavanderia e a segurança")
tem = Planta.alcance("cozinha", function(v) return v.tipo ~= "duto" and v.tipo ~= "janela" end)
check(tem.restaurante and not tem.duto_cozinha, "quem não entra em duto não os conta como caminho")

-- 4. o hotel montado: nada invade o tubo, e o tubo é fechado
local Hotel, Portas, Modelos = require(MODS.Hotel), require(MODS.Portas), require(MODS.Modelos)
local raiz = Instance.new("Folder")
raiz.Name = "Hotel"
raiz.Parent = workspace
local H = Hotel.construir(raiz, { exterior = true })
local peca, total, invade = {}, 0, {}
for _, p in ipairs(raiz:GetDescendants()) do
	if p:IsA("BasePart") then
		total = total + 1
		local cf, t = p.CFrame, p.Size
		local rv, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local hx = (math.abs(rv.X) * t.X + math.abs(u.X) * t.Y + math.abs(l.X) * t.Z) / 2
		local hy = (math.abs(rv.Y) * t.X + math.abs(u.Y) * t.Y + math.abs(l.Y) * t.Z) / 2
		local hz = (math.abs(rv.Z) * t.X + math.abs(u.Z) * t.Y + math.abs(l.Z) * t.Z) / 2
		local q = { p = p, x0 = cf.X - hx, x1 = cf.X + hx, y0 = cf.Y - hy, y1 = cf.Y + hy, z0 = cf.Z - hz, z1 = cf.Z + hz }
		local dono, o = p.Name, p.Parent
		while o and o ~= raiz do dono, o = o.Name .. "." .. dono, o.Parent end
		if p.CanCollide and p.CanQuery ~= false then table.insert(peca, q) end
		local meu = dono:find("duto") or dono:find("Duto") or dono:find("Colisoes", 1, true)
		if not meu then for _, d in ipairs(tubo) do if bate(q, d, 0.3) then invade[d.id .. " < " .. dono] = string.format("x %.1f..%.1f y %.1f..%.1f z %.1f..%.1f", q.x0, q.x1, q.y0, q.y1, q.z0, q.z1) end end end
	end
end
check(total > 2000, "hotel montado para medir (" .. total .. " peças)")
for k, m in pairs(invade) do check(false, k .. " " .. m) end
-- caixas perto de cada ponto, sem rampa (a cunha é conferida pela conta)
local function dentro(q, x, y, z) return x > q.x0 and x < q.x1 and y > q.y0 and y < q.y1 and z > q.z0 and z < q.z1 end
local chapa = {}
for _, q in ipairs(peca) do if not q.p:IsA("WedgePart") and q.x0 < 56 and q.x1 > -36 and q.z0 < 2 and q.z1 > -30 and q.y0 < 7 and q.y1 > -16 then table.insert(chapa, q) end end
local function corpo(x, y, z, raio, alto, agachado) -- alguma peça sólida dentro do corpo? (caixa de 2 raios de lado, do piso ao alto)
	for _, q in ipairs(chapa) do
		if not (agachado and q.p.CollisionGroup == "Duto") and q.x0 < x + raio and q.x1 > x - raio and q.z0 < z + raio and q.z1 > z - raio and q.y0 < y + alto and q.y1 > y + 0.05 then return q.p end
	end
	return nil
end
local presos, empe, furos = 0, 0, 0
--- distância até a primeira chapa num raio na horizontal (as grades ainda estão fechadas)
local function raio(x, y, z, vx, vz)
	local perto = math.huge
	for _, q in ipairs(chapa) do
		if y > q.y0 and y < q.y1 then
			local de, ate = 0, perto
			for _, k in ipairs({ { x, vx, q.x0, q.x1 }, { z, vz, q.z0, q.z1 } }) do
				if math.abs(k[2]) < 1e-6 then
					if k[1] < k[3] or k[1] > k[4] then ate = -1 end
				else
					local t0, t1 = (k[3] - k[1]) / k[2], (k[4] - k[1]) / k[2]
					de, ate = math.max(de, math.min(t0, t1)), math.min(ate, math.max(t0, t1))
				end
			end
			if de <= ate then perto = de end
		end
	end
	for _, w in ipairs(T.rampas) do -- a cunha sobe para leste
		local d = (w.x0 + (y - w.y0) * (w.x1 - w.x0) / (w.y1 - w.y0) - x) / (math.abs(vx) < 1e-6 and 1e-6 or vx)
		if y > w.y0 and y < w.y1 and d > 0 and vx > 0 and z + vz * d > w.z0 and z + vz * d < w.z1 then perto = math.min(perto, d) end
	end
	return perto
end
for _, ra in ipairs(T.ramos) do
	for s1 = 0.5, ra.L do
		local x, y, z = Dutos.ponto(ra, s1)
		for g = 0, 330, 30 do
			for _, h in ipairs({ 0.6, 4.3 }) do
				local vx, vz = math.cos(math.rad(g)), math.sin(math.rad(g))
				local d = raio(x, y + h, z, vx, vz)
				local fim = d < 80 and Dutos.celula(T, x + vx * (d - 0.01), y + h, z + vz * (d - 0.01)) or nil
				if not fim then furos = furos + 1 end
			end
		end
	end
end
for _, e in ipairs(Portas.lista) do if e.tipo == "duto" then for i, q in ipairs(chapa) do if q.p == e.colisao then table.remove(chapa, i) break end end end end -- agora com as grades abertas
for _, ra in ipairs(T.ramos) do
	for s1 = 0.3, ra.L, 0.35 do
		local x, y, z, _, _, inc = Dutos.ponto(ra, s1)
		if corpo(x, y + math.abs(inc) * 1.1, z, 1.1, 6, true) then presos = presos + 1 end -- agachado: o corpo de verdade continua alto, mas atravessa o teto
		if not corpo(x, y + math.abs(inc) * 1.1, z, 1.1, 5.4, false) then empe = empe + 1 end
	end
end
check(presos == 0, "agachado cabe em todo o caminho (" .. presos .. " apertos)")
check(empe == 0, "em pé não cabe em lugar nenhum do caminho (" .. empe .. " folgas)")
check(furos == 0, "nenhum raio escapa do tubo pela chapa (" .. furos .. ")")
-- a boca aberta: barreira só para quem está em pé, que não tapa a vista
local bocas = 0
for _, p in ipairs(H.vazadas:GetChildren()) do
	if p.CollisionGroup == "Duto" then
		bocas = bocas + 1
		check(p.CanCollide and p.Size.Y == 4.5, "barreira da boca segura quem está em pé")
	end
end
check(bocas == 3, "uma barreira em cada boca (" .. bocas .. ")")
local PS = game:GetService("PhysicsService")
check(PS:IsCollisionGroupRegistered("Agachado") and PS:CollisionGroupsAreCollidable("Duto", "Default") and not PS:CollisionGroupsAreCollidable("Duto", "Agachado") and PS:CollisionGroupsAreCollidable("Agachado", "Default"), "o teto do duto só deixa passar o corpo agachado")
-- na sala, a menos de SOLEIRA de uma boca aberta, quem está agachado ainda não pode levantar
local x, y, z, dx, dz = Dutos.ponto(a, 0)
local function sol(d, aberta) return Dutos.soleira(T, x - dx * d, y + 3, z - dz * d, 1.6, function() return aberta end) end
check(sol(1, true) == a and sol(2.5, true) == nil and sol(1, false) == nil, "soleira: perto da boca aberta, sim; longe ou com a grade fechada, não")

-- 5. grades: uma por boca e uma no meio do caminho
for _, k in ipairs({ "duto_cozinha", "duto_lavanderia", "duto_seguranca", "duto_no" }) do
	local e = Portas.porId[k]
	check(e and e.tipo == "duto" and #e.prompts == 2 and e.modelo.Parent == H.portas and e.colisao.Parent == H.vazadas, k .. ": grade com um botão de cada lado, que segura o corpo e deixa ver")
	check(#Modelos.grupo(e.modelo, "Grade") > 0, k .. " tem a folha")
end
check(#Modelos.grupo(Portas.porId.duto_no.modelo, "Fixo") == 0, "a grade do meio é só a folha: o duto em volta já existe")
check(Portas.porId.duto_cozinha.trancada and Portas.porId.duto_lavanderia.trancada and Portas.porId.duto_no.trancada and not Portas.porId.duto_seguranca.trancada, "cozinha e lavanderia esperam a energia, o meio espera os fusíveis")
local e = Portas.porId.duto_seguranca
check(Portas.abrir(e, nil, 0.5) and e.aberta and not e.prompts[1].Enabled and not Portas.fechar(e) and e.modelo:GetAttribute("Grade") == 1, "aberta, a grade não fecha mais")
Portas.reiniciar()
check(not e.aberta and e.prompts[1].Enabled and e.modelo:GetAttribute("Grade") == 0 and e.colisao.CanCollide, "partida nova: a grade volta ao lugar")
FIM()

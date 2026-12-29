-- FACELESS-SISTEMAS: a planta em dados. Nenhuma sala sem saída, vãos alinhados às duas salas, nada sobreposto, portas livres e
-- cada objetivo alcançável na ordem do capítulo (e só depois da tranca certa), com o agente de raio 1,5 e altura 5.
dofile("tests/comum.lua")
dofile("tests/grade.lua")
dofile("tests/conferir_planta.lua")
local D = require(SHARED.HotelDados)
local Planta = require(SHARED.Planta)
local P = Planta.montar()

-- 1 a 5. o que vale para qualquer planta
local tipos = CONFERIR(P, "saguao", true)
check(#D.QUARTOS >= 4, "pelo menos 4 quartos abertos (" .. #D.QUARTOS .. ")")
for i, q in ipairs(D.QUARTOS) do
	for j = i + 1, #D.QUARTOS do
		local dif = 0
		for k in pairs(tipos[q.id]) do if not tipos[D.QUARTOS[j].id][k] then dif = dif + 1 end end
		for k in pairs(tipos[D.QUARTOS[j].id]) do if not tipos[q.id][k] then dif = dif + 1 end end
		check(dif >= 4 and q.tema ~= D.QUARTOS[j].tema, q.id .. " e " .. D.QUARTOS[j].id .. " são diferentes (" .. dif .. ")")
	end
end

-- 6. objetivos alcançáveis na ordem e só depois da tranca certa
local function trancas(menos)
	local f = {}
	for _, v in ipairs(P.vaos) do if v.tranca and not menos[v.tranca] then f[v.id] = true end end
	return f
end
local s0 = D.NASCER[2]
local function etapa(nome, abertas)
	local g = GRADE.nova(P, trancas(abertas))
	local v, q = g.alcance(s0.x, 0, s0.z)
	return function(p, deve)
		local x, y, z = Planta.ponto(p)
		if p.em then -- item em cima de móvel: basta chegar a 6 studs dele (alcance do botão)
			local o = P.itemPorId[p.em]
			local a = P.porId[o.amb]
			local chao = o.pai and o.pai.y or (o.pivo == "parede" and a.y or o.y)
			if a.alt > 12 and o.y > a.y + 13 then chao = a.y + 14 end
			local ok = false
			for no in pairs(v) do
				if math.abs(no.y - chao) < 1.5 and (no.x - x) ^ 2 + (no.z - z) ^ 2 < 36 then -- na mesma sala: através da parede o botão não vale
					local s = Planta.sala(no.x, no.y + 1, no.z)
					if s and (s.id == a.id or s.quarto ~= nil and s.quarto == a.quarto) then ok = true end
				end
			end
			check(ok == deve, string.format("%s: %s %s", nome, p.em, deve and "alcançável" or "ainda trancado"))
		else
			local no = g.no(x, y, z)
			check((no ~= nil and v[no] ~= nil) == deve, string.format("%s: (%s %.0f,%.0f) %s", nome, p.id or p.sala or "ponto", x, z, deve and "alcançável" or "ainda trancado"))
		end
	end, q
end
local e1 = etapa("sem chave", {})
for _, s in ipairs(D.NASCER) do e1(s, true) end
for _, p in ipairs(D.CHAVE) do e1(p, true) end
e1({ em = "gerador1" }, false)
e1({ em = "mesa_seguranca" }, false)
--- todos os lugares de fusível de uma zona, alcançáveis ou não
local function zona(e, id, deve)
	local n = 0
	for _, z in ipairs(D.ZONAS) do
		if z.id == id then for _, s in ipairs(z.salas) do for _, p in ipairs(D.FUSIVEIS[s]) do
			e(p, deve)
			n = n + 1
		end end end
	end
	check(n >= 6, "zona " .. id .. " tem " .. n .. " lugares de fusível")
end
zona(e1, "andar", true) -- o andar já pode ser explorado
zona(e1, "cozinha", false)
zona(e1, "subsolo", false)
local e2 = etapa("com a chave", { chave = true })
e2({ em = "gerador1" }, true)
e2({ em = "gerador2" }, true)
e2({ em = "mesa_seguranca" }, false)
zona(e2, "subsolo", true) -- a lavanderia abre junto com a descida aos geradores
zona(e2, "cozinha", false) -- o restaurante só com a energia
e2({ em = "alavanca" }, false)
local e3 = etapa("com energia", { chave = true, energia = true })
e3({ em = "caixa_fusiveis" }, true)
for _, z in ipairs(D.ZONAS) do zona(e3, z.id, true) end
e3({ sala = "emerg_patamar", x = 70, z = -93.4 }, true)
local e4 = etapa("com fusíveis", { chave = true, energia = true, fusiveis = true })
e4({ em = "mesa_seguranca" }, true)
e4({ em = "teclado" }, true)
e4({ em = "alavanca" }, false)
local e5, area = etapa("final", { chave = true, energia = true, fusiveis = true, final = true })
e5({ em = "alavanca" }, true)
e5({ sala = "rampa", x = 141, z = 20, y = 9.8 }, true)
for _, no in ipairs(D.NOS) do e5(no, no.sala ~= "laboratorio") end -- o laboratório é segredo: nenhuma tranca do capítulo o abre
for _, f in ipairs(D.FUNDOS) do e5(f, true) end
for _, b in ipairs(D.BATERIAS) do e5(b, true) end
e5(D.MONSTRO.inicio, true)
e5(D.MONSTRO.final, true)
check(area > 7000, "área andável do hotel (" .. area .. " células)")
-- esconderijos: a entrada (na frente do armário, do lado da cama) precisa ser alcançável
local TUDO = { chave = true, energia = true, fusiveis = true, final = true }
local g5 = GRADE.nova(P, trancas(TUDO))
local v5 = g5.alcance(s0.x, 0, s0.z)
-- laboratório: pelo fundo falso do guarda-roupa do porão, com a porta ainda trancada por dentro; ou por ela, já destrancada
local PERTO = { porao = true, laboratorio = true, geradores = true, tecnico_b = true, tecnico_a = true }
local lab = D.ITENS.laboratorio and P.porId.laboratorio
local gp = GRADE.nova(P, trancas(TUDO), { lab_secreta = true }, PERTO)
local vp = gp.alcance(42, -14, -15)
local gl = GRADE.nova(P, trancas({ chave = true, energia = true, fusiveis = true, final = true, dentro = true }), nil, PERTO)
local vl = gl.alcance(42, -14, -15)
local function chega(g, v, x, y, z) local n = g.no(x, y, z) return n ~= nil and v[n] ~= nil end
for _, no in ipairs(D.NOS) do if no.sala == lab.id then check(chega(gp, vp, no.x, lab.y, no.z) and chega(gl, vl, no.x, lab.y, no.z), "laboratório alcançável pela passagem e pela porta") end end
for _, b in ipairs(D.FIXAS) do
	local x, _, z = Planta.ponto(b)
	local perto = false
	for no in pairs(vp) do if (no.x - x) ^ 2 + (no.z - z) ^ 2 < 30 and Planta.sala(no.x, no.y + 1, no.z) == lab then perto = true end end
	check(perto, "bateria do laboratório ao alcance da mão")
end
-- 106 e 107: parede fechada, dois quartos; painel aberto, um caminho só
local QUARTOS = { q106 = true, q106h = true, q107 = true, q107h = true }
for i, abertas in ipairs({ {}, { q106_107 = true } }) do
	local g = GRADE.nova(P, nil, abertas, QUARTOS)
	check(chega(g, g.alcance(50, 14, 14), 60, 14, 13) == (i == 2), "do quarto 106 ao 107 " .. (i == 2 and "com o painel aberto" or "só com o painel aberto"))
end
local esc = 0
for _, o in ipairs(P.itens) do
	if o.esconde then
		esc = esc + 1
		local ok = false
		local lados = o.colisao == "armario" and { { 0, -o.F / 2 - 2 } } or { { -o.L / 2 - 2, 0 }, { o.L / 2 + 2, 0 }, { 0, -o.F / 2 - 2 } }
		for _, l in ipairs(lados) do
			local x, z = Planta.girar(l[1], l[2], o.rot)
			local g, v = g5, v5
			if o.amb == lab.id then g, v = gl, vl end
			local no = g.no(o.x + x, o.y, o.z + z, 1)
			if no and v[no] then ok = true end
		end
		check(ok, string.format("esconderijo %s em %s tem entrada livre", o.chave, o.amb))
	end
end
check(esc >= 16, "esconderijos no hotel: " .. esc)
-- canto vivo: dentro das salas, todo entalhe de 0,5 x 0,5 e toda ponta de parede têm a sua quina, virada para o quadrante vazio
local function naParede(x, y, z)
	for _, w in ipairs(P.paredes) do
		if not w.friso and y > w.y and y < w.y + 12 then
			local s = Planta.lado(P.porId[w.amb], w.lado)
			local ao, fundo = x, (z - s.pos) * s.nz
			if s.eixo == "x" then ao, fundo = z, (x - s.pos) * s.nx end
			if math.abs(ao - w.c) < w.larg / 2 and fundo > 0 and fundo < 0.5 then return true end
		end
	end
	return false
end
local tem, entalhes = {}, 0
for _, q in ipairs(P.quinas) do
	local dx, dz = Planta.girar(0.25, -0.25, q.rot)
	tem[string.format("%.2f/%.2f/%.2f", q.x + dx, q.y, q.z + dz)] = q
end
for _, y in ipairs({ -14, 0, 14 }) do
	for x = -85, 150, 5 do
		for z = -100, 60, 5 do
			for sx = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local px, pz, h = x + sx * 0.25, z + sz * 0.25, y + 5
					local a, b, c = naParede(x - sx * 0.25, h, pz), naParede(px, h, z - sz * 0.25), naParede(x - sx * 0.25, h, z - sz * 0.25)
					-- entalhe (os dois vizinhos cobertos) ou ponta solta de parede dupla (só um vizinho e o oposto)
					local s = Planta.sala(px, h, pz)
					if s and not s.duto and not naParede(px, h, pz) and ((a and b) or (c and (a or b))) then
						entalhes = entalhes + 1
						check(tem[string.format("%.2f/%.2f/%.2f", px, y, pz)], string.format("quina no canto vivo %g,%g,%g (%d,%d)", x, y, z, sx, sz))
					end
				end
			end
		end
	end
end
-- lugares vizinhos: no mesmo cômodo (nunca atrás da parede), no piso (nunca em cima do móvel), onde ele cabe
local function semMovel(x, y, z) -- o piso da sala, ou o tampo do móvel que estiver ali
	local s = Planta.sala(x, y, z)
	local h = s and (s.id == "saguao" and y > 14 and 14 or s.y)
	for _, c in ipairs(P.caixas) do
		local dx, dz = Planta.girar(x - c.x, z - c.z, -(c.rot or 0))
		if c.tipo == "movel" and h and math.abs(dx) < c.sx / 2 and math.abs(dz) < c.sz / 2 and math.abs(c.y - c.sy / 2 - h) < 1 then h = c.y + c.sy / 2 end
	end
	return h
end
for _, c in ipairs({ { "q107", 67, 14, 11.5 }, { "q104", 48, 14, -32 }, { "saguao", -28, 18, 14 }, { "estacionamento", 72, -8.6, 10 }, { "estacionamento", 79, -14, 50 }, { "escritorio", -53.5, 0, 42.5 } }) do
	local l = Planta.aoLado(c[2], c[3], c[4], 1.5, 5, 6, semMovel)
	local certo, longe = #l >= 2, 0
	for _, q in ipairs(l) do
		certo = certo and Planta.sala(q[1], q[2] + 1, q[3]).id == c[1] and Planta.livre(q[1], q[2], q[3], 1.5, 5) and (q[2] == P.porId[c[1]].y or q[2] == 14)
		longe = math.max(longe, math.sqrt((q[1] - c[2]) ^ 2 + (q[3] - c[4]) ^ 2))
	end
	check(certo and longe < 9.1, "vizinhos de " .. c[1] .. " " .. c[2] .. "," .. c[4] .. ": " .. #l .. ", até " .. math.floor(longe * 10) / 10)
end
check(#Planta.aoLado(48, 14, -32, 1.5, 5, 6, function() return nil end) == 0 and #Planta.aoLado(9999, 0, 0, 1.5, 5, 6, semMovel) == 0, "sem piso em volta ou fora do hotel: nenhum")
check(entalhes == #P.quinas and entalhes >= 10, "cada quina cobre um entalhe: " .. entalhes .. " de " .. #P.quinas)
FIM()

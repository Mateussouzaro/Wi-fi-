-- FACELESS-SISTEMAS: nada de vazio atrás de batente, parede ou canto (28/12: o dono viu o céu pelo batente do banheiro). Contas em cima da planta:
-- o que se vê com a porta fechada, o miolo opaco das paredes, as pontas dos canos do teto e o que fica em cima do balcão. A vista de verdade, raio a
-- raio, de todos os pontos do hotel e do saguão de entrada: tools/olhar.py (precisa das malhas); o que flutua ou afunda: tools/apoio.py.
dofile("tests/comum.lua")
local Planta = require(SHARED.Planta)
local Kit = require(SHARED.Kit)
local Vis = require(SHARED.Visibilidade)
local P = Planta.montar()

-- 1. visibilidade: a tabela é de mão dupla e nunca esconde um ambiente do vizinho que se vê por um vão sem folha, com buraco ou com a porta aberta
--- de a se vê b com só estas portas abertas?
local function ve(a, b, abertas)
	local c = Vis[a] and Vis[a][b]
	if c == nil or c == true then return c == true end
	for _, portas in ipairs(c) do
		local livre = true
		for _, id in ipairs(portas) do livre = livre and abertas[id] == true end
		if livre then return true end
	end
	return false
end
local function escrito(c)
	if c == true or c == nil then return tostring(c) end
	local r = {}
	for _, portas in ipairs(c) do table.insert(r, table.concat(portas, "+")) end
	return table.concat(r, "/")
end
local pares, caminhos = 0, 0
for a, t in pairs(Vis) do
	check(P.porId[a] ~= nil, "ambiente existe: " .. a)
	for b, c in pairs(t) do
		pares = pares + 1
		check(a ~= b and Vis[b] ~= nil and escrito(Vis[b][a]) == escrito(c), a .. " vê " .. b .. " (" .. escrito(c) .. "), e " .. b .. " vê " .. a .. " pelas mesmas portas")
		for _, portas in ipairs(c == true and {} or c) do
			caminhos = caminhos + 1
			check(#portas > 0, a .. " para " .. b .. ": caminho sem porta é o mesmo que sempre")
			for _, id in ipairs(portas) do
				local v = P.vaoPorId[id]
				check(v ~= nil and (v.secreta ~= nil or v.porta ~= nil) and not Planta.vazado(v), a .. " para " .. b .. ": " .. id .. " é uma porta que tapa a vista")
			end
		end
	end
end
check(pares > 200 and caminhos > 50, string.format("tabela: %d pares, %d caminhos por portas", pares, caminhos))
local abertos, vazados, suites = 0, 0, 0
for _, v in ipairs(P.vaos) do
	local a, b = Planta.salasDoVao(v)
	if a and b then
		if not v.porta and not v.secreta then abertos = abertos + 1 end
		if Planta.vazado(v) then vazados = vazados + 1 end
		local tapa = (v.secreta or v.porta and v.porta:sub(1, 6) == "porta_") and not Planta.vazado(v)
		if Vis[a.id] then check(ve(a.id, b.id, tapa and { [v.id] = true } or {}), "de " .. a.id .. " se vê " .. b.id .. " pelo vão " .. v.id .. (tapa and " aberto" or "")) end
	end
end
for _, s in ipairs(P.dados.QUARTOS) do
	suites = suites + 1
	local q, h, b = s.id, s.id .. "h", s.id .. "b"
	check(ve(q, h, {}) and ve(q, b, {}) and ve(h, q, {}) and ve(h, b, {}) and ve(b, q, {}) and ve(b, h, {}), q .. ": quarto, hall e banheiro se enxergam com tudo fechado")
	local livre = false
	for _, v in ipairs(P.vaos) do
		local x, y = Planta.salasDoVao(v)
		if x and y and (x.id == b or y.id == b) then livre = livre or v.semFolha == true end
	end
	check(livre, q .. ": o banheiro só tem batente, e o cliente sabe disso (semFolha)")
end
check(suites == 6 and abertos > 10 and vazados >= 10, string.format("suítes %d, vãos livres %d, vãos que deixam ver fechados %d", suites, abertos, vazados))
for _, v in ipairs(P.vaos) do -- toda folha arrombada ou com visor do kit está na lista de quem deixa ver
	if v.porta and (v.porta == "porta_seguranca" or v.porta == "porta_quarto" and v.e == "b" or v.porta == "porta_corta_fogo" and v.e == "c") then check(Planta.vazado(v), v.id .. " deixa ver mesmo fechada") end
end

-- 2. miolo: cada parede, de ponta a ponta e do piso ao teto, tem a chapa opaca ou um vão. Amostra de 0,5 em 0,5
local porAmb = {}
for _, m in ipairs(P.miolos) do
	porAmb[m.amb] = porAmb[m.amb] or {}
	table.insert(porAmb[m.amb], m)
end
local furos, amostras, cobrindo = {}, 0, {}
for _, a in ipairs(P.ambientes) do
	for _, l in ipairs(not (a.semParede or a.parede == nil) and { "N", "S", "L", "O" } or {}) do
		if not (a.aberto and a.aberto[l]) then
			local s = Planta.lado(a, l)
			for _, cam in ipairs(Planta.camadas(a)) do
				local vaos = Planta.vaosDoLado(P.vaos, s, cam.y)
				local c = s.de + 0.25
				while c < s.ate do
					local y = cam.y + 0.25
					while y < cam.y + cam.alt do
						local noVao = false
						for _, v in ipairs(vaos) do
							local q = v.fura or v.tipo == "vazio" and { v.larg / 2, 0, cam.alt } or Planta.VAO[v.tipo]
							if math.abs(c - v.c) < q[1] + 0.05 and y > cam.y + q[2] - 0.05 and y < cam.y + q[3] + 0.05 then noVao = true end
						end
						local coberto = false
						for _, m in ipairs(porAmb[a.id] or {}) do
							local mc, larg, mp = m.x, m.sx, m.z
							if s.eixo ~= "z" then mc, larg, mp = m.z, m.sz, m.x end
							if math.abs(mp - s.pos) < 0.2 and math.abs(mc - c) <= larg / 2 and math.abs(m.y - y) <= m.sy / 2 then coberto = true break end
						end
						amostras = amostras + 1
						if not noVao and not coberto then furos[a.id .. "/" .. l] = (furos[a.id .. "/" .. l] or 0) + 1 end
						if noVao and coberto then cobrindo[a.id .. "/" .. l] = true end
						y = y + 0.5
					end
					c = c + 0.5
				end
			end
		end
	end
end
local nomes = {}
for k, n in pairs(furos) do table.insert(nomes, k .. " " .. n) end
table.sort(nomes)
check(#nomes == 0, "parede sem miolo: " .. table.concat(nomes, ", "))
check(amostras > 20000, "amostras do miolo: " .. amostras)

-- 3. canos do teto: nenhuma linha acaba no ar
local pontas, soltas = 0, {}
for _, o in ipairs(P.itens) do
	if o.chave == "tubos_10" then
		for s = -1, 1, 2 do
			pontas = pontas + 1
			local ux, uz = Planta.girar(s, 0, o.rot)
			local x, z, a = o.x + ux * o.L / 2, o.z + uz * o.L / 2, P.porId[o.amb]
			local ok = (ux > 0.5 and a.x1 - x or ux < -0.5 and x - a.x0 or uz > 0.5 and a.z1 - z or z - a.z0) <= 0.8
			for _, r in ipairs(P.itens) do
				if r ~= o and r.amb == o.amb then
					if r.chave == "tubos_10" then
						for t = -1, 1, 2 do
							local vx, vz = Planta.girar(t, 0, r.rot)
							if math.abs(r.x + vx * r.L / 2 - x) + math.abs(r.z + vz * r.L / 2 - z) < 1 then ok = true end
						end
					elseif r.chave == (s > 0 and "tubos_curva_d" or "tubos_curva_e") and math.abs(r.x - x) + math.abs(r.z - z) < 0.01 then
						ok = true
					end
				end
			end
			if not ok then table.insert(soltas, string.format("%s (%.1f, %.1f)", o.amb, x, z)) end
		end
	end
end
check(pontas > 0 and #soltas == 0, "canos com ponta solta: " .. table.concat(soltas, ", ") .. " de " .. pontas)

-- 4. balcão da recepção, no hotel e na entrada: o que está em cima cabe inteiro no tampo de mármore, que fica do lado do hóspede
for nome, D in pairs({ hotel = P, entrada = Planta.montar(require(SHARED.LobbyDados)) }) do
	local n = 0
	for _, pai in ipairs(D.itens) do
		if pai.chave == "balcao_recepcao" then
			for _, o in ipairs(D.itens) do
				if o.amb == pai.amb and o ~= pai and math.abs(o.y - (pai.y + pai.A)) < 0.6 and math.abs(o.x - pai.x) < pai.L / 2 and math.abs(o.z - pai.z) < pai.L / 2 and o.y > pai.y + 1 then
					local dx, dz = Planta.girar(o.x - pai.x, o.z - pai.z, -pai.rot)
					if math.abs(dx) < pai.L / 2 and math.abs(dz) < pai.F then
						n = n + 1
						local a = math.rad(o.rot - pai.rot)
						local ez = math.abs(math.sin(a)) * o.L / 2 + math.abs(math.cos(a)) * o.F / 2 -- metade da peça na largura do tampo (de -1,57 a -0,30; papel e cúpula podem passar 0,1)
						check(dz - ez > -1.69 and dz + ez < -0.2, string.format("%s: %s cabe no mármore do balcão (de %.2f a %.2f)", nome, o.chave, dz - ez, dz + ez))
					end
				end
			end
		end
	end
	check(n >= 3, nome .. ": coisas em cima do balcão " .. n)
end

-- 5. a cancela segura o corpo no gabinete do motor e deixa passar pelo braço quebrado
for _, o in ipairs(P.itens) do
	if o.chave == "cancela" then
		local n = 0
		for _, c in ipairs(P.caixas) do if c.amb == o.amb and math.abs(c.y - (o.y + 1.85)) < 0.01 and math.abs(c.sy - 3.7) < 0.01 then n = n + 1 end end
		check(n == 1, "gabinete da cancela é sólido (" .. n .. ")")
	end
end
check(Kit.tubos_curva_d and Kit.tubos_curva_e and Kit.painel_patamar and Kit.pilar_patamar and Kit.pendente, "peças que fecham as pontas estão no kit")
FIM()

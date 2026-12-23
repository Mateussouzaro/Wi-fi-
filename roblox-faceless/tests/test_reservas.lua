-- FACELESS-SISTEMAS: o lugar guardado para a etapa 2b. A planta futura (a de hoje + reservas) passa pela mesma conferência da atual, os dutos não
-- atravessam sala nenhuma, e nenhuma peça do hotel montado hoje invade o que está guardado.
dofile("tests/comum.lua")
dofile("tests/kit_falso.lua")
dofile("tests/conferir_planta.lua")
local D, Planta = require(SHARED.HotelDados), require(SHARED.Planta)
local R = D.RESERVAS

-- 1. nada disso existe hoje
local hoje = Planta.montar(D)
for _, a in ipairs(R.AMBIENTES) do check(hoje.porId[a.id] == nil, a.id .. " ainda não é montado") end
for _, v in ipairs(R.VAOS) do check(hoje.vaoPorId[v.id] == nil, "vão " .. v.id .. " ainda não é montado") end

-- 2. a planta futura, com as regras de sempre
local function copiar(t)
	local r = {}
	for k, v in pairs(t) do r[k] = v end
	return r
end
local F = copiar(D)
F.AMBIENTES, F.VAOS, F.ITENS, F.QUARTOS = {}, {}, {}, {}
for _, a in ipairs(D.AMBIENTES) do table.insert(F.AMBIENTES, a) end
for _, v in ipairs(D.VAOS) do
	v = copiar(v)
	for _, id in ipairs(R.ABRIR) do if v.id == id then v.fora = nil end end
	table.insert(F.VAOS, v)
end
for k, l in pairs(D.ITENS) do F.ITENS[k] = copiar(l) end
for i, q in ipairs(D.QUARTOS) do
	F.QUARTOS[i] = copiar(q)
	F.QUARTOS[i].itens = copiar(q.itens)
end
for _, m in ipairs(R.MOVER) do
	local lista = F.ITENS[m[1]]
	for _, q in ipairs(F.QUARTOS) do if q.id == m[1] then lista = q.itens end end
	local n = 0
	for i = #lista, 1, -1 do
		if lista[i][1] == m[2] then
			n = n + 1
			if m[3] then
				lista[i] = copiar(lista[i])
				for k, v in pairs(m[3]) do lista[i][k] = v end
			else
				table.remove(lista, i)
			end
		end
	end
	check(n == 1, m[1] .. " tem um " .. m[2] .. " só (" .. n .. ")")
end
for _, a in ipairs(R.AMBIENTES) do
	table.insert(F.AMBIENTES, a)
	local cx, cz = (a.x0 + a.x1) / 2, (a.z0 + a.z1) / 2
	F.ITENS[a.id] = { { "lampada_tubular", x = cx, z = cz, r = "N", teto = true }, { "armario_metal", x = cx, z = cz, r = "S", esconde = true } } -- só para a sala não estar vazia
end
for _, v in ipairs(R.VAOS) do table.insert(F.VAOS, v) end
for _, b in ipairs(R.DUTOS.BOCAS) do table.insert(F.VAOS, { id = b.id, eixo = b.eixo, pos = b.pos, c = b.c, y = b.y, tipo = "porta", semFolha = true, fora = true }) end -- a grade ocupa menos que uma porta
local P = Planta.montar(F)
CONFERIR(P, "saguao", true)
for _, a in ipairs(R.AMBIENTES) do check(P.porId[a.id] ~= nil, a.id .. " cabe na planta") end
local pedido = { restaurante = { 50, 40 }, cozinha = { 40, 30 }, lavanderia = { 35, 30 }, laboratorio = { 35, 35 } }
for id, m in pairs(pedido) do
	local a = P.porId[id]
	check(a.x1 - a.x0 == m[1] and a.z1 - a.z0 == m[2], id .. " tem a medida pedida")
end

-- 3. dutos: caixas ao longo do eixo, contra todas as salas (com as lajes de 2) da planta futura
local M = R.DUTOS.LADO / 2
local duto = {}
local function caixa(id, x0, x1, y0, y1, z0, z1) table.insert(duto, { id = id, x0 = x0, x1 = x1, y0 = y0, y1 = y1, z0 = z0, z1 = z1 }) end
local comp = {}
for _, t in ipairs(R.DUTOS.TRECHOS) do
	for i = 1, #t - 1 do
		local a, b = t[i], t[i + 1]
		local emX = a[1] ~= b[1]
		check(emX ~= (a[3] ~= b[3]), t.id .. ": trecho reto")
		local l = math.abs(emX and b[1] - a[1] or b[3] - a[3])
		comp[t.id] = (comp[t.id] or 0) + l
		if a[2] ~= b[2] then check(math.deg(math.atan(math.abs(b[2] - a[2]) / l)) < 32, t.id .. ": rampa que se sobe agachado") end
		local n = a[2] ~= b[2] and math.floor(l) or 1
		for k = 1, n do
			local function em(f) return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f end
			local xa, ya, za = em((k - 1) / n)
			local xb, yb, zb = em(k / n)
			local lx, lz = emX and 0 or M, emX and M or 0
			caixa(t.id, math.min(xa, xb) - lx, math.max(xa, xb) + lx, math.min(ya, yb), math.max(ya, yb) + 2 * M, math.min(za, zb) - lz, math.max(za, zb) + lz)
		end
		if i > 1 then caixa(t.id, a[1] - M, a[1] + M, a[2], a[2] + 2 * M, a[3] - M, a[3] + M) end -- canto
	end
end
local function bate(a, b, f) return a.x0 < b.x1 - f and b.x0 < a.x1 - f and a.y0 < b.y1 - f and b.y0 < a.y1 - f and a.z0 < b.z1 - f and b.z0 < a.z1 - f end
for _, a in ipairs(P.ambientes) do
	local v = { x0 = a.x0, x1 = a.x1, y0 = a.y - 2, y1 = a.y + a.alt + 2, z0 = a.z0, z1 = a.z1 }
	for _, d in ipairs(duto) do check(not bate(v, d, 0.01), d.id .. " não atravessa " .. a.id) end
end
for _, b in ipairs(R.DUTOS.BOCAS) do -- cada boca termina na parede da sala dela
	local ok = false
	for _, t in ipairs(R.DUTOS.TRECHOS) do
		for _, p in ipairs({ t[1], t[#t] }) do
			local x, z = b.pos, b.c
			if b.eixo == "z" then x, z = b.c, b.pos end
			if p[1] == x and p[2] == b.y and p[3] == z then ok = true end
		end
	end
	check(ok and P.porId[b.amb] ~= nil, b.id .. " chega a " .. b.amb)
end

-- 4. o hotel de hoje, montado: nenhuma peça nem colisão dentro do que está guardado (menos as duas portas que já existem)
Planta.montar(D)
local Hotel = require(MODS.Hotel)
local raiz = Instance.new("Folder")
raiz.Name = "Hotel"
raiz.Parent = workspace
Hotel.construir(raiz, { exterior = true })
local guardado = {}
for _, a in ipairs(R.AMBIENTES) do table.insert(guardado, { id = a.id, x0 = a.x0, x1 = a.x1, y0 = a.y - 2, y1 = a.y + a.alt + 2, z0 = a.z0, z1 = a.z1 }) end
for _, d in ipairs(duto) do table.insert(guardado, d) end
local n, invade = 0, {}
local function naPorta(cf) -- as duas portas que já existem ficam em cima da divisa
	for _, id in ipairs(R.ABRIR) do
		local v = hoje.vaoPorId[id]
		if math.abs(cf.X - v.pos) < 0.5 and math.abs(cf.Z - v.c) < 3 and cf.Y > v.y and cf.Y < v.y + 9 then return true end
	end
	return false
end
for _, p in ipairs(raiz:GetDescendants()) do
	if p:IsA("BasePart") then
		n = n + 1
		local cf, s = p.CFrame, p.Size
		local r, u, b = cf.RightVector, cf.UpVector, cf.LookVector
		local hx = (math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(b.X) * s.Z) / 2
		local hy = (math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(b.Y) * s.Z) / 2
		local hz = (math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(b.Z) * s.Z) / 2
		local c = { x0 = cf.X - hx, x1 = cf.X + hx, y0 = cf.Y - hy, y1 = cf.Y + hy, z0 = cf.Z - hz, z1 = cf.Z + hz }
		for _, g in ipairs(guardado) do
			if bate(c, g, 0.3) and not naPorta(cf) then
				local dono, q = p.Name, p.Parent
				while q and q ~= raiz do dono, q = q.Name .. "." .. dono, q.Parent end
				invade[g.id .. " < " .. dono] = string.format("x %.1f..%.1f y %.1f..%.1f z %.1f..%.1f", c.x0, c.x1, c.y0, c.y1, c.z0, c.z1)
			end
		end
	end
end
check(n > 2000, "hotel montado para medir (" .. n .. " peças)")
for k, m in pairs(invade) do check(false, k .. " " .. m) end
for id, l in pairs(comp) do print("duto", id, l) end
FIM()

-- O hotel como o aparelho o desenha, com o servidor e o cliente de verdade, para tools/olhar.py (Story: FACELESS-SISTEMAS). Uma coisa por linha:
--   T forma chave nome grupo vao vaza tam matriz [matriz com a porta aberta]   parte visível; grupo = "sala" ou "a|b" de Mundo ("-" = nunca some)
--   A id x0 z0 x1 z1 y alt = ambiente  |  W id tipo porta eixo c pos y a b estrago vazado meia_largura base topo = vão
--   C x y z sala jeito                                                         onde a câmera pode estar e o ambiente que o cliente acha que é
--   E estado a,b,c                                                             portas abertas neste estado: fechadas | abertas | <vão> | sorteio<n>
--   V sala estado a,b,c                                                        o que Mundo.ve mostra nesse estado
dofile("tests/dupla.lua")
local Modelos, Art = require(MODS.Modelos), require(SHARED.Articulacoes)
local reg, criar = {}, Modelos.criar
Modelos.criar = function(chave, cf, pai, o)
	local m = criar(chave, cf, pai, o)
	if m and Modelos.molde(chave, o and o.e, o and o.revest) then
		local e = o and o.e and Modelos.molde(chave .. "_" .. o.e) and ("_" .. o.e) or ""
		reg[m] = { chave = chave, molde = chave .. e, esc = o and o.esc or 1 }
	end
	return m
end
local LOBBY = rawget(_G, "DUMP_LOBBY") and require(SHARED.LobbyDados) or nil -- tests/dump_lobby.lua: o hall dos elevadores em vez do hotel
DUPLA.subir(LOBBY and { modo = "LOBBY", dados = LOBBY, z = 30 } or {})
JOGAR(LOBBY and 3 or 13)
local Planta, Dutos = require(SHARED.Planta), require(SHARED.Dutos)
local Mundo = CLI("Mundo")
local PL = Planta.montar(LOBBY)
local hotel = workspace.Hotel
local CAM = rawget(workspace, "_p").CurrentCamera
local function camera(p) rawget(CAM, "_p").CFrame = CFrame.new(p) end

-- partes -------------------------------------------------------------------------------------------------------------------------------------
local grupo = {}
for k, g in pairs(Mundo._grupos) do for o in pairs(g.objs) do grupo[o] = k end end
local function matriz(c)
	local r, u, f, p = c.RightVector, c.UpVector, c.LookVector, c.Position
	return string.format("%.4f %.4f %.4f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f", p.X, p.Y, p.Z, r.X, r.Y, r.Z, u.X, u.Y, u.Z, -f.X, -f.Y, -f.Z)
end
local function vaoDe(p)
	local m = p.Parent
	while m and m ~= hotel do
		if m.Parent == hotel.Portas then return m.Name:match("^Porta_(.+)$"), m end
		m = m.Parent
	end
end
for _, p in ipairs(hotel:GetDescendants()) do
	if p:IsA("BasePart") and p.Transparency < 1 then
		local r, m = reg[p.Parent], p.Parent
		local vao, porta = vaoDe(p)
		local aberta = ""
		local def = porta and (Art.DEFS[porta:GetAttribute("Peca") or ""] or {})[Art.grupo(p.Name)]
		if def and porta:GetAttribute("Folha") ~= nil or def and porta:GetAttribute("Grade") ~= nil then
			local pivo = porta:GetAttribute("Pivo")
			aberta = matriz(pivo * Art.cf(def, 1) * pivo:ToObjectSpace(p.CFrame))
		else
			vao = nil
		end
		local forma = p.ClassName == "WedgePart" and "Wedge" or p.ClassName == "MeshPart" and "Malha" or (p.Shape and tostring(p.Shape):match("[^.]+$")) or "Block"
		print("T", forma, r and r.molde or "-", p.Name, grupo[p] or "-", vao or "-", p.Transparency > 0.05 and 1 or 0, string.format("%.4f %.4f %.4f", p.Size.X, p.Size.Y, p.Size.Z), matriz(p.CFrame), aberta)
	end
end

for _, a in ipairs(PL.ambientes) do print("A", a.id, a.x0, a.z0, a.x1, a.z1, a.y, a.alt) end
for _, v in ipairs(PL.vaos) do
	local a, b = Planta.salasDoVao(v)
	print("W", v.id, v.tipo, v.porta or (v.secreta and "secreta") or v.moldura and "moldura" or v.passa and "passa" or v.portao and "portao" or "-", v.eixo, v.c, v.pos, v.y, a and a.id or "-", b and b.id or "-", v.semFolha and "semFolha" or v.e or "-", Planta.vazado(v) and 1 or 0, table.unpack(v.passa or v.tipo == "vazio" and { v.larg / 2, 0, 26 } or Planta.VAO[v.tipo]))
end

if LOBBY then -- a câmera do lobby anda solta pela sala, atrás do personagem: uma malha em várias alturas; ali nada se esconde
	for _, a in ipairs(PL.ambientes) do
		for x = a.x0 + 1.25, a.x1 - 1, 3.75 do for z = a.z0 + 1.25, a.z1 - 1, 3.75 do for _, y in ipairs({ 2.5, 5, 9, 14, 20 }) do
			if y < a.alt - 1 and Planta.livre(x, a.y, z, 1, 5) then print("C", string.format("%.3f %.3f %.3f", x, a.y + y, z), a.id, "solta") end
		end end end
	end
	local nomes = {}
	for _, a in ipairs(PL.ambientes) do table.insert(nomes, a.id) end
	for _, s in ipairs(nomes) do for _, e in ipairs({ "fechadas", "abertas" }) do print("V", s, e, table.concat(nomes, ",")) end end
	print("FIMDUMP", 0, #nomes)
	return
end

-- onde a câmera pode estar -------------------------------------------------------------------------------------------------------------------
-- só onde se chega andando a partir da entrada, com as passagens secretas abertas (debaixo de um lance de escada ninguém entra)
dofile("tests/grade.lua")
local secretas = {}
for _, v in ipairs(PL.vaos) do if v.secreta then secretas[v.id] = true end end
local g = GRADE.nova(PL, nil, secretas)
local chega = {}
for _, de in ipairs({ { 0, 0, 40 }, { 45, -14, 20 } }) do for n in pairs((g.alcance(de[1], de[2], de[3]))) do -- saguão e estacionamento (de elevador)
	local k = math.floor(n.x) .. "," .. math.floor(n.z)
	chega[k] = chega[k] or {}
	table.insert(chega[k], n.y)
end end
local function chegavel(x, y, z)
	for ix = -1, 1 do for iz = -1, 1 do for _, h in ipairs(chega[(math.floor(x) + ix) .. "," .. (math.floor(z) + iz)] or {}) do if math.abs(h - y) < 1.6 then return true end end end end
	return false
end
local function olho(x, y, z, jeito, pes)
	if pes and not chegavel(x, pes, z) then return end
	local s = Mundo.salaEm(Vector3.new(x, y, z))
	print("C", string.format("%.3f %.3f %.3f", x, y, z), s or "-", jeito)
end
local PASSO = 2.5
--- altura do degrau ou da rampa neste ponto, ou nil
local function degrau(r, x, z)
	if x < r.x0 or x > r.x1 or z < r.z0 or z > r.z1 then return nil end
	local k = r.sobe == "L" and (x - r.x0) / (r.x1 - r.x0) or r.sobe == "O" and (r.x1 - x) / (r.x1 - r.x0) or r.sobe == "S" and (z - r.z0) / (r.z1 - r.z0) or (r.z1 - z) / (r.z1 - r.z0)
	return r.y0 + (r.y1 - r.y0) * k
end
for _, a in ipairs(PL.ambientes) do
	for x = a.x0 + 1.25, a.x1 - 1, PASSO do for z = a.z0 + 1.25, a.z1 - 1, PASSO do
		local pisos = a.id == "saguao" and { 0, 14 } or { a.y }
		for _, r in ipairs(PL.rampas) do
			local h = r.amb == a.id and degrau(r, x, z)
			if h then
				for i = #pisos, 1, -1 do if pisos[i] >= r.y0 - 0.5 and pisos[i] < h then table.remove(pisos, i) end end -- dentro da escada
				table.insert(pisos, h)
			end
		end
		for _, y in ipairs(pisos) do
			if Planta.sala(x, y + 1, z) == a then
				if Planta.livre(x, y, z, 1, 5) then olho(x, y + 4.6, z, "pe", y) end
				if Planta.livre(x, y, z, 1, 3) then olho(x, y + 2.8, z, "agachado", y) end
			end
		end
	end end
end
for _, v in ipairs(PL.vaos) do -- em cima do batente e um passo para cada lado, encostado de um lado ou do outro
	if v.tipo ~= "janela" and v.tipo ~= "duto" and not v.passa then
		local meia = math.max(0, Planta.VAO[v.tipo] and Planta.VAO[v.tipo][1] - 1 or 0)
		for _, d in ipairs({ -1.6, -0.8, -0.2, 0.2, 0.8, 1.6 }) do for _, l in ipairs(meia > 0 and { -meia, 0, meia } or { 0 }) do
			local x, z = v.c + l, v.pos + d
			if v.eixo == "x" then x, z = v.pos + d, v.c + l end
			if Planta.livre(x, v.y, z, 0.6, 5) then olho(x, v.y + 4.6, z, "vao", v.y) end
		end end
	end
end
for _, o in ipairs(PL.itens) do
	if o.esconde then
		local e = Planta.esconderijo(o)
		if e then olho(e.ox, e.oy, e.oz, "escondido") end
	end
end
for _, r in ipairs(PL.dutos.ramos) do
	for s = 0.6, r.L, 1.5 do
		local x, y, z = Dutos.ponto(r, s)
		olho(x, y + 1.7, z, "duto")
	end
end

-- o que o cliente mostra ---------------------------------------------------------------------------------------------------------------------
local portas = {}
for _, m in ipairs(hotel.Portas:GetChildren()) do
	local id = m.Name:match("^Porta_(.+)$")
	local e = id and ctx.Portas.porId[id]
	if e and not e.fixa and m:GetAttribute("Folha") ~= nil then table.insert(portas, { id, m }) end -- as trancadas para sempre (102, 105, saída) não abrem
end
table.sort(portas, function(a, b) return a[1] < b[1] end)
local nomes = {}
for _, a in ipairs(PL.ambientes) do table.insert(nomes, a.id) end
for _, r in ipairs(PL.dutos.ramos) do table.insert(nomes, r.id) end
local centro = {}
for _, a in ipairs(PL.ambientes) do centro[a.id] = Vector3.new((a.x0 + a.x1) / 2, a.y + 4, (a.z0 + a.z1) / 2) end
for _, r in ipairs(PL.dutos.ramos) do local x, y, z = Dutos.ponto(r, r.L / 2) centro[r.id] = Vector3.new(x, y + 1.7, z) end
local function mostra(estado, aberta)
	local l = {}
	for _, p in ipairs(portas) do
		local sim = aberta(p[1])
		p[2]:SetAttribute("Folha", sim and 1 or 0)
		if sim then table.insert(l, p[1]) end
	end
	print("E", estado, table.concat(l, ","))
	for _, s in ipairs(nomes) do
		RELOGIO = RELOGIO + 1
		camera(centro[s])
		Mundo.passo(0)
		if Mundo.sala == s then
			local l = {}
			for _, o in ipairs(nomes) do if Mundo.ve(o) then table.insert(l, o) end end
			print("V", s, estado, table.concat(l, ","))
		else print("ERRO", "o centro de " .. s .. " fica em " .. tostring(Mundo.sala)) end
	end
end
mostra("fechadas", function() return false end)
mostra("abertas", function() return true end)
for _, p in ipairs(portas) do mostra(p[1], function(id) return id == p[1] end) end
local sorte = RNG(28)
for i = 1, 8 do mostra("sorteio" .. i, function() return sorte() < 0.5 end) end
print("FIMDUMP", #portas, #nomes)

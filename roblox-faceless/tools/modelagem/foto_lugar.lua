-- Despeja o hotel como o servidor monta (peças do kit, blocos, marcas, luzes, ambientes), uma coisa por linha, para foto_lugar.py.
--   node tests/run_t.js tools/modelagem/foto_lugar.lua > saida.txt        (na pasta do jogo, depois de tests/converter.sh)
--   o lobby: node tests/run_t.js tools/modelagem/foto_lobby.lua > saida.txt
-- Story: FACELESS-KIT
dofile("tests/comum.lua")
dofile("tests/kit_falso.lua")
local Planta, Modelos = require(SHARED.Planta), require(MODS.Modelos)
local reg, criar = {}, Modelos.criar
Modelos.criar = function(chave, cf, pai, o)
	local m = criar(chave, cf, pai, o)
	if m and Modelos.molde(chave, o and o.e, o and o.revest) then reg[m] = { chave = chave, o = o or {} } end
	return m
end
local P = Planta.montar(LOBBY and require(SHARED.LobbyDados))
local H = require(MODS.Hotel).construir(workspace, LOBBY and { planta = P, decalques = require(SHARED.Config).LOBBY.DECALQUES } or { exterior = true })
if not LOBBY then
	local I = require(MODS.Itens).criar(H, function() end)
	I.chave(1)
	local q = {}
	for quarto in pairs(P.dados.FUSIVEIS) do table.insert(q, quarto) end
	table.sort(q)
	for i = 1, math.min(3, #q) do I.fusivel(i, { quarto = q[i], ponto = 1 }) end
	local n = 0
	I.baterias(4, function() n = (n + 0.37) % 1 return n end)
end

local function matriz(c)
	local r, u, f, p = c.RightVector, c.UpVector, c.LookVector, c.Position
	return string.format("%.4f %.4f %.4f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f", p.X, p.Y, p.Z, r.X, r.Y, r.Z, u.X, u.Y, u.Z, -f.X, -f.Y, -f.Z)
end
local function hex(c) return string.format("%02X%02X%02X", math.floor(c.R * 255 + .5), math.floor(c.G * 255 + .5), math.floor(c.B * 255 + .5)) end
local function salaDe(o)
	while o and o ~= workspace do
		if P.porId[o.Name] then return o.Name end
		o = o.Parent
	end
	return "-"
end
local Art, Dados = require(SHARED.Articulacoes), require(SHARED.LuzDados)
local function ponto(lista, i, q)
	local x, y, z = Planta.ponto(q)
	print("I", lista, i, x, y, z)
end
for i, q in ipairs(P.dados.CHAVE or {}) do ponto("CHAVE", i, q) end
for i, q in ipairs(P.dados.BATERIAS or {}) do ponto("BATERIAS", i, q) end
for quarto, l in pairs(P.dados.FUSIVEIS or {}) do for i, q in ipairs(l) do ponto("FUSIVEIS." .. quarto, i, q) end end
for _, a in ipairs(P.ambientes) do print("A", a.id, a.x0, a.z0, a.x1, a.z1, a.y, a.alt) end
for m, r in pairs(reg) do
	if m:IsDescendantOf(workspace) then
		local o, tem = r.o, {}
		for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") then tem[Art.grupo(p.Name)] = true end end
		local falta, tinta = {}, {}
		for _, p in ipairs(Modelos.molde(r.chave, o.e, o.revest):GetChildren()) do local g = p:IsA("BasePart") and Art.grupo(p.Name) if g and g ~= "" and not tem[g] and not falta[g] then falta[g] = true table.insert(falta, g) end end
		for mat, c in pairs(o.tingir or {}) do table.insert(tinta, mat .. "=" .. hex(c)) end
		local circ, falha, vidro = "-", "-", "-"
		for _, p in ipairs(m:GetChildren()) do
			if p:IsA("BasePart") and p:GetAttribute("Circuito") then circ, falha = p:GetAttribute("Circuito"), p:GetAttribute("Falha") and "falha" or "-" end
		end
		local ld = Dados[r.chave]
		if ld then vidro = hex(ld.vidro or ld.cor) end
		print("K", r.chave .. (o.e and Modelos.molde(r.chave .. "_" .. o.e) and ("_" .. o.e) or ""), o.revest or "-", o.esc or 1, matriz(m:GetPivot()), #falta > 0 and table.concat(falta, ",") or "-", #tinta > 0 and table.concat(tinta, ",") or "-", salaDe(m), m.Name, circ, falha, vidro)
	end
end
for _, p in ipairs(H.pasta:GetDescendants()) do
	if p:IsA("BasePart") then
		local d = p:FindFirstChildOfClass("Decal")
		if d and p.Name:sub(1, 6) == "Marca_" then
			print("D", p.Name:sub(7), p.Size.X, p.Size.Y, matriz(p.CFrame), p:GetAttribute("Nivel"), d.Transparency or 0)
		elseif p.Transparency < 1 and not reg[p.Parent] then
			print("P", p.ClassName == "WedgePart" and "Wedge" or (p.Shape and tostring(p.Shape):match("[^.]+$")) or "Block", string.format("%.4f %.4f %.4f", p.Size.X, p.Size.Y, p.Size.Z), matriz(p.CFrame), p.MaterialVariant or "", tostring(p.Material):match("[^.]+$"), hex(p.Color), p.Transparency, p.Name, salaDe(p))
		end
	elseif p:IsA("Light") then
		local base = p.Parent
		local cf = base:IsA("Attachment") and base.WorldCFrame or base.CFrame
		local parte = base:IsA("Attachment") and base.Parent or base
		local dir = p.ClassName == "PointLight" and Vector3.new() or (p.Face == Enum.NormalId.Bottom and -cf.UpVector or cf.LookVector)
		print("L", p.ClassName, string.format("%.3f %.3f %.3f", cf.Position.X, cf.Position.Y, cf.Position.Z), string.format("%.4f %.4f %.4f", dir.X, dir.Y, dir.Z), hex(p.Color), p.Brightness, p.Range, p.ClassName == "PointLight" and 0 or p.Angle, tostring(parte:GetAttribute("Circuito")), tostring(parte:GetAttribute("Sala")), parte:GetAttribute("Falha") and "falha" or "-", tostring(parte:GetAttribute("Peca")))
	end
end

-- Toda parte visível do hotel montado com o kit enviado, uma por linha, para tools/medir_orcamento.py:
--   P sala chave parte cx cy cz hx hy hz forma   |  B cx cy cz hx hy hz (parede, laje)  |  O sala x y z (ponto livre em pé)
dofile("tests/comum.lua")
dofile("tests/kit_falso.lua")
local Planta, Dutos = require(SHARED.Planta), require(SHARED.Dutos)
local P = Planta.montar()
local H = require(MODS.Hotel).construir(workspace, { exterior = true, semMarcas = true })
local function dono(p)
	local m, chave = p.Parent, "-"
	while m and m ~= H.pasta do
		if chave == "-" and m:IsA("Model") and m:GetAttribute("Peca") then chave = m:GetAttribute("Peca") .. (m:GetAttribute("Estrago") and ("_" .. m:GetAttribute("Estrago")) or "") end
		if P.porId[m.Name] or P.dutos.porId[m.Name] then return m.Name, chave end
		m = m.Parent
	end
	return "-", chave
end
for _, p in ipairs(H.pasta:GetDescendants()) do
	if p:IsA("BasePart") and p.Transparency < 1 then
		local sala, chave = dono(p)
		local c, h = p.CFrame, p.Size / 2
		local r, u, f, q = c.RightVector, c.UpVector, c.LookVector, c.Position
		print(string.format("P\t%s\t%s\t%s\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%s", sala, chave, p.Name, q.X, q.Y, q.Z, math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(f.X) * h.Z,
			math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(f.Y) * h.Z, math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(f.Z) * h.Z, p.ClassName))
	end
end
for _, c in ipairs(P.caixas) do
	if c.tipo ~= "movel" and c.tipo ~= "guarda" and c.tipo ~= "duto_boca" then
		local vira = math.abs((c.rot or 0) % 180 - 90) < 1
		print(string.format("B\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f", c.x, c.y, c.z, (vira and c.sz or c.sx) / 2, c.sy / 2, (vira and c.sx or c.sz) / 2))
	end
end
for _, a in ipairs(P.ambientes) do
	for x = a.x0 + 2.5, a.x1 - 2, 5 do for z = a.z0 + 2.5, a.z1 - 2, 5 do
		if Planta.livre(x, a.y, z, 1.4, 5) then print(string.format("O\t%s\t%.1f\t%.1f\t%.1f", a.id, x, a.y, z)) end
		if a.id == "saguao" and Planta.livre(x, 14, z, 1.4, 5) and Planta.sala(x, 14.5, z) == a then print(string.format("O\t%s\t%.1f\t%.1f\t%.1f", a.id, x, 14, z)) end
	end end
end
for _, r in ipairs(P.dutos.ramos) do -- de rastro os olhos ficam a 1,7 da chapa (a ferramenta soma 4,6)
	for s = 0.5, r.L, 2.5 do
		local x, y, z = Dutos.ponto(r, s)
		print(string.format("O\t%s\t%.1f\t%.1f\t%.1f", r.id, x, y + 1.7 - 4.6, z))
	end
end

-- G1a (ROUBE-V2-G1a): corredor de 10 biomas. bash tests/run_all.sh test_corredor
-- Confere: 10 faixas com bioma, chão e placa de tier; 50 pontos (6/5/4) dentro das faixas e livres de enfeite;
-- 3 poleiros (faixas 3, 6, 9) com linha de visão para todos os pontos das faixas que cobrem; seções isoladas.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Corr = require(MODS.Corredor)
local C = Config.CORREDOR

local h = Corr.build(workspace, CFrame.new())
check(#h.erros == 0, "corredor sem erros (" .. tostring(h.erros[1]) .. ")")
check(h.model.Parent == workspace and h.model.Name == "Corredor", "model parentado")

-- faixas: bioma, chão com material e cor distintos, placa de tier na cor da raridade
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
	local en = fx.model:FindFirstChild("Enfeites")
	local placas, props = 0, 0
	for _, d in ipairs(en and en:GetDescendants() or {}) do
		if d.Name == "Placa" and d:IsA("BasePart") then
			placas = placas + 1
			local r = d:GetAttribute("Raridade")
			check(d.Color == Config.RARIDADES[r].cor and r == Corr.raridadeDaFaixa(f), tag .. "placa na cor da raridade")
			check(d:FindFirstChildWhichIsA("SurfaceGui") ~= nil, tag .. "placa com texto")
		elseif d:IsA("BasePart") then props = props + 1 end
	end
	check(placas == 2, tag .. "2 placas de tier")
	check(props >= 12, tag .. "enfeites temáticos (" .. props .. ")")
end
check(Corr.raridadeDaFaixa(1) == 1 and Corr.raridadeDaFaixa(6) == 4 and Corr.raridadeDaFaixa(10) == 7, "raridade da placa")

-- pontos: 50 (6/5/4), dentro do corredor e da faixa, com Part e Attachment
local n, porFaixa = 0, {}
for id, pt in pairs(h.pontos) do
	n = n + 1
	porFaixa[pt.faixa] = (porFaixa[pt.faixa] or 0) + 1
	check(pt.part and pt.part.Name == "Ponto" .. id and pt.part:GetAttribute("PontoId") == id and pt.part:FindFirstChild("Carro"), "ponto " .. id .. ": part")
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
-- nenhum enfeite em cima de um ponto (o carro e o dono cabem)
for id, pt in pairs(h.pontos) do
	for _, s in ipairs(solidas) do
		if s.Name ~= "Chao" and s.Name ~= "Divisa" and s.Name ~= "LinhaArremesso" and s.Name ~= "Xadrez" and s.Position.Y > 0.3 then
			local a, b = pt.cf.Position + Vector3.new(0, 1, 0), pt.cf.Position + Vector3.new(0, 4, 0)
			if cruza(s, a, b) then check(false, "ponto " .. id .. " livre (bate em " .. s.Name .. ")") end
		end
	end
end

-- poleiros: 3, nas faixas 3/6/9, com Part + Attachment, e linha de visão para os pontos das faixas [de, ate]
check(#h.telhados == 3, "3 poleiros")
for k, t in ipairs(h.telhados) do
	local tag = "poleiro " .. k .. ": "
	check(t.faixa == ({ 3, 6, 9 })[k] and t.de and t.ate, tag .. "faixa " .. t.faixa)
	check(t.part and t.part.Name == "Poleiro" .. k and t.attachment and t.attachment.Name == "Poleiro", tag .. "part e attachment")
	check(t.olho and t.olho.Y > 25 and math.abs(t.olho.X) > C.LARGURA / 2, tag .. "olho no alto, fora do corredor")
	check(math.abs(t.part.Position.Y + t.part.Size.Y / 2 - t.pos.Y) < 0.01, tag .. "pos no topo da sacada")
	local vistos, total = 0, 0
	for _, pt in pairs(h.pontos) do
		if pt.faixa >= t.de and pt.faixa <= t.ate then
			total = total + 1
			local alvo = pt.cf.Position + Vector3.new(0, 3, 0)
			local bloq
			for _, s in ipairs(solidas) do
				if s ~= t.part and cruza(s, t.olho, alvo) then bloq = s break end
			end
			if bloq then check(false, tag .. "visão do ponto " .. pt.id .. " bloqueada por " .. (bloq.Parent and bloq.Parent.Name or "") .. "/" .. bloq.Name) else vistos = vistos + 1 end
		end
	end
	check(total >= 12 and vistos == total, tag .. "vê " .. vistos .. "/" .. total .. " pontos")
end
check(h.linha.part and h.linha.part.Name == "LinhaArremesso" and h.linha.cf.Position.Z == 0, "linha de arremesso")

-- seções isoladas: decor e prédios falhando não derrubam o chão nem os pontos
local h2 = Corr.build(workspace, CFrame.new(500, 0, 0), { falhar = { decor = true, predios = true } })
check(#h2.erros == 20, "erros das 20 seções que falharam (" .. #h2.erros .. ")")
check(h2.faixas[10].model:FindFirstChild("Chao") and h2.pontos[50].part, "chão e pontos de pé")
local h3 = Corr.build(workspace, CFrame.new(-500, 0, 0), { falhar = { faixa = true } })
check(#h3.erros >= 10 and h3.model.Parent == workspace and h3.pontos[1].cf, "faixas falhando: handle continua com os CFrames")
FIM()

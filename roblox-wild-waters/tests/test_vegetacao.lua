-- WILD-AMBIENTE: vegetação em malha (pacotes falsos com o catálogo real): orçamento para celular, colisão por tipo,
-- distribuição em aglomerados (mais densa na margem), variação de escala/giro/tinta, reserva de Parts se um pacote falha.
dofile("tests/comum.lua")
dofile("tests/veg_falso.lua")
local Veg = require(MODS.Vegetacao)
local Ids = require(SHARED.Ids)
local Terreno = require(SHARED.Terreno)
local AJ = Veg.AJUSTES
Ids.imagens = Ids.imagens or {}
Ids.imagens.veg_abeto_b, Ids.imagens.veg_betula_b, Ids.imagens.veg_amieiro_b = 901, 902, 903

-- catálogo
local n, arv = 0, 0
for nome, info in pairs(CATALOGO) do
	n = n + 1
	if info.tipo == "arvore" then
		arv = arv + 1
		check(info.tris <= 3000, nome .. " <= 3000 tris (" .. info.tris .. ")")
		check(info.raioTronco > 0 and info.alturaTronco > 0, nome .. " com colisor de tronco")
	end
end
check(n >= 23 and arv >= 8, "catálogo com 8 árvores e 23 malhas (" .. n .. ")")
for esp, lista in pairs(AJ.VARIANTES) do
	for _, nome in ipairs(lista) do check(CATALOGO[nome] ~= nil, "variante " .. esp .. "/" .. nome .. " no catálogo") end
end

-- mapa inteiro com as malhas
VEG_FALSO(Veg)
local pasta = Instance.new("Folder")
pasta.Parent = workspace
local r = Veg.construir(pasta)
for p, o in pairs(r.origem) do check(o == "malha", "pacote " .. p .. " carregado (" .. o .. ")") end
check(r.reserva == 0, "sem reserva quando os pacotes carregam (" .. r.reserva .. ")")
check(r.instancias <= AJ.MAX_INSTANCIAS, "instâncias no orçamento (" .. r.instancias .. " <= " .. AJ.MAX_INSTANCIAS .. ")")
check(r.tris <= AJ.MAX_TRIS, "triângulos no orçamento (" .. r.tris .. " <= " .. AJ.MAX_TRIS .. ")")
check(r.arvores + r.pinheiros >= AJ.ARVORES * 0.85, "árvores (" .. (r.arvores + r.pinheiros) .. ")")
check(r.especies.abeto > 10 and r.especies.betula > 5 and r.especies.amieiro > 5, "três espécies")
check(r.pedras >= AJ.PEDRAS * 0.8 and r.juncos >= AJ.JUNCOS * 0.8 and r.grama >= AJ.GRAMA * 0.8 and r.ninfeias > 5 and r.samambaias > 20,
	"pedras/juncos/grama/ninféias/samambaias")
check(r.falesias >= 1 and r.troncos >= 1, "falésias e troncos caídos")
local V = pasta.Vegetacao
local SOLTO = { grama = true, junco = true, samambaia = true, ninfeia = true }
local okSolto, okHull, okBase, tinta, escalas, giros = true, true, true, 0, {}, {}
local meshArv, perto, longe = 0, 0, 0
for _, d in ipairs(V:GetDescendants()) do
	if d:IsA("MeshPart") then
		local info = CATALOGO[d.Name]
		local s = d.Size.Y / info.tamanho.Y
		if SOLTO[info.tipo] and (d.CanCollide or d.CanQuery or d.CanTouch) then okSolto = false end
		if info.tipo == "arvore" then
			meshArv = meshArv + 1
			if d.CanCollide then okSolto = false end
			if d.TextureID ~= "rbxassetid://11" then tinta = tinta + 1 end
			local h = Terreno.coluna(d.Position.X - info.centro.X * s, d.Position.Z - info.centro.Z * s)
			if math.abs(d.Position.Y - info.centro.Y * s - h) > 2.5 then okBase = false end
			if Veg.distMargem(d.Position.X, d.Position.Z) < AJ.MARGEM_DENSA then perto = perto + 1 else longe = longe + 1 end
		end
		if d:GetAttribute("Hull") ~= ((info.tipo == "pedra" or info.tipo == "falesia" or info.tipo == "tronco")) then okHull = false end
		escalas[string.format("%.2f", s)] = true
		giros[string.format("%.1f", math.atan2(d.CFrame.LookVector.X, d.CFrame.LookVector.Z))] = true
	end
end
local function conta(t) local k = 0 for _ in pairs(t) do k = k + 1 end return k end
check(okSolto, "grama/juncos/samambaias/ninféias e copas sem colisão nem consulta")
check(okHull, "fidelidade Hull só em pedras, falésias e troncos (Box no resto)")
check(okBase, "árvores apoiadas no chão")
check(#V.Colisores:GetChildren() == meshArv, "um colisor de tronco por árvore (" .. meshArv .. ")")
local c1 = V.Colisores:GetChildren()[1]
check(c1 and c1.Transparency == 1 and c1.CanCollide and not c1.CanTouch, "colisor invisível e sólido")
check(tinta > meshArv * 0.2 and tinta < meshArv * 0.5, "tinta alternativa em parte das árvores (" .. tinta .. "/" .. meshArv .. ")")
check(conta(escalas) > 40 and conta(giros) > 40, "escalas e giros variados (" .. conta(escalas) .. ", " .. conta(giros) .. ")")
-- densidade: árvores por célula de terra firme perto da margem vs. longe
local cp, cl = 0, 0
for x = -400, 400, 16 do
	for z = -320, 320, 16 do
		if Veg.lugarSeco(x, z) then
			if Veg.distMargem(x, z) < AJ.MARGEM_DENSA then cp = cp + 1 else cl = cl + 1 end
		end
	end
end
check(cp > 0 and cl > 0 and perto / cp > 1.3 * (longe / cl), string.format("mais densa na margem (%.3f vs %.3f por célula)", perto / math.max(cp, 1), longe / math.max(cl, 1)))
-- não é grade: distância ao vizinho mais próximo varia
local P = {}
for _, c in ipairs(V.Colisores:GetChildren()) do table.insert(P, c.Position) end
local ds = {}
for i, a in ipairs(P) do
	local best = 1e9
	for j, b in ipairs(P) do if i ~= j then best = math.min(best, (a - b).Magnitude) end end
	ds[string.format("%.0f", best)] = true
end
check(conta(ds) > 12, "vizinhos a distâncias variadas (sem grade): " .. conta(ds))

-- determinístico
local p2 = Instance.new("Folder")
local r2 = Veg.construir(p2)
check(r2.instancias == r.instancias and r2.tris == r.tris, "mesma semente, mesmo mapa")

-- reserva: pacote de árvores falha, outro sem uma malha
VEG_FALSO(Veg, { veg_arvores = true }, { Pedra3 = true })
local p3 = Instance.new("Folder")
local r3 = Veg.construir(p3, { -200, 200, -200, 200 })
check(tostring(r3.origem.veg_arvores):find("^erro") ~= nil, "falha registrada (" .. tostring(r3.origem.veg_arvores) .. ")")
check(r3.origem.veg_rochas == "faltam 1", "malha faltando registrada (" .. tostring(r3.origem.veg_rochas) .. ")")
local res = p3.Vegetacao.Reserva
local mods = 0
for _, m in ipairs(res:GetChildren()) do if m.Name == "Pinheiro" or m.Name == "Arvore" then mods = mods + 1 end end
check(mods == r3.arvores + r3.pinheiros and mods > 0, "árvores de Parts na reserva (" .. mods .. ")")
check(#p3.Vegetacao.Arvores:GetChildren() == 0 and #p3.Vegetacao.Rochas:GetChildren() > 0, "rochas em malha mesmo com a reserva das árvores")
-- sem nenhum id: tudo na reserva, ainda com partes (WILD-FATIA)
Veg.idDe = function() return 0 end
local p4 = Instance.new("Folder")
local r4 = Veg.construir(p4, { -200, 200, -200, 200 })
check(r4.origem.veg_margem == "sem_id" and r4.malhas == 0 and r4.partes > 0, "sem ids: só Parts (" .. r4.partes .. ")")
FIM()

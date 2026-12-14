-- WILD-PEIXES: catálogo das espécies com malha própria (id, faixas reais, regiões, raridade; nenhum substituto
-- temporário), Míticos presos à região, Peixe Aurora só à noite/na chuva, comprimento pelas faixas, nado por espécie,
-- moldes no ReplicatedStorage (brilho dos emissivos, transparência da Espectral, frente -Z), anúncio Lendário+ e
-- VFX Mítico+, captura forçada de CADA espécie pelo servidor (peso na faixa), texto do anúncio, escala da vitrine.
dofile("tests/comum.lua")
STORE = DATASTORE_MEMORIA()
MOCK_DATASTORE = function() return STORE end
local Config = require(SHARED.Config)
local Pesca = require(SHARED.Pesca)
local Ids = require(SHARED.Ids)
local PeixesDados = require(SHARED.PeixesDados)
local NadoPeixe = require(SHARED.NadoPeixe)

-- 1. catálogo
local ESPERADAS = { "carpa", "bagre", "truta", "black_bass", "salmao", "lucio", "esturjao", "koi_dourada",
	"truta_espectral", "lucio_musgoso", "esturjao_ancestral", "peixe_aurora" }
check(#Config.ESPECIES == #ESPERADAS, "12 espécies")
local usados = {}
for _, id in ipairs(ESPERADAS) do
	local e = Pesca.especie(id)
	check(e ~= nil, id .. ": existe")
	if e then
		local d = PeixesDados[e.visual.modelo]
		usados[e.visual.modelo] = true
		check((Ids.modelos[e.visual.modelo] or 0) > 0 and d ~= nil, id .. ": malha própria com id (" .. e.visual.modelo .. ")")
		check(e.visual.temporario == nil and e.visual.cor == nil, id .. ": sem substituto temporário (carpa tingida)")
		check(#e.peso == 2 and e.peso[1] > 0 and e.peso[1] < e.peso[2] and #e.comp == 2 and e.comp[1] > 0 and e.comp[1] < e.comp[2], id .. ": faixas de peso e comprimento")
		check(next(e.regioes) ~= nil and Config.RARIDADES[e.raridade] ~= nil and e.base > 0 and e.briga.folego > 0, id .. ": regiões, raridade, preço, briga")
		for r in pairs(e.regioes) do check(r == "*" or Config.REGIOES[r] ~= nil, id .. ": região " .. r .. " existe") end
		if id ~= "esturjao" then
			check(e.peso[1] == d.peso[1] and e.peso[2] == d.peso[2] and e.comp[1] == d.comprimento[1] and e.comp[2] == d.comprimento[2],
				id .. ": faixas = info da malha")
		end
		local nd = NadoPeixe.de(id)
		check(nd.freq == d.nado.freq and nd.eixo == "Z" and #nd.ossos == 6, id .. ": nado do info (" .. nd.freq .. " Hz)")
	end
end
for k, v in pairs(Ids.modelos) do
	if k:sub(1, 6) == "peixe_" then check(usados[k] == true and v > 0, k .. ": malha enviada está em uso") end
end
check(Ids.modelos.carpa == 111158134211886 and Ids.modelos.peixe_carpa == 111158134211886, "carpa v6 no lugar da v5")
check(NadoPeixe.de("nada") == NadoPeixe.CARPA, "espécie desconhecida nada como a carpa")

-- 2. regiões: rio vivo, visitantes com chance baixa, Míticos presos, Secreto em todas
for _, id in ipairs({ "carpa", "bagre", "black_bass", "koi_dourada" }) do
	check(Pesca.pesoRegiao(Pesca.especie(id), "rio_esmeralda") == 1, id .. ": nativa do rio")
end
for _, id in ipairs({ "truta", "lucio" }) do
	local w = Pesca.pesoRegiao(Pesca.especie(id), "rio_esmeralda")
	check(w > 0 and w < 0.5, id .. ": visitante no rio (chance baixa)")
end
check(Pesca.pesoRegiao(Pesca.especie("salmao"), "rio_esmeralda") == 0 and Pesca.pesoRegiao(Pesca.especie("salmao"), "misty_lake") == 1, "salmão só em Misty Lake")
local MIT = { truta_espectral = "misty_lake", lucio_musgoso = "wild_forest", esturjao_ancestral = "deep_waters" }
for id, reg in pairs(MIT) do
	local e = Pesca.especie(id)
	local n = 0
	for _ in pairs(e.regioes) do n = n + 1 end
	check(e.raridade == 6 and n == 1 and e.regioes[reg] == 1, id .. ": Mítico preso a " .. reg)
end
local aurora = Pesca.especie("peixe_aurora")
check(aurora.raridade == 7 and Pesca.pesoRegiao(aurora, "rio_esmeralda") == 1 and Pesca.pesoRegiao(aurora, "deep_waters") == 1, "Aurora: Secreto em qualquer região")

-- 3. Aurora só à noite ou na chuva
check(Pesca.noite(20) and Pesca.noite(3) and not Pesca.noite(10.2) and not Pesca.noite(18) and not Pesca.noite(nil), "noite pela hora do Lighting")
check(#Pesca.especiesDe("rio_esmeralda", 7, nil) == 0, "dia seco (sem ambiente): sem Aurora")
check(#Pesca.especiesDe("rio_esmeralda", 7, Pesca.ambiente(10.2, 0)) == 0, "dia seco: sem Aurora")
check(#Pesca.especiesDe("rio_esmeralda", 7, Pesca.ambiente(10.2, 0.1)) == 0, "garoa (abaixo de CHUVA_MIN): sem Aurora")
check(Pesca.especiesDe("rio_esmeralda", 7, Pesca.ambiente(10.2, 0.8))[1] == aurora, "chuva: Aurora")
check(Pesca.especiesDe("misty_lake", 7, Pesca.ambiente(22, 0))[1] == aurora, "noite (outra região): Aurora")
local lN = Pesca.raridadesDe("rio_esmeralda", { noite = true, chuva = 0 })
check(table.find(lN, 7) ~= nil and table.find(lN, 6) == nil, "rio à noite: Secreto possível, Mítico não")
local function contar(amb, N, semente)
	local r, c = RNG(semente), {}
	for _ = 1, N do
		local p = Pesca.rolarPeixe("rio_esmeralda", r, nil, amb)
		c[p.especie] = (c[p.especie] or 0) + 1
	end
	return c
end
local dia, noite = contar(nil, 60000, 3), contar({ noite = true, chuva = 0 }, 60000, 3)
check((dia.peixe_aurora or 0) == 0 and (noite.peixe_aurora or 0) > 0 and (noite.peixe_aurora or 0) < 120,
	"Aurora: nunca de dia, muito rara à noite (" .. tostring(noite.peixe_aurora) .. "/60000)")
check((dia.truta_espectral or 0) + (dia.lucio_musgoso or 0) + (dia.esturjao_ancestral or 0) + (dia.salmao or 0) == 0, "rio: nada de Mítico nem salmão")
check((dia.truta or 0) < (dia.black_bass or 0) * 0.45 and (dia.truta or 0) > 0 and (dia.lucio or 0) > 0, "truta e lúcio aparecem no rio, com chance baixa")

-- 4. comprimento e peso de cada espécie
for _, e in ipairs(Config.ESPECIES) do
	local ok, r, ant = true, RNG(9), -1
	for k = 0, 20 do
		local c = Pesca.comprimento(e, e.peso[1] + (e.peso[2] - e.peso[1]) * k / 20)
		if c < ant or c < e.comp[1] or c > e.comp[2] then ok = false end
		ant = c
	end
	for _ = 1, 300 do
		local p = Pesca.peixeDe(e, r)
		if p.peso < e.peso[1] or p.peso > e.peso[2] or p.comp < e.comp[1] or p.comp > e.comp[2] or p.raridade ~= e.raridade then ok = false end
	end
	check(ok and Pesca.comprimento(e, e.peso[1]) == e.comp[1] and Pesca.comprimento(e, e.peso[2]) == e.comp[2], e.id .. ": peso e comprimento nas faixas")
end

-- 5. moldes com malha falsa (ossos com a cabeça em +Z, como o upload real) e Boot inteiro
local Modelos = require(MODS.Modelos)
local carregados = {}
Modelos.carregar = function(id)
	carregados[id] = (carregados[id] or 0) + 1
	local m = Instance.new("Model")
	local mp = Instance.new("MeshPart")
	mp.Name = "Fish"
	mp.Size = Vector3.new(0.4, 0.9, 2.2)
	mp.Parent = m
	local sa = Instance.new("SurfaceAppearance")
	sa.Parent = mp
	local pai = mp
	for i, n in ipairs({ "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" }) do
		local b = Instance.new("Bone")
		b.Name = n
		b.CFrame = CFrame.new(0, 0, i == 1 and 0 or (i == 2 and 0.6 or -0.3)) -- cadeia local: cabeça em +Z, como o upload
		b.Parent = pai
		pai = b
	end
	return m
end
require(MODS.BarcoModelo).carregar = function() error("sem rede") end
local H = require(MODS.Boot).iniciar({ teste = true, areaTerreno = { 64, 176, -128, 128 }, semVegetacao = true, esperar = function() end })
for _, e in ipairs(H.diagnostico.erros) do print("ERRO", e) end
check(#H.diagnostico.erros == 0, "boot sem erros")
local info = H.diagnostico.pesca.modelos
local nCarga = 0
for _ in pairs(carregados) do nCarga = nCarga + 1 end
check(nCarga == 12 and carregados[Ids.modelos.peixe_esturjao_ancestral] == 1, "uma carga por malha (11 peixes + vara; esturjão comum reaproveita o Ancestral)")
for _, e in ipairs(Config.ESPECIES) do
	local m = RS.Modelos.Peixes:FindFirstChild(e.id)
	local i = info.especies[e.id]
	check(m and m.PrimaryPart and m:GetAttribute("Origem") == "malha" and i.ossos == 7 and i.virado == true and m:GetAttribute("Comprimento") > 0,
		e.id .. ": molde com malha, 7 ossos, virado para -Z")
	local luz = m and m.PrimaryPart:FindFirstChild("Brilho")
	if e.visual.brilho then
		check(luz and luz.ClassName == "PointLight" and i.brilho == "neon", e.id .. ": brilho (sem máscara emissiva -> PointLight)")
	else
		check(luz == nil and i.brilho == "nenhum", e.id .. ": sem brilho")
	end
end
local esp = RS.Modelos.Peixes.truta_espectral
check(esp.PrimaryPart.Transparency == 0.2 and esp:FindFirstChild("Nucleo") and esp.Nucleo.Material == Enum.Material.Neon, "Espectral: corpo translúcido (alpha 0,8) + núcleo Neon")
check(RS.Modelos.Peixes.peixe_aurora:FindFirstChild("Nucleo") == nil and RS.Modelos.Peixes.peixe_aurora.PrimaryPart.Transparency == 0, "Aurora: opaca, só a luz")
check(RS.Modelos.Carpa and RS.Modelos.Carpa.PrimaryPart, "Modelos.Carpa (compatibilidade)")
local saF = Instance.new("SurfaceAppearance")
saF.EmissiveMaskContent = "Content{SourceType=Uri, Uri=rbxassetid://6}"
check(not Modelos.texturaEmissiva(saF) and not Modelos.texturaEmissiva(nil), "máscara rbxassetid://6 (não veio) não conta")
saF.EmissiveMaskContent = "Content{SourceType=Uri, Uri=rbxassetid://93419262693350}"
check(Modelos.texturaEmissiva(saF), "máscara com id de imagem conta")

-- 6. captura forçada de CADA espécie pelo servidor: peso na faixa, anúncio só Lendário+, VFX Mítico+
local C, P = H.ctx, Config.PESCA
local S, PD = C.pesca, require(MODS.PlayerData)
local plr = NOVO_JOGADOR(77, "Pescadora")
local mochila = Instance.new("Folder")
mochila.Name = "Backpack"
mochila.Parent = plr
rawget(mochila, "_p").ClassName = "Backpack"
local g = require(MODS.Doca).geometria()
local ch = Instance.new("Model")
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.CFrame = CFrame.new(g.x0, g.topo + 3, g.zCabeca + 1)
hrp.Parent = ch
ch.Parent = workspace
plr.Character = ch
local d = PD.carregar(plr)
local tool = require(MODS.Vara).dar(plr, C.modeloVara)
tool.Parent = ch
local disparos = 0
local remoto = RS.Remotos.Anuncio
local ultimo = nil
rawset(remoto, "FireAllClients", function(_, msg) disparos = disparos + 1 ultimo = msg end)
for _, e in ipairs(Config.ESPECIES) do
	local antes, vfx0, an0 = disparos, C.anuncios.vfx, C.anuncios.total
	d.peixes = {}
	S.forcarPeixe(plr, Pesca.peixeDe(e, RNG(4)))
	S.lancar(plr, Vector3.new(0, 0, -1), 0.2)
	for _ = 1, 40 do if S.estado(plr).fase ~= "voo" then break end S.passo(0.05) end
	S.fisgarJa(plr)
	S.passo(0.05)
	S.puxar(plr)
	local n = 0
	while S.estado(plr).fase == "briga" and n < 4000 do
		local b = S.estado(plr).briga
		S.segurar(plr, b.T < (P.VERDE[1] + P.VERDE[2]) / 2)
		S.passo(0.05)
		n = n + 1
	end
	local _, x = next(d.peixes)
	check(x and x.e == e.id and x.p >= e.peso[1] and x.p <= e.peso[2] and x.r == e.raridade, e.id .. ": captura forçada com peso na faixa (" .. (x and x.p or S.estado(plr).fase) .. ")")
	local lend = e.raridade >= Config.PEIXES.ANUNCIO_MIN
	check((disparos - antes == 1) == lend and (C.anuncios.total - an0 == 1) == lend, e.id .. ": anúncio " .. (lend and "sim" or "não"))
	check((C.anuncios.vfx - vfx0 == 1) == (e.raridade >= Config.PEIXES.VFX_MIN), e.id .. ": VFX só Mítico+")
	for _ = 1, math.ceil(P.SEGURA_T / 0.05) + 2 do S.passo(0.05) end
end
check(ultimo and ultimo.especie == "peixe_aurora" and ultimo.raridade == 7 and ultimo.nome == "Pescadora", "último anúncio = Aurora da Pescadora")

-- 7. texto do anúncio (UI) e escala da vitrine (comprimento pescado)
local L = "tests/_lua/StarterPlayer/StarterPlayerScripts/PescaUI/"
local UIF = Instance.new("Folder")
for _, n in ipairs({ "Interface", "Peixes" }) do MODULE(UIF, n, L .. n .. ".lua") end
local Interface, Peixes = require(UIF.Interface), require(UIF.Peixes)
local txt, rich = Interface.textoAnuncio({ nome = "Ana<b>", especie = "truta_espectral", raridade = 6, peso = 4.2 }, Config, require(SHARED.TextosPesca))
check(txt == "Ana<b> pescou Truta Espectral (Mítico) de 4,20 kg!" and rich:find("&lt;b&gt;") and rich:find("#E83E3E"), "texto do anúncio (e rich text escapado): " .. txt)
local Lm = RS.Modelos.Peixes.lucio:GetAttribute("Comprimento")
check(near(Peixes.escalaComp("lucio", 100), (1 / Config.PEIXES.STUD_M) / Lm, 1e-9), "escala do cartão/mão = comprimento pescado")
local m, ossos = Peixes.criar("bagre", 1)
check(m and #ossos == 6 and Peixes.molde("bagre") == RS.Modelos.Peixes.bagre, "Peixes.criar usa o molde da espécie (6 ossos da onda)")
FIM()

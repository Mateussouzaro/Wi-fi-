-- FACELESS-LOJA: os uniformes do hotel no corpo. A conta que ajusta a roupa é a mesma da arte (tools/modelagem/uniformes.py) nos quatro corpos medidos no Roblox; as cascas
-- fecham em toda junta e pisam no chão; o que é da pessoa (rosto, cabelo, acessórios) volta inteiro; e no jogo de verdade só veste quem tem, em todo lugar onde ela aparece.
dofile("tests/comum.lua")
dofile("tests/dupla.lua")
dofile("tests/admin_ajuda.lua")
local RIGS = dofile("tests/r15.lua")
local ARTE = dofile("tests/_lua/ajuste_uniformes.lua")
dofile("tests/kit_falso.lua")
local Config, Regra, U, Modelos = require(SHARED.Config), require(SHARED.LojaRegra), require(MODS.Uniformes), require(MODS.Modelos)
local ROUPAS = { "mensageiro", "governanta", "zelador", "gerente", "honra" }
local CHAPEU = { mensageiro = true, governanta = true, zelador = true }
local function molde(n) return Modelos.molde("uni_" .. n) end
local function v3(t) return Vector3.new(t[1], t[2], t[3]) end
local function longe(a, b) return (a - b).Magnitude end
local function corpo(rig, em)
	local ch, hrp, hum = Instance.new("Model"), Instance.new("Part"), Instance.new("Humanoid")
	hrp.Name, hrp.CFrame, hrp.Size, hrp.Transparency = "HumanoidRootPart", em or CFrame.new(0, rig.quadril + rig.partes.HumanoidRootPart[2] / 2, 0), v3(rig.partes.HumanoidRootPart), 1
	hrp.Parent, hum.Parent, ch.PrimaryPart = ch, ch, hrp
	MONTAR_R15(ch, rig)
	ch.Parent = workspace
	return ch
end

-- 1. a conta do jogo é a da arte ---------------------------------------------------------------------------------------------------------
for m, c in pairs(ARTE.CENTRO) do check(math.abs(U.CENTRO[m][1] - c[1]) < 1e-6 and math.abs(U.CENTRO[m][2] - c[2]) < 1e-6, "meio de " .. m .. " igual ao do molde") end
for _, rig in ipairs(RIGS) do
	local ch = corpo(rig)
	local q, pior, onde = U.ajuste(U.medir(ch)), 0, ""
	for m, a in pairs(ARTE[rig.nome]) do
		local b = q[m]
		check(b ~= nil, rig.nome .. ": falta " .. m)
		local r, u, f = b.R.RightVector, b.R.UpVector, -b.R.LookVector
		local d = math.max(longe(b.A, v3(a.A)), longe(b.S, v3(a.S)), longe(b.T, v3(a.T)), longe(r, Vector3.new(a.R[1], a.R[4], a.R[7])), longe(u, Vector3.new(a.R[2], a.R[5], a.R[8])), longe(f, Vector3.new(a.R[3], a.R[6], a.R[9])))
		if d > pior then pior, onde = d, m end
	end
	check(pior < 1e-4, string.format("corpo %s: a roupa cai como na arte (%.5f em %s)", rig.nome, pior, onde))
	ch:Destroy()
end

-- 2. cada roupa em cada corpo ------------------------------------------------------------------------------------------------------------
local function dentro(p, ponto, folga)
	local l = p.CFrame:PointToObjectSpace(ponto)
	return math.max(math.abs(l.X) - p.Size.X / 2, math.abs(l.Y) - p.Size.Y / 2, math.abs(l.Z) - p.Size.Z / 2) <= folga
end
for _, rig in ipairs(RIGS) do
	for _, nome in ipairs(ROUPAS) do
		local ch = corpo(rig)
		local onde = nome .. " no corpo " .. rig.nome
		check(U.vestir(ch, nome, molde(nome)), onde .. ": vestiu")
		POR_R15(ch, rig)
		local pasta = ch:FindFirstChild(Regra.PASTA)
		local n = 0
		for _, p in ipairs(pasta:GetChildren()) do
			n = n + 1
			local w = p:FindFirstChildOfClass("Weld")
			check(p.Massless and not p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch, onde .. ": " .. p.Name .. " não pesa nem esbarra")
			check(w and w.Part0 == ch[p.Name] and w.Part1 == p and p:FindFirstChildOfClass("SurfaceAppearance"), onde .. ": " .. p.Name .. " costurada no membro, com a pintura")
			check(math.min(p.Size.X, p.Size.Y, p.Size.Z) > (p.Name == "Head" and 0.04 or 0.1) and math.max(p.Size.X, p.Size.Y, p.Size.Z) < 3.2, onde .. ": " .. p.Name .. " de tamanho são")
		end
		check(n == (CHAPEU[nome] and 15 or 14), onde .. ": uma casca por membro (" .. n .. ")")
		for _, m in ipairs(U.MEMBROS) do check(ch[m].Transparency == 1 and pasta:FindFirstChild(m), onde .. ": " .. m .. " some debaixo da roupa") end
		check(ch.Head.Transparency == 0, onde .. ": o rosto é o da pessoa")
		-- nenhuma fresta: cada junta fica dentro das duas cascas que se encontram nela
		for _, j in ipairs(rig.juntas) do
			if j[1] ~= "Root" and j[1] ~= "Neck" then
				local p = (ch[j[2]].CFrame * CFrame.new(v3(j[4]))).Position
				local folga = j[1]:find("Shoulder") and 0.12 or j[1]:find("Knee") and 0.06 or 0.03 -- a anágua da governanta acaba no joelho e a meia sobe por dentro dela
				check(dentro(pasta[j[2]], p, folga) and dentro(pasta[j[3]], p, folga), onde .. ": fecha em " .. j[1])
			end
		end
		for _, l in ipairs({ "Left", "Right" }) do
			local s, pe = pasta[l .. "Foot"], ch[l .. "Foot"]
			check(math.abs((s.Position.Y - s.Size.Y / 2) - (pe.Position.Y - pe.Size.Y / 2)) < 0.02, onde .. ": a sola no chão")
			local punho = pasta[l .. "Hand"].Punho
			check(dentro(pasta[l .. "Hand"], (pasta[l .. "Hand"].CFrame * punho.CFrame).Position, -0.05), onde .. ": o punho fica dentro da luva")
		end
		if CHAPEU[nome] then
			local c, cab = pasta.Head, ch.Head
			local base, alto = c.Position.Y - c.Size.Y / 2, cab.Position.Y + cab.Size.Y / 2
			check(base < alto and base > cab.Position.Y - 0.1 and c.Position.Y + c.Size.Y / 2 > alto, onde .. ": o chapéu entra na cabeça sem tapar os olhos")
		end
		ch:Destroy()
	end
end
check(U._guardados() == 0, "quem foi embora não deixa roupa guardada para trás")

-- 3. o que é da pessoa volta inteiro -------------------------------------------------------------------------------------------------------
local function acessorio(ch, nome, tipo, anexo, tam, em)
	local a, h, at = Instance.new("Accessory"), Instance.new("MeshPart"), Instance.new("Attachment")
	a.Name, h.Name, h.Size, at.Name, at.CFrame = nome, "Handle", tam or Vector3.new(1, 1, 1), anexo, CFrame.new(em or Vector3.new())
	a.AccessoryType = Enum.AccessoryType[tipo]
	at.Parent, h.Parent, a.Parent = h, a, ch
	return a
end
local function gente(cabelo)
	local ch = corpo(RIGS[1])
	for _, x in ipairs({ { "HairAttachment", 0.59 }, { "HatAttachment", 0.59 }, { "FaceFrontAttachment", 0 } }) do
		local at = Instance.new("Attachment")
		at.Name, at.CFrame = x[1], CFrame.new(0, x[2], 0)
		at.Parent = ch.Head
	end
	acessorio(ch, "Cabelo", "Hair", "HairAttachment", Vector3.new(1.4, cabelo or 1.2, 1.4), Vector3.new(0, 0.3, 0))
	acessorio(ch, "Oculos", "Face", "FaceFrontAttachment")
	acessorio(ch, "Bone", "Hat", "HatAttachment")
	acessorio(ch, "Mochila", "Back", "BodyBackAttachment")
	acessorio(ch, "Jaqueta", "Jacket", "BodyFrontAttachment")
	acessorio(ch, "Antigo", "Unknown", "WaistCenterAttachment") -- acessório velho, sem tipo: vale onde se prende
	acessorio(ch, "BarbaVelha", "Unknown", "FaceCenterAttachment")
	ch.LeftLowerLeg.Transparency = 0.4 -- perna de vidro
	return ch
end
local function tem(ch, lista)
	for nome, sim in pairs(lista) do if (ch:FindFirstChild(nome) ~= nil) ~= sim then return false, nome end end
	return true
end
local ch = gente()
U.vestir(ch, "mensageiro", molde("mensageiro"))
check(tem(ch, { Cabelo = true, Oculos = true, BarbaVelha = true, Bone = false, Mochila = false, Jaqueta = false, Antigo = false }), "cabelo, óculos e barba ficam; o resto é guardado")
local antes = ch[Regra.PASTA]
check(U.vestir(ch, "mensageiro", molde("mensageiro")) and ch[Regra.PASTA] == antes, "vestir de novo a mesma não refaz nada")
check(U.vestir(ch, "mensageiro", molde("mensageiro"), { denovo = true }) and ch[Regra.PASTA] ~= antes and U._guardados() == 1, "a não ser que o corpo tenha mudado")
local pastas = 0
for _, x in ipairs(ch:GetChildren()) do if x.Name == Regra.PASTA then pastas = pastas + 1 end end
check(pastas == 1, "uma roupa só por cima da outra")
U.vestir(ch, "gerente", molde("gerente"))
check(ch.Bone and not ch:FindFirstChild("Mochila") and not ch[Regra.PASTA]:FindFirstChild("Head"), "o gerente não tem chapéu: o boné da pessoa volta")
U.vestir(ch, "propria", nil)
check(tem(ch, { Cabelo = true, Oculos = true, BarbaVelha = true, Bone = true, Mochila = true, Jaqueta = true, Antigo = true, [Regra.PASTA] = false }) and U._guardados() == 0, "a roupa própria volta com tudo")
check(ch.UpperTorso.Transparency == 0 and ch.LeftLowerLeg.Transparency == 0.4, "cada membro volta como era, até a perna de vidro")
ch:Destroy()
-- chapéu por cima do penteado
local function altura(cabelo)
	local x = gente(cabelo)
	U.vestir(x, "zelador", molde("zelador"))
	POR_R15(x, RIGS[1])
	local y = x[Regra.PASTA].Head.Position.Y
	x:Destroy()
	return y
end
check(altura(0.5) < altura(1.6) and altura(1.6) < altura(1.8) and altura(9) - altura(0.5) <= 0.41, "cabelo alto ergue o boné, até um limite")
-- cópia que nunca troca (reflexo, imitação)
ch = gente()
U.vestir(ch, "honra", molde("honra"), { figura = true })
check(U._guardados() == 0 and not ch:FindFirstChild("Jaqueta") and ch.Bone, "a figura se veste e não guarda nada")
ch:Destroy()
-- corpo de blocos (R6) ou incompleto: fica como é
local r6 = Instance.new("Model")
for _, n in ipairs({ "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart" }) do local p = Instance.new("Part") p.Name = n p.Parent = r6 end
Instance.new("Humanoid").Parent = r6
acessorio(r6, "Mochila", "Back", "BodyBackAttachment")
check(U.vestir(r6, "zelador", molde("zelador")) == false and r6.Mochila and not r6:FindFirstChild(Regra.PASTA) and r6.Torso.Transparency ~= 1, "R6: não veste e não perde nada")
ch = corpo(RIGS[1])
ch.LeftFoot:Destroy()
check(U.vestir(ch, "zelador", molde("zelador")) == false and ch.UpperTorso.Transparency == 0, "corpo incompleto: espera ficar inteiro")
ch:Destroy()
ch = corpo(RIGS[1])
ch.Head.Size = Vector3.new(0.05, 0.05, 0.05)
check(U.vestir(ch, "zelador", molde("zelador")) and not ch[Regra.PASTA]:FindFirstChild("Head"), "avatar sem cabeça: nenhum boné flutuando")
ch:Destroy()

-- 4. no jogo de verdade --------------------------------------------------------------------------------------------------------------------
local IDS = { skins = 106, vip = 105 }
DUPLA.subir({ outros = 1, produtos = IDS, mercado = {}, loja = DATASTORE_MEMORIA() })
local Ana = COLEGAS[1]
MONTAR_R15(EU.Character, RIGS[1])
MONTAR_R15(Ana.Character, RIGS[4])
JOGAR(0.5)
local PP, Estado = CLI("PrimeiraPessoa"), CLI("Estado")
local n = 0
local function pagar(plr, item)
	n = n + 1
	return ctx.loja.recibo({ ProductId = IDS[item], PlayerId = plr.UserId, PurchaseId = "u" .. n }) == Enum.ProductPurchaseDecision.PurchaseGranted
end
local function pasta(plr) return (plr or EU).Character:FindFirstChild(Regra.PASTA) end
Estado.definir("pele", "zelador")
JOGAR(1.5)
check(not pasta() and EU:GetAttribute("Pele") == nil and EU.Character.UpperTorso.Transparency == 0, "sem comprar, pedir não veste")
check(pagar(EU, "skins"), "comprou os uniformes")
JOGAR(0.5)
check(pasta() and pasta():GetAttribute("Pele") == "zelador" and EU:GetAttribute("Pele") == "zelador", "a roupa que já estava pedida entra na hora")
local function mangas(b) local n = 0 for _, p in ipairs(b:GetChildren()) do if p:IsA("MeshPart") and p:FindFirstChildOfClass("SurfaceAppearance") and p.Transparency == 0 then n = n + 1 end end return n end
local eu = PP._partes()
check(eu.braco.PrimaryPart.Transparency == 1 and eu.bracoE.PrimaryPart.Transparency == 1, "na primeira pessoa a mão de dentro some")
check(mangas(eu.braco) == 2 and mangas(eu.bracoE) == 2, "e aparecem a luva e a manga dos dois lados, sem precisar renascer")
for _, b in ipairs({ eu.braco, eu.bracoE }) do
	local luva
	for _, p in ipairs(b:GetChildren()) do if p:FindFirstChild("Punho") then luva = p end end
	check(luva and math.abs(luva.Size.X - Config.MAO.LUVA.LARGURA) < 1e-4, "a luva tem a largura pedida")
	check(luva and longe((luva.CFrame * luva.Punho.CFrame).Position, b:GetPivot().Position) < 1e-4, "e gira pelo que ela segura")
end
Estado.definir("pele", "honra")
JOGAR(1.5)
check(not pasta() and EU:GetAttribute("Pele") == "propria", "traje de honra sem VIP: volta a roupa da pessoa")
check(EU.Character.UpperTorso.Transparency == 0, "e o corpo dela reaparece")
eu = PP._partes()
check(mangas(eu.braco) == 0 and eu.braco.PrimaryPart.Transparency == 0, "e na primeira pessoa volta a mão dela")
check(pagar(EU, "vip"), "virou VIP")
JOGAR(0.5)
check(pasta() and pasta():GetAttribute("Pele") == "honra" and not pasta(Ana), "traje de honra nele; a colega continua com a roupa dela")
-- renasceu: o corpo novo já vem vestido
local velho = EU.Character
CORPO_R15(EU, Vector3.new(-2, 3, 46))
velho:Destroy()
MONTAR_R15(EU.Character, RIGS[3])
check(ctx.vestir(EU, nil, true) and pasta():GetAttribute("Pele") == "honra", "renasceu com outro corpo: mede e veste de novo")
check(U._guardados() == 1, "e o que era do corpo antigo não fica para trás")
-- cópias da pessoa
local figura = corpo(RIGS[1])
check(ctx.vestir(EU, figura) and figura[Regra.PASTA]:GetAttribute("Pele") == "honra", "o reflexo e a imitação usam a mesma roupa que ela")
figura:Destroy()
figura = corpo(RIGS[1])
check(not ctx.vestir(Ana, figura) and not figura:FindFirstChild(Regra.PASTA) and figura.UpperTorso.Transparency == 0, "e a de quem não usa uniforme fica como é")
figura:Destroy()
LIMPO("uniformes")
FIM()

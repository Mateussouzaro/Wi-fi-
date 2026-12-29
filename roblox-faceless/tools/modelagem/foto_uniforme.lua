-- Quem está de uniforme, montado pelo código do jogo, no formato de foto_lugar.py: a minha visão (a mão de luva com a lanterna, a outra com o megafone) e colegas na pose do
-- cliente. Cada linha começa com o nome da cena e uma tabulação; junte com o despejo de foto_lugar.lua. Story: FACELESS-LOJA
--   node tests/run_t.js tools/modelagem/foto_uniforme.lua > saida.txt        (depois de tests/converter.sh; CENAS em tests/_lua/cenas_uniforme.lua, se existir)
dofile("tests/comum.lua")
dofile("tests/dupla.lua")
local RIGS = dofile("tests/r15.lua")
dofile("tests/kit_falso.lua")
local Regra, Config = require(SHARED.LojaRegra), require(SHARED.Config)
local ok, CENAS = pcall(dofile, "tests/_lua/cenas_uniforme.lua")
if not ok then
	CENAS = {
		{ nome = "eu_zelador", pele = "zelador", cam = { 3.2, 18.6, -5.2, 57.3, -2 } },
		{ nome = "eu_mensageiro_mega", pele = "mensageiro", mega = true, cam = { 3.2, 18.6, -5.2, 57.3, -2 } },
		{ nome = "colega", gente = { { "gerente", "normal", { 0, 14, 0 }, 180, lanterna = true }, { "governanta", "esguio", { 4, 14, 0 }, 180, mega = true } } },
	}
end
DUPLA.subir({ outros = 1, produtos = { skins = 106, vip = 105 }, mercado = {}, loja = DATASTORE_MEMORIA() })
local PP, Corpos, Camera, Estado = CLI("PrimeiraPessoa"), CLI("Corpos"), CLI("CameraControle"), CLI("Estado")
local cena
local function out(...) local t = { cena, ... } for i, v in ipairs(t) do t[i] = tostring(v) end print(table.concat(t, "\t")) end
local function matriz(c)
	local r, u, f, p = c.RightVector, c.UpVector, c.LookVector, c.Position
	return string.format("%.5f %.5f %.5f %.6f %.6f %.6f %.6f %.6f %.6f %.6f %.6f %.6f", p.X, p.Y, p.Z, r.X, r.Y, r.Z, u.X, u.Y, u.Z, -f.X, -f.Y, -f.Z)
end
local function hex(c) return string.format("%02X%02X%02X", math.floor(c.R * 255 + .5), math.floor(c.G * 255 + .5), math.floor(c.B * 255 + .5)) end
local function peca(p, pele, cor)
	if (p.Transparency or 0) >= 1 then return end
	local t = string.format("%.5f %.5f %.5f", p.Size.X, p.Size.Y, p.Size.Z)
	if p:FindFirstChildOfClass("SurfaceAppearance") then out("M", "uni_" .. pele, p.Name, t, matriz(p.CFrame)) else out("P", "Block", t, matriz(p.CFrame), "FL_TecidoCama", "Fabric", cor or "C68642", 0, p.Name, "-") end
end
local function item(m, chave, esc, luz) if m and m.Parent then out("K", chave, "-", esc, matriz(m:GetPivot()), "-", "-", "-", chave, "sempre", "-", luz) end end
local function rig(nome) for _, r in ipairs(RIGS) do if r.nome == nome then return r end end end
local function vestido(plr, pele, corpo)
	local velho = plr.Character
	CORPO_R15(plr, Vector3.new(0, 17, 0)) -- corpo novo: o cliente guarda as juntas do que já viu
	velho:Destroy()
	MONTAR_R15(plr.Character, rig(corpo or "normal"))
	plr:SetAttribute("Itens", "skins,vip")
	require(MODS.Uniformes).vestir(plr.Character, pele, require(MODS.Modelos).molde("uni_" .. pele), { denovo = true })
	return POR_R15(plr.Character, rig(corpo or "normal"))
end
local function luz(l, base) local cf = base.CFrame out("L", "SpotLight", string.format("%.3f %.3f %.3f", cf.X, cf.Y, cf.Z), string.format("%.4f %.4f %.4f", cf.LookVector.X, cf.LookVector.Y, cf.LookVector.Z), hex(l.Color), l.Brightness, l.Range, l.Angle, "sempre", "-", "-", "mao") end
JOGAR(0.5)
for _, c in ipairs(CENAS) do
	cena = c.nome
	if c.pele then -- a minha visão
		local k = c.cam
		for q, v in pairs(c.luva or {}) do Config.MAO.LUVA[q] = v end -- outro jeito de segurar, para comparar
		vestido(EU, c.pele, c.corpo)
		EU:SetAttribute("Lanterna", not c.apagada)
		EU:SetAttribute("Megafone", c.mega == true)
		PP.vestir()
		for _ = 1, 90 do
			CAM.CFrame = CFrame.new(k[1], k[2], k[3]) * CFrame.Angles(0, math.rad(k[4]), 0) * CFrame.Angles(math.rad(k[5]), 0, 0)
			Camera.qual, Estado.modo = "primeira", "PARTIDA"
			PP.passo(1 / 30)
		end
		local eu = PP._partes()
		for _, b in ipairs({ eu.braco or false, c.mega and eu.bracoE or false }) do if b then for _, p in ipairs(b:GetChildren()) do if p:IsA("BasePart") then peca(p, c.pele) end end end end
		if not c.apagada then item(eu.lanterna, "lanterna", Config.MAO.LANTERNA, "FFEECE") luz(eu.luz, eu.feixe) end
		if c.mega then item(eu.mega, "megafone", Config.MEGAFONE.MAO.TAM, "96FF78") end
	end
	for i, g in ipairs(c.gente or {}) do -- colegas: { pele, corpo, { x, y do piso, z }, giro, lanterna =, mega =, anda = s, agachado = }
		local plr, r = COLEGAS[1], rig(g[2])
		local ch = vestido(plr, g[1], g[2])
		local giro = CFrame.Angles(0, math.rad(g[4]), 0)
		ch.HumanoidRootPart.CFrame = CFrame.new(g[3][1], g[3][2] + r.quadril + r.partes.HumanoidRootPart[2] / 2, g[3][3]) * giro
		ch.Humanoid.HipHeight = r.quadril
		for a, v in pairs({ Lanterna = g.lanterna == true, Megafone = g.mega == true, Agachado = g.agachado == true, Estado = "vivo" }) do plr:SetAttribute(a, v) end
		local o = g.olhar and Vector3.new(g.olhar[1], g.olhar[2], g.olhar[3]).Unit or giro.LookVector
		plr:SetAttribute("Olhar", o)
		CAM.CFrame = CFrame.new(ch.HumanoidRootPart.Position + o * 12, ch.HumanoidRootPart.Position)
		for _, j in ipairs(ch:GetDescendants()) do if j:IsA("Motor6D") then j.Transform = CFrame.new() end end
		for q = 1, 60 do
			if g.pose then for n, v in pairs(g.pose) do local j = ch:FindFirstChild(n, true) if j and j:IsA("Motor6D") then j.Transform = CFrame.Angles(math.rad(v[1] or 0), math.rad(v[2] or 0), math.rad(v[3] or 0)) end end end
			Corpos.dobrar(1 / 30)
			POR_R15(ch, r)
			Corpos.passo(1 / 30)
		end
		for _, p in ipairs(ch[Regra.PASTA]:GetChildren()) do peca(p, g[1]) end
		out("C", g.quem or i, string.format("%.5f %.5f %.5f", ch.Head.Size.X, ch.Head.Size.Y, ch.Head.Size.Z), matriz(ch.Head.CFrame))
		for _, m in ipairs(CAM:GetChildren()) do
			if m.Name == "LanternaLocal" then item(m, "lanterna", 0.75, "FFEECE") elseif m.Name == "MegafoneLocal" then item(m, "megafone", Config.MEGAFONE.MAO.COLEGA, "96FF78") end
		end
		for _, m in ipairs({ "Lanterna", "Megafone" }) do plr:SetAttribute(m, false) end
		Corpos.passo(1 / 30)
	end
end
FIM()

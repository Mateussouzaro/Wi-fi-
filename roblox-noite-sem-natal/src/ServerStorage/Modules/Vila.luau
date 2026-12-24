-- NOITE SEM NATAL: monta a Vila do Natal com o kit enviado (Story: NOITE-FATIA): 9 casas + prefeitura (malha, colisão em
-- Parts das caixas do info, portas, esconderijos, luzes), praça (árvore gigante, coreto, bancos, boneco de neve, presentes),
-- postes com luz quente (alguns queimados), caminhonetes abandonadas, guirlandas, bonecas, pegadas e a placa da vila.
-- Se uma malha não carregar, a casa vira as próprias caixas de colisão visíveis (nunca fica buraco no mapa).
local Vila = {}
local RS = game:GetService("ReplicatedStorage")
local Mapa = require(RS.Shared.Mapa)
local VilaDados = require(RS.Shared.VilaDados)
local Ids = require(RS.Shared.Ids)
local Terreno = require(RS.Shared.Terreno)

Vila.APAGADAS = { casa3 = true, casa5 = true, casa7 = true } -- casas escuras (sem luz dentro)
Vila.luzes = {} -- { luz = Light | nil, neon = BasePart | nil, cor = Color3 } (o apagão do fim e os eventos de medo)
Vila.postes = {}

local function c3(t) return Color3.fromRGB(t[1], t[2], t[3]) end
local function v3(t) return Vector3.new(t[1], t[2], t[3]) end

local function semColisao(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.CanCollide, d.CanQuery, d.CanTouch = false, false, false end
	end
end

local function luz(pai, cor, alcance, brilho, sombras)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = cor, alcance, brilho, sombras == true
	l.Parent = pai
	return l
end

local function registrarLuz(l, neon)
	table.insert(Vila.luzes, { luz = l, neon = neon, cor = neon and neon.Color or nil, mat = neon and neon.Material or nil })
end

local function ancora(pai, pos, nome)
	local a = Instance.new("Part")
	a.Name = nome or "Luz"
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.Transparency, a.CastShadow = true, false, false, false, 1, false
	a.Size = Vector3.new(0.4, 0.4, 0.4)
	a.CFrame = CFrame.new(pos)
	a.Parent = pai
	return a
end

--- caixas de colisão (Parts invisíveis) -> { [nomeParte] = { Part } }
local function caixas(b, pasta, visiveis)
	local t = {}
	for _, c in ipairs(Mapa.caixas(b.tipo)) do
		local p = Instance.new("Part")
		p.Name = c.parte
		p.Anchored, p.Size, p.CFrame = true, c.tamanho, b.cf * c.cf
		p.CanTouch, p.CastShadow = false, visiveis == true
		p.Transparency = visiveis and 0 or 1
		if visiveis then
			p.Material = c.parte == "Collision_Floors" and Enum.Material.WoodPlanks or Enum.Material.Brick
			p.Color = c.parte == "Collision_Floors" and Color3.fromRGB(110, 84, 64) or Color3.fromRGB(150, 120, 110)
		end
		p.Parent = pasta
		t[c.parte] = t[c.parte] or {}
		table.insert(t[c.parte], p)
	end
	return t
end

--- uma construção do kit (casa ou prefeitura) -> { modelo, portas, esconderijos, malha }
function Vila.casa(b, raiz, Modelos, Portas, Esconderijos)
	local info = VilaDados[b.tipo]
	local pasta = Instance.new("Model")
	pasta.Name = b.id
	pasta.Parent = raiz
	pcall(function() pasta.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end)
	local m = Modelos and Modelos.colocar("vila_" .. b.tipo, b.cf, pasta, "Malha")
	local col = caixas(b, pasta, m == nil)
	local acesa = not Vila.APAGADAS[b.id]
	local partes = m and Modelos.partes(m) or {}
	for nome, p in pairs(partes) do
		local pi = info.partes[nome]
		if nome:sub(1, 10) == "Collision_" then
			p:Destroy()
			partes[nome] = nil
		else
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			if pi and pi.material_sugerido and Enum.Material[pi.material_sugerido] then
				pcall(function() p.Material = Enum.Material[pi.material_sugerido] end)
			end
			if nome:sub(1, 6) == "Luzes_" then
				p.Material = Enum.Material.Neon
				if pi and pi.cor_neon_rgb then p.Color = c3(pi.cor_neon_rgb) end
				p.CastShadow = false
				if not acesa then p.Material = Enum.Material.Glass p.Transparency = 0.3 end
				registrarLuz(nil, acesa and p or nil)
			elseif nome == "Vidro" then
				pcall(function() p.TextureID = "" end)
				p.CastShadow = false
				if acesa then
					p.Material, p.Color, p.Transparency = Enum.Material.Neon, Color3.fromRGB(255, 176, 102), 0.35
					registrarLuz(nil, p)
				else
					p.Material, p.Color, p.Transparency = Enum.Material.Glass, Color3.fromRGB(30, 38, 58), 0.15
				end
			elseif nome == "Madeira" and b.tinta and b.id ~= "casa1" and b.id ~= "casa6" then
				local ok = pcall(function() p.TextureID = "" end)
				if ok then p.Material, p.Color = Enum.Material.WoodPlanks, c3(b.tinta) end
			end
		end
	end
	-- portas: folha visível + caixa de colisão giram juntas na dobradiça
	local portas = {}
	for _, pi in ipairs(Mapa.portas(b)) do
		local cx = col["Collision_" .. pi.nome] and col["Collision_" .. pi.nome][1]
		local vis = partes[pi.nome]
		if vis then vis.CanQuery = false end
		if cx then
			if not vis then cx.Transparency, cx.Material, cx.Color = 0, Enum.Material.Wood, Color3.fromRGB(90, 52, 40) end
			table.insert(portas, Portas.registrar(b, pi, vis, cx, pasta))
		end
		-- guirlanda na porta da frente
		if pi.nome == "Door" and Modelos then
			local f = (pi.fora - Vector3.new(pi.centro.X, 0, pi.centro.Z))
			f = Vector3.new(f.X, 0, f.Z).Unit
			local pos = pi.centro + f * 0.6 + Vector3.new(0, 1.2, 0)
			local p0 = pos - Vector3.new(0, 1.6, 0)
			local g = Modelos.colocar("vila_guirlanda", CFrame.lookAt(p0, p0 + f), pasta, "Guirlanda")
			if g then semColisao(g) end
		end
	end
	local escs = {}
	for _, s in ipairs(Mapa.esconderijos(b)) do table.insert(escs, Esconderijos.registrar(s, pasta)) end
	-- luzes: dentro (quente) nas casas acesas + 1 colorida no varal de lâmpadas
	if acesa then
		local n = 0
		for _, c in ipairs(info.comodos or {}) do
			if n < 2 then
				n += 1
				local a = ancora(pasta, b.cf * (v3(c.centro_roblox) + Vector3.new(0, 6.5, 0)))
				registrarLuz(luz(a, Color3.fromRGB(255, 170, 96), 16, 0.9, n == 1), nil)
			end
		end
		local sug = info.luzes and info.luzes.pointlight_sugeridas_roblox
		if sug and sug[1] then
			local a = ancora(pasta, b.cf * v3(sug[1]))
			registrarLuz(luz(a, Color3.fromRGB(255, 120, 90), 12, 1.2), nil)
		end
	end
	return { modelo = pasta, portas = portas, esconderijos = escs, malha = m ~= nil }
end

--- um prop do kit com caixa de colisão opcional
local function prop(chave, cf, pasta, nome, colisao)
	local m = Vila.Modelos and Vila.Modelos.colocar(chave, cf, pasta, nome)
	local info = VilaDados[chave:gsub("^vila_", "")]
	if m then semColisao(m) end
	if colisao and info then
		local s = v3(info.tamanho_studs_roblox)
		local p = Instance.new("Part")
		p.Name = nome .. "Colisao"
		p.Anchored, p.Size, p.Transparency, p.CanTouch = true, s * colisao, m and 1 or 0, false
		p.CFrame = cf * CFrame.new(0, s.Y * colisao / 2, 0)
		if not m then p.Material, p.Color = Enum.Material.Wood, Color3.fromRGB(90, 70, 60) end
		p.Parent = pasta
	end
	return m
end

function Vila.praca(raiz)
	local pasta = Instance.new("Folder")
	pasta.Name = "Praca"
	pasta.Parent = raiz
	-- árvore gigante: lâmpadas Neon, estrela, poucas PointLights; o cliente faz piscar
	local cfA = CFrame.new(Mapa.ARVORE[1], 0, Mapa.ARVORE[2])
	local arv = Vila.Modelos and Vila.Modelos.colocar("vila_arvore", cfA, pasta, "Arvore")
	local infoA = VilaDados.arvore
	if arv then
		semColisao(arv)
		for nome, p in pairs(Vila.Modelos.partes(arv)) do
			local pi = infoA.partes[nome]
			if nome:sub(1, 6) == "Luzes_" or nome == "Estrela" then
				p.Material, p.CastShadow = Enum.Material.Neon, false
				if pi and pi.cor_neon_rgb then p.Color = c3(pi.cor_neon_rgb) end
				if nome == "Estrela" then p.Color = Color3.fromRGB(255, 214, 120) end
				p:SetAttribute("Pisca", nome)
				registrarLuz(nil, p)
			end
		end
	end
	local tronco = Instance.new("Part")
	tronco.Name = "TroncoArvore"
	tronco.Anchored, tronco.Shape, tronco.Transparency = true, Enum.PartType.Cylinder, arv and 1 or 0
	tronco.Size = Vector3.new(14, 7, 7)
	tronco.CFrame = cfA * CFrame.new(0, 7, 0) * CFrame.Angles(0, 0, math.pi / 2)
	tronco.Parent = pasta
	local sug = infoA.pointlight_sugeridas_roblox or {}
	for i, p in ipairs(sug) do
		if i <= 3 or i == #sug then
			local a = ancora(pasta, cfA * v3(p))
			local cores = { Color3.fromRGB(255, 90, 80), Color3.fromRGB(110, 255, 140), Color3.fromRGB(255, 220, 120) }
			registrarLuz(luz(a, i == #sug and Color3.fromRGB(255, 214, 140) or cores[(i - 1) % 3 + 1], i == #sug and 22 or 13, 1.4, i == 1), nil)
		end
	end
	local co = Mapa.CORETO
	local cfC = CFrame.new(co[1], 0, co[2]) * CFrame.Angles(0, co[3], 0)
	local cor = prop("vila_coreto", cfC, pasta, "Coreto")
	if cor then
		for nome, p in pairs(Vila.Modelos.partes(cor)) do
			if nome:sub(1, 6) == "Luzes_" then
				p.Material, p.CastShadow = Enum.Material.Neon, false
				local pi = VilaDados.coreto.partes[nome]
				if pi and pi.cor_neon_rgb then p.Color = c3(pi.cor_neon_rgb) end
				registrarLuz(nil, p)
			end
		end
	end
	local piso = Instance.new("Part")
	piso.Name = "PisoCoreto"
	piso.Anchored, piso.Shape, piso.Transparency = true, Enum.PartType.Cylinder, cor and 1 or 0
	piso.Size = Vector3.new(2.2, 15, 15)
	piso.CFrame = cfC * CFrame.new(0, (VilaDados.coreto.piso_roblox_y or 2.2) - 1.1, 0) * CFrame.Angles(0, 0, math.pi / 2)
	piso.Parent = pasta
	registrarLuz(luz(ancora(pasta, cfC * Vector3.new(0, 8.5, 0)), Color3.fromRGB(255, 190, 120), 16, 1), nil)
	for i, bq in ipairs(Mapa.BANCOS) do prop("vila_banco", CFrame.new(bq[1], 0.3, bq[2]) * CFrame.Angles(0, bq[3], 0), pasta, "Banco" .. i, 0.7) end
	local bo = Mapa.BONECO
	prop("vila_boneco_neve", CFrame.new(bo[1], 0.4, bo[2]) * CFrame.Angles(0, bo[3], 0.05), pasta, "BonecoNeve", 0.6)
	local tipos = { "vila_presente_embrulhado", "vila_presente_rasgado", "vila_presente_amassado" }
	for i, pr in ipairs(Mapa.PRESENTES) do
		local cf = CFrame.new(pr[1], 0.35, pr[2]) * CFrame.Angles(0, i * 1.3, (i % 3 == 1) and 0.25 or 0)
		prop(tipos[(i - 1) % 3 + 1], cf, pasta, "Presente")
	end
	return pasta
end

function Vila.ruas(raiz)
	local pasta = Instance.new("Folder")
	pasta.Name = "Ruas"
	pasta.Parent = raiz
	Vila.postes = {}
	for i, q in ipairs(Mapa.postes()) do
		local cf = CFrame.new(q[1], 0, q[2]) * CFrame.Angles(0, q[3], 0)
		local m = prop("vila_poste", cf, pasta, "Poste" .. i, nil)
		local info = VilaDados.poste
		local cab = m and Vila.Modelos.partes(m).Luz
		local colisao = Instance.new("Part")
		colisao.Name = "PosteColisao"
		colisao.Anchored, colisao.Size, colisao.Transparency = true, Vector3.new(0.9, 12, 0.9), m and 1 or 0
		colisao.CFrame = cf * CFrame.new(0, 6, 0)
		if not m then colisao.Material, colisao.Color = Enum.Material.Metal, Color3.fromRGB(30, 30, 34) end
		colisao.Parent = pasta
		local a = ancora(pasta, cf * v3(info.luz_roblox), "LuzPoste")
		local l = nil
		if q[4] then
			local s = info.luz_sugerida
			l = luz(a, c3(s.cor_rgb), s.range, s.brightness, i % 5 == 0)
			if cab then cab.Material, cab.Color, cab.Transparency = Enum.Material.Neon, Color3.fromRGB(255, 184, 97), 0.15 end
		elseif cab then
			cab.Material, cab.Color = Enum.Material.Glass, Color3.fromRGB(40, 40, 44)
		end
		a:SetAttribute("Poste", true)
		local reg = { luz = l, neon = q[4] and cab or nil, cor = cab and cab.Color or nil, mat = cab and cab.Material or nil, pos = cf.Position }
		table.insert(Vila.luzes, reg)
		table.insert(Vila.postes, reg)
	end
	for i, c in ipairs(Mapa.CAMINHONETES) do
		prop("vila_caminhonete", CFrame.new(c[1], 0.2, c[2]) * CFrame.Angles(0, c[3], 0), pasta, "Caminhonete" .. i, 0.95)
	end
	-- pegadas na neve (Decal no chão, textura de tools/gerar_sons.py; id 0 = sem pegadas). A superfície do terreno é a
	-- altura da coluna + 2 (sonda real noite-terreno-sonda.json)
	local tex = Ids.imagens and Ids.imagens.pegadas or 0
	if tex and tex ~= 0 then
		for _, pg in ipairs(Mapa.pegadas()) do
			local p = Instance.new("Part")
			p.Name = "Pegadas"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
			p.Size = Vector3.new(2.4, 0.05, 4.6)
			p.CFrame = CFrame.new(pg[1], Terreno.coluna(pg[1], pg[2]) + 2.04, pg[2]) * CFrame.Angles(0, pg[3], 0)
			local d = Instance.new("Decal")
			d.Texture, d.Face, d.Transparency = "rbxassetid://" .. tex, Enum.NormalId.Top, 0.25
			d.Parent = p
			p.Parent = pasta
		end
	end
	return pasta
end

--- liga/desliga TODAS as luzes da vila (apagão do fim do capítulo; reinício da rodada)
function Vila.apagar(sim)
	Vila.apagado = sim
	for _, r in ipairs(Vila.luzes) do
		if r.luz then r.luz.Enabled = not sim end
		if r.neon then
			r.neon.Material = sim and Enum.Material.SmoothPlastic or (r.mat or Enum.Material.Neon)
			if sim then r.neon.Color = Color3.fromRGB(24, 24, 28) elseif r.cor then r.neon.Color = r.cor end
		end
	end
end

--- pisca as luzes perto de pos por dur s (evento de medo). Devolve o número de luzes afetadas.
--- NOITE-MEDO: op = { vermelho = bool (ficam vermelhas), morrer = s apagadas no fim, depois voltam }
function Vila.piscar(pos, raio, dur, agendar, op)
	op = op or {}
	local afetadas = {}
	for _, r in ipairs(Vila.postes) do
		if r.luz and r.pos and (r.pos - pos).Magnitude <= raio then table.insert(afetadas, r) end
	end
	local passos = math.floor(dur / 0.12)
	for k = 1, passos do
		agendar(k * 0.12, function()
			for _, r in ipairs(afetadas) do
				local liga = (k == passos and not op.morrer) or (k < passos and math.random() < 0.45)
				r.luz.Enabled = liga
				if op.vermelho then
					r.corLuz = r.corLuz or r.luz.Color
					r.luz.Color = Color3.fromRGB(255, 30, 24)
					if r.neon then r.neon.Color = Color3.fromRGB(255, 30, 24) end
				end
				if r.neon then r.neon.Material = liga and Enum.Material.Neon or Enum.Material.Glass end
			end
		end)
	end
	if op.morrer then
		agendar(dur + op.morrer, function()
			if Vila.apagado then return end
			for _, r in ipairs(afetadas) do
				r.luz.Enabled = true
				if r.corLuz then r.luz.Color = r.corLuz end
				if r.neon then r.neon.Material, r.neon.Color = r.mat or Enum.Material.Neon, r.cor or r.neon.Color end
			end
		end)
	end
	return #afetadas
end

--- NOITE-MEDO: caixinha de música (caixa, tampa aberta, bailarina) ou rádio velho (caixa, dial, antena) em Parts, no chão
function Vila.objeto(tipo, pos, pasta, i)
	local m = Instance.new("Model")
	m.Name = tipo .. i
	local base = CFrame.new(pos - Vector3.new(0, 0.55, 0)) * CFrame.Angles(0, i * 1.7, 0)
	local function p(tam, off, cor, mat, forma)
		local x = Instance.new("Part")
		x.Anchored, x.CanCollide, x.CanQuery, x.CanTouch, x.CastShadow = true, false, false, false, false
		x.Size, x.CFrame, x.Color, x.Material = tam, base * off, cor, mat or Enum.Material.Wood
		if forma then x.Shape = forma end
		x.Parent = m
		return x
	end
	if tipo == "CaixinhaMusica" then
		p(Vector3.new(1.2, 0.6, 0.9), CFrame.new(0, 0.3, 0), Color3.fromRGB(110, 30, 40))
		p(Vector3.new(1.2, 0.08, 0.9), CFrame.new(0, 0.95, 0.42) * CFrame.Angles(math.rad(-70), 0, 0), Color3.fromRGB(110, 30, 40))
		p(Vector3.new(0.12, 0.5, 0.12), CFrame.new(0, 0.85, 0), Color3.fromRGB(235, 225, 215), Enum.Material.SmoothPlastic)
		p(Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 1.15, 0), Color3.fromRGB(235, 225, 215), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	else
		p(Vector3.new(1.6, 1.0, 0.8), CFrame.new(0, 0.5, 0), Color3.fromRGB(70, 46, 32))
		p(Vector3.new(0.5, 0.5, 0.05), CFrame.new(-0.35, 0.55, -0.41), Color3.fromRGB(200, 170, 110), Enum.Material.SmoothPlastic)
		p(Vector3.new(0.06, 1.4, 0.06), CFrame.new(0.6, 1.6, 0) * CFrame.Angles(0, 0, 0.3), Color3.fromRGB(150, 150, 155), Enum.Material.Metal)
	end
	m:SetAttribute("Objeto", tipo)
	m.Parent = pasta
	return { modelo = m, pos = base.Position + Vector3.new(0, 0.6, 0) }
end

--- monta tudo -> resumo { casas, malhas, portas, esconderijos }
function Vila.construir(raiz, Modelos, Portas, Esconderijos)
	Vila.Modelos = Modelos
	Vila.luzes = {}
	local pasta = Instance.new("Folder")
	pasta.Name = "Vila"
	pasta.Parent = raiz
	local r = { casas = 0, malhas = 0, portas = 0, esconderijos = 0, construcoes = {} }
	for _, b in ipairs(Mapa.construcoes()) do
		local ok, c = pcall(Vila.casa, b, pasta, Modelos, Portas, Esconderijos)
		if ok then
			r.casas += 1
			if c.malha then r.malhas = r.malhas + 1 end
			r.portas += #c.portas
			r.esconderijos += #c.esconderijos
			r.construcoes[b.id] = c
		else
			warn("[Vila] " .. b.id .. ": " .. tostring(c))
			r.erro = (r.erro or "") .. b.id .. ": " .. tostring(c) .. "; "
		end
	end
	Vila.praca(pasta)
	Vila.ruas(pasta)
	-- bonecas quebradas em 3 casas
	local cons = Mapa.construcoes()
	for i, k in ipairs({ 2, 5, 8 }) do
		local pts = Mapa.pontosCasa(cons[k])
		local p = pts[(i * 3) % #pts + 1]
		if p then prop("vila_boneca", CFrame.new(p.pos - Vector3.new(0, 0.55, 0)) * CFrame.Angles(0, i * 2.1, 0), pasta, "Boneca") end
	end
	-- NOITE-MEDO: bonecos de neve nos quintais, caixinhas de música e rádios velhos nas casas
	Vila.bonecos, Vila.caixinhas, Vila.radios = {}, {}, {}
	for i, bo in ipairs(Mapa.BONECOS) do
		local m = prop("vila_boneco_neve", CFrame.new(bo[1], 0.4, bo[2]) * CFrame.Angles(0, bo[3], 0), pasta, "BonecoNeve" .. i, 0.6)
		if m then m:SetAttribute("Boneco", true) table.insert(Vila.bonecos, m) end
	end
	for i, k in ipairs({ 1, 4, 6, 9 }) do
		local pts = Mapa.pontosCasa(cons[k])
		local p = pts[(i * 5) % #pts + 1]
		if p then table.insert(Vila.caixinhas, Vila.objeto("CaixinhaMusica", p.pos, pasta, i)) end
	end
	for i, k in ipairs({ 2, 3, 7 }) do
		local pts = Mapa.pontosCasa(cons[k])
		local p = pts[(i * 7 + 2) % #pts + 1]
		if p then table.insert(Vila.radios, Vila.objeto("Radio", p.pos, pasta, i)) end
	end
	local pl = Mapa.SAGUAO.placa
	prop("vila_placa_vila", CFrame.new(pl[1], 0.3, pl[2]) * CFrame.Angles(0, pl[3], 0), pasta, "PlacaVila", 0.25)
	r.luzes = #Vila.luzes
	return r
end

return Vila

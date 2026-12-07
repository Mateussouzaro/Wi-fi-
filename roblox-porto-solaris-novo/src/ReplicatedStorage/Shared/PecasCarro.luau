-- Monta as peças da Oficina (Shared/Pecas) num clone de um carro do pacote, ainda no referencial do modelo
-- (origem = centro entre as quatro rodas, na altura do centro delas; frente = -Z; chão em y = -raio da roda).
-- O CarBuilder chama antes de pôr o carro na rua e o Livro antes de pôr o carro na foto girando, então o carro da
-- página é o mesmo da rua.
--
--   rodas      as malhas das rodas de outro carro, no lugar e no tamanho das rodas deste (Roda_FL ... Roda_RR)
--   aerofolio  asa feita de peças, na tampa do porta-malas (ou na ponta do teto, nos carros altos)
--   escape     ponteiras novas na traseira (as de fábrica ficam invisíveis), com um estalo de fogo ao tirar o pé
--   neon       luz embaixo do carro e o brilho dela no chão
--   suspensao  a carroceria (com tudo o que vai nela) desce; rodas, pinças e brilho do chão ficam onde estão
--
-- As peças novas ficam em Carroceria.Pecas (o CarBuilder solda tudo da carroceria à base; a pintura acha as que
-- vão na cor do carro pelo atributo "Pintura") e o brilho do chão em PecasChao.
--
-- O formato da carroceria vem só de caixas (as malhas dos carros não são baixáveis), então a altura da tampa do
-- porta-malas de cada carro foi medida nas peças da traseira (lanternas, tampa, aerofólio de fábrica) com
-- tools/medir_traseiras.py e está em ENCAIXE. As colunas da asa entram 0,4 na carroceria: um erro pequeno na
-- medida fica escondido.
local Shared = script.Parent
local CarCatalog = require(Shared.CarCatalog)
local CarGeometry = require(Shared.CarGeometry)
local CarPaint = require(Shared.CarPaint)
local Pecas = require(Shared.Pecas)
local Imagens = require(Shared.ImagensLivro)

local PecasCarro = {}

local WHEELS = { "FL", "FR", "RL", "RR" }

-- Por modelo: asa = { y = altura da tampa (ou do teto), z = centro da asa, teto = asa na ponta do teto };
-- traseira = z do para-choque traseiro quando a caixa da carroceria vai além dele;
-- esconderAsa = nomes (pedaços) do aerofólio de fábrica, que some quando o jogador põe outro.
PecasCarro.ENCAIXE = {
	["Superbo"] = { asa = { y = 3.1, z = 9.1 } },
	["Aurion B9"] = { asa = { y = 4.62, z = 8.3, teto = true } },
	["Pontis G8"] = { asa = { y = 3.2, z = 9.0 } },
	["Sora GT"] = { asa = { y = 2.4, z = 7.9 }, esconderAsa = { "TRD_Wing" } },
	["Kaiser Roadster"] = { asa = { y = 2.35, z = 7.4 } },
	["Trackhawk SRT"] = { asa = { y = 5.12, z = 8.6, teto = true } },
	["Mustero Mach"] = { asa = { y = 3.25, z = 9.0 }, esconderAsa = { "s550_spoiler" }, traseira = 9.98 },
	["Brava Hellstar"] = { asa = { y = 3.2, z = 9.3 } },
	["Brava Charger Wide"] = { asa = { y = 2.85, z = 8.5 } },
	["Vulpes GT-S"] = { asa = { y = 2.85, z = 6.6 } },
	["Cadenza V"] = { asa = { y = 2.92, z = 8.4 } },
	["Toro SUV"] = { asa = { y = 4.55, z = 7.2, teto = true } },
	["Mistral W16"] = { asa = { y = 2.3, z = 7.9 } },
}
-- Pedaços de nome dos escapamentos de fábrica (somem quando o jogador põe outro).
PecasCarro.ESCAPE_FABRICA = { "exh", "glushak", "muffler" }

-- Medidas das asas. altura: da tampa até a asa; corda: de frente a trás; angulo: graus (traseira para cima);
-- placa: altura das placas laterais (0 = sem); teto: altura quando a asa vai na ponta do teto.
PecasCarro.ASAS = {
	esportiva = { altura = 0.55, corda = 1.15, espessura = 0.12, angulo = 4, placa = 0, pintada = true, teto = 0.1 },
	corrida = { altura = 0.95, corda = 1.35, espessura = 0.14, angulo = 8, placa = 0.55, gurney = true, teto = 0.22 },
	pista = { altura = 1.35, corda = 1.6, espessura = 0.16, angulo = 12, placa = 0.85, flap = true, pescoco = true, teto = 0.38 },
	-- exclusiva (passe asa_cromo): a de pista, inteira cromada
	cromo = { altura = 1.35, corda = 1.6, espessura = 0.16, angulo = 12, placa = 0.85, flap = true, pescoco = true, teto = 0.38, cromo = true },
}
-- Acabamentos das peças exclusivas (cor, material, reflexo). Dado para afinar olhando o jogo.
PecasCarro.CROMO = { cor = Color3.fromRGB(225, 230, 238), material = Enum.Material.Metal, reflexo = 0.55 }
PecasCarro.RODAS_OURO = { cor = Color3.fromRGB(255, 196, 60), material = Enum.Material.Metal, reflexo = 0.35 }
-- Neon arco-íris (NeonArcoiris.client): volta = segundos para passar por todas as cores; hz = trocas de cor por
-- segundo em cada nível de gráficos (atributo "Graficos"); só carros até o alcance dos efeitos do nível.
PecasCarro.ARCOIRIS = { volta = 4, hz = { alto = 10, medio = 10, baixo = 4 } }
PecasCarro.ESCAPES = {
	duplo = { diametro = 0.46, cor = Color3.fromRGB(205, 208, 214) },
	quadruplo = { diametro = 0.38, cor = Color3.fromRGB(205, 208, 214) },
	central = { diametro = 0.6, cor = Color3.fromRGB(122, 112, 168) }, -- titânio queimado
}

local CARBONO = Color3.fromRGB(30, 30, 34)
local ALUMINIO = Color3.fromRGB(46, 46, 52)
local FURO = Color3.fromRGB(14, 12, 12)
local GIRA_X = CFrame.Angles(0, math.rad(90), 0) -- cilindro (eixo X) deitado ao longo de Z

local function peca(pasta: Instance, nome: string, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material, cilindro: boolean?): Part
	local p = Instance.new("Part")
	p.Name = nome
	if cilindro then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Size = tamanho
	p.CFrame = cf
	p.Color = cor
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = pasta
	return p
end

local function carbono(p: BasePart)
	local img = Imagens.peca_carbono
	if not img then
		return
	end
	for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
		local t = Instance.new("Texture")
		t.Texture = img
		t.Face = face
		t.StudsPerTileU = 0.8
		t.StudsPerTileV = 0.8
		t.Transparency = 0.15
		t.Parent = p
	end
end

-- As pastas das peças novas (criadas na primeira peça).
local function pastas(model: Model): (Instance?, Instance)
	local carroceria = model:FindFirstChild("Carroceria")
	local pasta = carroceria and carroceria:FindFirstChild("Pecas")
	if carroceria and not pasta then
		pasta = Instance.new("Folder")
		pasta.Name = "Pecas"
		pasta.Parent = carroceria
	end
	local chao = model:FindFirstChild("PecasChao")
	if not chao then
		chao = Instance.new("Folder")
		chao.Name = "PecasChao"
		chao.Parent = model
	end
	return pasta, chao
end

local function nomeTem(nome: string, pedacos: { string }): boolean
	local n = string.lower(nome)
	for _, s in pedacos do
		if string.find(n, string.lower(s), 1, true) then
			return true
		end
	end
	return false
end

-- Deixa invisíveis as peças da carroceria com esses pedaços de nome (o aerofólio ou o escape de fábrica).
local function esconder(carroceria: Instance, pedacos: { string }?)
	if not pedacos then
		return
	end
	for _, d in carroceria:GetDescendants() do
		if d:IsA("BasePart") and nomeTem(d.Name, pedacos) then
			d.Transparency = 1
			for _, c in d:GetChildren() do
				if c:IsA("Decal") or c:IsA("Texture") then
					c.Transparency = 1
				end
			end
		end
	end
end

-- Cor de fábrica do carro (a primeira peça marcada para pintura), para a asa pintada.
local function corDoCarro(model: Model): Color3
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Pintura") then
			return d.Color
		end
	end
	return Color3.fromRGB(200, 200, 205)
end

-- ===== rodas =====
local function escalar(b: BasePart, de: Vector3, para: Vector3, s: number)
	local rel = CFrame.new(de):ToObjectSpace(b.CFrame)
	b.CFrame = CFrame.new(para) * (rel - rel.Position + rel.Position * s)
	b.Size = b.Size * s
	for _, c in b:GetChildren() do
		if c:IsA("SpecialMesh") then
			c.Scale = c.Scale * s
			c.Offset = c.Offset * s
		end
	end
end

-- Rodas de ouro (passe rodas_ouro): os aros do próprio carro ficam dourados. Sem aros achados (TemAro), as peças
-- das rodas que não são pneu. Os aros dourados perdem a marca "Aro": a pintura dos aros não os repinta.
function PecasCarro.rodasOuro(model: Model): number
	local o, n = PecasCarro.RODAS_OURO, 0
	local temAro = model:GetAttribute("TemAro") == true
	for _, tag in WHEELS do
		local roda = model:FindFirstChild("Roda_" .. tag)
		for _, b in (roda and roda:GetDescendants() or {}) do
			local aro = false
			if b:IsA("BasePart") then
				if temAro then
					aro = b:GetAttribute("Aro") == true
				else
					aro = b.Material ~= Enum.Material.Rubber and b.Material ~= Enum.Material.Fabric
				end
			end
			if aro then
				b.Color, b.Material, b.Reflectance = o.cor, o.material, o.reflexo
				b:SetAttribute("Aro", nil)
				b:SetAttribute("AroOuro", true)
				n += 1
			end
		end
	end
	model:SetAttribute("Rodas", "ouro")
	return n
end

function PecasCarro.trocarRodas(model: Model, def, fonteId: string): boolean
	if fonteId == "ouro" then
		return PecasCarro.rodasOuro(model) > 0
	end
	local fonte = CarCatalog.byId[fonteId]
	local tplF = fonte and CarPaint.template(fonte)
	local geoA, geoF = CarGeometry[def.model], fonte and CarGeometry[fonte.model]
	if not tplF or not geoA or not geoF then
		return false
	end
	local aros = 0
	for _, tag in WHEELS do
		local alvo, origem = model:FindFirstChild("Roda_" .. tag), tplF:FindFirstChild("Roda_" .. tag)
		local wa, wf = geoA.wheels[tag], geoF.wheels[tag]
		if alvo and origem and wa and wf then
			alvo:ClearAllChildren()
			local s = wa.radius / wf.radius
			for _, c in origem:GetChildren() do
				local novo = c:Clone()
				local partes = novo:GetDescendants()
				table.insert(partes, novo)
				for _, b in partes do
					if b:IsA("BasePart") then
						escalar(b, wf.pos, wa.pos, s)
						if b:GetAttribute("Aro") then
							aros += 1
						end
					end
				end
				novo.Parent = alvo
			end
		end
	end
	model:SetAttribute("TemAro", aros > 0)
	model:SetAttribute("Rodas", fonteId)
	return true
end

-- ===== aerofólio =====
function PecasCarro.asa(model: Model, def, estilo: string): Model?
	local geo, enc, m = CarGeometry[def.model], PecasCarro.ENCAIXE[def.model], PecasCarro.ASAS[estilo]
	local carroceria = model:FindFirstChild("Carroceria")
	if not geo or not enc or not m or not carroceria then
		return nil
	end
	esconder(carroceria, enc.esconderAsa)
	local asa = Instance.new("Model")
	asa.Name = "Aerofolio"
	asa.Parent = (pastas(model))
	local track = math.abs(geo.wheels.RL.pos.X)
	local base, zc = enc.asa.y, enc.asa.z
	local naTampa = not enc.asa.teto
	local altura = naTampa and m.altura or m.teto
	local envergadura = naTampa and (2 * track + (m.pintada and -0.3 or 0.2)) or (2 * track - 0.9)
	local cor = m.pintada and corDoCarro(model) or CARBONO
	local material = Enum.Material.SmoothPlastic
	if not naTampa then
		-- passa um pouco da ponta do teto
		zc += m.corda * 0.25
	end
	local yAsa = base + altura
	local plano = CFrame.new(0, yAsa, zc) * CFrame.Angles(math.rad(-m.angulo), 0, 0)

	local p = peca(asa, "Asa", Vector3.new(envergadura, m.espessura, m.corda), plano, cor, material)
	local bico = peca(asa, "AsaBico", Vector3.new(envergadura, m.espessura, m.espessura), plano * CFrame.new(0, 0, -m.corda / 2), cor, material, true)
	if m.pintada then
		p:SetAttribute("Pintura", true)
		bico:SetAttribute("Pintura", true)
	else
		carbono(p)
	end
	if m.gurney then
		peca(asa, "Gurney", Vector3.new(envergadura, 0.1, 0.05), plano * CFrame.new(0, m.espessura / 2 + 0.05, m.corda / 2 - 0.03), CARBONO, Enum.Material.SmoothPlastic)
	end
	if m.flap then
		local flap = plano * CFrame.new(0, 0.2, m.corda * 0.5) * CFrame.Angles(math.rad(-14), 0, 0)
		carbono(peca(asa, "Flap", Vector3.new(envergadura, 0.08, m.corda * 0.45), flap, CARBONO, Enum.Material.SmoothPlastic))
	end
	if m.placa > 0 then
		for _, lado in { -1, 1 } do
			local cf = plano * CFrame.new(lado * (envergadura / 2 + 0.04), m.flap and 0.02 or -0.06, 0.05)
			peca(asa, "Placa", Vector3.new(0.08, m.placa, m.corda + 0.35), cf, CARBONO, Enum.Material.SmoothPlastic)
		end
	end
	-- colunas: entram 0,4 na carroceria (ou no teto)
	local xColuna = naTampa and track * 0.42 or track * 0.3
	for _, lado in { -1, 1 } do
		local baixo = base - 0.4
		if m.pescoco and naTampa then
			-- "pescoço de cisne": sobe por trás e segura a asa por cima
			local topo = yAsa + 0.3
			peca(asa, "Coluna", Vector3.new(0.12, topo - baixo, 0.5), CFrame.new(lado * xColuna, (baixo + topo) / 2, zc + 0.45), ALUMINIO, Enum.Material.Metal)
			peca(asa, "Gancho", Vector3.new(0.12, 0.1, 0.75), CFrame.new(lado * xColuna, topo - 0.05, zc + 0.15), ALUMINIO, Enum.Material.Metal)
			peca(asa, "Gancho", Vector3.new(0.12, 0.24, 0.12), CFrame.new(lado * xColuna, yAsa + 0.15, zc - 0.17), ALUMINIO, Enum.Material.Metal)
		else
			local c = peca(asa, "Coluna", Vector3.new(m.pintada and 0.14 or 0.12, yAsa - baixo, 0.45), CFrame.new(lado * xColuna, (baixo + yAsa) / 2, zc + 0.05), m.pintada and cor or ALUMINIO, m.pintada and Enum.Material.SmoothPlastic or Enum.Material.Metal)
			if m.pintada then
				c:SetAttribute("Pintura", true)
			end
		end
	end
	if m.cromo then
		local k = PecasCarro.CROMO
		for _, d in asa:GetDescendants() do
			if d:IsA("Texture") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Color, d.Material, d.Reflectance = k.cor, k.material, k.reflexo
			end
		end
		asa:SetAttribute("Cromada", true)
	end
	return asa
end

-- ===== escapamento =====
function PecasCarro.escape(model: Model, def, estilo: string): Model?
	local geo, m, o = CarGeometry[def.model], PecasCarro.ESCAPES[estilo], Pecas.opcoes.escape[estilo]
	local carroceria = model:FindFirstChild("Carroceria")
	if not geo or not m or not o or not carroceria then
		return nil
	end
	esconder(carroceria, PecasCarro.ESCAPE_FABRICA)
	local enc = PecasCarro.ENCAIXE[def.model] or {}
	local esc = Instance.new("Model")
	esc.Name = "Escapamento"
	esc.Parent = (pastas(model))
	local track = math.abs(geo.wheels.RL.pos.X)
	local fim = enc.traseira or geo.hi.Z
	local y = geo.lo.Y + 0.55
	local xs = {}
	if o.central then
		xs = { -0.34, 0.34 }
	elseif o.saidas == 4 then
		local x = track * 0.62
		xs = { -x - 0.22, -x + 0.22, x - 0.22, x + 0.22 }
	else
		xs = { -track * 0.62, track * 0.62 }
	end
	local d = m.diametro
	local cano = fim - geo.wheels.RL.pos.Z
	for i, x in xs do
		local ponta = CFrame.new(x, y, fim - 0.3) * GIRA_X
		peca(esc, "Ponteira", Vector3.new(0.7, d, d), ponta, m.cor, Enum.Material.Metal, true).Reflectance = 0.25
		-- o X da ponteira aponta para a frente do carro: -X é a boca, atrás
		local furo = peca(esc, "Furo", Vector3.new(0.72, d * 0.74, d * 0.74), ponta * CFrame.new(-0.01, 0, 0), FURO, Enum.Material.SmoothPlastic, true)
		peca(esc, "Cano", Vector3.new(cano, d * 0.55, d * 0.55), CFrame.new(x, y + 0.04, (fim - 0.6 + geo.wheels.RL.pos.Z) / 2) * GIRA_X, ALUMINIO, Enum.Material.Metal, true)
		-- estalo: o DriveController solta umas chamas daqui quando o motorista tira o pé em alta velocidade
		local a = Instance.new("Attachment")
		a.Name = "Saida" .. i
		a.CFrame = CFrame.new(-0.36, 0, 0)
		a.Parent = furo
		local fogo = Instance.new("ParticleEmitter")
		fogo.Name = "Estalo"
		fogo.Enabled = false
		fogo.Texture = "rbxasset://textures/particles/fire_main.dds"
		fogo.Color = ColorSequence.new(Color3.fromRGB(120, 170, 255), Color3.fromRGB(255, 140, 40))
		fogo.LightEmission = 1
		fogo.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, d * 1.1), NumberSequenceKeypoint.new(1, 0) })
		fogo.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		fogo.Lifetime = NumberRange.new(0.08, 0.16)
		fogo.Speed = NumberRange.new(9, 15)
		fogo.SpreadAngle = Vector2.new(8, 8)
		fogo.EmissionDirection = Enum.NormalId.Left -- -X: para trás do carro
		fogo.Parent = a
	end
	return esc
end

-- ===== neon =====
-- O neon de uma opção da Oficina (Pecas, categoria neon).
function PecasCarro.neon(model: Model, def, corId: string): Model?
	local o = Pecas.opcoes.neon[corId]
	if not o then
		return nil
	end
	local neon = PecasCarro.luzNeon(model, def, o.cor)
	if neon and o.arcoiris then
		model:SetAttribute("Arcoiris", true) -- NeonArcoiris.client troca a cor
	end
	return neon
end

-- Cor do neon arco-íris no tempo t (segundos): dá a volta nas cores em ARCOIRIS.volta segundos.
function PecasCarro.corArcoiris(t: number): Color3
	local v = PecasCarro.ARCOIRIS.volta
	return Color3.fromHSV((t % v) / v, 1, 1)
end

-- Trocas de cor por segundo do arco-íris no nível de gráficos (outro valor = o de "medio").
function PecasCarro.hzArcoiris(nivel: any): number
	local hz = PecasCarro.ARCOIRIS.hz
	return hz[nivel] or hz.medio
end

-- As peças do neon de um carro montado que o arco-íris pinta: barras (Color), brilho no chão (Decal.Color3) e luz.
function PecasCarro.partesNeon(model: Model): { Instance }
	local out = {}
	local carroceria = model:FindFirstChild("Carroceria")
	local pasta = carroceria and carroceria:FindFirstChild("Pecas")
	local neon = pasta and pasta:FindFirstChild("Neon")
	for _, b in (neon and neon:GetChildren() or {}) do
		if b:IsA("BasePart") then
			table.insert(out, b)
		end
	end
	local chao = model:FindFirstChild("PecasChao")
	local brilho = chao and chao:FindFirstChild("BrilhoNeon")
	for _, d in (brilho and brilho:GetChildren() or {}) do
		if d:IsA("Decal") or d:IsA("PointLight") then
			table.insert(out, d)
		end
	end
	return out
end

-- Pinta as peças de partesNeon com a cor.
function PecasCarro.pintarNeon(partes: { Instance }, cor: Color3)
	for _, d in partes do
		if d:IsA("Decal") then
			d.Color3 = cor
		else
			(d :: any).Color = cor
		end
	end
end

-- Barras de neon embaixo do carro, na cor dada, e o brilho delas no chão (também o neon de fábrica das Edições
-- VIP, CarCatalog.vip[].neonCor).
function PecasCarro.luzNeon(model: Model, def, cor: Color3): Model?
	local geo = CarGeometry[def.model]
	local carroceria = model:FindFirstChild("Carroceria")
	if not geo or not carroceria then
		return nil
	end
	local o = { cor = cor }
	local neon = Instance.new("Model")
	neon.Name = "Neon"
	local pasta, chao = pastas(model)
	neon.Parent = pasta
	local track = math.abs(geo.wheels.RL.pos.X)
	local zf, zt = geo.wheels.FL.pos.Z, geo.wheels.RL.pos.Z
	local y = geo.lo.Y + 0.05
	-- barras embaixo das soleiras e na frente/atrás, entre as rodas
	for _, lado in { -1, 1 } do
		peca(neon, "Barra", Vector3.new(0.14, 0.08, (zt - zf) * 0.62), CFrame.new(lado * (track - 0.95), y, (zf + zt) / 2), o.cor, Enum.Material.Neon)
	end
	for _, z in { zf + 1.6, zt - 1.6 } do
		peca(neon, "Barra", Vector3.new(2 * (track - 1.3), 0.08, 0.14), CFrame.new(0, y, z), o.cor, Enum.Material.Neon)
	end
	-- o brilho no chão (não desce com a suspensão: fica em PecasChao)
	local brilho = peca(chao, "BrilhoNeon", Vector3.new(2 * track + 4.5, 0.05, (geo.hi.Z - geo.lo.Z) * 1.15), CFrame.new(0, -geo.radius + 0.06, (geo.lo.Z + geo.hi.Z) / 2), o.cor, Enum.Material.SmoothPlastic)
	brilho.Transparency = 1
	brilho.CastShadow = false
	if Imagens.peca_neon then
		local dec = Instance.new("Decal")
		dec.Texture = Imagens.peca_neon
		dec.Face = Enum.NormalId.Top
		dec.Color3 = o.cor
		dec.Transparency = 0.2
		dec.Parent = brilho
	end
	local luz = Instance.new("PointLight")
	luz.Color = o.cor
	luz.Range = 12
	luz.Brightness = 1.6
	luz.Shadows = false
	luz.Parent = brilho
	return neon
end

-- ===== suspensão =====
-- Quanto a carroceria desce: uma fração da altura livre (chão até o ponto mais baixo), nunca encostando no chão.
function PecasCarro.descida(def, id: string?): number
	local geo, o = CarGeometry[def.model], id and Pecas.opcoes.suspensao[id]
	if not geo or not o then
		return 0
	end
	local livre = geo.radius + geo.lo.Y
	return math.max(0, livre * o.desce)
end

local function descer(model: Model, d: number)
	local carroceria = model:FindFirstChild("Carroceria")
	if d <= 0 or not carroceria then
		return
	end
	local delta = Vector3.new(0, -d, 0)
	for _, b in carroceria:GetDescendants() do
		if b:IsA("BasePart") then
			b.CFrame = b.CFrame + delta
		end
	end
	model:SetAttribute("Descida", d)
end

-- Põe no clone do modelo todas as peças instaladas (usando = { categoria = opção }, como em Pecas.limpar) e,
-- sem neon instalado, o neon de fábrica do carro (def.neonCor, as Edições VIP).
function PecasCarro.aplicar(model: Model, def, usando: any)
	local limpo = Pecas.limpar(def, usando)
	local neonFabrica = limpo.neon == nil and def.neonCor or nil
	local carroceria = model:FindFirstChild("Carroceria")
	if not carroceria or not CarGeometry[def.model] or (next(limpo) == nil and not neonFabrica) then
		return
	end
	pastas(model)
	if limpo.rodas then
		PecasCarro.trocarRodas(model, def, limpo.rodas)
	end
	if limpo.aerofolio then
		PecasCarro.asa(model, def, limpo.aerofolio)
	end
	if limpo.escape then
		PecasCarro.escape(model, def, limpo.escape)
	end
	if limpo.neon then
		PecasCarro.neon(model, def, limpo.neon)
	elseif neonFabrica then
		PecasCarro.luzNeon(model, def, neonFabrica)
	end
	descer(model, PecasCarro.descida(def, limpo.suspensao))
end

return PecasCarro

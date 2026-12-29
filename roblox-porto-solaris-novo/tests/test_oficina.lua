-- Oficina: catálogo de peças, regras de compra (ShopService.peca), save (PlayerData) e as peças montadas nos 13
-- carros (PecasCarro via CarBuilder): asa em cima da tampa, ponteiras na traseira, neon e brilho no chão,
-- suspensão sem raspar, rodas de outro carro no lugar e no tamanho certos, velocidade/força no assento.
-- node tests/run_t.js tests/test_oficina.lua   (depois de: python3 tests/luau2lua.py src tests/_lua && python3 tests/fixture_carros.py)
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local ss = game:GetService("ServerStorage")
local shared = Instance.new("Folder")
shared.Name = "Shared"
shared.Parent = rs
for _, n in ipairs({ "Palette", "CarCatalog", "CarPaint", "CarGeometry", "ImagensLivro", "Pecas", "PecasCarro", "Aparencia", "LojaRobux", "IdsRobux" }) do
	MODULE(shared, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
local models = Instance.new("Folder")
models.Name = "CarModels"
models.Parent = rs
dofile(L .. "carmodels.lua")(models)
local mods = Instance.new("Folder")
mods.Name = "Modules"
mods.Parent = ss
for _, n in ipairs({ "CarBuilder", "PlayerData", "ShopService" }) do
	MODULE(mods, n, L .. "ServerStorage/Modules/" .. n .. ".lua")
end

local fails, checks = 0, 0
local function check(cond, msg)
	checks = checks + 1
	if not cond then
		fails = fails + 1
		print("FAIL", msg)
	end
end
local function near(a, b, eps) return math.abs(a - b) <= (eps or 0.05) end

local CarCatalog = require(shared.CarCatalog)
local CarGeometry = require(shared.CarGeometry)
local Palette = require(shared.Palette)
local Pecas = require(shared.Pecas)
local PecasCarro = require(shared.PecasCarro)
local CarBuilder = require(mods.CarBuilder)
local PlayerData = require(mods.PlayerData)
local ShopService = require(mods.ShopService)

local function partes(x)
	local t = {}
	for _, d in ipairs(x:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(t, d) end
	end
	return t
end
local function caixaY(ps, origem)
	local lo, hi = math.huge, -math.huge
	for _, p in ipairs(ps) do
		local y = p.Position.Y - origem.Y
		lo = math.min(lo, y - p.Size.Y / 2)
		hi = math.max(hi, y + p.Size.Y / 2)
	end
	return lo, hi
end

-- ===== catálogo =====
do
	local vistas = {}
	for _, cat in ipairs(Pecas.categorias) do
		check(not vistas[cat.id], "categoria repetida " .. cat.id)
		vistas[cat.id] = true
		check(#cat.opcoes > 0 and cat.nome ~= "" and cat.dica ~= nil, "categoria completa: " .. cat.id)
		local ids = {}
		for _, o in ipairs(cat.opcoes) do
			check(not ids[o.id] and o.id ~= Pecas.ORIGINAL, "opção única e diferente de 'original': " .. cat.id .. ":" .. o.id)
			ids[o.id] = true
			if o.passe then
				check(o.preco == nil and Pecas.passe(cat.id, o.id) == o.passe, "exclusiva sem preço em Solaris$: " .. cat.id .. ":" .. o.id)
			else
				check(type(o.preco) == "number" and o.preco > 0 and o.preco % 100 == 0, "preço em centenas: " .. cat.id .. ":" .. o.id)
			end
		end
	end
	for _, c in ipairs({ "rodas", "aerofolio", "suspensao", "neon", "escape", "motor", "turbo" }) do
		check(vistas[c], "tem a categoria " .. c)
	end
	check(#Pecas.porId.rodas.opcoes == #CarCatalog.list + 1, "rodas de cada um dos 13 carros + as de ouro")
	check(Pecas.opcoes.rodas.solaris_gt.preco == 1500 and Pecas.opcoes.rodas.mistral_w16.preco == 6500, "rodas: 1.500 (Superbo) a 6.500 (Mistral)")
	local def = CarCatalog.byId.solaris_gt
	check(Pecas.opcao(def, "rodas", "solaris_gt") == nil, "as rodas do próprio carro são a original")
	check(Pecas.opcao(def, "rodas", "vento_s") ~= nil, "rodas de outro carro existem")
	check(Pecas.opcao(def, "motor", "estagio9") == nil and Pecas.opcao(def, "nitro", "x") == nil and Pecas.opcao(def, 5, {}) == nil, "peça inexistente é nil")
	-- desempenho: motor e turbo multiplicam, o resto não mexe
	local v0, f0 = Pecas.desempenho(def, {})
	check(v0 == def.topSpeed and f0 == def.torque, "sem peças: desempenho de fábrica")
	local v1, f1 = Pecas.desempenho(def, { motor = "estagio3", turbo = "biturbo", neon = "azul", aerofolio = "pista" })
	check(v1 == math.floor(def.topSpeed * 1.12 * 1.06 + 0.5) and f1 == math.floor(def.torque * 1.25 * 1.25 + 0.5), "estágio 3 + biturbo: " .. v1 .. " / " .. f1)
	local v2 = Pecas.desempenho(def, { motor = "foguete" })
	check(v2 == def.topSpeed, "motor inexistente não muda nada")
	-- cada nível de motor e turbo é melhor que o anterior e mais caro
	for _, c in ipairs({ "motor", "turbo" }) do
		local ops = Pecas.porId[c].opcoes
		for i = 2, #ops do
			check(ops[i].vel > ops[i - 1].vel and ops[i].forca > ops[i - 1].forca and ops[i].preco > ops[i - 1].preco, c .. " sobe de nível: " .. ops[i].id)
		end
	end
	-- toda asa, escape e neon do catálogo tem medida para montar
	for _, o in ipairs(Pecas.porId.aerofolio.opcoes) do check(PecasCarro.ASAS[o.id] ~= nil, "medidas da asa " .. o.id) end
	for _, o in ipairs(Pecas.porId.escape.opcoes) do check(PecasCarro.ESCAPES[o.id] ~= nil, "medidas do escape " .. o.id) end
	for _, o in ipairs(Pecas.porId.neon.opcoes) do check(o.cor ~= nil, "cor do neon " .. o.id) end
	for _, d in ipairs(CarCatalog.list) do check(PecasCarro.ENCAIXE[d.model] ~= nil, "encaixe medido: " .. d.model) end
end

-- ===== save: só peças que existem, instaladas só se compradas =====
do
	local salvo = {
		money = 100, owned = { solaris_gt = true, vento_s = true }, selected = "solaris_gt", custom = {},
		pecas = {
			solaris_gt = {
				compradas = { ["aerofolio:pista"] = true, ["motor:estagio1"] = true, ["motor:estagio99"] = true, ["rodas:solaris_gt"] = true, lixo = true, [5] = true },
				usando = { aerofolio = "pista", motor = "estagio2", turbo = "turbo", rodas = "vento_s" },
			},
			carro_que_nao_existe = { compradas = { ["motor:estagio1"] = true }, usando = { motor = "estagio1" } },
			vento_s = "lixo",
		},
	}
	local d = PlayerData.reconcile(salvo)
	local p = d.pecas.solaris_gt
	check(p.compradas["aerofolio:pista"] and p.compradas["motor:estagio1"], "peças compradas continuam")
	check(not p.compradas["motor:estagio99"] and not p.compradas["rodas:solaris_gt"] and not p.compradas.lixo, "peças inválidas somem do save")
	check(p.usando.aerofolio == "pista", "peça comprada continua instalada")
	check(p.usando.motor == nil and p.usando.turbo == nil and p.usando.rodas == nil, "peça instalada sem compra não vale")
	check(d.pecas.carro_que_nao_existe == nil, "carro que não existe some")
	check(d.pecas.vento_s and next(d.pecas.vento_s.usando) == nil, "save estragado vira vazio")
	check(next(PlayerData.reconcile(nil).pecas) == nil, "jogador novo sem peças")
end

-- ===== loja: comprar, trocar, voltar à original =====
do
	local data = { money = 20000, owned = { solaris_gt = true }, selected = "solaris_gt", custom = {}, pecas = {} }
	PlayerData.get = function() return data end
	local avisos = 0
	PlayerData.notify = function() avisos = avisos + 1 end
	local ok, msg = ShopService.peca({}, "vento_s", "aerofolio", "pista")
	check(ok == false and data.money == 20000, "não instala em carro que não tem: " .. msg)
	ok = ShopService.peca({}, "solaris_gt", "nitro", "x")
	check(ok == false and data.money == 20000, "categoria inválida")
	ok = ShopService.peca({}, "solaris_gt", "aerofolio", "foguete")
	check(ok == false and data.money == 20000, "opção inválida")
	ok, msg = ShopService.peca({}, "solaris_gt", "aerofolio", "pista")
	check(ok and data.money == 11000 and data.pecas.solaris_gt.usando.aerofolio == "pista" and avisos == 1, "compra e instala a asa de pista: " .. msg)
	ok = ShopService.peca({}, "solaris_gt", "aerofolio", "pista")
	check(ok == false and data.money == 11000, "a mesma peça de novo não cobra")
	ok = ShopService.peca({}, "solaris_gt", "aerofolio", "esportiva")
	check(ok and data.money == 8500 and data.pecas.solaris_gt.usando.aerofolio == "esportiva", "troca por outra asa (compra)")
	ok, msg = ShopService.peca({}, "solaris_gt", "aerofolio", "pista")
	check(ok and data.money == 8500 and data.pecas.solaris_gt.usando.aerofolio == "pista", "volta para a asa já comprada sem pagar: " .. msg)
	ok = ShopService.peca({}, "solaris_gt", "aerofolio", Pecas.ORIGINAL)
	check(ok and data.pecas.solaris_gt.usando.aerofolio == nil and data.money == 8500, "volta à original de graça")
	ok = ShopService.peca({}, "solaris_gt", "aerofolio", Pecas.ORIGINAL)
	check(ok == false, "já está na original")
	ok = ShopService.peca({}, "solaris_gt", "rodas", "vento_s")
	check(ok and data.pecas.solaris_gt.usando.rodas == "vento_s", "rodas do Mustero Mach no Superbo")
	ok = ShopService.peca({}, "solaris_gt", "rodas", "solaris_gt")
	check(ok and data.pecas.solaris_gt.usando.rodas == nil, "escolher as próprias rodas = voltar à original")
	ok, msg = ShopService.peca({}, "solaris_gt", "neon", "roxo")
	check(ok and msg == "Comprou Neon roxo! Já está no carro.", "o recado diz que é neon, não só a cor: " .. msg)
	ok, msg = ShopService.peca({}, "solaris_gt", "aerofolio", "esportiva")
	check(ok and msg == "Pronto: Asa esportiva no carro.", "peça já comprada: Pronto: " .. msg)
	local antes = data.money
	ok, msg = ShopService.peca({}, "solaris_gt", "motor", "estagio3")
	check(ok == false and data.money == antes and data.pecas.solaris_gt.usando.motor == nil, "sem dinheiro não compra: " .. msg)
	PlayerData.get = function() return nil end
	ok = ShopService.peca({}, "solaris_gt", "motor", "estagio1")
	check(ok == false, "dados carregando")
end

-- ===== as peças montadas em cada carro =====
local function montar(def, usando, custom)
	local cf = CFrame.new(0, 10, 0)
	local model, seat = CarBuilder.build(def, cf, custom, usando)
	return model, seat, (cf * CFrame.new(0, -0.3, 0)).Position
end

local TUDO = { aerofolio = "corrida", escape = "quadruplo", neon = "azul", suspensao = "regua", motor = "estagio2", turbo = "turbo" }
for i, def in ipairs(CarCatalog.list) do
	local tag = " [" .. def.name .. "]"
	local geo, enc = CarGeometry[def.model], PecasCarro.ENCAIXE[def.model]
	local outro = CarCatalog.list[(i % #CarCatalog.list) + 1]
	local usando = {}
	for k, v in pairs(TUDO) do usando[k] = v end
	usando.rodas = outro.id
	local model, seat, O = montar(def, usando)
	local d = PecasCarro.descida(def, "regua")
	local livre = geo.radius + geo.lo.Y
	check(d > 0 and near(d, livre * 0.8, 1e-6), "suspensão na régua desce 80% da altura livre" .. tag)
	check(near(model:GetAttribute("Descida"), d, 1e-6), "carroceria desceu" .. tag)
	-- desempenho no assento
	local v, f = Pecas.desempenho(def, usando)
	check(seat:GetAttribute("TopSpeed") == v and seat:GetAttribute("Torque") == f and v > def.topSpeed, "velocidade e força das peças no assento" .. tag)
	-- tudo soldado à base, nada ancorado, nada colide
	local base = model.Base
	local pecas = model.Carroceria:FindFirstChild("Pecas")
	check(pecas ~= nil, "pasta das peças" .. tag)
	for _, p in ipairs(partes(pecas)) do
		local wc = p:FindFirstChildOfClass("WeldConstraint")
		check(wc and wc.Part0 == base and not p.Anchored and not p.CanCollide and not p.CanQuery and p.Massless, "peça soldada à base: " .. p.Name .. tag)
	end
	-- aerofólio: acima da tampa (ou do teto), dentro da largura, perto da traseira
	local asa = pecas:FindFirstChild("Aerofolio")
	local plano = asa and asa:FindFirstChild("Asa")
	check(plano ~= nil, "aerofólio montado" .. tag)
	local m = PecasCarro.ASAS.corrida
	local altura = enc.asa.teto and m.teto or m.altura
	local yAsa = plano.Position.Y - O.Y + d
	check(near(yAsa, enc.asa.y + altura, 1e-6), "asa na altura medida" .. tag)
	check(yAsa - m.espessura > enc.asa.y, "asa acima da tampa" .. tag)
	check(yAsa < geo.hi.Y + 0.6, "asa não fica mais alta que o teto + 0,6" .. tag)
	local _, topoAsa = caixaY(partes(asa), O)
	check(topoAsa + d < geo.hi.Y + 1.0, "asa inteira abaixo do teto + 1" .. tag)
	for _, p in ipairs(partes(asa)) do
		local rel = p.Position - O
		check(math.abs(rel.X) + 0.05 < math.max(-geo.lo.X, geo.hi.X), "asa dentro da largura: " .. p.Name .. tag)
		check(rel.Z > geo.wheels.RL.pos.Z - 1.5 and rel.Z < geo.hi.Z + 1.2, "asa na traseira: " .. p.Name .. tag)
	end
	for _, c in ipairs(asa:GetChildren()) do
		if c.Name == "Coluna" then
			local lo = caixaY({ c }, O)
			check(lo + d <= enc.asa.y - 0.35, "coluna entra na carroceria" .. tag)
		end
	end
	-- escapamento: 4 ponteiras na traseira, acima do chão; o de fábrica some
	local esc = pecas:FindFirstChild("Escapamento")
	local pontas = {}
	for _, c in ipairs(esc:GetChildren()) do if c.Name == "Ponteira" then table.insert(pontas, c) end end
	check(#pontas == 4, "quatro ponteiras" .. tag)
	local fim = enc.traseira or geo.hi.Z
	for _, p in ipairs(pontas) do
		local traseira = p.Position.Z - O.Z + p.Size.X / 2
		check(near(traseira, fim - 0.3 + 0.35, 1e-6), "ponteira sai no para-choque" .. tag)
		check(p.Position.Y - O.Y - p.Size.Y / 2 > -geo.radius + 0.1, "ponteira acima do chão" .. tag)
		check(math.abs(p.Position.X - O.X) < math.abs(geo.wheels.RL.pos.X), "ponteira entre as rodas" .. tag)
	end
	local estalos = 0
	for _, x in ipairs(esc:GetDescendants()) do
		if x.ClassName == "ParticleEmitter" and x.Name == "Estalo" then
			estalos = estalos + 1
			check(x.Enabled == false, "o fogo só sai quando o motorista solta o acelerador")
		end
	end
	check(estalos == 4, "um estalo por ponteira" .. tag)
	for _, p in ipairs(partes(model.Carroceria)) do
		local n = string.lower(p.Name)
		if (n:find("exh", 1, true) or n:find("glushak", 1, true)) then
			check(p.Transparency == 1, "escape de fábrica escondido: " .. p.Name .. tag)
		end
	end
	-- neon: barras embaixo, acima do chão; o brilho fica no chão e não desce
	local neon = pecas:FindFirstChild("Neon")
	for _, p in ipairs(partes(neon)) do
		check(p.Material == Enum.Material.Neon and p.Color == Pecas.opcoes.neon.azul.cor, "barra de neon azul" .. tag)
		check(p.Position.Y - O.Y - p.Size.Y / 2 > -geo.radius + 0.02, "neon não raspa no chão" .. tag)
	end
	local brilho = model.PecasChao.BrilhoNeon
	check(near(brilho.Position.Y - O.Y - brilho.Size.Y / 2, -geo.radius + 0.035, 1e-6), "brilho encostado no chão" .. tag)
	check(brilho.Transparency == 1 and brilho:FindFirstChildOfClass("PointLight") and brilho:FindFirstChildOfClass("Decal"), "brilho: luz e decalque" .. tag)
	local wc = brilho:FindFirstChildOfClass("WeldConstraint")
	check(wc and wc.Part0 == base, "brilho soldado à base" .. tag)
	-- a carroceria rebaixada não fura o chão
	local lo = caixaY(partes(model.Carroceria), O)
	check(lo > -geo.radius, "carroceria rebaixada acima do chão (" .. string.format("%.2f", lo + geo.radius) .. ")" .. tag)
	-- rodas do outro carro: mesmas peças, no centro e no tamanho das rodas deste
	local geoF = CarGeometry[outro.model]
	for _, t in ipairs({ "FL", "FR", "RL", "RR" }) do
		local alvo = partes(model["Roda_" .. t])
		local fonte = partes(models[outro.model]["Roda_" .. t])
		check(#alvo == #fonte and #alvo > 0, "rodas do " .. outro.name .. " em " .. t .. tag)
		local s = geo.wheels[t].radius / geoF.wheels[t].radius
		local w = model["Wheel" .. t]
		for k, p in ipairs(alvo) do
			local q = fonte[k]
			local rel = p.Position - w.Position
			local relF = q.Position - geoF.wheels[t].pos
			check((rel - relF * s).Magnitude < 1e-4 and near(p.Size.Y, q.Size.Y * s, 1e-6), "peça da roda no lugar e escala " .. t .. tag)
			check(p:GetAttribute("Aro") == q:GetAttribute("Aro"), "aro continua marcado " .. t .. tag)
			local wcr = p:FindFirstChildOfClass("WeldConstraint")
			check(wcr and wcr.Part0 == w, "roda nova gira com a roda física " .. t .. tag)
		end
	end
	check(model:GetAttribute("Rodas") == outro.id, "atributo das rodas" .. tag)
end

-- ===== asas: as três, na tampa e no teto; a de fábrica some =====
for _, def in ipairs(CarCatalog.list) do
	local tag = " [" .. def.name .. "]"
	local enc = PecasCarro.ENCAIXE[def.model]
	for _, estilo in ipairs({ "esportiva", "corrida", "pista" }) do
		local model, _, O = montar(def, { aerofolio = estilo }, { body = 6 })
		local asa = model.Carroceria.Pecas.Aerofolio
		check(#asa:GetChildren() >= 4, "asa " .. estilo .. " montada" .. tag)
		if estilo == "esportiva" then
			check(asa.Asa:GetAttribute("Pintura") and asa.Asa.Color == Palette.colors[6].color, "asa esportiva na cor do carro" .. tag)
		else
			check(not asa.Asa:GetAttribute("Pintura") and asa.Asa:FindFirstChildOfClass("Texture") ~= nil, "asa de carbono" .. tag)
		end
		if enc.esconderAsa then
			local escondidas = 0
			for _, p in ipairs(partes(model.Carroceria)) do
				if string.find(string.lower(p.Name), string.lower(enc.esconderAsa[1]), 1, true) then
					check(p.Transparency == 1, "aerofólio de fábrica some: " .. p.Name .. tag)
					escondidas = escondidas + 1
				end
			end
			check(escondidas > 0, "achou o aerofólio de fábrica" .. tag)
		end
	end
	-- sem asa, o aerofólio de fábrica continua lá
	local model = montar(def, {})
	check(model.Carroceria:FindFirstChild("Pecas") == nil and model:FindFirstChild("PecasChao") == nil, "sem peças: nenhuma pasta nova" .. tag)
	if enc.esconderAsa then
		for _, p in ipairs(partes(model.Carroceria)) do
			if string.find(string.lower(p.Name), string.lower(enc.esconderAsa[1]), 1, true) then
				check(p.Transparency < 1, "aerofólio de fábrica sem asa nova: " .. p.Name .. tag)
			end
		end
	end
end

-- ===== o modelo original não muda =====
do
	for _, def in ipairs(CarCatalog.list) do
		local tpl = models[def.model]
		check(tpl.Carroceria:FindFirstChild("Pecas") == nil and tpl:FindFirstChild("PecasChao") == nil, "modelo original sem peças: " .. def.name)
		check(tpl:GetAttribute("Descida") == nil and tpl:GetAttribute("Rodas") == nil, "modelo original sem atributos das peças: " .. def.name)
	end
	local a = #partes(models.Superbo.Roda_FL)
	montar(CarCatalog.byId.solaris_gt, { rodas = "mistral_w16" })
	check(#partes(models.Superbo.Roda_FL) == a, "trocar rodas não mexe nas rodas do modelo original")
end

-- ===== suspensão: as duas alturas =====
do
	local def = CarCatalog.byId.marlin_rs
	local geo = CarGeometry[def.model]
	local d1, d2 = PecasCarro.descida(def, "rebaixada"), PecasCarro.descida(def, "regua")
	check(d1 > 0 and d2 > d1 and d2 < geo.radius + geo.lo.Y, "rebaixada < na régua < altura livre")
	check(PecasCarro.descida(def, nil) == 0 and PecasCarro.descida(def, "nada") == 0, "sem suspensão não desce")
end

-- ===== LOJA-2-4: peças exclusivas (passes rodas_ouro, asa_cromo, neon_arcoiris; neons do Passe VIP) =====
do
	check(Pecas.passe("rodas", "ouro") == "rodas_ouro" and Pecas.passe("aerofolio", "cromo") == "asa_cromo" and Pecas.passe("neon", "arcoiris") == "neon_arcoiris", "as 3 exclusivas e seus passes")
	check(Pecas.passe("neon", "turquesa_vip") == "passe_vip" and Pecas.passe("neon", "dourado_vip") == "passe_vip" and Pecas.passe("neon", "azul") == nil, "neons do Passe VIP; comuns sem passe")
	local p = Instance.new("Player")
	p.UserId = 77
	local data = PlayerData.reconcile({ money = 50000, owned = { solaris_gt = true } })
	PlayerData.get = function() return data end
	for _, par in ipairs({ { "rodas", "ouro", "rodas_ouro" }, { "aerofolio", "cromo", "asa_cromo" }, { "neon", "arcoiris", "neon_arcoiris" }, { "neon", "dourado_vip", "passe_vip" } }) do
		local ok, msg = ShopService.peca(p, "solaris_gt", par[1], par[2])
		check(ok == false and data.money == 50000 and (data.pecas.solaris_gt == nil or data.pecas.solaris_gt.usando[par[1]] ~= par[2]) and msg:find("Robux") ~= nil, "trancada sem o passe: " .. par[2] .. " (" .. msg .. ")")
		data.robux.passes[par[3]] = true
		ok, msg = ShopService.peca(p, "solaris_gt", par[1], par[2])
		check(ok == true and data.money == 50000 and data.pecas.solaris_gt.usando[par[1]] == par[2], "com o passe instala de graça: " .. par[2])
	end
	-- save: exclusiva só fica com o passe
	local salvo = { owned = { solaris_gt = true }, pecas = { solaris_gt = { compradas = { ["rodas:ouro"] = true, ["neon:arcoiris"] = true }, usando = { rodas = "ouro", neon = "arcoiris" } } }, robux = { passes = { neon_arcoiris = true } } }
	local d = PlayerData.reconcile(salvo)
	check(d.pecas.solaris_gt.usando.rodas == nil and d.pecas.solaris_gt.usando.neon == "arcoiris", "save: exclusiva sem passe sai, com passe fica")
	PlayerData.get = function() return nil end
	-- montadas: aros dourados, asa cromada, neon arco-íris marcado para o cliente
	for _, def in ipairs(CarCatalog.list) do
		local tag = " [" .. def.name .. "]"
		local m = CarBuilder.build(def, CFrame.new(0, 3, 0), { rim = 3 }, { rodas = "ouro", aerofolio = "cromo", neon = "arcoiris" })
		local ouro = 0
		for _, b in ipairs(partes(m)) do
			if b:GetAttribute("AroOuro") then
				ouro = ouro + 1
				check(b.Color == PecasCarro.RODAS_OURO.cor, "aro dourado mesmo com a cor dos aros pintada" .. tag)
			end
		end
		check(ouro > 0 and m:GetAttribute("Rodas") == "ouro", "rodas de ouro (" .. ouro .. ")" .. tag)
		local asa = m.Carroceria.Pecas:FindFirstChild("Aerofolio")
		check(asa and asa:GetAttribute("Cromada") and asa.Asa.Color == PecasCarro.CROMO.cor and asa.Asa:FindFirstChildOfClass("Texture") == nil, "asa cromada" .. tag)
		check(m:GetAttribute("Arcoiris") == true and #PecasCarro.partesNeon(m) >= 5, "neon arco-íris marcado" .. tag)
	end
	-- o ciclo de cor: barato (10 Hz; mais lento no Baixo)
	check(PecasCarro.hzArcoiris("alto") == 10 and PecasCarro.hzArcoiris("baixo") < 10 and PecasCarro.hzArcoiris(nil) == 10, "arco-íris a 10 Hz, mais lento no Baixo")
	check(PecasCarro.corArcoiris(0) ~= PecasCarro.corArcoiris(PecasCarro.ARCOIRIS.volta / 3), "a cor muda com o tempo")
end

print(string.format("oficina: %d checks, %d falhas", checks, fails))
print(fails == 0 and "ALL OK" or "FALHOU")

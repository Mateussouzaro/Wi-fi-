-- Loja com Robux: o catálogo (Shared/LojaRobux), as Edições VIP (CarCatalog.vip), a pintura de fábrica cromada e
-- dourada (CarPaint), os passes no save (PlayerData.robux, com a mescla das compras de outra sessão), a posse dos
-- passes (ServerStorage/Modules/Robux: o Roblox concede, o save guarda uma cópia) e as regras da loja (ShopService).
-- Nada é comprado de verdade: MarketplaceService e DataStore são falsos, feitos aqui.
-- node tests/run_t.js tests/test_robux.lua   (depois de: python3 tests/luau2lua.py src tests/_lua && python3 tests/fixture_carros.py)
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local ss = game:GetService("ServerStorage")
local shared = Instance.new("Folder")
shared.Name = "Shared"
shared.Parent = rs
for _, n in ipairs({ "Palette", "CarCatalog", "CarPaint", "CarGeometry", "ImagensLivro", "Pecas", "PecasCarro", "Aparencia", "LojaRobux", "IdsRobux", "Graficos", "EfeitosCarro" }) do
	MODULE(shared, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
local models = Instance.new("Folder")
models.Name = "CarModels"
models.Parent = rs
dofile(L .. "carmodels.lua")(models)
local mods = Instance.new("Folder")
mods.Name = "Modules"
mods.Parent = ss
for _, n in ipairs({ "CarBuilder", "PlayerData", "ShopService", "Robux" }) do
	MODULE(mods, n, L .. "ServerStorage/Modules/" .. n .. ".lua")
end

-- o BindToClose do PlayerData, para chamar como o Roblox ao desligar o servidor (BUGS-AUDITORIA)
local FECHAR = nil
game.BindToClose = function(_, fn) FECHAR = fn end
game:GetService("RunService").IsStudio = function() return false end
game.JobId = "servidor-teste"

local fails, checks = 0, 0
local function check(cond, msg)
	checks = checks + 1
	if not cond then
		fails = fails + 1
		print("FAIL", msg)
	end
end

local CarCatalog = require(shared.CarCatalog)
local CarPaint = require(shared.CarPaint)
local Palette = require(shared.Palette)
local LojaRobux = require(shared.LojaRobux)
local IdsRobux = require(shared.IdsRobux)
local CarBuilder = require(mods.CarBuilder)
local PlayerData = require(mods.PlayerData)
local ShopService = require(mods.ShopService)
local Robux = require(mods.Robux)

local DIA = 86400
local function conta(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
local function copia(v)
	if type(v) ~= "table" then return v end
	local c = {}
	for k, x in pairs(v) do c[k] = copia(x) end
	return c
end

-- ===== o catálogo da loja =====
local PRECOS = {
	carro_sora_vip = 299, carro_charger_vip = 299, carro_vulpes_vip = 299,
	dinheiro_dobro = 199, passe_vip = 249, rodas_ouro = 99, asa_cromo = 99, neon_arcoiris = 149,
	solaris_15k = 49, solaris_50k = 149, solaris_150k = 399,
}
do
	check(#LojaRobux.itens == 11, "11 itens na loja (" .. #LojaRobux.itens .. ")")
	local passes, produtos = 0, 0
	for _, it in ipairs(LojaRobux.itens) do
		check(LojaRobux.porChave[it.chave] == it, "item achado pela chave: " .. it.chave)
		check(PRECOS[it.chave] == it.robux, "preço combinado com o dono: " .. it.chave .. " = " .. tostring(it.robux))
		check(it.tipo == "passe" or it.tipo == "produto", "passe ou produto: " .. it.chave)
		check(type(it.nome) == "string" and it.nome ~= "" and type(it.desc) == "string" and #it.desc >= 20, "nome e descrição: " .. it.chave)
		check(type(it.icone) == "string" and it.icone:match("^[%w_]+$") ~= nil, "ícone (arquivo .png): " .. it.chave)
		check(type(it.venda) == "boolean", "à venda ou não: " .. it.chave)
		check(it.aleatorio == nil and it.troca == nil, "nada aleatório nem trocável (sem PolicyService): " .. it.chave)
		check(not (it.nome .. it.desc):find("R%$"), "nunca R$ (no Brasil é real): " .. it.chave)
		if it.tipo == "passe" then passes = passes + 1 else produtos = produtos + 1 end
	end
	check(passes == 8 and produtos == 3, "8 passes e 3 produtos")
	check(conta(LojaRobux.porChave) == 11, "chaves únicas")
	-- etapas 2-4: tudo à venda (cada item já faz o que promete)
	for chave in pairs(PRECOS) do
		local it = LojaRobux.porChave[chave]
		check(it and it.venda == true, "à venda: " .. chave)
	end
	-- pacotes de Solaris$: quanto maior, mais Solaris$ por Robux
	local p1, p2, p3 = LojaRobux.porChave.solaris_15k, LojaRobux.porChave.solaris_50k, LojaRobux.porChave.solaris_150k
	check(p1.solaris == 15000 and p2.solaris == 50000 and p3.solaris == 150000, "pacotes de 15.000, 50.000 e 150.000")
	check(p1.solaris / p1.robux < p2.solaris / p2.robux and p2.solaris / p2.robux < p3.solaris / p3.robux, "pacote maior rende mais")
	check(p3.solaris < CarCatalog.byId.mistral_w16.price, "o maior pacote não compra sozinho o Mistral W16")
	check(LojaRobux.porChave.dinheiro_dobro.efeito == "dobro" and LojaRobux.porChave.passe_vip.efeito == "vip", "efeitos dos passes")
	check(LojaRobux.porChave.rodas_ouro.peca == "rodas:ouro" and LojaRobux.porChave.asa_cromo.peca == "aerofolio:cromo" and LojaRobux.porChave.neon_arcoiris.peca == "neon:arcoiris", "peças exclusivas")
	-- preço na tela: a palavra Robux (livro) ou o ícone do Robux (fontes do Roblox), nunca R$
	check(LojaRobux.GLIFO == utf8.char(0xE002), "ícone do Robux = U+E002")
	check(LojaRobux.preco(299) == "299 Robux", "preço em texto: " .. LojaRobux.preco(299))
	check(LojaRobux.preco(49, true) == utf8.char(0xE002) .. " 49", "preço com o ícone")
end

-- ===== os ids do Roblox (IdsRobux, gerado pelo criar_robux.py) =====
do
	local vistos = {}
	check(conta(IdsRobux) == 11, "IdsRobux com os 11 itens (" .. conta(IdsRobux) .. ")")
	for _, it in ipairs(LojaRobux.itens) do
		local id = IdsRobux[it.chave]
		check(type(id) == "number" and id > 0 and id == math.floor(id) and LojaRobux.id(it.chave) == id, "id do Roblox: " .. it.chave)
		check(id and not vistos[id], "id único: " .. it.chave)
		if id then vistos[id] = true end
		check(LojaRobux.porId(it.tipo, id) == it, "acha o item pelo id: " .. it.chave)
		check(LojaRobux.disponivel(it.chave) == it.venda, "disponível só se à venda: " .. it.chave)
	end
	-- daqui para baixo o teste usa ids falsos: começa sem nenhum
	for k in pairs(copia(IdsRobux)) do IdsRobux[k] = nil end
end

-- ===== sem ids do Roblox: tudo "em breve" =====
do
	check(next(IdsRobux) == nil, "sem ids")
	for _, it in ipairs(LojaRobux.itens) do
		check(LojaRobux.id(it.chave) == nil and not LojaRobux.disponivel(it.chave), "sem id, não está disponível: " .. it.chave)
	end
	check(LojaRobux.porId("passe", 123) == nil and LojaRobux.id("nao_existe") == nil, "id desconhecido")
	IdsRobux.carro_sora_vip = 0
	check(LojaRobux.id("carro_sora_vip") == nil, "id 0 = ainda não criado")
	IdsRobux.carro_sora_vip = 1001
	IdsRobux.dinheiro_dobro = 1004
	check(LojaRobux.id("carro_sora_vip") == 1001 and LojaRobux.disponivel("carro_sora_vip"), "com id, o carro fica disponível")
	check(LojaRobux.porId("passe", 1001) == LojaRobux.porChave.carro_sora_vip and LojaRobux.porId("produto", 1001) == nil, "acha o item pelo id e pelo tipo")
	check(LojaRobux.disponivel("dinheiro_dobro"), "com id e à venda: disponível")
	LojaRobux.porChave.dinheiro_dobro.venda = false
	check(not LojaRobux.disponivel("dinheiro_dobro"), "com id mas fora de venda: não disponível")
	LojaRobux.porChave.dinheiro_dobro.venda = true
	IdsRobux.carro_sora_vip = nil
	IdsRobux.dinheiro_dobro = nil
end

-- ===== Edições VIP no catálogo =====
local maxVel, maxForca = 0, 0
for _, d in ipairs(CarCatalog.list) do
	maxVel = math.max(maxVel, d.topSpeed)
	maxForca = math.max(maxForca, d.torque)
end
do
	check(#CarCatalog.list == 13, "a lista de Solaris$ continua com 13 carros")
	check(#CarCatalog.vip == 3, "3 Edições VIP")
	check(#CarCatalog.todos == 16 and conta(CarCatalog.byId) == 16, "todos = 16 carros, todos achados pelo id")
	local modelos, bases = {}, {}
	for i, d in ipairs(CarCatalog.vip) do
		local base = CarCatalog.byId[d.base]
		local tag = " [" .. d.id .. "]"
		check(CarCatalog.todos[13 + i] == d, "VIP no fim de todos" .. tag)
		check(d.vip == true and d.category == "VIP" and d.price == nil, "VIP sem preço em Solaris$" .. tag)
		check(d.id == d.base .. "_vip" and base ~= nil and not base.vip, "id = carro de base + _vip" .. tag)
		check(d.model == base.model and models:FindFirstChild(d.model) ~= nil, "mesmo modelo do carro de base" .. tag)
		check(d.topSpeed > base.topSpeed and d.topSpeed < maxVel, "mais rápido que a base, mais lento que o Mistral W16" .. tag)
		check(d.torque > base.torque and d.torque < maxForca, "mais forte que a base, menos que o Mistral W16" .. tag)
		local it = LojaRobux.porChave[d.passe]
		check(it and it.tipo == "passe" and it.robux == 299 and it.carro == d.id, "passe do carro na loja, 299 Robux" .. tag)
		check(d.acabamento and CarPaint.ACABAMENTOS[d.acabamento.body] ~= nil, "acabamento de fábrica cromado/dourado" .. tag)
		check(typeof(d.neonCor) == "table" and d.neonCor.R ~= nil, "neon de fábrica" .. tag)
		check(not modelos[d.model] and not bases[d.base], "três carros diferentes" .. tag)
		modelos[d.model], bases[d.base] = true, true
		-- o cromo/ouro aparece: as peças de pintura deste modelo não têm SurfaceAppearance
		local tpl = CarPaint.template(d)
		local comSA = 0
		for _, p in ipairs(tpl:GetDescendants()) do
			if p:IsA("BasePart") and p:GetAttribute("Pintura") and p:FindFirstChildOfClass("SurfaceAppearance") then comSA = comSA + 1 end
		end
		check(comSA == 0, "pintura sem SurfaceAppearance (o acabamento aparece)" .. tag)
	end
	check(CarCatalog.byId.marlin_rs_vip.acabamento.body == "cromo" and CarCatalog.byId.corvo_gtr_vip.acabamento.body == "ouro", "Sora GT cromado, Vulpes GT-S dourado")
end

-- ===== pintura de fábrica: cromo e ouro (material e reflexo como dado) =====
do
	for nome, a in pairs(CarPaint.ACABAMENTOS) do
		check(type(a.reflectance) == "number" and a.reflectance > 0 and a.reflectance <= 1 and a.material ~= nil, "acabamento " .. nome .. " é dado")
	end
	local def = CarCatalog.byId.corvo_gtr_vip
	local a = CarPaint.ACABAMENTOS[def.acabamento.body]
	local model = CarBuilder.build(def, CFrame.new(0, 3, 0), nil)
	local tpl = models[def.model]
	-- o material de fábrica de cada peça pintada, na ordem (os nomes se repetem: 14 "Paint" e 4 "Union", de
	-- materiais diferentes), tirado do mesmo modelo montado sem acabamento (o carro de base)
	local function pintadas(m)
		local t = {}
		for _, p in ipairs(m.Carroceria:GetDescendants()) do
			if p:IsA("BasePart") and p:GetAttribute("Pintura") then table.insert(t, p) end
		end
		return t
	end
	local orig = {}
	for i, p in ipairs(pintadas(CarBuilder.build(CarCatalog.byId[def.base], CFrame.new(0, 3, 0), nil))) do orig[i] = p.Material end
	local certas, erradas = 0, 0
	for _, p in ipairs(model.Carroceria:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("Pintura") then
			if p.Color == def.color and p.Material == a.material and p.Reflectance == a.reflectance and p:GetAttribute("MatOriginal") ~= nil then
				certas = certas + 1
			else
				erradas = erradas + 1
			end
		end
	end
	check(certas > 0 and erradas == 0, "Vulpes GT-S VIP nasce dourado (" .. certas .. " certas, " .. erradas .. " erradas)")
	-- repintar com uma cor comum devolve o material de fábrica do modelo
	CarBuilder.applyPaint(model, def, { body = 2 })
	local voltou, ficou = 0, 0
	local agora = pintadas(model)
	check(#agora == #orig and #orig > 0, "as mesmas peças pintadas no carro VIP e no de base (" .. #agora .. "/" .. #orig .. ")")
	for i, p in ipairs(agora) do
		if p.Color == Palette.colors[2].color and p:GetAttribute("MatOriginal") == nil and p.Material == orig[i] and (p.Reflectance or 0) ~= a.reflectance then
			voltou = voltou + 1
		else
			ficou = ficou + 1
		end
	end
	check(voltou > 0 and ficou == 0, "repintado: cor nova e material de fábrica de volta, peça por peça (" .. ficou .. " ficaram)")
	local tplMudou = 0
	for _, p in ipairs(tpl:GetDescendants()) do
		if p:IsA("BasePart") and (p.Material == a.material and p.Reflectance == a.reflectance) then tplMudou = tplMudou + 1 end
	end
	check(tplMudou == 0, "o modelo original não fica dourado")
	-- o neon de fábrica da edição VIP; o carro de base não tem
	local neon = model.Carroceria:FindFirstChild("Pecas") and model.Carroceria.Pecas:FindFirstChild("Neon")
	check(neon ~= nil and neon:FindFirstChild("Barra") and neon.Barra.Color == def.neonCor, "neon de fábrica na cor da edição VIP")
	local base = CarBuilder.build(CarCatalog.byId[def.base], CFrame.new(0, 3, 0), nil)
	local p = base.Carroceria:FindFirstChild("Pecas")
	check(p == nil or p:FindFirstChild("Neon") == nil, "o Vulpes GT-S comum não ganha neon")
	local comuns = 0
	for _, q in ipairs(base.Carroceria:GetDescendants()) do
		if q:IsA("BasePart") and q:GetAttribute("MatOriginal") ~= nil then comuns = comuns + 1 end
	end
	check(comuns == 0, "carro comum sem acabamento")
	-- um neon comprado na Oficina troca o de fábrica
	local m2 = CarBuilder.build(def, CFrame.new(0, 3, 0), nil, { neon = "roxo" })
	check(m2.Carroceria.Pecas.Neon.Barra.Color ~= def.neonCor, "neon da Oficina no lugar do de fábrica")
end

-- ===== PlayerData: o campo robux no save =====
do
	local novo = PlayerData.reconcile(nil)
	check(novo.robux and conta(novo.robux.passes) == 0 and conta(novo.robux.recibos) == 0, "jogador novo: sem passes nem recibos")
	local velho = { money = 777, owned = { solaris_gt = true, vento_s = true }, selected = "vento_s", custom = {} }
	local d = PlayerData.reconcile(velho)
	check(d.money == 777 and d.owned.vento_s and d.selected == "vento_s" and d.robux and next(d.robux.passes) == nil, "save antigo (sem robux) continua valendo")
	local agora = os.time()
	local s = PlayerData.reconcile({
		money = 10, owned = { solaris_gt = true, marlin_rs_vip = true, corvo_gtr_vip = true }, selected = "corvo_gtr_vip", custom = {},
		robux = {
			passes = { carro_sora_vip = true, brava = true, solaris_15k = true, passe_vip = "sim", [3] = true },
			recibos = {
				a = { t = agora - DIA, s = 15000, k = "solaris_15k" },
				b = { t = agora - 40 * DIA, s = 50000, k = "solaris_50k" },
				c = "lixo", d = { t = "ontem", s = 1 }, e = { t = agora, s = -5 },
				[7] = { t = agora, s = 1 },
			},
		},
	})
	check(s.robux.passes.carro_sora_vip == true and conta(s.robux.passes) == 1, "só passes que existem (" .. conta(s.robux.passes) .. ")")
	check(s.robux.recibos.a and s.robux.recibos.a.s == 15000 and conta(s.robux.recibos) == 1, "recibos válidos dos últimos " .. PlayerData.RECIBO_DIAS .. " dias")
	check(s.owned.marlin_rs_vip == true and s.owned.corvo_gtr_vip == nil, "carro VIP na garagem só com o passe")
	check(s.selected == "solaris_gt", "carro VIP sem passe não fica em uso")
	local s2 = PlayerData.reconcile({ owned = { solaris_gt = true }, selected = "marlin_rs_vip", robux = { passes = { carro_sora_vip = true } } })
	check(s2.owned.marlin_rs_vip and s2.selected == "marlin_rs_vip", "passe salvo põe o carro VIP na garagem e em uso")
	-- o cliente recebe os passes, não o livro de recibos
	local p = Instance.new("Player")
	p.UserId = 9
	PlayerData.setSession(p, s)
	local snap = PlayerData.snapshot(p)
	check(snap.robux and snap.robux.passes.carro_sora_vip == true and snap.robux.recibos == nil, "snapshot com passes e sem recibos")
	check(PlayerData.podeSalvar(p) == false and PlayerData.save(p) == false, "sessão de teste não salva (save devolve false)")
	PlayerData.release(p)
end

-- ===== salvar: devolve se deu certo, e junta as compras com Robux de outra sessão =====
local lojas = {}
local function lojaFalsa()
	local st = { dados = {}, falhar = false, gravacoes = 0 }
	function st:GetAsync(k) return copia(self.dados[k]) end
	function st:UpdateAsync(k, fn)
		if self.falhar then error("DataStore fora do ar") end
		local novo = fn(copia(self.dados[k]))
		if novo ~= nil then
			self.dados[k] = copia(novo)
			self.gravacoes = self.gravacoes + 1
		end
		return novo
	end
	return st
end
MOCK_DATASTORE = function(nome)
	lojas[nome] = lojas[nome] or lojaFalsa()
	return lojas[nome]
end
local function jogador(uid)
	local p = Instance.new("Player")
	p.Name = "Jogador" .. uid
	p.UserId = uid
	p.Parent = game:GetService("Players")
	return p
end
do
	local p = jogador(101)
	PlayerData.load(p)
	local store = lojas.PortoSolarisData_v1
	check(store ~= nil and PlayerData.podeSalvar(p) == true, "carregou do DataStore: pode salvar")
	local d = PlayerData.get(p)
	d.money = 5000
	check(PlayerData.save(p) == true and store.dados.Player_101.money == 5000, "save devolve true e grava")
	store.falhar = true
	check(PlayerData.save(p) == false, "DataStore fora do ar: save devolve false")
	store.falhar = false
	-- outra sessão (outro servidor) gravou uma compra que esta não viu
	local agora = os.time()
	store.dados.Player_101.robux.recibos.compraX = { t = agora - 60, s = 50000, k = "solaris_50k" }
	store.dados.Player_101.robux.recibos.antiga = { t = agora - 45 * DIA, s = 15000, k = "solaris_15k" }
	store.dados.Player_101.robux.passes.carro_vulpes_vip = true
	check(PlayerData.save(p) == true, "salva por cima")
	check(d.money == 55000 and d.robux.recibos.compraX and d.robux.recibos.compraX.s == 50000, "a compra da outra sessão volta, com o dinheiro dela")
	check(d.robux.recibos.antiga == nil and d.robux.passes.carro_vulpes_vip == true and d.owned.corvo_gtr_vip == true, "recibo velho não volta; passe de outra sessão vale")
	check(store.dados.Player_101.money == 55000 and store.dados.Player_101.robux.recibos.compraX ~= nil, "gravado junto")
	check(PlayerData.save(p) == true and d.money == 55000, "salvar de novo não paga duas vezes")
	check(PlayerData.mesclarRobux(d, store.dados.Player_101) == false, "mescla sem novidade: nada muda")
	check(PlayerData.mesclarRobux(d, nil) == false and PlayerData.mesclarRobux(d, "lixo") == false, "mescla com save vazio ou estragado: nada muda")
	PlayerData.release(p)
	check(PlayerData.get(p) == nil, "saiu: sessão fechada")
end

-- ===== trava de sessão: trocar de servidor depressa não volta o progresso (Story: BUGS-AUDITORIA) =====
do
	local store = lojas.PortoSolarisData_v1
	local T = PlayerData.TRAVA
	check(type(T) == "table" and T.SEGUNDOS == 30 and (T.TENTATIVAS or 0) >= 2, "trava de sessão configurada (30 s)")
	-- o servidor velho ainda está salvando: a trava dele é nova; na 2a leitura ele já soltou com o progresso novo
	store.dados.Player_102 = { money = 100, lockServer = "servidor-velho", lockTime = os.time() - 2 }
	local leituras = 0
	local ler = store.GetAsync
	store.GetAsync = function(self, k)
		leituras = leituras + 1
		if leituras == 2 and k == "Player_102" then self.dados[k] = { money = 900 } end
		return ler(self, k)
	end
	local p = jogador(102)
	PlayerData.load(p)
	local d = PlayerData.get(p)
	check(d and d.money == 900 and leituras == 2, "trava de outro servidor: espera e lê de novo (" .. leituras .. " leituras, " .. tostring(d and d.money) .. ")")
	check(PlayerData.save(p) == true and store.dados.Player_102.lockServer == game.JobId and type(store.dados.Player_102.lockTime) == "number", "salvar grava a trava deste servidor")
	PlayerData.release(p)
	check(store.dados.Player_102.lockServer == nil and store.dados.Player_102.money == 900, "sair solta a trava")
	-- trava velha (servidor que caiu): não espera
	store.dados.Player_103 = { money = 300, lockServer = "servidor-caido", lockTime = os.time() - 120 }
	leituras = 0
	local q = jogador(103)
	PlayerData.load(q)
	check(PlayerData.get(q).money == 300 and leituras == 1, "trava velha: carrega de primeira")
	-- trava que nunca sai: depois das tentativas carrega assim mesmo (e a mescla do Robux continua no save)
	store.dados.Player_104 = { money = 400, lockServer = "servidor-preso", lockTime = os.time() + 9999 }
	leituras = 0
	local r = jogador(104)
	PlayerData.load(r)
	check(PlayerData.get(r) and PlayerData.get(r).money == 400 and leituras == (T and T.TENTATIVAS or 0), "trava que não sai: carrega depois de " .. leituras .. " leituras")
	store.GetAsync = ler
	PlayerData.release(q)
	PlayerData.release(r)
end

-- ===== desligar o servidor: salva todos em paralelo, sem salvar de novo quem já está saindo =====
do
	local store = lojas.PortoSolarisData_v1
	check(type(FECHAR) == "function", "PlayerData liga o BindToClose")
	local a, b = jogador(105), jogador(106)
	PlayerData.load(a)
	PlayerData.load(b)
	local por = {}
	local gravar = store.UpdateAsync
	local fechou = false
	store.UpdateAsync = function(self, k, fn)
		por[k] = (por[k] or 0) + 1
		if k == "Player_105" and not fechou then
			fechou = true
			FECHAR() -- o servidor desliga enquanto o release do 105 ainda está gravando
		end
		return gravar(self, k, fn)
	end
	local spawn = task.spawn
	task.spawn = function(f, ...) f(...) end
	local prazo = PlayerData.FECHAR_PRAZO
	PlayerData.FECHAR_PRAZO = 0.05
	PlayerData.release(a)
	PlayerData.FECHAR_PRAZO = prazo
	task.spawn = spawn
	store.UpdateAsync = gravar
	check(fechou and por.Player_105 == 1, "quem já está saindo não é salvo de novo (" .. tostring(por.Player_105) .. " gravações)")
	check(por.Player_106 == 1 and store.dados.Player_106.lockServer == nil, "os outros são salvos uma vez, soltando a trava")
	check(type(prazo) == "number" and prazo > 0 and prazo < 30, "espera dentro dos 30 s do BindToClose")
	PlayerData.release(b)
end

-- ===== Robux: posse dos passes (o Roblox concede, o save guarda uma cópia) =====
local function sinal()
	return { handlers = {}, Connect = function(self, f) table.insert(self.handlers, f) end }
end
local mercado = { donos = {}, falhas = 0, consultas = 0, prompts = {}, PromptGamePassPurchaseFinished = sinal() }
function mercado:UserOwnsGamePassAsync(uid, id)
	self.consultas = self.consultas + 1
	if self.falhas > 0 then
		self.falhas = self.falhas - 1
		error("HTTP 500 (Internal Server Error)")
	end
	return self.donos[uid .. ":" .. id] == true
end
function mercado:PromptGamePassPurchase(plr, id) table.insert(self.prompts, { "passe", plr, id }) end
function mercado:PromptProductPurchase(plr, id) table.insert(self.prompts, { "produto", plr, id }) end
Robux.servicos.Marketplace = mercado
local gplayers = game:GetService("Players")
Robux.servicos.Players = {
	PlayerAdded = sinal(),
	GetPlayers = function() return {} end,
	GetPlayerByUserId = function(_, uid)
		for _, p in ipairs(gplayers:GetChildren()) do
			if p.UserId == uid then return p end
		end
		return nil
	end,
}
local avisos = {}
Robux.iniciar(function(plr, texto, bom) table.insert(avisos, { plr, texto, bom }) end)
check(#mercado.PromptGamePassPurchaseFinished.handlers == 1, "ouve o fim da compra de passe")
check(mercado.ProcessReceipt == Robux.processarRecibo, "ProcessReceipt ligado")
check(#Robux.servicos.Players.PlayerAdded.handlers == 1, "ouve quem entra (etiqueta VIP a cada personagem)")
local atrasos = {}
task.delay = function(seg, f, ...) table.insert(atrasos, { seg, f, ... }) end

local function sessao(uid, extra)
	local p = jogador(uid)
	local d = PlayerData.reconcile(extra)
	PlayerData.setSession(p, d)
	return p, d
end
do
	-- sem ids: não pergunta ao Roblox e não abre janela de compra
	local p, d = sessao(201)
	Robux.carregou(p)
	check(mercado.consultas == 0 and next(d.robux.passes) == nil, "sem ids: nada a perguntar")
	local ok, msg = Robux.oferecer(p, "carro_sora_vip")
	check(ok == false and msg:find("breve") ~= nil and #mercado.prompts == 0, "sem id: 'em breve', nunca uma janela quebrada")
	FIRE(mercado.PromptGamePassPurchaseFinished, p, 0, true)
	check(next(d.robux.passes) == nil, "compra de id desconhecido não dá nada")
end
IdsRobux.carro_sora_vip, IdsRobux.carro_charger_vip, IdsRobux.carro_vulpes_vip = 1001, 1002, 1003
IdsRobux.dinheiro_dobro, IdsRobux.solaris_15k = 1004, 2001
do
	-- o Roblox diz que tem: passe na cópia do save e carro na garagem
	local p, d = sessao(202)
	mercado.donos["202:1001"] = true
	Robux.carregou(p)
	check(d.robux.passes.carro_sora_vip == true and d.owned.marlin_rs_vip == true, "dono no Roblox: passe e carro VIP")
	check(d.robux.passes.carro_charger_vip == nil and d.owned.brava_charger_vip == nil, "não comprou: não tem")
	check(Robux.tem(p, "carro_sora_vip") and not Robux.tem(p, "carro_charger_vip") and not Robux.tem(p, "nao_existe"), "Robux.tem")
	check(ShopService.podeDirigir(p, "marlin_rs_vip") and not ShopService.podeDirigir(p, "brava_charger_vip"), "pode dirigir só o VIP que tem")
	-- só pergunta o que ainda não está na cópia
	local antes = mercado.consultas
	Robux.carregou(p)
	check(mercado.consultas - antes == 3, "pergunta só os passes com id que faltam na cópia, à venda ou não (" .. (mercado.consultas - antes) .. ")")
end
do
	-- Roblox fora do ar: tenta 3 vezes, usa a cópia do save e confere de novo depois
	local p, d = sessao(203, { owned = { solaris_gt = true }, robux = { passes = { carro_vulpes_vip = true } } })
	mercado.donos["203:1001"] = true
	mercado.falhas = 100
	local antes = mercado.consultas
	atrasos = {}
	Robux.carregou(p)
	check(mercado.consultas - antes == 3 * Robux.TENTATIVAS, "tenta " .. Robux.TENTATIVAS .. " vezes cada passe que falta")
	check(d.robux.passes.carro_vulpes_vip == true and d.owned.corvo_gtr_vip == true, "Roblox fora do ar: a cópia do save vale")
	check(d.robux.passes.carro_sora_vip == nil, "e o que não estava na cópia espera")
	check(#atrasos == 1 and atrasos[1][1] == Robux.RECHECAR, "confere de novo daqui a " .. Robux.RECHECAR .. " s")
	mercado.falhas = 0
	atrasos[1][2](select(3, table.unpack(atrasos[1])))
	check(d.robux.passes.carro_sora_vip == true and d.owned.marlin_rs_vip == true, "na segunda conferência, concede")
	check(#atrasos == 1, "só uma conferência extra")
	-- o Roblox diz que não tem, mas a cópia diz que tem: não tira (nunca tira sozinho)
	local q, e = sessao(204, { owned = { solaris_gt = true }, robux = { passes = { carro_charger_vip = true } } })
	Robux.carregou(q)
	check(e.robux.passes.carro_charger_vip == true and e.owned.brava_charger_vip == true, "não tira um passe salvo")
end
do
	-- comprou agora: concede na hora (sem perguntar, o Roblox demora a saber)
	local p, d = sessao(205)
	avisos = {}
	local antes = mercado.consultas
	FIRE(mercado.PromptGamePassPurchaseFinished, p, 1002, true)
	check(d.robux.passes.carro_charger_vip == true and d.owned.brava_charger_vip == true and mercado.consultas == antes, "comprou: na garagem na hora")
	check(#avisos == 1 and avisos[1][1] == p and avisos[1][3] == true and avisos[1][2]:find("Brava Charger VIP") ~= nil, "recado de obrigado: " .. tostring(avisos[1] and avisos[1][2]))
	FIRE(mercado.PromptGamePassPurchaseFinished, p, 1002, true)
	check(#avisos == 1, "o mesmo passe de novo não repete")
	FIRE(mercado.PromptGamePassPurchaseFinished, p, 1003, false)
	check(d.robux.passes.carro_vulpes_vip == nil, "desistiu da compra: nada")
	FIRE(mercado.PromptGamePassPurchaseFinished, p, 2001, true)
	check(conta(d.robux.passes) == 1, "id de produto no fim de passe: nada")
	check(Robux.conceder(p, "solaris_15k") == false and Robux.conceder(p, "nao_existe") == false, "conceder só passes")
	local sem = jogador(299)
	check(Robux.conceder(sem, "carro_sora_vip") == false, "sem dados carregados não concede")
end
do
	-- abrir a janela de compra do Roblox
	local p, d = sessao(206)
	mercado.prompts = {}
	local ok = Robux.oferecer(p, "carro_vulpes_vip")
	check(ok == true and #mercado.prompts == 1 and mercado.prompts[1][1] == "passe" and mercado.prompts[1][2] == p and mercado.prompts[1][3] == 1003, "abre a compra do passe certo")
	LojaRobux.porChave.dinheiro_dobro.venda = false
	local ok2, msg2 = Robux.oferecer(p, "dinheiro_dobro")
	check(ok2 == false and #mercado.prompts == 1, "fora de venda: não abre (" .. msg2 .. ")")
	LojaRobux.porChave.dinheiro_dobro.venda = true
	check(Robux.oferecer(p, "dinheiro_dobro") == true and mercado.prompts[2][1] == "passe" and mercado.prompts[2][3] == 1004, "o dinheiro em dobro à venda")
	check(Robux.oferecer(p, "solaris_15k") == true and mercado.prompts[3][1] == "produto" and mercado.prompts[3][3] == 2001, "pacote de Solaris$: janela de produto")
	Robux.conceder(p, "carro_vulpes_vip")
	local ok3, msg3 = Robux.oferecer(p, "carro_vulpes_vip")
	check(ok3 == false and msg3:find("já tem") ~= nil and #mercado.prompts == 3, "já tem: não vende de novo")
	check(d.selected == "solaris_gt", "comprar não troca o carro em uso sozinho")
end

-- ===== ShopService: carro VIP só com o passe =====
do
	local p, d = sessao(301, { money = 999999, owned = { solaris_gt = true }, selected = "solaris_gt" })
	local ok, msg = ShopService.buy(p, "corvo_gtr_vip")
	check(ok == false and d.money == 999999 and not d.owned.corvo_gtr_vip and msg:find("Robux") ~= nil, "Solaris$ não compra carro VIP: " .. msg)
	ok = ShopService.select(p, "corvo_gtr_vip")
	check(ok == false and d.selected == "solaris_gt", "não usa carro VIP sem ter")
	-- dados forjados: na garagem sem o passe
	d.owned.corvo_gtr_vip = true
	check(not ShopService.podeDirigir(p, "corvo_gtr_vip") and ShopService.select(p, "corvo_gtr_vip") == false, "carro VIP sem passe não sai da garagem")
	Robux.conceder(p, "carro_vulpes_vip")
	ok = ShopService.select(p, "corvo_gtr_vip")
	check(ok == true and d.selected == "corvo_gtr_vip" and ShopService.podeDirigir(p, "corvo_gtr_vip"), "com o passe: em uso")
	check(ShopService.podeDirigir(p, "solaris_gt") and not ShopService.podeDirigir(p, "vento_s") and not ShopService.podeDirigir(p, 5), "podeDirigir dos carros comuns")
	ok = ShopService.paint(p, "corvo_gtr_vip", "body", 3)
	check(ok == true and d.money == 999999 - Palette.PRICE and d.custom.corvo_gtr_vip.body == 3, "carro VIP pode ser pintado")
	check(ShopService.temPasse(d, "carro_vulpes_vip") and not ShopService.temPasse(d, "passe_vip") and not ShopService.temPasse({}, "passe_vip"), "temPasse")
	local ok4 = ShopService.buy(p, "aurion_b9")
	check(ok4 == true and d.owned.aurion_b9, "carros comuns continuam à venda com Solaris$")
end

-- ===== LOJA-2-4: dinheiro em dobro, Solaris$ (ProcessReceipt), etiqueta VIP, neon arco-íris =====
IdsRobux.passe_vip, IdsRobux.solaris_50k, IdsRobux.solaris_150k = 1005, 2002, 2003
local SIM, NAO = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet
do
	-- dinheiro em dobro
	local p, d = sessao(401, { money = 100 })
	check(Robux.ganhar(p, 10) == 10 and d.money == 110, "sem o passe: ganho normal")
	FIRE(mercado.PromptGamePassPurchaseFinished, p, 1004, true)
	check(d.robux.passes.dinheiro_dobro == true, "comprou o dobro: vale na hora")
	check(Robux.ganhar(p, 10) == 20 and d.money == 130 and p:GetAttribute("Dinheiro") == 130, "com o passe: o dobro (" .. d.money .. ")")
	check(Robux.ganhar(p, 0) == 0 and Robux.ganhar(p, -5) == 0 and Robux.ganhar(p, "x") == 0 and d.money == 130, "nada a ganhar: nada muda")
	local q, e = sessao(402, { money = 0 })
	mercado.donos["402:1004"] = true
	mercado.falhas = 1
	Robux.carregou(q)
	check(e.robux.passes.dinheiro_dobro == true and Robux.ganhar(q, 7) == 14 and e.money == 14, "dono no Roblox (com uma falha, tenta de novo): dobro")
	local antes = mercado.consultas
	Robux.ganhar(q, 7)
	check(mercado.consultas == antes, "o ganho usa a cópia: não pergunta ao Roblox a cada segundo")
	check(Robux.ganhar(jogador(499), 5) == 0, "sem dados: nada")
end
do
	-- ProcessReceipt: pacotes de Solaris$
	local p = jogador(410)
	PlayerData.load(p)
	local store = lojas.PortoSolarisData_v1
	local d = PlayerData.get(p)
	local m0 = d.money
	local function recibo(pid, prod, uid) return { PurchaseId = pid, ProductId = prod, PlayerId = uid or 410, CurrencySpent = 49 } end
	avisos = {}
	check(Robux.processarRecibo(recibo("r1", 2001)) == SIM and d.money == m0 + 15000, "15.000 Solaris$")
	local salvo = store.dados.Player_410
	check(salvo and salvo.money == m0 + 15000 and salvo.robux.recibos.r1 and salvo.robux.recibos.r1.s == 15000 and salvo.robux.recibos.r1.k == "solaris_15k", "gravado antes do PurchaseGranted")
	check(#avisos == 1 and avisos[1][2]:find("15.000 Solaris$", 1, true) ~= nil, "recado de obrigado")
	check(Robux.processarRecibo(recibo("r2", 2002)) == SIM and d.money == m0 + 65000, "50.000 Solaris$")
	check(Robux.processarRecibo(recibo("r3", 2003)) == SIM and d.money == m0 + 215000, "150.000 Solaris$")
	local g = store.gravacoes
	check(Robux.processarRecibo(recibo("r1", 2001)) == SIM and d.money == m0 + 215000 and store.gravacoes == g, "PurchaseId repetido: PurchaseGranted sem dar de novo")
	-- outro servidor já entregou r4 (está no save, não nesta sessão): a mescla do UpdateAsync traz, não dá duas vezes
	store.dados.Player_410.robux.recibos.r4 = { t = os.time(), s = 50000, k = "solaris_50k" }
	check(Robux.processarRecibo(recibo("r4", 2002)) == SIM and d.money == m0 + 265000 and store.dados.Player_410.money == m0 + 265000, "entregue por outro servidor: uma vez só")
	-- save falhou: NotProcessedYet e nada fica
	store.falhar = true
	check(Robux.processarRecibo(recibo("r5", 2001)) == NAO and d.money == m0 + 265000 and d.robux.recibos.r5 == nil, "save falhou: NotProcessedYet, desfeito")
	store.falhar = false
	check(Robux.processarRecibo(recibo("r5", 2001)) == SIM and d.money == m0 + 280000, "o Roblox reenvia: agora entrega")
	check(Robux.processarRecibo(recibo("r6", 2001, 98765)) == NAO, "jogador fora do servidor: NotProcessedYet")
	check(Robux.processarRecibo(recibo("r7", 9999)) == NAO and Robux.processarRecibo(recibo("r8", 1004)) == NAO, "produto desconhecido (ou id de passe): NotProcessedYet")
	check(Robux.processarRecibo(nil) == NAO and Robux.processarRecibo({ ProductId = 2001, PlayerId = 410 }) == NAO, "recibo estragado: NotProcessedYet")
	-- dois recibos com o mesmo PurchaseId seguidos: o 2o chega enquanto o 1o ainda grava (Pendência fechada)
	local m1, gravar, dentro = d.money, store.UpdateAsync, nil
	store.UpdateAsync = function(self, k, fn)
		if dentro == nil then dentro = Robux.processarRecibo(recibo("r11", 2001)) end
		return gravar(self, k, fn)
	end
	local fora = Robux.processarRecibo(recibo("r11", 2001))
	store.UpdateAsync = gravar
	check(fora == SIM and dentro == NAO and d.money == m1 + 15000 and store.dados.Player_410.money == m1 + 15000, "mesmo PurchaseId ao mesmo tempo: paga uma vez")
	check(Robux.processarRecibo(recibo("r11", 2001)) == SIM and d.money == m1 + 15000, "o reenvio depois: PurchaseGranted sem pagar de novo")
	local q, e = sessao(411, { money = 10 })
	check(Robux.processarRecibo(recibo("r9", 2001, 411)) == NAO and e.money == 10 and e.robux.recibos.r9 == nil, "dados que não podem ser salvos: NotProcessedYet")
	PlayerData.release(p)
	check(Robux.processarRecibo(recibo("r10", 2001)) == NAO, "dados fechados: NotProcessedYet")
end
local function personagem(p)
	local char = Instance.new("Model")
	char.Name = p.Name
	local raiz = Instance.new("Part")
	raiz.Name = "HumanoidRootPart"
	raiz.Parent = char
	char.Parent = workspace
	p.Character = char
	return char, raiz
end
local function tags(raiz)
	local n = 0
	for _, c in ipairs(raiz:GetChildren()) do if c.Name == Robux.TAG_VIP.nome then n = n + 1 end end
	return n
end
do
	-- etiqueta VIP
	local p = sessao(420)
	local _, raiz = personagem(p)
	FIRE(Robux.servicos.Players.PlayerAdded, p)
	check(Robux.tagVip(p) == nil and p:GetAttribute("VIP") == nil and tags(raiz) == 0, "sem o Passe VIP: sem etiqueta")
	FIRE(mercado.PromptGamePassPurchaseFinished, p, 1005, true)
	local tag = raiz:FindFirstChild("TagVIP")
	check(tag ~= nil and tag.ClassName == "BillboardGui" and tag.Adornee == raiz, "comprou: etiqueta no HumanoidRootPart")
	check(tag and tag:FindFirstChild("Texto") and tag.Texto.Text == "VIP" and tag.StudsOffset.Y > 0, "escrito VIP, em cima da cabeça")
	check(p:GetAttribute("VIP") == true, "atributo VIP")
	Robux.tagVip(p)
	check(tags(raiz) == 1, "uma etiqueta só")
	local char2, raiz2 = personagem(p)
	FIRE(p.CharacterAdded, char2)
	check(tags(raiz2) == 1, "personagem novo (CharacterAdded): a etiqueta volta")
	-- passe na cópia do save: etiqueta ao carregar
	local q = sessao(421, { robux = { passes = { passe_vip = true } } })
	local _, raiz3 = personagem(q)
	Robux.carregou(q)
	check(tags(raiz3) == 1 and q:GetAttribute("VIP") == true, "Passe VIP do save: etiqueta ao carregar")
	local r = sessao(422)
	check(Robux.conceder(r, "passe_vip") == true and r:GetAttribute("VIP") == true, "sem personagem ainda: o atributo já vale")
	local v, dv = sessao(423)
	local okL, msgL = ShopService.peca(v, "solaris_gt", "neon", "dourado_vip")
	check(okL == false and msgL:find("Passe VIP", 1, true) ~= nil, "neon VIP trancado: o recado diz Passe VIP (" .. msgL .. ")")
	local _, msgA = ShopService.peca(v, "solaris_gt", "neon", "arcoiris")
	check(msgA:find("Passe VIP", 1, true) == nil, "outra exclusiva não fala do Passe VIP")
end
do
	-- neon arco-íris no cliente
	local eu = jogador(430)
	gplayers.LocalPlayer = eu
	eu:SetAttribute("Graficos", "alto")
	local cam = Instance.new("Camera")
	cam.CFrame = CFrame.new(0, 30, 60)
	workspace.CurrentCamera = cam
	local pasta = Instance.new("Folder")
	pasta.Name = "Cars"
	pasta.Parent = workspace
	local outro
	for id, o in pairs(require(shared.Pecas).opcoes.neon) do
		if not o.passe and not o.arcoiris then outro = id break end
	end
	local function carro(neon, x)
		local m = CarBuilder.build(CarCatalog.byId.solaris_gt, CFrame.new(x, 3, 0), nil, { neon = neon })
		m.Parent = pasta
		return m
	end
	local A, B, C = carro("arcoiris", 0), carro("arcoiris", 5000), carro(outro, 10)
	local PC = require(shared.PecasCarro)
	local function cor(m) local x = PC.partesNeon(m)[1] return x and x.Color end
	local corB, corC = cor(B), cor(C)
	check(A:GetAttribute("Arcoiris") == true and C:GetAttribute("Arcoiris") ~= true and corB ~= nil and corC ~= nil, "carros de teste (" .. tostring(outro) .. ")")
	local scr = Instance.new("LocalScript")
	scr:SetAttribute("Teste", true)
	_G.shared = {} -- o `shared` do Roblox (aqui `shared` é a pasta Shared)
	RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/NeonArcoiris.lua", scr)
	local K = _G.shared.NeonTeste
	check(K ~= nil, "ganchos de teste do neon")
	local function rodar(seg)
		local st = K.estado()
		local a, pnt = st.contagem.atualizacoes, st.contagem.pintados
		for _ = 1, math.floor(seg * 60 + 0.5) do K.passo(1 / 60) end
		return st.contagem.atualizacoes - a, st.contagem.pintados - pnt
	end
	local n, pnt = rodar(1)
	check(K.estado().hz == 10 and n == 10, "10 trocas por segundo no Alto (" .. n .. ")")
	check(pnt == n, "só o carro arco-íris no alcance é pintado (" .. pnt .. ")")
	local c1 = cor(A)
	rodar(0.5)
	local c2 = cor(A)
	check(c1 and c2 and (c1.R ~= c2.R or c1.G ~= c2.G or c1.B ~= c2.B), "a cor muda")
	check(cor(B).R == corB.R and cor(B).G == corB.G and cor(B).B == corB.B, "fora do alcance: não pinta")
	check(cor(C).R == corC.R and cor(C).G == corC.G and cor(C).B == corC.B, "sem o atributo Arcoiris: não pinta")
	eu:SetAttribute("Graficos", "baixo")
	FIRE(eu:GetAttributeChangedSignal("Graficos"))
	n = rodar(1)
	check(K.estado().hz == 4 and n == 4, "4 trocas por segundo no Baixo (" .. n .. ")")
	eu:SetAttribute("Graficos", "medio")
	FIRE(eu:GetAttributeChangedSignal("Graficos"))
	n = rodar(1)
	check(n == 10, "10 no Médio (" .. n .. ")")
	A.Parent = nil
	FIRE(pasta.ChildRemoved, A)
	check(K.estado().vistos[A] == nil, "carro guardado: esquecido")
	gplayers.LocalPlayer = nil
end

print(string.format("robux: %d checks, %d falhas", checks, fails))
print(fails == 0 and "ALL OK" or "FALHOU")

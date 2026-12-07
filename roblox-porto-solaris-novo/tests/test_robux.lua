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
for _, n in ipairs({ "CarBuilder", "PlayerData", "ShopService", "Robux" }) do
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
	-- etapa 1: só os carros VIP à venda (o resto entra nas próximas etapas)
	for chave in pairs(PRECOS) do
		local it = LojaRobux.porChave[chave]
		check(it and it.venda == (it.carro ~= nil), "à venda só os carros VIP nesta etapa: " .. chave)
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
	check(not LojaRobux.disponivel("dinheiro_dobro"), "com id mas fora de venda: não disponível")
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
local avisos = {}
Robux.iniciar(function(plr, texto, bom) table.insert(avisos, { plr, texto, bom }) end)
check(#mercado.PromptGamePassPurchaseFinished.handlers == 1, "ouve o fim da compra de passe")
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
	local ok2, msg2 = Robux.oferecer(p, "dinheiro_dobro")
	check(ok2 == false and #mercado.prompts == 1, "fora de venda nesta etapa: não abre (" .. msg2 .. ")")
	Robux.conceder(p, "carro_vulpes_vip")
	local ok3, msg3 = Robux.oferecer(p, "carro_vulpes_vip")
	check(ok3 == false and msg3:find("já tem") ~= nil and #mercado.prompts == 1, "já tem: não vende de novo")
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

print(string.format("robux: %d checks, %d falhas", checks, fails))
print(fails == 0 and "ALL OK" or "FALHOU")

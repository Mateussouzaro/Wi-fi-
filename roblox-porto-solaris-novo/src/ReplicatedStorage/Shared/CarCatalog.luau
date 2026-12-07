-- Catálogo de carros de Porto Solaris. Fonte única de dados para servidor e cliente.
-- topSpeed em studs/s (≈ km/h na HUD), torque por roda (N·stud), price em Solaris $ (0 = liberado).
-- model = nome do modelo em ReplicatedStorage.CarModels (os carros do pacote do dono, só o visual;
-- tools/extrair_carros.py). Sem o modelo, o CarBuilder monta o carro de blocos com length/color/stripe.
-- Os ids solaris_gt, marlin_rs, vento_s e corvo_gtr são os do jogo original: quem já comprou continua dono.
-- CarCatalog.list: os carros vendidos com Solaris$, do mais barato ao mais caro; CarCatalog.vip: as Edições VIP (Robux).
local CarCatalog = {}

local function car(id, name, model, category, price, topSpeed, torque, color, stripe)
	return {
		id = id,
		name = name,
		model = model,
		category = category,
		price = price,
		topSpeed = topSpeed,
		torque = torque,
		-- carro de blocos (reserva, se o modelo não carregar)
		length = 15,
		color = color,
		stripe = stripe,
	}
end

local BLACK, WHITE = Color3.fromRGB(20, 20, 24), Color3.fromRGB(240, 240, 245)

CarCatalog.list = {
	car("solaris_gt", "Superbo", "Superbo", "Rua", 0, 150, 9000, Color3.fromRGB(255, 120, 30), BLACK),
	car("aurion_b9", "Aurion B9", "Aurion B9", "Rua", 8000, 160, 9800, Color3.fromRGB(240, 240, 245), BLACK),
	car("pontis_g8", "Pontis G8", "Pontis G8", "Rua", 14000, 170, 10500, Color3.fromRGB(150, 20, 20), BLACK),
	car("marlin_rs", "Sora GT", "Sora GT", "Esportivo", 18000, 175, 11000, Color3.fromRGB(0, 160, 255), WHITE),
	car("kaiser_roadster", "Kaiser Roadster", "Kaiser Roadster", "Esportivo", 26000, 185, 11800, Color3.fromRGB(240, 240, 245), BLACK),
	car("trackhawk_srt", "Trackhawk SRT", "Trackhawk SRT", "Rua", 34000, 190, 12500, Color3.fromRGB(240, 240, 245), BLACK),
	car("vento_s", "Mustero Mach", "Mustero Mach", "Esportivo", 45000, 205, 13500, Color3.fromRGB(210, 20, 60), BLACK),
	car("brava_hellstar", "Brava Hellstar", "Brava Hellstar", "Esportivo", 58000, 212, 14200, Color3.fromRGB(240, 240, 245), BLACK),
	car("brava_charger", "Brava Charger Wide", "Brava Charger Wide", "Esportivo", 70000, 218, 14800, Color3.fromRGB(160, 160, 165), BLACK),
	car("corvo_gtr", "Vulpes GT-S", "Vulpes GT-S", "Super", 90000, 240, 16000, Color3.fromRGB(22, 22, 26), Color3.fromRGB(255, 210, 30)),
	car("cadenza_v", "Cadenza V", "Cadenza V", "Super", 120000, 245, 16500, Color3.fromRGB(150, 0, 0), BLACK),
	car("toro_suv", "Toro SUV", "Toro SUV", "Super", 160000, 250, 17500, Color3.fromRGB(208, 160, 39), BLACK),
	car("mistral_w16", "Mistral W16", "Mistral W16", "Super", 250000, 270, 19000, Color3.fromRGB(30, 40, 60), BLACK),
}

-- Edições VIP: o mesmo modelo de um carro do porto (base), com pintura de fábrica cromada ou dourada (acabamento:
-- CarPaint.ACABAMENTOS, na cor color), neon de fábrica (neonCor, até o jogador pôr outro na Oficina) e mais
-- desempenho, sem passar do Mistral W16. Vendidas só com Robux (passe = chave em Shared/LojaRobux), nunca com
-- Solaris$: price = nil e ficam fora de CarCatalog.list (concessionária, rodas da Oficina e a escada de preços).
-- Só foram escolhidos carros cuja pintura não tem SurfaceAppearance (com ela o cromo/ouro não aparece).
local base: { [string]: any } = {}
for _, def in CarCatalog.list do
	base[def.id] = def
end
local function vip(baseId: string, name: string, topSpeed: number, torque: number, acabamento: string, color: Color3, neonCor: Color3, passe: string)
	local b = base[baseId]
	return {
		id = baseId .. "_vip",
		name = name,
		model = b.model,
		category = "VIP",
		price = nil,
		topSpeed = topSpeed,
		torque = torque,
		length = 15,
		color = color,
		stripe = BLACK,
		vip = true,
		base = baseId,
		passe = passe,
		acabamento = { body = acabamento },
		neonCor = neonCor,
	}
end

CarCatalog.vip = {
	vip("marlin_rs", "Sora GT VIP", 200, 12800, "cromo", Color3.fromRGB(200, 205, 215), Color3.fromRGB(0, 255, 200), "carro_sora_vip"),
	vip("brava_charger", "Brava Charger VIP", 232, 15800, "cromo", Color3.fromRGB(38, 38, 44), Color3.fromRGB(190, 255, 0), "carro_charger_vip"),
	vip("corvo_gtr", "Vulpes GT-S VIP", 258, 17600, "ouro", Color3.fromRGB(230, 180, 50), Color3.fromRGB(255, 190, 40), "carro_vulpes_vip"),
}

-- Todos os carros: os 13 de Solaris$ e, no fim, as Edições VIP. CarCatalog.byId acha qualquer um.
CarCatalog.todos = table.clone(CarCatalog.list)
for _, def in ipairs(CarCatalog.vip) do
	table.insert(CarCatalog.todos, def)
end

CarCatalog.byId = {}
for _, def in CarCatalog.todos do
	CarCatalog.byId[def.id] = def
end

return CarCatalog

-- Catálogo de carros de Porto Solaris. Fonte única de dados para servidor e cliente.
-- topSpeed em studs/s (≈ km/h na HUD), torque por roda (N·stud), price em Solaris $ (0 = liberado).
local CarCatalog = {}

CarCatalog.list = {
	{
		id = "solaris_gt",
		name = "Solaris GT",
		price = 0,
		topSpeed = 150,
		torque = 9000,
		length = 14,
		color = Color3.fromRGB(255, 120, 30),
		stripe = Color3.fromRGB(20, 20, 24),
	},
	{
		id = "marlin_rs",
		name = "Marlin RS",
		price = 18000,
		topSpeed = 175,
		torque = 11000,
		length = 14.5,
		color = Color3.fromRGB(0, 160, 255),
		stripe = Color3.fromRGB(240, 240, 245),
	},
	{
		id = "vento_s",
		name = "Vento S",
		price = 45000,
		topSpeed = 205,
		torque = 13500,
		length = 15,
		color = Color3.fromRGB(210, 20, 60),
		stripe = Color3.fromRGB(15, 15, 18),
	},
	{
		id = "corvo_gtr",
		name = "Corvo GTR",
		price = 90000,
		topSpeed = 240,
		torque = 16000,
		length = 15.5,
		color = Color3.fromRGB(22, 22, 26),
		stripe = Color3.fromRGB(255, 210, 30),
	},
}

CarCatalog.byId = {}
for _, def in CarCatalog.list do
	CarCatalog.byId[def.id] = def
end

return CarCatalog

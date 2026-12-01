-- Modelos3D (ModuleScript in ReplicatedStorage): the craques sculpted in 3D (tools/gen_craque.py), uploaded by
-- tools/enviar_craque3d.py to the owner's account. Per craque: the Model asset (its pieces, UVs only), each
-- piece's texture, each piece's box in studs (feet on y = 0, face to -Z), the hip/shoulder pivots and the
-- default jersey colour (the jersey texels are see-through: the piece's Color shows, so mutations recolour it).
local M = {}
M.banana = {
	modelo = 95413826867756,
	texturas = { Corpo = "rbxassetid://88391174745989", BracoE = "rbxassetid://139403229603538", PernaE = "rbxassetid://105793168678333", BracoD = "rbxassetid://93638833092292", PernaD = "rbxassetid://79069606738233", Bola = "rbxassetid://80868984436468" },
	caixas = {
		Corpo = { min = { -1.4848, 1.8813, -1.0832 }, max = { 1.4835, 7.7063, 1.0844 } },
		BracoE = { min = { -1.8461, 2.5822, -0.518 }, max = { -0.813, 4.0656, 0.205 } },
		PernaE = { min = { -0.7561, 0.0016, -0.7254 }, max = { -0.1433, 2.355, 0.3265 } },
		BracoD = { min = { 0.8115, 2.5829, -0.5172 }, max = { 1.848, 4.0666, 0.2065 } },
		PernaD = { min = { 0.1439, 0.0016, -0.7254 }, max = { 0.7567, 2.3564, 0.3265 } },
		Bola = { min = { 0.7341, 0.0017, -1.8679 }, max = { 2.1691, 1.44, -0.4311 } },
	},
	pivos = { BracoD = { 1.02, 3.86, 0.0 }, BracoE = { -1.02, 3.86, 0.0 }, PernaD = { 0.42, 2.15, 0.0 }, PernaE = { -0.42, 2.15, 0.0 } },
	camisa = { 40, 120, 230 },
}
M.capivara = {
	modelo = 104467150799413,
	texturas = { Corpo = "rbxassetid://88686375932118", BracoE = "rbxassetid://120078042349098", PernaE = "rbxassetid://87843209227497", BracoD = "rbxassetid://139049847216957", PernaD = "rbxassetid://137547093649163", Bola = "rbxassetid://138588275952782" },
	caixas = {
		Corpo = { min = { -1.7251, 1.9593, -1.9074 }, max = { 1.7249, 6.45, 1.3591 } },
		BracoE = { min = { -1.9263, 2.9122, -0.5047 }, max = { -0.963, 4.377, 0.3076 } },
		PernaE = { min = { -0.9081, 0.0016, -0.7466 }, max = { -0.2531, 2.5971, 0.395 } },
		BracoD = { min = { 0.9654, 2.9135, -0.5053 }, max = { 1.9276, 4.3769, 0.3063 } },
		PernaD = { min = { 0.2509, 0.0016, -0.7466 }, max = { 0.9069, 2.5936, 0.398 } },
		Bola = { min = { 0.9841, 0.0017, -2.0179 }, max = { 2.4191, 1.44, -0.5811 } },
	},
	pivos = { BracoD = { 1.22, 4.12, 0.05 }, BracoE = { -1.22, 4.12, 0.05 }, PernaD = { 0.55, 2.3, 0.1 }, PernaE = { -0.55, 2.3, 0.1 } },
	camisa = { 250, 210, 40 },
}
return M

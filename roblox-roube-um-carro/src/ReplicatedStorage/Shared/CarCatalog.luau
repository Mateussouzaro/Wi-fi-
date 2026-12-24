-- Os 36 carros ORIGINAIS (design/brief.md §3). Sem marcas, logos ou nomes de modelos reais (tests/test_catalogo.lua
-- tem a lista proibida). Adaptado do formato do CarCatalog do Porto Solaris Novo.
-- Cada carro: id (snake_case, chave do save), nome (pt-BR), categoria (Config.CATEGORIAS), raridade (índice r),
-- fator f (1,0 a 2,0: preço e renda dentro da raridade), cores { principal, detalhe },
-- visual = { codigo = categoria } ou { malha = nome em Ids.malhas, codigo = categoria } (sem id, o CarBuilder usa a forma).
local Config = require(script.Parent.Config)

local CarCatalog = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

-- { id, nome, categoria, cor principal, cor detalhe } por raridade, na ordem do fator (1,0 … 2,0)
local DADOS = {
	{ -- Comum
		{ "bolinha", "Bolinha", "popular", rgb(255, 214, 90), rgb(60, 60, 70) },
		{ "tijolinho", "Tijolinho", "popular", rgb(200, 90, 60), rgb(240, 240, 240) },
		{ "caixote", "Caixote", "popular", rgb(120, 170, 220), rgb(40, 40, 50) },
		{ "rodinha", "Rodinha", "popular", rgb(150, 220, 120), rgb(50, 50, 60) },
		{ "chiclete", "Chiclete", "popular", rgb(255, 140, 190), rgb(255, 255, 255) },
		{ "marmita", "Marmita", "sedan", rgb(210, 210, 200), rgb(90, 70, 50) },
		{ "pastel", "Pastel", "sedan", rgb(240, 200, 120), rgb(160, 90, 40) },
	},
	{ -- Incomum
		{ "sabia", "Sabiá", "sedan", rgb(190, 120, 70), rgb(250, 230, 190) },
		{ "tucano", "Tucano", "sedan", rgb(30, 30, 35), rgb(255, 150, 30) },
		{ "jabuti", "Jabuti", "suv", rgb(90, 130, 70), rgb(200, 180, 110) },
		{ "capivara", "Capivara", "suv", rgb(150, 110, 75), rgb(70, 50, 35) },
		{ "cometa_azul", "Cometa Azul", "esportivo", rgb(40, 110, 240), rgb(255, 255, 255) },
		{ "pacoca", "Paçoca", "classico", rgb(215, 170, 110), rgb(120, 80, 45) },
	},
	{ -- Raro
		{ "relampago", "Relâmpago", "esportivo", rgb(255, 230, 40), rgb(30, 30, 35) },
		{ "furacao_mirim", "Furacão Mirim", "esportivo", rgb(70, 200, 230), rgb(255, 255, 255) },
		{ "garoa_gt", "Garoa GT", "esportivo", rgb(140, 150, 170), rgb(40, 200, 255) },
		{ "onca", "Onça", "suv", rgb(230, 160, 40), rgb(40, 30, 20) },
		{ "tamandua", "Tamanduá", "suv", rgb(110, 95, 85), rgb(230, 220, 200) },
		{ "brisa", "Brisa", "classico", rgb(160, 225, 210), rgb(250, 250, 245) },
	},
	{ -- Épico
		{ "trovao", "Trovão", "supercarro", rgb(60, 50, 140), rgb(255, 220, 60) },
		{ "vendaval", "Vendaval", "supercarro", rgb(230, 240, 255), rgb(60, 140, 255) },
		{ "lobo_guara", "Lobo-Guará", "esportivo", rgb(220, 90, 30), rgb(30, 25, 25) },
		{ "faisca", "Faísca", "corrida", rgb(255, 70, 50), rgb(255, 255, 255) },
		{ "boto_rosa", "Boto Rosa", "classico", rgb(250, 150, 180), rgb(255, 240, 245) },
	},
	{ -- Lendário (malha depois)
		{ "dragao_do_asfalto", "Dragão do Asfalto", "hipercarro", rgb(190, 20, 30), rgb(255, 190, 40) },
		{ "fenix", "Fênix", "supercarro", rgb(255, 120, 20), rgb(255, 220, 80) },
		{ "curupira", "Curupira", "corrida", rgb(40, 170, 70), rgb(255, 110, 30) },
		{ "coroa_de_ouro", "Coroa de Ouro", "classico", rgb(255, 200, 50), rgb(120, 30, 40) },
	},
	{ -- Mítico
		{ "saci_turbo", "Saci Turbo", "hipercarro", rgb(200, 20, 30), rgb(30, 30, 30) },
		{ "boitata", "Boitatá", "hipercarro", rgb(255, 110, 0), rgb(40, 80, 255) },
		{ "iara", "Iara", "corrida", rgb(20, 160, 170), rgb(220, 255, 250) },
	},
	{ -- Secreto
		{ "fantasma", "Fantasma", "secreto", rgb(230, 235, 250), rgb(0, 255, 230) },
		{ "disco_voador", "Disco Voador", "secreto", rgb(150, 160, 175), rgb(120, 255, 80) },
		{ "nave_neon", "Nave Neon", "secreto", rgb(25, 25, 35), rgb(0, 255, 230) },
	},
	{ -- Edição Limitada
		{ "cometa_arco_iris", "Cometa Arco-Íris", "hipercarro", rgb(255, 255, 255), rgb(255, 80, 200) },
		{ "diamante_real", "Diamante Real", "supercarro", rgb(190, 235, 255), rgb(255, 255, 255) },
	},
}

--- Lista na ordem do catálogo (raridade, depois fator). CarCatalog.porId[id] e CarCatalog.daRaridade[r] para busca.
CarCatalog.lista = {}
CarCatalog.porId = {}
CarCatalog.daRaridade = {}

for r, carros in ipairs(DADOS) do
	CarCatalog.daRaridade[r] = {}
	local n = #carros
	for i, d in ipairs(carros) do
		local fator = n > 1 and math.floor((1 + (i - 1) / (n - 1)) * 100 + 0.5) / 100 or 1
		local visual = { codigo = d[3] }
		if r >= Config.R.lendario then visual.malha = d[1] end
		local carro = {
			id = d[1], nome = d[2], categoria = d[3], raridade = r, fator = fator,
			cores = { principal = d[4], detalhe = d[5] }, visual = visual,
		}
		table.insert(CarCatalog.lista, carro)
		table.insert(CarCatalog.daRaridade[r], carro)
		CarCatalog.porId[carro.id] = carro
	end
end

--- O carro pelo id, ou nil.
function CarCatalog.get(id: string)
	return CarCatalog.porId[id]
end

return CarCatalog

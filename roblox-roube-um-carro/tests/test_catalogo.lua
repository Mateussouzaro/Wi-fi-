-- Catálogo e raridades (etapa A): 36 carros, 8 raridades, ids únicos, nenhuma marca real, chances somam 100%.
-- bash tests/run_all.sh test_catalogo
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Cat = require(SHARED.CarCatalog)
local Ids = require(SHARED.Ids)

check(#Config.RARIDADES == 8, "8 raridades")
check(#Cat.lista == 36, "36 carros (" .. #Cat.lista .. ")")
local POR_R = { 7, 6, 6, 5, 4, 3, 3, 2 }
for r, n in ipairs(POR_R) do check(#Cat.daRaridade[r] == n, "raridade " .. r .. " tem " .. n .. " carros") end

local cats = {}
for _, c in ipairs(Config.CATEGORIAS) do cats[c] = true end
check(#Config.CATEGORIAS == 9, "9 categorias")
local ids, nomes, usadas = {}, {}, {}
for _, c in ipairs(Cat.lista) do
	check(not ids[c.id], "id único: " .. c.id)
	check(not nomes[c.nome], "nome único: " .. c.nome)
	ids[c.id], nomes[c.nome] = true, true
	check(c.id:match("^[a-z_]+$") ~= nil, "id snake_case ascii: " .. c.id)
	check(cats[c.categoria], "categoria válida: " .. c.id)
	usadas[c.categoria] = true
	check(c.fator >= 1 and c.fator <= 2, "fator em [1,2]: " .. c.id)
	check(c.cores.principal and c.cores.detalhe and c.cores.principal.R ~= nil, "cores: " .. c.id)
	check(c.visual.codigo == c.categoria, "forma de código de reserva: " .. c.id)
	if c.raridade >= Config.R.lendario then
		check(type(c.visual.malha) == "string" and Ids.malhas[c.visual.malha] ~= nil, "Lendário+ aponta para Ids.malhas: " .. c.id)
	else
		check(c.visual.malha == nil, "Comum..Épico só código: " .. c.id)
	end
	check(Cat.get(c.id) == c, "get: " .. c.id)
end
for _, c in ipairs(Config.CATEGORIAS) do check(usadas[c], "categoria usada por algum carro: " .. c) end
for r = 1, 8 do
	local l = Cat.daRaridade[r]
	check(l[1].fator == 1 and l[#l].fator == 2, "fatores da raridade " .. r .. " vão de 1,0 a 2,0")
end
check(Cat.get("bolinha") and Cat.get("bolinha").raridade == 1, "Bolinha (presente) é Comum")
check(Cat.get(Config.ECONOMIA.CARRO_PRESENTE) ~= nil, "carro de presente existe")

-- nenhuma marca, modelo real ou logo (sem acento, minúsculas, como palavra solta ou dentro do id)
local MARCAS = { "ferrari", "lamborghini", "bugatti", "porsche", "mclaren", "dodge", "ford", "mustang", "chevrolet", "chevy",
	"bmw", "audi", "mercedes", "benz", "toyota", "nissan", "honda", "tesla", "koenigsegg", "pagani", "jeep", "volkswagen", "vw",
	"fiat", "hyundai", "kia", "mazda", "subaru", "lexus", "jaguar", "maserati", "bentley", "rolls", "royce", "aston", "martin",
	"lotus", "corvette", "camaro", "charger", "challenger", "skyline", "supra", "civic", "corolla", "beetle", "fusca", "gol",
	"uno", "veyron", "chiron", "huracan", "aventador", "cayenne", "gtr", "renault", "peugeot", "citroen", "volvo", "mini", "cadillac",
	"lincoln", "chrysler", "ram", "gmc", "buick", "pontiac", "alfa", "romeo", "rimac", "lucid", "rivian", "ssc", "hennessey", "landrover", "rover" }
local function semAcento(s)
	local t = { ["á"] = "a", ["à"] = "a", ["â"] = "a", ["ã"] = "a", ["é"] = "e", ["ê"] = "e", ["í"] = "i", ["ó"] = "o", ["ô"] = "o", ["õ"] = "o", ["ú"] = "u", ["ç"] = "c",
		["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ç"] = "c", ["Ê"] = "e", ["Ô"] = "o", ["Ã"] = "a" }
	for a, b in pairs(t) do s = s:gsub(a, b) end
	return s:lower()
end
for _, c in ipairs(Cat.lista) do
	local nome = semAcento(c.nome)
	local palavras = " " .. nome:gsub("[^%w]+", " ") .. " " .. c.id:gsub("_", " ") .. " "
	for _, m in ipairs(MARCAS) do
		check(not palavras:find(" " .. m .. " ", 1, true), "sem marca '" .. m .. "' em " .. c.nome)
		if #m >= 4 then check(not (nome:gsub("[^%w]", "")):find(m, 1, true), "sem marca '" .. m .. "' dentro de " .. c.nome) end
	end
end

-- chances: tabela base soma 100; Limitada só em evento
local soma = 0
for _, r in ipairs(Config.RARIDADES) do soma = soma + r.chance end
check(near(soma, 100, 1e-9), "chances da tabela somam 100% (" .. soma .. ")")
check(Config.RARIDADES[8].soEvento == true, "Edição Limitada só em evento")
for r = 2, 8 do check(Config.RARIDADES[r].chance < Config.RARIDADES[r - 1].chance, "raridade " .. r .. " mais rara que a anterior") end

-- ids: universo e lugar definidos (publicar liberado), malhas dos 12 Lendário+
check(Ids.universo == 10781707792, "Ids.universo")
check(Ids.lugar == 111847059153946, "Ids.lugar")
local nm = 0
for _ in pairs(Ids.malhas) do nm = nm + 1 end
check(nm == 12, "12 malhas Lendário+ em config/ids.json (" .. nm .. ")")
FIM()

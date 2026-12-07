-- Contratos congelados na etapa A (Remotes, Esquema, GarageHandle, CarBuilder.build, MapHandle). Dono: etapa A.
-- B, C, D e E devem manter este teste passando; mudar contrato = pedir ao Diretor Técnico.
dofile("tests/comum.lua")
local Remotes = require(SHARED.Remotes)
local Esquema = require(SHARED.Esquema)
local Cat = require(SHARED.CarCatalog)
local Config = require(SHARED.Config)

-- Remotes: validação de tipos (base do anti-exploit)
check(Remotes.validar("Comprar", 3), "Comprar(número)")
check(not Remotes.validar("Comprar", "3") and not Remotes.validar("Comprar") and not Remotes.validar("Comprar", 0 / 0), "Comprar recusa string, nada e NaN")
check(not Remotes.validar("Comprar", math.huge) and not Remotes.validar("Comprar", 1, 2), "Comprar recusa inf e argumento a mais")
check(Remotes.validar("ComprarUpgrade", "vaga") and Remotes.validar("ComprarUpgrade", "decoracao", "vaso"), "argumento opcional")
check(not Remotes.validar("ComprarUpgrade", "decoracao", 5), "opcional com tipo errado")
check(not Remotes.validar("NaoExiste"), "remoto desconhecido")
check(Remotes.validar("Golpear", 42) and Remotes.validar("SoltarRoubo"), "pedidos")
local pasta = Remotes.criar(RS)
local n = 0
for _, grupo in ipairs({ Remotes.FUNCOES, Remotes.PEDIDOS, Remotes.EVENTOS }) do
	for nome in pairs(grupo) do
		n = n + 1
		check(pasta:FindFirstChild(nome) ~= nil, "remoto criado: " .. nome)
	end
end
local r = Remotes.obter(RS)
check(r.Comprar.ClassName == "RemoteFunction" and r.Aviso.ClassName == "RemoteEvent", "obter devolve os remotos")

-- Esquema
local s = Esquema.novo()
check(s.versao == 1 and s.upgrades.vagas == Config.UPGRADES.VAGAS_INICIAIS and next(s.carros) == nil, "save novo")
local velho = { dinheiro = 50, carros = { ["u1"] = { id = "bolinha", vaga = 1 } }, upgrades = { portao = 2 } }
Esquema.migrar(velho)
check(velho.dinheiro == 50 and velho.carros.u1.id == "bolinha" and velho.upgrades.portao == 2 and velho.upgrades.vagas == 6 and velho.prefs.graficos == "auto", "migrar completa sem apagar")
check(Esquema.novo().carros ~= Esquema.novo().carros, "cópias independentes")

-- MapHandle / GarageHandle (stubs da etapa A; B troca o miolo)
local MapBuilder = require(MODS.MapBuilder)
local GB = require(MODS.GarageBuilder)
local mapa = MapBuilder.build(workspace)
check(mapa.model and mapa.esteira.comprimento == Config.ESTEIRA.COMPRIMENTO and mapa.spawn, "MapHandle")
check(#mapa.garagens == Config.GARAGEM.QUANTIDADE, "8 garagens")
check(type(mapa.areas) == "table" and type(mapa.proibidas) == "table", "áreas e proibidas")
for i, g in ipairs(mapa.garagens) do
	check(g.indice == i and g.model:GetAttribute("Indice") == i, "garagem " .. i .. ": índice")
	check(#g.vagas == Config.GARAGEM.VAGAS, "garagem " .. i .. ": 20 vagas")
	check(g.vagas[1].cf and g.vagas[1].part, "vaga tem cf e part")
	check(g.portao.barreira and type(g.portao.setTrancado) == "function", "portão")
	check(g.painel and g.placa and g.tapetes.coleta and g.tapetes.evento and g.vitrine and g.area and g.entrada, "painel, placa, tapetes, vitrine, área, entrada")
	check(GB.dentro(g, g.vagas[1].cf.Position + Vector3.new(0, 2, 0)), "vaga 1 fica dentro da área")
	check(not GB.dentro(g, g.entrada.Position), "entrada fica fora")
end
mapa.garagens[1].portao.setTrancado(true)
check(mapa.garagens[1].portao.barreira.CanCollide == true and mapa.garagens[1].model:GetAttribute("Trancada") == true, "setTrancado")

-- CarBuilder.build (stub; D troca o miolo)
local CB = require(MODS.CarBuilder)
for _, c in ipairs(Cat.lista) do
	local m = CB.build(c, CFrame.new(0, 0, 0), { uid = "u-" .. c.id, donoId = 7 })
	check(m.Name == c.id and m.PrimaryPart and m.PrimaryPart.Name == "Corpo", "carro " .. c.id .. ": Model e Corpo")
	check(m:GetAttribute("CarroId") == c.id and m:GetAttribute("Raridade") == c.raridade and m:GetAttribute("Uid") == "u-" .. c.id and m:GetAttribute("DonoId") == 7, "atributos " .. c.id)
	check(CB.temMalha(c) == false, "sem id de malha ainda: " .. c.id)
end
local mini = CB.build(Cat.get("bolinha"), CFrame.new(), { escala = 0.3, ancorado = false })
check(mini.PrimaryPart.Anchored == false and mini.PrimaryPart.Size.Z < CB.TAMANHO.Z, "miniatura")
-- Main.server e Main.client (stubs) rodam sem erro
local m2 = RUNSCRIPT("tests/_lua/ServerScriptService/Main.lua", Instance.new("Script"))
check(m2 and #m2.garagens == 8, "Main.server monta o mapa")
local rc = RUNSCRIPT("tests/_lua/StarterPlayer/StarterPlayerScripts/Main.lua")
check(rc and rc.Estado ~= nil, "Main.client obtém os remotos")
FIM()

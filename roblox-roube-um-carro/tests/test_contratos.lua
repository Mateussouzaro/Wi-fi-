-- Contratos congelados na etapa A (Remotes, Esquema, GarageHandle, CarBuilder.build, MapHandle) e na v2 (G1.0:
-- Remotes v2, Esquema v2, Config.RECURSOS, stubs dos módulos novos, Boot, CorredorHandle). Dono: G1.0.
-- Todas as etapas devem manter este teste passando; mudar contrato = pedir ao Diretor Técnico.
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
check(s.versao == 2 and s.upgrades.vagas == Config.BASES.VAGAS_INICIAIS and s.upgrades.vagas == 8 and next(s.carros) == nil, "save novo (v2, 8 vagas)")
check(type(s.colecao) == "table" and type(s.rastros) == "table" and type(s.pinturas) == "table" and type(s.boostsAte) == "table" and s.arremessos == 0, "save novo: campos v2")
local velho = { dinheiro = 50, carros = { ["u1"] = { id = "bolinha", vaga = 1 } }, upgrades = { portao = 2 } }
Esquema.migrar(velho)
check(velho.dinheiro == 50 and velho.carros.u1.id == "bolinha" and velho.upgrades.portao == 2 and velho.upgrades.vagas == 8 and velho.prefs.graficos == "auto", "migrar completa sem apagar")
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
check(m2 and #m2.garagens == Config.BASES.QUANTIDADE and #m2.garagens == 10, "Main.server (Boot) monta o mapa v2 com 10 bases")
local rc = RUNSCRIPT("tests/_lua/StarterPlayer/StarterPlayerScripts/Main.lua")
check(rc and rc.Estado ~= nil, "Main.client obtém os remotos")

-- ================================================================ v2 (G1.0)
-- Migração v1 -> v2 sem perda (dinheiro, carros, vagas, upgrades, xp, recibos, prefs)
local v1 = { versao = 1, dinheiro = 123456, presenteDado = true, xp = 5000,
	carros = { a = { id = "bolinha", vaga = 1 }, b = { id = Cat.lista[#Cat.lista].id, vaga = 9 } },
	upgrades = { vagas = 12, expansao = 2, portao = 3, bonusRenda = 4, iluminacao = 2, decoracao = { vaso = true } },
	conquistas = { primeira_compra = true }, recibos = { ["r-1"] = true }, prefs = { graficos = "baixo", musica = false, sons = true },
	stats = { compras = 7, roubos = 2, defesas = 1, rendaAcumulada = 999, carrosVistos = { bolinha = true } }, escudoRecargaAte = 77 }
Esquema.migrar(v1)
check(v1.versao == 2 and Esquema.VERSAO == 2, "migra para a versão 2")
check(v1.dinheiro == 123456 and v1.xp == 5000 and v1.presenteDado == true, "v1->v2: dinheiro, xp, presente")
check(v1.carros.a.id == "bolinha" and v1.carros.a.vaga == 1 and v1.carros.b.vaga == 9, "v1->v2: carros e vagas")
check(v1.upgrades.vagas == 12 and v1.upgrades.expansao == 2 and v1.upgrades.portao == 3 and v1.upgrades.bonusRenda == 4
	and v1.upgrades.iluminacao == 2 and v1.upgrades.decoracao.vaso == true, "v1->v2: upgrades guardados")
check(v1.recibos["r-1"] and v1.conquistas.primeira_compra and v1.prefs.graficos == "baixo" and v1.prefs.musica == false, "v1->v2: recibos, conquistas, prefs")
check(v1.stats.compras == 7 and v1.stats.rendaAcumulada == 999 and v1.stats.entregas == 0 and v1.escudoRecargaAte == 77, "v1->v2: stats antigos + novos")
check(v1.colecao.bolinha == true and v1.colecao[Cat.lista[#Cat.lista].id] == true, "v1->v2: coleção semeada com os carros do jogador")
check(v1.rastroAtivo == "" and next(v1.boostsAte) == nil and v1.arremessos == 0, "v1->v2: campos novos vazios")
local v2 = Esquema.migrar({ versao = 2, colecao = { bolinha = true }, carros = {} })
check(v2.colecao.bolinha == true and v2.versao == 2, "v2 migrado de novo não muda")
check(Esquema.migrar(nil).versao == 2, "lixo vira save novo")

-- Config v2 (decisões do dono 2026-12-08)
check(Config.BASES.QUANTIDADE == 10 and Config.BASES.VAGAS_INICIAIS == 8, "10 bases, 8 vagas iniciais")
check(Config.COLECAO.BONUS_POR_RARIDADE == 0.05, "álbum: +5% por raridade completa")
for _, k in ipairs({ "CORREDOR", "ARREMESSO", "LONA", "CARREGAR", "DONO", "SNIPER", "BARRACAS", "BOOSTS", "LANCHES", "FUSAO", "COLECAO", "RECURSOS", "MAPA_V2" }) do
	check(type(Config[k]) == "table", "Config." .. k)
end
check(Config.CORREDOR.FAIXAS == 10 and Config.CORREDOR.FAIXA_COMPRIMENTO == 40 and #Config.CORREDOR.BIOMAS == 10, "corredor 10 × 40")
check(#Config.BARRACAS.LISTA == Config.MAPA_V2.PRACA_BARRACAS, "7 barracas")
for _, k in ipairs({ "esteira", "compra", "rouboPvP", "escudo", "travaPortao" }) do check(Config.RECURSOS[k] == false, "recurso desligado: " .. k) end

-- Remotes v2
check(Remotes.validar("Arremesso", "iniciar") and Remotes.validar("Arremesso", "soltar", 12.5), "Arremesso")
check(not Remotes.validar("Arremesso", "soltar", 0 / 0) and not Remotes.validar("Arremesso", 1), "Arremesso recusa NaN e tipo errado")
check(Remotes.validar("Pegar", 3) and not Remotes.validar("Pegar", "3"), "Pegar(pontoId)")
check(Remotes.validar("Barraca", "vender", "", "uid") and Remotes.validar("Barraca", "bonus", "ima") and not Remotes.validar("Barraca", "bonus"), "Barraca")
check(Remotes.validar("Fusao", "a", "b", "c") and not Remotes.validar("Fusao", "a", "b"), "Fusao(3 uids)")
check(Remotes.validar("Colecao") and not Remotes.validar("Colecao", 1), "Colecao")
for _, n in ipairs({ "Chave", "Entrega", "Pego", "ColecaoNova" }) do check(Remotes.EVENTOS[n] ~= nil, "evento v2: " .. n) end
for _, n in ipairs({ "Ponto", "Lona", "Dono", "Sniper", "Workspace" }) do check(type(Remotes.ATRIBUTOS[n]) == "table", "atributos v2: " .. n) end
check(not Remotes.ligado("Comprar", Config.RECURSOS) and not Remotes.ligado("IniciarRoubo", Config.RECURSOS) and Remotes.ligado("Arremesso", Config.RECURSOS), "Remotes.ligado")
check(Remotes.ligado("Comprar", { esteira = true }), "ligado com a flag")
check(pasta:FindFirstChild("Arremesso") and pasta.Arremesso.ClassName == "RemoteFunction" and pasta:FindFirstChild("Chave").ClassName == "RemoteEvent", "remotos v2 criados")

-- Boot (esqueleto) e serviços
local Boot = require(MODS.Boot)
local chaves = {}
for _, sv in ipairs(Boot.servicos(Config.RECURSOS)) do chaves[sv.chave] = true end
check(not chaves.esteira and not chaves.conc and not chaves.roubo and chaves.dados and chaves.arremesso and chaves.fusao, "Boot.servicos respeita RECURSOS")
check(#Boot.servicos({ esteira = true, compra = true, rouboPvP = true, donoNPC = true, vooChave = true }) == #Boot.SERVICOS, "tudo ligado = todos os serviços")
local dg = Boot.diagnosticoVazio()
for _, k in ipairs({ "partes", "bases", "spawn", "remotos", "ligados", "erros", "autoRun" }) do check(dg[k] ~= nil, "Diagnostico." .. k) end
check(type(Boot.iniciar) == "function", "Boot.iniciar existe")

-- stubs: API documentada existe e não quebra
local API = {
	Arremesso = { "iniciar", "passo", "sair", "iniciarMedidor", "soltar", "ponto", "levado", "devolvido" },
	Lona = { "iniciar", "passo", "sair", "cobrir", "revelar" },
	Carregar = { "iniciar", "passo", "sair", "pegar", "carregando", "entregar", "devolver", "atordoar", "velocidade" },
	DonoNPC = { "iniciar", "passo", "sair", "criar", "assustar", "perseguindo" },
	Sniper = { "iniciar", "passo", "sair", "alvo" },
	Barracas = { "iniciar", "passo", "sair", "comprar", "vender", "ativo" },
	Fusao = { "iniciar", "passo", "sair", "fundir" },
	Corredor = { "layout", "build" },
}
for nome, fns in pairs(API) do
	local M = require(MODS[nome])
	for _, f in ipairs(fns) do check(type(M[f]) == "function", nome .. "." .. f) end
end
check(select(2, require(MODS.Fusao).fundir(nil, {})) == "invalido", "Fusao.fundir sem jogador recusa (G3: miolo pronto)")

-- CorredorHandle
local Corr = require(MODS.Corredor)
local ch = Corr.build(workspace, CFrame.new(0, 0, 100))
check(ch.model and ch.model.Parent == workspace and type(ch.erros) == "table", "CorredorHandle: model e erros")
local npts, porFaixa = 0, {}
for id, pt in pairs(ch.pontos) do
	npts = npts + 1
	porFaixa[pt.faixa] = (porFaixa[pt.faixa] or 0) + 1
	check(pt.id == id and pt.cf and math.abs(pt.pos.X) <= Config.CORREDOR.LARGURA / 2, "ponto " .. id)
	local z0, z1 = ch.faixas[pt.faixa].z0, ch.faixas[pt.faixa].z1
	check(pt.pos.Z >= z0 and pt.pos.Z < z1, "ponto " .. id .. " dentro da faixa")
end
check(npts == 50 and #ch.faixas == 10, "50 pontos em 10 faixas")
check(porFaixa[1] == 6 and porFaixa[3] == 6 and porFaixa[4] == 5 and porFaixa[7] == 5 and porFaixa[8] == 4 and porFaixa[10] == 4, "6/5/4 pontos")
check(#ch.telhados == 1 and ch.telhados[1].faixa == 10 and ch.telhados[1].pos and ch.telhados[1].cf and ch.telhados[1].olho, "1 poleiro: a torre do fim (ROUBE-V3-MAPA)")

-- Main.server com as flags da v2: serviços desligados ficam nil e os remotos respondem "desligado"
local ctx2 = m2.ctx
check(ctx2.esteira == nil and ctx2.conc == nil and ctx2.roubo == nil and ctx2.arremesso ~= nil and ctx2.barracas ~= nil, "Main: v1 desligada, stubs v2 ligados")
check(type(m2.passo) == "function" and pcall(m2.passo, 1 / 60), "Main.passo roda sem esteira/roubo")
FIM()

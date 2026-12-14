-- WILD-PESCA: servidor da pesca no mock (Boot inteiro): vara na mochila, lance validado (água/terra/ritmo/estado),
-- espera -> fisgada -> PUXAR -> briga -> peixe no inventário (peso/raridade válidos), XP; perder a janela; recolher;
-- mercado: vender um/selecionados/tudo com favoritos e raros protegidos, longe do peixeiro recusado.
dofile("tests/comum.lua")
STORE = DATASTORE_MEMORIA()
MOCK_DATASTORE = function() return STORE end
local Boot = require(MODS.Boot)
require(MODS.BarcoModelo).carregar = function() error("sem rede") end
require(MODS.Modelos).carregar = function() error("sem rede") end
local H = Boot.iniciar({ teste = true, areaTerreno = { 64, 176, -128, 128 }, semVegetacao = true, esperar = function() end })
for _, e in ipairs(H.diagnostico.erros) do print("ERRO", e) end
check(#H.diagnostico.erros == 0, "boot sem erros com a pesca")
local Config = require(SHARED.Config)
local Pesca = require(SHARED.Pesca)
local Terreno = require(SHARED.Terreno)
local Doca = require(MODS.Doca)
local PD = require(MODS.PlayerData)
local Vara = require(MODS.Vara)
local C = H.ctx
check(H.diagnostico.pesca and H.diagnostico.pesca.servico == true, "Diagnostico.pesca.servico")
check(H.diagnostico.pesca.modelos.peixe == "reserva" and H.diagnostico.pesca.modelos.vara == "reserva", "sem rede: peixe e vara de reserva")
check(RS.Modelos.Carpa.PrimaryPart ~= nil and RS.Modelos.Vara:FindFirstChild("Seg4") ~= nil, "modelos publicados no ReplicatedStorage")
check(workspace:FindFirstChild("MercadoDePeixe") and workspace.MercadoDePeixe:FindFirstChild("VenderPeixes", true), "mercado com prompt")

-- jogador na cabeça da doca
local plr = NOVO_JOGADOR(101, "Pescador")
local mochila = Instance.new("Folder")
mochila.Name = "Backpack"
mochila.Parent = plr
rawget(mochila, "_p").ClassName = "Backpack"
local g = Doca.geometria()
local ch = Instance.new("Model")
ch.Name = "Pescador"
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.CFrame = CFrame.new(g.x0, g.topo + 3, g.zCabeca + 1)
hrp.Parent = ch
ch.Parent = workspace
plr.Character = ch
local d = PD.carregar(plr)
check(d and d.versao == require(SHARED.Esquema).VERSAO and d.dinheiro == 0, "save novo carregado")
local tool = Vara.dar(plr, C.modeloVara)
check(tool and tool.Parent == mochila and tool:FindFirstChild("Handle") and tool:FindFirstChild("Ponta", true), "vara na mochila com Handle e Ponta")
local juntas = 0
for _, x in ipairs(tool:GetDescendants()) do if x.Name == "Junta" then juntas = juntas + 1 end end
check(juntas == 4, "4 juntas para envergar")
check(Vara.dar(plr, C.modeloVara) == nil, "não dá a segunda vara")

local S = C.pesca
local frente = Vector3.new(0, 0, -1)
local ok, mot = S.lancar(plr, frente, 0.2)
check(not ok and mot == "sem_vara", "sem a vara na mão: recusado")
tool.Parent = ch
-- WILD-EXPERIENCIA: mirou em terra -> mira automática na água mais perto (aceito, ajustado)
local okT, pontoT, ajustT = S.lancar(plr, Vector3.new(0, 0, 1), 1)
check(okT and ajustT == true and select(3, Terreno.coluna(pontoT.X, pontoT.Z)) ~= nil, "lance para a terra vira lance na água mais perto")
S.recolher(plr)
hrp.CFrame = CFrame.new(g.x0, g.topo + 3, g.zTerra + 70)
check(select(2, S.lancar(plr, Vector3.new(0, 0, 1), 1)) == "longe_agua", "sem água ao alcance: recusado (longe_agua)")
hrp.CFrame = CFrame.new(g.x0, g.topo + 3, g.zCabeca + 1)
local okL, ponto = S.lancar(plr, frente, 0.2)
check(okL and Pesca.numero(ponto.Z) and plr:GetAttribute("Pesca") == "voo", "lance na água -> voo")
check(select(2, S.lancar(plr, frente, 0.2)) == "ocupado", "não lança de novo no meio")
check(select(2, S.puxar(plr)) == "fora_da_janela", "PUXAR fora da janela não faz nada")
local function rodar(seg, segurar, ate)
	for _ = 1, math.floor(seg / 0.05) do
		if segurar then S.segurar(plr, segurar()) end
		S.passo(0.05)
		if ate and S.estado(plr).fase == ate then return end
	end
end
rodar(Config.PESCA.VOO_T[2] + 0.1)
check(S.estado(plr).fase == "espera", "boia pousou -> espera")
rodar(Config.PESCA.ESPERA[2] + 0.2, nil, "fisgada")
check(S.estado(plr).fase == "fisgada" and plr:GetAttribute("Pesca") == "fisgada", "fisgada dentro do tempo máximo")
rodar(Config.PESCA.JANELA + 0.1)
check(S.estado(plr).fase == "espera", "perdeu a janela: volta a esperar")
S.forcarPeixe(plr, { especie = "carpa", raridade = 1, peso = 4.2, comp = 61 })
S.fisgarJa(plr)
S.passo(0.05)
check(S.estado(plr).fase == "fisgada", "fisgarJa")
check(S.puxar(plr) == true and S.estado(plr).fase == "briga", "PUXAR -> briga")
local P = Config.PESCA
rodar(90, function() local b = S.estado(plr).briga return b and b.T < (P.VERDE[1] + P.VERDE[2]) / 2 end, "segura")
check(S.estado(plr).fase == "segura" and plr:GetAttribute("PescaPeixe") == "carpa", "peixe pego -> pose segurando")
local uid, x = next(d.peixes)
check(x and x.e == "carpa" and x.p == 4.2 and x.r == 1 and x.c == 61, "peixe no inventário com peso/raridade")
check(d.xp == Pesca.xp({ especie = "carpa", raridade = 1, peso = 4.2 }) and d.stats.capturas == 1, "XP e estatística")
check(d.recordes.carpa == 4.2, "recorde da espécie")
rodar(P.SEGURA_T + 0.1)
check(S.estado(plr).fase == "ocioso", "volta a ocioso")
-- peixe sorteado de verdade
S.lancar(plr, frente, 0.2)
rodar(P.VOO_T[2] + 0.1)
S.fisgarJa(plr)
S.passo(0.05)
S.puxar(plr)
rodar(120, function() local b = S.estado(plr).briga return b and b.T < (P.VERDE[1] + P.VERDE[2]) / 2 end, "segura")
local n = 0
for _, y in pairs(d.peixes) do
	n = n + 1
	local e = Pesca.especie(y.e)
	if y ~= x then check(e and y.p >= e.peso[1] and y.p <= e.peso[2] and e.raridade == y.r, "peixe sorteado válido (" .. y.e .. " " .. y.p .. " kg)") end
end
rodar(P.SEGURA_T + 0.1)
-- recolher e briga perdida
S.lancar(plr, frente, 0.2)
check(S.recolher(plr) and S.estado(plr).fase == "ocioso", "recolher cancela")
-- pedido do remoto: tipos e ritmo
MOCK_TIME = 10
check(select(2, S.pedido(plr, "lancar", "x", 1)) == "argumento", "remoto: direção inválida")
check(select(2, S.pedido(plr, "lancar", frente, 0.2)) == "devagar", "remoto: ritmo limitado")
MOCK_TIME = 20
check(S.pedido(plr, "lancar", frente, 0.2) == true, "remoto: lance ok")
MOCK_TIME = 30
S.pedido(plr, "recolher")
check(S.segurar(plr, "sim") == false, "segurar só aceita bool")

-- mercado
local M = C.mercado
local okV, motV = M.vender(plr, uid)
check(not okV and motV == "longe_peixeiro", "longe do peixeiro: recusado")
hrp.CFrame = CFrame.new(H.mapa.mercado.posicao + Vector3.new(3, 0, 0))
M.favorito(plr, uid)
check(d.peixes[uid].f == true and select(2, M.vender(plr, uid)) == "favorito", "favorito protegido")
M.favorito(plr, uid)
local preco = Pesca.preco({ especie = "carpa", raridade = 1, peso = 4.2 })
local okV2, total = M.vender(plr, uid)
check(okV2 and total == preco and d.dinheiro == preco and d.peixes[uid] == nil, "vende um: dinheiro = preço do servidor")
-- inventário de teste para vender tudo
d.peixes = {}
d.peixes.a = { e = "carpa", p = 3, c = 55, r = 1, t = 0, f = false }
d.peixes.b = { e = "salmao", p = 6, c = 80, r = 3, t = 0, f = false }
d.peixes.c = { e = "truta", p = 1, c = 42, r = 2, t = 0, f = true }
d.peixes.d = { e = "bagre", p = 2, c = 55, r = 1, t = 0, f = false }
local antes = d.dinheiro
local okT, tt = M.venderTudo(plr, true)
check(okT and d.peixes.a == nil and d.peixes.d == nil and d.peixes.b and d.peixes.c, "vender tudo protege raro e favorito")
check(d.dinheiro - antes == tt and tt == Pesca.preco({ especie = "carpa", raridade = 1, peso = 3 }) + Pesca.preco({ especie = "bagre", raridade = 1, peso = 2 }), "total certo")
local okS = M.venderSel(plr, { "b", "c", "b", "zzz" })
check(okS and d.peixes.b == nil and d.peixes.c ~= nil, "vender selecionados: pula favorito, sem repetir")
check(select(2, M.venderTudo(plr, false)) == "nada_vender", "só sobrou favorito: nada a vender")
check(M.pedido(plr, "vender", 12) == false, "remoto: uid inválido")
-- inventário cheio impede o lance
for i = 1, Config.INVENTARIO.MAX do d.peixes["x" .. i] = { e = "carpa", p = 2, c = 50, r = 1, t = 0, f = false } end
hrp.CFrame = CFrame.new(g.x0, g.topo + 3, g.zCabeca + 1)
check(select(2, S.lancar(plr, frente, 0.2)) == "inventario_cheio", "inventário cheio: não lança")
-- save
check(PD.salvar(plr) == true and STORE.dados["J_101"].versao == require(SHARED.Esquema).VERSAO, "save gravado no DataStore")
FIM()

-- WILD-PESCA: regras puras da pesca (Shared/Pesca): lance, agenda da mordida, briga (arrebenta/escapa/pega),
-- distribuição do peso, preço, rolagem de raridade, nível.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Pesca = require(SHARED.Pesca)
local P = Config.PESCA

-- 1. lance: água funda ok; terra, raso, bloqueado, lixo recusados
local function aguaFunda() return 0, 5 end
local function semAgua() return nil end
local function rasa() return 0, 0.2 end
local o = Vector3.new(0, 3, 0)
local ok, ponto, d = Pesca.validarLance(o, Vector3.new(0, 0, -1), 1, aguaFunda)
check(ok and near(d, P.DIST_MAX) and near(ponto.Z, -P.DIST_MAX) and ponto.Y == 0, "lance na água: ponto na superfície, distância máxima")
check(select(2, Pesca.validarLance(o, Vector3.new(0, 0, -1), 1, semAgua)) == "terra", "lance na terra recusado")
check(select(2, Pesca.validarLance(o, Vector3.new(0, 0, -1), 1, rasa)) == "raso", "lance no raso recusado")
check(select(2, Pesca.validarLance(o, Vector3.new(0, 0, -1), 1, aguaFunda, function() return true end)) == "bloqueado", "lance bloqueado (doca)")
check(select(2, Pesca.validarLance(o, Vector3.new(0, 1, 0), 1, aguaFunda)) == "direcao", "mira vertical recusada")
check(select(2, Pesca.validarLance(o, Vector3.new(0, 0, -1), 0 / 0, aguaFunda)) == "argumento", "força NaN recusada")
check(select(2, Pesca.validarLance(o, Vector3.new(0, 0, -1), 5, aguaFunda)) == "argumento", "força > 1 recusada")
check(select(2, Pesca.validarLance(o, "x", 0.5, aguaFunda)) == "argumento", "direção não-vetor recusada")
local _, _, dmin = Pesca.validarLance(o, Vector3.new(1, 0, 0), 0, aguaFunda)
check(near(dmin, Pesca.distancia(P.FORCA_MIN)), "força 0 vira o lance mínimo")
check(near(Pesca.forcaCarga(P.CARGA_T), 1) and near(Pesca.forcaCarga(P.CARGA_T * 1.5), 0.5) and Pesca.forcaCarga(-1) == 0, "carga vai e vem")
local a, b = Vector3.new(0, 6, 0), Vector3.new(0, 0, -40)
check(Pesca.arco(a, b, 0.5).Y > 6 and near(Pesca.arco(a, b, 1).Y, 0), "arco sobe e pousa no ponto")
check(Pesca.vooT(P.DIST_MIN) == P.VOO_T[1] and Pesca.vooT(P.DIST_MAX) == P.VOO_T[2], "tempo de voo nos extremos")

-- 2. agenda: sombra < mordidas < fisgada, fisgada dentro de ESPERA
for s = 1, 40 do
	local ag, espera = Pesca.agenda(RNG(s))
	local ord, nm = true, 0
	for i = 2, #ag do if ag[i][1] < ag[i - 1][1] then ord = false end end
	for _, e in ipairs(ag) do if e[2] == "mordida" then nm = nm + 1 end end
	if not (ord and ag[1][2] == "sombra" and ag[#ag][2] == "fisgada" and espera >= P.ESPERA[1] and espera <= P.ESPERA[2]
		and nm >= P.MORDIDAS[1] and nm <= P.MORDIDAS[2] and ag[1][1] > 0) then
		check(false, "agenda válida semente " .. s)
	end
end
check(true, "agenda: 40 sementes válidas")

-- 3. peso: sempre na faixa, assimétrico (média perto do peso médio, mais pequenos que grandes)
for _, e in ipairs(Config.ESPECIES) do
	local rng, soma, dentro, pequenos, N = RNG(11), 0, true, 0, 3000
	local meio = (e.peso[1] + e.peso[2]) / 2
	for _ = 1, N do
		local kg = Pesca.rolarPeso(e, rng)
		if kg < e.peso[1] or kg > e.peso[2] then dentro = false end
		if kg < meio then pequenos = pequenos + 1 end
		soma = soma + kg
	end
	local media = soma / N
	check(dentro, e.id .. ": peso dentro da faixa")
	check(math.abs(media - Pesca.pesoMedio(e)) < (e.peso[2] - e.peso[1]) * 0.04, e.id .. ": média ~ peso médio (" .. string.format("%.2f", media) .. ")")
	check(pequenos > N * 0.6, e.id .. ": distribuição assimétrica (mais pequenos)")
end
local cp = Pesca.especie("carpa")
check(Pesca.comprimento(cp, cp.peso[1]) == cp.comp[1] and Pesca.comprimento(cp, cp.peso[2]) == cp.comp[2] and Pesca.comprimento(cp, 4) == 50,
	"carpa: comprimento nas pontas da faixa real; 4 kg = 50 cm (WILD-PEIXES)")

-- 4. raridade: só classes com espécie na região; frequências perto das chances renormalizadas
local lista, soma, fator = Pesca.raridadesDe("rio_esmeralda")
check(table.concat(lista, ",") == "1,2,3,5", "Rio Esmeralda de dia: Comum, Incomum, Raro (lúcio visitante), Lendário; sem Mítico (preso à região) nem Secreto")
local cont, N, rng = {}, 20000, RNG(5)
for _ = 1, N do local r = Pesca.rolarRaridade("rio_esmeralda", rng) cont[r] = (cont[r] or 0) + 1 end
for _, i in ipairs(lista) do
	local esperado = Config.RARIDADES[i].chance * fator[i] / soma
	check(math.abs((cont[i] or 0) / N - esperado) < 0.012, "frequência de " .. Config.RARIDADES[i].nome)
end
local px = Pesca.rolarPeixe("rio_esmeralda", RNG(3))
local e3 = Pesca.especie(px.especie)
check(e3 and e3.raridade == px.raridade and px.peso >= e3.peso[1] and px.comp > 0, "rolarPeixe: espécie da raridade, peso e comprimento")
check(Pesca.rolarRaridade("lugar_nenhum", RNG(1)) == nil, "região sem espécies: nada")

-- 5. preço = base × (peso/médio)^EXP_PESO × mult (WILD-TEMPO-ECONOMIA)
local carpa = Pesca.especie("carpa")
local med = Pesca.pesoMedio(carpa)
check(Pesca.preco({ especie = "carpa", raridade = 1, peso = med }) == carpa.base, "carpa no peso médio = preço base")
check(Pesca.preco({ especie = "carpa", raridade = 1, peso = med * 2 }) == math.floor(carpa.base * 2 ^ Config.VENDA.EXP_PESO + 0.5), "dobro do peso = base × 2^EXP_PESO")
local koi = Pesca.especie("koi_dourada")
check(Pesca.preco({ especie = "koi_dourada", raridade = 5, peso = Pesca.pesoMedio(koi) }) == koi.base * 25, "Lendário ×25")
check(Pesca.preco({ especie = "nada", raridade = 1, peso = 1 }) == nil and Pesca.preco({ especie = "carpa", raridade = 1, peso = -1 }) == nil, "peixe inválido sem preço")
check(Pesca.preco({ especie = "carpa", raridade = 1, peso = 0.001 }) >= 1, "preço mínimo 1")

-- 6. briga: estados
local function briga(politica, sem, peixe)
	local b = Pesca.novaBriga(peixe or { especie = "carpa", raridade = 1, peso = med }, 30)
	local r = RNG(sem)
	for _ = 1, 3000 do
		Pesca.passoBriga(b, politica(b), 0.05, r)
		if b.resultado then break end
	end
	return b
end
local bom = function(b) return b.T < (P.VERDE[1] + P.VERDE[2]) / 2 end
local pegos = 0
for s = 1, 20 do if briga(bom, s).resultado == "pego" then pegos = pegos + 1 end end
check(pegos == 20, "jogador bom pega a carpa (" .. pegos .. "/20)")
local b1 = briga(bom, 1)
check(b1.t > 5 and b1.t < 60, "briga dura de 5 a 60 s (" .. string.format("%.1f", b1.t) .. ")")
check(briga(function() return false end, 2).resultado == "escapou", "nunca segurar: o peixe escapa")
local bs = Pesca.novaBriga({ especie = "carpa", raridade = 1, peso = med }, 30)
bs.corrida, bs.corridaForca = 5, 0.6
for _ = 1, 200 do Pesca.passoBriga(bs, true, 0.05, function() return 0.99 end) if bs.resultado then break end end
check(bs.resultado == "arrebentou", "segurar durante a corrida arrebenta a linha")
local fim = bs.T
Pesca.passoBriga(bs, true, 0.05, RNG(1))
check(bs.T == fim, "briga acabada não muda mais")
local bf = Pesca.novaBriga({ especie = "carpa", raridade = 1, peso = med }, 30)
for _ = 1, 10 do Pesca.passoBriga(bf, false, 0.1, function() return 0.99 end) end
check(bf.folga > 0 and bf.T < P.VERDE[1], "solto: tensão cai abaixo do verde e a folga conta")
local est = 0
for s = 1, 10 do if briga(bom, s, { especie = "esturjao", raridade = 4, peso = 60 }).resultado == "pego" then est = est + 1 end end
check(est >= 5, "esturjão de 60 kg é difícil mas possível (" .. est .. "/10)")

-- 7. nível e XP
check(Pesca.nivelDe(0) == 1 and Pesca.nivelDe(Pesca.xpDoNivel(1)) == 2, "nível sobe no XP do nível")
local n, dentro, prox = Pesca.nivelDe(Pesca.xpDoNivel(1) + 5)
check(n == 2 and dentro == 5 and prox == Pesca.xpDoNivel(2), "XP dentro do nível")
check(Pesca.xp({ especie = "carpa", raridade = 1, peso = med }) == P.XP_BASE, "XP da carpa média = XP_BASE")
FIM()

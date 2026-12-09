-- G2 (Story: ROUBE-V2-G2): regras puras do loop. bash tests/run_all.sh test_g2_regras
-- Confere: distância/faixa do medidor (p = 50 -> faixa 5, perfeita -> 10), encaixe (≤ 8 studs, fallback da faixa,
-- faixa cheia, reserva de outro), máquina de estados do dono (tabela + decidir) e escolha/empurrão do sniper.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Regras = require(SHARED.Arremesso)
local Faixas = require(SHARED.Faixas)
local Arr = require(MODS.Arremesso)
local Dono = require(MODS.DonoNPC)
local Sniper = require(MODS.Sniper)
local D, C, S = Config.DONO, Config.CORREDOR, Config.SNIPER

-- medidor -> faixa
check(Regras.faixa(Regras.distancia(50)) == 5, "p = 50 cai na faixa 5")
check(Regras.faixa(Regras.distancia(Regras.p(0.25 * Config.ARREMESSO.CICLO))) == 5, "soltar em 1/4 do ciclo = p 50 = faixa 5")
check(Regras.resolver(94).perfeita and Regras.resolver(94).faixa == 10, "perfeita cai na 10")
check(Regras.distancia(100) == Config.ARREMESSO.D_MAX, "teto 399")
check(not Regras.tempoAceito(10.31, 10) and Regras.tempoAceito(10.3, 10), "tolerância de 0,3 s")
check(Regras.ciclo(0) == Config.ARREMESSO.CICLO_TUTORIAL and Regras.ciclo(3) == Config.ARREMESSO.CICLO, "tutorial nos 3 primeiros")

-- encaixe (puro)
local function P(id, faixa, x, z) return { id = id, faixa = faixa, pos = Vector3.new(x, 0, z), livre = true } end
local l = { P(1, 5, 0, 174), P(2, 5, 12, 186), P(3, 5, -24, 174), P(4, 6, 0, 214) }
check(Arr.encaixar(l, Vector3.new(0, 0, 168), 5, 1, 0).id == 1, "encaixa no ponto a ≤ 8 studs")
check(Arr.encaixar(l, Vector3.new(0, 0, 206), 6, 1, 0).id == 4, "≤ 8 pode ser da faixa vizinha (o ponto manda)")
l[1].livre = false
local e = Arr.encaixar(l, Vector3.new(0, 0, 168), 5, 1, 0)
check(e and e.id == 2, "sem ponto a ≤ 8: o livre mais próximo da mesma faixa (" .. tostring(e and e.id) .. ")")
l[2].reservadoPor, l[2].reservaAte = 99, 20
check(Arr.encaixar(l, Vector3.new(0, 0, 168), 5, 1, 0).id == 3, "reservado por outro jogador não serve")
check(Arr.encaixar(l, Vector3.new(0, 0, 168), 5, 99, 0).id == 2, "a própria reserva serve")
check(Arr.encaixar(l, Vector3.new(0, 0, 168), 5, 1, 21).id == 2, "reserva vencida (20 s) serve")
l[3].livre = false
check(Arr.encaixar(l, Vector3.new(0, 0, 168), 5, 1, 0) == nil, "faixa cheia -> nil")
check(Arr.disponivel({ livre = true }, 1, 0) and not Arr.disponivel({ livre = false }, 1, 0), "disponível")

-- dono: tabela de transições e decisão
for de, paras in pairs(Dono.TRANSICOES) do for para in pairs(paras) do check(Dono.pode(de, para), de .. " -> " .. para) end end
check(not Dono.pode("parado", "persegue") and not Dono.pode("persegue", "parado") and not Dono.pode("susto", "parado"), "transições proibidas")
local function E(t) local b = { agora = 10, fimSusto = 10, alvoCarrega = true, distAlvo = 10, distOrigem = 0, perseguindo = 0, desde = 0 } for k, v in pairs(t) do b[k] = v end return b end
check(Dono.decidir("susto", E({ agora = 9 })) == "susto", "susto dura até o fim (1,5 s)")
check(Dono.decidir("susto", E({})) == "persegue", "fim do susto, alvo perto -> persegue")
check(Dono.decidir("susto", E({ distAlvo = D.AGGRO + 0.1 })) == "volta", "fora do aggro (25) -> volta")
check(Dono.decidir("susto", E({ alvoCarrega = false })) == "volta", "alvo largou o carro -> volta")
check(Dono.decidir("susto", E({ perseguindo = D.MAX_PERSEGUINDO })) == "volta", "orçamento de perseguidores (10)")
local n, a = Dono.decidir("persegue", E({ distAlvo = D.PEGA }))
check(n == "volta" and a == "pegar", "a ≤ 4 studs pega")
check(Dono.decidir("persegue", E({ distOrigem = D.COLEIRA + 0.1 })) == "volta", "coleira de 45 studs")
check(Dono.decidir("persegue", E({ distOrigem = D.COLEIRA })) == "persegue", "dentro da coleira continua")
check(Dono.decidir("volta", E({ distOrigem = 1 })) == "parado", "chegou ao ponto -> parado")
check(Dono.decidir("volta", E({ distOrigem = 30, agora = 100, desde = 100 - Config.LOOP.DONO_VOLTA_MAX })) == "parado", "volta com teto de tempo")
check(Faixas.velocidadeDono(1) == 18 and Faixas.velocidadeDono(10) == 36, "velocidade 16 + 2·tier")

-- sniper: escolha e empurrão (v3: torre única, qualquer faixa do corredor a até ALCANCE studs)
local s = {}
local a1, a2, a3, a4 = {}, {}, {}, {}
local cands = {
	{ plr = a1, faixa = nil, dist = 5, visivel = true }, -- fora do corredor (na base)
	{ plr = a4, faixa = 1, dist = Config.SNIPER.ALCANCE + 1, visivel = true }, -- longe demais
	{ plr = a2, faixa = 6, dist = 30, visivel = true },
	{ plr = a3, faixa = 5, dist = 20, visivel = false }, -- atrás da cobertura
}
check(Sniper.escolher(s, cands, 0) == a2, "mira o carregador visível no alcance")
cands[3].imuneAte = 5
check(Sniper.escolher(s, cands, 0) == nil and Sniper.escolher(s, cands, 5) == a2, "imune 3 s depois de atordoado")
cands[3].atordoado = true
check(Sniper.escolher(s, cands, 9) == nil, "atordoado não é alvo")
local emp = Sniper.empurrao(Vector3.new(35, 33, 220), Vector3.new(0, 3, 220))
check(near(emp.Magnitude, (Vector3.new(-1, 0, 0) * (1 - Config.LOOP.SNIPER_CIMA) + Vector3.new(0, Config.LOOP.SNIPER_CIMA, 0)).Magnitude * S.IMPULSO, 1e-6) and emp.X < 0 and emp.Y > 0,
	"empurrão para longe do sniper, módulo pelo IMPULSO")
check(Faixas.sniperDaFaixa(1) == nil and Faixas.sniperDaFaixa(6) == 2, "faixa 1 sem sniper")
FIM()

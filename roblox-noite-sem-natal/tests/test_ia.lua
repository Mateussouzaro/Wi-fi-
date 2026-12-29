-- NOITE-FATIA: máquina de estados do Sombra (transições, perseguição, perder de vista, busca em esconderijos, pegar)
-- e percepção (cone, linha de visão, lanterna, escondido, audição com paredes).
dofile("tests/comum.lua")
local IA = require(SHARED.SombraIA)
local P = require(SHARED.Percepcao)
local Config = require(SHARED.Config)
local S = Config.SOMBRA
local V3 = Vector3.new
local livre = function() return true end
local parede = function() return false end

-- tabela de transições: todo estado tem saída e nenhuma transição leva a um estado desconhecido
for _, e in ipairs(IA.ESTADOS) do
	check(IA.TRANSICOES[e] ~= nil and next(IA.TRANSICOES[e]) ~= nil, "estado " .. e .. " tem saídas")
	for d in pairs(IA.TRANSICOES[e]) do check(table.find(IA.ESTADOS, d) ~= nil, e .. " -> " .. d .. " conhecido") end
	check(IA.MASCARA[e] ~= nil and IA.TENSAO[e] ~= nil, "máscara e tensão de " .. e)
end
local m0 = IA.nova(S, 0, RNG(1))
check(not pcall(IA.mudar, m0, "SEARCH", 0), "IDLE -> SEARCH é inválido (erro)")
check(not pcall(IA.mudar, m0, "VOAR", 0), "estado desconhecido é inválido")

-- percepção
local sPos, look = V3(0, 6, 0), V3(0, 0, -1)
local alvo = { pos = V3(0, 5, -30) }
local tx = P.taxaVisao(sPos, look, alvo, S, livre)
check(tx > 0, "vê alvo à frente no cone")
check(P.taxaVisao(sPos, look, { pos = V3(0, 5, 30) }, S, livre) == 0, "não vê pelas costas a 30")
check(P.taxaVisao(sPos, look, { pos = V3(0, 5, 6) }, S, livre) >= 12, "perto (6) vê em 360°")
check(P.taxaVisao(sPos, look, alvo, S, parede) == 0, "parede bloqueia a visão")
check(P.taxaVisao(sPos, look, { pos = V3(0, 5, -30), escondido = true }, S, livre) == 0, "escondido nunca é visto")
check(P.taxaVisao(sPos, look, { pos = V3(0, 5, -90) }, S, livre) == 0, "longe demais sem lanterna (90)")
check(P.taxaVisao(sPos, look, { pos = V3(0, 5, -90), lanterna = true }, S, livre) > 0, "lanterna: visto a 90")
check(P.taxaVisao(sPos, look, { pos = V3(0, 5, -30), lanterna = true }, S, livre) > tx, "lanterna aumenta a taxa")
check(P.taxaVisao(sPos, look, { pos = V3(0, 5, 20), lanterna = true }, S, livre) > 0, "luz da lanterna notada pelas costas a 20")
local r = P.ouvir(sPos, { { pos = V3(30, 0, 0), raio = S.AUDICAO.CORRER, tipo = "correr" } }, S, livre)
check(r and r.forca > 0 and r.tipo == "correr", "ouve corrida a 30")
check(P.ouvir(sPos, { { pos = V3(30, 0, 0), raio = S.AUDICAO.CORRER } }, S, parede) == nil, "parede abafa a corrida a 30")
check(P.ouvir(sPos, { { pos = V3(30, 0, 0), raio = S.AUDICAO.ANDAR } }, S, livre) == nil, "não ouve passos a 30")

-- simulação: IDLE -> PATROL -> vê -> CHASE -> perde -> SEARCH (checa esconderijo) -> RETURN -> PATROL
local rng = RNG(3)
local m = IA.nova(S, 0, rng)
local t = 0
local function tique(e) t = t + 0.1 return IA.passo(m, e or {}, S, t, rng) end
local c
for _ = 1, 70 do c = tique() end
check(m.estado == "PATROL" and c.patrulhar and c.vel == S.VEL.PATROL and c.mascara == "costurada", "pausa acaba -> PATROL (" .. m.estado .. ")")
-- vê de longe: precisa acumular suspeita (não persegue no 1º tique)
c = tique({ vistos = { { id = 1, pos = V3(0, 0, -50), dist = 50, taxa = 0.5 } } })
check(m.estado == "PATROL", "um vislumbre distante não vira perseguição")
for _ = 1, 8 do c = tique({ vistos = { { id = 1, pos = V3(0, 0, -50), dist = 50, taxa = 0.5 } } }) end
check(m.estado == "INVESTIGATE" and c.mascara == "rasgando", "suspeita parcial -> INVESTIGATE (" .. m.estado .. ")")
for _ = 1, 20 do c = tique({ vistos = { { id = 1, pos = V3(0, 0, -40), dist = 40, taxa = 0.6 } } }) end
check(m.estado == "CHASE" and c.mascara == "mandibula" and c.vel == S.VEL.CHASE and c.alvo == 1, "suspeita cheia -> CHASE")
check(c.destino and (c.destino - V3(0, 0, -40)).Magnitude < 1e-6, "persegue a posição vista")
check(S.VEL.CHASE > Config.JOGADOR.ANDAR and S.VEL.CHASE < Config.JOGADOR.CORRER, "perseguição: mais rápido que andar, mais lento que correr")
-- some atrás de uma parede: segue até o último ponto e, depois de PERDER s, busca
for _ = 1, 10 do c = tique({}) end
check(m.estado == "CHASE" and c.destino ~= nil, "ainda persegue logo após perder de vista")
local spots = function() return { { id = "casa1/HidingSpot_Wardrobe", entrada = V3(5, 0, -40) }, { id = "casa1/HidingSpot_Bed", entrada = V3(-5, 0, -40) } } end
for _ = 1, 40 do c = tique({ esconderijos = spots }) end
check(m.estado == "SEARCH" and c.mascara == "rasgando", "perdeu de vista -> SEARCH (" .. m.estado .. ")")
-- busca forçada: viu se esconder -> vai direto ao esconderijo e checa
local m2 = IA.nova(S, 0, rng)
IA.mudar(m2, "PATROL", 0)
local t2 = 0
local function tq2(e) t2 = t2 + 0.1 return IA.passo(m2, e, S, t2, rng) end
for _ = 1, 15 do tq2({ vistos = { { id = 7, pos = V3(5, 0, -20), dist = 20, taxa = 2 } } }) end
check(m2.estado == "CHASE", "m2 persegue")
c = tq2({ alvoEscondido = "casa1/HidingSpot_Wardrobe", viuEsconder = true, esconderijos = spots })
check(m2.estado == "SEARCH" and m2.fila[1].spot == "casa1/HidingSpot_Wardrobe", "viu esconder -> 1º da fila é o esconderijo")
c = tq2({ chegou = true, esconderijos = spots })
check(c.checar == "casa1/HidingSpot_Wardrobe" and c.viu == true and c.vel == 0, "chegou -> checa o esconderijo (minijogo mais difícil)")
c = tq2({})
check(c.checar == nil and m2.checando ~= nil and c.olhar, "espera o resultado da checagem")
c = tq2({ checou = { resultado = "escapou" } })
check(m2.estado == "SEARCH" and m2.checando == nil, "escapou -> continua buscando")
-- pegar
local m3 = IA.nova(S, 0, rng)
local t3 = 0
local function tq3(e) t3 = t3 + 0.1 return IA.passo(m3, e, S, t3, rng) end
c = tq3({ vistos = { { id = 9, pos = V3(0, 0, -4), dist = 4, taxa = 12 } } })
check(m3.estado == "CHASE" and c.pegar == nil, "perto demais -> CHASE imediato (sem pegar no mesmo instante)")
for _ = 1, 3 do c = tq3({ vistos = { { id = 9, pos = V3(0, 0, -4), dist = 4, taxa = 12 } } }) end
c = c.pegar and c or tq3({ vistos = { { id = 9, pos = V3(0, 0, -4), dist = 4, taxa = 12 } } })
check(c.pegar == 9 and m3.estado == "RETURN" and c.vel == 0, "no alcance -> pega e para (RETURN com pausa)")
for _ = 1, 30 do c = tq3({}) end
check(c.voltar and c.vel == S.VEL.RETURN, "depois da pausa volta à ronda")
c = tq3({ chegou = true })
check(m3.estado == "PATROL", "RETURN -> PATROL ao chegar")
-- barulho
c = tq3({ ruido = { pos = V3(40, 0, 0), forca = 0.7 } })
check(m3.estado == "INVESTIGATE" and c.destino == V3(40, 0, 0), "barulho -> INVESTIGATE no ponto")
c = tq3({ chegou = true })
for _ = 1, 40 do c = tq3({ esconderijos = spots }) end
check(m3.estado == "SEARCH", "barulho forte: depois de olhar, busca (" .. m3.estado .. ")")
for _ = 1, 400 do c = tq3({ chegou = true, esconderijos = spots, checou = m3.checando and { resultado = "vazio" } or nil }) end
check(m3.estado == "RETURN" or m3.estado == "PATROL" or m3.estado == "IDLE", "a busca termina (" .. m3.estado .. ")")
-- alvo caiu durante a perseguição
local m4 = IA.nova(S, 0, rng)
IA.mudar(m4, "CHASE", 0)
m4.alvo = 3
c = IA.passo(m4, { alvoValido = false }, S, 0.1, rng)
check(m4.estado == "RETURN", "alvo inválido -> RETURN")
check(#m.log > 0, "registro de transições")
FIM()

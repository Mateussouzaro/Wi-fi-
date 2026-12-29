-- Regras do roubo (design/brief.md §5) em Shared/Roubo. bash tests/run_all.sh test_roubo_regras
dofile("tests/comum.lua")
local Roubo = require(SHARED.Roubo)
local Textos = require(SHARED.Textos)

check(Roubo.tempoRoubo(1, 1) == 4, "Comum/portão 1 = 4 s")
check(Roubo.tempoRoubo(7, 5) == 9, "Secreto/portão 5 = 9 s")
check(Roubo.tempoRoubo(1, 0) == 3.5, "sem portão")

local function ctx(mod)
	local c = {
		agora = 10000, ladraoId = 1, vitimaId = 2,
		ladrao = { tempoJogo = 3600, carregando = false, recargaAte = 0, garagemCheia = false },
		vitima = { tempoJogo = 3600, perdeuNovato = false, protecaoAte = 0, escudoAte = 0, portaoTrancadoAte = 0 },
		ultimoRouboPar = nil, dentroGaragem = true, distancia = 5,
	}
	if mod then mod(c) end
	return c
end
local ok, m = Roubo.podeRoubar(ctx())
check(ok == true and m == nil, "caso válido")
local CASOS = {
	{ "propria_garagem", function(c) c.vitimaId = 1 end },
	{ "conta_nova", function(c) c.ladrao.tempoJogo = 59 end },
	{ "ja_carregando", function(c) c.ladrao.carregando = true end },
	{ "recarga", function(c) c.ladrao.recargaAte = 10001 end },
	{ "garagem_cheia", function(c) c.ladrao.garagemCheia = true end },
	{ "fora_da_garagem", function(c) c.dentroGaragem = false end },
	{ "longe", function(c) c.distancia = 12.01 end },
	{ "portao_trancado", function(c) c.vitima.portaoTrancadoAte = 10030 end },
	{ "escudo", function(c) c.vitima.escudoAte = 10100 end },
	{ "protegido", function(c) c.vitima.protecaoAte = 10045 end },
	{ "novato", function(c) c.vitima.tempoJogo = 599 end },
	{ "mesma_vitima", function(c) c.ultimoRouboPar = 10000 - 119 end },
}
for _, caso in ipairs(CASOS) do
	local ok2, mot = Roubo.podeRoubar(ctx(caso[2]))
	check(ok2 == false and mot == caso[1], "recusa: " .. caso[1] .. " (veio " .. tostring(mot) .. ")")
	check(Textos.MOTIVOS[caso[1]] ~= nil, "texto do motivo " .. caso[1])
end
check(#CASOS == #Roubo.MOTIVOS, "todos os motivos testados")
check(Roubo.podeRoubar(ctx(function(c) c.distancia = 12 end)), "12 studs ainda pode")
check(Roubo.podeRoubar(ctx(function(c) c.ultimoRouboPar = 10000 - 120 end)), "mesma vítima depois de 120 s")
check(Roubo.podeRoubar(ctx(function(c) c.vitima.tempoJogo = 10 c.vitima.perdeuNovato = true end)), "novato que roubou perde a proteção")
check(Roubo.podeRoubar(ctx(function(c) c.ladrao.tempoJogo = 60 end)), "1 min de jogo já pode roubar")

check(Roubo.recarga(true) == 20 and Roubo.recarga(false) == 10, "recargas 20/10")
check(Roubo.golpesParaImpedir(true) == 2 and Roubo.golpesParaImpedir(false) == 3, "golpes 2 do dono / 3 de outros")
check(Roubo.impedido({ golpesDono = 2 }) == true, "2 golpes do dono")
check(Roubo.impedido({ golpesOutros = 3 }) == true and Roubo.impedido({ golpesOutros = 2 }) == false, "3 golpes de outros")
check(select(2, Roubo.impedido({ morreu = true })) == "morreu" and select(2, Roubo.impedido({ saiu = true })) == "saiu", "morreu / saiu")
check(select(2, Roubo.impedido({ inicioCarregar = 0, agora = 60.5 })) == "prazo" and not Roubo.impedido({ inicioCarregar = 0, agora = 60 }), "prazo de 60 s")
check(select(2, Roubo.impedido({ areaProibida = true })) == "area", "área proibida")
check(Roubo.entregaValida(100, 5) == true and Roubo.entregaValida(100, 4) == false, "velocidade na entrega ≤ 16 × 1,3")
check(Roubo.entregaValida(10, 0) == false, "tempo zero recusa")
check(near(Roubo.velocidadeCarregando(16), 11.2), "70% da velocidade carregando")
local okT, motT = Roubo.podeTrancar({ agora = 0, nivelPortao = 0 })
check(okT == false and motT == "sem_portao", "sem portão não tranca")
local okT2, _, dur = Roubo.podeTrancar({ agora = 0, nivelPortao = 3 })
check(okT2 and dur == 60, "portão 3 tranca 60 s")
check(select(2, Roubo.podeTrancar({ agora = 5, nivelPortao = 1, recargaTravaAte = 20 })) == "recarga", "recarga da trava")
FIM()

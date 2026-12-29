-- O que se mexe na roça (Story: LASTBUS-ROCA): catavento, sino, espantalho, poço, registro e galinhas, no aparelho do jogador.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
PALCO.subir({ semente = 7, destino = "longa", semPerigos = true })
Tempestade.passo = function() end
local ana = JOGADOR(501, "Ana")
LIGAR_APARELHO(ana, "toque", 800, 360, 58)
local diag = RODAR_CLIENTE()
ANDAR(0.5)
CLICAR(GUI("Jogar"))
for n = 40, 102 do Mapa.monta(n) end
local E, N, Pecas, Cam = CLI("Engenhocas"), CLI("Nucleo"), CLI("Pecas"), CLI("Camera")
local Kit = require(SHARED.KitDados)
local onde = CFrame.new()
Cam.cena = function() return onde, 60 end
--- a peça mais perto de um lugar da estrada, e a câmera a 40 studs dela
local function vai(chave)
	ANDAR(0.6)
	local i
	for _, q in ipairs(Pecas.lista) do if q.chave == chave and not q.foi then i = i or q end end
	assert(i, "sem " .. chave .. " no mapa")
	onde = CFrame.lookAt(i.base.Position + Vector3.new(24, 14, 30), i.base.Position)
	ANDAR(1.2)
	return i
end
local function malha(i, parte) return Pecas.partes(i.m, parte)[1] end
local function graus(a, b) return math.deg(math.acos(math.clamp((a.UpVector:Dot(b.UpVector) + a.RightVector:Dot(b.RightVector) + a.LookVector:Dot(b.LookVector) - 1) / 2, -1, 1))) end
local function vento(v)
	N.T.ativa, N.T.vento = true, v
	N.passo = function() N.T.vento = v end
end
local passoN = N.passo

-- catavento: gira em volta do próprio eixo, e mais depressa quando o Devorador chega
local i = vai("catavento")
local p, no = malha(i, "Gira"), Kit.catavento.p.Eixo[1]
local eixo = i.base * Vector3.new(no[1], no[2], no[3])
local r0, soma = (p.Position - eixo).Magnitude, { 0, 0 }
for k, v in ipairs({ 0, 1 }) do
	vento(v)
	ANDAR(0.2)
	local antes = p.CFrame
	for _ = 1, 10 do
		ANDAR(0.05)
		soma[k] = soma[k] + graus(antes, p.CFrame)
		antes = p.CFrame
	end
end
check(soma[1] > 10 and soma[2] > soma[1] * 5, string.format("catavento: %.0f graus em meio segundo de brisa, %.0f no vendaval", soma[1], soma[2]))
check(math.abs((p.Position - eixo).Magnitude - r0) < 0.02 and math.abs(i.base:PointToObjectSpace(p.Position).Z - i.base:PointToObjectSpace(eixo).Z) < 1.2, "e não sai do lugar")

-- o tornado derrubou: ninguém mais mexe nele, nem no quadro seguinte (quem o derruba é o EstragoVisual)
i.foi = true
local caido = p.CFrame
ANDAR(0.2)
check(graus(caido, p.CFrame) < 0.5, "derrubado, para de girar") -- no motor, dois quadros iguais já medem 0,03 grau; girando seriam mais de 100
i.foi = nil

-- espantalho: brisa quase não mexe, vendaval balança, e o pé não sai do chão
i = vai("espantalho")
p = malha(i, "Balanca")
local rel = i.base:ToObjectSpace(p.CFrame)
local function balanco(v, seg)
	vento(v)
	ANDAR(0.3)
	local maior = 0
	for _ = 1, seg * 20 do
		ANDAR(0.05)
		maior = math.max(maior, graus(i.base, p.CFrame * E._vivos[i.m].regras[1].l[1].rel:Inverse()))
	end
	return maior
end
local a, b = balanco(0, 3), balanco(1, 3)
check(a < 1.5 and b > 8 and b < 20, string.format("espantalho: %.1f graus com brisa, %.1f no vendaval", a, b))

-- capela: com o vento do Devorador o sino toca sozinho; sem ele, cala
vento(0)
i = vai("capela50")
check(TOCANDO("sino_igreja") == 0, "sem vento, sino calado")
vento(0.6)
ANDAR(2.5)
check(TOCANDO("sino_igreja") == 1, "com o Devorador perto, o sino da capela toca")
vento(0.05)
ANDAR(3)
check(TOCANDO("sino_igreja") == 0, "passou o vento, o sino para")

-- galinha: cisca no lugar, sem sair do chão nem afundar
local g = nil
for _, q in ipairs(Pecas.lista) do if q.chave == "galinha_a" or q.chave == "galinha_b" then g = g or q end end
i = vai(g.chave)
p = malha(i, "Fixo")
local fundo, topo, curva = 9, -9, 0
for _ = 1, 110 do
	ANDAR(0.05)
	local l = i.base:PointToObjectSpace(p.Position)
	fundo, topo = math.min(fundo, l.Y), math.max(topo, l.Y)
	curva = math.max(curva, graus(CFrame.new(), CFrame.Angles(math.asin(math.clamp(p.CFrame.LookVector.Y, -1, 1)), 0, 0)))
end
check(curva > 25 and topo - fundo < 1.1 and fundo > 0.4, string.format("galinha se curva %.0f graus e fica no lugar (%.2f)", curva, topo - fundo))

-- poço: o balde desce, a corda estica junto e tudo volta
N.passo = passoN
Cam.cena = nil
local poco
for _, q in ipairs(Pecas.lista) do if q.chave == "poco" then poco = poco or q end end
local uso = Kit.poco.p.Uso[1]
local alvo = poco.base * Vector3.new(uso[1], 0, uso[3])
IR(ana, alvo)
ANDAR(1.5)
local balde, corda, crank
for _, q in ipairs(Pecas.partes(poco.m, "Balde")) do if q.Name:find("__linho") then corda = q else balde = balde or q end end
crank = malha(poco, "Manivela")
local y0, topo0, tam0, m0 = balde.Position.Y, corda.Position.Y + corda.Size.Y / 2, corda.Size.Y, crank.CFrame
PEDE(ana, "usar", PONTO(ana, "TIRAR ÁGUA DO POÇO"):GetAttribute("Id"))
check(ana:GetAttribute("Fazendo") == "manivela", "tirando água do poço")
local desceu, solta, girou = 0, 0, 0
for _ = 1, 90 do
	ANDAR(0.05)
	desceu = math.max(desceu, y0 - balde.Position.Y)
	solta = math.max(solta, math.abs(corda.Position.Y + corda.Size.Y / 2 - topo0))
	girou = math.max(girou, graus(m0, crank.CFrame))
end
check(desceu > 2.4 and desceu < 2.8, string.format("o balde desce %.2f studs", desceu))
check(solta < 0.02, string.format("a corda não solta do sarilho (%.3f)", solta))
check(girou > 90, string.format("a manivela gira (%.0f graus)", girou))
ANDAR(1)
check(ana:GetAttribute("Fazendo") == nil and math.abs(balde.Position.Y - y0) < 0.02 and math.abs(corda.Size.Y - tam0) < 0.01, "no fim o balde e a corda voltam")

-- de longe não gasta quadro
Cam.cena = function() return CFrame.new(0, 900, 0), 60 end
ANDAR(1.2)
check(next(E._vivos) == nil, "longe de tudo, nada para mexer")
local onde_, falha = next(diag.falhas)
check(onde_ == nil, "sem erro no aparelho: " .. tostring(onde_) .. " " .. tostring(falha))
FIM()

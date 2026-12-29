-- LASTBUS-CIDADE: dá para chegar a pé a tudo que se usa, saindo do ônibus estacionado.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 3, semPerigos = true, tudo = true })
Tempestade.passo = function() end
for n = -4, 42 do Mapa.monta(n) end
ANDAR(1)
local CS = game:GetService("CollectionService")
local aberto, fechado = SOLIDOS(true), SOLIDOS(false)
check(#fechado > 1200, "peças sólidas no mapa: " .. #fechado)
local pior = 0
for _, a in ipairs(fechado) do if a.p.Name ~= "Limite" then pior = math.max(pior, math.abs(a.z) + math.min(a.hx, a.hz)) end end
check(pior < Mapa.LIMITE - 4, "a parede invisível fica depois de tudo que existe (" .. math.floor(pior) .. ")") -- já cortou a oficina ao meio

-- a parede invisível acompanha a estrada inteira (uma peça da Roblox vai até 2048 studs: a parede de 5200 parava no km 7)
local furos = {}
for x = -380, 4090, 30 do
	for _, l in ipairs({ -1, 1 }) do
		local tem = false
		for _, p in ipairs(Mapa.pasta().Chao:GetChildren()) do
			if p.Name == "Limite" and math.abs(x - p.Position.X) <= p.Size.X / 2 and math.abs(l * Mapa.LIMITE - p.Position.Z) <= p.Size.Z / 2 then tem = true break end
		end
		if not tem then table.insert(furos, x * l) end
	end
end
check(#furos == 0, "parede invisível dos dois lados da estrada inteira; furos em " .. table.concat(furos, " "):sub(1, 90))

local function saida(marca) -- onde se pisa ao descer pela porta da frente com o ônibus no lugar marcado
	local q = Rota.pontos(marca)[1]
	local p = CFrame.new(q[1], 0, q[3]) * CFrame.Angles(0, math.rad(q[4]), 0) * Vector3.new(9.2, 0, -18.4)
	return p.X, p.Z
end
local function confere(nome, x0, x1, z0, z1, sx, sz, solidos)
	local chega, area = ALCANCE(solidos, x0, x1, z0, z1, sx, sz)
	local n = 0
	for _, o in ipairs(CS:GetTagged("Interagir")) do
		local p = MUNDO(o)
		if p.X > x0 and p.X < x1 and p.Z > z0 and p.Z < z1 and not o:IsDescendantOf(Onibus.modelo) then
			n = n + 1
			local raio = math.min((o:GetAttribute("Raio") or 9) - 1.5, 6)
			check(chega(p.X, p.Z, raio), string.format("%s: chega em %s (%.0f, %.0f) %s", nome, o:GetAttribute("Texto"), p.X, p.Z, o.Parent.Parent.Name))
		end
	end
	print(string.format("%s: %d pontos, %.0f studs² andáveis", nome, n, area()))
	return chega, n
end
local x, z = saida("posto.Onibus1")
local chega, n = confere("posto", 1690, 2030, -290, -60, x, z, aberto)
check(n >= 12, "posto tem o que fazer: " .. n)
x, z = saida("mercado.Onibus1")
chega, n = confere("mercado e oficina", 1690, 2030, 190, 505, x, z, aberto)
check(n >= 25, "mercado e oficina têm o que fazer: " .. n)
check(chega(1806, 465, 3), "entra na oficina")
-- com as portas ainda fechadas: pela frente do mercado e, por fora, pelo beco até a oficina
local so = ALCANCE(fechado, 1690, 2030, 190, 505, x, z)
local e, b = Rota.pontos("mercado.Entrada1")[1], Rota.pontos("mercado.Beco1")[1]
check(so(e[1], e[3] + 8, 2) and so(b[1], b[3], 2) and so(1806, 465, 3), "sem abrir porta: mercado pela frente e oficina pelo beco")
-- poste caído na entrada: sai pela lateral ou pela doca
local BQ = Lugares.BLOQUEIO
local bloqueio = { p = nil, x = e[1], z = e[3] + BQ.z, y0 = 0, y1 = 14, hx = BQ.largura / 2, hz = BQ.fundo / 2, rx = 1, rz = 0, r = 9 }
local com = { bloqueio }
for _, a in ipairs(aberto) do table.insert(com, a) end
local dentro = ALCANCE(com, 1690, 2030, 190, 505, e[1], e[3] + 11)
check(dentro(x, z, 2), "com a entrada bloqueada ainda se volta ao ônibus de dentro do mercado")
local semSaida = { bloqueio }
for _, a in ipairs(fechado) do table.insert(semSaida, a) end
local preso = ALCANCE(semSaida, 1690, 2030, 190, 505, e[1], e[3] + 11)
check(not preso(x, z, 2), "o bloqueio fecha mesmo a frente (só abrindo outra porta)")
local pl, pd
for _, o in ipairs(CS:GetTagged("Interagir")) do
	if o:GetAttribute("Texto") == "ABRIR A SAÍDA LATERAL" then pl = MUNDO(o) elseif o:GetAttribute("Texto") == "LEVANTAR A PORTA DA DOCA" then pd = MUNDO(o) end
end
check(pl and pd and preso(pl.X, pl.Z, 6) and preso(pd.X, pd.Z, 6), "de dentro se alcança a saída lateral e a doca")
-- rodoviária
local a = Rota.pontosCom("rodoviaria.Chegada")[1]
chega, n = confere("rodoviária", -130, 130, -80, 180, a[2], a[4], aberto)
local px, pz = saida("rodoviaria.Onibus1")
check(chega(px, pz, 2) and n >= 5, "da plataforma até a porta do ônibus")
-- pontos de resgate: do sinal até a pista
for _, p in ipairs(Rota.pontosCom("sinal_resgate.Espera")) do
	local s, lado = Rota.onde(p[2], p[4])
	local rx, rz = Rota.ponto(s, lado)
	local ch = ALCANCE(aberto, p[2] - 120, p[2] + 120, p[4] - 90, p[4] + 90, p[2], p[4])
	check(ch(rx, rz, 4), string.format("do sinal de resgate em s=%.0f se chega à pista", s))
end
-- túnel: a alavanca
local t = Rota.pontos("abrigo.Parada1")[1]
confere("abrigo", 3880, 4070, -60, 60, t[1], t[3] + 14, aberto)
FIM()

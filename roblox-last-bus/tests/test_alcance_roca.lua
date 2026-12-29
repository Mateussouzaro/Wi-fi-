-- LASTBUS-ROCA: dá para chegar a pé a tudo que se usa na fazenda, na cooperativa e nos dois túneis; a parede invisível acompanha o trecho inteiro.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 3, semPerigos = true, tudo = true, destino = "longa" })
Tempestade.passo = function() end
for n = 36, 105 do Mapa.monta(n) end
ANDAR(1)
local CS = game:GetService("CollectionService")
local aberto = SOLIDOS(true)
check(#aberto > 900, "peças sólidas no trecho: " .. #aberto)
local pior, quem = 0, nil
for _, a in ipairs(aberto) do
	if a.p.Name ~= "Limite" and a.p.Parent.Name ~= "torre_alta" then -- as torres de energia são fundo de cena, do lado de lá
		local k = math.abs(a.z) + math.min(a.hx, a.hz)
		if k > pior then pior, quem = k, a.p.Parent.Name end
	end
end
check(pior < Mapa.LIMITE - 4, "a parede invisível fica depois de tudo que existe (" .. math.floor(pior) .. " " .. tostring(quem) .. ")")
local furos = {}
for x = 3600, 9800, 30 do
	for _, l in ipairs({ -1, 1 }) do
		local tem = false
		for _, p in ipairs(Mapa.pasta().Chao:GetChildren()) do
			if p.Name == "Limite" and math.abs(x - p.Position.X) <= p.Size.X / 2 and math.abs(l * Mapa.LIMITE - p.Position.Z) <= p.Size.Z / 2 then tem = true break end
		end
		if not tem then table.insert(furos, x * l) end
	end
end
check(#furos == 0, "parede invisível dos dois lados; furos em " .. table.concat(furos, " "):sub(1, 90))

local function saida(marca)
	local q = Rota.pontos(marca)[1]
	local p = CFrame.new(q[1], 0, q[3]) * CFrame.Angles(0, math.rad(q[4]), 0) * Vector3.new(9.2, 0, -18.4)
	return p.X, p.Z, q
end
local function confere(nome, sx, sz, x0, x1, z0, z1)
	local chega, area = ALCANCE(aberto, x0, x1, z0, z1, sx, sz)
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
for _, q in ipairs({ { "fazenda", 14 }, { "cooperativa", 14 } }) do
	local x, z, p = saida(q[1] .. ".Onibus1")
	local _, n = confere(q[1], x, z, p[1] - 190, p[1] + 190, p[3] - 170, p[3] + 170)
	check(n >= q[2], q[1] .. " tem o que fazer: " .. n)
end
-- pontos de resgate do trecho: do sinal até a pista
local sinais = 0
for _, p in ipairs(Rota.pontosCom("sinal_resgate.Espera")) do
	local s, lado = Rota.onde(p[2], p[4])
	if s > Rota.regioes[2].ini then
		sinais = sinais + 1
		local rx, rz = Rota.ponto(s, lado)
		local ch = ALCANCE(aberto, p[2] - 120, p[2] + 120, p[4] - 90, p[4] + 90, p[2], p[4])
		check(ch(rx, rz, 4), string.format("do sinal de resgate em s=%.0f se chega à pista", s))
	end
end
check(sinais >= 3, "resgate nos dois braços e depois da junção: " .. sinais)
-- os dois túneis: alavanca, bancada e pneus
for _, nome in ipairs({ "tunel10", "refugio" }) do
	local t = Rota.pontos(nome .. ".Parada1")[1]
	local _, n = confere(nome, t[1], t[3] + 14, t[1] - 95, t[1] + 95, t[3] - 60, t[3] + 60)
	check(n >= 1, nome .. " tem a alavanca")
end
check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()

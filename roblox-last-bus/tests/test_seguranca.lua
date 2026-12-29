-- LASTBUS-TESTES: pedidos trapaceiros ou estragados. Lixo em todas as ações, em todas as situações, não derruba o servidor nem cria número
-- quebrado; quem não dirige não manda no ônibus; o mesmo item não vale por dois; rajada de pedidos é cortada; andar dentro não teleporta.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 5, semPerigos = true })
local A, B = JOGADOR(1, "Ana"), JOGADOR(2, "Beto")
ANDAR(1)
local LIXO = { false, true, 0, -1, 1.5, 2.5, 1e308, -1e308, math.huge, -math.huge, 0 / 0, "", "A", "F", "agua", "galao", string.rep("x", 20000), {}, { 1, 2 }, { agua = 1 }, workspace, Vector3.new(0 / 0, 1, 2), 1, 2, 3 }
local function finito(v)
	if type(v) == "number" then return v == v and v ~= math.huge and v ~= -math.huge end
	if type(v) == "table" and v.X and type(v.X) == "number" and v.Y and type(v.Y) == "number" then return finito(v.X) and finito(v.Y) and (type(v.Z) ~= "number" or finito(v.Z)) end
	return true
end
local function quebrados()
	local r = {}
	for _, o in ipairs({ A, B, Onibus.modelo, ESTADO }) do
		for k, v in pairs(o:GetAttributes()) do if not finito(v) then table.insert(r, o.Name .. "." .. k) end end
	end
	return r
end
local function saudavel(onde)
	local q = quebrados()
	check(#q == 0, onde .. ": nenhum número quebrado " .. table.concat(q, ", "))
	check(#H.erros == 0 and #ERRORS == 0, onde .. ": servidor sem erros " .. table.concat(H.erros, " | "):sub(1, 400) .. table.concat(ERRORS, " | "):sub(1, 400))
end
local function lixo(plr, pula)
	local n = 0
	for nome in pairs(Partida.ACAO) do
		if not pula or not pula[nome] then
			for _, a in ipairs(LIXO) do
				PEDE(plr, nome, a, LIXO[n % #LIXO + 1])
				n = n + 1
				if n % 25 == 0 then ANDAR(1.05) end -- respeita o limite de pedidos para todos serem lidos
			end
		end
	end
	for _, a in ipairs(LIXO) do
		for _, b in ipairs({ 0, 0 / 0, math.huge, "x", {} }) do FIRE(H.remotos.Passo.OnServerEvent, plr, a, b, a) end
		local bp = DE(plr).bp
		if bp then FIRE(H.remotos.Passo.OnServerEvent, plr, bp.x, bp.z, a) end -- parada no lugar, girando um ângulo absurdo
	end
	for _, a in ipairs(LIXO) do PEDE(plr, a, a, a) end
	ANDAR(0.5)
	return n
end

-- a pé, a bordo, ao volante e caído
local total = lixo(A)
check(total > 400, total .. " pedidos estragados a pé")
saudavel("a pé")
check(A:GetAttribute("BP") == nil and A:GetAttribute("Mao") == nil and A:GetAttribute("Moch") == "", "lixo não embarca nem dá item")
Onibus.porta("F", true) Onibus.porta("T", true)
check(EMBARCAR(A, "F"), "Ana a bordo")
for _, giro in ipairs({ math.huge, -math.huge, 1e300 }) do
	FIRE(H.remotos.Passo.OnServerEvent, A, DE(A).bp.x, DE(A).bp.z, giro)
	check(finito(A:GetAttribute("BP")) and finito(DE(A).bp.giro), "ângulo absurdo é ignorado: " .. tostring(giro))
end
lixo(A, { desce = true })
saudavel("a bordo")
if not A:GetAttribute("BP") then Onibus.porta("F", true) EMBARCAR(A, "F") end
if A:GetAttribute("Assento") then PEDE(A, "levanta") ANDAR(1.1) end
check(USAR(A, "DIRIGIR"), "Ana ao volante")
lixo(A, { levanta = true, senta = true, desce = true })
saudavel("ao volante")
local m = tonumber(BUS("Marcha"))
check(BUS("Marcha") == "R" or BUS("Marcha") == "N" or m and m % 1 == 0 and m >= 1 and m <= 5, "marcha válida: " .. tostring(BUS("Marcha")))

-- quem não dirige não manda no ônibus
ANDAR(1.1)
PEDE(A, "motor", true) PEDE(A, "freio", true) ANDAR(0.5)
if Onibus.portaAberta("F") then PEDE(A, "porta", "F") end
if Onibus.portaAberta("T") then PEDE(A, "porta", "T") end
ANDAR(0.3)
IR(B, Onibus.paraMundo(40, 0, 0)) ANDAR(0.3)
local function foto() local t = {} for _, k in ipairs({ "Motor", "Freio", "PortaF", "PortaT", "Farol", "Limpador", "LuzInterna", "Manual", "Marcha", "Motorista" }) do t[#t + 1] = tostring(BUS(k)) end return table.concat(t, " ") end
local antes = foto()
EVENTOS = {}
for _, q in ipairs({ { "motor", false }, { "freio", false }, { "porta", "F" }, { "porta", "T" }, { "farol" }, { "limpador" }, { "luzinterna" }, { "manual" }, { "marcha", 5 }, { "acel" }, { "buzina" }, { "reboque" }, { "embarca", "F" }, { "embarca", "T" }, { "senta", "Motorista" } }) do PEDE(B, q[1], q[2]) end
ANDAR(0.3)
check(foto() == antes and ACHA("buzina") == nil and B:GetAttribute("BP") == nil, "de fora e de longe, Beto não mexe em nada: " .. foto())

-- o mesmo item não vale por dois
J.da(DE(A), "atadura")
IR(B, Onibus.paraMundo(6, 0, -18)) ANDAR(0.2)
PEDE(A, "passa", 2, "atadura") PEDE(A, "passa", 2, "atadura") PEDE(A, "larga", "atadura") PEDE(A, "usa", "atadura")
ANDAR(0.3)
local function conta(item) local n = 0 for _, j in ipairs(J.todos()) do for _, k in ipairs(j.mochila) do if k == item then n = n + 1 end end if j.mao == item then n = n + 1 end end return n end
check(conta("atadura") <= 1, "atadura não multiplica: " .. conta("atadura"))
local e0 = Onibus.e.estoque.agua + conta("agua")
for _ = 1, 6 do PEDE(A, "estoquePega", "agua") end
ANDAR(0.2)
check(Onibus.e.estoque.agua >= 0 and conta("agua") + Onibus.e.estoque.agua == e0, "água do estoque: o que sai de um lado entra no outro")

-- rajada: no máximo trinta pedidos por segundo
PEDE(A, "levanta") ANDAR(1.2)
EVENTOS = {}
local lidas, original = 0, Partida.ACAO.corre
Partida.ACAO.corre = function(...) lidas = lidas + 1 return original(...) end
for _ = 1, 500 do PEDE(A, "corre", true) end
Partida.ACAO.corre = original
check(lidas <= 30 and lidas > 0, "500 pedidos num instante, lidos " .. lidas)

-- andar dentro não teleporta: rajada de passos não soma distância
ANDAR(2)
local z0 = DE(A).bp and DE(A).bp.z
check(z0 ~= nil and z0 < -8, "Ana está na frente do ônibus")
for k = 1, 60 do FIRE(H.remotos.Passo.OnServerEvent, A, 0.2, math.min(17, z0 + k), 0) end
check(DE(A).bp.z - z0 <= 27, string.format("sessenta passos no mesmo instante andaram %.1f studs", DE(A).bp.z - z0))
local z1 = DE(A).bp.z
for k = 1, 60 do FIRE(H.remotos.Passo.OnServerEvent, A, 0.2, math.max(z0, z1 - k), 0) end
check(z1 - DE(A).bp.z < 3, string.format("sem tempo passado, não anda mais: %.1f", z1 - DE(A).bp.z))
saudavel("depois de tudo")

-- caído também não apronta
PEDE(A, "desce") ANDAR(0.2)
J.machuca(DE(A), 500) ANDAR(0.3)
lixo(A, { })
saudavel("caído")
FIM()

-- FACELESS-SISTEMAS: a luz no ar (LuzNoAr): halo só em lâmpada acesa e à vista, dentro do limite da qualidade; feixe de luar que entra pela
-- janela; relâmpago com trovão, com e sem "reduzir clarões"; nada sobra quando a peça sai do aparelho.
dofile("tests/dupla.lua")
DUPLA.subir({ outros = 0 })
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Planta = require(game:GetService("ReplicatedStorage").Shared.Planta)
local Mundo, Luzes, Estado = CLI("Mundo"), CLI("LuzesCliente"), CLI("Estado")
local PLANTA = Planta.montar()
Config.AR.RAIO.CHANCE = -1 -- sem relâmpago fora da parte dele
JOGAR(13)
for _, c in ipairs(ctx.Luzes.CIRCUITOS) do ctx.Luzes.ligar(c, true) end
local function estar(sala, dx, dz)
	local a = PLANTA.porId[sala]
	EU.Character:PivotTo(CFrame.new((a.x0 + a.x1) / 2 + (dx or 0), a.y + 3, (a.z0 + a.z1) / 2 + (dz or 0)))
	for _ = 1, 45 do QUADRO(1 / 15) end
end
local Q = Config.QUALIDADE
local function halos()
	local n, ruins = 0, {}
	for _, e in ipairs(Luzes._lista) do
		local g = e.parte:FindFirstChild("Halo")
		if g and g.Enabled then
			n = n + 1
			if not e.acesa or not Mundo.ve(e.sala) then table.insert(ruins, e.peca .. "@" .. tostring(e.sala)) end
			if g.Luz.ImageTransparency < 0 or g.Luz.ImageTransparency >= 1 then table.insert(ruins, e.peca .. " transparência " .. g.Luz.ImageTransparency) end
		end
	end
	return n, ruins
end
for _, x in ipairs({ { "alta", "saguao" }, { "baixa", "q104" }, { "baixa", "corredor_a" } }) do
	local q, s = x[1], x[2]
	Estado.config.qualidade = q
	Estado.avisar("config")
	estar(s, 0, s == "saguao" and 10 or 0)
	local n, ruins = halos()
	check(n > 0 and n <= Q[q].halos, s .. ", " .. q .. ": halos nas lâmpadas acesas (" .. n .. " de " .. Q[q].halos .. ")")
	check(#ruins == 0, s .. ", " .. q .. ": halo onde não devia: " .. tostring(ruins[1]))
end
ctx.Luzes.ligar("andar", false)
for _ = 1, 40 do QUADRO(1 / 30) end
local _, ruins = halos()
check(#ruins == 0, "faltou luz: o halo apaga junto (" .. tostring(ruins[1]) .. ")")
local vermelhos = 0
for _, e in ipairs(Luzes._lista) do if e.peca == "luz_emergencia" and e.parte:FindFirstChild("Halo") and e.parte.Halo.Enabled then vermelhos = vermelhos + 1 end end
check(vermelhos > 0, "e a luz de emergência ganha o dela")
ctx.Luzes.ligar("andar", true)

estar("saguao", 0, 10)
local janelas = {}
for _, e in ipairs(Luzes._lista) do if e.peca == "janela" and e.sala == "saguao" then table.insert(janelas, e) end end
check(#janelas >= 4, "janelas do saguão: " .. #janelas)
for _, e in ipairs(janelas) do
	local b = e.parte:FindFirstChild("Feixe")
	check(b and b.Enabled and b.LightInfluence == 0, "luar entra pela janela")
	check(b.Attachment1.WorldPosition.Y < b.Attachment0.WorldPosition.Y - 3, "o feixe desce até o piso")
	check((b.Attachment1.WorldPosition - b.Attachment0.WorldPosition).Unit:Dot(e.parte.CFrame.LookVector) > 0.5, "para dentro do hotel")
end
-- relâmpago: vai até o instante do próximo raio e anda quadro a quadro
Config.AR.RAIO.CHANCE = 2
local Ceu = require(game:GetService("ReplicatedStorage").Shared.CeuRegra)
local Som = CLI("Som")
local tocou = 0
local original = Som.tocar
Som.tocar = function(n, o)
	if n == "trovao" then
		tocou = tocou + 1
		check(o.vol > 0.2 and o.vol <= 1.01, "volume do trovão: " .. o.vol)
	end
	return original(n, o)
end
local j = janelas[1]
for _, reduzir in ipairs({ false, true }) do
	Estado.config.reduzir = reduzir
	local n0 = math.floor(MOCK_TIME / Config.AR.RAIO.JANELA) + 1
	local ini, forca, atraso = Ceu.raio((n0 + 0.01) * Config.AR.RAIO.JANELA, Config.AR.RAIO)
	MOCK_TIME = ini - 0.05
	tocou = 0
	local topo, vista = 0, 0
	while MOCK_TIME < ini + atraso + 2.2 do -- quadro a quadro no clarão, a passos largos depois
		local dt = MOCK_TIME < ini + 0.4 and 1 / 60 or 0.1
		MOCK_TIME = MOCK_TIME + dt
		QUADRO(dt)
		topo, vista = math.max(topo, j.luz.Enabled and j.luz.Brightness or 0), math.max(vista, j.parte.Noite.Brightness)
	end
	local base = j.d.brilho
	if reduzir then
		check(topo > base * 1.2 and topo < base + 0.32 * Config.AR.RAIO.LUZ, "reduzir clarões: a janela só clareia um pouco (" .. topo .. ")")
	else
		check(topo > base + 0.45 * Config.AR.RAIO.LUZ and vista > 1 + 0.45 * Config.AR.RAIO.VISTA, "o relâmpago entra pela janela (" .. topo .. ", vista " .. vista .. ")")
	end
	check(j.luz.Brightness <= base + 1e-6 and near(j.luz.Range, j.d.alcance) and near(j.parte.Noite.Brightness, 1), "depois do clarão tudo volta ao que era")
	check(tocou == 1, "um trovão por raio: " .. tocou)
end
Estado.config.reduzir = false
Som.tocar = original
-- lâmpada de parede: do outro lado da parede o halo não vaza
local w, paredes = nil, 0
for _, e in ipairs(Luzes._lista) do
	if e.frente then
		paredes = paredes + 1
		check((e.pos - e.parte.Parent:GetPivot().Position):Dot(e.frente) > 0, "a lâmpada olha para fora da parede: " .. e.peca)
		if e.sala == "saguao" and e.halo and e.k and e.k > 0.5 then w = e end
	end
end
check(paredes > 20 and w ~= nil, "lâmpadas de parede: " .. paredes)
local antes = CAM.CFrame
for _, x in ipairs({ { 6, true }, { -3, false } }) do
	CAM.CFrame = CFrame.new(w.pos + w.frente * x[1])
	Luzes.Ar.passo({ w }, MOCK_TIME, false, Estado.qualidade())
	check(w.parte.Halo.Enabled == x[2], "halo visto " .. (x[2] and "de frente" or "de trás da parede") .. ": " .. tostring(w.parte.Halo.Enabled))
end
CAM.CFrame = antes
-- peça que sai do aparelho e volta não fica com dois halos
local a
for _, e in ipairs(Luzes._lista) do if e.parte:FindFirstChild("Halo") and e.parte.Halo.Enabled then a = e break end end
Luzes.Ar.saiu(a)
check(a.parte:FindFirstChild("Halo") == nil and a.brilho == nil, "saiu do aparelho: o halo vai junto")
QUADRO(1 / 30)
local n = 0
for _, x in ipairs(a.parte:GetChildren()) do if x.Name == "Halo" then n = n + 1 end end
check(n == 1, "voltou: um halo só (" .. n .. ")")
FIM()

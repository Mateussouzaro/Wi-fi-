-- LASTBUS-CAMERA: a câmera de quem dirige, com as paredes de verdade (raio.lua): debaixo da cobertura da rodoviária, na rua, no posto, no mercado e no
-- túnel ela nunca entra em parede, nunca perde o ônibus de vista e, girando o dedo para todo lado, continua do lado de cá do que tapa a vista.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
dofile("tests/raio.lua")
QUADROS_POR_S = 20
PALCO.subir({ semente = 6, tudo = true, semPerigos = true })
local A = JOGADOR(1, "Ana")
LIGAR_APARELHO(A, "toque", 873, 393, 58)
local diag = RODAR_CLIENTE()
local N, Cam = CLI("Nucleo"), CLI("Camera")
CLICAR(GUI("Jogar"))
ANDAR(1)
RAIO_REAL()

local function dentroDe(p, folga)
	for _, q in ipairs(CAIXAS_DO_MAPA()) do
		local rel = p - q.Position
		if rel.Magnitude < q.Size.Magnitude / 2 + 1 then
			local l = q.CFrame:VectorToObjectSpace(rel)
			if math.abs(l.X) < q.Size.X / 2 - folga and math.abs(l.Y) < q.Size.Y / 2 - folga and math.abs(l.Z) < q.Size.Z / 2 - folga then return q end
		end
	end
end
local ruins, vistas, perto = {}, 0, 1e9
--- A vista de agora presta? Guarda o que está errado, com o lugar.
local function olha(onde)
	local cam = workspace.CurrentCamera
	if Cam.modo ~= "atras" then ruins[onde .. ": câmera " .. tostring(Cam.modo)] = 1 return end
	local p, b = cam.CFrame.Position, N.onibus().chassi
	local meio = b.Position + Vector3.new(0, 5.5, 0)
	vistas = vistas + 1
	local function erro(oque) ruins[onde .. ": " .. oque] = (ruins[onde .. ": " .. oque] or 0) + 1 end
	local q = dentroDe(p, 0.05)
	if q then erro("dentro de " .. q.Name .. " de " .. q.Parent.Name) end
	if p.Y < 0.6 then erro("debaixo do chão") end
	local bate = RAIO_CAIXAS(CAIXAS_DO_MAPA(), meio, p - meio)
	if bate and bate.Distance < (p - meio).Magnitude - 0.6 then erro("tapada por " .. bate.Instance.Name .. " de " .. bate.Instance.Parent.Name) end
	local reto = (meio - p).Unit:Dot(cam.CFrame.LookVector)
	if reto < math.cos(math.rad(cam.FieldOfView / 2 + 6)) then erro("ônibus fora do quadro") end
	perto = math.min(perto, (p - meio).Magnitude)
end
local function gira(onde)
	for k = 0, 11 do
		for _, alto in ipairs({ -0.35, 0, 0.3 }) do
			Cam.yaw, Cam.pitch = k * math.pi / 6, alto
			Cam._girar(0, 0)
			ANDAR(0.1)
			olha(onde .. " girando")
		end
	end
	Cam.yaw, Cam.pitch = 0, 0
	ANDAR(0.5)
end

USA("ABRIR A PORTA")
ENTRA(BUS("PortaF") and "F" or "T")
USA("DIRIGIR")
ANDAR(0.5)
check(N.dirigindo() and Cam.modo == "atras", "no volante a câmera vai para trás do ônibus: " .. tostring(Cam.modo))
gira("rodoviária")

-- o ônibus é posto, freado, em cada pedaço da estrada (nas duas rotas e nos dois lados da pista), virado para onde a pista vai
for n = -4, 42 do Mapa.monta(n) end
local function poe(s, lado, fora, vira)
	local x, z, h = Rota.ponto(s, lado)
	local r = math.rad(h)
	Onibus.chassi.CFrame = CFrame.new(x - math.sin(r) * fora, Onibus.chassi.Position.Y, z + math.cos(r) * fora) * CFrame.Angles(0, math.rad(-90 - h - (vira or 0)), 0)
	ANDAR(0.6)
end
for _, lado in ipairs({ "A", "B" }) do
	for s = lado == "A" and 60 or 860, lado == "A" and 3900 or 2980, 70 do
		poe(s, lado, (s / 70) % 2 < 1 and 14 or -14)
		olha(lado .. " s " .. s)
	end
	local _, sp, alvo = DESVIO_PARADA(lado)
	poe(sp, lado, alvo)
	gira("parada " .. lado)
end
poe(3915, "A", 0)
gira("túnel")
local l = {}
for k, n in pairs(ruins) do table.insert(l, k .. " x" .. n) end
table.sort(l)
check(vistas > 150, "olhou bastante: " .. vistas)
check(#l == 0, "a vista de quem dirige está sempre livre: " .. table.concat(l, " | "):sub(1, 1500))
check(perto > 9, string.format("a câmera não encosta no ônibus: %.1f", perto))
for k, e in pairs(diag.falhas) do check(false, "falhou " .. k .. ": " .. tostring(e):sub(1, 200)) end
FIM()

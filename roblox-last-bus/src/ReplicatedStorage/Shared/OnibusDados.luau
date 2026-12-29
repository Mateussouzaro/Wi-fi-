-- OnibusDados: planta do ônibus para o jogo (PURO). Coordenadas locais do modelo: x = direita, y = altura, z = para trás
-- (frente = -Z), origem no chão, no meio. Medidas de tools/modelagem/lb_onibus_medidas.py. Story: LASTBUS-ONIBUS
local O = {}

O.CENTRO_Y = 6.8 -- altura do centro do chassi (peça de física) sobre a origem
O.CASCO = { 12.6, 10.2, 45.4 } -- caixa de colisão
O.PISO = 3.9
O.RODAS = { FE = { -5.75, -12.6 }, FD = { 5.75, -12.6 }, TE = { -5.75, 11.4 }, TD = { 5.75, 11.4 } }
O.RAIO_RODA = 1.75
O.NOMES_RODA = { FE = "dianteiro esquerdo", FD = "dianteiro direito", TE = "traseiro esquerdo", TD = "traseiro direito" }
O.VOLANTE = { -3.7, 6.86, -19.86 }

-- portas do lado direito: z0..z1 da abertura. xEnt = onde o corpo aparece dentro, xSai = onde pisa fora
O.PORTAS = { F = { nome = "da frente", z0 = -20.6, z1 = -16.2, folha = 2.16 }, T = { nome = "do meio", z0 = 0.6, z1 = 6.4, folha = 2.86 } }
O.PORTA_X_DENTRO = 5.0
O.PORTA_X_FORA = 9.2

-- por onde o centro do corpo pode andar (o raio do corpo já está descontado). A passagem da catraca é estreita de propósito
O.LIVRE = {
	{ -0.85, 2.85, -11.5, 18.2 }, -- corredor: x0, x1, z0, z1
	{ -2.85, 2.85, 3.2, 17.6 }, -- ao lado da cozinha e da bancada
	{ 2.85, 5.6, 1.5, 5.5 }, -- porta do meio
	{ -0.15, 0.70, -15.5, -11.3 }, -- catraca
	{ -0.85, 5.6, -19.3, -15.4 }, -- frente e porta 1
}
O.CATRACA_Z = -13.3

-- assentos: { x, altura do banco, z, giro (0 = para a frente) }. Na ordem em que são oferecidos
O.ASSENTOS = {
	Motorista = { -3.7, 5.4, -17.75, 0, posto = "motorista" },
	Navegador = { -4.75, 5.4, -13.25, -90, posto = "navegador" },
	Meteorologista = { 4.9, 5.4, -10.97, 0, posto = "meteorologista" },
}
O.ORDEM_ASSENTOS = {}
do
	local L = {
		{ "Assento1", -5.02, 5.4, -9.7 }, { "Assento2", -2.86, 5.4, -9.7 }, { "Assento3", -5.02, 5.4, -6.2 }, { "Assento4", -2.86, 5.4, -6.2 },
		{ "Assento5", -5.02, 5.4, -2.7 }, { "Assento6", -2.86, 5.4, -2.7 }, { "Assento7", -5.02, 5.4, 0.8 }, { "Assento8", -2.86, 5.4, 0.8 },
		{ "Assento9", 4.98, 5.4, -8.6 }, { "Assento10", 4.98, 5.4, -5.2 }, { "Assento11", 4.98, 5.4, -1.8 },
		{ "Fundo1", -4.9, 5.92, 20.2 }, { "Fundo2", -2.45, 5.92, 20.2 }, { "Fundo3", 0, 5.92, 20.2 }, { "Fundo4", 2.45, 5.92, 20.2 }, { "Fundo5", 4.9, 5.92, 20.2 },
	}
	for _, a in ipairs(L) do
		O.ASSENTOS[a[1]] = { a[2], a[3], a[4], 0 }
		table.insert(O.ORDEM_ASSENTOS, a[1])
	end
end

-- no ônibus parado do terminal o fundo ainda está vazio: a turma da sala se junta em volta do banco de trás (peça onibus_bancos_sala).
-- { x, altura do banco, z, giro }, na ordem em que os lugares enchem
O.TURMA = {
	{ 0, 5.92, 20.2, 0 }, { -2.45, 5.92, 20.2, 0 }, { 2.45, 5.92, 20.2, 0 }, { -4.9, 5.92, 20.2, 0 }, { 4.9, 5.92, 20.2, 0 },
	{ -4.45, 5.4, 15.85, -90 }, { 4.45, 5.4, 15.85, 90 }, { -4.45, 5.4, 13.35, -90 }, { 4.45, 5.4, 13.35, 90 },
	{ -4.45, 5.4, 10.85, -90 }, { 4.45, 5.4, 10.85, 90 }, { -4.45, 5.4, 8.35, -90 },
}

-- postos de trabalho: ponto onde se fica de pé { x, z }, para onde olhar
O.POSTOS = {
	Radar = { 2.7, -11.2 }, Mapa = { -0.7, -11.4 }, Cozinha = { -2.6, 5.6 }, AguaBus = { -2.7, 3.3 }, Bancada = { -2.7, 12.0 }, Eletrica = { -2.8, 15.8 },
	Enfermaria = { 2.7, 10.6 }, Estoque = { 2.8, 16.9 }, MotorDentro = { 0, 15.4 }, Radio = { 0.2, -18.9 }, Letreiro = { 1.6, -18.9 },
}
-- pontos por fora: { x, y, z }
O.FORA = { Diesel = { 7.6, 3.1, -9.1 }, Bagageiro = { 7.6, 2.4, -4.2 }, Motor = { 0, 3.6, 25.2 }, Radiador = { -4.3, 4.9, 24.5 }, LataE = { -8.0, 5, -4 }, LataD = { 8.0, 5, 14 } }
-- cargas pesadas viajam no estoque do fundo
O.CARGAS = { { 5.0, 4.1, 18.25 }, { 5.0, 4.1, 16.9 }, { 5.0, 4.1, 15.55 }, { 5.0, 6.46, 18.25 }, { 5.0, 6.46, 16.9 }, { 5.0, 6.46, 15.55 } }

--- Onde fica o corpo de quem senta no banco `a`, a partir da origem do ônibus. meio = altura do centro do corpo sobre o assento (Pose.alturaSentado).
function O.noBanco(a, meio) return CFrame.new(a[1], a[2] + meio, a[3]) * CFrame.Angles(0, math.rad(a[4]), 0) end

--- Altura do piso no ponto (degraus das portas) ou, no banco do fundo, a que deixa o corpo na altura do assento.
function O.altura(x, z)
	if z > 19 then return O.PISO + O.ASSENTOS.Fundo1[2] - O.ASSENTOS.Assento1[2] end
	for _, p in pairs(O.PORTAS) do
		if z >= p.z0 - 0.2 and z <= p.z1 + 0.2 and x > 3.72 then
			return x > 5.1 and 2.25 or 3.1
		end
	end
	return O.PISO
end

function O.dentro(x, z)
	for _, r in ipairs(O.LIVRE) do
		if x >= r[1] - 1e-4 and x <= r[2] + 1e-4 and z >= r[3] - 1e-4 and z <= r[4] + 1e-4 then return true end
	end
	return false
end

--- Anda (dx, dz) deslizando nas beiradas. -> x, z novos.
function O.anda(x, z, dx, dz)
	local passos = math.max(1, math.ceil(math.max(math.abs(dx), math.abs(dz)) / 0.35))
	dx, dz = dx / passos, dz / passos
	for _ = 1, passos do
		if O.dentro(x + dx, z + dz) then
			x, z = x + dx, z + dz
		elseif math.abs(dx) > 1e-5 and O.dentro(x + dx, z) then
			x = x + dx
		elseif math.abs(dz) > 1e-5 and O.dentro(x, z + dz) then
			z = z + dz
		elseif math.abs(dz) > math.abs(dx) * 1.2 then -- ajuda a acertar a boca da catraca
			local r = O.LIVRE[4]
			local alvo = math.max(r[1], math.min(r[2], x))
			local d = math.max(-0.12, math.min(0.12, alvo - x))
			if z > r[3] - 3 and z < r[4] + 3 and math.abs(d) > 1e-4 and O.dentro(x + d, z) then x = x + d end
		end
	end
	return x, z
end

--- Ponto livre mais perto (quem levanta de um banco vai para o corredor).
function O.maisPerto(x, z)
	local melhor, bx, bz = math.huge, 0, 0
	for _, r in ipairs(O.LIVRE) do
		local px, pz = math.max(r[1], math.min(r[2], x)), math.max(r[3], math.min(r[4], z))
		local d = (px - x) ^ 2 + (pz - z) ^ 2
		if d < melhor then melhor, bx, bz = d, px, pz end
	end
	return bx, bz
end

--- Porta cuja abertura inclui z (com folga), ou nil.
function O.portaEm(z, folga)
	folga = folga or 0
	for k, p in pairs(O.PORTAS) do
		if z >= p.z0 - folga and z <= p.z1 + folga then return k, p end
	end
	return nil
end

--- A catraca separa a frente do salão: de um lado não se usa o que é do outro. O que fica junto dela (mapa, radar, navegador) serve aos dois.
function O.mesmoLado(z, zPonto)
	return not (z < O.CATRACA_Z and zPonto > -11.5 or z >= O.CATRACA_Z and zPonto < -15.2)
end

--- Quem está fora, em (x, z) local, pode embarcar por qual porta?
function O.boca(x, z)
	if x < 5.4 or x > 11.5 then return nil end
	return (O.portaEm(z, 0.8))
end

--- Distância (no chão) de um ponto local até a lataria: 0 = encostado.
function O.distanciaCasco(x, z)
	local hx, hz = O.CASCO[1] / 2, O.CASCO[3] / 2
	local dx, dz = math.max(0, math.abs(x) - hx), math.max(0, math.abs(z) - hz)
	return math.sqrt(dx * dx + dz * dz)
end

return O

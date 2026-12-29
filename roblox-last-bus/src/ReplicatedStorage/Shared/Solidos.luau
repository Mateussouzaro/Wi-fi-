-- Solidos: lê do mundo o que o ônibus pode bater e entrega ao Caminho (Story: LASTBUS-PILOTO). O aparelho do motorista usa para dirigir; o
-- servidor usa antes de derrubar um poste ou um carro, para nunca fechar a estrada.
local Rota = require(script.Parent.Rota)
local Caminho = require(script.Parent.Caminho)
local Viagem = require(script.Parent.Viagem)
local S = {}

local filtro = OverlapParams.new()
filtro.FilterType = Enum.RaycastFilterType.Include
filtro.RespectCanCollide = true
local fichas = setmetatable({}, { __mode = "k" }) -- [peça] = { CFrame, retângulo }: quase tudo é parado, só se lê uma vez

--- Retângulos do que é sólido na estrada entre s0 e s1. largo = function(s) -> olha também o pátio? (nil = só a pista)
function S.perto(lado, s0, s1, largo)
	local r, visto = {}, {}
	local mapa = workspace:FindFirstChild("Mapa")
	if not mapa then return r end
	filtro.FilterDescendantsInstances = { mapa }
	for s = s0, s1, 48 do
		local x, z, rumo = Rota.ponto(s + 24, lado)
		local a, b = -Caminho.LADO, Caminho.LADO
		if largo and (largo(s) or largo(s + 48)) then a, b = Caminho.OMIN, Caminho.OMAX end
		local rd, meio = math.rad(rumo), (a + b) / 2
		local cf = CFrame.new(x - math.sin(rd) * meio, 6.8, z + math.cos(rd) * meio) * CFrame.Angles(0, -rd, 0)
		for _, p in ipairs(workspace:GetPartBoundsInBox(cf, Vector3.new(66, 10.2, b - a + 32), filtro)) do
			if not visto[p] then
				visto[p] = true
				local f, onde = fichas[p], p.CFrame
				if not f or f[1] ~= onde then
					f = { onde, Caminho.solido(onde, p.Size) or false }
					fichas[p] = f
				end
				if f[2] then table.insert(r, f[2]) end
			end
		end
	end
	return r
end

--- Onde um poste em (x, z) vai ficar deitado quando tombar para o meio da pista.
function S.poste(x, z, s, lado)
	local cx, cz = Rota.ponto(s, lado)
	local dx, dz = cx - x, cz - z
	local n = math.max(1, math.sqrt(dx * dx + dz * dz))
	return { x = x + dx / n * 15, z = z + dz / n * 15, hx = 15.5, hz = 1.5, rx = dx / n, rz = dz / n, r = 15.6 }
end
--- Onde um carro que voou vai parar (ele cai girando: conta a volta inteira).
function S.carro(x, z) return { x = x, z = z, hx = 8, hz = 8, rx = 1, rz = 0, r = 11.4 } end

--- Com mais estes obstáculos (lista de retângulos), o ônibus ainda passa com folga na altura s?
function S.passa(lado, s, novos)
	local l = S.perto(lado, s - 170, s + 130)
	for _, a in ipairs(novos) do table.insert(l, a) end
	return Caminho.passa({ lado = lado, s0 = s - 160, s1 = math.min(Viagem.fim() + 20, s + 120), solidos = l })
end

return S

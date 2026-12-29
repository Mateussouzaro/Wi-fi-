-- LASTBUS-TORNADO: o funil é uma peça só para quem olha: em dois minutos de balanço nenhum anel se separa do vizinho nem da nuvem, em nenhum lado,
-- perto (tamanho real) e longe (desenhado menor, na direção certa e com o mesmo tamanho aparente).
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 20
PALCO.subir({ semente = 3, semPerigos = true })
local A = JOGADOR(1, "Ana")
LIGAR_APARELHO(A, "toque", 873, 393, 58)
RODAR_CLIENTE()
CLICAR(GUI("Jogar"))
ANDAR(1)
local N, T = CLI("Nucleo"), CLI("TornadoVisual")
local cam = workspace.CurrentCamera
local chao = Vector3.new(cam.CFrame.Position.X, 0, cam.CFrame.Position.Z)
N.T.ativa = true
local function vai(dist, dt)
	N.T.x, N.T.z = chao.X + dist, chao.Z
	T.passo(dt)
end
vai(400, 0.05)
local pecas = {}
local pasta = workspace:FindFirstChild("Tempestade")
for _, p in ipairs(pasta and pasta:GetDescendants() or {}) do if p:IsA("BasePart") then pecas[p.Name:match("^%a+%d+") or p.Name] = p end end
check(pecas.Anel01 ~= nil and pecas.Anel10 ~= nil, "o tornado está no mundo")
local function peca(nome) return pecas[nome] end
local function meio(p) return p.CFrame.Position end

-- borda de cima de um anel x borda de baixo do seguinte: em cada direção, quanto uma passa da outra (em partes da altura do anel)
local pior, onde, piorNuvem = 1e9, "", 1e9
for passo = 1, 480 do
	vai(400, 0.25)
	for k = 1, 9 do
		local a, b = peca(string.format("Anel%02d", k)), peca(string.format("Anel%02d", k + 1))
		for q = 0, 11 do
			local f = q * math.pi / 6
			local d = Vector3.new(math.cos(f), 0, math.sin(f))
			local function borda(p, r, s) -- ponto da borda do anel nessa direção
				local c = p.CFrame
				local up = c.UpVector
				local lado = (d - up * d:Dot(up)).Unit
				return c.Position + up * (s * p.Size.Y / 2) + lado * r
			end
			local r = b.Size.X * 0.36
			local sobra = (borda(a, r, 1).Y - borda(b, r, -1).Y) / b.Size.Y
			if sobra < pior then pior, onde = sobra, string.format("Anel%02d/%02d", k, k + 1) end
		end
	end
	local topo = peca("Anel10")
	for q = 0, 11 do
		local f = q * math.pi / 6
		local up = topo.CFrame.UpVector
		local d = Vector3.new(math.cos(f), 0, math.sin(f))
		local y = (topo.Position + up * topo.Size.Y / 2 + (d - up * d:Dot(up)).Unit * topo.Size.X / 2).Y
		piorNuvem = math.min(piorNuvem, y - 650) -- a cúpula da nuvem desce até 610 no meio e passa de 650 na beirada do funil
	end
end
check(pior > 0.2, string.format("um anel sempre entra no outro: pior sobra %.2f da altura (%s)", pior, onde))
check(piorNuvem > 0, string.format("a boca do funil sempre entra na nuvem: %.0f", piorNuvem))
check(T.inclina(0) == 1 and T.inclina(1) == 0 and T.inclina(0.5) < 0.5, "embaixo o anel acompanha a espinha e em cima chega deitado")

-- longe: mais perto e menor, mas o ângulo na tela é o do tamanho de verdade
local perto = peca("Anel10").Size.X
for _, dist in ipairs({ 1500, 3000 }) do
	vai(dist, 0.05)
	local an = peca("Anel01")
	local d = (meio(an) - cam.CFrame.Position) * Vector3.new(1, 0, 1)
	local k = peca("Anel10").Size.X / perto
	check(math.abs(d.Magnitude / dist - k) < 0.03, string.format("a %d o funil é desenhado a %.0f com escala %.2f", dist, d.Magnitude, k))
	check(d.Magnitude < 1300, "sempre dentro do que o aparelho desenha")
end
FIM()

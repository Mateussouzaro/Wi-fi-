-- Carros (etapa D): bases por categoria, variantes, montagem por malha (carregador injetado) e forma de reserva.
-- bash tests/run_all.sh test_carros
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Cat = require(SHARED.CarCatalog)
local CF = require(MODS.CarFormas)
local CB = require(MODS.CarBuilder)

-- 1. cada categoria tem base; cada carro resolve para a base da sua categoria com variante válida
for _, c in ipairs(Config.CATEGORIAS) do
	local b = CF.BASES[c]
	check(b ~= nil and type(b.malha) == "number" and b.comprimento > 0, "base da categoria " .. c)
	check(CF.PROPORCOES[c] ~= nil, "forma de reserva da categoria " .. c)
end
local combos = {}
for _, c in ipairs(Cat.lista) do
	local v = CF.variante(c)
	check(v.base == c.categoria, "base = categoria: " .. c.id)
	check(type(v.asa) == "boolean" and type(v.faixa) == "boolean", "asa/faixa: " .. c.id)
	check(v.aro == "A" or v.aro == "B", "aro A|B: " .. c.id)
	check(v.corAro == "escuro" or v.corAro == "cromado" or v.corAro == "detalhe", "cor do aro: " .. c.id)
	local chave = string.format("%s|%s|%s|%s|%s|%.2f,%.2f,%.2f", v.base, tostring(v.asa), tostring(v.faixa), v.aro, v.corAro,
		c.cores.principal.R, c.cores.principal.G, c.cores.principal.B)
	check(not combos[chave], "variante única: " .. c.id)
	combos[chave] = true
	local v2 = CF.variante(c)
	check(v2.asa == v.asa and v2.aro == v.aro and v2.k == v.k, "variante determinística: " .. c.id)
end
check(CF.variante(Cat.get("bolinha")).aro == "A", "1º carro da categoria usa o aro A")

-- 2. sem id: forma de Parts, ≤ 60 peças, Corpo, rodas, frente = -Z, sem colisão fora do Corpo
for _, c in ipairs(Cat.lista) do
	local m = CB.build(c, CFrame.new(10, 0, 5), {})
	local n, col, rodas = 0, 0, 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			n = n + 1
			if d.CanCollide then col = col + 1 end
			if d.Name:find("^Roda_") then rodas = rodas + 1 end
		end
	end
	check(n <= 60, c.id .. ": ≤ 60 peças (" .. n .. ")")
	check(col == 1 and m.PrimaryPart.CanCollide, c.id .. ": só o Corpo colide")
	check(rodas == 4, c.id .. ": 4 rodas")
	check(m:GetAttribute("Visual") == "codigo", c.id .. ": sem malha carregável (teste offline) usa código")
	check((CB.malhaDe(c) == nil) == (CF.BASES[c.categoria].malha == 0), c.id .. ": malhaDe segue o id da base")
	local farol = m:FindFirstChild("Farol")
	check(farol and farol.Position.Z < m.PrimaryPart.Position.Z and farol.Material == Enum.Material.Neon, c.id .. ": faróis Neon na frente (-Z)")
	check(near(m.PrimaryPart.Position.X, 10, 1e-6) and near(m.PrimaryPart.Position.Z, 5, 1e-6), c.id .. ": no cf pedido")
end

-- 3. com id da base: monta da malha (carregador injetado), pinta por peça, escolhe peças da variante
local function falsaMalha()
	local tpl = Instance.new("Model")
	local function p(nome, pos, tam)
		local x = Instance.new("Part")
		x.Name, x.Position, x.Size = nome, pos, tam
		x.Parent = tpl
	end
	p("Body_Carroceria", Vector3.new(0, 2, 0), Vector3.new(7, 3, 15))
	p("Body_Vidro", Vector3.new(0, 3.2, 0.5), Vector3.new(5, 1, 5))
	p("Body_Farol", Vector3.new(1.5, 1.5, -7.4), Vector3.new(1, 0.2, 0.2))
	p("Body_Neon", Vector3.new(3.4, 1, 0), Vector3.new(0.1, 0.1, 8))
	p("Opt_Asa", Vector3.new(0, 3.4, 7), Vector3.new(6, 0.1, 1))
	p("Opt_Faixa", Vector3.new(0, 3.5, 0), Vector3.new(1, 0.05, 15))
	for _, w in ipairs({ "FL", "FR", "RL", "RR" }) do
		local z = w:sub(1, 1) == "F" and -4.5 or 4.5
		local x = w:sub(2, 2) == "L" and -3 or 3
		p("Wheel_" .. w .. "_Tyre", Vector3.new(x, 1.3, z), Vector3.new(1.2, 2.6, 2.6))
		p("Wheel_" .. w .. "_Rim", Vector3.new(x, 1.3, z), Vector3.new(1.1, 2, 2))
		p("Wheel_" .. w .. "_RimB", Vector3.new(x, 1.3, z), Vector3.new(1.1, 2, 2))
	end
	return tpl
end
local cargas = 0
local orig = CB.carregar
CB.carregar = function(id) cargas = cargas + 1; return id == 123 and falsaMalha() or nil end
local salvo = { p = CF.BASES.popular.malha, s = CF.BASES.supercarro.malha }
CF.BASES.supercarro.malha = 123
local tro = Cat.get("trovao")
local vt = CF.variante(tro)
check(CB.malhaDe(tro) == 123, "trovão resolve para a malha da base")
local m = CB.build(tro, CFrame.new(0, 0, 0), { uid = "u1", donoId = 3 })
check(m:GetAttribute("Visual") == "malha" and m.PrimaryPart.Name == "Corpo" and m:GetAttribute("Uid") == "u1", "malha: Model, Corpo e atributos")
local car = m:FindFirstChild("Body_Carroceria")
check(car and car.Color == tro.cores.principal, "malha: pintura na cor principal")
check(m:FindFirstChild("Body_Vidro").Material == Enum.Material.Glass, "malha: vidro Glass")
check(m:FindFirstChild("Body_Farol").Material == Enum.Material.Neon, "malha: faróis Neon")
check(m:FindFirstChild("Body_Neon").Color == tro.cores.detalhe, "malha: neon na cor de detalhe")
check((m:FindFirstChild("Opt_Asa") ~= nil) == vt.asa, "malha: asa segue a variante")
check((m:FindFirstChild("Opt_Faixa") ~= nil) == vt.faixa, "malha: faixa segue a variante")
check((m:FindFirstChild("Wheel_FL_RimB") ~= nil) == (vt.aro == "B") and (m:FindFirstChild("Wheel_FL_Rim") ~= nil) == (vt.aro == "A"), "malha: aro A/B")
local cc = 0
for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") and d.CanCollide then cc = cc + 1 end end
check(cc == 1, "malha: só o Corpo colide")
local len = car.Size.Z
check(near(len, CF.BASES.supercarro.comprimento, 0.01), "malha: escalada ao comprimento da base (" .. len .. ")")
check(car.Position.Y > 0 and near(car.Position.Z, 0, 0.01), "malha: centro no chão")
local mini = CB.build(tro, CFrame.new(), { escala = 0.3, ancorado = false })
check(near(mini:FindFirstChild("Body_Carroceria").Size.Z, CF.BASES.supercarro.comprimento * 0.3, 0.01) and mini.PrimaryPart.Anchored == false, "malha: miniatura")
check(mini:FindFirstChild("Body_Carroceria"):FindFirstChildOfClass("WeldConstraint") ~= nil, "malha: miniatura soldada ao Corpo")
-- rodas giram em torno do eixo X sem sair do lugar
local fl = m:FindFirstChild("Wheel_FL_Tyre")
local p0 = fl.Position
CB.girarRodas(m, 0.5)
check(near((fl.Position - p0).Magnitude, 0, 1e-6) and math.abs(fl.CFrame.LookVector.Y) > 0.1, "rodas giram no lugar")
-- outra categoria sem id continua em código; malha que não carrega cai no código
check(CB.build(Cat.get("bolinha"), CFrame.new(), {}):GetAttribute("Visual") == "codigo", "popular sem id = código")
CF.BASES.popular.malha = 999
check(CB.build(Cat.get("bolinha"), CFrame.new(), {}):GetAttribute("Visual") == "codigo", "malha que não carrega cai no código")
CF.BASES.popular.malha, CF.BASES.supercarro.malha = salvo.p, salvo.s
CB.carregar = orig
check(cargas >= 3, "carregador chamado")
FIM()

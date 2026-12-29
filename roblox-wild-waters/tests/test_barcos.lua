-- WILD-BARCOS: os 6 barcos novos montados a partir de Shared/BarcosDados (gerado dos <barco>_info.json): malha no lugar
-- do info mesmo com o upload girado, só o Casco colide, bancos/motores/rastro do info, contagem de lugares pelos bancos,
-- física por barco (flutua no calado do modelo), vaga do tamanho do barco (sem bater no píer, com água embaixo),
-- saída no píer/convés, reserva de Parts, câmera. O jon14 não muda.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local B = Config.BARCO
local Loja = require(SHARED.Loja)
local Dados = require(SHARED.BarcosDados)
local Ids = require(SHARED.Ids)
local Terreno = require(SHARED.Terreno)
local Ctrl = require(SHARED.ControleBarco)
local Experiencia = require(SHARED.Experiencia)
local Doca = require(MODS.Doca)
local BarcoModelo = require(MODS.BarcoModelo)
local Barcos = require(MODS.Barcos)
local NIVEL = Config.AGUA.NIVEL

local NOVOS = { "canoa", "cabine", "lancha", "traineira", "vip_esportiva", "vip_exploracao" }
local LUGARES = { canoa = 3, cabine = 4, lancha = 5, traineira = 4, vip_esportiva = 4, vip_exploracao = 4 }

-- 1. dados gerados
local n = 0
for _ in pairs(Dados) do n = n + 1 end
check(n == 6, "BarcosDados: 6 barcos (" .. n .. ")")
for _, id in ipairs(NOVOS) do
	local it = Loja.item("barcos", id)
	local D = Loja.dadosBarco(it)
	check(D ~= nil and (Ids.modelos[it.modelo] or 0) ~= 0, id .. ": dados e id da malha")
	check(Loja.assentos(it) == LUGARES[id], id .. ": lugares pelos bancos do modelo (" .. Loja.assentos(it) .. ")")
end
check(Loja.dadosBarco(Loja.item("barcos", "jon14")) == nil and Loja.assentos(Loja.item("barcos", "jon14")) == 2, "jon14 sem dados (Config.BARCO)")
local Pj = Loja.paramsBarco("jon14")
check(Pj.CASCO == B.CASCO and Pj.CALADO == B.CALADO and Pj.CALADO_ALVO == B.CALADO and #Pj.PONTOS == #B.PONTOS and Pj.DADOS == nil
	and Pj.PONTOS[1] == B.PONTOS[1], "jon14: params iguais ao Config.BARCO")

-- 2. malha falsa como o upload entrega (Model > X_Node > MeshPart), GIRADA 180° e deslocada: o encaixe acha o giro
local GIRO = CFrame.new(40, 7, -3) * CFrame.Angles(0, math.pi, 0)
local function malhaFalsa(D)
	local pac = Instance.new("Model")
	pac.Name = "Pacote"
	local boat = Instance.new("Model")
	boat.Name = "Boat"
	boat.Parent = pac
	for nome, c in pairs(D.centros) do
		local no = Instance.new("Model")
		no.Name = nome .. "_Node"
		no.Parent = boat
		local mp = Instance.new("MeshPart")
		mp.Name = nome
		mp.Size = Vector3.new(1, 1, 1)
		mp.CanCollide = true
		mp.CFrame = GIRO * CFrame.new(c)
		mp.Parent = no
	end
	return pac
end
BarcoModelo.carregar = function(idAsset)
	for _, it in ipairs(Loja.lista("barcos")) do
		local D = Loja.dadosBarco(it)
		if D and Ids.modelos[it.modelo] == idAsset then return malhaFalsa(D) end
	end
	error("sem rede")
end
BarcoModelo._reiniciar()

local cf0 = CFrame.new(10, -0.5, 4)
for _, id in ipairs(NOVOS) do
	local it = Loja.item("barcos", id)
	local D, P = Loja.dadosBarco(it), Loja.paramsBarco(id)
	local m, origem = BarcoModelo.criar(cf0, id)
	check(origem == "malha" and m:GetAttribute("Barco") == id, id .. ": montado com a malha")
	local casco = m.PrimaryPart
	check(casco.Name == "Casco" and casco.Size == D.caixa and near((casco.Position - cf0.Position).Y, D.caixa.Y / 2, 1e-6),
		id .. ": Casco = caixa de colisão do info, fundo na origem")
	local erroPos, mesh, colide, semMassa = 0, 0, {}, true
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			if p.CanCollide then table.insert(colide, p.Name) end
			if p.ClassName == "MeshPart" then
				mesh = mesh + 1
				if not p.Massless then semMassa = false end
				local c = D.centros[p.Name]
				erroPos = math.max(erroPos, c and (p.Position - cf0 * c).Magnitude or 99)
				if math.abs(p.CFrame.LookVector.Z + 1) > 1e-6 then erroPos = 99 end
			end
		end
	end
	local nc = 0
	for _ in pairs(D.centros) do nc = nc + 1 end
	check(mesh == nc and erroPos < 1e-4, id .. ": malhas no centro do info, giro do upload desfeito (erro " .. erroPos .. ")")
	check(near(m:GetAttribute("EncaixeMalha"), 0, 1e-4), id .. ": resíduo do encaixe ~0")
	check(semMassa and #colide == 1 and colide[1] == "Casco", id .. ": malhas sem massa/colisão; só o Casco colide (" .. table.concat(colide, ",") .. ")")
	-- bancos
	local a = m:FindFirstChild("Assento")
	check(a and a.ClassName == "VehicleSeat" and (a.Position - cf0 * (D.motorista - Vector3.new(0, 0.1, 0))).Magnitude < 1e-6, id .. ": piloto no SeatDriver")
	local okP, nP = true, 0
	for i, pos in ipairs(D.passageiros) do
		local s = m:FindFirstChild(i == 1 and "Passageiro" or ("Passageiro" .. i))
		if s and s.ClassName == "Seat" then nP = nP + 1 end
		if not (s and (s.Position - cf0 * (pos - Vector3.new(0, 0.1, 0))).Magnitude < 1e-6) then okP = false end
	end
	check(okP and nP == Loja.assentos(it) - 1 and m:FindFirstChild("Passageiro" .. (nP + 1)) == nil, id .. ": " .. nP .. " passageiros nos SeatPassengerN")
	check(a and a:FindFirstChild("Embarcar", true).MaxActivationDistance >= Config.SPAWNER.DIST_PROMPT, id .. ": prompt Embarcar")
	-- motores
	local okM = true
	for k, mo in ipairs(D.motores) do
		local suf = k == 1 and "" or tostring(k)
		local eM, eH = m:FindFirstChild("EixoMotor" .. suf), m:FindFirstChild("EixoHelice" .. suf)
		if not (eM and eH and (eM.Position - cf0 * mo.pivo).Magnitude < 1e-6 and (eH.Position - cf0 * mo.hub).Magnitude < 1e-6) then okM = false end
		local mh = eH and eH:FindFirstChild("MotorHelice")
		if not (mh and mh.Part0 == (mo.heliceGiraComMotor and eM or casco)) then okM = false end
		for _, nome in ipairs(mo.malhas) do
			local p = m:FindFirstChild(nome)
			local w = nil
			for _, x in ipairs(m:GetDescendants()) do if x.ClassName == "WeldConstraint" and x.Part1 == p then w = x end end
			local esperado = nome:find("^Propeller") and eH or eM
			if not (w and w.Part0 == esperado) then okM = false end
		end
	end
	check(okM and m:FindFirstChild("EixoMotor" .. (#D.motores + 1)) == nil, id .. ": " .. #D.motores .. " motor(es): pivô do leme, hélice, malhas soldadas")
	-- rastro
	local popa, proa = casco:FindFirstChild("Popa"), casco:FindFirstChild("Proa")
	local k = D.boca / B.CASCO.X
	check(popa and proa and (casco.CFrame * popa.Position - cf0 * D.esteira).Magnitude < 1e-6 and (casco.CFrame * proa.Position - cf0 * D.proa).Magnitude < 1e-6
		and near(popa.Espuma.Size.args[1][2].args[2], 4.2 * k, 1e-6) and m:GetAttribute("Rastro") == k, id .. ": esteira/proa do info, rastro x" .. string.format("%.2f", k))
	-- convés: em pé dentro da caixa, acima dela
	local cv = m:GetAttribute("Conves")
	check(cv and math.abs(cv.X) < D.caixa.X / 2 and math.abs(cv.Z) < D.caixa.Z / 2 and near(cv.Y, D.caixa.Y / 2 + Config.EXPERIENCIA.SAIDA.ACIMA_CONVES),
		id .. ": ponto do convés na caixa")
	-- vitrine: só peças visuais
	local v = BarcoModelo.vitrine(id)
	check(v:GetAttribute("Origem") == "malha" and #v:GetChildren() == nc, id .. ": vitrine com a malha")
	m:Destroy()
end
check(Loja.paramsBarco("traineira").DADOS.motores[1].heliceGiraComMotor == false, "traineira: hélice fixa (leme = Motor_Metal)")

-- 3. jon14 com a malha de verdade simulada: o caminho antigo, intacto
BarcoModelo._reiniciar()
BarcoModelo.carregar = function() error("sem rede") end
local mj, oj = BarcoModelo.criar(cf0)
check(oj == "reserva" and mj.PrimaryPart.Size == B.CASCO and mj:GetAttribute("Conves") == nil and mj:GetAttribute("Rastro") == nil
	and (mj.Assento.Position - cf0 * (B.ASSENTO - Vector3.new(0, 0.1, 0))).Magnitude < 1e-6 and mj:FindFirstChild("Passageiro2") == nil,
	"jon14: casco, assento e 1 passageiro como antes")
check(mj.Assento:FindFirstChild("Embarcar", true).MaxActivationDistance == Config.SPAWNER.DIST_PROMPT, "jon14: prompt como antes")

-- 4. reserva de Parts de um barco novo: casco do info, bancos do info
local mr, orr = BarcoModelo.criar(cf0, "traineira")
local nP = 0
for _, s in ipairs(mr:GetChildren()) do if s.ClassName == "Seat" then nP = nP + 1 end end
check(orr == "reserva" and mr.PrimaryPart.Size == Dados.barco_traineira.caixa and nP == 3, "traineira sem malha: reserva de Parts com os bancos do info")
mr:Destroy()

-- 5. flutuação: integrador vertical com a força do jogo -> o fundo vai ao calado DO MODELO
local G, x = 196.2, 60
for _, id in ipairs(NOVOS) do
	local P = Loja.paramsBarco(id)
	local z = Terreno.centro(x)
	local nivel = Terreno.aguaEm(x, z) or NIVEL
	local m = BarcoModelo.criar(CFrame.new(x, nivel - P.CALADO_ALVO + 0.8, z), id)
	local casco = m.PrimaryPart
	local massa = P.CASCO.X * P.CASCO.Y * P.CASCO.Z * B.DENSIDADE
	rawget(casco, "_p").AssemblyMass = massa
	local vy, dt = 0, 1 / 240
	for _ = 1, 240 * 4 do
		rawget(casco, "_p").AssemblyLinearVelocity = Vector3.new(0, vy, 0)
		Ctrl.passo(m, dt, 0, 0, 0, G)
		vy = vy + (casco.Forca.Force.Y / massa - G) * dt
		m:PivotTo(m:GetPivot() + Vector3.new(0, vy * dt, 0))
	end
	-- a superfície tem ondas: compara com a média da água nos pontos do casco
	local base = casco.CFrame * CFrame.new(0, -P.CASCO.Y / 2, 0)
	local soma = 0
	for _, o in ipairs(P.PONTOS) do local w = base * o soma = soma + Terreno.superficie(w.X, w.Z, 0) end
	local agua = soma / #P.PONTOS
	local fundo = base.Position.Y
	check(math.abs(fundo - (agua - P.CALADO_ALVO)) < 0.08 and math.abs(vy) < 0.05,
		string.format("%s: flutua no calado do modelo (fundo %.2f, alvo %.2f)", id, fundo, agua - P.CALADO_ALVO))
	m:Destroy()
end

-- 6. vagas do tamanho do barco: píer livre, água embaixo, sem sobrepor; o jon14 na vaga de sempre
local areas = Doca.areas()
local escolha = {}
local ctx = { agora = function() return 0 end, vagas = Doca.vagas(), areasDoca = areas, adiar = function(f) f() end,
	barcoEscolhido = function(plr) return escolha[plr.UserId] end }
Barcos.iniciar(ctx)
local function pegada(b)
	local P = Loja.paramsBarco(b:GetAttribute("Barco"))
	local c = b.PrimaryPart
	local cf = c.CFrame * CFrame.new(0, -c.Size.Y / 2, 0)
	local a, z = cf * Vector3.new(-P.PEGADA.X, 0, P.PEGADA.Z0), cf * Vector3.new(P.PEGADA.X, 0, P.PEGADA.Z1)
	return math.min(a.X, z.X), math.max(a.X, z.X), math.min(a.Z, z.Z), math.max(a.Z, z.Z), cf, P
end
local function livre(b, outros)
	local x0, x1, z0, z1, cf, P = pegada(b)
	for _, ar in ipairs(areas) do
		if x0 < ar.x1 and ar.x0 < x1 and z0 < ar.z1 and ar.z0 < z1 then return false, "píer" end
	end
	for _, o in ipairs(outros) do
		local a0, a1, a2, a3 = pegada(o)
		if x0 < a1 and a0 < x1 and z0 < a3 and a2 < z1 then return false, "outro barco" end
	end
	for _, p in ipairs(P.PONTOS) do
		local w = cf * p
		if Terreno.coluna(w.X, w.Z) > w.Y then return false, "encalhado" end
	end
	return true
end
escolha[1] = "jon14"
local p1 = JOGADOR_FALSO(1)
local okJ, bj = Barcos.pedir(p1, 0)
check(okJ and (bj:GetPivot().Position - (ctx.vagas[1] * CFrame.new(0, B.CASCO.Y / 2, 0)).Position).Magnitude < 1e-6, "jon14 na vaga 1 de sempre")
Barcos.sair(p1)
for i, id in ipairs(NOVOS) do
	local plr = JOGADOR_FALSO(10 + i)
	escolha[plr.UserId] = id
	local ok, b = Barcos.pedir(plr, 0)
	local okL, mot = ok and livre(b, {})
	local P = Loja.paramsBarco(id)
	local fundo = ok and (b.PrimaryPart.Position.Y - P.CASCO.Y / 2) or 0
	check(ok and okL and near(fundo, NIVEL - P.CALADO_ALVO + 0.15, 1e-6), id .. ": vaga livre (píer, leito) no calado (" .. tostring(mot or b) .. ")")
	if ok then
		-- saída: perto do píer -> píer; longe -> em pé no convés, dentro da caixa, acima da água
		local ch = Instance.new("Model")
		local hrp = Instance.new("Part")
		hrp.Name = "HumanoidRootPart"
		hrp.Parent = ch
		ch.PrimaryPart = hrp
		local hum = Instance.new("Humanoid")
		hum.Parent = ch
		local _, onde = Barcos.desembarcar(hum, b)
		local _, dq = Experiencia.pontoNaDoca(areas, hrp.Position, 0)
		local l = b.PrimaryPart.CFrame:PointToObjectSpace(hrp.Position)
		check((onde == "doca" and dq < 0.05) or (onde == "convés" and math.abs(l.X) < P.CASCO.X / 2 and math.abs(l.Z) < P.CASCO.Z / 2),
			id .. ": desembarque na vaga -> " .. tostring(onde))
		b:PivotTo(CFrame.new(x, b:GetPivot().Position.Y, Terreno.centro(x)))
		local _, onde2 = Barcos.desembarcar(hum, b)
		l = b.PrimaryPart.CFrame:PointToObjectSpace(hrp.Position)
		check(onde2 == "convés" and math.abs(l.X) < P.CASCO.X / 2 and math.abs(l.Z) < P.CASCO.Z / 2 and near(l.Y, P.CASCO.Y / 2 + 3, 1e-6)
			and hrp.Position.Y > NIVEL + 2.5, id .. ": longe do píer -> em pé no convés")
	end
	Barcos.sair(plr)
end
-- duas traineiras e um jon14 ao mesmo tempo: vagas diferentes, sem sobrepor
local juntos = {}
for i, id in ipairs({ "traineira", "traineira", "jon14" }) do
	local plr = JOGADOR_FALSO(30 + i)
	escolha[plr.UserId] = id
	local ok, b = Barcos.pedir(plr, 0)
	local okL, mot = false, b
	if ok then okL, mot = livre(b, juntos) end
	check(okL, id .. " #" .. i .. ": vaga sem sobrepor os outros (" .. tostring(mot) .. (ok and string.format(" x %.1f", b.PrimaryPart.Position.X) or "") .. ")")
	if ok then table.insert(juntos, b) end
end

-- 7. câmera de perseguição afasta nos barcos maiores; jon14 igual
local cfc = CFrame.new(0, 1, 0)
local cj = Experiencia.cameraBarco(cfc, NIVEL)
check((cj.Position - Experiencia.cameraBarco(cfc, NIVEL, B.CASCO).Position).Magnitude < 1e-9, "câmera do jon14 igual com ou sem tamanho")
local ct = Experiencia.cameraBarco(cfc, NIVEL, Dados.barco_traineira.caixa)
check((ct.Position - cfc.Position).Magnitude > (cj.Position - cfc.Position).Magnitude * 1.5, "câmera mais longe na traineira")
FIM()

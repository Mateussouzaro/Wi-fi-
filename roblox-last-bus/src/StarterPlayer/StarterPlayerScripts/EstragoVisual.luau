-- EstragoVisual: a cidade se desmancha quando O Devorador passa (Story: LASTBUS-TORNADO). Em estágios, sempre na mesma ordem, para dar para
-- ler sem painel: 1 placas e árvores sacodem; 2 vidros quebram e o que é leve sai voando; 3 telhado, poste, árvore e carro; 4 sobra a ruína.
-- É só desenho: o que machuca é decidido no servidor.
local E = {}
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Regra = require(Shared:WaitForChild("TempestadeRegra"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local P = require(script.Parent:WaitForChild("Pecas"))
local T = require(script.Parent:WaitForChild("TornadoVisual"))
local S = require(script.Parent:WaitForChild("Estilo"))
local V3, rad, sin, cos = Vector3.new, math.rad, math.sin, math.cos
local TC = Config.TORNADO

E.VOANDO = { 6, 14, 26 } -- peças no ar ao mesmo tempo, por qualidade
E.BALANCA = { 0, 10, 20 } -- árvores que balançam perto da câmera
E.TAM = { 0, 1 }

-- o que cada peça faz: estágio em que voa ou cai
local JEITO = {
	arvore_a = "arvore", arvore_b = "arvore", ipe = "arvore", palmeira = "arvore",
	moita_a = "leve", moita_b = "leve", capim_alto = "leve", galhos = "leve", cone = "leve", lixeira = "leve", banca_fruta = "leve", carrinho = "leve", mesa_bar = "leve", cavalete = "leve", pallet_caixas = "leve",
	placa_rua = "leve", placa_ponto = "leve", placa_pare = "leve", placa_limite60 = "leve", tambor_a = "leve", tambor_b = "leve", orelhao = "leve",
	poste = "poste", poste_trafo = "poste", semaforo = "poste", totem_preco = "poste", ponto_onibus = "poste", banca = "poste",
	carro_hatch = "carro", carro_perua = "carro", carro_picape = "carro", carro_sedan = "carro",
	fiacao50 = "some",
	-- roça: a lavoura fica no toco, o eucaliptal perde as folhas e depois some, boi e fardo voam
	arvore_seca = "arvore", eucalipto_fila = "mata", eucaliptal50 = "mata", pasto_a = "mata", pasto_b = "mata",
	campo_cana = "mata", campo_milho = "mata", campo_girassol = "mata", campo_deitado = "mata",
	fardo_feno = "leve", fardo_pilha = "leve", espantalho = "leve", galinheiro = "leve", latoes = "leve", carroca = "leve", boi_a = "leve", boi_b = "leve", boi_c = "leve",
	sacaria_a = "leve", sacaria_b = "leve", rede_varanda = "leve", cadeira_balanco = "leve",
	banca_beira = "poste", outdoor3 = "poste", outdoor4 = "poste", porteira = "poste", catavento = "poste", poste_rural = "poste", torre_alta = "poste",
	trator = "carro", carreta_rural = "carro", caminhao = "carro",
	fio_rural40 = "some", fio_rural96 = "some", fio_rural100 = "some", fio_rural132 = "some", cabo_alta = "some",
}
for k = 0, 100 do JEITO["placa_km" .. k] = "leve" end
for _, n in ipairs({ "tornado", "curva", "vento", "animal", "boi", "poeira", "ponte", "trator" }) do JEITO["placa_perigo_" .. n] = "leve" end
local PLANTA = { "folhagem", "lavoura" } -- o que a ventania arranca de uma "mata", nesta ordem de estágio
local LARGURA = { casa_sitio30 = 30, venda30 = 30, capela50 = 50 } -- casa posta no mapa sem ser lote: a ruína que fica no lugar

local voando, balancos = {}, {}
local aplicadas = {} -- item -> quantos filhos já receberam o estágio
E._voando = voando

local function some(p)
	p:SetAttribute("Fora", true) -- para o Detalhe não trazer de volta quando a câmera chegar perto
	p.LocalTransparencyModifier = 1
	p.CastShadow = false
end
local function sumir(m, parte)
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("MeshPart") then
			if not parte or string.sub(p.Name, 1, #parte + 2) == parte .. "__" then some(p) end
		end
	end
end
local function semColisao(m, nome)
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and (not nome and not p:IsA("MeshPart") or p.Name == nome) then p.CanCollide, p.CanQuery = false, false end
	end
end

-- estilhaços: um emissor reaproveitado por tipo
local solto
local function estouro(pos, cor, n, tam)
	if N.qualidade() == 1 then n = math.ceil(n / 3) end
	if not solto then
		solto = Instance.new("Part")
		solto.Name = "Estilhacos"
		solto.Anchored, solto.CanCollide, solto.CanQuery, solto.CanTouch, solto.Transparency, solto.Size = true, false, false, false, 1, V3(6, 6, 6)
		local e = Instance.new("ParticleEmitter")
		e.Texture = S.imagem("p_folhas")
		pcall(function()
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
			e.FlipbookMode = Enum.ParticleFlipbookMode.Random
			e.FlipbookStartRandom = true
		end)
		e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(1, 2.4), NumberRange.new(14, 38), Vector2.new(180, 180)
		e.Rotation, e.RotSpeed, e.Drag = NumberRange.new(0, 360), NumberRange.new(-400, 400), 0.7
		e.Acceleration, e.Enabled = V3(0, -18, 0), false
		e.Parent = solto
		solto.Parent = workspace
	end
	solto.CFrame = CFrame.new(pos)
	local e = solto.ParticleEmitter
	e.Color, e.Size = ColorSequence.new(cor), NumberSequence.new(tam, tam * 0.6)
	e:Emit(n)
end

--- Põe um modelo (peça do mapa ou destroço clonado) a voar para dentro do funil. meu = é clone: destrói no fim
local function voar(m, meu, forca)
	local lim = E.VOANDO[N.qualidade()]
	if #voando >= lim then
		if meu then m:Destroy() else sumir(m) end
		return false
	end
	local cf = m:GetPivot()
	table.insert(voando, { m = m, meu = meu, de = cf, t = 0, dur = 3.2 + (forca or 1) * 1.6, gira = V3(2 + math.random() * 4, 1 + math.random() * 3, math.random() * 4), sobe = 60 + math.random() * 90, lado = math.random() < 0.5 and 1 or -1 })
	return true
end

local function soltarDestroco(chave, cf)
	local ef = RS:FindFirstChild("Efeitos")
	local molde = ef and ef:FindFirstChild(chave)
	if not molde then return end
	local m = molde:Clone()
	m:PivotTo(cf)
	m.Parent = workspace
	voar(m, true)
end

--- Troca o prédio pela ruína do mesmo lote.
local function ruina(i, largura)
	if i.ruina then return end
	local ef = RS:FindFirstChild("Efeitos")
	local molde = ef and ef:FindFirstChild("ruina" .. tostring(largura))
	if not molde then return end
	sumir(i.m)
	local m = molde:Clone()
	m.Name = "Ruina"
	m:PivotTo(i.base)
	m.Parent = i.m
	i.ruina, i.largura = m, largura -- o Detalhe também procura a ruína por este número
end

--- Aplica o estágio `e` numa peça. animar = false quando ela já devia estar assim (acabou de carregar).
local function aplicar(i, e, animar)
	local m = i.m
	local jeito = JEITO[i.chave]
	local centro = i.base.Position + V3(0, 8, 0)
	if jeito == "some" then
		if e >= 3 then sumir(m) end
		return
	end
	if jeito == "mata" then -- bloco inteiro de plantas: as folhas vão no 2, o resto no 3, a terra fica
		if e >= 2 and not i.foi then
			i.foi = true
			for _, p in ipairs(m:GetChildren()) do
				if p:IsA("MeshPart") and (string.find(p.Name, PLANTA[1], 1, true) or string.find(p.Name, PLANTA[2], 1, true)) then some(p) end
			end
			if animar then estouro(centro, Color3.fromRGB(122, 128, 66), 34, 1.1) end
		end
		if e >= 3 and not i.telha then
			i.telha = true
			semColisao(m)
			for _, p in ipairs(m:GetChildren()) do
				if p:IsA("MeshPart") and not string.find(p.Name, "__terra", 1, true) then some(p) end
			end
		end
		return
	end
	if jeito == "leve" or jeito == "arvore" or jeito == "carro" then
		local quando = jeito == "leve" and 2 or 3
		if e >= quando and not i.foi then
			i.foi = true
			semColisao(m)
			if animar then voar(m, false, jeito == "carro" and 1.6 or 1) else sumir(m) end
		end
		return
	end
	if jeito == "poste" then
		if e >= 3 and not i.foi and not m:GetAttribute("Caiu") then
			i.foi = true
			local a = i.azar * 6.28
			local eixo = V3(cos(a), 0, sin(a))
			if animar then table.insert(balancos, { i = i, eixo = eixo, t = 0, cai = rad(82) }) else m:PivotTo(i.base * CFrame.fromAxisAngle(i.base:VectorToObjectSpace(eixo), rad(82))) end
		end
		return
	end
	-- prédios e o resto que tem partes soltas
	if e >= 2 and not i.vidro then
		i.vidro = true
		local v = P.partes(m, "Vidro")
		for _, p in ipairs(v) do some(p) end
		if #v > 0 and animar then
			estouro(v[1].Position, Color3.fromRGB(200, 226, 230), 26, 0.7)
			N.avisar("som3d", "vidro", v[1].Position)
		end
	end
	if e >= 3 and not i.telha then
		i.telha = true
		local v = P.partes(m, "Telha")
		for _, p in ipairs(v) do some(p) end
		for _, p in ipairs(P.partes(m, "Placa")) do some(p) end
		semColisao(m, "Leve")
		if #v > 0 and animar then
			local p = v[1]
			for k = 1, 5 do soltarDestroco(k % 3 == 0 and "destroco_chapa" or k % 3 == 1 and "destroco_telha" or "destroco_tabua", CFrame.new(p.Position + V3((math.random() - 0.5) * p.Size.X * 0.8, 2, (math.random() - 0.5) * p.Size.Z * 0.8))) end
			estouro(p.Position, Color3.fromRGB(150, 98, 70), 30, 1.4)
			N.avisar("som3d", "telhado", p.Position)
		end
	end
	if e >= 4 and not i.fim then
		i.fim = true
		local l = i.largura or LARGURA[i.chave]
		if l then ruina(i, l) else sumir(m, "Cima") end
		if animar then
			estouro(centro, Color3.fromRGB(120, 108, 92), 36, 2)
			N.avisar("som3d", "desaba", centro)
		end
	end
end
E.aplicar = aplicar

--- Quatro vezes por segundo: decide o estágio de cada peça.
function E.passo()
	if not N.T.ativa then return end
	local ts = N.T.s
	for _, i in ipairs(P.lista) do
		local d = i.s - ts
		if d < TC.RAIO_ESTRAGO[1] + 60 then
			local e = Regra.estrago(ts, i.s, i.azar, TC)
			local filhos = #i.m:GetChildren()
			local novo = aplicadas[i] == nil
			if e ~= i.estagio or (e >= 2 and filhos ~= aplicadas[i]) then
				local pulou = e - i.estagio > 1 or novo and e > 1
				if filhos ~= aplicadas[i] and not novo then
					i.vidro, i.telha, i.fim = nil, nil, nil -- malhas que chegaram agora
					if JEITO[i.chave] == "mata" then i.foi = nil end
				end
				i.estagio = e
				local ok, err = pcall(aplicar, i, e, not pulou and d > -260)
				if not ok and not E.avisou then
					E.avisou = true
					warn("[EstragoVisual] " .. tostring(err))
				end
				aplicadas[i] = #i.m:GetChildren()
			end
		end
	end
	for i in pairs(aplicadas) do
		if not i.m.Parent then aplicadas[i] = nil end
	end
end

-- balanço das árvores e das placas ---------------------------------------------------------------------------------------------
local perto, proxPerto, t = {}, 0, 0
local function escolher()
	perto = {}
	local lim = E.BALANCA[N.qualidade()]
	if lim == 0 then return end
	local cam = workspace.CurrentCamera.CFrame.Position
	local l = {}
	for _, i in ipairs(P.lista) do
		if JEITO[i.chave] == "arvore" and not i.foi then
			local d = (i.base.Position - cam).Magnitude
			if d < 210 then table.insert(l, { d, i }) end
		end
	end
	table.sort(l, function(a, b) return a[1] < b[1] end)
	for k = 1, math.min(lim, #l) do perto[k] = l[k][2] end
end

--- Uma vez por quadro: árvores, postes caindo e tudo que está no ar.
function E.quadro(dt)
	t = t + dt
	local agora = os.clock()
	if agora >= proxPerto then
		proxPerto = agora + 1
		escolher()
	end
	E.alterna = not E.alterna
	if E.alterna then -- 30 vezes por segundo bastam
		for _, i in ipairs(perto) do
			if not i.foi and i.m.Parent then
				local dx, dz = N.T.x - i.base.X, N.T.z - i.base.Z
				local d = math.sqrt(dx * dx + dz * dz)
				local f = N.T.ativa and Regra.vento(d * 0.72, TC) or 0
				local a = rad(1.1) + rad(17) * f
				local eixo = d > 1 and V3(-dz / d, 0, dx / d) or V3(1, 0, 0) -- inclina na direção do funil
				local ang = -f * rad(16) + sin(t * (1.5 + 2.4 * f) + i.azar * 9) * a * 0.55
				i.m:PivotTo(i.base * CFrame.fromAxisAngle(i.base:VectorToObjectSpace(eixo), ang))
			end
		end
	end
	for k = #balancos, 1, -1 do
		local b = balancos[k]
		b.t = b.t + dt
		local f = math.min(1, b.t / 1.3)
		if b.i.m.Parent then b.i.m:PivotTo(b.i.base * CFrame.fromAxisAngle(b.i.base:VectorToObjectSpace(b.eixo), b.cai * f ^ 2.2)) end
		if f >= 1 then
			table.remove(balancos, k)
			N.avisar("som3d", "poste", b.i.base.Position)
		end
	end
	for k = #voando, 1, -1 do
		local v = voando[k]
		v.t = v.t + dt
		local f = v.t / v.dur
		if f >= 1 or not v.m.Parent then
			table.remove(voando, k)
			if v.m.Parent then
				if v.meu then v.m:Destroy() else sumir(v.m) end
			end
		else
			-- sobe girando em volta do funil e se aproxima dele
			local alvo = V3(N.T.x, 0, N.T.z)
			local p0 = v.de.Position
			local rel = p0 - alvo
			local ang = math.atan2(rel.Z, rel.X) + v.lado * 0 + f * f * 3.4
			local r = math.sqrt(rel.X * rel.X + rel.Z * rel.Z) * (1 - 0.72 * f)
			local c = T.espinha(v.sobe * f)
			local pos = V3(alvo.X + c.X * f + cos(ang) * r, p0.Y + v.sobe * f ^ 1.4, alvo.Z + c.Z * f + sin(ang) * r)
			v.m:PivotTo(CFrame.new(pos) * (v.de - v.de.Position) * CFrame.Angles(v.gira.X * v.t * f, v.gira.Y * v.t, v.gira.Z * v.t * f))
		end
	end
end

--- Partida nova: esquece tudo.
function E.zerar()
	for k = #voando, 1, -1 do
		if voando[k].meu then voando[k].m:Destroy() end
		voando[k] = nil
	end
	for k = #balancos, 1, -1 do balancos[k] = nil end
	aplicadas, perto = {}, {}
end

return E

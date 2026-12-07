-- Efeitos de drift e turbo, só no celular de quem vê (nada vai para o servidor): fumaça dos pneus e marcas no chão
-- quando um carro escorrega de lado, freia forte ou sai patinando; chamas no escape em giro alto (maiores e com
-- núcleo azul com turbo, mais ainda com biturbo); clarão e faíscas ao tirar o pé em alta. Vale para todos os
-- carros de Workspace.Cars perto da câmera, inclusive os dos outros jogadores.
--
-- As contas e todos os números ficam em Shared/EfeitosCarro.luau; aqui só se criam e mexem as Instances.
-- Celular: atualiza 15 a 30 vezes por segundo (não a cada quadro), só os carros mais perto, com tetos de
-- partículas e de marcas, e segue o nível de gráficos (atributo "Graficos" do LocalPlayer, Shared/Graficos).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local E = require(Shared:WaitForChild("EfeitosCarro"))
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local CarGeometry = require(Shared:WaitForChild("CarGeometry"))
local Imagens = require(Shared:WaitForChild("ImagensLivro"))

local player = Players.LocalPlayer
local carros = Workspace:WaitForChild("Cars")

-- as marcas de pneu ficam numa pasta só deste cliente
local pasta = Instance.new("Folder")
pasta.Name = "EfeitosCarro"
pasta.Parent = Workspace

local GIRA_X = CFrame.Angles(0, math.rad(90), 0) -- o X do ponto aponta para a frente do carro (igual às ponteiras)
local CIMA = Vector3.new(0, 1, 0)

local falhas: { [string]: boolean } = {}
local texturas = E.texturas(Imagens, falhas)
local orc = nil
local agora, acumulado, proxDesbote = 0, 0, 0
local estados: { [Model]: any } = {}
local ativos: { any } = {}
local marcas = E.anel(0)
local livres: { BasePart } = {}
local contagem = { atualizacoes = 0, estouros = 0, estalos = 0, marcas = 0 }
local rng = Random.new(7)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = { carros, pasta }
params.IgnoreWater = true

-- ===================================================================================== sequências

-- ipairs: o Roblox recusa uma sequência cujos tempos não estejam em ordem crescente
local function numeros(pontos: { any }): NumberSequence
	local k = {}
	for _, p in ipairs(pontos) do
		table.insert(k, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(k)
end

local function cores(lista: { Color3 }): ColorSequence
	local k = {}
	for i, c in ipairs(lista) do
		table.insert(k, ColorSequenceKeypoint.new((i - 1) / math.max(1, #lista - 1), c))
	end
	return ColorSequence.new(k)
end

-- ===================================================================================== emissores

local function emissor(pai: Instance, nome: string, textura: string?): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = nome
	e.Texture = textura or ""
	e.Enabled = false
	e.Rate = 0
	e.Parent = pai
	return e
end

local function fumaca(pai: Instance): ParticleEmitter
	local F = E.FUMACA
	local e = emissor(pai, "EfeitoFumaca", texturas.fumaca)
	e.Color = ColorSequence.new(F.COR_INICIO, F.COR_FIM)
	e.LightEmission = 0
	e.LightInfluence = F.LUZ
	e.Transparency = numeros(F.TRANSPARENCIA)
	local t = E.tamanhoFumaca(0.5)
	e.Size = numeros({ { 0, t[1] }, { 0.5, t[2] }, { 1, t[3] } })
	local vida = orc and orc.vida or { F.VIDA_MIN, F.VIDA_MAX }
	e.Lifetime = NumberRange.new(vida[1], vida[2])
	e.Speed = NumberRange.new(F.VEL_MIN, F.VEL_MAX)
	e.SpreadAngle = Vector2.new(F.ESPALHA, F.ESPALHA)
	e.EmissionDirection = Enum.NormalId.Back -- para trás do carro
	e.Acceleration = Vector3.new(0, F.SOBE, 0)
	e.Drag = F.ARRASTO
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-F.GIRO, F.GIRO)
	e.VelocityInheritance = 0 -- a nuvem fica para trás
	return e
end

-- uma curva {tempo, valor} com os valores multiplicados por escala
local function escalar(pontos: { any }, escala: number): { any }
	local out = {}
	for i, p in ipairs(pontos) do
		out[i] = { p[1], p[2] * escala }
	end
	return out
end

local function chama(pai: Instance, estilo, nucleo: boolean): ParticleEmitter
	local C = E.CHAMAS
	local N = C.NUCLEO
	local t = estilo.tamanho * (nucleo and N.TAMANHO or 1)
	local e = emissor(pai, nucleo and "EfeitoNucleo" or "EfeitoChama", texturas.chama)
	local transp = C.TRANSPARENCIA
	if nucleo then
		e.Color = cores({ N.COR_QUENTE, estilo.nucleo, estilo.nucleo })
		transp = table.clone(C.TRANSPARENCIA)
		transp[1] = { 0, N.TRANSPARENCIA }
	else
		e.Color = cores(estilo.cores)
	end
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Transparency = numeros(transp)
	e.Size = numeros(escalar(C.TAMANHO, t))
	e.Lifetime = NumberRange.new(C.VIDA[1], C.VIDA[2] * (nucleo and N.VIDA or 1))
	e.Speed = NumberRange.new(C.VEL[1] * estilo.tamanho, C.VEL[2] * estilo.tamanho)
	e.SpreadAngle = Vector2.new(C.ESPALHA, C.ESPALHA)
	e.EmissionDirection = Enum.NormalId.Left -- -X do ponto: para trás
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.LockedToPart = true -- a língua de fogo acompanha o carro
	e.ZOffset = nucleo and N.ZOFFSET or 0
	e.Rotation = NumberRange.new(-C.GIRO, C.GIRO)
	return e
end

local function clarao(pai: Instance, estilo): ParticleEmitter
	local K = E.CLARAO
	local e = emissor(pai, "EfeitoClarao", texturas.clarao)
	e.Color = cores(K.CORES)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Transparency = numeros(K.TRANSPARENCIA)
	e.Size = numeros(escalar(K.TAMANHO, estilo.tamanho))
	e.Lifetime = NumberRange.new(K.VIDA[1], K.VIDA[2])
	e.Speed = NumberRange.new(K.VEL[1], K.VEL[2])
	e.EmissionDirection = Enum.NormalId.Left
	e.LockedToPart = true
	e.Rotation = NumberRange.new(0, 360)
	e.ZOffset = K.ZOFFSET
	return e
end

local function faisca(pai: Instance): ParticleEmitter
	local K = E.FAISCA
	local e = emissor(pai, "EfeitoFaisca", texturas.faisca)
	e.Color = cores(K.CORES)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Transparency = numeros(K.TRANSPARENCIA)
	e.Size = numeros(K.TAMANHO)
	e.Lifetime = NumberRange.new(K.VIDA[1], K.VIDA[2])
	e.Speed = NumberRange.new(K.VEL[1], K.VEL[2])
	e.SpreadAngle = Vector2.new(K.ESPALHA, K.ESPALHA)
	e.EmissionDirection = Enum.NormalId.Left
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.Acceleration = Vector3.new(0, -K.GRAVIDADE, 0)
	e.Drag = K.ARRASTO
	e.VelocityInheritance = K.HERANCA
	return e
end

local function calor(pai: Instance): ParticleEmitter
	local Q = E.CALOR
	local e = emissor(pai, "EfeitoCalor", texturas.fumaca)
	e.Color = ColorSequence.new(Q.COR, Q.COR)
	e.LightEmission = 0
	e.LightInfluence = 1
	e.Transparency = numeros({ { 0, Q.TRANSPARENCIA }, { 1, 1 } })
	e.Size = numeros(Q.TAMANHO)
	e.Lifetime = NumberRange.new(Q.VIDA[1], Q.VIDA[2])
	e.Speed = NumberRange.new(Q.VEL[1], Q.VEL[2])
	e.EmissionDirection = Enum.NormalId.Left
	e.Acceleration = Vector3.new(0, Q.SOBE, 0)
	e.VelocityInheritance = Q.HERANCA
	return e
end

-- Liga/desliga e acerta a taxa só quando muda (menos trabalho por atualização).
local function taxa(e: ParticleEmitter?, valor: number)
	if not e then
		return
	end
	if valor < 0.5 then
		if e.Enabled then
			e.Enabled = false
		end
		if e.Rate ~= 0 then
			e.Rate = 0
		end
		return
	end
	if not e.Enabled then
		e.Enabled = true
	end
	if math.abs(e.Rate - valor) >= 0.5 then
		e.Rate = valor
	end
end

-- ===================================================================================== carros

local function criar(c, inst: Instance): Instance
	table.insert(c.criados, inst)
	return inst
end

local function ponto(c, nome: string, cf: CFrame): Attachment
	local a = Instance.new("Attachment")
	a.Name = nome
	a.CFrame = cf
	a.Parent = c.assento
	return criar(c, a) :: Attachment
end

-- Cria os pontos e os emissores de um carro (só quando ele chega perto da câmera pela primeira vez).
local function preparar(c): boolean
	local modelo, assento = c.modelo, c.modelo.PrimaryPart
	if not assento then
		return false
	end
	c.assento = assento
	local def = CarCatalog.byId[assento:GetAttribute("CarId")]
	local geo = def and def.model and CarGeometry[def.model]
	local pacote = geo ~= nil and assento.Name == "DriveSeat"
	-- referencial do modelo (centro entre as rodas) visto do assento
	local origem = pacote and geo.seat:Inverse() or CFrame.new(0, -0.3, 0)
	local top = assento:GetAttribute("TopSpeed")
	c.top = type(top) == "number" and top > 0 and top or (def and def.topSpeed) or 150
	c.turbo = E.turboDoCarro(def, assento:GetAttribute("TopSpeed"), assento:GetAttribute("Torque"), assento:GetAttribute("Turbo"))
	local dono = modelo:GetAttribute("OwnerUserId") or assento:GetAttribute("OwnerUserId")
	c.remoto = dono ~= (player and player.UserId)
	local _, estilo = E.chamas(0, 0, c.turbo)
	c.estilo = estilo

	-- fumaça: um ponto em cada roda de trás, perto de onde o pneu toca o chão
	c.rodas = {}
	for _, tag in { "RL", "RR" } do
		local roda = modelo:FindFirstChild("Wheel" .. tag)
		if roda and roda:IsA("BasePart") then
			local raio = roda.Size.Y / 2
			local rel = assento.CFrame:PointToObjectSpace(roda.Position)
			local a = ponto(c, "EfeitoRoda" .. tag, CFrame.new(rel - Vector3.new(0, raio - E.FUMACA.ACIMA_DO_CHAO, 0)))
			table.insert(c.rodas, { parte = roda, raio = raio, att = a, emissor = criar(c, fumaca(a)), ultimo = nil, degrau = -1 })
		end
	end

	-- escape: as bocas das ponteiras da Oficina (PecasCarro.escape: "Saida1".."Saida4") ou as medidas
	local bocas, estalos = {}, {}
	for _, d in modelo:GetDescendants() do
		if d:IsA("Attachment") and string.match(d.Name, "^Saida%d+$") then
			table.insert(bocas, d)
		elseif d:IsA("ParticleEmitter") and d.Name == "Estalo" then
			table.insert(estalos, d)
		end
	end
	table.sort(bocas, function(a, b)
		return a.Name < b.Name
	end)
	c.estalos = estalos
	c.temEscape = #bocas > 0
	if #bocas == 0 then
		local descida = modelo:GetAttribute("Descida")
		for i, p in E.saidas(def and def.model, geo, descida) do
			table.insert(bocas, ponto(c, "EfeitoSaida" .. i, origem * CFrame.new(p) * GIRA_X))
		end
	end
	c.saidas = {}
	local soma = Vector3.new(0, 0, 0)
	for _, a in bocas do
		local s = {
			att = a,
			chama = criar(c, chama(a, estilo, false)),
			nucleo = nil,
			clarao = criar(c, clarao(a, estilo)),
			faisca = criar(c, faisca(a)),
		}
		if estilo.nucleo then
			s.nucleo = criar(c, chama(a, estilo, true))
		end
		table.insert(c.saidas, s)
		local mundo = (a.Parent :: BasePart).CFrame * a.CFrame
		soma += assento.CFrame:PointToObjectSpace(mundo.Position)
	end
	if #bocas > 0 then
		local meio = ponto(c, "EfeitoLuz", CFrame.new(soma / #bocas) * GIRA_X)
		local luz = Instance.new("PointLight")
		luz.Name = "EfeitoLuz"
		luz.Color = estilo.luz
		luz.Range = E.LUZ.ALCANCE
		luz.Brightness = 0
		luz.Shadows = false
		luz.Enabled = false
		luz.Parent = meio
		c.luz = criar(c, luz)
		c.calor = criar(c, calor(meio))
	end
	c.antes, c.acel, c.vfAntes, c.proxEstouro, c.luzFlash, c.calorAte = 0, 0, nil, 0, 0, 0
	c.pronto = true
	return true
end

local function desligar(c)
	if not c.pronto then
		return
	end
	for _, r in c.rodas do
		taxa(r.emissor, 0)
		r.ultimo = nil
	end
	for _, s in c.saidas do
		taxa(s.chama, 0)
		taxa(s.nucleo, 0)
		taxa(s.faisca, 0)
	end
	taxa(c.calor, 0)
	if c.luz then
		c.luz.Enabled = false
	end
	c.ativo = false
end

local function limpar(c)
	desligar(c)
	for _, inst in c.criados do
		inst:Destroy()
	end
	c.criados = {}
	c.pronto = false
end

-- ===================================================================================== marcas no chão

local function pintarMarca(p: BasePart, tr: number)
	local d = p:FindFirstChild("Textura") :: Decal?
	if d then
		d.Transparency = tr
		if p.Transparency ~= 1 then
			p.Transparency = 1
		end
	else
		p.Transparency = tr
	end
end

-- Com a textura da marca (pneu com sulcos) a peça some e só o desenho aparece; sem ela, a peça escura.
local function vestirMarca(p: BasePart)
	local d = p:FindFirstChild("Textura") :: Decal?
	if texturas.marca then
		if not d then
			d = Instance.new("Decal")
			d.Name = "Textura"
			d.Face = Enum.NormalId.Top
			d.Color3 = Color3.new(1, 1, 1)
			d.Parent = p
		end
		d.Texture = texturas.marca
	elseif d then
		d:Destroy()
	end
end

local function novaMarca(): BasePart
	local p = table.remove(livres)
	if not p then
		p = Instance.new("Part")
		p.Name = "MarcaPneu"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = E.MARCA.COR
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end
	vestirMarca(p)
	return p
end

local function guardarMarca(p: BasePart)
	p.Parent = nil
	if orc and #livres < orc.marcas then
		table.insert(livres, p)
	else
		p:Destroy()
	end
end

local function riscar(c, r)
	local up = c.assento.CFrame.UpVector
	local hit = Workspace:Raycast(r.parte.Position, up * -(r.raio + E.MARCA.RAIO_EXTRA), params)
	if not hit then
		r.ultimo = nil
		return
	end
	local P = hit.Position
	local tipo, d = E.segmento(r.ultimo, P)
	if tipo == "espera" then
		return
	end
	if tipo == "marca" then
		local M = E.MARCA
		local n = hit.Normal or CIMA
		local parte: BasePart? = nil
		if marcas:cheio() then
			local velho = marcas:tirar()
			parte = velho and velho.parte
			if parte then
				vestirMarca(parte)
			end
		else
			parte = novaMarca()
		end
		if parte then
			local a, b = r.ultimo + n * M.ALTURA, P + n * M.ALTURA
			parte.Size = Vector3.new(M.LARGURA, M.ESPESSURA, d + M.SOBRA)
			parte.CFrame = CFrame.lookAt((a + b) / 2, b, n)
			pintarMarca(parte, M.TRANSP_INICIAL)
			parte.Parent = pasta
			marcas:por({ parte = parte, t0 = agora, tr = M.TRANSP_INICIAL })
			contagem.marcas += 1
		end
	end
	r.ultimo = P
end

-- No lugar (sem copiar o anel): do mais velho ao mais novo, e para na primeira que ainda está no tempo escuro
-- (MARCA.SEGURA): as mais novas que ela também estão.
local function desbotar()
	while marcas:tamanho() > 0 and agora - marcas:maisVelho().t0 >= E.MARCA.VIDA do
		guardarMarca(marcas:tirar().parte)
	end
	local segura = E.MARCA.VIDA * E.MARCA.SEGURA
	for k = 1, marcas:tamanho() do
		local rec = marcas:em(k)
		local idade = agora - rec.t0
		if idade <= segura then
			break
		end
		local tr = E.opacidadeMarca(idade)
		if math.abs(tr - rec.tr) > 0.02 then
			rec.tr = tr
			pintarMarca(rec.parte, tr)
		end
	end
end

-- ===================================================================================== a cada atualização

local function estourar(c)
	local nClarao, nFaiscas = E.estouroForca(c.turbo, c.temEscape, orc.escala)
	for _, s in c.saidas do
		s.clarao:Emit(nClarao)
		s.faisca:Emit(nFaiscas)
	end
	if c.luz and orc.luz then
		c.luzFlash = agora + 0.09
		c.luz.Brightness = E.ESTOURO.LUZ
		c.luz.Enabled = true
	end
	-- o estalo do escapamento da Oficina: o DriveController só solta o do carro de quem dirige
	if c.remoto and #c.estalos > 0 then
		for _, e in c.estalos do
			e:Emit(5)
		end
		contagem.estalos += 1
	end
	contagem.estouros += 1
end

-- A cada quadro (só leitura de propriedades): o estouro sai no mesmo quadro em que o pé sai do acelerador.
local function verificarEstouro(c)
	local assento = c.assento
	local vf = assento.AssemblyLinearVelocity:Dot(assento.CFrame.LookVector)
	local t = E.acelerador(assento.ThrottleFloat, c.acel, c.remoto)
	if E.estouro(c.antes, t, vf) and agora >= c.proxEstouro then
		c.proxEstouro = agora + E.ESTOURO.INTERVALO
		estourar(c)
	end
	c.antes = t
end

local function atualizarCarro(c, dt: number)
	local assento = c.assento
	local cf = assento.CFrame
	local v = assento.AssemblyLinearVelocity
	local frente = cf.LookVector
	local vf = v:Dot(frente)
	if c.vfAntes ~= nil and dt > 0 then
		c.acel += ((vf - c.vfAntes) / dt - c.acel) * E.ACELERACAO.SUAVE
	end
	c.vfAntes = vf
	local acel = E.acelerador(assento.ThrottleFloat, c.acel, c.remoto)

	-- pneus
	local d = E.deriva(v, frente)
	d = math.max(d, E.freioDeMao(assento:GetAttribute("Drift"), vf)) -- DRIFT segurado (DriveController, só no cliente do motorista)
	local l = E.largada(acel, vf)
	local f = E.freada(acel, vf)
	local i = E.fumaca(d, l, f)
	local marcar = E.marca(d, l, f)
	local degrau = math.floor(i * E.FUMACA.DEGRAUS + 0.5)
	for _, r in c.rodas do
		taxa(r.emissor, E.taxaFumaca(i, orc.escala))
		if degrau ~= r.degrau and degrau > 0 then
			r.degrau = degrau
			local t = E.tamanhoFumaca(degrau / E.FUMACA.DEGRAUS, orc.fumacaFim)
			r.emissor.Size = numeros({ { 0, t[1] }, { 0.5, t[2] }, { 1, t[3] } })
		end
		if marcar then
			riscar(c, r)
		else
			r.ultimo = nil
		end
	end

	-- escape
	local intensidade, estilo = E.chamas(acel, vf / c.top, c.turbo)
	local tremor = rng:NextNumber(E.CHAMAS.TREMOR_MIN, 1)
	local fogo = E.taxaChama(intensidade, estilo, orc.escala) * tremor
	for _, s in c.saidas do
		taxa(s.chama, fogo)
		taxa(s.nucleo, orc.nucleo and fogo * 0.8 or 0)
		taxa(s.faisca, estilo.faiscas * intensidade * orc.escala)
	end
	if intensidade > 0 then
		c.calorAte = agora + E.CALOR.DURA
	end
	taxa(c.calor, (orc.calor and agora < c.calorAte) and E.CALOR.TAXA * orc.escala or 0)
	if c.luz then
		local brilho = intensidade * E.LUZ.BRILHO * tremor
		if agora < c.luzFlash then
			brilho = math.max(brilho, E.ESTOURO.LUZ)
		end
		local acesa = orc.luz and brilho > 0.05
		if c.luz.Enabled ~= acesa then
			c.luz.Enabled = acesa
		end
		if acesa then
			c.luz.Brightness = brilho
		end
	end
	c.ativo = true
end

-- tabelas reaproveitadas a cada atualização (nada novo por atualização no celular)
local vistos: { [Model]: boolean } = {}
local perto: { any } = {}
local pool: { any } = {}
local escolhidos: { [any]: boolean } = {}
local novos: { any } = {}
local function porDistancia(a, b)
	return a.d < b.d
end

-- Carros novos entram, carros que sumiram (guardados, jogador saiu, streaming) são limpos.
local function varrer()
	table.clear(vistos)
	for _, m in carros:GetChildren() do
		if m:IsA("Model") then
			vistos[m] = true
			if not estados[m] then
				estados[m] = { modelo = m, pronto = false, ativo = false, criados = {}, rodas = {}, saidas = {}, estalos = {} }
			end
		end
	end
	for m, c in estados do
		if not vistos[m] or m.Parent ~= carros then
			limpar(c)
			estados[m] = nil
		end
	end
end

local function posicaoCamera(): Vector3?
	local cam = Workspace.CurrentCamera
	return cam and cam.CFrame.Position
end

local function atualizar(dt: number)
	contagem.atualizacoes += 1
	varrer()
	local camPos = posicaoCamera()
	table.clear(perto)
	if camPos then
		for m, c in estados do
			local assento = c.assento or m.PrimaryPart
			if assento then
				local dist = (assento.Position - camPos).Magnitude
				if E.noAlcance(dist, orc) then
					local n = #perto + 1
					local item = pool[n]
					if not item then
						item = {}
						pool[n] = item
					end
					item.c, item.d = c, dist
					perto[n] = item
				end
			end
		end
	end
	table.sort(perto, porDistancia)
	table.clear(novos)
	table.clear(escolhidos)
	for k = 1, math.min(#perto, orc.carros) do
		local c = perto[k].c
		if c.pronto or preparar(c) then
			table.insert(novos, c)
			escolhidos[c] = true
		end
	end
	for _, c in ativos do
		if not escolhidos[c] then
			desligar(c)
		end
	end
	for _, item in perto do
		item.c = nil -- o pool não segura carros que já foram embora
	end
	ativos, novos = novos, ativos
	for _, c in ativos do
		atualizarCarro(c, dt)
	end
end

-- ===================================================================================== qualidade e texturas

local function aplicarOrcamento(novo)
	orc = novo
	if not orc then
		for _, c in estados do
			desligar(c)
		end
		ativos = {}
		return
	end
	for _, rec in marcas:capacidade(orc.marcas) do
		guardarMarca(rec.parte)
	end
	while #livres > orc.marcas do
		table.remove(livres):Destroy()
	end
	-- vida e tamanho da fumaça do nível novo nos carros já preparados
	for _, c in estados do
		if c.pronto then
			for _, r in c.rodas do
				r.emissor.Lifetime = NumberRange.new(orc.vida[1], orc.vida[2])
				r.degrau = nil
			end
		end
	end
	for _, c in ativos do
		if not orc.nucleo then
			for _, s in c.saidas do
				taxa(s.nucleo, 0)
			end
		end
		if not orc.calor then
			taxa(c.calor, 0)
		end
	end
end

-- o nível de gráficos (Graficos.client põe no LocalPlayer); sem ele ainda, o padrão
local function lerNivel()
	aplicarOrcamento(E.orcamento(player:GetAttribute("Graficos")))
end
player:GetAttributeChangedSignal("Graficos"):Connect(lerNivel)
lerNivel()

-- Uma textura que não carrega (em moderação ou recusada) é trocada pela do Roblox em tudo o que já existe.
local function falharTexturas(lista: { [string]: boolean })
	for id in lista do
		falhas[id] = true
	end
	texturas = E.texturas(Imagens, falhas)
	for _, c in estados do
		if c.pronto then
			for _, r in c.rodas do
				r.emissor.Texture = texturas.fumaca
			end
			for _, s in c.saidas do
				s.chama.Texture = texturas.chama
				if s.nucleo then
					s.nucleo.Texture = texturas.chama
				end
				s.clarao.Texture = texturas.clarao
				s.faisca.Texture = texturas.faisca
			end
			if c.calor then
				c.calor.Texture = texturas.fumaca
			end
		end
	end
	for _, rec in marcas:cada() do
		vestirMarca(rec.parte)
		pintarMarca(rec.parte, rec.tr)
	end
	for _, p in livres do
		vestirMarca(p)
	end
end

task.spawn(function()
	local ids = {}
	for _, nome in { "fumaca", "chama", "faisca", "clarao", "marca" } do
		local id = Imagens["efeito_" .. nome]
		if id then
			table.insert(ids, id)
		end
	end
	if #ids == 0 then
		return
	end
	local ruins = {}
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(ids, function(id, status)
			if status ~= Enum.AssetFetchStatus.Success then
				ruins[id] = true
			end
		end)
	end)
	if next(ruins) then
		falharTexturas(ruins)
	end
end)

-- ===================================================================================== laço

local function passo(dt: number)
	agora += dt
	if agora >= proxDesbote then
		proxDesbote = agora + E.QUALIDADE.DESBOTAR
		desbotar()
	end
	if not orc then
		return
	end
	for _, c in ativos do
		verificarEstouro(c)
	end
	acumulado += dt
	if acumulado + 1e-9 >= 1 / orc.hz then
		local dtU = math.min(acumulado, 0.25)
		acumulado = 0
		atualizar(dtU)
	end
end

RunService.Heartbeat:Connect(passo)

-- Ganchos só para os testes (tests/test_efeitos.lua marca o script com o atributo "Teste").
if script:GetAttribute("Teste") == true then
	shared.EfeitosTeste = {
		passo = passo,
		estado = function()
			return { carros = estados, ativos = ativos, marcas = marcas, livres = livres, orc = orc, contagem = contagem, pasta = pasta, texturas = texturas }
		end,
		lerNivel = lerNivel,
		tabelas = function()
			return { vistos = vistos, perto = perto, pool = pool, escolhidos = escolhidos }
		end,
		falharTexturas = falharTexturas,
	}
end

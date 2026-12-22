-- Hotel: constrói no mundo uma planta de Shared/Planta (o hotel ou o lobby) (Story: FACELESS-SISTEMAS).
-- Cada módulo e objeto usa a malha enviada quando existe e a peça provisória do mesmo tamanho quando não existe (Modules/Modelos).
-- Visual sem colisão; quem segura o jogador e bloqueia visão são caixas e rampas invisíveis calculadas pela mesma planta.
local Hotel = {}
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Planta = require(Shared.Planta)
local Kit = require(Shared.Kit)
local Acab = require(Shared.Acabamentos)
local Marcas = require(Shared.Marcas)
local Config = require(Shared.Config)
local Modelos = require(script.Parent.Modelos)
local Provisorio = require(script.Parent.Provisorio)
local Decalques = require(script.Parent.Decalques)
local Luzes = require(script.Parent.Luzes)
local Portas = require(script.Parent.Portas)

local function pasta(nome, pai)
	local f = Instance.new("Folder")
	f.Name = nome
	f.Parent = pai
	return f
end

local function cfDe(x, y, z, graus) return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus or 0), 0) end
Hotel.cfDe = cfDe

local function parte(nome, tam, cf, pai, solida)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored, p.CanTouch = true, false
	p.CanCollide, p.CanQuery = solida, solida
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame = tam, cf
	p.Parent = pai
	return p
end

local function invisivel(p)
	p.Transparency, p.CastShadow = 1, false
	return p
end

--- letreiro: SurfaceGui na frente de uma folha fina
local function escrever(texto, cf, L, A, pai, nome, cor, fundo)
	local p = invisivel(parte(nome or "Texto", Vector3.new(L, A, 0.04), cf, pai, false))
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, fundo and 0 or 0.9
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	t.Text, t.TextScaled, t.Font, t.TextColor3 = texto, true, Enum.Font.Bodoni, cor or Color3.fromRGB(236, 206, 132)
	t.Parent = g
	g.Parent = p
	return p, t
end
Hotel.escrever = escrever

-- estrago determinístico do módulo i
local function estrago(chave, i)
	local e = Kit[chave].estrago
	if #e == 0 then return nil end
	local h = (i * 7919 + 13) % 1000 / 1000
	if e[2] and h < Config.ESTRAGO.C then return e[2] end
	if h < Config.ESTRAGO.B then return e[1] end
	return nil
end

local function tingirSala(a) -- papel de cada quarto
	if not a.tinta then return nil end
	return { papel_quarto = Color3.fromRGB(a.tinta[1], a.tinta[2], a.tinta[3]) }
end

local function colocarBlocos(linhas, cf, pai, nome, tingir)
	local l = Provisorio.resolver(linhas)
	if tingir then for _, p in ipairs(l) do if tingir[p.material] then p.cor = tingir[p.material] end end end
	local m = Modelos.blocos(l, cf, nome)
	m.Parent = pai
	return m
end

------------------------------------------------------------------------------------------------------------ paredes
local function paredes(P, H)
	local i, n = 1, #P.paredes
	while i <= n do
		local w = P.paredes[i]
		local a = P.porId[w.amb]
		local dir = H.salas[w.amb]
		local base = w.friso and ("friso_" .. (w.acab == "saguao" and "saguao" or "concreto")) or ("parede_" .. w.acab)
		local chave = base .. "_" .. w.tipo
		local tingir = tingirSala(a)
		if Modelos.molde(chave) then
			Modelos.criar(chave, cfDe(w.x, w.y, w.z, w.rot), dir, { e = estrago(chave, i), tingir = tingir })
			H.contagem.modulos = H.contagem.modulos + 1
			i = i + 1
		elseif w.tipo == "10" or w.tipo == "5" then
			-- provisória: junta o trecho reto inteiro numa parede só (menos peças, sem emenda)
			local j, L, c = i, w.larg, w.c - w.larg / 2
			while j < n do
				local q = P.paredes[j + 1]
				if q.amb ~= w.amb or q.lado ~= w.lado or q.y ~= w.y or q.friso ~= w.friso or not (q.tipo == "10" or q.tipo == "5") or math.abs(q.c - q.larg / 2 - (c + L)) > 0.01 then break end
				L, j = L + q.larg, j + 1
			end
			local x, z = w.x, w.z
			if w.lado == "N" or w.lado == "S" then x = c + L / 2 else z = c + L / 2 end
			colocarBlocos(w.friso and Provisorio.friso(w.acab, L) or Provisorio.parede(w.acab, "10", L, w.alt), cfDe(x, w.y, z, w.rot), dir, "Parede", tingir)
			H.contagem.trechos = H.contagem.trechos + 1
			i = j + 1
		else
			colocarBlocos(Provisorio.parede(w.acab, w.tipo, w.larg, w.alt), cfDe(w.x, w.y, w.z, w.rot), dir, "Parede_" .. w.tipo, tingir)
			H.contagem.trechos = H.contagem.trechos + 1
			i = i + 1
		end
	end
end

------------------------------------------------------------------------------------------------------------ pisos e tetos
local function laje(r, y, esp, mat, dir, nome, sombra)
	local p = parte(nome, Vector3.new(r.x1 - r.x0, esp, r.z1 - r.z0), CFrame.new((r.x0 + r.x1) / 2, y - esp / 2, (r.z0 + r.z1) / 2), dir, true)
	Acab.vestir(p, mat)
	p.CastShadow = sombra ~= false
	return p
end

local function pisos(P, H)
	for _, r in ipairs(P.pisos) do
		local daPlataforma = false
		for _, pl in ipairs(P.plataformas) do if pl.amb == r.amb and pl.x0 == r.x0 and pl.z0 == r.z0 and pl.y == r.y then daPlataforma = true end end
		if not daPlataforma then laje(r, r.y, 1, r.mat, H.salas[r.amb], "Piso") end
	end
	for _, r in ipairs(P.plataformas) do
		local dir = H.salas[r.amb]
		if r.mat then
			laje(r, r.y, 0.3, r.mat, dir, "Piso")
			laje(r, r.y - 0.3, r.esp - 0.3, r.lado or "mogno", dir, "Plataforma")
		else
			laje(r, r.y - 0.05, r.esp - 0.05, r.lado or "mogno", dir, "Plataforma")
		end
	end
	for _, r in ipairs(P.tetos) do laje(r, r.y + 1, 1, r.mat, H.salas[r.amb], "Teto") end
	for _, l in ipairs(P.lances) do
		Modelos.criar(l.tipo == "nobre" and "escada_nobre" or "escada_concreto", cfDe(l.x, l.y, l.z, l.rot), H.salas[l.amb])
	end
	for i, r in ipairs(P.rampas) do
		local w = Instance.new("WedgePart")
		w.Name = r.lisa and "Rampa" or "RampaColisao"
		w.Anchored, w.CanTouch = true, false
		local dx, dz = r.x1 - r.x0, r.z1 - r.z0
		local comp, larg = dx, dz
		if r.sobe == "N" or r.sobe == "S" then comp, larg = dz, dx end
		w.Size = Vector3.new(larg, r.y1 - r.y0, comp)
		w.CFrame = cfDe((r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2, (r.z0 + r.z1) / 2, Planta.ROT[Planta.DENTRO[r.sobe]]) -- a cunha sobe para +Z dela
		if r.lisa then
			Acab.vestir(w, "cimento")
			w.Parent = H.salas[r.amb]
		else
			invisivel(w)
			w.Parent = H.colisoes
		end
	end
end

local function colisoes(P, H)
	for _, c in ipairs(P.caixas) do
		if c.tipo ~= "piso" and c.tipo ~= "teto" and c.tipo ~= "plataforma" then
			local p = invisivel(parte(c.tipo == "movel" and "Movel" or "Parede", Vector3.new(c.sx, c.sy, c.sz), cfDe(c.x, c.y, c.z, c.rot), H.colisoes, true))
			if c.tipo == "guarda" then p.CanQuery = false end -- guarda-corpo segura o corpo, mas não tapa a visão
		end
	end
end

------------------------------------------------------------------------------------------------------------ vãos
local function vaos(P, H)
	for _, v in ipairs(P.vaos) do
		local x, z = v.c, v.pos
		if v.eixo == "x" then x, z = v.pos, v.c end
		local a, b = Planta.salasDoVao(v)
		local dir = H.salas[a.id]
		local cf = cfDe(x, v.y, z, Planta.ROT[v.frente or (v.eixo == "z" and "N" or "L")])
		if v.porta == "porta_principal" then
			H.principal = Modelos.criar(v.porta, cf, dir, { nome = "PortaPrincipal" })
			invisivel(parte("PortaPrincipalColisao", Vector3.new(8, 10.5, 0.8), cf * CFrame.new(0, 5.25, 0), H.colisoes, true))
		elseif v.porta then
			local m = Modelos.criar(v.porta, cf, H.portas, { nome = "Porta_" .. v.id })
			if v.semFolha then -- banheiro: só o batente; a folha foi arrancada
				for _, p in ipairs(Modelos.grupo(m, "Folha")) do p:Destroy() end
			else
				local nome = v.numero and ("Quarto " .. v.numero) or v.placa or "Porta"
				local e = Portas.registrar({ id = v.id, cf = cf, modelo = m, tranca = v.tranca, nome = nome, fixa = v.fixa or v.tranca == "fechada" }, H.portas)
				e.salas = { a.id, b and b.id or nil }
				m:SetAttribute("Folha", 0)
				m:SetAttribute("Estado", v.tranca and 0 or 1)
				Luzes.registrar(m, v.porta, a.id, a.luz)
			end
			if v.numero then
				local t = escrever(tostring(v.numero), cf * CFrame.new(0, 6.2, -0.27), 1.5, 0.8, m, "Folha__texto", Color3.fromRGB(60, 34, 20))
				t.CastShadow = false
			elseif v.placa then
				local pl = Modelos.criar("placa_latao", cf * CFrame.new(0, 9.7, -0.76), dir, { esc = 0.55 })
				escrever(v.placa, pl:GetPivot() * CFrame.new(0, 0, -0.14), 3, 0.5, pl)
			end
		elseif v.tipo == "janela" then
			for _, s in ipairs({ a, b }) do
				local m = Modelos.criar("janela", cfDe(x, v.y + 2.5, z, Planta.ROT[v.eixo == "z" and ((s.z0 + s.z1) / 2 > z and "S" or "N") or ((s.x0 + s.x1) / 2 > x and "L" or "O")]), H.salas[s.id])
				Luzes.registrar(m, "janela", s.id, "sempre")
			end
		elseif v.moldura then
			H.molduras[v.id] = Modelos.criar("elevador_moldura", cfDe(x, v.y, z, Planta.ROT[v.moldura]), dir, { nome = "Moldura_" .. v.id })
		elseif v.portao then
			local m = Modelos.criar("portao_garagem", cf, dir, { nome = "Portao" })
			m:SetAttribute("Folha", 0)
			local verga = parte("Verga", Vector3.new(1, 1, 20), CFrame.new(x, v.y + 11.5, z), dir, true)
			Acab.vestir(verga, "concreto")
			H.portao = { modelo = m, colisao = invisivel(parte("PortaoColisao", Vector3.new(1, 11, 20), CFrame.new(x, v.y + 5.5, z), H.colisoes, true)) }
		end
	end
end

------------------------------------------------------------------------------------------------------------ objetos
local function objetos(P, H)
	local temMarca = next(require(Shared.Materiais).decalques) ~= nil
	for i, o in ipairs(P.itens) do
		local a = P.porId[o.amb]
		-- poça e papéis: o decalque da biblioteca substitui a peça; sem biblioteca fica a peça
		if not (temMarca and (o.chave == "poca" or o.chave == "jornais")) then
			local m = Modelos.criar(o.chave, cfDe(o.x, o.y, o.z, o.rot), H.salas[o.amb], { e = o.e, esc = o.esc, nome = o.id })
			if m then
				local d = require(Shared.LuzDados)[o.chave]
				H.contagem.luzes = H.contagem.luzes + Luzes.registrar(m, o.chave, o.amb, a.luz, o.e ~= nil)
				if o.chave == "placa_latao" and o.texto then escrever(o.texto, m:GetPivot() * CFrame.new(0, 0, -0.18 * o.esc), 5.4 * o.esc, 0.9 * o.esc, m) end
				if d and d.texto then escrever(d.texto, m:GetPivot() * CFrame.new(0, 0, -0.29 * o.esc), 2.7 * o.esc, 0.95 * o.esc, m, "Texto", Color3.fromRGB(12, 46, 26), true) end
				if o.id then H.itens[o.id] = { modelo = m, dado = o } end
				if o.esconde then table.insert(H.esconde, { modelo = m, dado = o }) end
			else
				table.insert(H.semPeca, o.chave)
			end
		end
	end
end

-- rua atrás do portão: asfalto, muro, poste e árvores secas; só o bastante para a última corrida ter para onde ir
local function exterior(H)
	local dir = H.salas.rampa
	local rua = parte("Rua", Vector3.new(60, 1, 90), CFrame.new(180, -0.5, 20), dir, true)
	Acab.vestir(rua, "cimento", Color3.fromRGB(44, 46, 50))
	for _, z in ipairs({ -12, 52 }) do Acab.vestir(parte("Muro", Vector3.new(58, 7, 1), CFrame.new(180, 3.5, z), dir, true), "tijolo") end
	invisivel(parte("LimiteRua", Vector3.new(1, 30, 90), CFrame.new(168, 14, 20), H.colisoes, true))
	local poste = parte("Poste", Vector3.new(0.5, 15, 0.5), CFrame.new(163, 7.5, 5), dir, true)
	Acab.vestir(poste, "ferro")
	local lamp = parte("LuzPoste__luz", Vector3.new(1.6, 0.5, 0.9), CFrame.new(162, 15, 5.2), dir, false)
	lamp.Material, lamp.Color = Enum.Material.Neon, Color3.fromRGB(255, 200, 130)
	local l = Instance.new("SpotLight")
	l.Name, l.Face, l.Range, l.Angle, l.Brightness, l.Color, l.Shadows = "Luz", Enum.NormalId.Bottom, 46, 110, 2.4, Color3.fromRGB(255, 200, 130), true
	l.Parent = lamp
	for i, t in ipairs({ { 176, -4, 15 }, { 182, 41, 19 }, { 171, 47, 13 }, { 190, 14, 22 } }) do
		local g = i * 1.7
		Acab.vestir(parte("Tronco", Vector3.new(1.1, t[3], 1.1), CFrame.new(t[1], t[3] / 2, t[2]) * CFrame.Angles(0.05, g, 0.06), dir, true), "madeira_velha", Color3.fromRGB(46, 38, 34))
		for k = 1, 5 do
			local b = parte("Galho", Vector3.new(0.35, t[3] * 0.42, 0.35), CFrame.new(t[1], t[3] * (0.5 + k * 0.09), t[2]) * CFrame.Angles(0, g + k * 1.3, 0.9) * CFrame.new(0, t[3] * 0.2, 0), dir, false)
			Acab.vestir(b, "madeira_velha", Color3.fromRGB(46, 38, 34))
		end
	end
end

------------------------------------------------------------------------------------------------------------ montar
--- opts = { planta, nome, esperar (cede entre etapas), passo(nome, fn) (xpcall do Boot), semMarcas, exterior } -> alça H
function Hotel.construir(raiz, opts)
	opts = opts or {}
	local P = opts.planta or Planta.montar()
	local pastaH = pasta(opts.nome or "Hotel", raiz)
	local H = { planta = P, pasta = pastaH, salas = {}, itens = {}, molduras = {}, esconde = {}, semPeca = {}, contagem = { modulos = 0, trechos = 0, luzes = 0, marcas = 0 } }
	H.colisoes = pasta("Colisoes", pastaH)
	H.portas = pasta("Portas", pastaH)
	H.marcas = pasta("Marcas", pastaH)
	local salas = pasta("Salas", pastaH)
	for _, a in ipairs(P.ambientes) do H.salas[a.id] = pasta(a.id, salas) end
	Luzes.iniciar(pastaH)
	local passo = opts.passo or function(_, fn) fn() return true end
	local esperar = opts.esperar or function() end
	passo("hotel/pisos", function() pisos(P, H) end)
	passo("hotel/colisoes", function() colisoes(P, H) end)
	esperar()
	passo("hotel/paredes", function() paredes(P, H) end)
	esperar()
	passo("hotel/vaos", function() vaos(P, H) end)
	esperar()
	passo("hotel/objetos", function() objetos(P, H) end)
	if opts.exterior and H.salas.rampa then passo("hotel/exterior", function() exterior(H) end) end
	esperar()
	if not opts.semMarcas then passo("hotel/marcas", function() H.contagem.marcas = Decalques.aplicar(Marcas.planejar(P, Config.DECALQUES), H.marcas) end) end
	return H
end

return Hotel

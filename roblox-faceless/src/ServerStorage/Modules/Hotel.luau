-- Hotel: constrói no mundo uma planta de Shared/Planta (o hotel ou o lobby) (Story: FACELESS-SISTEMAS).
-- Cada módulo e objeto usa a malha enviada quando existe e a peça provisória do mesmo tamanho quando não existe (Modules/Modelos).
-- Visual sem colisão; quem segura o jogador e bloqueia visão são caixas e rampas invisíveis calculadas pela mesma planta.
local Hotel = {}
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = RS:WaitForChild("Shared")
local Planta = require(Shared.Planta)
local Dutos = require(Shared.Dutos)
local Kit = require(Shared.Kit)
local Acab = require(Shared.Acabamentos)
local Marcas = require(Shared.Marcas)
local Config = require(Shared.Config)
local Textos = require(Shared.Textos)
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
	if Textos.PLACAS[texto] then -- o cliente em inglês troca (Mundo)
		p:SetAttribute("Placa", texto)
		CollectionService:AddTag(p, "Placa")
	end
	return p, t
end
Hotel.escrever = escrever

-- estrago determinístico do módulo i; vizinhos = os estragos já postos ao lado (nunca dois iguais encostados)
local function estrago(chave, i, vizinhos)
	local e = Kit[chave].estrago
	if #e == 0 then return nil end
	local h = (i * 7919 + 13) % 1000 / 1000
	local r = nil
	if e[2] and h < Config.ESTRAGO.C then r = e[2] elseif h < Config.ESTRAGO.B then r = e[1] end
	for _, v in pairs(vizinhos or {}) do if v == r then return nil end end
	return r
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
--- fecha a parte de baixo de um módulo de porta usado como janela, na face do azulejo e do rodapé dele
local function peitoril(w, dir)
	local m, cf = Acab.PAREDES[w.acab], cfDe(w.x, w.y, w.z, w.rot)
	Acab.vestir(parte("Peitoril", Vector3.new(5, 2.5, 0.62), cf * CFrame.new(0, 1.25, -0.31), dir, false), m.baixo)
	Acab.vestir(parte("Peitoril", Vector3.new(5, 0.38, 0.66), cf * CFrame.new(0, 0.19, -0.33), dir, false), m.guarnicao == m.baixo and "concreto" or m.guarnicao)
end
local function paredes(P, H)
	local i, n = 1, #P.paredes
	local antes, linha = nil, nil
	while i <= n do
		local w = P.paredes[i]
		local a = P.porId[w.amb]
		local dir = H.salas[w.amb]
		local base = w.friso and ("friso_" .. (w.acab == "saguao" and "saguao" or "concreto")) or ("parede_" .. w.acab)
		local chave = base .. "_" .. w.tipo
		local tingir = tingirSala(a)
		if Modelos.molde(chave) or (w.vao and w.vao.secreta) then
			local esta = w.amb .. w.lado .. w.y
			if esta ~= linha then antes, linha = nil, esta end
			antes = estrago(chave, i, { antes })
			local m = Modelos.criar(chave, cfDe(w.x, w.y, w.z, w.rot), dir, { e = antes, tingir = tingir })
			if w.vao and w.vao.secreta and not H.tapam[w.vao.id] and #Modelos.grupo(m, w.vao.secreta.grupos[1]) > 0 then H.tapam[w.vao.id] = m end
			if w.vao and w.vao.passa and w.tipo == "porta" then peitoril(w, dir) end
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

local function quinas(P, H)
	for _, q in ipairs(P.quinas) do Modelos.criar("quina_" .. q.acab, cfDe(q.x, q.y, q.z, q.rot), H.salas[q.amb], { nome = "Quina", tingir = tingirSala(P.porId[q.amb]) }) end
end

------------------------------------------------------------------------------------------------------------ pisos e tetos
--- cobre um retângulo com módulos de 10 e 5: fn(x, z, lado, i, vizinhos) devolve o estrago posto
local function quadros(r, fn)
	local i, z, postos = 0, r.z0, {}
	local function por(x, zc, n)
		i = i + 1
		local viz = {}
		for _, q in ipairs(postos) do if q[3] and math.abs(q[1] - x) < 10.1 and math.abs(q[2] - zc) < 10.1 then table.insert(viz, q[3]) end end
		table.insert(postos, { x, zc, fn(x, zc, n, i, viz) })
	end
	while r.z1 - z > 0.01 do
		local dz = r.z1 - z >= 10 and 10 or 5
		local x = r.x0
		while r.x1 - x > 0.01 do
			local dx = r.x1 - x >= 10 and 10 or 5
			local n = math.min(dx, dz)
			for kz = 0, dz / n - 1 do
				for kx = 0, dx / n - 1 do
					por(x + (kx + 0.5) * n, z + (kz + 0.5) * n, n)
				end
			end
			x = x + dx
		end
		z = z + dz
	end
end
--- piso em módulos enviados (gasto nos quadros sorteados); a laje por baixo fica só de colisão. Sem malha: false
local function pisoMalha(r, dir, semente)
	local base = Acab.MODULO_PISO[r.mat]
	if not base or not Modelos.molde(base .. "_10") or not Modelos.molde(base .. "_5") then return false end
	quadros(r, function(x, z, n, i, viz)
		local chave = base .. "_" .. n
		local e = estrago(chave, i * 3 + semente, viz)
		Modelos.criar(chave, cfDe(x, r.y, z, e and (i % 2) * 180 or 0), dir, { e = e, nome = "PisoVisto", revest = Acab.REVESTIR_PISO[r.mat] })
		return e
	end)
	return true
end
--- forro: módulos enviados; a laje lisa sobe meio stud para dar fundo ao relevo
local function forro(r, dir, semente)
	local base = Acab.MODULO_TETO[r.mat]
	if not base or not Modelos.molde(base .. "_10") then return false end
	quadros(r, function(x, z, n, i, viz)
		local chave = base .. "_" .. n
		if Modelos.molde(chave) then
			local e = estrago(chave, i * 5 + semente, viz)
			if r.e and (math.floor(x / 10) + math.floor(z / 10)) % 2 == 0 and Modelos.molde(chave .. "_" .. r.e) then e = r.e end -- quarto alagado: teto caído em xadrez
			Modelos.criar(chave, cfDe(x, r.y, z, 0), dir, { e = e, nome = "Forro" })
			return e
		end
		local p = parte("Forro", Vector3.new(n, 0.5, n), CFrame.new(x, r.y + 0.25, z), dir, false) -- sem o módulo de 5: fecha o quadro liso
		Acab.vestir(p, r.mat)
		return nil
	end)
	return true
end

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
		local coberto = r.mat ~= nil and pisoMalha(r, H.salas[r.amb], r.x0 + r.z0 + r.y)
		if not daPlataforma then
			local p = laje(r, r.y, 1, r.mat, H.salas[r.amb], "Piso")
			if coberto then invisivel(p) end
		end
	end
	for _, r in ipairs(P.plataformas) do
		local dir = H.salas[r.amb]
		if r.mat then
			local coberto = Acab.MODULO_PISO[r.mat] and Modelos.molde(Acab.MODULO_PISO[r.mat] .. "_10")
			laje(r, r.y - (coberto and 0.03 or 0), 0.3 - (coberto and 0.03 or 0), r.mat, dir, "Piso") -- com o módulo por cima, desce um fio para não brigar com ele
			laje(r, r.y - 0.3, r.esp - 0.3, r.lado or "mogno", dir, "Plataforma")
		else
			laje(r, r.y - 0.05, r.esp - 0.05, r.lado or "mogno", dir, "Plataforma")
		end
	end
	for _, r in ipairs(P.tetos) do
		if forro(r, H.salas[r.amb], r.x0 - r.z0) then laje(r, r.y + 1, 0.5, r.mat, H.salas[r.amb], "Teto") else laje(r, r.y + 1, 1, r.mat, H.salas[r.amb], "Teto") end
	end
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

--- grupos de colisão da ventilação: o teto e a boca do duto seguram quem está em pé e deixam passar quem se agachou (Modules/Jogadores põe o
--- corpo agachado no grupo "Agachado")
local function grupos()
	local PS = game:GetService("PhysicsService")
	for _, g in ipairs({ "Duto", "Agachado" }) do if not PS:IsCollisionGroupRegistered(g) then PS:RegisterCollisionGroup(g) end end
	PS:CollisionGroupSetCollidable("Duto", "Agachado", false)
	PS:CollisionGroupSetCollidable("Agachado", "Agachado", false) -- dois no mesmo duto passam um pelo outro: ninguém tranca a saída de ninguém
end

local VAZADAS = { guarda = true, duto_boca = true }
local function colisoes(P, H)
	if P.dutos then grupos() end
	for _, c in ipairs(P.caixas) do
		if c.tipo ~= "piso" and c.tipo ~= "teto" and c.tipo ~= "plataforma" then
			local p = invisivel(parte(c.tipo == "movel" and "Movel" or "Parede", Vector3.new(c.sx, c.sy, c.sz), cfDe(c.x, c.y, c.z, c.rot), VAZADAS[c.tipo] and H.vazadas or H.colisoes, true))
			if c.tipo == "pano" then p.CanCollide, p.Name = false, "Pano" end -- lençol tapa a visão, mas não segura ninguém
			if c.tipo == "duto_teto" or c.tipo == "duto_boca" then p.CollisionGroup, p.Name = "Duto", "Duto" end
			if c.item then
				H.caixas[c.item] = H.caixas[c.item] or {}
				table.insert(H.caixas[c.item], p)
			end
			if c.abre then
				H.abrem[c.abre] = H.abrem[c.abre] or {}
				table.insert(H.abrem[c.abre], p)
			end
		end
	end
end

------------------------------------------------------------------------------------------------------------ vãos
-- armário de serviço atrás de uma boca de passagem, com a parede arrombada e o túnel por onde ele rasteja (a folha abre 100 graus para dentro)
local function boca(cf, dir) Modelos.criar("armario_boca", cf * CFrame.new(0, 0, 5.4), dir, { nome = "Boca" }) end

--- grade da ventilação: segura o corpo, mas vê-se pelos ferros. De fora ela emperra; de dentro sai com um empurrão. Aberta, fica aberta
local function gradeDeDuto(H, m, cf, v, salas)
	local e = Portas.registrar({ id = v.id, cf = cf, modelo = m, tranca = v.tranca, tipo = "duto", caixa = Vector3.new(4.9, 4.9, 0.7), grupos = { "Grade" }, objeto = "grade", segurar = { Config.DUTO.GRADE_FORA, Config.DUTO.GRADE_DENTRO }, fica = true }, H.vazadas)
	e.salas = salas
end
local function vaos(P, H)
	for _, v in ipairs(P.vaos) do
		local x, z = v.c, v.pos
		if v.eixo == "x" then x, z = v.pos, v.c end
		local a, b = Planta.salasDoVao(v)
		local dir = H.salas[a.id]
		local cf = cfDe(x, v.y, z, Planta.ROT[v.frente or (v.eixo == "z" and "N" or "L")])
		if v.porta == "porta_principal" then
			H.principal = Modelos.criar(v.porta, cf, dir, { nome = "PortaPrincipal" })
			H.principalColisao = invisivel(parte("PortaPrincipalColisao", Vector3.new(8, 10.5, 0.8), cf * CFrame.new(0, 5.25, 0), H.colisoes, true))
		elseif v.porta then
			local m = Modelos.criar(v.porta, cf, H.portas, { nome = "Porta_" .. v.id, e = v.e })
			if v.semFolha then -- banheiro: só o batente; a folha foi arrancada
				for _, p in ipairs(Modelos.grupo(m, "Folha")) do p:Destroy() end
			elseif v.tipo == "duto" then
				gradeDeDuto(H, m, cf, v, { a.id, v.id })
			else
				local e = Portas.registrar({ id = v.id, cf = cf, modelo = m, tranca = v.tranca, dentro = v.dentro, vaivem = v.vaivem, nome = v.placa, numero = v.numero, fixa = v.fixa or v.tranca == "fechada" }, H.portas)
				e.salas = { a.id, b and b.id or nil }
				m:SetAttribute("Folha", 0)
				m:SetAttribute("Estado", v.tranca and 0 or 1)
				Luzes.registrar(m, v.porta, a.id, a.luz)
				if v.boca then boca(cf, dir) end
			end
			if v.numero then
				local t = escrever(tostring(v.numero), cf * CFrame.new(0, 6.2, -0.27), 1.5, 0.8, m, "Folha__texto", Color3.fromRGB(60, 34, 20))
				t.CastShadow = false
			elseif v.placa then
				local pl = Modelos.criar("placa_latao", cf * CFrame.new(0, 9.5, -0.52), dir, { esc = 0.55 })
				escrever(v.placa, pl:GetPivot() * CFrame.new(0, 0, -0.14), 3, 0.5, pl)
			end
		elseif v.secreta then
			H.secretas[v.id] = { v = v, cf = cf, salas = { a.id, b.id } } -- a peça que tapa o vão é o módulo de parede ou um móvel: secretas() liga as duas
		elseif v.passa then
			Modelos.criar("passa_prato", cf * CFrame.new(0, 2.5, 0), dir, { nome = "PassaPrato" })
		elseif v.tipo == "janela" then
			for _, s in ipairs({ a, b }) do
				local m = Modelos.criar("janela", cfDe(x, v.y + 2.5, z, Planta.ROT[v.eixo == "z" and ((s.z0 + s.z1) / 2 > z and "S" or "N") or ((s.x0 + s.x1) / 2 > x and "L" or "O")]), H.salas[s.id])
				Luzes.registrar(m, "janela", s.id, "sempre")
			end
		elseif v.moldura then
			H.molduras[v.id] = Modelos.criar("elevador_moldura", cfDe(x, v.y, z, Planta.ROT[v.moldura]), dir, { nome = "Moldura_" .. v.id })
			-- grade fechada: segura o corpo e o caminho dele, mas deixa ver através
			local g = invisivel(parte("Grade_" .. v.id, Vector3.new(6.2, 10, 0.6), cfDe(x, v.y + 5, z, Planta.ROT[v.moldura]), H.vazadas, true))
			H.grades[v.id] = g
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
--- lâmpada de quadro: haste de latão com o tubo aceso por baixo, acima da pintura e inclinada para ela (nunca apaga)
local function luzDeQuadro(o, dir)
	local m = Instance.new("Model")
	m.Name = "LuzQuadro"
	local cf = cfDe(o.x, o.y + o.A / 2 + 0.35, o.z, o.rot) * CFrame.new(0, 0, -0.95)
	local L = o.L * 0.5
	Acab.vestir(parte("Haste", Vector3.new(L + 0.3, 0.26, 0.26), cf, m, false), "latao")
	for _, x in ipairs({ -L * 0.3, L * 0.3 }) do Acab.vestir(parte("Braco", Vector3.new(0.12, 0.12, 0.95), cf * CFrame.new(x, 0.04, 0.5), m, false), "latao") end
	parte("LuzTubo", Vector3.new(L, 0.1, 0.16), cf * CFrame.new(0, -0.16, 0) * CFrame.Angles(math.rad(62), math.pi, 0), m, false).Material = Enum.Material.Neon
	m.Parent = dir
	return Luzes.registrar(m, "luz_quadro", o.amb, "sempre")
end

local function objetos(P, H)
	local temMarca = next(require(Shared.Materiais).decalques) ~= nil
	for i, o in ipairs(P.itens) do
		local a = P.porId[o.amb]
		-- poça: o decalque molhado da biblioteca (reflete a lanterna) substitui a peça; sem biblioteca fica a peça
		if not (temMarca and o.chave == "poca") then
			local m = Modelos.criar(o.chave, cfDe(o.x, o.y, o.z, o.rot), H.salas[o.amb], { e = o.e, esc = o.esc, nome = o.id })
			if m then
				local d = require(Shared.LuzDados)[o.chave]
				H.contagem.luzes = H.contagem.luzes + Luzes.registrar(m, o.chave, o.amb, a.luz, o.e ~= nil)
				if o.chave == "placa_latao" and o.texto then escrever(o.texto, m:GetPivot() * CFrame.new(0, 0, -0.18 * o.esc), 5.4 * o.esc, 0.9 * o.esc, m) end
				if d and d.texto then escrever(d.texto, m:GetPivot() * CFrame.new(0, 0, -0.29 * o.esc), 2.7 * o.esc, 0.95 * o.esc, m, "Texto", Color3.fromRGB(12, 46, 26), true) end
				if o.luz then H.contagem.luzes = H.contagem.luzes + luzDeQuadro(o, H.salas[o.amb]) end
				if o.id then H.itens[o.id] = { modelo = m, dado = o } end
				if o.chave:sub(1, 6) == "carro_" then table.insert(H.carros, m) end
				if o.esconde then table.insert(H.esconde, { modelo = m, dado = o }) end
			else
				table.insert(H.semPeca, o.chave)
			end
		end
	end
end

--- passagens secretas: a peça que tapa o vão (painel da parede ou fundo do guarda-roupa) vira uma porta sem maçaneta à vista dos dois lados
local function secretas(P, H)
	for id, s in pairs(H.secretas) do
		local v = s.v
		local m = v.secreta.movel and H.itens[v.secreta.movel].modelo or H.tapam[id]
		m.Name, m.Parent = "Porta_" .. id, H.portas -- o cliente mostra a peça a quem vê qualquer um dos dois lados
		local vao = Planta.VAO[v.tipo]
		s.porta = Portas.registrar({ id = id, cf = s.cf, modelo = m, tranca = "secreta", tipo = "secreta", caixa = Vector3.new(vao[1] * 2, vao[3], 1), grupos = v.secreta.grupos, fica = true, semBotao = true, caixas = H.abrem[id] }, H.portas)
		s.porta.salas = s.salas
		m:SetAttribute("Folha", 0)
		m:SetAttribute("Salas", table.concat(s.salas, "|"))
	end
end

--- a ventilação: chapas de cada ramo e as grades do meio do caminho (as das bocas são vãos)
local function dutos(P, H)
	for _, p in ipairs(P.dutos.pecas) do
		local m = Modelos.criar(p.chave, cfDe(p.x, p.y, p.z, p.rot), H.salas[p.ramo], { nome = "Duto" })
		if m then H.contagem.luzes = H.contagem.luzes + Luzes.registrar(m, p.chave, p.ramo, P.porId[p.ramo].luz) else table.insert(H.semPeca, p.chave) end
	end
	for _, g in ipairs(P.dutos.dados.GRADES or {}) do
		local x, y, z = Dutos.ponto(P.dutos.porId[g.ramo], g.s)
		local cf = cfDe(x, y - P.dutos.dados.PISO, z, Planta.ROT[g.frente])
		local m = Modelos.criar("duto_grade", cf, H.portas, { nome = "Porta_" .. g.id })
		for _, p in ipairs(Modelos.grupo(m, "Fixo")) do p:Destroy() end -- só a folha: o duto em volta já existe
		gradeDeDuto(H, m, cf, g, { g.ramo, P.dutos.ramos[1].id })
	end
end

-- rua atrás do portão: a última coisa que se vê. Poste, árvores mortas, muro com grade e o letreiro do hotel (o W queimou) de frente para a rampa.
local RUA = {
	{ "poste_rua", 157, 7.5, -90 }, { "poste_rua", 187, 45, 180 }, { "letreiro_rua", 175, 21, 90 },
	{ "arvore_morta", 176, -3, 20 }, { "arvore_morta", 163, 39, 0, "b" }, { "arvore_morta", 189, 8, 200 }, { "arvore_morta", 187, 34, 80, "b" }, { "arvore_morta", 172, 48, 140 },
}
for z = -10, 50, 10 do table.insert(RUA, { "muro_rua_10", 194, z, 90 }) end
for x = 155, 185, 10 do
	table.insert(RUA, { "muro_rua_10", x, -14, 180 })
	table.insert(RUA, { "muro_rua_10", x, 54, 0 })
end

local function exterior(H)
	local dir = H.salas.rampa
	Acab.vestir(parte("Rua", Vector3.new(60, 1, 90), CFrame.new(180, -0.5, 20), dir, true), "cimento", Color3.fromRGB(44, 46, 50))
	for _, z in ipairs({ -12, 52 }) do invisivel(parte("LimiteRua", Vector3.new(58, 30, 1), CFrame.new(180, 14, z), H.colisoes, true)) end
	invisivel(parte("LimiteRua", Vector3.new(1, 30, 90), CFrame.new(168, 14, 20), H.colisoes, true))
	for _, r in ipairs(RUA) do
		local chave = r[1]
		local m = Modelos.criar(chave, CFrame.new(r[2], 0, r[3]) * CFrame.Angles(0, math.rad(r[4]), 0), dir, { e = r[5] })
		if m then
			H.contagem.luzes = H.contagem.luzes + Luzes.registrar(m, chave, "rampa", "sempre", chave == "letreiro_rua")
			if chave == "letreiro_rua" then
				escrever("HÁ VAGAS", m:GetPivot() * CFrame.new(0, 5.45, -0.37), 4.3, 1.1, m, "Vagas", Color3.fromRGB(110, 14, 12), true)
				for _, p in ipairs(m:GetChildren()) do
					if p:IsA("BasePart") and p.Name:sub(1, 8) == "LuzVagas" then
						local s = p:FindFirstChildOfClass("SurfaceAppearance")
						if s then s:Destroy() end
						p.Material, p.Color = Enum.Material.Neon, Color3.fromRGB(176, 138, 88)
						p:SetAttribute("Circuito", "sempre")
					end
				end
			end
		else
			table.insert(H.semPeca, chave)
		end
	end
end

------------------------------------------------------------------------------------------------------------ montar
--- opts = { planta, nome, esperar (cede entre etapas), passo(nome, fn) (xpcall do Boot), semMarcas, decalques (densidades), exterior } -> alça H
function Hotel.construir(raiz, opts)
	opts = opts or {}
	local P = opts.planta or Planta.montar()
	local pastaH = pasta(opts.nome or "Hotel", raiz)
	local H = { planta = P, pasta = pastaH, salas = {}, itens = {}, carros = {}, molduras = {}, grades = {}, secretas = {}, tapam = {}, abrem = {}, esconde = {}, caixas = {}, semPeca = {}, contagem = { modulos = 0, trechos = 0, luzes = 0, marcas = 0 } }
	H.colisoes = pasta("Colisoes", pastaH)
	-- guarda-corpos e grades: seguram o corpo, mas não tapam a vista. O motor ignora CanQuery = false em parte com CanCollide, então quem
	-- lança raio de visão tira esta pasta do filtro
	H.vazadas = pasta("Vazadas", H.colisoes)
	H.portas = pasta("Portas", pastaH)
	H.marcas = pasta("Marcas", pastaH)
	local salas = pasta("Salas", pastaH)
	for _, a in ipairs(P.ambientes) do H.salas[a.id] = pasta(a.id, salas) end
	for _, r in ipairs(P.dutos and P.dutos.ramos or {}) do H.salas[r.id] = pasta(r.id, salas) end
	Luzes.iniciar(pastaH)
	local passo = opts.passo or function(_, fn) fn() return true end
	local esperar = opts.esperar or function() end
	passo("hotel/pisos", function() pisos(P, H) end)
	passo("hotel/colisoes", function() colisoes(P, H) end)
	esperar()
	passo("hotel/paredes", function()
		paredes(P, H)
		quinas(P, H)
	end)
	esperar()
	passo("hotel/vaos", function() vaos(P, H) end)
	esperar()
	passo("hotel/objetos", function() objetos(P, H) end)
	passo("hotel/secretas", function() secretas(P, H) end)
	if P.dutos then passo("hotel/dutos", function() dutos(P, H) end) end
	passo("hotel/nascer", function()
		for i, n in ipairs(P.dados.NASCER or {}) do
			local x, y, z = Planta.ponto(n)
			local l = Instance.new("SpawnLocation")
			l.Name, l.Anchored, l.CanCollide, l.CanQuery, l.CanTouch, l.Transparency = "Nascer" .. i, true, false, false, false, 1
			l.Neutral, l.Duration, l.Size = true, 0, Vector3.new(2, 0.2, 2)
			l.CFrame = CFrame.new(x, y + 0.1, z) * CFrame.Angles(0, math.rad(n.r or 0), 0)
			l.Parent = pastaH
		end
	end)
	if opts.exterior and H.salas.rampa then passo("hotel/exterior", function() exterior(H) end) end
	esperar()
	if not opts.semMarcas then passo("hotel/marcas", function() H.contagem.marcas = Decalques.aplicar(Marcas.planejar(P, opts.decalques or Config.DECALQUES), H.marcas) end) end
	return H
end

return Hotel

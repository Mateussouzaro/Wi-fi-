-- Palco: o servidor inteiro no mundo de mentira, com relógio, agenda, raios contra as colisões da planta e caminho pela rede de salas.
-- dofile("tests/palco.lua") depois de comum.lua. PALCO.subir(opts) -> H (opts.rotas = true: rota e colisão de verdade); ANDAR(s [, a cada tique]); JOGADOR(id, pos); IR(plr, pos);
-- EVENTOS (todos os eventos enviados: { plr | "todos", ev }); ACHAR(tipo [, plr]); USAR(prompt, plr). Story: FACELESS-SISTEMAS
PALCO = { agenda = {} }
EVENTOS = {}
MOCK_TIME = 1000
function table.clone(t) local r = {} for k, v in pairs(t) do r[k] = v end return r end

local Planta = require(SHARED.Planta)

-- raio contra caixas (paredes, móveis, pisos), portas fechadas e rampas ------------------------------------------------------
local function ligarRaios(P)
	local Portas = require(MODS.Portas)
	local bins = {}
	local function k(x, z) return math.floor(x / 10) * 1000 + math.floor(z / 10) end
	for _, c in ipairs(P.caixas) do
		local a = math.rad(c.rot or 0)
		local ex, ez = math.abs(math.cos(a)) * c.sx / 2 + math.abs(math.sin(a)) * c.sz / 2, math.abs(math.sin(a)) * c.sx / 2 + math.abs(math.cos(a)) * c.sz / 2
		for bx = math.floor((c.x - ex) / 10), math.floor((c.x + ex) / 10) do
			for bz = math.floor((c.z - ez) / 10), math.floor((c.z + ez) / 10) do
				local q = bx * 1000 + bz
				bins[q] = bins[q] or {}
				table.insert(bins[q], c)
			end
		end
	end
	local function fatia(o, d, meio, t0, t1)
		if math.abs(d) < 1e-9 then if math.abs(o) > meio then return nil end return t0, t1 end
		local a, b = (-meio - o) / d, (meio - o) / d
		if a > b then a, b = b, a end
		if a > t0 then t0 = a end
		if b < t1 then t1 = b end
		if t0 > t1 then return nil end
		return t0, t1
	end
	local function caixa(o, d, x, y, z, sx, sy, sz, rot)
		local ox, oz, dx, dz = o.X - x, o.Z - z, d.X, d.Z
		if rot and rot % 180 ~= 0 then
			ox, oz = Planta.girar(ox, oz, -rot)
			dx, dz = Planta.girar(dx, dz, -rot)
		end
		local t0, t1 = fatia(ox, dx, sx / 2, 0, 1)
		if t0 then t0, t1 = fatia(oz, dz, sz / 2, t0, t1) end
		if t0 then t0, t1 = fatia(o.Y - y, d.Y, sy / 2, t0, t1) end
		return t0
	end
	-- partes perto de um ponto: só portas, grades e portão (o resto do hotel o código já conhece pela planta)
	rawset(workspace, "GetPartBoundsInRadius", function(_, pos, raio)
		local t, h = {}, H and H.hotel
		local function por(p) if p and p.Parent and (p.Position - pos).Magnitude < raio + p.Size.Magnitude / 2 then table.insert(t, p) end end
		for _, e in ipairs(Portas.lista) do por(e.colisao) end
		if h then
			for _, g in pairs(h.grades or {}) do por(g) end
			por(h.principalColisao)
			por(h.portao and h.portao.colisao)
		end
		return t
	end)
	rawset(workspace, "Raycast", function(_, o, d, params)
		local melhor
		local fora, vazadas = {}, false -- portas que o filtro manda ignorar; guarda-corpos tapam o raio (como no motor) se a pasta deles não estiver no filtro
		if params and params.FilterType == Enum.RaycastFilterType.Exclude then
			for _, x in ipairs(params.FilterDescendantsInstances or {}) do
				fora[x] = true
				vazadas = vazadas or x.Name == "Vazadas"
			end
		end
		local function bate(t) if t and (not melhor or t < melhor) then melhor = t end end
		local comp = math.sqrt(d.X * d.X + d.Z * d.Z)
		local visto = {}
		for i = 0, math.ceil(comp / 5) do
			local f = comp > 0 and math.min(i * 5 / comp, 1) or 0
			local q = k(o.X + d.X * f, o.Z + d.Z * f)
			if not visto[q] then
				visto[q] = true
				for _, c in ipairs(bins[q] or {}) do if not (vazadas and (c.tipo == "guarda" or c.tipo == "duto_boca")) and not (c.abre and Portas.porId[c.abre] and not Portas.porId[c.abre].solida) then bate(caixa(o, d, c.x, c.y, c.z, c.sx, c.sy, c.sz, c.rot)) end end
			end
		end
		for _, e in ipairs(Portas.lista) do
			if e.solida and not fora[e.colisao] and not (vazadas and e.tipo == "duto") and math.abs(e.centro.Y - o.Y) < 14 then
				local deitada, t = math.abs(e.cf.LookVector.X) > 0.5, e.colisao.Size
				bate(caixa(o, d, e.centro.X, e.centro.Y + t.Y / 2, e.centro.Z, deitada and t.Z or t.X, t.Y, deitada and t.X or t.Z))
			end
		end
		for _, r in ipairs(P.rampas) do
			local n = math.max(math.ceil(d.Magnitude / 0.5), 1)
			if caixa(o, d, (r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2, (r.z0 + r.z1) / 2, r.x1 - r.x0, r.y1 - r.y0, r.z1 - r.z0) then
				for i = 0, n do
					local x, y, z = o.X + d.X * i / n, o.Y + d.Y * i / n, o.Z + d.Z * i / n
					if x > r.x0 and x < r.x1 and z > r.z0 and z < r.z1 and y > r.y0 - 0.1 and y < GRADE.alturaRampa(r, x, z) then bate(i / n) break end
				end
			end
		end
		return melhor and { Position = o + d * melhor, Distance = d.Magnitude * melhor } or nil
	end)
end

-- caminho pela rede de salas: centros dos vãos (com folga dos dois lados) e o destino -----------------------------------------
local function caminho(P, Portas)
	return function(a, b)
		-- medido no Roblox: rota de comprimento zero volta "sem caminho"; para dentro de um carro e para certos cantos (PALCO.semRota) também
		if (a - b).Magnitude < 0.1 or not Planta.livre(b.X, b.Y - 0.5, b.Z, 0.4, 2) or (PALCO.semRota and PALCO.semRota(b)) then return nil end
		local sa, sb = Planta.sala(a.X, a.Y + 1, a.Z), Planta.sala(b.X, b.Y + 1, b.Z)
		if not sa or not sb then return nil end
		Planta.alcance(sa.id, function() return true end) -- garante a rede montada
		local veio, fila, i = { [sa.id] = false }, { sa.id }, 1
		while fila[i] and veio[sb.id] == nil do
			for _, e in ipairs(P.grafo[fila[i]]) do
				local v = e[2]
				local p = Portas.porId[v.id]
				if veio[e[1]] == nil and not v.moldura and not v.portao and v.tipo ~= "duto" and (v.secreta and p and p.aberta or not v.secreta and (not v.porta or v.semFolha or (p and not p.trancada))) then
					veio[e[1]] = { de = fila[i], v = v }
					table.insert(fila, e[1])
				end
			end
			i = i + 1
		end
		if veio[sb.id] == nil then return nil end
		local pts, id = { b }, sb.id
		while veio[id] do
			local v, de = veio[id].v, veio[id].de
			local c = v.eixo == "x" and Vector3.new(v.pos, v.y, v.c) or Vector3.new(v.c, v.y, v.pos)
			local s = P.porId[de]
			local n = v.eixo == "x" and Vector3.new((s.x0 + s.x1) / 2 < v.pos and 1 or -1, 0, 0) or Vector3.new(0, 0, (s.z0 + s.z1) / 2 < v.pos and 1 or -1)
			table.insert(pts, 1, c + n * 2.4)
			table.insert(pts, 1, c - n * 2.4)
			id = de
		end
		return pts
	end
end

--- sobe o Boot sem laço próprio; opts passa para Boot.iniciar
function PALCO.subir(opts)
	opts = opts or {}
	dofile("tests/grade.lua")
	local P = Planta.montar(opts.dados)
	local Portas = require(MODS.Portas)
	ligarRaios(P)
	local rng = RNG(opts.semente or 11)
	if not game:GetService("ServerStorage"):FindFirstChild("Kit") then dofile("tests/kit_falso.lua") end
	dofile("tests/corpo_falso.lua")
	local o = { teste = true, semVida = true, sincrono = true, semMarcas = true, esperar = function() end, spawn = function(fn, ...) fn(...) end, rng = rng,
		agendar = function(s, fn) table.insert(PALCO.agenda, { t = MOCK_TIME + s, fn = fn }) end, caminho = caminho(P, Portas) }
	for k, v in pairs(opts) do o[k] = v end
	if opts.rotas then o.caminho = nil end -- a rota e o corpo sólido de verdade (Modules/Rotas); sem isto ele anda em linha reta de vão em vão e não encosta em nada
	Boot = require(MODS.Boot)
	H = Boot.iniciar(o)
	ctx = H.ctx
	local Ev = ctx.remotos.Evento
	rawset(Ev, "FireClient", function(_, plr, ev) table.insert(EVENTOS, { plr, ev, MOCK_TIME }) end)
	rawset(Ev, "FireAllClients", function(_, ev) table.insert(EVENTOS, { "todos", ev, MOCK_TIME }) end)
	rawset(ctx.remotos.Estado, "FireAllClients", function(_, r) ESTADO = r end)
	return H
end

--- passa s segundos em tiques de 0,1; cada(t) devolvendo true para antes
function ANDAR(s, cada)
	for _ = 1, math.floor(s * 10 + 0.5) do
		MOCK_TIME = MOCK_TIME + 0.1
		local l = PALCO.agenda
		PALCO.agenda = {}
		for _, a in ipairs(l) do if a.t <= MOCK_TIME then a.fn() else table.insert(PALCO.agenda, a) end end
		H.passo(0.1)
		if cada and cada(MOCK_TIME) then return true end
	end
	return false
end

--- personagem simples: raiz, cabeça e Humanoid
function CORPO(plr, pos)
	local ch = Instance.new("Model")
	ch.Name = plr.Name
	local r = Instance.new("Part")
	r.Name, r.Size, r.CFrame = "HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(pos)
	r.AssemblyLinearVelocity = Vector3.new()
	r.Parent = ch
	local c = Instance.new("Part")
	c.Name, c.Size, c.CFrame = "Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(pos + Vector3.new(0, 1.6, 0))
	c.Parent = ch
	local h = Instance.new("Humanoid")
	h.Parent = ch
	ch.PrimaryPart = r
	ch.Parent = workspace
	plr.Character = ch
	return ch
end
--- jogador que entra no servidor já com corpo
function JOGADOR(id, pos)
	local p = NOVO_JOGADOR(id, "Teste" .. id)
	CORPO(p, pos or Vector3.new(0, 3, 46))
	local dono = ctx.partida or ctx.lobby
	dono.personagem(p)
	return p
end
--- põe o jogador num lugar (o servidor é avisado, como quando o próprio jogo move alguém)
function IR(plr, pos)
	if ctx.Jogadores then ctx.Jogadores.liberar(plr, 0.5) end
	plr.Character:PivotTo(CFrame.new(pos))
end
--- perto de um botão do mundo, no chão da sala dele
function CHEGAR(plr, prompt, folga)
	local p = prompt.Parent.Position
	local s = Planta.sala(p.X, p.Y, p.Z)
	local c = Vector3.new((s.x0 + s.x1) / 2, p.Y, (s.z0 + s.z1) / 2) - p
	c = Vector3.new(c.X, 0, c.Z)
	local d = c.Magnitude > 0.1 and c.Unit * math.min(folga or 2.5, c.Magnitude) or Vector3.new()
	IR(plr, Vector3.new(p.X + d.X, math.floor(s.y + 0.5) + 3, p.Z + d.Z))
end
function USAR(prompt, plr) PROMPT(prompt, plr) end
--- móvel fechado que é preciso abrir para o fusível i aparecer (nil = está à vista)
function MOVEL_DO(i)
	local f = ctx.roteiro.cap.fusiveis[i]
	return not f.pos and ctx.roteiro.itens.fechado(require(SHARED.HotelDados).FUSIVEIS[f.quarto][f.ponto]) or nil
end
--- último evento de um tipo (para plr ou para todos)
function ACHAR(tipo, plr)
	for i = #EVENTOS, 1, -1 do
		local e = EVENTOS[i]
		if e[2].tipo == tipo and (not plr or e[1] == plr or e[1] == "todos") then return e[2], i end
	end
	return nil
end

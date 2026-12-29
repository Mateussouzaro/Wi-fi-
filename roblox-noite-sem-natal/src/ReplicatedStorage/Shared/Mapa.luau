-- NOITE SEM NATAL: planta da Região 1 "Vila do Natal" (Story: NOITE-FATIA). Dados + funções puras (sem Instances):
-- ruas, praça, casas, saguão, portão, prefeitura, igreja, postes, nós da patrulha, pontos das chaves/páginas/pilhas.
-- Chão da vila em y = 0. Frente das casas = -Z local; yaw gira a frente para a rua (-pi/2 = leste, pi/2 = oeste,
-- 0 = norte, pi = sul). Norte = -Z (igreja), sul = +Z (ônibus).
local Mapa = {}
local VilaDados = require(script.Parent.VilaDados)
local PI = math.pi

Mapa.RUAS = { -- { x0, z0, x1, z1, largura }
	{ 0, 236, 0, -246, 22 }, -- Rua Principal (ônibus -> igreja)
	{ -176, 0, 176, 0, 20 }, -- Rua da Praça
	{ -150, 110, 150, 110, 18 }, -- Rua de Baixo
}
Mapa.PRACA = { x = 0, z = 0, raio = 44 }
Mapa.ARVORE = { 0, 0 }
Mapa.CORETO = { 26, -24, PI * 0.25 }
Mapa.BONECO = { -24, -26, PI * 0.8 }
-- NOITE-MEDO: mais bonecos de neve nos quintais (viram a cabeça para quem não olha); x, z, yaw
Mapa.BONECOS = { { -22, 52, PI * 0.5 }, { 24, 146, -PI * 0.5 }, { -78, 124, PI }, { 76, 40, 0 } }

-- tinta = cor da madeira (multiplica a textura de base cinza do kit)
Mapa.CASAS = {
	{ id = "casa1", tipo = "casa_vila", x = -44, z = 74, yaw = -PI / 2, tinta = { 196, 120, 112 } },
	{ id = "casa2", tipo = "chale", x = 37, z = 70, yaw = PI / 2, tinta = { 150, 170, 196 } },
	{ id = "casa3", tipo = "loja", x = -40, z = 162, yaw = -PI / 2, tinta = { 210, 196, 160 } },
	{ id = "casa4", tipo = "casa_vila", x = 44, z = 166, yaw = PI / 2, tinta = { 140, 178, 150 } },
	{ id = "casa5", tipo = "chale", x = -104, z = 140, yaw = 0, tinta = { 200, 170, 140 } },
	{ id = "casa6", tipo = "casa_vila", x = 104, z = 80, yaw = PI, tinta = { 172, 160, 205 } },
	{ id = "casa7", tipo = "loja", x = -102, z = -38, yaw = PI, tinta = { 185, 140, 120 } },
	{ id = "casa8", tipo = "casa_vila", x = 102, z = -42, yaw = PI, tinta = { 220, 210, 190 } },
	{ id = "casa9", tipo = "chale", x = -104, z = 40, yaw = 0, tinta = { 160, 150, 140 } },
}

Mapa.SAGUAO = {
	spawn = { 0, 3, 226 },
	onibus = { 15, 214, 0.08 }, -- x, z, yaw (ônibus quebrado no acostamento)
	placa = { -17, 192, PI }, -- "Vila do Natal", de frente para quem chega
	barreira_z = 200, -- quem não está na rodada não passa daqui
	area = { -40, 40, 200, 246 }, -- x0, x1, z0, z1
}
Mapa.PORTAO = { x = 0, z = -122, largura = 22 }
Mapa.PREFEITURA = { tipo = "loja", x = -46, z = -170, yaw = -PI / 2, tinta = { 170, 170, 182 } }
Mapa.IGREJA = { x = 0, z = -214, frente = 25 } -- torre do relógio virada para o sul (+Z); fachada em z + frente
Mapa.FIM = { 0, -184, 14 } -- x, z, raio: chegar aqui (escadaria da igreja) encerra o capítulo

-- caminhonetes abandonadas: x, z, yaw
Mapa.CAMINHONETES = { { 14, 132, 0.12 }, { -14, -64, PI + 0.3 }, { 128, 12, PI / 2 + 0.15 }, { -150, 104, -PI / 2 + 0.2 } }
Mapa.BANCOS = {}
for i = 0, 5 do
	local a = (i + 0.5) * PI / 3
	table.insert(Mapa.BANCOS, { math.cos(a) * 33, math.sin(a) * 33, -a - PI / 2 })
end
Mapa.PRESENTES = { { 6, 14 }, { -8, 11 }, { 11, -6 }, { -12, -9 }, { 3, -15 }, { -40, 58 }, { 30, 125 }, { 92, -12 }, { -86, 16 }, { 8, 200 } }

local function cfDe(x, z, yaw, y) return CFrame.new(x, y or 0, z) * CFrame.Angles(0, yaw or 0, 0) end
Mapa.cfDe = cfDe

--- CFrame da casa i (origem no chão, centro da planta)
function Mapa.cfCasa(i)
	local c = Mapa.CASAS[i]
	return cfDe(c.x, c.z, c.yaw)
end
function Mapa.cfPrefeitura() return cfDe(Mapa.PREFEITURA.x, Mapa.PREFEITURA.z, Mapa.PREFEITURA.yaw) end

local function v3(t) return Vector3.new(t[1], t[2], t[3]) end
Mapa.v3 = v3

--- todas as construções do kit com porta: casas + prefeitura -> { id, tipo, cf, norte }
function Mapa.construcoes()
	local t = {}
	for i, c in ipairs(Mapa.CASAS) do table.insert(t, { id = c.id, tipo = c.tipo, cf = Mapa.cfCasa(i), tinta = c.tinta }) end
	local p = Mapa.PREFEITURA
	table.insert(t, { id = "prefeitura", tipo = p.tipo, cf = Mapa.cfPrefeitura(), tinta = p.tinta, norte = true })
	return t
end

--- postes ao longo das ruas (fora da praça) e em volta dela -> { x, z, yaw, aceso }
function Mapa.postes()
	local t = {}
	local n = 0
	local function add(x, z, yaw)
		n += 1
		-- 1 em cada 4 queimado (só pisca nos eventos)
		table.insert(t, { x, z, yaw, n % 4 ~= 2 })
	end
	for z = 182, -110, -38 do
		if math.abs(z) > 52 then add((z // 38) % 2 == 0 and 14 or -14, z, 0) end
	end
	for x = -138, 138, 46 do
		if math.abs(x) > 40 then add(x, 110 + ((x // 46) % 2 == 0 and 12 or -12), 0) end
	end
	for x = -168, 168, 42 do
		if math.abs(x) > 52 then add(x, (x // 42) % 2 == 0 and 13 or -13, 0) end
	end
	for i = 0, 5 do
		local a = i * PI / 3
		add(math.cos(a) * 40, math.sin(a) * 40, -a)
	end
	for _, p in ipairs({ { -60, -140 }, { -20, -160 }, { 20, -170 }, { 18, -196 }, { -18, -196 } }) do add(p[1], p[2], 0) end
	return t
end

--- pontos da patrulha nas ruas -> { pos = Vector3, norte = bool (só depois do portão) }
function Mapa.nosRua()
	local t = {}
	local function add(x, z, norte) table.insert(t, { pos = Vector3.new(x, 0, z), norte = norte == true }) end
	for _, p in ipairs({ { 0, 178 }, { 0, 140 }, { 0, 110 }, { 0, 58 }, { 52, 0 }, { -52, 0 }, { 0, -56 }, { 30, 30 }, { -30, -30 },
		{ -70, 110 }, { -138, 110 }, { 70, 110 }, { 138, 110 }, { -92, 0 }, { -160, 0 }, { 92, 0 }, { 160, 0 }, { 0, -100 } }) do
		add(p[1], p[2])
	end
	for _, p in ipairs({ { 0, -146 }, { -22, -168 }, { 22, -186 }, { 0, -196 } }) do add(p[1], p[2], true) end
	return t
end

--- portas (mundo) da construção b -> { nome, dobradica, centro, fora, dentro, abre (Vector3), largura }
function Mapa.portas(b)
	local info = VilaDados[b.tipo]
	local t = {}
	for _, p in ipairs(info.portas or {}) do
		local centro = b.cf * v3(p.centro_fechada_roblox)
		local fora = b.cf * v3(p.fora_roblox)
		local dentro = centro + (centro - fora) * Vector3.new(1, 0, 1) * 0.9
		table.insert(t, { nome = p.nome, dobradica = b.cf * v3(p.dobradica_roblox), centro = centro, fora = Vector3.new(fora.X, 0, fora.Z),
			dentro = Vector3.new(dentro.X, centro.Y - p.altura / 2, dentro.Z), largura = p.largura, abre = b.cf:VectorToWorldSpace(v3(p.abre_para_roblox)) })
	end
	return t
end

--- esconderijos (mundo) da construção b -> { id, tipo, centro, entrada, frente, tamanho }
function Mapa.esconderijos(b)
	local info = VilaDados[b.tipo]
	local t = {}
	for _, e in ipairs(info.esconderijos or {}) do
		table.insert(t, { id = b.id .. "/" .. e.nome, casa = b.id, tipo = e.tipo, centro = b.cf * v3(e.centro_roblox), entrada = b.cf * v3(e.entrada_roblox),
			frente = b.cf:VectorToWorldSpace(v3(e.frente_roblox)), tamanho = v3(e.tamanho_vao) })
	end
	return t
end

--- caixas de colisão da construção b no referencial local -> { cf, tamanho, parte, nome }
function Mapa.caixas(tipo)
	local t = {}
	for _, c in ipairs(VilaDados[tipo].colisao or {}) do
		local k = c.cframe_roblox
		table.insert(t, { cf = CFrame.new(k[1], k[2], k[3], k[4], k[5], k[6], k[7], k[8], k[9], k[10], k[11], k[12]), tamanho = v3(c.tamanho_roblox), parte = c.parte, nome = c.nome })
	end
	return t
end

local function dentroDe(caixa, p, folga)
	local l = caixa.cf:PointToObjectSpace(p)
	local s = caixa.tamanho / 2 + Vector3.new(folga, folga, folga)
	return math.abs(l.X) <= s.X and math.abs(l.Y) <= s.Y and math.abs(l.Z) <= s.Z
end
Mapa.dentroDe = dentroDe

--- pontos livres no chão dos cômodos (local da construção): grade 3x2 por cômodo, fora de móveis/paredes/escada.
function Mapa.pontosLocais(tipo)
	local info = VilaDados[tipo]
	local caixas = Mapa.caixas(tipo)
	local t = {}
	for _, c in ipairs(info.comodos or {}) do
		local cx, cy, cz = c.centro_roblox[1], c.centro_roblox[2], c.centro_roblox[3]
		local sx, sz = c.tamanho[1], c.tamanho[3]
		for _, fx in ipairs({ -0.28, 0.28 }) do
			for _, fz in ipairs({ -0.3, 0, 0.3 }) do
				local p = Vector3.new(cx + fx * sx, cy + 0.6, cz + fz * sz)
				local livre = true
				for _, cx2 in ipairs(caixas) do
					if cx2.parte ~= "Collision_Floors" and dentroDe(cx2, p, 1.2) then livre = false break end
				end
				if livre then table.insert(t, { pos = p, comodo = c.nome }) end
			end
		end
	end
	return t
end

--- pontos (mundo) dentro da construção b
function Mapa.pontosCasa(b)
	local t = {}
	for _, p in ipairs(Mapa.pontosLocais(b.tipo)) do table.insert(t, { pos = b.cf * p.pos, comodo = p.comodo, casa = b.id }) end
	return t
end

--- sorteio da rodada: 3 chaves em 3 casas diferentes, páginas (prefeitura + igreja) e pilhas. rng() -> [0, 1)
function Mapa.sortear(rng, nChaves, nPaginas, nPilhas)
	local cons = Mapa.construcoes()
	local casas = {}
	for _, b in ipairs(cons) do if not b.norte then table.insert(casas, b) end end
	local ordem = {}
	for i = 1, #casas do ordem[i] = i end
	for i = #ordem, 2, -1 do
		local j = math.floor(rng() * i) + 1
		ordem[i], ordem[j] = ordem[j], ordem[i]
	end
	local function escolher(b)
		local pts = Mapa.pontosCasa(b)
		return pts[math.floor(rng() * #pts) + 1]
	end
	local r = { chaves = {}, paginas = {}, pilhas = {} }
	for i = 1, nChaves do table.insert(r.chaves, escolher(casas[ordem[i]])) end
	for i = 1, nPilhas do
		local b = casas[ordem[((nChaves + i - 1) % #casas) + 1]]
		table.insert(r.pilhas, escolher(b))
	end
	local pref = cons[#cons]
	local pp = Mapa.pontosCasa(pref)
	local usados = {}
	for i = 1, math.min(nPaginas - 1, #pp) do
		local k
		repeat k = math.floor(rng() * #pp) + 1 until not usados[k]
		usados[k] = true
		table.insert(r.paginas, pp[k])
	end
	-- a última página está pregada na porta da igreja
	table.insert(r.paginas, { pos = Vector3.new(Mapa.IGREJA.x + 2.2, 4.2, Mapa.IGREJA.z + Mapa.IGREJA.frente + 0.5), comodo = "porta", casa = "igreja" })
	return r
end

--- dentro do limite jogável?
function Mapa.dentroDoMapa(x, z, folga)
	local C = require(script.Parent.Config).MUNDO
	folga = folga or 0
	return x >= C.X[1] + folga and x <= C.X[2] - folga and z >= C.Z[1] + folga and z <= C.Z[2] - folga
end

--- distância (xz) do ponto até o eixo da rua mais próxima, e a largura dela
function Mapa.distRua(x, z)
	local best, larg = math.huge, 0
	for _, r in ipairs(Mapa.RUAS) do
		local ax, az, bx, bz = r[1], r[2], r[3], r[4]
		local dx, dz = bx - ax, bz - az
		local t = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
		local px, pz = ax + dx * t - x, az + dz * t - z
		local d = math.sqrt(px * px + pz * pz)
		if d < best then best, larg = d, r[5] end
	end
	return best, larg
end

--- pegadas na neve (trilhas que saem das casas): lista { x, z, yaw }
function Mapa.pegadas()
	local t = {}
	local function trilha(x0, z0, x1, z1)
		local dx, dz = x1 - x0, z1 - z0
		local d = math.sqrt(dx * dx + dz * dz)
		local yaw = math.atan2(-dx, -dz)
		for s = 0, d, 5 do table.insert(t, { x0 + dx * s / d, z0 + dz * s / d, yaw }) end
	end
	trilha(-30, 74, -8, 60)
	trilha(-92, 128, -70, 112)
	trilha(8, 150, 30, 166)
	trilha(90, -26, 60, -8)
	trilha(-12, -100, -8, -60)
	return t
end

--- NOITE-MEDO: janelas do térreo da construção b (aproximadas: parede da frente, na altura do centro dos cômodos
--- térreos) -> { {fora, dentro, normal (para fora)} }
function Mapa.janelas(b)
	local info = VilaDados[b.tipo]
	local meio = info.tamanho_studs_roblox[3] / 2
	local t = {}
	for _, c in ipairs(info.comodos or {}) do
		local x, y = c.centro_roblox[1], c.centro_roblox[2]
		if y < 5 and math.abs(x) > 3 then
			local fora = b.cf * Vector3.new(x, 4.5, -meio - 1.4)
			local dentro = b.cf * Vector3.new(x, y - 1.6, -meio + 1.6)
			table.insert(t, { fora = fora, dentro = dentro, normal = b.cf:VectorToWorldSpace(Vector3.new(0, 0, -1)), casa = b.id })
		end
	end
	return t
end

--- cantos da construção b (mundo, no chão, 1,5 stud fora das paredes): esconderijos para espiar
function Mapa.cantos(b)
	local tam = VilaDados[b.tipo].tamanho_studs_roblox
	local t = {}
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do table.insert(t, b.cf * Vector3.new(sx * (tam[1] / 2 + 1.5), 0, sz * (tam[3] / 2 + 1.5))) end
	end
	return t
end

--- construção em que pos está (dentro da caixa da planta) -> b | nil
function Mapa.casaEm(pos)
	for _, b in ipairs(Mapa.construcoes()) do
		local tam = VilaDados[b.tipo].tamanho_studs_roblox
		local l = b.cf:PointToObjectSpace(pos)
		if math.abs(l.X) <= tam[1] / 2 and math.abs(l.Z) <= tam[3] / 2 and l.Y > -3 and l.Y < tam[2] then return b end
	end
	return nil
end

return Mapa

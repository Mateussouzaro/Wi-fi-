-- TerminalCena: o que se mexe no terminal (Story: LASTBUS-SALAS): letreiro de LED de cada plataforma, painel grande de partidas, os oito ônibus
-- (acendem, dão ré e vão embora com a turma sentada dentro; depois chega outro) e as câmeras da abertura e da sala, esta dentro do ônibus.
-- Só desenho: quem manda é ReplicatedStorage.Salas.
local A = {}
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Dados = require(Shared:WaitForChild("OnibusDados"))
local Textos = require(Shared:WaitForChild("Textos"))
local Viagem = require(Shared:WaitForChild("Viagem"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Som = require(script.Parent:WaitForChild("Som"))
local C, F, novo = S.C, S.F, S.novo
local V3, rad = Vector3.new, math.rad
local salas, pasta
local placas, quadro = {}, nil

local function led(t) return Textos.semAcento(Textos.maiusculo(t)) end
--- Atributo de uma sala (nil enquanto não chegou).
function A.sala(k, nome)
	local o = salas and salas:FindFirstChild("Sala" .. k)
	return o and o:GetAttribute(nome)
end
function A.falta(k) return math.max(0, math.ceil((A.sala(k, "Fim") or 0) - N.agora())) end

-- letreiros -----------------------------------------------------------------------------------------------------------------------------
local function face(nome, cf, larg, alt, ppu)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = nome, true, false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = V3(larg, alt, 0.06), cf, Color3.fromRGB(12, 12, 11), Enum.Material.SmoothPlastic
	p.Parent = pasta
	local g = novo("SurfaceGui", p, { Name = nome, Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = ppu, LightInfluence = 0, Brightness = 1.6, MaxDistance = 260 })
	local f = novo("Frame", g, { Name = "Visor", BackgroundColor3 = Color3.fromRGB(12, 12, 11), Size = UDim2.fromScale(1, 1), ClipsDescendants = true })
	novo("ImageLabel", f, { Name = "Grade", Image = S.imagem("led"), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(24, 24), Size = UDim2.fromScale(1, 1), ImageTransparency = 0.6, ZIndex = 3 })
	return f, larg * ppu, alt * ppu
end
local function linha(f, x, y, w, h, tam, cor, alinha)
	return S.texto(f, "", { Font = F.led, TextSize = tam, TextColor3 = cor or C.led, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), TextXAlignment = alinha or Enum.TextXAlignment.Center, ZIndex = 2 })
end
local function poe(o, texto, tam, larg)
	if o.Text == texto then return end
	o.Text = texto
	o.TextSize = S.caber(texto, tam, F.led, larg, 8)
end

local COLUNAS = { { "LINHA", 14, 70 }, { "ANFITRIÃO", 96, 260 }, { "LUGARES", 372, 110 }, { "QUEM ENTRA", 500, 180 }, { "SITUAÇÃO", 694, 176 } }
local function montarQuadro(cf)
	local f, w, h = face("Partidas", cf, 40, 7.6, 22)
	local alt = h / 9
	quadro = {}
	for i = 0, 8 do
		local l = {}
		for c, q in ipairs(COLUNAS) do
			l[c] = linha(f, q[2], i * alt, q[3], alt, 13, i == 0 and C.papelSombra or C.led, Enum.TextXAlignment.Left)
			if i == 0 then l[c].Text = led(q[1]) end
		end
		if i > 0 then quadro[i] = l end
	end
	novo("Frame", f, { Name = "Risco", BackgroundColor3 = C.ledFraco, Position = UDim2.fromOffset(10, alt - 1), Size = UDim2.fromOffset(w - 20, 1), ZIndex = 2 })
end

local ESTADOS = { VAZIA = "LIVRE", ABERTA = "EMBARQUE", SAINDO = "SAINDO", VIAJANDO = "NA ESTRADA" }
--- Cinco vezes por segundo: textos em dia.
function A.passo()
	for k, p in pairs(placas) do
		local e, falta = A.sala(k, "Estado"), A.falta(k)
		local a, b, cor = "ÔNIBUS " .. k .. " LIVRE", "entre com os seus amigos", C.led
		if e == "ABERTA" then
			a, b = "Turma de " .. (A.sala(k, "Nome") or ""), A.sala(k, "N") .. "/" .. A.sala(k, "Tam") .. " lugares - km " .. Viagem.km(A.sala(k, "Trajeto")) .. " - " .. (A.sala(k, "Amigos") and "só amigos" or "aberta")
		elseif e == "SAINDO" then
			a, b, cor = "Partida em " .. falta, "Turma de " .. (A.sala(k, "Nome") or "") .. " - " .. A.sala(k, "N") .. "/" .. A.sala(k, "Tam"), C.amarelo
		elseif e == "VIAJANDO" then
			a, b = "Boa viagem!", "não deixe ninguém para trás"
		end
		poe(p[1], led(a), 27, p.w - 20)
		poe(p[2], led(b), 15, p.w - 20)
		if p[1].TextColor3 ~= cor then p[1].TextColor3 = cor end
		if quadro then
			local l = quadro[k]
			local livre = e == "VAZIA" or not e
			poe(l[1], tostring(k), 13, 60)
			poe(l[2], livre and "-" or led(A.sala(k, "Nome") or ""), 13, 250)
			poe(l[3], livre and "1 A 12" or A.sala(k, "N") .. "/" .. A.sala(k, "Tam"), 13, 100)
			poe(l[4], livre and "-" or A.sala(k, "Amigos") and "SO AMIGOS" or "TODO MUNDO", 13, 170)
			poe(l[5], e == "SAINDO" and "SAI EM " .. falta or ESTADOS[e or "VAZIA"], 13, 166)
			local c2 = livre and C.ledFraco or cor
			for _, o in ipairs(l) do if o.TextColor3 ~= c2 then o.TextColor3 = c2 end end
		end
	end
end

-- caminhos dos ônibus --------------------------------------------------------------------------------------------------------------------
-- No plano do pátio (x para a direita, y para longe do saguão): cada pedaço = { comprimento, função(distância) -> x, y, frente x, frente y }
local sin, cos, meia = math.sin, math.cos, math.pi / 2
local R1, R2, RUA, PORTAO, FORA = 28, 36, 66, 92, 150
local function reta(x0, y0, x1, y1, fx, fy)
	local d = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
	return { d, function(s) local k = d > 0 and s / d or 0 return x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, fx, fy end }
end
local function espelhado(L, m) -- m = -1: o mesmo desenho do outro lado do pátio
	for _, q in ipairs(L) do
		local fn = q[2]
		q[2] = function(s) local a, b, c, d = fn(s) return a * m, b, c * m, d end
	end
	return L
end
--- Ré, curva e saída pelo portão do mesmo lado. (x, y0) = onde o ônibus fica parado
function A.saida(x, y0)
	local m = x < 0 and -1 or 1
	local u = x * m
	return espelhado({
		reta(u, y0, u, RUA - R1, 0, -1),
		{ R1 * meia, function(s) local a = s / R1 return u - R1 + R1 * cos(a), RUA - R1 + R1 * sin(a), sin(a), -cos(a) end },
		reta(u - R1, RUA, PORTAO - R2, RUA, 1, 0),
		{ R2 * meia, function(s) local a = s / R2 return PORTAO - R2 + R2 * sin(a), RUA + R2 - R2 * cos(a), cos(a), sin(a) end },
		reta(PORTAO, RUA + R2, PORTAO, FORA, 0, 1),
	}, m)
end
--- O ônibus que chega para o lugar dele: entra pelo portão do outro lado e encosta de frente.
function A.chegada(x, y0)
	local m = x < 0 and 1 or -1
	local u = x * m
	return espelhado({
		reta(PORTAO, FORA, PORTAO, RUA + R2, 0, -1),
		{ R2 * meia, function(s) local a = s / R2 return PORTAO - R2 + R2 * cos(a), RUA + R2 - R2 * sin(a), -sin(a), -cos(a) end },
		reta(PORTAO - R2, RUA, u + R1, RUA, -1, 0),
		{ R1 * meia, function(s) local a = s / R1 return u + R1 - R1 * sin(a), RUA - R1 + R1 * cos(a), -cos(a), -sin(a) end },
		reta(u, RUA - R1, u, y0, 0, -1),
	}, m)
end
--- Onde o ônibus está depois de `s` studs do caminho -> CFrame, acabou
function A.ponto(caminho, s)
	for i, q in ipairs(caminho) do
		if s <= q[1] or i == #caminho then
			local x, y, fx, fy = q[2](math.min(s, q[1]))
			local p = V3(x, 0, -y)
			return CFrame.lookAt(p, p + V3(fx, 0, -fy)), i == #caminho and s >= q[1]
		end
		s = s - q[1]
	end
end

-- ônibus ---------------------------------------------------------------------------------------------------------------------------------
local GRUPO = { Farol = "farol", Lanterna = "farol", LuzTeto = "teto" }
local cores = {} -- [lâmpada] = cor acesa
local carros = {} -- [sala] = { casa = CFrame, onde, partes, gente, caminho, s, v, farol, lampada (Parts com as luzes) }

--- Junta as malhas do ônibus da sala, que tem de estar no lugar dele (o streaming traz e leva: refeito a cada viagem).
local function partes(k)
	local c = carros[k]
	local r = { lista = {}, rel = {}, rodas = {}, farol = {}, teto = {} }
	local mapa = workspace:FindFirstChild("Mapa")
	local t = mapa and mapa:FindFirstChild("Trecho0")
	for _, m in ipairs(t and t:GetChildren() or {}) do
		if m:GetAttribute("Sala") == k then
			local roda = string.find(m:GetAttribute("Chave") or m.Name, "roda", 1, true) and c.casa:ToObjectSpace(m:GetPivot())
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") then
					local i = #r.lista + 1
					r.lista[i], r.rel[i] = p, c.casa:ToObjectSpace(p.CFrame)
					if roda then r.rodas[i] = { roda, roda:ToObjectSpace(r.rel[i]) } end
					local g = GRUPO[string.match(p.Name, "^(.-)__luz__") or ""]
					if g then
						cores[p] = cores[p] or p.Color -- a de fábrica: apagada, a lâmpada fica escura
						table.insert(r[g], p)
					end
				end
			end
		end
	end
	return r
end

--- grupo = "farol" (com as lanternas) ou "teto" (luz de dentro). As lâmpadas de verdade de dentro só acendem no ônibus em que estou.
local function acender(c, grupo, sim, forca)
	if c[grupo .. "Aceso"] == sim and not forca then return end
	c[grupo .. "Aceso"] = sim
	for _, p in ipairs(c.partes and c.partes[grupo] or {}) do
		local cor = cores[p]
		p.Material = sim and Enum.Material.Neon or Enum.Material.Glass
		p.Color = sim and cor or Color3.new(cor.R * 0.36, cor.G * 0.36, cor.B * 0.36)
	end
	if grupo == "farol" then c.farol.Parent = sim and pasta or nil end
end

--- A turma sentada vai junto: cada corpo (preso no servidor) guarda o lugar que tinha com o ônibus parado.
local function embarcar(c, k)
	c.gente = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local hrp = plr:GetAttribute("Sala") == k and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if hrp then c.gente[plr] = { hrp, c.casa:ToObjectSpace(hrp.CFrame) } end
	end
end

local function mover(c, k, cf, rodou)
	local q = c.partes
	local cfs = {}
	local giro = CFrame.Angles(rodou / Dados.RAIO_RODA, 0, 0)
	for i, rel in ipairs(q.rel) do
		local r = q.rodas[i]
		cfs[i] = cf * (r and r[1] * (r[1].LookVector.Z > 0 and giro:Inverse() or giro) * r[2] or rel)
	end
	workspace:BulkMoveTo(q.lista, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	c.onde = cf
	c.farol.CFrame = cf * CFrame.new(0, 3.2, -23.8)
	c.lampada.CFrame = cf * CFrame.new(0, 10.4, 11)
	for plr, g in pairs(c.gente or {}) do
		if plr:GetAttribute("Sala") == k and g[1].Parent then g[1].CFrame = cf * g[2] else c.gente[plr] = nil end -- quem desceu já está onde o servidor pôs
	end
end
local function guardar(c, k, sim) -- some e volta sem mexer nas peças do servidor: longe, embaixo do chão
	c.fora = sim
	mover(c, k, sim and c.casa * CFrame.new(0, -200, 0) or c.casa, 0) -- (o mundo apaga o que passa de -300)
end

local function parar(c)
	c.caminho = nil
	if c.som then Som.parar(c.som, 0.6) end
	c.som = nil
end
local function andar(c, caminho, jeito)
	c.caminho, c.s, c.v, c.jeito, c.passou = caminho, 0, 0, jeito, 0
	if not c.som then c.som = Som.tocar("motor_fora", { pai = c.farol, dur = 40, vol = 0.8 }) end
end

--- O estado da sala mudou (ou acabei de chegar): o ônibus dela acompanha.
local function mudou(k)
	local c, e = carros[k], A.sala(k, "Estado")
	if c.estado == e then return end
	local antes = c.estado
	c.estado = e
	if e == "SAINDO" or e == "VIAJANDO" then
		if not c.caminho and not c.fora then c.partes = partes(k) end
		acender(c, "farol", true, true)
		acender(c, "teto", true, true)
		if e == "SAINDO" and antes then Som.tocar("motor_liga", { pos = c.casa.Position, vol = 0.8, dur = 3 }) end
		if e == "VIAJANDO" then
			embarcar(c, k)
			if antes then
				Som.tocar("ar", { pos = c.casa.Position, dur = 1.5 })
				andar(c, A.saida(c.casa.X, -c.casa.Z), "sai")
			else
				guardar(c, k, true)
			end
		end
	elseif e == "VAZIA" and c.jeito == "sai" and (c.fora or c.caminho) then -- foram embora: quando este sumir na rua, chega outro
		if c.fora then c.volta = 4 end
	elseif e ~= "VAZIA" or not (c.volta or c.caminho) then -- cancelaram, o Roblox não levou ninguém ou já entrou outra turma: ônibus no lugar, na hora
		local saiu = c.caminho or c.fora
		c.volta = nil
		parar(c)
		if saiu then guardar(c, k, false) end
		c.partes, c.jeito, c.gente = partes(k), nil, nil
		acender(c, "farol", false, true)
		acender(c, "teto", e == "ABERTA", true)
	end
end

--- Uma vez por quadro: quem está andando anda.
function A.quadro(dt)
	for k, c in pairs(carros) do
		if c.volta then
			c.volta = c.volta - dt
			if c.volta <= 0 then
				c.volta = nil
				c.fora = false
				acender(c, "teto", false)
				andar(c, A.chegada(c.casa.X, -c.casa.Z), "chega")
			end
		end
		if c.caminho then
			local re = c.jeito == "sai" and c.s < c.caminho[1][1] + c.caminho[2][1]
			local alvo = re and 13 or 36
			if c.jeito == "chega" then
				local total = 0
				for _, q in ipairs(c.caminho) do total = total + q[1] end
				alvo = math.clamp((total - c.s) * 0.55, 1.5, 30)
			end
			c.v = c.v + math.clamp(alvo - c.v, -30 * dt, (re and 7 or 11) * dt)
			c.s = c.s + c.v * dt
			c.passou = c.passou + c.v * dt * (re and 1 or -1)
			local cf, fim = A.ponto(c.caminho, c.s)
			mover(c, k, cf, c.passou)
			if fim then
				local jeito = c.jeito
				parar(c)
				guardar(c, k, jeito == "sai")
				if jeito == "sai" then
					c.volta = c.estado == "VAZIA" and 4 or nil
				elseif c.estado ~= "SAINDO" and c.estado ~= "VIAJANDO" then
					acender(c, "farol", false)
					acender(c, "teto", c.estado == "ABERTA")
					c.jeito, c.gente = nil, nil
				end
			end
		end
	end
end
function A.carro(k) return carros[k] end

-- câmeras --------------------------------------------------------------------------------------------------------------------------------
local function suave(x) return x * x * (3 - 2 * x) end
-- nas medidas do pátio (x, altura, y): passeio lento pela frente dos ônibus, com o Devorador no fundo da fila
A.PLANOS = {
	{ de = V3(118, 15, 92), ate = V3(104, 12, 84), olha = V3(-60, 16, 14), olha2 = V3(-70, 18, 16), s = 15 },
	{ de = V3(-30, 9, -58), ate = V3(22, 9, -58), olha = V3(-24, 9, 0), olha2 = V3(18, 9, 0), s = 14 },
	{ de = V3(64, 7, 70), ate = V3(22, 8, 78), olha = V3(28, 8, 10), olha2 = V3(-20, 9, 10), s = 13 },
}
function A.abertura()
	local i, t = 1, 0
	return function(dt)
		t = t + dt
		local p = A.PLANOS[i]
		if t > p.s then
			t, i = 0, i % #A.PLANOS + 1
			p = A.PLANOS[i]
		end
		local k = suave(t / p.s)
		local a, b = p.de:Lerp(p.ate, k), p.olha:Lerp(p.olha2, k)
		return CFrame.lookAt(V3(a.X, a.Y, -a.Z), V3(b.X, b.Y, -b.Z)), 46
	end
end

A.ocupa = 0 -- parte da largura da tela coberta pelo painel da sala, à direita
--- A câmera no corredor que enquadra os lugares 1 a n da turma na parte livre da tela, sem cortar ninguém: { x, y, z, vira, fov }, em medidas do
--- ônibus (vira = graus para a direita da tela; razao = largura / altura da tela).
function A.enquadra(n, razao, ocupa)
	local k = math.clamp((n - 3) / 9, 0, 1) -- turma maior: lente mais aberta, câmera um pouco mais alta e fora do meio, longe dos canos
	local fov, x, y = 50 + 12 * k, n <= 3 and -0.4 or 0.9 * math.clamp((n - 3) / 4, 0, 1), 8.6 + 0.7 * k
	local T = math.tan(rad(fov / 2)) * razao -- meia largura da tela a 1 stud
	local esq, dir, perto = {}, {}, 99
	for i = 1, n do
		local a = Dados.TURMA[i]
		local folga = a[4] == 0 and 1.35 or 0.8 -- de frente contam os ombros; de lado, a cabeça
		table.insert(a[1] >= 0 and esq or dir, { math.abs(a[1]) + folga, a[3] }) -- +x fica à esquerda de quem olha para trás
		perto = math.min(perto, a[3])
	end
	if n == 1 then dir[1] = esq[1] end
	local function abre(lado, z, desvio) -- o ângulo de quem está mais na ponta
		local m = 0
		for _, q in ipairs(lado) do m = math.max(m, math.atan((q[1] + desvio) / (q[2] - z))) end
		return m
	end
	local z, vira = perto - (n <= 5 and 7.4 or 8.2), 0
	while true do
		local aE, aD = abre(esq, z, -x), abre(dir, z, x)
		local de, ate = 0, 1.2 -- sobras iguais dos dois lados: o giro que põe o meio da turma no meio do espaço livre
		for _ = 1, 16 do
			vira = (de + ate) / 2
			if math.tan(math.min(1.5, aE + vira)) - math.tan(aD - vira) < 2 * ocupa * T then de = vira else ate = vira end
		end
		if math.tan(math.min(1.5, aE + vira)) <= 0.96 * T or z < -14 then break end
		z = z - 0.25
	end
	return { x = x, y = y, z = z, vira = vira, fov = fov }
end
--- Dentro do ônibus da sala: entra pelo corredor até o fundão e recua conforme a turma cresce. Presa ao ônibus: quando ele sai, a câmera vai junto.
function A.cenaDaSala(k)
	local t, q, chave, v = 0, nil, nil, { x = 0.6, y = 9.2, z = -7, vira = 0.3, fov = 62 }
	return function(dt)
		t = t + dt
		local ultimo = 1 -- o lugar mais alto ocupado decide o enquadramento
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr:GetAttribute("Sala") == k then ultimo = math.max(ultimo, plr:GetAttribute("Lugar") or 1) end
		end
		local tela = workspace.CurrentCamera.ViewportSize
		local nova = ultimo .. "/" .. tela.X .. "/" .. tela.Y .. "/" .. A.ocupa
		if nova ~= chave then q, chave = A.enquadra(math.min(ultimo, #Dados.TURMA), tela.X / math.max(1, tela.Y), A.ocupa), nova end
		local m = 1 - math.exp(-dt * 2.6)
		for nome, alvo in pairs(q) do v[nome] = v[nome] + (alvo - v[nome]) * m end
		local c = carros[k]
		local casa = c and (c.onde or c.casa) or CFrame.new()
		return casa * CFrame.new(v.x + sin(t * 0.23) * 0.12, v.y + sin(t * 0.31) * 0.06, v.z) * CFrame.Angles(0, math.pi - v.vira, 0) * CFrame.Angles(rad(-6.5), 0, 0), v.fov
	end
end
--- Lâmpadas de verdade só no ônibus em que estou (nil = nenhum).
function A.dentro(k)
	for i, c in pairs(carros) do c.lampada.Parent = i == k and pasta or nil end
end

-- começo e fim ---------------------------------------------------------------------------------------------------------------------------
local function suporte(nome, cf) -- peça invisível que carrega as luzes de um ônibus
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency, p.CastShadow = nome, true, false, false, false, 1, false
	p.Size, p.CFrame = V3(8, 0.5, 0.5), cf
	return p
end
function A.montar()
	salas = RS:WaitForChild("Salas")
	pasta = Instance.new("Folder")
	pasta.Name = "TerminalLuz"
	pasta.Parent = workspace
	for k = 1, 8 do
		local o = salas:WaitForChild("Sala" .. k)
		local f, w = face("Letreiro" .. k, o:GetAttribute("Painel"), 15, 3.2, 24)
		placas[k] = { linha(f, 10, 6, w - 20, 38, 27), linha(f, 10, 46, w - 20, 24, 15, C.papelSombra), w = w }
		local casa = o:GetAttribute("Onibus")
		local farol, lampada = suporte("Farois", casa * CFrame.new(0, 3.2, -23.8)), suporte("LuzDentro", casa * CFrame.new(0, 10.4, 11))
		for _, x in ipairs({ -4.3, 4.3 }) do
			local a = novo("Attachment", farol, { CFrame = CFrame.new(x, 0, 0) * CFrame.Angles(rad(-3), 0, 0) })
			novo("SpotLight", a, { Face = Enum.NormalId.Front, Angle = 70, Range = 44, Brightness = 3, Color = Color3.fromRGB(255, 240, 205) })
		end
		for _, z in ipairs({ -9, 0, 7 }) do
			local a = novo("Attachment", lampada, { CFrame = CFrame.new(0, 0, z) })
			novo("PointLight", a, { Range = 19, Brightness = 1.25, Color = Color3.fromRGB(255, 226, 178) })
		end
		carros[k] = { casa = casa, farol = farol, lampada = lampada }
		mudou(k)
		o:GetAttributeChangedSignal("Estado"):Connect(function() if pasta then mudou(k) end end)
	end
	if salas:GetAttribute("Quadro") then montarQuadro(salas:GetAttribute("Quadro")) end
	A.passo()
end
function A.desmontar()
	for _, c in pairs(carros) do parar(c) end
	if pasta then pasta:Destroy() end
	pasta, salas, quadro = nil, nil, nil
	for k in pairs(placas) do placas[k], carros[k] = nil, nil end
end

return A

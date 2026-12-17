-- NOITE SEM NATAL: o LOBBY (Story: NOITE-LOBBY). Roda só no servidor público (Shared/Modo): garagem de ônibus velha
-- à noite, separada da vila (que nem é construída aqui): neve, postes, árvore de Natal apagada, bancos, quadro de
-- avisos com a história e os controles, a capa num outdoor, e 4 ônibus quebrados = 4 SALAS de 1 a 3 jogadores.
-- Entrar = andar para dentro do ônibus (zona interna, verificada a 10 Hz no servidor); sair = andar para fora ou o
-- botão Sair (remoto Acao "sala_sair"). Quem decide sala, contagem e viagem é só o servidor (Shared/Salas + Viagem).
local Lobby = {}
local RS = game:GetService("ReplicatedStorage")

--- layout (não é número de jogo): ônibus ao longo de X, porta virada para +Z (para o spawn)
Lobby.ONIBUS_X = { -42, -14, 14, 42 }
Lobby.ONIBUS_Z = -20
Lobby.ONIBUS = Vector3.new(9, 10, 24)
Lobby.SPAWN = Vector3.new(0, 0.5, 52)
Lobby.AREA = { X = { -95, 95 }, Z = { -60, 80 } }

local function c(r, g, b) return Color3.fromRGB(r, g, b) end
local COR = { neve = c(232, 238, 248), asfalto = c(38, 40, 46), concreto = c(96, 98, 104), ferrugem = c(122, 62, 34), amarelo = c(176, 132, 46),
	vidro = c(20, 30, 44), pneu = c(22, 22, 24), madeira = c(78, 52, 34), poste = c(44, 46, 52), lampada = c(255, 214, 150), vermelho = c(150, 22, 30),
	pinheiro = c(22, 44, 34), apagada = c(52, 50, 56), quadro = c(40, 28, 20), papel = c(226, 214, 184) }

--- opts = { teste, raiz, agora, spawn(fn), viagem (Modules/Viagem ou stub), semLaco, remotos }
function Lobby.iniciar(opts)
	opts = opts or {}
	local Players = game:GetService("Players")
	local Config = require(RS.Shared.Config)
	local Salas = require(RS.Shared.Salas)
	local Textos = require(RS.Shared.Textos)
	local Ids = require(RS.Shared.Ids)
	local CS = Config.SALAS
	local raiz = opts.raiz or workspace
	local diag = { modo = "LOBBY", partes = 0, salas = 0, erros = {}, passos = {}, viagens = 0, falhas = 0 }
	local H = { diagnostico = diag, conexoes = {} }
	local ctx = { agora = opts.agora or function() return workspace:GetServerTimeNow() end, spawn = opts.spawn or task.spawn, falsos = {} }
	H.ctx = ctx
	local function passo(nome, fn)
		local ok, err = xpcall(fn, debug.traceback)
		table.insert(diag.passos, nome .. (ok and ": ok" or ": ERRO"))
		if not ok then
			table.insert(diag.erros, nome .. ": " .. tostring(err))
			warn("[Lobby] " .. nome .. ": " .. tostring(err))
		end
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "Lobby"
	H.pasta = pasta

	local function parte(pai, nome, tam, cf, cor, mat, extra)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color, p.Material = nome, tam, cf, cor, mat or Enum.Material.SmoothPlastic
		p.Anchored, p.TopSurface, p.BottomSurface = true, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in pairs(extra or {}) do p[k] = v end
		p.Parent = pai
		return p
	end
	local function modelo(pai, nome)
		local m = Instance.new("Model")
		m.Name = nome
		m.Parent = pai
		return m
	end
	--- SurfaceGui de texto numa face (Back = virada para +Z)
	local function letreiro(p, face, ppm)
		local g = Instance.new("SurfaceGui")
		g.Name, g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = "Letreiro", face or Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, ppm or 40, 0
		g.Parent = p
		return g
	end
	local function rotulo(g, nome, txt, tam, pos, fonte, cor)
		local l = Instance.new("TextLabel")
		l.Name, l.Text, l.Size, l.Position, l.BackgroundTransparency = nome, txt, tam, pos, 1
		l.Font, l.TextColor3, l.TextScaled, l.TextWrapped = fonte or Enum.Font.GothamBold, cor or COR.neve, true, true
		l.Parent = g
		return l
	end
	local function luz(p, cor, brilho, alcance)
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = cor, brilho, alcance, false
		l.Parent = p
		return l
	end

	-- ===================== mundo
	-- NOITE-CAMERA: a mesma noite da partida (lua, névoa fria, estrelas); antes o lobby ficava com o céu azul de dia
	passo("noite", function()
		require(game:GetService("ServerStorage").Modules.Ambiente).aplicar(game:GetService("Lighting"))
		diag.noite = true
	end)
	passo("chao", function()
		local A = Lobby.AREA
		local w, d = A.X[2] - A.X[1], A.Z[2] - A.Z[1]
		local cx, cz = (A.X[1] + A.X[2]) / 2, (A.Z[1] + A.Z[2]) / 2
		parte(pasta, "Neve", Vector3.new(w + 40, 2, d + 40), CFrame.new(cx, -1, cz), COR.neve, Enum.Material.Snow)
		parte(pasta, "Patio", Vector3.new(130, 0.2, 40), CFrame.new(0, 0.1, Lobby.ONIBUS_Z), COR.asfalto, Enum.Material.Asphalt)
		parte(pasta, "Plataforma", Vector3.new(130, 0.6, 12), CFrame.new(0, 0.3, 6), COR.concreto, Enum.Material.Concrete)
		-- faixas da garagem (vagas)
		for i = 0, 4 do
			parte(pasta, "Faixa", Vector3.new(0.4, 0.05, 26), CFrame.new(-56 + i * 28, 0.22, Lobby.ONIBUS_Z), COR.amarelo, Enum.Material.SmoothPlastic, { CanCollide = false })
		end
		-- bancos de neve no limite + paredes invisíveis
		for _, b in ipairs({ { cx, A.Z[1], w, 3 }, { cx, A.Z[2], w, 3 }, { A.X[1], cz, 3, d }, { A.X[2], cz, 3, d } }) do
			parte(pasta, "Banco_Neve", Vector3.new(b[3] + 3, 4, b[4] + 3), CFrame.new(b[1], 1, b[2]), COR.neve, Enum.Material.Snow)
			parte(pasta, "Barreira", Vector3.new(b[3] + 3, 40, b[4] + 3), CFrame.new(b[1], 20, b[2]), COR.neve, Enum.Material.SmoothPlastic, { Transparency = 1 })
		end
		local sp = Instance.new("SpawnLocation")
		sp.Name, sp.Size, sp.CFrame, sp.Anchored, sp.Neutral = "SpawnLobby", Vector3.new(10, 1, 10), CFrame.new(Lobby.SPAWN) * CFrame.Angles(0, math.pi, 0), true, true
		sp.Transparency, sp.CanCollide, sp.Duration, sp.Color, sp.Material = 1, true, 0, COR.neve, Enum.Material.Snow
		sp.Parent = pasta
	end)
	passo("abrigo", function()
		-- cobertura da plataforma: pilares, telhado com neve e uma placa da estação
		local m = modelo(pasta, "Abrigo")
		for _, x in ipairs({ -60, -30, 0, 30, 60 }) do parte(m, "Pilar", Vector3.new(1, 9, 1), CFrame.new(x, 4.5, 10.5), COR.poste, Enum.Material.Metal) end
		parte(m, "Telhado", Vector3.new(126, 0.8, 9), CFrame.new(0, 9.3, 7) * CFrame.Angles(math.rad(-6), 0, 0), COR.ferrugem, Enum.Material.CorrodedMetal)
		parte(m, "NeveTelhado", Vector3.new(126, 0.5, 9), CFrame.new(0, 9.9, 7) * CFrame.Angles(math.rad(-6), 0, 0), COR.neve, Enum.Material.Snow)
		local placa = parte(m, "PlacaEstacao", Vector3.new(30, 2.4, 0.4), CFrame.new(0, 7.6, 11.2), COR.quadro, Enum.Material.Wood)
		local g = letreiro(placa, Enum.NormalId.Back, 30)
		rotulo(g, "Nome", Textos.LOBBY.estacao, UDim2.fromScale(0.96, 0.8), UDim2.fromScale(0.02, 0.1), Enum.Font.Creepster, COR.lampada)
	end)
	passo("postes", function()
		local m = modelo(pasta, "Postes")
		local pts = { { -75, 30 }, { -30, 30 }, { 30, 30 }, { 75, 30 }, { -70, -2 }, { 70, -2 }, { -25, 64 }, { 25, 64 } }
		for i, q in ipairs(pts) do
			parte(m, "Poste", Vector3.new(0.6, 14, 0.6), CFrame.new(q[1], 7, q[2]), COR.poste, Enum.Material.Metal)
			parte(m, "Braco", Vector3.new(3, 0.4, 0.4), CFrame.new(q[1] + 1.4, 13.8, q[2]), COR.poste, Enum.Material.Metal)
			local apagado = i == 3 or i == 6 -- dois postes queimados
			local l = parte(m, "Lampada", Vector3.new(1.2, 0.6, 1.2), CFrame.new(q[1] + 2.6, 13.4, q[2]), apagado and COR.apagada or COR.lampada,
				apagado and Enum.Material.Glass or Enum.Material.Neon, { CanCollide = false })
			if not apagado then luz(l, COR.lampada, 1.6, 28) end
		end
	end)
	passo("arvore", function()
		-- árvore de Natal grande, APAGADA: lâmpadas escuras, uma só ainda vermelha, estrela quebrada caída para o lado
		local m = modelo(pasta, "Arvore")
		local x, z = -64, 46
		parte(m, "Tronco", Vector3.new(2.4, 5, 2.4), CFrame.new(x, 2.5, z), COR.madeira, Enum.Material.Wood)
		for k = 0, 7 do
			local r, y = 14 - k * 1.65, 4.6 + k * 2.3
			parte(m, "Galhos" .. k, Vector3.new(2.6, r, r), CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2), COR.pinheiro, Enum.Material.Grass, { Shape = Enum.PartType.Cylinder })
			parte(m, "NeveGalhos" .. k, Vector3.new(0.4, r * 0.8, r * 0.8), CFrame.new(x, y + 1.3, z) * CFrame.Angles(0, 0, math.pi / 2), COR.neve, Enum.Material.Snow, { Shape = Enum.PartType.Cylinder, CanCollide = false })
			for j = 0, (k % 2 == 0 and 5 or -1) do
				local a = j / 6 * math.pi * 2 + k * 0.5
				local acesa = k == 2 and j == 1 -- só uma lâmpada vermelha ainda acesa
				local b = parte(m, "Bola", Vector3.new(0.9, 0.9, 0.9), CFrame.new(x + math.cos(a) * r * 0.5, y - 0.6, z + math.sin(a) * r * 0.5), acesa and COR.vermelho or COR.apagada,
					acesa and Enum.Material.Neon or Enum.Material.Glass, { Shape = Enum.PartType.Ball, CanCollide = false })
				if acesa then luz(b, COR.vermelho, 0.8, 9) end
			end
		end
		parte(m, "Estrela", Vector3.new(2.2, 2.2, 0.5), CFrame.new(x + 0.8, 22.4, z) * CFrame.Angles(0, 0, math.rad(38)), COR.apagada, Enum.Material.Metal, { CanCollide = false })
		-- presentes rasgados no pé da árvore
		for j, q in ipairs({ { 3, 2, c(120, 20, 26) }, { -3, 3, c(20, 70, 50) }, { 1, -4, c(200, 190, 170) } }) do
			parte(m, "Presente" .. j, Vector3.new(2, 1.6, 2), CFrame.new(x + q[1], 0.8, z + q[2]) * CFrame.Angles(0, j, math.rad(j * 6)), q[3], Enum.Material.Fabric)
		end
	end)
	passo("bancos", function()
		local m = modelo(pasta, "Bancos")
		for _, x in ipairs({ -45, -15, 15, 45 }) do
			parte(m, "Assento", Vector3.new(7, 0.4, 1.8), CFrame.new(x, 2, 8), COR.madeira, Enum.Material.Wood)
			parte(m, "Encosto", Vector3.new(7, 1.6, 0.3), CFrame.new(x, 3, 8.9), COR.madeira, Enum.Material.Wood)
			for _, dx in ipairs({ -3, 3 }) do parte(m, "Pe", Vector3.new(0.3, 1.8, 1.6), CFrame.new(x + dx, 1, 8), COR.poste, Enum.Material.Metal) end
			parte(m, "NeveBanco", Vector3.new(6, 0.2, 1.6), CFrame.new(x, 2.3, 8), COR.neve, Enum.Material.Snow, { CanCollide = false })
		end
	end)
	passo("quadro", function()
		-- quadro de avisos: o gancho da história e os controles (papéis pregados)
		local m = modelo(pasta, "Quadro")
		local x, z = 40, 44
		local rot = CFrame.Angles(0, math.rad(-20), 0)
		for _, dx in ipairs({ -5, 5 }) do parte(m, "Poste", Vector3.new(0.6, 9, 0.6), CFrame.new(x, 0, z) * rot * CFrame.new(dx, 4.5, 0), COR.madeira, Enum.Material.Wood) end
		local q = parte(m, "Quadro", Vector3.new(11, 6.5, 0.4), CFrame.new(x, 0, z) * rot * CFrame.new(0, 5.4, 0), COR.quadro, Enum.Material.Wood)
		local g = letreiro(q, Enum.NormalId.Back, 36)
		rotulo(g, "Titulo", Textos.LOBBY.quadroTitulo, UDim2.fromScale(0.9, 0.14), UDim2.fromScale(0.05, 0.03), Enum.Font.Creepster, COR.lampada)
		local function papel(nome, txt, px, w)
			local f = Instance.new("Frame")
			f.Name, f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel, f.Rotation = nome, UDim2.fromScale(w, 0.76), UDim2.fromScale(px, 0.2), COR.papel, 0, px > 0.3 and 1.5 or -1.5
			f.Parent = g
			local l = rotulo(f, "Texto", txt, UDim2.fromScale(0.9, 0.92), UDim2.fromScale(0.05, 0.04), Enum.Font.Gotham, c(40, 30, 24))
			l.TextXAlignment, l.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
		end
		papel("Historia", Textos.LOBBY.historia, 0.04, 0.5)
		papel("Controles", Textos.LOBBY.controles, 0.58, 0.38)
	end)
	passo("outdoor", function()
		-- outdoor atrás dos ônibus com a capa (imagem enviada: Ids.imagens.capa); sem a imagem, um letreiro estilizado
		local m = modelo(pasta, "Outdoor")
		for _, x in ipairs({ -12, 12 }) do parte(m, "Poste", Vector3.new(1, 29, 1), CFrame.new(x, 14.5, -46), COR.poste, Enum.Material.Metal) end
		local p = parte(m, "Painel", Vector3.new(34, 19.5, 0.6), CFrame.new(0, 28, -46), COR.quadro, Enum.Material.Metal)
		local g = letreiro(p, Enum.NormalId.Back, 20)
		local capa = Ids.imagens and Ids.imagens.capa
		if capa and capa > 0 then
			local im = Instance.new("ImageLabel")
			im.Name, im.Size, im.Position, im.BackgroundTransparency, im.Image, im.ScaleType = "Capa", UDim2.fromScale(0.96, 0.94), UDim2.fromScale(0.02, 0.03), 1, string.format("rbxassetid://%.0f", capa), Enum.ScaleType.Crop
			im.Parent = g
		else
			rotulo(g, "Titulo", Textos.TITULO, UDim2.fromScale(0.9, 0.5), UDim2.fromScale(0.05, 0.2), Enum.Font.Creepster, COR.vermelho)
		end
		local hol = parte(m, "Holofote", Vector3.new(1.4, 0.8, 1.4), CFrame.new(0, 17.6, -44.6), COR.lampada, Enum.Material.Neon, { CanCollide = false })
		local s = Instance.new("SpotLight")
		s.Face, s.Angle, s.Range, s.Brightness, s.Color = Enum.NormalId.Top, 70, 22, 2.2, COR.lampada
		s.Parent = hol
	end)

	-- ===================== ônibus = salas
	H.salas = {}
	local function onibus(i, x)
		local z, T = Lobby.ONIBUS_Z, Lobby.ONIBUS
		local m = modelo(pasta, "Onibus" .. i)
		local base = CFrame.new(x, 0, z) * CFrame.Angles(0, 0, math.rad(i % 2 == 0 and 2.5 or -1.5)) -- tombado de leve: quebrado
		local function p(nome, tam, ofs, cor, mat, extra) return parte(m, nome, tam, base * CFrame.new(ofs), cor, mat or Enum.Material.Metal, extra) end
		local hz = T.Z / 2
		local tinta = i % 2 == 0 and COR.ferrugem or COR.amarelo
		p("Piso", Vector3.new(T.X, 0.8, T.Z), Vector3.new(0, 1.6, 0), COR.concreto, Enum.Material.DiamondPlate)
		for _, sx in ipairs({ -1, 1 }) do
			p("Lateral", Vector3.new(0.5, 3.4, T.Z), Vector3.new(sx * (T.X / 2 - 0.25), 3.7, 0), tinta, Enum.Material.CorrodedMetal)
			p("Janelas", Vector3.new(0.3, 2.6, T.Z - 1), Vector3.new(sx * (T.X / 2 - 0.25), 6.7, 0), COR.vidro, Enum.Material.Glass, { Transparency = 0.45 })
			p("Faixa", Vector3.new(0.55, 0.5, T.Z), Vector3.new(sx * (T.X / 2 - 0.25), 5.4, 0), COR.vermelho, Enum.Material.Metal)
		end
		p("Teto", Vector3.new(T.X, 0.6, T.Z), Vector3.new(0, 8.3, 0), tinta, Enum.Material.CorrodedMetal)
		p("NeveTeto", Vector3.new(T.X - 0.6, 0.5, T.Z - 0.6), Vector3.new(0, 8.85, 0), COR.neve, Enum.Material.Snow)
		p("Frente", Vector3.new(T.X, 3.4, 0.5), Vector3.new(0, 3.7, -hz + 0.25), tinta, Enum.Material.CorrodedMetal)
		p("Parabrisa", Vector3.new(T.X - 0.6, 2.6, 0.3), Vector3.new(0, 6.7, -hz + 0.25), COR.vidro, Enum.Material.Glass, { Transparency = 0.45 })
		-- traseira com a porta aberta (vão de 4 x 6)
		p("TraseiraE", Vector3.new(2.5, 6.6, 0.5), Vector3.new(-T.X / 2 + 1.25, 5.3, hz - 0.25), tinta, Enum.Material.CorrodedMetal)
		p("TraseiraD", Vector3.new(2.5, 6.6, 0.5), Vector3.new(T.X / 2 - 1.25, 5.3, hz - 0.25), tinta, Enum.Material.CorrodedMetal)
		p("TraseiraCima", Vector3.new(4, 0.9, 0.5), Vector3.new(0, 8.15, hz - 0.25), tinta, Enum.Material.CorrodedMetal)
		p("Degrau", Vector3.new(4, 0.6, 2), Vector3.new(0, 0.9, hz + 1), COR.concreto, Enum.Material.DiamondPlate)
		p("Porta", Vector3.new(0.3, 6, 2), Vector3.new(2.2, 5, hz + 1), COR.vidro, Enum.Material.Glass, { Transparency = 0.3 }) -- folha da porta aberta
		for k = -1, 1 do
			for _, sx in ipairs({ -1, 1 }) do p("Banco", Vector3.new(2.6, 1.2, 2), Vector3.new(sx * 2.6, 2.6, k * 6 - 2), COR.vermelho, Enum.Material.Fabric) end
		end
		for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			local furado = q[1] == 1 and q[2] == -1
			local w = parte(m, "Roda", Vector3.new(1.2, furado and 2.6 or 3.2, furado and 2.6 or 3.2),
				base * CFrame.new(q[1] * (T.X / 2 - 0.3), furado and 1.2 or 1.6, q[2] * (hz - 4)), COR.pneu, Enum.Material.Rubber, { Shape = Enum.PartType.Cylinder })
			w.CanCollide = false
		end
		p("Farol", Vector3.new(1.4, 0.8, 0.2), Vector3.new(-2.8, 3.4, -hz - 0.05), COR.apagada, Enum.Material.Glass)
		local farol = p("FarolAceso", Vector3.new(1.4, 0.8, 0.2), Vector3.new(2.8, 3.4, -hz - 0.05), COR.lampada, Enum.Material.Neon)
		luz(farol, COR.lampada, 0.6, 10)
		local teto = p("LuzInterna", Vector3.new(0.6, 0.2, 6), Vector3.new(0, 7.9, 0), c(200, 60, 50), Enum.Material.Neon, { CanCollide = false })
		luz(teto, c(220, 80, 60), 0.9, 14)
		-- zona interna (invisível, sem colisão): quem está aqui está na sala
		local zona = p("Zona", Vector3.new(T.X - 1.4, 6, T.Z - 2), Vector3.new(0, 5, -0.5), COR.neve, Enum.Material.SmoothPlastic,
			{ Transparency = 1, CanCollide = false, CanTouch = false, CanQuery = false })
		-- placa em cima (alta: a linha de visão do spawn passa por cima do telhado da plataforma): ÔNIBUS i, n/3 e a contagem
		local placa = parte(m, "Placa", Vector3.new(10, 4, 0.4), CFrame.new(x, 15, z + hz - 0.5), COR.quadro, Enum.Material.Metal)
		for _, dx in ipairs({ -3.5, 3.5 }) do parte(m, "HasteP", Vector3.new(0.3, 6, 0.3), CFrame.new(x + dx, 12, z + hz - 0.5), COR.poste, Enum.Material.Metal) end
		local g = letreiro(placa, Enum.NormalId.Back, 40)
		local fundo = Instance.new("Frame")
		fundo.Name, fundo.Size, fundo.BackgroundColor3, fundo.BorderSizePixel = "Fundo", UDim2.fromScale(1, 1), c(12, 14, 22), 0
		fundo.Parent = g
		local nome = rotulo(fundo, "Nome", string.format(Textos.LOBBY.onibus, i), UDim2.fromScale(0.94, 0.34), UDim2.fromScale(0.03, 0.04), Enum.Font.Creepster, COR.lampada)
		local cont = rotulo(fundo, "Contagem", "0/" .. CS.MAX, UDim2.fromScale(0.5, 0.34), UDim2.fromScale(0.25, 0.38), Enum.Font.GothamBold, COR.neve)
		local st = rotulo(fundo, "Status", Textos.LOBBY.aguardando, UDim2.fromScale(0.94, 0.22), UDim2.fromScale(0.03, 0.74), Enum.Font.Gotham, c(190, 220, 255))
		local saida = CFrame.new(x, 3, z + hz + 6) -- onde o botão Sair (e a sala cheia) deixa o jogador
		return { id = i, modelo = m, zona = zona, saida = saida, placa = { nome = nome, contagem = cont, status = st }, s = Salas.nova(i), ultimo = nil }
	end
	passo("onibus", function()
		for i, x in ipairs(Lobby.ONIBUS_X) do
			if i > CS.N then break end
			H.salas[i] = onibus(i, x)
		end
		diag.salas = #H.salas
	end)
	pasta.Parent = raiz

	-- ===================== jogadores e salas
	ctx.jogadores = function()
		local t = Players:GetPlayers()
		for _, f in ipairs(ctx.falsos) do table.insert(t, f) end
		return t
	end
	ctx.porId = function(uid)
		for _, p in ipairs(ctx.jogadores()) do if p.UserId == uid then return p end end
		return nil
	end
	local remotos = opts.remotos
	passo("remotos", function() remotos = remotos or require(RS.Shared.Remotes).criar(RS) end)
	H.remotos = remotos
	local function real(plr) return typeof(plr) == "Instance" end
	local function enviar(plr, ev) if real(plr) and remotos then remotos.Evento:FireClient(plr, ev) end end
	H.enviados = {} -- últimos eventos por UserId (testes e smoke leem daqui)
	local function mandar(plr, ev)
		H.enviados[plr.UserId] = ev
		enviar(plr, ev)
	end
	local function aviso(plr, chave) mandar(plr, { tipo = "aviso", chave = chave, texto = Textos.LOBBY.avisos[chave] or chave }) end
	H.salaDe = {} -- UserId -> sala
	local saiuEm = {}
	local function hrp(plr) return plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") end
	local function dentro(sala, pos)
		local o = sala.zona.CFrame:PointToObjectSpace(pos)
		local h = sala.zona.Size / 2
		return math.abs(o.X) <= h.X and math.abs(o.Y) <= h.Y and math.abs(o.Z) <= h.Z
	end
	local function porFora(plr, sala)
		local ch = plr.Character
		if ch then ch:PivotTo(sala.saida) end
	end

	--- placa e HUD de quem está na sala (só quando algo mudou; a contagem corre no cliente a partir de `fim`)
	local function publicar(sala, forcar)
		local s = sala.s
		local chave = s.estado .. "|" .. table.concat(s.ids, ",") .. "|" .. tostring(s.fim)
		if chave == sala.ultimo and not forcar then return end
		sala.ultimo = chave
		local nomes = {}
		for _, uid in ipairs(s.ids) do
			local p = ctx.porId(uid)
			table.insert(nomes, p and p.DisplayName or tostring(uid))
		end
		local res = Salas.resumo(s, CS)
		res.tipo, res.nomes = "sala", nomes
		for _, uid in ipairs(s.ids) do
			local p = ctx.porId(uid)
			if p then mandar(p, res) end
		end
	end
	local function placa(sala, agora)
		local s, L = sala.s, Textos.LOBBY
		sala.placa.contagem.Text = string.format("%d/%d", #s.ids, CS.MAX)
		if s.estado == "CONTANDO" then
			sala.placa.status.Text = string.format(L.partindo, math.max(0, math.ceil(s.fim - agora)))
		elseif s.estado == "TELEPORTANDO" then
			sala.placa.status.Text = L.viajando
		else
			sala.placa.status.Text = L.aguardando
		end
	end

	function H.entrar(plr, sala)
		local agora = ctx.agora()
		if H.salaDe[plr.UserId] then return false, "ja" end
		if (saiuEm[plr.UserId] or -1e9) + CS.REENTRAR > agora then return false, "espera" end
		local ok, motivo = Salas.entrar(sala.s, plr.UserId, agora, CS)
		if ok then
			H.salaDe[plr.UserId] = sala
			publicar(sala)
		end
		return ok, motivo
	end
	--- forcado = o servidor tirou (saiu do jogo); porBotao = levar para fora da porta
	function H.sair(plr, forcado, porBotao)
		local sala = H.salaDe[plr.UserId]
		if not sala then return false, "fora" end
		local ok, motivo = Salas.sair(sala.s, plr.UserId, forcado)
		if not ok then return false, motivo end
		H.salaDe[plr.UserId] = nil
		saiuEm[plr.UserId] = ctx.agora()
		if porBotao then porFora(plr, sala) end
		if not forcado then mandar(plr, { tipo = "sala", sala = nil }) end
		publicar(sala)
		return true
	end

	local function falhou(sala, motivo)
		diag.falhas += 1
		warn("[Lobby] viagem do ônibus " .. sala.id .. " falhou: " .. tostring(motivo))
		for _, uid in ipairs(sala.s.ids) do
			local p = ctx.porId(uid)
			if p then mandar(p, { tipo = "viagem_falhou", texto = Textos.LOBBY.avisos.falhou }) end
		end
		publicar(sala, true)
	end
	local function teleportar(sala, ids)
		local plrs = {}
		for _, uid in ipairs(ids) do
			local p = ctx.porId(uid)
			if p then table.insert(plrs, p) mandar(p, { tipo = "viagem", sala = sala.id }) end
		end
		diag.viagens += 1
		ctx.spawn(function()
			local ok, err = false, "sem viagem"
			if ctx.viagem then ok, err = ctx.viagem.paraPartida(plrs, Salas.dados(sala.s, ids)) end
			if not ok and Salas.falhou(sala.s, ctx.agora(), CS) then falhou(sala, err) end
		end)
	end

	--- 10 Hz: zonas dos ônibus, contagens, viagens
	function H.passo()
		local agora = ctx.agora()
		for _, plr in ipairs(ctx.jogadores()) do
			local h = hrp(plr)
			local atual = H.salaDe[plr.UserId]
			if h then
				local aqui = nil
				for _, sala in ipairs(H.salas) do if dentro(sala, h.Position) then aqui = sala break end end
				if atual and aqui ~= atual and atual.s.estado ~= "TELEPORTANDO" then
					H.sair(plr, false, false) -- saiu andando
				elseif aqui and not atual then
					local ok, motivo = H.entrar(plr, aqui)
					if not ok and (motivo == "cheia" or motivo == "travada") then
						porFora(plr, aqui)
						aviso(plr, motivo)
					end
				end
			end
		end
		for _, sala in ipairs(H.salas) do
			for _, ev in ipairs(Salas.passo(sala.s, agora, CS)) do
				if ev.tipo == "teleportar" then
					teleportar(sala, ev.ids)
				elseif ev.tipo == "falhou" then
					falhou(sala, "trava vencida")
				end
			end
			publicar(sala)
			placa(sala, agora)
		end
	end

	--- pedido do cliente (remoto Acao): só "sala_sair" no lobby; tipo e frequência validados
	local limite = {}
	function H.acao(plr, acao)
		if type(acao) ~= "string" then return false end
		local agora = ctx.agora()
		local l = limite[plr.UserId] or { t = agora, n = 0 }
		if agora - l.t > 1 then l.t, l.n = agora, 0 end
		l.n += 1
		limite[plr.UserId] = l
		if l.n > CS.LIMITE_ACOES then return false end
		if acao == "sala_sair" then
			local ok, motivo = H.sair(plr, false, true)
			if not ok and motivo == "travada" then aviso(plr, "travada_sair") end
			return ok
		elseif acao == "resumo" then
			local sala = H.salaDe[plr.UserId]
			if sala then publicar(sala, true) end
			return true
		end
		return false
	end

	ctx.viagem = opts.viagem
	passo("viagem", function()
		if not ctx.viagem then
			ctx.viagem = require(game:GetService("ServerStorage").Modules.Viagem).criar({ tentativas = CS.TENTATIVAS, espera = CS.ESPERA_TENTATIVA })
		end
		-- TeleportInitFailed: o Roblox desistiu depois de aceitar -> a sala volta com aviso
		local cx = ctx.viagem.aoFalhar and ctx.viagem.aoFalhar(function(plr, resultado)
			local sala = H.salaDe[plr.UserId]
			if sala and Salas.falhou(sala.s, ctx.agora(), CS) then falhou(sala, resultado) end
		end)
		if cx then table.insert(H.conexoes, cx) end
	end)
	passo("conexoes", function()
		if opts.teste then return end
		table.insert(H.conexoes, remotos.Acao.OnServerEvent:Connect(function(plr, acao)
			local ok, err = pcall(H.acao, plr, acao)
			if not ok then warn("[Lobby] Acao: " .. tostring(err)) end
		end))
		-- NOITE-MEDO: o lugar abre em primeira pessoa (StarterPlayer); no lobby a câmera é livre (ver os outros nos ônibus)
		local Camera = require(game:GetService("ReplicatedStorage").Shared.Camera)
		local function chegou(plr) plr:SetAttribute("Estado", "lobby") Camera.aplicar(plr, "LOBBY") end
		table.insert(H.conexoes, Players.PlayerAdded:Connect(chegou))
		for _, plr in ipairs(Players:GetPlayers()) do chegou(plr) end
		table.insert(H.conexoes, Players.PlayerRemoving:Connect(function(plr)
			pcall(H.sair, plr, true, false)
			limite[plr.UserId], saiuEm[plr.UserId] = nil, nil
		end))
	end)
	passo("laco", function()
		if opts.semLaco then return end
		local acum = 0
		table.insert(H.conexoes, game:GetService("RunService").Heartbeat:Connect(function(dt)
			acum += dt
			if acum < CS.TICK then return end
			acum = 0
			local ok, err = pcall(H.passo)
			if not ok and not H.erroLaco then
				H.erroLaco = true
				table.insert(diag.erros, "passo: " .. tostring(err))
				warn("[Lobby] passo: " .. tostring(err))
			end
		end))
	end)

	-- ===================== gancho de teste (jogadores FALSOS; o smoke real chama direto, na mesma VM)
	H.teste = {}
	function H.teste.falso(id, pos)
		local ch = Instance.new("Model")
		ch.Name = "FalsoLobby" .. id
		local h = Instance.new("Part")
		h.Name, h.Anchored, h.CanCollide, h.Size, h.CFrame = "HumanoidRootPart", true, false, Vector3.new(2, 2, 1), CFrame.new(pos)
		h.Parent = ch
		ch.PrimaryPart = h
		ch.Parent = pasta
		local f = { UserId = id, Name = "Falso" .. id, DisplayName = "Falso" .. id, Character = ch }
		table.insert(ctx.falsos, f)
		return f
	end
	function H.teste.porId(id) return ctx.porId(id) end
	function H.teste.dentroDo(i) return H.salas[i].zona.Position end
	function H.teste.mover(f, pos) f.Character:PivotTo(CFrame.new(pos)) end
	function H.teste.removerFalso(f)
		pcall(H.sair, f, true, false)
		local i = table.find(ctx.falsos, f)
		if i then table.remove(ctx.falsos, i) end
		f.Character:Destroy()
	end

	function H.diagnosticar()
		local n = 0
		for _, d in ipairs(pasta:GetDescendants()) do if d:IsA("BasePart") then n = n + 1 end end
		diag.partes = n
		return diag
	end
	function H.destruir()
		for _, cx in ipairs(H.conexoes) do cx:Disconnect() end
		table.clear(H.conexoes)
		pasta:Destroy()
	end
	H.diagnosticar()
	return H
end

return Lobby

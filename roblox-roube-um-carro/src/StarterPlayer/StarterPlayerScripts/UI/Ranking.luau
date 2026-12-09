-- Ranking (Story: ROUBE-E): painel com abas por estatística (leaderstats do servidor) e um placar SurfaceGui na
-- avenida, montado só no cliente numa pasta própria do workspace (o mapa do servidor fica intocado).
-- Abas: "Renda/s" e "Roubos" (o servidor publica hoje); "Dinheiro" aparece sozinha quando o servidor publicar.
local Players = game:GetService("Players")

local Ranking = {}

local ABAS = { { stat = "Renda/s", chave = "rk_renda", dinheiro = true }, { stat = "Dinheiro", chave = "rk_dinheiro", dinheiro = true },
	{ stat = "Roubos", chave = "rk_roubos" } }
local MEDALHAS = { Color3.fromRGB(255, 200, 40), Color3.fromRGB(200, 210, 225), Color3.fromRGB(215, 130, 70) }
Ranking.PLACAR = { pos = Vector3.new(28, 7.5, -60), tamanho = Vector3.new(0.6, 9, 14) } -- calçada leste, virado para a avenida

--- Lista ordenada { nome, valor, eu } da estatística.
function Ranking.dados(stat: string, eu)
	local t = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local ls = p:FindFirstChild("leaderstats")
		local v = ls and ls:FindFirstChild(stat)
		if v then table.insert(t, { nome = p.DisplayName or p.Name, valor = v.Value, eu = p == eu }) end
	end
	table.sort(t, function(a, b) if a.valor ~= b.valor then return a.valor > b.valor end return a.nome < b.nome end)
	return t
end

local function existe(stat)
	for _, p in ipairs(Players:GetPlayers()) do
		local ls = p:FindFirstChild("leaderstats")
		if ls and ls:FindFirstChild(stat) then return true end
	end
	return false
end

function Ranking.criar(ctx)
	local Tema, Fmt = ctx.Tema, ctx.Formato
	local C = Tema.COR
	local f, corpo = ctx.moldura("Ranking", ctx.t("tit_ranking"), C.ouro, 600, 290)
	local aba = 1
	local botoes = {}
	local desenhar
	for i, a in ipairs(ABAS) do
		botoes[i] = Tema.botao(corpo, { nome = "Aba_" .. i, texto = ctx.t(a.chave), cor = C.azul, size = UDim2.fromOffset(150, Tema.TOQUE),
			pos = UDim2.fromOffset((i - 1) * 158, 0), tamTexto = 14, aoClicar = function() aba = i desenhar() end })
	end
	local lista, atualizar = ctx.lista(corpo, { size = UDim2.fromOffset(572, 188), pos = UDim2.fromOffset(0, 52), altItem = 36, gap = 5 })
	local vazio = Tema.rotulo(corpo, { nome = "Vazio", texto = ctx.t("rk_vazio"), tam = 15, peso = "pesado", italico = true, cor = C.sub,
		size = UDim2.fromOffset(400, 40), pos = UDim2.fromOffset(86, 120) })

	local function linha(pai, i, it, w, alt, fmt)
		local row = Tema.novo("Frame", { Name = "Linha_" .. i, BackgroundColor3 = it.eu and C.azul or C.painel, BorderSizePixel = 0, LayoutOrder = i,
			Size = UDim2.fromOffset(w, alt), Position = UDim2.fromOffset(0, (i - 1) * (alt + 5)) }, pai)
		Tema.canto(row, 8)
		Tema.borda(row, MEDALHAS[i] or C.linha, 1.5)
		local m = Tema.novo("Frame", { Name = "Pos", BackgroundColor3 = MEDALHAS[i] or C.escuro, Size = UDim2.fromOffset(alt - 6, alt - 6),
			Position = UDim2.fromOffset(4, 3) }, row)
		Tema.canto(m, math.floor((alt - 6) / 2))
		Tema.rotulo(m, { texto = tostring(i), tam = math.floor(alt * 0.45), peso = "pesado", italico = true })
		Tema.rotulo(row, { nome = "Nome", texto = it.nome, tam = math.floor(alt * 0.42), peso = "pesado", italico = true, size = UDim2.new(0.6, -alt, 1, 0),
			pos = UDim2.fromOffset(alt + 6, 0), alinhar = Enum.TextXAlignment.Left })
		Tema.rotulo(row, { nome = "Valor", texto = fmt(it.valor), tam = math.floor(alt * 0.42), peso = "pesado", italico = true, cor = C.dinheiro,
			size = UDim2.new(0.4, -10, 1, 0), pos = UDim2.new(0.6, 0, 0, 0), alinhar = Enum.TextXAlignment.Right })
		return row
	end
	local function formato(a)
		if a.dinheiro then return function(v) return a.stat == "Renda/s" and ctx.t("por_seg", Fmt.dinheiro(v)) or Fmt.dinheiro(v) end end
		return function(v) return Fmt.numero(v) end
	end

	function desenhar()
		local k = 0
		for i, b in ipairs(botoes) do
			b.Visible = existe(ABAS[i].stat) or i == 1
			if b.Visible then b.Position = UDim2.fromOffset(k * 158, 0) k = k + 1 end
			b.BackgroundColor3 = i == aba and C.laranja or C.azul
			b:SetAttribute("Cor", b.BackgroundColor3)
		end
		for _, c in ipairs(lista:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		local a = ABAS[aba]
		local t = Ranking.dados(a.stat, ctx.jogador)
		for i, it in ipairs(t) do linha(lista, i, it, 562, 36, formato(a)) end
		atualizar(#t)
		vazio.Visible = #t == 0
	end
	Ranking.desenhar = desenhar
	ctx.registrarPainel("Ranking", { frame = f, w = 600, h = 290, aoAbrir = desenhar })

	-- placar na avenida (SurfaceGui), top 5 de renda/s
	local pasta = Tema.novo("Folder", { Name = "PlacarCliente" }, workspace)
	local P = Ranking.PLACAR
	local cf = CFrame.lookAt(P.pos, P.pos + Vector3.new(-1, 0, 0))
	local placa = Tema.novo("Part", { Name = "Placar", Anchored = true, CanCollide = false, CanQuery = false, Size = Vector3.new(P.tamanho.Z, P.tamanho.Y, P.tamanho.X),
		CFrame = cf, Color = C.painel, Material = Enum.Material.SmoothPlastic, CastShadow = false }, pasta)
	for i, dz in ipairs({ -5.5, 5.5 }) do
		Tema.novo("Part", { Name = "Poste" .. i, Anchored = true, CanCollide = true, Size = Vector3.new(0.8, P.pos.Y - P.tamanho.Y / 2 + 0.5, 0.8),
			CFrame = cf * CFrame.new(dz, -(P.tamanho.Y / 2) - (P.pos.Y - P.tamanho.Y / 2) / 2 + 0.25, 0.6), Color = Color3.fromRGB(60, 62, 78),
			Material = Enum.Material.Metal }, pasta)
	end
	local sg = Tema.novo("SurfaceGui", { Name = "Tela", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 40, LightInfluence = 0, MaxDistance = 160, Adornee = placa }, ctx.jogador:WaitForChild("PlayerGui"))
	Ranking.surface = sg
	local quadro = Tema.fundo(Tema.novo("Frame", { Name = "Quadro", Size = UDim2.fromScale(1, 1) }, sg), C.ouro, 24)
	Tema.fita(quadro, { nome = "Titulo", texto = ctx.t("placar_titulo"), cor = C.ouro, w = 380, h = 60, pos = UDim2.fromOffset(20, 18), tamTexto = 34 })
	Tema.xadrez(quadro, { nome = "Bandeira", cols = 8, linhas = 4, cel = 14, pos = UDim2.new(1, -140, 0, 26), fade = -1 })
	local linhasPlacar = Tema.novo("Frame", { Name = "Linhas", BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 100), Size = UDim2.new(1, -48, 1, -120) }, quadro)
	local acc = 0
	local function placar()
		for _, c in ipairs(linhasPlacar:GetChildren()) do c:Destroy() end
		local t = Ranking.dados("Renda/s", ctx.jogador)
		for i = 1, math.min(5, #t) do linha(linhasPlacar, i, t[i], 512, 46, formato(ABAS[1])) end
	end
	Ranking.placar = placar
	placar()
	ctx.aCada(function(dt)
		acc += dt
		if acc < 2 then return end
		acc = 0
		placar()
		if ctx.painel == "Ranking" then desenhar() end
	end)
end

return Ranking

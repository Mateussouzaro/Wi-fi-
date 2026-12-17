-- Wild Waters: mercado de peixe na doca (NPC peixeiro de Parts + barraca + ProximityPrompt) e a venda. Story: WILD-PESCA.
-- design/peixes-venda-raridade.md: vender um, selecionados ou tudo (protegendo favoritos e raros);
-- preço = Pesca.preco (base × peso/médio × raridade × bônus), SEMPRE calculado aqui (o cliente só manda uids).
-- Regras: favorito nunca é vendido (tirar a estrela antes); "Vender tudo" com proteger = true pula também raridade >=
-- Config.VENDA.PROTEGER_RARIDADE; com EXIGE_PEIXEIRO o jogador precisa estar a VENDA.DIST do peixeiro.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Pesca = require(RS.Shared.Pesca)
local Terreno = require(RS.Shared.Terreno)
local V = Config.VENDA
local Mercado = {}

local function nova(cls, pai, nome, props)
	local i = Instance.new(cls)
	i.Name = nome
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = pai
	return i
end
local function parte(pai, nome, tam, cf, cor, mat, forma)
	local p = nova("Part", pai, nome, { Size = tam, CFrame = cf, Color = cor, Material = mat or Enum.Material.SmoothPlastic,
		Anchored = true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
	if forma then p.Shape = forma end
	return p
end

--- Onde fica a barraca: em terra, a oeste do começo do deck (geometria da Doca). -> CFrame (chão, frente para +X/doca)
function Mercado.lugar(g)
	local x = g.x0 - Config.DOCA.LARGURA / 2 - 9
	local z = g.zTerra - 4
	local h = Terreno.coluna(x, z)
	return CFrame.new(x, math.max(h, g.topo - 0.3), z) * CFrame.Angles(0, -math.pi / 2, 0) -- frente (-Z local) para +X
end

--- Monta a barraca e o peixeiro em cf (chão). -> { model, prompt, posicao }
function Mercado.construir(pai, cf)
	local m = nova("Model", pai, "MercadoDePeixe")
	local MAD, MADE = Color3.fromRGB(128, 94, 62), Color3.fromRGB(84, 62, 44)
	-- barraca: tablado, balcão, gelo com peixes, postes, toldo listrado
	parte(m, "Tablado", Vector3.new(9, 0.4, 7), cf * CFrame.new(0, 0.2, 0.5), MAD, Enum.Material.WoodPlanks)
	local balcao = parte(m, "Balcao", Vector3.new(7, 2.4, 1.6), cf * CFrame.new(0, 1.6, -1.8), MAD, Enum.Material.Wood)
	parte(m, "Gelo", Vector3.new(6.4, 0.25, 1.3), cf * CFrame.new(0, 2.92, -1.8), Color3.fromRGB(214, 236, 244), Enum.Material.Ice)
	local cores = { Color3.fromRGB(150, 120, 70), Color3.fromRGB(196, 170, 150), Color3.fromRGB(110, 150, 90), Color3.fromRGB(230, 150, 130) }
	for i = 1, 4 do
		local p = parte(m, "PeixeGelo", Vector3.new(1.3, 0.3, 0.45), cf * CFrame.new(-2.4 + (i - 1) * 1.6, 3.15, -1.8) * CFrame.Angles(0, 0.25 * (i % 2 == 0 and 1 or -1), 0),
			cores[i], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		p.CanCollide = false
	end
	for _, x in ipairs({ -4.2, 4.2 }) do
		for _, z in ipairs({ -2.8, 3.6 }) do
			parte(m, "Poste", Vector3.new(0.3, 6.2, 0.3), cf * CFrame.new(x, 3.3, z), MADE, Enum.Material.Wood)
		end
	end
	for i = 0, 7 do
		local cor = i % 2 == 0 and Color3.fromRGB(196, 58, 52) or Color3.fromRGB(240, 232, 214)
		parte(m, "Toldo", Vector3.new(1.1, 0.12, 7.4), cf * CFrame.new(-3.85 + i * 1.1, 6.5, 0.4) * CFrame.Angles(math.rad(-8), 0, 0), cor, Enum.Material.Fabric)
	end
	local placa = parte(m, "Placa", Vector3.new(5, 1.1, 0.2), cf * CFrame.new(0, 7.2, -3.05), MADE, Enum.Material.Wood)
	-- WILD-TEMPO-ECONOMIA: lâmpada sob o toldo, acesa à noite (atributo LuzNoturna -> Modules/Tempo)
	local lamp = parte(m, "Lampada", Vector3.new(0.7, 0.45, 0.7), cf * CFrame.new(0, 6, -1.6), Color3.fromRGB(255, 214, 150), Enum.Material.Neon)
	lamp.CanCollide = false
	lamp:SetAttribute("LuzNoturna", true)
	local luzM = nova("PointLight", lamp, "Luz", { Color = Color3.fromRGB(255, 200, 140), Range = 18, Brightness = 1.6, Shadows = false })
	luzM:SetAttribute("LuzNoturna", true)
	local sg = nova("SurfaceGui", placa, "Texto", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 50, LightInfluence = 1 })
	nova("TextLabel", sg, "Rotulo", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "PEIXARIA",
		TextScaled = true, Font = Enum.Font.Merriweather, TextColor3 = Color3.fromRGB(245, 230, 200) })
	-- peixeiro (atrás do balcão, olhando para a frente)
	local npc = nova("Model", m, "Peixeiro")
	local pele, roupa, avental = Color3.fromRGB(214, 168, 130), Color3.fromRGB(52, 84, 112), Color3.fromRGB(236, 236, 230)
	local base = cf * CFrame.new(0, 0.4, 0.4)
	parte(npc, "PernaE", Vector3.new(0.9, 2, 0.9), base * CFrame.new(-0.5, 1, 0), Color3.fromRGB(46, 46, 52))
	parte(npc, "PernaD", Vector3.new(0.9, 2, 0.9), base * CFrame.new(0.5, 1, 0), Color3.fromRGB(46, 46, 52))
	local tronco = parte(npc, "Tronco", Vector3.new(2, 2, 1), base * CFrame.new(0, 3, 0), roupa)
	parte(npc, "Avental", Vector3.new(1.7, 2.6, 0.12), base * CFrame.new(0, 2.6, -0.56), avental)
	parte(npc, "BracoE", Vector3.new(0.9, 2, 0.9), base * CFrame.new(-1.45, 3, -0.3) * CFrame.Angles(math.rad(25), 0, 0), pele)
	parte(npc, "BracoD", Vector3.new(0.9, 2, 0.9), base * CFrame.new(1.45, 3, -0.3) * CFrame.Angles(math.rad(25), 0, 0), pele)
	local cabeca = parte(npc, "Cabeca", Vector3.new(1.2, 1.2, 1.2), base * CFrame.new(0, 4.6, 0), pele, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	parte(npc, "Chapeu", Vector3.new(0.5, 1.5, 1.5), base * CFrame.new(0, 5.25, 0) * CFrame.Angles(0, 0, math.pi / 2), avental,
		Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	parte(npc, "Bigode", Vector3.new(0.7, 0.15, 0.12), base * CFrame.new(0, 4.45, -0.6), Color3.fromRGB(70, 50, 36))
	for _, x in ipairs({ -0.25, 0.25 }) do
		parte(npc, "Olho", Vector3.new(0.14, 0.14, 0.06), base * CFrame.new(x, 4.75, -0.58), Color3.fromRGB(20, 20, 24))
	end
	npc.PrimaryPart = tronco
	local bb = nova("BillboardGui", cabeca, "Nome", { Size = UDim2.fromOffset(160, 40), StudsOffset = Vector3.new(0, 2.2, 0),
		AlwaysOnTop = false, MaxDistance = 60 })
	nova("TextLabel", bb, "Rotulo", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "Peixeiro",
		TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.4 })
	local att = nova("Attachment", balcao, "Prompt", { Position = Vector3.new(0, 1.6, 0) })
	local prompt = nova("ProximityPrompt", att, "VenderPeixes", { ActionText = "Vender peixes", ObjectText = "Peixeiro",
		HoldDuration = 0, MaxActivationDistance = V.DIST - 2, KeyboardKeyCode = Enum.KeyCode.E, RequiresLineOfSight = false })
	return { model = m, prompt = prompt, posicao = balcao.Position }
end

--- ctx = { PlayerData, posicao(plr), dados(plr), aviso(plr, chave, valor), lugar = Vector3 (balcão) } -> serviço
function Mercado.iniciar(ctx)
	local S = {}
	local PD = ctx.PlayerData

	local function perto(plr)
		if not V.EXIGE_PEIXEIRO then return true end
		local p = ctx.posicao(plr)
		return p ~= nil and ctx.lugar ~= nil and (p - ctx.lugar).Magnitude <= V.DIST
	end
	S.perto = perto

	local function vendaDe(plr, uids)
		local d = PD.get(plr)
		if not d then return false, "sem_dados" end
		if not perto(plr) then return false, "longe_peixeiro" end
		local total, n = 0, 0
		for _, uid in ipairs(uids) do
			local x = d.peixes[uid]
			if x and not x.f then
				local preco = Pesca.preco(PD.peixeDe(x))
				if preco and PD.tirarPeixe(plr, uid) then
					total += preco
					n += 1
				end
			end
		end
		if n == 0 then return false, "nada_vender" end
		PD.addDinheiro(plr, total)
		PD.contar(plr, "vendidos", n)
		PD.contar(plr, "ganhos", total)
		if ctx.dados then ctx.dados(plr) end
		return true, total, n
	end

	--- Vende um peixe (favorito recusado). -> ok, total | motivo
	function S.vender(plr, uid)
		local d = PD.get(plr)
		if type(uid) ~= "string" or not d or not d.peixes[uid] then return false, "nada_vender" end
		if d.peixes[uid].f then return false, "favorito" end
		return vendaDe(plr, { uid })
	end

	--- Vende os selecionados (favoritos pulados). uids = lista de strings (máx. INVENTARIO.MAX).
	function S.venderSel(plr, uids)
		if type(uids) ~= "table" then return false, "nada_vender" end
		local lista, visto = {}, {}
		for i, uid in ipairs(uids) do
			if i > Config.INVENTARIO.MAX then break end
			if type(uid) == "string" and not visto[uid] then
				visto[uid] = true
				table.insert(lista, uid)
			end
		end
		return vendaDe(plr, lista)
	end

	--- Vende tudo; proteger = pula favoritos e raridade >= PROTEGER_RARIDADE (padrão: a preferência salva).
	function S.venderTudo(plr, proteger)
		local d = PD.get(plr)
		if not d then return false, "sem_dados" end
		if type(proteger) == "boolean" then d.prefs.protegerRaros = proteger end
		proteger = d.prefs.protegerRaros
		local lista = {}
		for uid, x in pairs(d.peixes) do
			if not x.f and not (proteger and x.r >= V.PROTEGER_RARIDADE) then table.insert(lista, uid) end
		end
		return vendaDe(plr, lista)
	end

	--- Liga/desliga a estrela de favorito.
	function S.favorito(plr, uid)
		local d = PD.get(plr)
		local x = d and type(uid) == "string" and d.peixes[uid]
		if not x then return false end
		x.f = not x.f
		PD.contar(plr, "lances", 0) -- marca o save como mudado
		if ctx.dados then ctx.dados(plr) end
		return true, x.f
	end

	--- Remoto Mercado.
	function S.pedido(plr, acao, arg)
		local ok, a
		if acao == "vender" then ok, a = S.vender(plr, arg)
		elseif acao == "vender_sel" then ok, a = S.venderSel(plr, arg)
		elseif acao == "vender_tudo" then ok, a = S.venderTudo(plr, arg)
		elseif acao == "favorito" then return S.favorito(plr, arg)
		elseif acao == "estado" then
			if ctx.dados then ctx.dados(plr) end
			return true
		else return false end
		if ctx.aviso then
			if ok then ctx.aviso(plr, "vendido", a) else ctx.aviso(plr, a) end
		end
		return ok, a
	end

	return S
end

return Mercado

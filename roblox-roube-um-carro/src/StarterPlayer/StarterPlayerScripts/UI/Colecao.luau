-- Álbum de carros (G4b; Story: ROUBE-V2-G3; design/brief-v2.md §4 "Coleção"): os 36 carros por raridade, em
-- silhueta até entrar no álbum (entregue ou fundido). Cada raridade completa = +5% de renda permanente (teto
-- Config.COLECAO.TETO). Abas por raridade (Aba_1..Aba_8) com o progresso; botão 📖 no canto do HUD.
-- Dados: remoto Colecao() ao abrir, evento Loja (campo colecao) e ColecaoNova (aviso + atualiza).
local Colecao = {}

local W, H = 600, 290

function Colecao.criar(ctx)
	local Tema, Fmt, Cat, Config = ctx.Tema, ctx.Formato, ctx.CarCatalog, ctx.Config
	local C = Tema.COR
	local album = { modelos = {}, completas = {}, bonus = 0 }
	Colecao.album = album
	local aba = 1
	local f, corpo = ctx.moldura("Colecao", ctx.t("tit_colecao"), C.roxo, W, H)

	local abas = {}
	for r, rar in ipairs(Config.RARIDADES) do
		local b = Tema.botao(corpo, { nome = "Aba_" .. r, texto = "", cor = rar.cor, size = UDim2.fromOffset(66, Tema.TOQUE), tamTexto = 12,
			pos = UDim2.fromOffset((r - 1) * 72, 0), aoClicar = function()
				aba = r
				Colecao.desenhar()
			end })
		if rar.arcoIris then Tema.pintarRaridade(Config, b, r) end
		if rar.cor2 then b:SetAttribute("Cor", rar.cor) end
		abas[r] = b
	end
	local lBonus = Tema.rotulo(corpo, { nome = "Bonus", texto = "", tam = 12, peso = "pesado", italico = true, cor = C.dinheiro,
		size = UDim2.fromOffset(360, 18), pos = UDim2.fromOffset(0, 50), alinhar = Enum.TextXAlignment.Left })
	local _, lStatus = Tema.chip(corpo, { nome = "Status", size = UDim2.fromOffset(200, 22), pos = UDim2.new(1, 0, 0, 48), ancora = Vector2.new(1, 0),
		cor = C.escuro, borda = C.ouro, tam = 11, peso = "pesado", italico = true })
	local grade = Tema.novo("Frame", { Name = "Grade", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 76), Size = UDim2.fromOffset(572, 160) }, corpo)

	local function completa(r)
		if album.completas[r] then return true end
		for _, c in ipairs(Cat.daRaridade[r] or {}) do if not album.modelos[c.id] then return false end end
		return #(Cat.daRaridade[r] or {}) > 0
	end
	local function contar(r)
		local n = 0
		for _, c in ipairs(Cat.daRaridade[r] or {}) do if album.modelos[c.id] then n = n + 1 end end
		return n, #(Cat.daRaridade[r] or {})
	end

	function Colecao.desenhar()
		local nComp = 0
		for r in ipairs(Config.RARIDADES) do
			local n, total = contar(r)
			local ok = completa(r)
			if ok then nComp = nComp + 1 end
			Tema.textoBotao(abas[r], ok and "✔" or ctx.t("col_progresso", n, total))
			local esc = abas[r]:FindFirstChild("Escala")
			if esc then esc.Scale = (r == aba) and 1.08 or 1 end
			local st = abas[r]:FindFirstChildOfClass("UIStroke")
			if st then st.Color = (r == aba) and C.texto or C.escuro end
		end
		local bonus = math.min(nComp * Config.COLECAO.BONUS_POR_RARIDADE, Config.COLECAO.TETO)
		lBonus.Text = ctx.t("col_bonus", math.floor(bonus * 100 + 0.5), math.floor(Config.COLECAO.TETO * 100 + 0.5))
		lStatus.Text = completa(aba) and ctx.t("col_completa") or ctx.t("col_falta")
		for _, c in ipairs(grade:GetChildren()) do c:Destroy() end
		local lista = Cat.daRaridade[aba] or {}
		local rar = Config.RARIDADES[aba]
		local larg = math.min(76, math.floor((572 - 6 * math.max(0, #lista - 1)) / math.max(1, #lista)))
		local x0 = (572 - (#lista * larg + 6 * math.max(0, #lista - 1))) / 2
		for i, def in ipairs(lista) do
			local tem = album.modelos[def.id] == true
			local cel = Tema.novo("Frame", { Name = "Carro_" .. def.id, BackgroundColor3 = tem and C.painel or C.escuro, BorderSizePixel = 0,
				Position = UDim2.fromOffset(x0 + (i - 1) * (larg + 6), 0), Size = UDim2.fromOffset(larg, 156) }, grade)
			Tema.canto(cel, 10)
			Tema.borda(cel, tem and (rar.cor2 or rar.cor) or C.linha, 2)
			local sombra = tem and def or { categoria = def.categoria, cores = { principal = Color3.fromRGB(28, 32, 52), detalhe = Color3.fromRGB(18, 20, 36) } }
			Tema.miniCarro(cel, sombra, larg - 8, UDim2.new(0.5, 0, 0, 24), Vector2.new(0.5, 0))
			Tema.rotulo(cel, { nome = "Nome", texto = tem and def.nome or ctx.t("col_oculto"), tam = 10, peso = "pesado", italico = true, quebra = true,
				cor = tem and C.texto or C.sub, size = UDim2.new(1, -6, 0, 28), pos = UDim2.fromOffset(3, 76) })
			if tem then
				Tema.rotulo(cel, { nome = "Renda", texto = ctx.t("lj_renda", Fmt.dinheiro(ctx.Economia.renda(def))), tam = 10, peso = "pesado", italico = true,
					cor = C.dinheiro, size = UDim2.new(1, -6, 0, 16), pos = UDim2.fromOffset(3, 108) })
				Tema.rotulo(cel, { nome = "Marca", texto = "✔", tam = 14, peso = "pesado", cor = C.verde, size = UDim2.fromOffset(18, 18), pos = UDim2.new(1, -20, 0, 2) })
			end
		end
	end

	local function receber(a)
		if type(a) ~= "table" then return end
		album.modelos = type(a.modelos) == "table" and a.modelos or album.modelos
		album.completas = type(a.completas) == "table" and a.completas or album.completas
		album.bonus = a.bonus or album.bonus
		if ctx.painel == "Colecao" then Colecao.desenhar() end
	end
	Colecao.receber = receber
	ctx.registrarPainel("Colecao", { frame = f, w = W, h = H, aoAbrir = function()
		-- sem dado do servidor ainda: o que está na base já conta
		for _, c in pairs(ctx.dados.carros or {}) do if type(c) == "table" and c.id then album.modelos[c.id] = album.modelos[c.id] or true end end
		Colecao.desenhar()
		ctx.chamar("Colecao", {}, function(ok, a) if ok then receber(a) end end)
	end })
	ctx.aoMudar(function(o) if o == "loja" and type(ctx.loja) == "table" then receber(ctx.loja.colecao) end end)
	local rem = ctx.remotos
	if rem.ColecaoNova then
		rem.ColecaoNova.OnClientEvent:Connect(function(n)
			if type(n) ~= "table" then return end
			local def = Cat.get(n.carroId)
			if def then
				album.modelos[def.id] = true
				ctx.notificar(ctx.t("col_novo", def.nome), "sucesso")
			end
			if n.raridadeCompleta and Config.RARIDADES[n.raridadeCompleta] then
				album.completas[n.raridadeCompleta] = true
				ctx.notificar(ctx.t("col_rar_completa", Config.RARIDADES[n.raridadeCompleta].nome), "raro")
				ctx.som("uau")
			end
			if ctx.painel == "Colecao" then Colecao.desenhar() end
		end)
	end

	-- botão 📖 no HUD (canto de cima, ao lado do ranking); some com painel/menu aberto, como o resto do HUD
	local hud = ctx.modulos.HUD and ctx.modulos.HUD.tela
	local raiz = hud and hud:FindFirstChild("Raiz")
	if raiz then
		local b = Tema.botao(raiz, { nome = "Album", texto = "📖", cor = C.roxo, size = UDim2.fromOffset(Tema.TOQUE, 44), tamTexto = 22,
			pos = UDim2.new(1, -62, 0, 5), ancora = Vector2.new(1, 0), aoClicar = function() ctx.alternar("Colecao") end })
		Colecao.botao = b
		local function vis() b.Visible = ctx.painel == nil and not ctx.menuAberto end
		ctx.aoMudar(vis)
		vis()
	end
	Colecao.desenhar()
end

return Colecao

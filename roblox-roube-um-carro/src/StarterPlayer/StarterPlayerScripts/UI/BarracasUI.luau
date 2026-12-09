-- Painéis das barracas da praça (G4b; Story: ROUBE-V2-G3; design/brief-v2.md §4). Um painel por barraca
-- ("Barraca_<id>", 600 × 290 px de projeto, celular deitado primeiro): Vender, Fusão, Rastros, Boosts, Lanches,
-- Pinturas e Robux. Abre pelo evento BarracaAbrir (o servidor viu o jogador no tapete/prompt), fecha no X e ao se
-- afastar mais que Config.LOJA.RAIO_SAIR. Venda e fusão pedem confirmação; a fusão tem animação e revelação.
-- O cliente só PEDE (remotos Barraca/Fusao); preços mostrados são as mesmas contas do servidor (Shared/Economia).
-- Todo texto vem de Shared/Textos (chaves lj_*). Sem imagens: carros desenhados com Tema.miniCarro.
local BarracasUI = {}

BarracasUI.IDS = { "vender", "fusao", "rastros", "bonus", "lanches", "pinturas", "robux" }
local ICONES = { vender = "💰", fusao = "✨", rastros = "💨", bonus = "⚡", lanches = "🍦", pinturas = "🎨", robux = "💎" }
local ICONE_BOOST = { velocidade = "👟", ima = "🧲", renda2x = "💸" }
local ICONE_LANCHE = { pastel = "🥟", acai = "🍇", cachorro_quente = "🌭", sorvete = "🍦" }
local ORDEM_BOOST = { "velocidade", "ima", "renda2x" }
local ORDEM_LANCHE = { "pastel", "acai", "cachorro_quente", "sorvete" }
local W, H = 600, 290

function BarracasUI.criar(ctx)
	local Tema, Fmt, Cat, Eco, Config = ctx.Tema, ctx.Formato, ctx.CarCatalog, ctx.Economia, ctx.Config
	local C = Tema.COR
	--- Efeito no mundo, em volta do jogador local (ROUBE-BONITO-FX, UI/Efeitos): "venda" = chuva de dinheiro e "+$";
	--- "fusao" = vórtice na cor da raridade nova (valor = raridade).
	function BarracasUI.efeito(tipo: string, valor)
		local FX = ctx.modulos.Efeitos
		local ch = ctx.jogador.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if not (FX and hrp) then return end
		local pos = hrp.Position + hrp.CFrame.LookVector * 4
		if tipo == "venda" then
			FX.moedas(pos, Config.FX.VENDA_MOEDAS)
			FX.anel(pos - Vector3.new(0, 2.6, 0), C.dinheiro, 10, 0.5)
			if type(valor) == "number" then FX.texto3D(pos + Vector3.new(0, 4, 0), ctx.t("fx_vendido", Fmt.dinheiro(valor)), C.dinheiro, 1.8) end
			FX.flash(C.dinheiro, 0.75, 0.3)
		elseif tipo == "fusao" then
			local rar = Config.RARIDADES[valor] or Config.RARIDADES[1]
			FX.vortice(pos, rar.cor2 or rar.cor)
		end
	end
	local COR = { vender = C.verde, fusao = C.roxo, rastros = C.ciano, bonus = C.laranja, lanches = C.rosa, pinturas = C.azul, robux = C.verde }
	ctx.loja = ctx.loja or { rastros = {}, rastroAtivo = "", pinturas = {}, boosts = {}, lanche = "", lancheAte = 0, precos = {}, passes = {} }
	local P = {}
	BarracasUI.paineis = P

	-- ------------------------------------------------------------- peças comuns
	local function cartao(pai, nome, ordem, borda)
		local f = Tema.novo("Frame", { Name = nome, BackgroundColor3 = C.painel, BorderSizePixel = 0, LayoutOrder = ordem or 0 }, pai)
		Tema.canto(f, 10)
		Tema.borda(f, borda or C.linha, 2)
		return f
	end
	local function limpar(pai)
		for _, c in ipairs(pai:GetChildren()) do if c:IsA("Frame") or c:IsA("TextButton") then c:Destroy() end end
	end
	local function dinheiro() return ctx.dados.dinheiro or 0 end
	local function renda() return (ctx.loja and ctx.loja.renda) or ctx.dados.rendaPorSeg or 0 end
	local function preco(b, custo)
		Tema.textoBotao(b, Fmt.dinheiro(custo))
		Tema.desabilitar(b, dinheiro() < custo)
	end
	local function semDinheiro() ctx.erro("sem_dinheiro") end
	--- Compra na barraca: chama o remoto e pisca o botão (o estado novo chega pelo evento Loja/Estado).
	local function pedir(bt, barraca, item, extra)
		local args = { barraca, item }
		if extra then table.insert(args, extra) end
		ctx.chamar("Barraca", args, function(ok)
			if bt and bt.Parent then Tema.piscar(bt, ok and C.verde or C.vermelho) end
			if ok then ctx.som("compra") end
		end)
	end

	--- Janela de confirmação por cima do painel (criada na hora, some no SIM/NÃO).
	local function confirmar(painel, texto, cor, sim)
		local velho = painel:FindFirstChild("Confirmar")
		if velho then velho:Destroy() end
		local o = Tema.novo("Frame", { Name = "Confirmar", BackgroundColor3 = C.escuro, BackgroundTransparency = 0.35, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1), ZIndex = 5 }, painel)
		Tema.canto(o, 14)
		local caixa = Tema.novo("Frame", { Name = "Caixa", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
			Size = UDim2.fromOffset(360, 150), ZIndex = 6 }, o)
		Tema.fundo(caixa, cor, 14)
		Tema.rotulo(caixa, { nome = "Texto", texto = texto, tam = 17, peso = "pesado", italico = true, quebra = true, z = 7,
			size = UDim2.new(1, -24, 0, 64), pos = UDim2.fromOffset(12, 12) })
		Tema.botao(caixa, { nome = "Sim", texto = ctx.t("lj_sim"), cor = C.verde, size = UDim2.fromOffset(150, Tema.TOQUE), z = 7,
			pos = UDim2.new(0.5, -6, 1, -14), ancora = Vector2.new(1, 1), tamTexto = 18,
			aoClicar = function() o:Destroy() sim() end })
		Tema.botao(caixa, { nome = "Nao", texto = ctx.t("lj_nao"), cor = C.vermelho, size = UDim2.fromOffset(150, Tema.TOQUE), z = 7,
			pos = UDim2.new(0.5, 6, 1, -14), ancora = Vector2.new(0, 1), tamTexto = 18, aoClicar = function() o:Destroy() end })
		if Tema.MOVIMENTO then
			local sc = Tema.novo("UIScale", { Name = "Escala", Scale = 0.85 }, caixa)
			Tema.animar(sc, 0.12, { Scale = 1 })
		end
		return o
	end
	BarracasUI.confirmar = confirmar

	--- Faixa de raridade + carro desenhado + nome (cartões de carro).
	local function carroNoCartao(card, def, larguraCarro, yNome, compacto)
		local rar = Config.RARIDADES[def.raridade]
		local faixa = Tema.novo("Frame", { Name = "Raridade", Size = UDim2.new(1, 0, 0, 18), BorderSizePixel = 0 }, card)
		Tema.canto(faixa, 8)
		Tema.pintarRaridade(Config, faixa, def.raridade)
		Tema.rotulo(faixa, { texto = Fmt.maiusculas(rar.nome), tam = 10, peso = "pesado", italico = true })
		Tema.miniCarro(card, def, larguraCarro, UDim2.new(0.5, 0, 0, 20), Vector2.new(0.5, 0))
		Tema.rotulo(card, { nome = "Nome", texto = def.nome, tam = compacto and 10 or 11, peso = "pesado", italico = true, quebra = compacto,
			size = UDim2.new(1, -6, 0, compacto and 28 or 16), pos = UDim2.fromOffset(3, yNome) })
	end

	--- Carros do jogador (ctx.dados.carros) com def, ordenados.
	local function meusCarros(ordem)
		local t = {}
		for uid, c in pairs(ctx.dados.carros or {}) do
			local def = Cat.get(c.id)
			if def then table.insert(t, { uid = uid, def = def, vaga = c.vaga or 0, valor = Eco.venda(def) }) end
		end
		table.sort(t, ordem or function(a, b)
			if a.valor ~= b.valor then return a.valor > b.valor end
			return a.uid < b.uid
		end)
		return t
	end

	-- ------------------------------------------------------------- painéis
	local function novoPainel(id, sub)
		sub = sub or {}
		local f, corpo = ctx.moldura("Barraca_" .. id, ctx.t("lj_tit_" .. id), COR[id], W, H)
		sub = Tema.rotulo(corpo, { nome = "Sub", texto = ctx.t("lj_sub_" .. id), tam = sub.tam or 12, peso = "medio", cor = C.sub, contorno = false,
			quebra = sub.quebra, size = sub.size or UDim2.fromOffset(380, 18), pos = sub.pos, alinhar = Enum.TextXAlignment.Left })
		P[id] = { frame = f, corpo = corpo, sub = sub }
		return P[id]
	end

	-- VENDER -------------------------------------------------------
	do
		local p = novoPainel("vender")
		local lista, atualizar = ctx.lista(p.corpo, { nome = "Lista", size = UDim2.fromOffset(572, 214), pos = UDim2.fromOffset(0, 24),
			celula = UDim2.fromOffset(134, 128), largura = 566 })
		local vazio = Tema.rotulo(p.corpo, { nome = "Vazio", texto = ctx.t("lj_sem_carros"), tam = 15, peso = "pesado", italico = true, quebra = true,
			cor = C.sub, size = UDim2.fromOffset(420, 60), pos = UDim2.fromOffset(76, 100) })
		local function vender(def, uid, valor)
			confirmar(p.frame, ctx.t("lj_conf_vender", def.nome, Fmt.dinheiro(valor)), C.verde, function()
				ctx.chamar("Barraca", { "vender", uid }, function(ok, v)
					if ok then
						ctx.notificar(ctx.t("lj_vendeu", def.nome, Fmt.dinheiro(type(v) == "number" and v or valor)), "dinheiro")
						ctx.som("moedas")
						BarracasUI.efeito("venda", type(v) == "number" and v or valor) -- ROUBE-BONITO-FX
					end
				end)
			end)
		end
		function p.desenhar()
			limpar(lista)
			local itens = meusCarros()
			local carregado = ctx.jogador:GetAttribute("Carregando")
			local defC = type(carregado) == "string" and carregado ~= "" and Cat.get(carregado) or nil
			if defC then table.insert(itens, 1, { uid = "carregado", def = defC, valor = Eco.venda(defC), costas = true }) end
			for i, it in ipairs(itens) do
				local rar = Config.RARIDADES[it.def.raridade]
				local card = cartao(lista, "Carro_" .. i, i, it.costas and C.ouro or (rar.cor2 or rar.cor))
				carroNoCartao(card, it.def, 70, 60)
				if it.costas then
					Tema.rotulo(card, { nome = "Costas", texto = ctx.t("lj_carregado", ""), tam = 10, cor = C.ouro, peso = "pesado",
						size = UDim2.fromOffset(80, 14), pos = UDim2.fromOffset(4, 21), alinhar = Enum.TextXAlignment.Left })
				end
				Tema.botao(card, { nome = "Vender", texto = ctx.t("lj_vender_por", Fmt.dinheiro(it.valor)), cor = C.verde, tamTexto = 12,
					size = UDim2.new(1, -10, 0, Tema.TOQUE), pos = UDim2.new(0.5, 0, 1, -5), ancora = Vector2.new(0.5, 1),
					aoClicar = function() vender(it.def, it.uid, it.valor) end })
			end
			atualizar(#itens)
			vazio.Visible = #itens == 0
		end
	end

	-- FUSÃO --------------------------------------------------------
	do
		local p = novoPainel("fusao", { size = UDim2.fromOffset(296, 18), tam = 11, quebra = true })
		local sel = {} -- uids escolhidos (até 3)
		BarracasUI.selecaoFusao = sel
		local esquerda = Tema.novo("Frame", { Name = "Esquerda", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 24), Size = UDim2.fromOffset(300, 216) }, p.corpo)
		local slots = {}
		for i = 1, 3 do
			local s = cartao(esquerda, "Slot" .. i, i, C.roxo)
			s.Position = UDim2.fromOffset((i - 1) * 70, 4)
			s.Size = UDim2.fromOffset(64, 64)
			Tema.rotulo(s, { nome = "Mais", texto = "+", tam = 30, peso = "pesado", cor = C.sub })
			slots[i] = s
		end
		Tema.rotulo(esquerda, { nome = "Seta", texto = "➜", tam = 22, peso = "pesado", cor = C.ouro, size = UDim2.fromOffset(20, 64), pos = UDim2.fromOffset(208, 4) })
		local res = cartao(esquerda, "Resultado", 4, C.ouro)
		res.Position, res.Size = UDim2.fromOffset(232, 4), UDim2.fromOffset(64, 64)
		local lRes = Tema.rotulo(res, { nome = "Interrogacao", texto = "?", tam = 34, peso = "pesado", italico = true })
		local lInfo = Tema.rotulo(esquerda, { nome = "Info", texto = "", tam = 13, peso = "pesado", italico = true, size = UDim2.fromOffset(296, 20),
			pos = UDim2.fromOffset(0, 80), alinhar = Enum.TextXAlignment.Left })
		local lTaxa = Tema.rotulo(esquerda, { nome = "Taxa", texto = "", tam = 13, peso = "pesado", italico = true, cor = C.dinheiro,
			size = UDim2.fromOffset(296, 20), pos = UDim2.fromOffset(0, 102), alinhar = Enum.TextXAlignment.Left })
		local lista, atualizar = ctx.lista(p.corpo, { nome = "Lista", size = UDim2.fromOffset(266, 240), pos = UDim2.fromOffset(306, 0),
			celula = UDim2.fromOffset(80, 96), largura = 258, gap = 6 })
		local bFundir
		local function raridadeSel()
			for _, uid in ipairs(sel) do
				local c = (ctx.dados.carros or {})[uid]
				local def = c and Cat.get(c.id)
				if def then return def.raridade end
			end
			return nil
		end
		local desenhar
		local function revelar(r) -- r = { uid, carroId, raridade }
			local def = type(r) == "table" and Cat.get(r.carroId)
			if not def then return end
			BarracasUI.revelar(p.frame, def, false)
		end
		local function fundir()
			if #sel < 3 then ctx.erro("escolha_tres") return end
			local r = raridadeSel()
			local rNovo = r and Eco.fusaoResultado(r)
			if not rNovo then ctx.erro("nao_funde") return end
			local taxa = Eco.taxaFusao(rNovo)
			local u = { sel[1], sel[2], sel[3] }
			confirmar(p.frame, ctx.t("lj_conf_fusao", Config.RARIDADES[r].nome, Fmt.dinheiro(taxa)), C.roxo, function()
				ctx.chamar("Fusao", u, function(ok, res)
					if ok then
						table.clear(sel)
						ctx.som("uau")
						BarracasUI.efeito("fusao", rNovo) -- ROUBE-BONITO-FX
						revelar(res)
						desenhar()
					end
				end)
			end)
		end
		Tema.botao(esquerda, { nome = "Limpar", texto = ctx.t("lj_limpar"), cor = C.vermelho, size = UDim2.fromOffset(80, Tema.TOQUE), tamTexto = 13,
			pos = UDim2.fromOffset(0, 168), aoClicar = function()
				if #sel == 0 then ctx.erro("escolha_carro") return end
				table.clear(sel)
				desenhar()
			end })
		Tema.botao(esquerda, { nome = "Auto", texto = ctx.t("lj_auto"), cor = C.azul, size = UDim2.fromOffset(80, Tema.TOQUE), tamTexto = 13,
			pos = UDim2.fromOffset(86, 168), aoClicar = function()
				local por = {}
				for _, it in ipairs(meusCarros(function(a, b) if a.valor ~= b.valor then return a.valor < b.valor end return a.uid < b.uid end)) do
					local r = it.def.raridade
					if Eco.fusaoResultado(r) then
						por[r] = por[r] or {}
						table.insert(por[r], it.uid)
					end
				end
				for r = 1, #Config.RARIDADES do
					if por[r] and #por[r] >= 3 then
						table.clear(sel)
						for i = 1, 3 do sel[i] = por[r][i] end
						desenhar()
						return
					end
				end
				ctx.erro("escolha_tres")
			end })
		bFundir = Tema.botao(esquerda, { nome = "Fundir", texto = "", cor = C.roxo, size = UDim2.fromOffset(128, Tema.TOQUE), tamTexto = 13,
			pos = UDim2.fromOffset(172, 168), aoClicar = fundir, aoBloqueado = function()
				if #sel < 3 then ctx.erro("escolha_tres") else semDinheiro() end
			end })
		function desenhar()
			local carros = ctx.dados.carros or {}
			for i = #sel, 1, -1 do if not carros[sel[i]] then table.remove(sel, i) end end
			local r = raridadeSel()
			for i, s in ipairs(slots) do
				for _, c in ipairs(s:GetChildren()) do if c.Name == "MiniCarro" then c:Destroy() end end
				local c = sel[i] and carros[sel[i]]
				local def = c and Cat.get(c.id)
				s.Mais.Visible = def == nil
				if def then Tema.miniCarro(s, def, 56, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)) end
			end
			local rNovo = r and Eco.fusaoResultado(r)
			Tema.pintarRaridade(Config, res, rNovo or 1)
			if not rNovo then res.BackgroundColor3 = C.painel end
			lRes.Text = "?"
			if rNovo then
				local taxa = Eco.taxaFusao(rNovo)
				lInfo.Text = ctx.t("lj_resultado", Config.RARIDADES[rNovo].nome)
				lTaxa.Text = ctx.t("lj_taxa", Fmt.dinheiro(taxa))
				Tema.textoBotao(bFundir, ctx.t("lj_fundir", Fmt.dinheiro(taxa)))
				Tema.desabilitar(bFundir, #sel < 3 or dinheiro() < taxa)
			else
				lInfo.Text = ctx.t("escolha_tres")
				lTaxa.Text = ctx.t("lj_slots", #sel)
				Tema.textoBotao(bFundir, ctx.t("lj_fundir_vazio"))
				Tema.desabilitar(bFundir, true)
			end
			limpar(lista)
			local itens = meusCarros(function(a, b)
				if a.def.raridade ~= b.def.raridade then return a.def.raridade < b.def.raridade end
				if a.def.id ~= b.def.id then return a.def.id < b.def.id end
				return a.uid < b.uid
			end)
			local n = 0
			for _, it in ipairs(itens) do
				if Eco.fusaoResultado(it.def.raridade) then
					n = n + 1
					local escolhido = table.find(sel, it.uid) ~= nil
					local rar = Config.RARIDADES[it.def.raridade]
					local b = Tema.botao(lista, { nome = "Carro_" .. n, texto = "", cor = escolhido and C.roxo or C.painel, ordem = n, size = UDim2.fromOffset(80, 96),
						aoClicar = function()
							local k = table.find(sel, it.uid)
							local rAgora = raridadeSel() -- a seleção muda entre um desenho e o toque
							if k then table.remove(sel, k)
							elseif rAgora and it.def.raridade ~= rAgora then ctx.erro("raridade_diferente") return
							elseif #sel >= 3 then sel[3] = it.uid
							else table.insert(sel, it.uid) end
							desenhar()
						end })
					b.Texto.Visible = false
					Tema.borda(b, rar.cor2 or rar.cor, 2)
					carroNoCartao(b, it.def, 60, 58, true)
					if escolhido then
						Tema.rotulo(b, { nome = "Marca", texto = "✔", tam = 16, peso = "pesado", cor = C.verde, size = UDim2.fromOffset(18, 18), pos = UDim2.new(1, -20, 0, 20) })
					end
				end
			end
			atualizar(n)
		end
		p.desenhar = desenhar
	end

	--- Revelação da fusão: os 3 se juntam, flash na cor da raridade e o carro novo aparece. imediato = sem animação.
	function BarracasUI.revelar(painel, def, imediato)
		local velho = painel:FindFirstChild("Revelacao")
		if velho then velho:Destroy() end
		local rar = Config.RARIDADES[def.raridade]
		local o = Tema.novo("Frame", { Name = "Revelacao", BackgroundColor3 = C.escuro, BackgroundTransparency = 0.04, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1), ZIndex = 8, ClipsDescendants = true }, painel)
		Tema.canto(o, 14)
		local raios = Tema.novo("Frame", { Name = "Raios", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(260, 260), Rotation = 0, ZIndex = 8 }, o)
		for k = 0, 5 do
			local r = Tema.novo("Frame", { Name = "Raio" .. k, BackgroundColor3 = rar.cor2 or rar.cor, BackgroundTransparency = 0.55, BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 250), Rotation = k * 30, ZIndex = 8 }, raios)
			Tema.canto(r, 7)
		end
		local flash = Tema.novo("Frame", { Name = "Flash", BackgroundColor3 = rar.cor2 or rar.cor, BackgroundTransparency = imediato and 1 or 0,
			BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, o)
		Tema.canto(flash, 14)
		Tema.fita(o, { nome = "Titulo", texto = ctx.t("lj_fusao_nova"), cor = rar.cor, w = 260, h = 34, pos = UDim2.new(0.5, -130, 0, 14), tamTexto = 20, z = 10 })
		local carro = Tema.novo("Frame", { Name = "Carro", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(170, 100), ZIndex = 10 }, o)
		Tema.miniCarro(carro, def, 170, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		local sc = Tema.novo("UIScale", { Name = "Escala", Scale = imediato and 1 or 0.2 }, carro)
		local chip = Tema.novo("Frame", { Name = "RaridadeNova", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.62, 0),
			Size = UDim2.fromOffset(170, 24), BorderSizePixel = 0, ZIndex = 10 }, o)
		Tema.canto(chip, 8)
		Tema.pintarRaridade(Config, chip, def.raridade)
		Tema.rotulo(chip, { texto = Fmt.maiusculas(rar.nome), tam = 13, peso = "pesado", italico = true, z = 10 })
		Tema.rotulo(o, { nome = "Nome", texto = ctx.t("lj_fusao_ok", def.nome), tam = 18, peso = "pesado", italico = true, z = 10,
			size = UDim2.fromOffset(420, 26), pos = UDim2.new(0.5, -210, 0.62, 28) })
		Tema.botao(o, { nome = "Legal", texto = ctx.t("lj_legal"), cor = C.verde, size = UDim2.fromOffset(160, Tema.TOQUE), z = 10,
			pos = UDim2.new(0.5, 0, 1, -10), ancora = Vector2.new(0.5, 1), tamTexto = 18, aoClicar = function() o:Destroy() end })
		if not imediato and Tema.MOVIMENTO then
			Tema.animar(flash, 0.6, { BackgroundTransparency = 1 })
			Tema.animar(sc, 0.45, { Scale = 1 })
			BarracasUI.raios = raios -- girados pelo relógio da interface (ctx.aCada)
		else
			flash.BackgroundTransparency = 1
			sc.Scale = 1
		end
		return o
	end

	-- RASTROS ------------------------------------------------------
	do
		local p = novoPainel("rastros")
		Tema.botao(p.corpo, { nome = "Tirar", texto = ctx.t("lj_tirar"), cor = C.cinza, size = UDim2.fromOffset(160, Tema.TOQUE), tamTexto = 13,
			pos = UDim2.new(1, 0, 0, 0), ancora = Vector2.new(1, 0), aoClicar = function(bt)
				if (ctx.loja.rastroAtivo or "") == "" then ctx.erro("sem_rastro") return end
				pedir(bt, "rastros", "nenhum")
			end })
		local lista, atualizar = ctx.lista(p.corpo, { nome = "Lista", size = UDim2.fromOffset(572, 190), pos = UDim2.fromOffset(0, 50),
			celula = UDim2.fromOffset(134, 88), largura = 566 })
		atualizar(#Config.BARRACAS.RASTROS)
		local botoes = {}
		for i, r in ipairs(Config.BARRACAS.RASTROS) do
			local card = cartao(lista, "Rastro_" .. r.id, i, C.ciano)
			local cores = Config.LOJA.RASTRO_CORES[r.id] or { C.neon, C.azul }
			local faixa = Tema.novo("Frame", { Name = "Cor", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34) }, card)
			Tema.canto(faixa, 9)
			Tema.gradiente(faixa, { cores[1], cores[2] }, 0)
			Tema.rotulo(faixa, { nome = "Nome", texto = ctx.t("lj_rastro_" .. r.id), tam = 14, peso = "pesado", italico = true, contorno = 2 })
			botoes[r.id] = Tema.botao(card, { nome = "Comprar", texto = "", cor = C.verde, tamTexto = 13, size = UDim2.new(1, -10, 0, Tema.TOQUE),
				pos = UDim2.new(0.5, 0, 1, -4), ancora = Vector2.new(0.5, 1), aoClicar = function(bt) pedir(bt, "rastros", r.id) end,
				aoBloqueado = function()
					if ctx.loja.rastroAtivo == r.id then ctx.erro("maximo") else semDinheiro() end
				end })
		end
		function p.desenhar()
			local L = ctx.loja
			for _, r in ipairs(Config.BARRACAS.RASTROS) do
				local b = botoes[r.id]
				if L.rastroAtivo == r.id then
					Tema.textoBotao(b, ctx.t("lj_equipado"))
					Tema.desabilitar(b, true)
				elseif (L.rastros or {})[r.id] then
					Tema.textoBotao(b, ctx.t("lj_equipar"))
					Tema.desabilitar(b, false)
				else
					preco(b, r.custo)
				end
			end
		end
	end

	-- BOOSTS e LANCHES (cartões grandes com ícone, efeito, tempo e preço) ----------
	local function cartoesGrandes(p, ids, largura, icones, prefixo, info)
		local linhas = {}
		local gap = (572 - largura * #ids) / math.max(1, #ids - 1)
		for i, id in ipairs(ids) do
			local card = cartao(p.corpo, "Item_" .. id, i, COR[p.id])
			card.Position = UDim2.fromOffset((i - 1) * (largura + gap), 24)
			card.Size = UDim2.fromOffset(largura, 214)
			local bola = Tema.novo("Frame", { Name = "Icone", BackgroundColor3 = COR[p.id], Size = UDim2.fromOffset(50, 50), AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 8) }, card)
			Tema.canto(bola, 25)
			Tema.borda(bola, C.escuro, 2)
			Tema.rotulo(bola, { texto = icones[id], tam = 26, contorno = false })
			Tema.rotulo(card, { nome = "Nome", texto = ctx.t(prefixo .. id), tam = 14, peso = "pesado", italico = true, quebra = true,
				size = UDim2.new(1, -8, 0, 36), pos = UDim2.fromOffset(4, 60) })
			Tema.rotulo(card, { nome = "Desc", texto = ctx.t(prefixo .. id .. "_d"), tam = 11, peso = "medio", cor = C.sub, contorno = false, quebra = true,
				size = UDim2.new(1, -10, 0, 30), pos = UDim2.fromOffset(5, 96) })
			local _, lEstado = Tema.chip(card, { nome = "Estado", size = UDim2.new(1, -16, 0, 22), pos = UDim2.fromOffset(8, 132), cor = C.escuro,
				borda = COR[p.id], tam = 11, peso = "pesado", italico = true })
			local b = Tema.botao(card, { nome = "Comprar", texto = "", cor = C.verde, tamTexto = 14, size = UDim2.new(1, -14, 0, Tema.TOQUE),
				pos = UDim2.new(0.5, 0, 1, -6), ancora = Vector2.new(0.5, 1), aoClicar = function(bt) pedir(bt, p.id, id) end,
				aoBloqueado = function()
					local _, _, motivo = info(id)
					ctx.erro(motivo or "sem_dinheiro")
				end })
			linhas[id] = { estado = lEstado, botao = b }
		end
		return function()
			for _, id in ipairs(ids) do
				local custo, estado, bloqueio = info(id)
				local l = linhas[id]
				l.estado.Text = estado
				Tema.textoBotao(l.botao, bloqueio == "maximo" and ctx.t("lj_eterno") or Fmt.dinheiro(custo or 0))
				Tema.desabilitar(l.botao, bloqueio ~= nil)
			end
		end
	end
	do
		local p = novoPainel("bonus")
		p.id = "bonus"
		p.desenhar = cartoesGrandes(p, ORDEM_BOOST, 182, ICONE_BOOST, "lj_boost_", function(id)
			local b = Config.BOOSTS[id]
			local custo = (ctx.loja.precos or {})[id] or Eco.precoBoost(id, renda())
			local ate = (ctx.loja.boosts or {})[id] or 0
			if ate == -1 then return custo, ctx.t("lj_eterno"), "maximo" end
			local resta = ate - ctx.agora()
			local estado = resta > 0 and ctx.t("lj_ativo", Fmt.tempo(resta)) or ctx.t("lj_dura_t", Fmt.tempo(b.duracao))
			return custo, estado, dinheiro() < custo and "sem_dinheiro" or nil
		end)
	end
	do
		local p = novoPainel("lanches")
		p.id = "lanches"
		p.desenhar = cartoesGrandes(p, ORDEM_LANCHE, 137, ICONE_LANCHE, "lj_lanche_", function(id)
			local x = Config.LANCHES.LISTA[id]
			local L = ctx.loja
			local resta = (L.lanche == id) and ((L.lancheAte or 0) - ctx.agora()) or 0
			local estado = resta > 0 and ctx.t("lj_ativo", Fmt.tempo(resta)) or ctx.t("lj_dura_t", Fmt.tempo(Config.LANCHES.DURACAO))
			return x.custo, estado, dinheiro() < x.custo and "sem_dinheiro" or nil
		end)
	end

	-- PINTURAS e decoração ----------------------------------------
	do
		local p = novoPainel("pinturas", { pos = UDim2.fromOffset(192, 0), size = UDim2.fromOffset(380, 44) })
		local alvos = Config.BARRACAS.PINTURA_ALVOS
		local alvo = 1
		local bAlvo
		local itens = {}
		for _, x in ipairs(Config.BARRACAS.PINTURAS) do table.insert(itens, { tipo = "pintura", id = x.id, custo = x.custo, cor = x.cor, nome = "lj_cor_" .. x.id }) end
		for i, x in ipairs(Config.UPGRADES.ILUMINACAO) do table.insert(itens, { tipo = "iluminacao", id = x.id, i = i, custo = x.custo, icone = "💡", nome = "lj_luz_" .. x.id }) end
		for _, x in ipairs(Config.UPGRADES.DECORACAO) do table.insert(itens, { tipo = "decoracao", id = x.id, custo = x.custo, icone = "🎀", nome = "lj_deco_" .. x.id }) end
		local lista, atualizar = ctx.lista(p.corpo, { nome = "Lista", size = UDim2.fromOffset(572, 190), pos = UDim2.fromOffset(0, 50),
			celula = UDim2.fromOffset(134, 88), largura = 566 })
		atualizar(#itens)
		local botoes = {}
		local function estado(it)
			local up = ctx.dados.upgrades or {}
			if it.tipo == "pintura" then return (ctx.loja.pinturas or {})[alvos[alvo]] == it.id and "lj_pintado" or nil end
			if it.tipo == "iluminacao" then return (up.iluminacao or 0) == it.i and "lj_equipado" or nil end
			return (up.decoracao or {})[it.id] and "lj_tem" or nil
		end
		for k, it in ipairs(itens) do
			local card = cartao(lista, "Item_" .. it.id, k, C.azul)
			local topo = Tema.novo("Frame", { Name = "Cor", BackgroundColor3 = it.cor or C.painel2, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34) }, card)
			Tema.canto(topo, 9)
			if it.icone then Tema.rotulo(topo, { nome = "Icone", texto = it.icone, tam = 14, contorno = false, size = UDim2.fromOffset(22, 34), pos = UDim2.fromOffset(2, 0) }) end
			Tema.rotulo(topo, { nome = "Nome", texto = ctx.t(it.nome), tam = 12, peso = "pesado", italico = true, contorno = 2,
				size = UDim2.new(1, it.icone and -26 or -6, 1, 0), pos = UDim2.fromOffset(it.icone and 23 or 3, 0) })
			botoes[k] = Tema.botao(card, { nome = "Comprar", texto = "", cor = C.verde, tamTexto = 13, size = UDim2.new(1, -10, 0, Tema.TOQUE),
				pos = UDim2.new(0.5, 0, 1, -4), ancora = Vector2.new(0.5, 1),
				aoClicar = function(bt)
					if it.tipo == "pintura" then pedir(bt, "pinturas", it.id, alvos[alvo]) else pedir(bt, "pinturas", it.tipo, it.id) end
				end,
				aoBloqueado = function() ctx.erro(estado(it) and "maximo" or "sem_dinheiro") end })
		end
		function p.desenhar()
			Tema.textoBotao(bAlvo, ctx.t("lj_alvo", ctx.t("lj_alvo_" .. alvos[alvo])))
			for k, it in ipairs(itens) do
				local e = estado(it)
				if e then
					Tema.textoBotao(botoes[k], ctx.t(e))
					Tema.desabilitar(botoes[k], true)
				else
					preco(botoes[k], it.custo)
				end
			end
		end
		bAlvo = Tema.botao(p.corpo, { nome = "Alvo", texto = "", cor = C.ciano, size = UDim2.fromOffset(184, Tema.TOQUE), tamTexto = 14,
			pos = UDim2.fromOffset(0, 0), aoClicar = function()
				alvo = alvo % #alvos + 1
				p.desenhar()
			end })
	end

	-- ROBUX ------------------------------------------------------
	do
		local p = novoPainel("robux")
		local linhas = {}
		local MPS = game:GetService("MarketplaceService")
		local function idDe(it)
			local g = it.tipo == "passe" and ctx.Ids.passes or ctx.Ids.produtos
			local id = (g or {})[it.chave]
			return type(id) == "number" and id or 0
		end
		local avisos = {}
		for i, it in ipairs(Config.LOJA_ROBUX) do
			local card = cartao(p.corpo, "Robux_" .. it.chave, i, C.verde)
			card.Position, card.Size = UDim2.fromOffset((i - 1) * 115.5, 24), UDim2.fromOffset(110, 214)
			Tema.rotulo(card, { nome = "Icone", texto = it.icone, tam = 30, contorno = false, size = UDim2.new(1, 0, 0, 40), pos = UDim2.fromOffset(0, 6) })
			Tema.rotulo(card, { nome = "Nome", texto = ctx.t("lj_robux_" .. it.chave), tam = 12, peso = "pesado", italico = true, quebra = true,
				size = UDim2.new(1, -8, 0, 32), pos = UDim2.fromOffset(4, 48) })
			Tema.rotulo(card, { nome = "Desc", texto = ctx.t("lj_robux_" .. it.chave .. "_d"), tam = 10, peso = "medio", cor = C.sub, contorno = false, quebra = true,
				size = UDim2.new(1, -8, 0, 40), pos = UDim2.fromOffset(4, 82) })
			Tema.chip(card, { nome = "Tipo", texto = ctx.t(it.tipo == "passe" and "lj_passe" or "lj_produto"), size = UDim2.new(1, -20, 0, 20),
				pos = UDim2.fromOffset(10, 126), cor = it.tipo == "passe" and C.roxo or C.azul, tam = 10, peso = "pesado", italico = true })
			linhas[it.chave] = Tema.botao(card, { nome = "Comprar", texto = "", cor = C.verde, tamTexto = 14, size = UDim2.new(1, -10, 0, Tema.TOQUE),
				pos = UDim2.new(0.5, 0, 1, -6), ancora = Vector2.new(0.5, 1),
				aoClicar = function()
					ctx.chamar("Barraca", { "robux", it.chave }, function(ok, r)
						if not ok or type(r) ~= "table" then return end
						pcall(function()
							if r.tipo == "passe" then MPS:PromptGamePassPurchase(ctx.jogador, r.id) else MPS:PromptProductPurchase(ctx.jogador, r.id) end
						end)
					end)
				end,
				aoBloqueado = function()
					local m = (ctx.loja.passes or {})[it.chave] and "maximo" or "em_breve"
					avisos[it.chave].Text = ctx.t(m)
					ctx.erro(m)
				end })
			avisos[it.chave] = Tema.rotulo(card, { nome = "Aviso", texto = "", tam = 11, peso = "pesado", italico = true, cor = C.ouro,
				size = UDim2.new(1, -8, 0, 14), pos = UDim2.fromOffset(4, 148) })
		end
		function p.desenhar()
			for _, it in ipairs(Config.LOJA_ROBUX) do
				local b = linhas[it.chave]
				avisos[it.chave].Text = ""
				if (ctx.loja.passes or {})[it.chave] then
					Tema.textoBotao(b, ctx.t("lj_tem"))
					Tema.desabilitar(b, true)
				elseif idDe(it) <= 0 then
					Tema.textoBotao(b, ctx.t("lj_em_breve"))
					Tema.desabilitar(b, true)
				else
					Tema.textoBotao(b, ctx.t("lj_robux_preco", it.preco))
					Tema.desabilitar(b, false)
				end
			end
		end
	end

	-- ------------------------------------------------------------- registro, eventos, fechar ao se afastar
	for _, id in ipairs(BarracasUI.IDS) do
		local p = P[id]
		ctx.registrarPainel("Barraca_" .. id, { frame = p.frame, w = W, h = H, aoAbrir = function() p.desenhar() end })
		p.desenhar()
	end
	local function redesenhar()
		local id = ctx.painel and string.match(ctx.painel, "^Barraca_(.+)$")
		if id and P[id] then P[id].desenhar() end
	end
	ctx.aoMudar(function(o) if o == "estado" then redesenhar() end end)
	--- Abre a barraca id (evento BarracaAbrir do servidor). pos = centro do tapete (fecha ao se afastar).
	function BarracasUI.abrir(id, loja, pos)
		if not P[id] then return end
		if type(loja) == "table" then ctx.loja = loja end
		ctx.barracaPos = pos
		if ctx.menuAberto and ctx.modulos.MenuPrincipal then ctx.modulos.MenuPrincipal.fechar() end
		ctx.abrir("Barraca_" .. id)
	end
	local rem = ctx.remotos
	if rem.BarracaAbrir then
		rem.BarracaAbrir.OnClientEvent:Connect(function(a)
			if type(a) == "table" then BarracasUI.abrir(a.id, a.loja, a.pos) end
		end)
	end
	if rem.Loja then
		rem.Loja.OnClientEvent:Connect(function(l)
			if type(l) ~= "table" then return end
			ctx.loja = l
			redesenhar()
			ctx.mudou("loja")
		end)
	end
	ctx.aCada(function(dt)
		local r = BarracasUI.raios
		if r and r.Parent and r.Parent.Parent then r.Rotation = ((r.Rotation or 0) + 40 * dt) % 360 else BarracasUI.raios = nil end
		local id = ctx.painel and string.match(ctx.painel, "^Barraca_(.+)$")
		if not id then ctx.barracaPos = nil return end
		if id == "bonus" or id == "lanches" then P[id].desenhar() end
		local pos = ctx.barracaPos
		local ch = ctx.jogador.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if typeof(pos) == "Vector3" and hrp then
			local d = hrp.Position - pos
			if math.sqrt(d.X * d.X + d.Z * d.Z) > Config.LOJA.RAIO_SAIR then
				ctx.barracaPos = nil
				ctx.fechar()
			end
		end
	end)
end

return BarracasUI

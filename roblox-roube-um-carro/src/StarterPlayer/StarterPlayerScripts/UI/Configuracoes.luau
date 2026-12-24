-- Configurações (Story: ROUBE-E): gráficos (Shared/Graficos, salvo no servidor por MudarPref), volume de música e
-- de efeitos (o servidor guarda ligado/desligado; o volume fica no cliente) e tamanho da interface (UIScale).
local SoundService = game:GetService("SoundService")

local Configuracoes = {}

local VOLUMES = { 0, 0.25, 0.5, 0.75, 1 }
local ESCALAS = { 0.85, 1, 1.15, 1.3 }

local function indice(lista, v)
	for i, x in ipairs(lista) do if x == v then return i end end
	return 1
end

function Configuracoes.criar(ctx)
	local Tema, Graficos = ctx.Tema, ctx.Graficos
	local C = Tema.COR
	local f, corpo = ctx.moldura("Configuracoes", ctx.t("tit_config"), C.ciano, 600, 290)
	local g = ctx.jogador:GetAttribute(Graficos.ATRIBUTO)
	if type(g) == "string" and table.find(Graficos.OPCOES, g) then ctx.prefs.graficos = g end

	local function aplicarMusica()
		local m = SoundService:FindFirstChild("Musica")
		if m then for _, s in ipairs(m:GetDescendants()) do if s:IsA("Sound") then s.Volume = 0.5 * ctx.prefs.musica end end end
	end

	local OPCOES = {
		{ chave = "graficos", rotulo = "cfg_graficos", icone = "🖥️", lista = Graficos.OPCOES,
			texto = function(v) return ctx.t("graf_" .. v) end,
			aplicar = function(v) ctx.chamar("MudarPref", { "graficos", v }) end },
		{ chave = "musica", rotulo = "cfg_musica", icone = "🎵", lista = VOLUMES,
			texto = function(v) return ctx.t("porcento", math.floor(v * 100 + 0.5)) end,
			aplicar = function(v) aplicarMusica() ctx.chamar("MudarPref", { "musica", v > 0 }) end },
		{ chave = "sons", rotulo = "cfg_sons", icone = "🔊", lista = VOLUMES,
			texto = function(v) return ctx.t("porcento", math.floor(v * 100 + 0.5)) end,
			aplicar = function(v) ctx.chamar("MudarPref", { "sons", v > 0 }) ctx.som("clique") end },
		{ chave = "escala", rotulo = "cfg_escala", icone = "🔍", lista = ESCALAS,
			texto = function(v) return ctx.t("porcento", math.floor(v * 100 + 0.5)) end,
			aplicar = function() ctx.redimensionar() end },
	}
	local valores = {}
	for i, op in ipairs(OPCOES) do
		local row = Tema.novo("Frame", { Name = "Opcao_" .. op.chave, BackgroundColor3 = C.painel, BorderSizePixel = 0, Size = UDim2.fromOffset(572, 54),
			Position = UDim2.fromOffset(0, (i - 1) * 60) }, corpo)
		Tema.canto(row, 10)
		Tema.borda(row, C.linha, 1.5)
		Tema.rotulo(row, { nome = "Icone", texto = op.icone, tam = 22, contorno = false, size = UDim2.fromOffset(40, 54), pos = UDim2.fromOffset(6, 0) })
		Tema.rotulo(row, { nome = "Nome", texto = ctx.t(op.rotulo), tam = 16, peso = "pesado", italico = true, size = UDim2.fromOffset(250, 54),
			pos = UDim2.fromOffset(50, 0), alinhar = Enum.TextXAlignment.Left })
		local _, lValor = Tema.chip(row, { nome = "Valor", size = UDim2.fromOffset(110, 36), pos = UDim2.new(1, -62, 0.5, 0), ancora = Vector2.new(1, 0.5),
			cor = C.escuro, borda = C.neon, tam = 15, peso = "pesado", italico = true })
		local function mudar(delta)
			local lista = op.lista
			local n = math.clamp(indice(lista, ctx.prefs[op.chave]) + delta, 1, #lista)
			ctx.prefs[op.chave] = lista[n]
			lValor.Text = op.texto(lista[n])
			op.aplicar(lista[n])
		end
		Tema.botao(row, { nome = "Menos", texto = "◀", cor = C.azul, size = UDim2.fromOffset(Tema.TOQUE, Tema.TOQUE),
			pos = UDim2.new(1, -178, 0.5, 0), ancora = Vector2.new(1, 0.5), tamTexto = 16, aoClicar = function() mudar(-1) end,
			aoBloqueado = function() end })
		Tema.botao(row, { nome = "Mais", texto = "▶", cor = C.azul, size = UDim2.fromOffset(Tema.TOQUE, Tema.TOQUE),
			pos = UDim2.new(1, -6, 0.5, 0), ancora = Vector2.new(1, 0.5), tamTexto = 16, aoClicar = function() mudar(1) end })
		lValor.Text = op.texto(ctx.prefs[op.chave])
		valores[op.chave] = lValor
	end
	Configuracoes.valores = valores
	ctx.registrarPainel("Configuracoes", { frame = f, w = 600, h = 290 })
end

return Configuracoes

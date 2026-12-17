-- Capturas da interface (etapa E, Story: ROUBE-E): roda tests/test_ui_mobile.lua e, em cada FOTO(nome), faz o layout
-- de todas as telas no celular (640 × 360) e no PC (1280 × 720) e imprime caixas JSON para tests/gui_render.js.
-- node tests/run_t.js tests/shots.lua   (da pasta do projeto; o gui_render.js já chama isto)
local FOTOS = {}
local function cor(c) if type(c) == "table" and c.R then return string.format("rgb(%d,%d,%d)", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end return nil end
local function js(s) return '"' .. tostring(s):gsub('[\\"]', "\\%0"):gsub("\n", "\\n") .. '"' end
local function grad(g)
	local a = g.Color and g.Color.args
	if not a then return nil end
	local paradas = {}
	if type(a[1]) == "table" and a[1].R then
		paradas = { "[0," .. js(cor(a[1])) .. "]", "[1," .. js(cor(a[2] or a[1])) .. "]" }
	else
		for _, kp in ipairs(a[1] or {}) do table.insert(paradas, "[" .. kp.args[1] .. "," .. js(cor(kp.args[2])) .. "]") end
	end
	return string.format('{"p":[%s],"r":%s}', table.concat(paradas, ","), tostring(g.Rotation or 0))
end
--- Caixas de uma tela já posicionada por LAYOUT.
local function caixas(nos)
	local t = {}
	for i, no in ipairs(nos) do
		local o = no.o
		local campos = { string.format('"i":%d,"x":%.1f,"y":%.1f,"w":%.1f,"h":%.1f,"rot":%.1f', i, no.x, no.y, no.w, no.h, no.rot or 0) }
		local function add(k, v) if v ~= nil then table.insert(campos, '"' .. k .. '":' .. v) end end
		add("bg", cor(o.BackgroundColor3) and js(cor(o.BackgroundColor3)))
		add("bt", tostring(o.BackgroundTransparency or 0))
		if no.clip then add("clip", string.format("[%.1f,%.1f,%.1f,%.1f]", no.clip[1], no.clip[2], no.clip[3], no.clip[4])) end
		local c = o:FindFirstChildOfClass("UICorner")
		if c then
			local a = c.CornerRadius and c.CornerRadius.args or { 0, 8 }
			add("cr", string.format("%.1f", (a[1] or 0) * math.min(no.w, no.h) + (a[2] or 0) * no.acc))
		end
		local s = o:FindFirstChildOfClass("UIStroke")
		if s and s.Enabled ~= false then
			local txt = tostring(s.ApplyStrokeMode) == "ApplyStrokeMode.Contextual" and (o.ClassName == "TextLabel")
			add("st", string.format('{"c":%s,"t":%.2f,"a":%.2f,"txt":%s}', js(cor(s.Color) or "rgb(0,0,0)"), (s.Thickness or 1) * no.acc, 1 - (s.Transparency or 0), txt and "true" or "false"))
		end
		local g = o:FindFirstChildOfClass("UIGradient")
		if g then add("g", grad(g)) end
		if o.ClassName == "TextLabel" and o.Text ~= "" then
			add("tx", js(o.Text))
			add("tc", js(cor(o.TextColor3) or "rgb(255,255,255)"))
			add("ts", string.format("%.2f", (o.TextSize or 14) * no.acc))
			add("tt", tostring(o.TextTransparency or 0))
			local ff = o.FontFace or {}
			add("fw", js(tostring(ff.Weight or "")))
			add("fi", tostring(ff.Style) == "FontStyle.Italic" and "true" or "false")
			add("xa", js(tostring(o.TextXAlignment or "")))
			add("wr", o.TextWrapped and "true" or "false")
		end
		table.insert(t, "{" .. table.concat(campos, ",") .. "}")
	end
	return "[" .. table.concat(t, ",") .. "]"
end
local TAM = { celular = { 640, 360 }, pc = { 1280, 720 } }
function FOTO(nome)
	if SO_G3 and not G3_ATIVO then return end -- modo G3: só as fotos de FOTOS_G3
	for _, k in ipairs({ "celular", "pc" }) do
		local W, H = TAM[k][1], TAM[k][2]
		TELA(W, H)
		local partes = {}
		for _, g in ipairs(TELAS()) do table.insert(partes, caixas(LAYOUT(g, W, H))) end
		table.insert(FOTOS, { nome = nome .. "-" .. k, W = W, H = H, json = "[" .. table.concat(partes, ",") .. "]" })
	end
	TELA(640, 360)
end
--- Linhas @@FOTO@@ das fotos já tiradas (modo G3, tests/shots_g3.lua).
function FOTOS_LISTA()
	local t = {}
	for _, f in ipairs(FOTOS) do table.insert(t, string.format("@@FOTO@@%s@@%d@@%d@@%s@@FIM@@", f.nome, f.W, f.H, f.json)) end
	return t
end
function FIM_FOTOS()
	local ctx, M = CTX, CTX.modulos
	local pasta = CTX_PASTA
	if SO_G3 then return FOTOS_G3(ctx, M, pasta) end -- tests/shots_g3.lua (Story: ROUBE-V2-G3)
	-- estado de vitrine: limpa o que o teste deixou
	M.RouboUI.fixo = false
	M.RouboUI.alvo(nil)
	for _, t in ipairs(M.Notificacoes.coluna:GetChildren()) do if t.Name == "Toast" then t:Destroy() end end
	local pg = ctx.jogador.PlayerGui
	pg.RoubeAvisos.Raiz.Coluna.AlertaRoubo.Visible = false
	pg.RoubeRoubo.Raiz.BarraRoubo.Visible = false
	pg.RoubeRoubo.Raiz.Seta.Visible = false
	ctx.dados.dinheiro = 152300
	ctx.prefs.escala, ctx.prefs.graficos, ctx.prefs.musica, ctx.prefs.sons = 1, "auto", 0.75, 1
	for k, l in pairs(M.Configuracoes.valores) do l.Text = k == "graficos" and ctx.t("graf_auto") or ctx.t("porcento", k == "musica" and 75 or 100) end
	ctx.mudou("estado")
	M.MenuPrincipal.abrir()
	FOTO("menu")
	M.MenuPrincipal.fechar()
	ctx.fechar()
	FIRE(pasta.Aviso.OnClientEvent, { chave = "compra_ok", args = { "Cometa Azul" }, tipo = "sucesso" })
	FIRE(game:GetService("RunService").Heartbeat, 0.2)
	FOTO("hud")
	for _, t in ipairs(M.Notificacoes.coluna:GetChildren()) do if t.Name == "Toast" then t:Destroy() end end
	for _, n in ipairs({ "Inventario", "Loja", "Melhorias", "Raridades", "Ranking", "Configuracoes" }) do
		ctx.abrir(n)
		FIRE(game:GetService("RunService").Heartbeat, 0.2)
		FOTO(string.lower(n))
	end
	ctx.fechar()
	-- placar da avenida (SurfaceGui 14 × 9 studs a 40 px/stud)
	local sg = M.Ranking.surface
	M.Ranking.placar()
	table.insert(FOTOS, { nome = "placar", W = 560, H = 360, json = "[" .. caixas(LAYOUT(sg, 560, 360)) .. "]" })
	for _, f in ipairs(FOTOS) do print(string.format("@@FOTO@@%s@@%d@@%d@@%s@@FIM@@", f.nome, f.W, f.H, f.json)) end
end
dofile("tests/test_ui_mobile.lua")

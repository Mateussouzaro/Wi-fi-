-- Layout de GUI como o Roblox, em árvore (Story: LASTBUS-TESTES): Size/Position/AnchorPoint, UIScale, Rotation (gira os filhos junto),
-- listas, grades, rolagem, CanvasGroup. FOTO(nome, tela) guarda o que as ScreenGuis mostrariam; FOTOS_IMPRIMIR() escreve para tests/gui_render.js.
local GUIC = { Frame = 1, TextLabel = 1, TextButton = 1, ImageLabel = 1, ImageButton = 1, ScrollingFrame = 1, TextBox = 1, ViewportFrame = 1, CanvasGroup = 1 }
local function ud2(u) if type(u) == "table" and u.X then return u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset end return 0, 0, 0, 0 end
local function udim(u) if type(u) == "table" and u.args then return u.args[1] or 0, u.args[2] or 0 end return 0, 0 end
local function P(o, k) return rawget(o, "_p")[k] end
local function filho(o, classe) return o:FindFirstChildOfClass(classe) end
local function escalaDe(o) local s = filho(o, "UIScale") return s and (P(s, "Scale") or 1) or 1 end
local function filhosGui(o)
	local t = {}
	for i, c in ipairs(o:GetChildren()) do if GUIC[c.ClassName] and P(c, "Visible") ~= false then table.insert(t, { c, i }) end end
	table.sort(t, function(a, b)
		local za, zb = P(a[1], "ZIndex") or 1, P(b[1], "ZIndex") or 1
		if za ~= zb then return za < zb end
		return a[2] < b[2]
	end)
	return t
end

-- nó: { o, x, y, w, h (px, relativos ao pai), k (px por unidade), c = filhos }
local function andar(o, pw, ph, k, fixo)
	local kk = k * escalaDe(o)
	local sxs, sxo, sys, syo = ud2(P(o, "Size"))
	local uw, uh = sxs * pw + sxo, sys * ph + syo
	local w, h = uw * kk, uh * kk
	local x, y
	if fixo then x, y = fixo[1], fixo[2] else
		local xs, xo, ys, yo = ud2(P(o, "CFrame") and o.Position) -- (o mock guarda Position junto do CFrame)
		local ap = P(o, "AnchorPoint") or { X = 0, Y = 0 }
		x, y = (xs * pw + xo) * k - ap.X * w, (ys * ph + yo) * k - ap.Y * h
	end
	local no = { o = o, x = x, y = y, w = w, h = h, k = kk, c = {} }
	local cw, ch, dy = uw, uh, 0
	if o.ClassName == "ScrollingFrame" then
		local _, _, cys, cyo = ud2(P(o, "CanvasSize"))
		cw = uw - (P(o, "ScrollBarThickness") or 12)
		ch = math.max(uh, cys * uh + cyo)
		no.rola = ch > uh + 1
		dy = -((P(o, "CanvasPosition") or { Y = 0 }).Y or 0)
	end
	local filhos = filhosGui(o)
	local lista, grade = filho(o, "UIListLayout"), filho(o, "UIGridLayout")
	if lista or grade then
		table.sort(filhos, function(a, b)
			local la, lb = P(a[1], "LayoutOrder") or 0, P(b[1], "LayoutOrder") or 0
			if la ~= lb then return la < lb end
			return a[2] < b[2]
		end)
		if grade then
			local _, cwo, _, cho = ud2(P(grade, "CellSize"))
			local _, gx, _, gy = ud2(P(grade, "CellPadding"))
			local por = math.max(1, math.floor((cw + gx) / (cwo + gx)))
			for i, par in ipairs(filhos) do
				par[1].Size = UDim2.fromOffset(cwo, cho)
				table.insert(no.c, andar(par[1], cw, ch, kk, { ((i - 1) % por) * (cwo + gx) * kk, (math.floor((i - 1) / por) * (cho + gy) + dy) * kk }))
			end
		else
			local horiz = tostring(P(lista, "FillDirection")) == "FillDirection.Horizontal"
			local _, pad = udim(P(lista, "Padding"))
			local meio = { H = tostring(P(lista, "HorizontalAlignment")), V = tostring(P(lista, "VerticalAlignment")) }
			local tams, total = {}, 0
			for i, par in ipairs(filhos) do
				local a, b, c, d = ud2(P(par[1], "Size"))
				tams[i] = { (a * cw + b) * escalaDe(par[1]), (c * ch + d) * escalaDe(par[1]) }
				total = total + tams[i][horiz and 1 or 2] + (i > 1 and pad or 0)
			end
			local function alinhar(qual, sobra) return (qual:find("Center") and 0.5 or (qual:find("Right") or qual:find("Bottom")) and 1 or 0) * sobra end
			local cur = horiz and alinhar(meio.H, cw - total) or alinhar(meio.V, ch - total)
			for i, par in ipairs(filhos) do
				local fx = horiz and cur or alinhar(meio.H, cw - tams[i][1])
				local fy = horiz and alinhar(meio.V, ch - tams[i][2]) or cur
				table.insert(no.c, andar(par[1], cw, ch, kk, { fx * kk, (fy + dy) * kk }))
				cur = cur + tams[i][horiz and 1 or 2] + pad
			end
		end
	else
		for _, par in ipairs(filhos) do
			local c = andar(par[1], cw, ch, kk)
			c.y = c.y + dy * kk
			table.insert(no.c, c)
		end
	end
	return no
end
--- árvore de uma ScreenGui numa área W x H
function LAYOUT(gui, W, H)
	local r = {}
	if P(gui, "Enabled") == false then return r end
	for _, par in ipairs(filhosGui(gui)) do table.insert(r, andar(par[1], W, H, 1)) end
	return r
end

local function cor(c) if type(c) == "table" and c.R then return string.format("rgb(%d,%d,%d)", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end return nil end
local function js(s) return '"' .. tostring(s):gsub('[\\"]', "\\%0"):gsub("\n", "\\n") .. '"' end
local function paradas(cs)
	local a, p = cs and cs.args, {}
	if not a then return nil end
	if type(a[1]) == "table" and a[1].R then p = { "[0," .. js(cor(a[1])) .. "]", "[1," .. js(cor(a[2] or a[1])) .. "]" }
	elseif type(a[1]) == "table" then for _, kp in ipairs(a[1]) do table.insert(p, "[" .. kp.args[1] .. "," .. js(cor(kp.args[2])) .. "]") end end
	return "[" .. table.concat(p, ",") .. "]"
end
local function paradasT(ns)
	local a, p = ns and ns.args, {}
	if not a then return nil end
	if type(a[1]) == "table" then for _, kp in ipairs(a[1]) do table.insert(p, "[" .. kp.args[1] .. "," .. kp.args[2] .. "]") end
	else p = { "[0," .. a[1] .. "]", "[1," .. (a[2] or a[1]) .. "]" } end
	return "[" .. table.concat(p, ",") .. "]"
end
local function json(nos)
	local t = {}
	for _, no in ipairs(nos) do
		local o, f = no.o, {}
		local function add(k, v) if v ~= nil then table.insert(f, '"' .. k .. '":' .. tostring(v)) end end
		add("n", js(o.Name)) add("x", string.format("%.2f", no.x)) add("y", string.format("%.2f", no.y)) add("w", string.format("%.2f", no.w)) add("h", string.format("%.2f", no.h))
		add("rot", P(o, "Rotation") or 0)
		add("bg", cor(P(o, "BackgroundColor3")) and js(cor(P(o, "BackgroundColor3"))))
		add("bt", P(o, "BackgroundTransparency") or 0)
		add("clip", (P(o, "ClipsDescendants") or o.ClassName == "ScrollingFrame" or o.ClassName == "CanvasGroup") and "true" or nil)
		add("op", o.ClassName == "CanvasGroup" and 1 - (P(o, "GroupTransparency") or 0) or nil)
		add("rola", no.rola and "true" or nil)
		local c = filho(o, "UICorner")
		if c then
			local s, px = udim(P(c, "CornerRadius"))
			add("cr", string.format("%.2f", s * math.min(no.w, no.h) + px * no.k))
		end
		local s = filho(o, "UIStroke")
		if s and P(s, "Enabled") ~= false then
			local txt = tostring(P(s, "ApplyStrokeMode")):find("Contextual") and o.ClassName:find("Text")
			add("st", string.format('{"c":%s,"t":%.2f,"a":%.3f,"txt":%s}', js(cor(P(s, "Color")) or "rgb(0,0,0)"), (P(s, "Thickness") or 1) * no.k, 1 - (P(s, "Transparency") or 0), txt and "true" or "false"))
		end
		local g = filho(o, "UIGradient")
		if g then
			add("gc", paradas(P(g, "Color"))) add("gt", paradasT(P(g, "Transparency"))) add("gr", P(g, "Rotation") or 0)
			local of = P(g, "Offset")
			if of then add("go", "[" .. of.X .. "," .. of.Y .. "]") end
		end
		if o.ClassName == "ImageLabel" or o.ClassName == "ImageButton" then
			add("im", js(P(o, "Image") or "")) add("sc", js(P(o, "ScaleType") or "")) add("it", P(o, "ImageTransparency") or 0) add("ic", js(cor(P(o, "ImageColor3")) or "rgb(255,255,255)"))
			local ts = P(o, "TileSize")
			if ts then add("ti", string.format("[%.2f,%.2f]", ts.X.Scale * no.w + ts.X.Offset * no.k, ts.Y.Scale * no.h + ts.Y.Offset * no.k)) end
			local ro, rs = P(o, "ImageRectOffset"), P(o, "ImageRectSize")
			if rs and rs.X > 0 then add("re", string.format("[%g,%g,%g,%g]", ro and ro.X or 0, ro and ro.Y or 0, rs.X, rs.Y)) end
		end
		if o.ClassName:find("^Text") and (P(o, "Text") or "") ~= "" then
			add("tx", js(P(o, "Text"))) add("tc", js(cor(P(o, "TextColor3")) or "rgb(255,255,255)")) add("ts", string.format("%.2f", (P(o, "TextSize") or 14) * no.k)) add("tt", P(o, "TextTransparency") or 0)
			add("tf", js(P(o, "Font") or "")) add("xa", js(P(o, "TextXAlignment") or "")) add("ya", js(P(o, "TextYAlignment") or "")) add("wr", P(o, "TextWrapped") and "true" or nil)
			add("rt", P(o, "RichText") and "true" or nil) add("tr", P(o, "TextTruncate") and "true" or nil) add("lh", P(o, "LineHeight") or 1)
			if (P(o, "TextStrokeTransparency") or 1) < 1 then add("tk", string.format("[%s,%.2f]", js(cor(P(o, "TextStrokeColor3")) or "rgb(0,0,0)"), 1 - P(o, "TextStrokeTransparency"))) end
		end
		add("c", json(no.c))
		table.insert(t, "{" .. table.concat(f, ",") .. "}")
	end
	return "[" .. table.concat(t, ",") .. "]"
end

local FOTOS = {}
--- fotografa as ScreenGuis de PG. tela = { W, H, topo, lado, toque }: topo = barra do Roblox, lado = recorte da câmera
function FOTO(nome, tela)
	local partes, telas = {}, {}
	for _, g in ipairs(PG:GetChildren()) do if g.ClassName == "ScreenGui" and P(g, "Enabled") ~= false then table.insert(telas, g) end end
	table.sort(telas, function(a, b) return (P(a, "DisplayOrder") or 0) < (P(b, "DisplayOrder") or 0) end)
	for _, g in ipairs(telas) do
		-- None: a tela toda; DeviceSafeInsets: só foge do recorte da câmera (a barra do Roblox fica por cima); o resto começa embaixo da barra
		local qual = tostring(P(g, "ScreenInsets"))
		local x, y = qual:find("None") and 0 or tela.lado or 0, (qual:find("None") or qual:find("DeviceSafe")) and 0 or tela.topo
		table.insert(partes, string.format('{"x":%d,"y":%d,"c":%s}', x, y, json(LAYOUT(g, tela[1] - 2 * x, tela[2] - y))))
	end
	table.insert(FOTOS, string.format('@@FOTO@@%s@@{"W":%d,"H":%d,"topo":%d,"telas":[%s]}@@FIM@@', nome, tela[1], tela[2], tela.topo, table.concat(partes, ",")))
end
--- fotografa uma tela do ônibus (SurfaceGui) de frente
function FOTO_PLACA(nome, gui, W, H)
	W, H = math.floor(W + 0.5), math.floor(H + 0.5)
	table.insert(FOTOS, string.format('@@FOTO@@%s@@{"W":%d,"H":%d,"topo":0,"placa":true,"telas":[{"x":0,"y":0,"c":%s}]}@@FIM@@', nome, W, H, json(LAYOUT(gui, W, H))))
end
function FOTOS_IMPRIMIR() for _, f in ipairs(FOTOS) do print(f) end end

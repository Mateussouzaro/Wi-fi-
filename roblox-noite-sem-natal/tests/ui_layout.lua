-- Layout de GUI como o Roblox (copiado do tests/test_ui_mobile.lua do Roube um Carro) + caixas/FOTO do tests/shots.lua
-- (Story: WILD-PESCA). LAYOUT(gui, W, H) -> nós posicionados; FOTO(nome) guarda as caixas das telas de PG; FOTOS_IMPRIMIR().
local function ud2(u) if type(u) == "table" and u.X then return u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset end return 0, 0, 0, 0 end
local function udim(u) if type(u) == "table" and u.args then return u.args[1] or 0, u.args[2] or 0 end return 0, 0 end
local GUIC = { Frame = 1, TextLabel = 1, TextButton = 1, ImageLabel = 1, ImageButton = 1, ScrollingFrame = 1, TextBox = 1, ViewportFrame = 1 }
local function escalaDe(o) local s = o:FindFirstChildOfClass("UIScale") return s and (s.Scale or 1) or 1 end
local function filhosGui(o)
	local t = {}
	for i, c in ipairs(o:GetChildren()) do if GUIC[c.ClassName] then table.insert(t, { c, i }) end end
	table.sort(t, function(a, b)
		local za, zb = a[1].ZIndex or 1, b[1].ZIndex or 1
		if za ~= zb then return za < zb end
		return a[2] < b[2]
	end)
	local r = {}
	for i, x in ipairs(t) do r[i] = x[1] end
	return r
end
local function inter(a, b)
	if not a then return b end
	if not b then return a end
	local x0, y0 = math.max(a[1], b[1]), math.max(a[2], b[2])
	local x1, y1 = math.min(a[1] + a[3], b[1] + b[3]), math.min(a[2] + a[4], b[2] + b[4])
	return { x0, y0, math.max(0, x1 - x0), math.max(0, y1 - y0) }
end
-- nó: { o, x, y, w, h, acc (px por unidade), clip, rot, rolagem (dentro de ScrollingFrame) }
local function andar(o, px, py, pw, ph, acc, clip, out, fixo, rolagem, rotPai)
	if o.Visible == false then return end
	local own = escalaDe(o)
	local sxs, sxo, sys, syo = ud2(o.Size)
	local uw, uh = sxs * pw + sxo, sys * ph + syo
	local k = acc * own
	local w, h = uw * k, uh * k
	local x, y
	if fixo then
		x, y = fixo[1], fixo[2]
	else
		local xs, xo, ys, yo = ud2(o.Position)
		local ap = o.AnchorPoint or { X = 0, Y = 0 }
		x = px + (xs * pw + xo) * acc - (ap.X or 0) * w
		y = py + (ys * ph + yo) * acc - (ap.Y or 0) * h
	end
	local no = { o = o, x = x, y = y, w = w, h = h, acc = k, clip = clip, rot = (o.Rotation or 0) + (rotPai or 0), rolagem = rolagem }
	table.insert(out, no)
	local cclip = clip
	if o.ClipsDescendants or o.ClassName == "ScrollingFrame" then cclip = inter(clip, { x, y, w, h }) end
	local cw, ch = uw, uh
	local rol = rolagem or o.ClassName == "ScrollingFrame"
	if o.ClassName == "ScrollingFrame" then
		local _, _, cys, cyo = ud2(o.CanvasSize)
		cw = uw - (o.ScrollBarThickness or 12)
		ch = math.max(uh, cys * uh + cyo)
	end
	local filhos = filhosGui(o)
	local lista2 = o:FindFirstChildOfClass("UIListLayout")
	local grade = o:FindFirstChildOfClass("UIGridLayout")
	if lista2 or grade then
		local ord = {}
		for i, c in ipairs(filhos) do if c.Visible ~= false then table.insert(ord, { c, i }) end end
		table.sort(ord, function(a, b)
			local la, lb = a[1].LayoutOrder or 0, b[1].LayoutOrder or 0
			if la ~= lb then return la < lb end
			return a[2] < b[2]
		end)
		local cur = 0
		local horiz = lista2 and tostring(lista2.FillDirection) == "FillDirection.Horizontal"
		local centro = lista2 and tostring(lista2.HorizontalAlignment) == "HorizontalAlignment.Center"
		for i, par in ipairs(ord) do
			local c = par[1]
			if grade then
				local _, cwo, _, cho = ud2(grade.CellSize)
				local _, gx, _, gy = ud2(grade.CellPadding)
				local por = math.max(1, math.floor((cw + gx) / (cwo + gx)))
				local col, lin = (i - 1) % por, math.floor((i - 1) / por)
				c.Size = UDim2.fromOffset(cwo, cho)
				andar(c, 0, 0, cw, ch, k, cclip, out, { x + col * (cwo + gx) * k, y + lin * (cho + gy) * k }, rol, no.rot)
			else
				local _, pad = udim(lista2.Padding)
				local sxs2, sxo2, sys2, syo2 = ud2(c.Size)
				local cwi, chi = (sxs2 * cw + sxo2) * escalaDe(c), (sys2 * ch + syo2) * escalaDe(c)
				local fx, fy
				if horiz then fx, fy = x + cur * k, y else fx, fy = x + (centro and (cw - cwi) / 2 or 0) * k, y + cur * k end
				andar(c, 0, 0, cw, ch, k, cclip, out, { fx, fy }, rol, no.rot)
				cur = cur + (horiz and cwi or chi) + pad
			end
		end
	else
		for _, c in ipairs(filhos) do andar(c, x, y, cw, ch, k, cclip, out, nil, rol, no.rot) end
	end
end
--- Layout de uma ScreenGui (ou SurfaceGui) numa tela W × H.
function LAYOUT(gui, W, H)
	local out = {}
	if gui.Enabled == false then return out end
	for _, c in ipairs(filhosGui(gui)) do andar(c, 0, 0, W, H, 1, nil, out, nil, nil, 0) end
	return out
end
function TELAS()
	local t = {}
	for _, g in ipairs(PG:GetChildren()) do if g.ClassName == "ScreenGui" and g.Enabled ~= false then table.insert(t, g) end end
	table.sort(t, function(a, b) return (a.DisplayOrder or 0) < (b.DisplayOrder or 0) end)
	return t
end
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
-- degradê de transparência (UIGradient.Transparency: NumberSequence) -> [[t, transparência], ...] (WILD-MARKETING)
local function gradT(ns)
	local a = ns and ns.args
	if not a then return nil end
	local p = {}
	if type(a[1]) == "table" then
		for _, kp in ipairs(a[1]) do table.insert(p, "[" .. kp.args[1] .. "," .. kp.args[2] .. "]") end
	else
		p = { "[0," .. a[1] .. "]", "[1," .. (a[2] or a[1]) .. "]" }
	end
	return "[" .. table.concat(p, ",") .. "]"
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
		if g and g.Transparency then add("gt", gradT(g.Transparency)) add("gr", tostring(g.Rotation or 0)) end
		if o.ClassName == "ViewportFrame" then -- WILD-EXPERIENCIA: no render, a vista 3D vira a imagem IMAGENS "1=..."
			add("im", js("rbxassetid://1"))
			add("sc", js("ScaleType.Crop"))
		end
		if o.ClassName == "ImageLabel" or o.ClassName == "ImageButton" then
			add("im", js(o.Image or ""))
			add("sc", js(tostring(o.ScaleType or "")))
			add("it", tostring(o.ImageTransparency or 0))
		end
		if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and o.Text ~= "" then
			add("tx", js(o.Text))
			add("tc", js(cor(o.TextColor3) or "rgb(255,255,255)"))
			add("ts", string.format("%.2f", (o.TextSize or 14) * no.acc))
			add("tt", tostring(o.TextTransparency or 0))
			local ff = o.FontFace or {}
			add("fw", js(tostring(ff.Weight or "")))
			add("fi", tostring(ff.Style) == "FontStyle.Italic" and "true" or "false")
			add("xa", js(tostring(o.TextXAlignment or "")))
			add("wr", o.TextWrapped and "true" or "false")
			if o.TextYAlignment then add("ys", js(tostring(o.TextYAlignment))) end
		end
		table.insert(t, "{" .. table.concat(campos, ",") .. "}")
	end
	return "[" .. table.concat(t, ",") .. "]"
end
local TAM = { celular = { 640, 360 }, pc = { 1280, 720 } }
local TAM = { celular = { 640, 360 }, pc = { 1280, 720 } }
function FOTO(nome)
	local tams = FOTO_TAM or TAM -- FOTO_TAM = { celular = { W, H } } troca/limita os tamanhos (WILD-EXPERIENCIA: 780 x 360)
	for _, k in ipairs({ "celular", "pc" }) do
		local W, H = tams[k] and tams[k][1], tams[k] and tams[k][2]
		if W then
			TELA(W, H)
			local partes = {}
			for _, g in ipairs(TELAS()) do table.insert(partes, caixas(LAYOUT(g, W, H))) end
			table.insert(FOTOS, { nome = nome .. "-" .. k, W = W, H = H, json = "[" .. table.concat(partes, ",") .. "]" })
		end
	end
	TELA(640, 360)
end
function FOTOS_IMPRIMIR()
	for _, f in ipairs(FOTOS) do print(string.format("@@FOTO@@%s@@%d@@%d@@%s@@FIM@@", f.nome, f.W, f.H, f.json)) end
end

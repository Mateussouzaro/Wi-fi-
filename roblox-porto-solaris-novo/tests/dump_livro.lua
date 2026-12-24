-- Lays out ScreenGuis like Roblox would on a W x H screen and returns the boxes as JSON for render_livro.js
-- (same idea as roblox-magic-era/tests/dump_gui.lua, extended for the book menu): UIScale, AnchorPoint,
-- vertical UIListLayout, ScrollingFrame clipping and canvas position, Rotation, UIStroke, UICorner,
-- UIGradient, text (font, size, alignment, rich text) and image rects (ImageRectOffset/Size).
-- Also DUMP_3D(folder, camera, w, h): the parts of the 3D scene with the camera, for the same renderer.
-- A ViewportFrame with the "Seu Personagem" mannequin (WorldModel > Boneco) carries the whole little scene
-- ("boneco": camera, light, parts, shirt/pants templates, face, hair asset), so the renderer can draw it in 3D.
local GUIC = { Frame = 1, TextLabel = 1, TextButton = 1, ImageLabel = 1, ImageButton = 1, ScrollingFrame = 1, ViewportFrame = 1 }

local function esc(s)
	return (tostring(s):gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", " "))
end
local function ud2(u)
	if type(u) == "table" and u.args then
		return u.args[1] or 0, u.args[2] or 0, u.args[3] or 0, u.args[4] or 0
	end
	return 0, 0, 0, 0
end
local function rgb(c, d)
	if type(c) == "table" and c.R then
		return string.format("%d,%d,%d", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end
	return d or "255,255,255"
end
local function enum(e, d)
	if e == nil then
		return d
	end
	return (tostring(e):gsub("^.-%.", ""))
end
local function num(v, d)
	if type(v) == "number" then
		return v
	end
	return d
end
local function kids(o)
	local t = {}
	for i, c in ipairs(o:GetChildren()) do
		if GUIC[c.ClassName] and c.Visible ~= false then
			table.insert(t, { c = c, i = i })
		end
	end
	table.sort(t, function(a, b)
		local za, zb = num(a.c.ZIndex, 1), num(b.c.ZIndex, 1)
		if za ~= zb then
			return za < zb
		end
		return a.i < b.i
	end)
	local r = {}
	for _, x in ipairs(t) do
		table.insert(r, x.c)
	end
	return r
end

local function gradiente(o)
	local g = o:FindFirstChildOfClass("UIGradient")
	if not g then
		return ""
	end
	local cols, trs = {}, {}
	if type(g.Color) == "table" and g.Color.args then
		local a = g.Color.args
		if type(a[1]) == "table" and a[1].R then
			table.insert(cols, "[0,\"" .. rgb(a[1]) .. "\"]")
			table.insert(cols, "[1,\"" .. rgb(a[2] or a[1]) .. "\"]")
		elseif type(a[1]) == "table" then
			for _, kp in ipairs(a[1]) do
				table.insert(cols, string.format("[%.3f,\"%s\"]", kp.args[1], rgb(kp.args[2])))
			end
		end
	end
	if type(g.Transparency) == "table" and g.Transparency.args and type(g.Transparency.args[1]) == "table" then
		for _, kp in ipairs(g.Transparency.args[1]) do
			table.insert(trs, string.format("[%.3f,%.3f]", kp.args[1], kp.args[2]))
		end
	end
	return string.format(',"grad":{"rot":%g,"cols":[%s],"trs":[%s]}', num(g.Rotation, 0), table.concat(cols, ","), table.concat(trs, ","))
end

-- the mannequin photo of "Seu Personagem": its parts (body / shoes / scene), clothes, face, hair and camera
local function mat9(c)
	local m = c.m
	return string.format("[%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f]", m[1][1], m[1][2], m[1][3], m[2][1], m[2][2], m[2][3], m[3][1], m[3][2], m[3][3])
end
local function bonecoJSON(vp)
	local mundo = vp:FindFirstChildOfClass("WorldModel")
	local boneco = mundo and mundo:FindFirstChild("Boneco")
	local cam = vp.CurrentCamera
	if not boneco or not cam or not cam.CFrame then
		return nil
	end
	local cabeloPrevia = boneco:FindFirstChild("CabeloPrevia")
	local partes = {}
	for _, o in ipairs(vp:GetDescendants()) do
		local naCabeca = cabeloPrevia and (o == cabeloPrevia or o:IsDescendantOf(cabeloPrevia))
		if o:IsA("BasePart") and num(o.Transparency, 0) < 1 and not naCabeca then
			local g = "cena"
			if o.Parent == boneco then
				g = "corpo"
			elseif o:IsDescendantOf(boneco) then
				g = "sapato"
			end
			local c = o.CFrame
			-- a malha clássica de cabeça (SpecialMesh "Head": a cabeça clássica posta por Shared/Vestir)
			local sm = o:FindFirstChildOfClass("SpecialMesh")
			local malha = sm and enum(sm.MeshType, "") or ""
			table.insert(partes, string.format('{"n":"%s","g":"%s","sh":"%s","malha":"%s","s":[%.4f,%.4f,%.4f],"p":[%.4f,%.4f,%.4f],"r":%s,"col":"%s","m":"%s"}',
				esc(o.Name), g, enum(o.Shape, "Block"), malha, o.Size.X, o.Size.Y, o.Size.Z, c.p.X, c.p.Y, c.p.Z, mat9(c), rgb(o.Color), enum(o.Material, "Plastic")))
		end
	end
	local camisa = boneco:FindFirstChildOfClass("Shirt")
	local calca = boneco:FindFirstChildOfClass("Pants")
	-- o rosto que aparece: o Decal "face" da cabeça clássica posta por cima (cabeça dinâmica) ou o da cabeça
	-- (cabeça clássica); numa peça invisível o Decal não entra (a cabeça dinâmica some com os Decals dela)
	local cabeca = boneco:FindFirstChild("Head")
	local classica = boneco:FindFirstChild("CabecaClassica")
	local donoRosto = classica or cabeca
	local face = donoRosto and donoRosto:FindFirstChild("face")
	if face and num(face.Transparency, 0) >= 1 then
		face = nil
	end
	-- the hair is a Roblox mesh: the renderer puts the catalog thumbnail on the head instead
	local asset = ""
	local okA, Ap = pcall(function()
		return require(game:GetService("ReplicatedStorage").Shared.Aparencia)
	end)
	if okA and Ap then
		local o = Ap.opcao("cabelo", boneco:GetAttribute("Visual_cabelo"))
		asset = o and o.asset and tostring(o.asset) or ""
	end
	local d = vp.LightDirection or Vector3.new(-1, -1, -1)
	local c = cam.CFrame
	return string.format('{"cam":{"p":[%.4f,%.4f,%.4f],"r":%s,"fov":%g},"amb":"%s","luz":"%s","dir":[%.3f,%.3f,%.3f],"camisa":"%s","calca":"%s","rosto":"%s","rostoEm":"%s","cabelo":"%s","partes":[%s]}',
		c.p.X, c.p.Y, c.p.Z, mat9(c), num(cam.FieldOfView, 70), rgb(vp.Ambient, "200,200,200"), rgb(vp.LightColor, "140,140,140"), d.X, d.Y, d.Z,
		esc(camisa and camisa.ShirtTemplate or ""), esc(calca and calca.PantsTemplate or ""), esc(face and face.Texture or ""), esc(donoRosto and donoRosto.Name or "Head"), asset, table.concat(partes, ","))
end

local out
local function walk(o, px, py, pw, ph, k, clip)
	if o.Visible == false then
		return
	end
	local cls = o.ClassName
	local sc = o:FindFirstChildOfClass("UIScale")
	local own = sc and num(sc.Scale, 1) or 1
	local sxs, sxo, sys, syo = ud2(o.Size)
	local uw, uh = sxs * pw + sxo, sys * ph + syo
	local kk = k * own
	local w, h = uw * kk, uh * kk
	local x, y
	local lp = rawget(o, "_lay")
	if lp then
		x, y = lp[1], lp[2]
	else
		local xs, xo, ys, yo = ud2(o.Position)
		local ax, ay = 0, 0
		if type(o.AnchorPoint) == "table" then
			ax, ay = o.AnchorPoint.X or 0, o.AnchorPoint.Y or 0
		end
		x = px + (xs * pw + xo) * k - ax * w
		y = py + (ys * ph + yo) * k - ay * h
	end
	local partes = {
		string.format('"c":"%s","n":"%s","x":%.2f,"y":%.2f,"w":%.2f,"h":%.2f,"rot":%g', cls, esc(o.Name), x, y, w, h, num(o.Rotation, 0)),
		string.format('"bg":"%s","bt":%.3f', rgb(o.BackgroundColor3, "163,162,165"), num(o.BackgroundTransparency, 0)),
	}
	if cls == "TextLabel" or cls == "TextButton" then
		local maxts = 100
		local lim = o:FindFirstChildOfClass("UITextSizeConstraint")
		if lim then
			maxts = num(lim.MaxTextSize, 100)
		end
		-- UIPadding: o texto fica na caixa menos o padding (como no Roblox)
		local pad = o:FindFirstChildOfClass("UIPadding")
		if pad then
			local function off(u)
				return type(u) == "table" and u.args and (u.args[2] or 0) or 0
			end
			table.insert(partes, string.format('"pad":[%.2f,%.2f,%.2f,%.2f]', off(pad.PaddingLeft) * kk, off(pad.PaddingTop) * kk, off(pad.PaddingRight) * kk, off(pad.PaddingBottom) * kk))
		end
		table.insert(partes, string.format('"t":"%s","rich":%s,"tc":"%s","tt":%.3f,"ts":%.2f,"font":"%s","xa":"%s","ya":"%s","wrap":%s,"scaled":%s,"maxts":%.1f,"sc":"%s","st":%.3f,"lh":%g',
			esc(o.Text or ""), o.RichText and "true" or "false", rgb(o.TextColor3, "27,42,53"), num(o.TextTransparency, 0), num(o.TextSize, 14) * kk,
			enum(o.Font, "Legacy"), enum(o.TextXAlignment, "Center"), enum(o.TextYAlignment, "Center"), o.TextWrapped and "true" or "false",
			o.TextScaled and "true" or "false", maxts * kk, rgb(o.TextStrokeColor3, "0,0,0"), num(o.TextStrokeTransparency, 1), num(o.LineHeight, 1)))
	end
	if cls == "ViewportFrame" then
		local bj = bonecoJSON(o)
		if bj then
			table.insert(partes, string.format('"img":"","it":%.3f,"vp":"Boneco","boneco":%s', num(o.ImageTransparency, 0), bj))
		else
			table.insert(partes, string.format('"img":"","it":%.3f,"vp":%s', num(o.ImageTransparency, 0), o:FindFirstChild("Carro") and '"Carro"' or '""'))
		end
	elseif cls == "ImageLabel" or cls == "ImageButton" then
		table.insert(partes, string.format('"img":"%s","it":%.3f,"ic":"%s","stype":"%s"', esc(o.Image or ""), num(o.ImageTransparency, 0), rgb(o.ImageColor3), enum(o.ScaleType, "Stretch")))
		if type(o.ImageRectSize) == "table" and (o.ImageRectSize.X or 0) > 0 then
			table.insert(partes, string.format('"ro":[%g,%g],"rs":[%g,%g]', o.ImageRectOffset.X, o.ImageRectOffset.Y, o.ImageRectSize.X, o.ImageRectSize.Y))
		end
	end
	local st = o:FindFirstChildOfClass("UIStroke")
	if st then
		local modo = enum(st.ApplyStrokeMode, "Contextual")
		local borda = (cls ~= "TextLabel" and cls ~= "TextButton") or modo == "Border"
		table.insert(partes, string.format('"stroke":{"c":"%s","t":%.2f,"tr":%.3f,"borda":%s}', rgb(st.Color, "0,0,0"), num(st.Thickness, 1) * kk, num(st.Transparency, 0), borda and "true" or "false"))
	end
	local co = o:FindFirstChildOfClass("UICorner")
	if co then
		local cs, coff = 0, 8
		if type(co.CornerRadius) == "table" and co.CornerRadius.args then
			cs, coff = co.CornerRadius.args[1] or 0, co.CornerRadius.args[2] or 0
		end
		table.insert(partes, string.format('"rad":%.2f', math.min(cs * math.min(w, h) + coff * kk, math.min(w, h) / 2)))
	end
	if clip then
		table.insert(partes, string.format('"clip":[%.2f,%.2f,%.2f,%.2f]', clip[1], clip[2], clip[3], clip[4]))
	end
	table.insert(out, "{" .. table.concat(partes, ",") .. gradiente(o) .. "}")

	-- children
	local filhos = kids(o)
	local novoClip = clip
	local dx, dy = 0, 0
	if cls == "ScrollingFrame" or o.ClipsDescendants then
		local c = { x, y, w, h }
		if clip then
			local x0, y0 = math.max(c[1], clip[1]), math.max(c[2], clip[2])
			local x1, y1 = math.min(c[1] + c[3], clip[1] + clip[3]), math.min(c[2] + c[4], clip[2] + clip[4])
			c = { x0, y0, math.max(0, x1 - x0), math.max(0, y1 - y0) }
		end
		novoClip = c
	end
	if cls == "ScrollingFrame" and type(o.CanvasPosition) == "table" then
		dx, dy = -(o.CanvasPosition.X or 0) * kk, -(o.CanvasPosition.Y or 0) * kk
	end
	local lay = o:FindFirstChildOfClass("UIListLayout")
	if lay then
		local pad = 0
		if type(lay.Padding) == "table" and lay.Padding.args then
			pad = lay.Padding.args[2] or 0
		end
		table.sort(filhos, function(a, b)
			return num(a.LayoutOrder, 0) < num(b.LayoutOrder, 0)
		end)
		local cur = y + dy
		for _, c in ipairs(filhos) do
			local a, b, cc, d = ud2(c.Size)
			local ch = (cc * uh + d) * kk
			rawset(c, "_lay", { x + dx, cur })
			cur = cur + ch + pad * kk
		end
	end
	for _, c in ipairs(filhos) do
		walk(c, x + dx, y + dy, uw, uh, kk, novoClip)
		rawset(c, "_lay", nil)
	end
	-- the gamepad selection (GuiService.SelectedObject): its SelectionImageObject drawn over the selected button
	if o == SELECAO_TELA and o.SelectionImageObject then
		walk(o.SelectionImageObject, x, y, uw, uh, kk, clip)
	end
end

-- the ScreenGuis in PlayerGui (by DisplayOrder), on a w x h screen; topbar inset 36 px unless ignored
-- (topo: another inset, e.g. 0 or 58, to check a layout against other top bars)
function DUMP_TELA(playerGui, w, h, topo)
	out = {}
	SELECAO_TELA = game:GetService("GuiService").SelectedObject
	local guis = {}
	for _, g in ipairs(playerGui:GetChildren()) do
		if g.ClassName == "ScreenGui" and g.Enabled ~= false then
			table.insert(guis, g)
		end
	end
	table.sort(guis, function(a, b)
		return num(a.DisplayOrder, 0) < num(b.DisplayOrder, 0)
	end)
	for _, g in ipairs(guis) do
		local ignora = g.IgnoreGuiInset == true or enum(g.ScreenInsets, "") == "None"
		local dy = ignora and 0 or (topo or 36)
		-- INSETS_SEGUROS = { l, t, r, b }: a notch / TV overscan, for the ScreenGuis inside the device safe area
		local s = enum(g.ScreenInsets, "") == "DeviceSafeInsets" and INSETS_SEGUROS or nil
		local l, t, r, b = s and s[1] or 0, s and s[2] or 0, s and s[3] or 0, s and s[4] or 0
		for _, c in ipairs(kids(g)) do
			walk(c, l, dy + t, w - l - r, h - dy - t - b, 1, nil)
		end
	end
	return "[" .. table.concat(out, ",\n") .. "]"
end

-- boxes of the last dump as Lua tables (for layout checks)
function CAIXAS_TELA(playerGui, w, h, topo)
	local json = DUMP_TELA(playerGui, w, h, topo)
	local lista = {}
	for linha in json:gmatch("{[^\n]*}") do
		local b = {
			c = linha:match('"c":"(%a+)"'),
			n = linha:match('"n":"([^"]*)"'),
			x = tonumber(linha:match('"x":([%-%d%.]+)')),
			y = tonumber(linha:match('"y":([%-%d%.]+)')),
			w = tonumber(linha:match('"w":([%-%d%.]+)')),
			h = tonumber(linha:match('"h":([%-%d%.]+)')),
			ts = tonumber(linha:match('"ts":([%-%d%.]+)') or ""),
			t = linha:match('"t":"([^"]*)"'),
			tt = tonumber(linha:match('"tt":([%-%d%.]+)') or ""),
			bt = tonumber(linha:match('"bt":([%-%d%.]+)') or ""),
			stroke = linha:find('"stroke"') ~= nil,
		}
		local cx, cy, cw, ch = linha:match('"clip":%[([%-%d%.]+),([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)%]')
		if cx then
			-- only the part inside the clip (a ScrollingFrame) is on the screen
			cx, cy, cw, ch = tonumber(cx), tonumber(cy), tonumber(cw), tonumber(ch)
			local x0, y0 = math.max(b.x, cx), math.max(b.y, cy)
			local x1, y1 = math.min(b.x + b.w, cx + cw), math.min(b.y + b.h, cy + ch)
			b.visivel = { x = x0, y = y0, w = math.max(0, x1 - x0), h = math.max(0, y1 - y0) }
		else
			b.visivel = { x = b.x, y = b.y, w = b.w, h = b.h }
		end
		table.insert(lista, b)
	end
	return lista
end

-- the 3D scene: visible parts (with shape, material, the art on their top face) and lights, plus the camera
function DUMP_3D(raiz, cam, w, h)
	local partes = {}
	for _, o in ipairs(raiz:GetDescendants()) do
		if o:IsA("BasePart") and num(o.Transparency, 0) < 1 then
			local c = o.CFrame
			local m = c.m
			local extra = ""
			local sg = o:FindFirstChildOfClass("SurfaceGui")
			if sg then
				local im = sg:FindFirstChildOfClass("ImageLabel")
				extra = string.format(',"face":"%s","img":"%s","li":%g,"ic":"%s","ibg":"%s","ibt":%g', enum(sg.Face, "Front"), im and esc(im.Image or "") or "", num(sg.LightInfluence, 1),
					im and rgb(im.ImageColor3) or "255,255,255", im and rgb(im.BackgroundColor3, "163,162,165") or "255,255,255", im and num(im.BackgroundTransparency, 0) or 1)
			end
			local anc, mini = o.Parent, false
			while anc and anc ~= raiz do
				if anc.Name == "Miniatura" then
					mini = true
				end
				anc = anc.Parent
			end
			table.insert(partes, string.format('{"n":"%s","sh":"%s","s":[%.4f,%.4f,%.4f],"p":[%.4f,%.4f,%.4f],"r":[%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f],"col":"%s","m":"%s","t":%.3f,"mini":%s%s}',
				esc(o.Name), enum(o.Shape, "Block"), o.Size.X, o.Size.Y, o.Size.Z, c.p.X, c.p.Y, c.p.Z,
				m[1][1], m[1][2], m[1][3], m[2][1], m[2][2], m[2][3], m[3][1], m[3][2], m[3][3],
				rgb(o.Color), enum(o.Material, "Plastic"), num(o.Transparency, 0), mini and "true" or "false", extra))
			for _, l in ipairs(o:GetChildren()) do
				if l.ClassName == "PointLight" then
					table.insert(partes, string.format('{"luz":true,"p":[%.3f,%.3f,%.3f],"col":"%s","b":%g,"range":%g,"sombra":%s}', c.p.X, c.p.Y, c.p.Z, rgb(l.Color), num(l.Brightness, 1), num(l.Range, 8), l.Shadows and "true" or "false"))
				end
			end
		end
	end
	local c = cam.CFrame
	local m = c.m
	return string.format('{"cam":{"p":[%.4f,%.4f,%.4f],"r":[%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f],"fov":%g},"w":%d,"h":%d,"partes":[%s]}',
		c.p.X, c.p.Y, c.p.Z, m[1][1], m[1][2], m[1][3], m[2][1], m[2][2], m[2][3], m[3][1], m[3][2], m[3][3], num(cam.FieldOfView, 70), w, h, table.concat(partes, ",\n"))
end

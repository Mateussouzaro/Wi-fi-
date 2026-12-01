-- DUMP_GUI(screenGui): lays out a ScreenGui like Roblox would on a W x H phone screen (sideways)
-- and returns the boxes as JSON (rendered to PNG by gui_render.js).
out = {}
LAYOUT = {}
local W, H = GUI_W or 800, GUI_H or 360

local function ud(u) if type(u) == "table" and u.args then return u.args[1] or 0, u.args[2] or 0, u.args[3] or 0, u.args[4] or 0 end return 0, 0, 0, 0 end
local function col(c) if type(c) == "table" and c.R then return string.format("rgb(%d,%d,%d)", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end return "transparent" end
local function esc(s) return (tostring(s):gsub("<[^>]+>", ""):gsub('[\n"\\]', " ")) end
local GUIC = { Frame = 1, TextLabel = 1, TextButton = 1, ImageLabel = 1, ImageButton = 1, ScrollingFrame = 1, ViewportFrame = 1 }
local function isGui(c) return GUIC[c.ClassName] ~= nil end
local function scaleOf(o) local s = o:FindFirstChildOfClass("UIScale") return s and (s.Scale or 1) or 1 end
-- pw/ph: the parent's size in its own (unscaled) units; acc: pixels per unit (UIScale of the ancestors).
-- A UIScale scales its object and everything inside it, like Roblox does.
local function walk(o, px, py, pw, ph, acc, z)
	if o.Visible == false then return end
	local own = scaleOf(o)
	local sxs, sxo, sys, syo = ud(o.Size)
	local uw, uh = sxs * pw + sxo, sys * ph + syo
	local k = acc * own
	local w, h = uw * k, uh * k
	local x, y
	local lp = LAYOUT[o]
	if lp then x, y = lp[1], lp[2] else
		local xs, xo, ys, yo = ud(o.Position)
		local ax, ay = 0, 0
		if type(o.AnchorPoint) == "table" then ax, ay = o.AnchorPoint.X or 0, o.AnchorPoint.Y or 0 end
		x = px + (xs * pw + xo) * acc - ax * w
		y = py + (ys * ph + yo) * acc - ay * h
	end
	local cls = o.ClassName
	if cls == "Frame" or cls == "TextLabel" or cls == "TextButton" or cls == "ImageLabel" or cls == "ScrollingFrame" or cls == "ViewportFrame" then
		local extra = ""
		local gr = o:FindFirstChildOfClass("UIGradient")
		if gr and type(gr.Color) == "table" and gr.Color.args and gr.Color.args[2] and type(gr.Color.args[1]) == "table" and gr.Color.args[1].R then
			extra = string.format(',"g1":"%s","g2":"%s"', col(gr.Color.args[1]), col(gr.Color.args[2]))
		end
		-- a transparency gradient (time, value) along its rotation
		if gr and type(gr.Transparency) == "table" and gr.Transparency.args and type(gr.Transparency.args[1]) == "table" then
			local kps = {}
			for _, kp in ipairs(gr.Transparency.args[1]) do
				if type(kp) == "table" and kp.args then table.insert(kps, string.format("[%.3f,%.3f]", kp.args[1] or 0, kp.args[2] or 0)) end
			end
			if #kps > 0 then extra = extra .. string.format(',"gt":[%s],"gr":%d', table.concat(kps, ","), gr.Rotation or 0) end
		end
		if cls == "ImageLabel" then
			extra = string.format(',"img":"%s","st":"%s","it":%.2f,"ic":"%s"', tostring(o.Image or ""), tostring(o.ScaleType or ""), o.ImageTransparency or 0, col(o.ImageColor3 or Color3.new(1, 1, 1)))
		end
		table.insert(out, string.format('{"x":%.1f,"y":%.1f,"w":%.1f,"h":%.1f,"bg":"%s","bt":%.2f,"t":"%s","tc":"%s","z":%d,"c":"%s","n":"%s"%s}', x, y, w, h, col(o.BackgroundColor3), o.BackgroundTransparency or 0, ((cls == "TextLabel" or cls == "TextButton") and (o.TextTransparency or 0) < 1 and esc(o.Text or "") or ""), col(cls ~= "Frame" and cls ~= "ScrollingFrame" and cls ~= "ViewportFrame" and cls ~= "ImageLabel" and o.TextColor3 or nil), z, cls, tostring(o.Name), extra))
	end
	local kids = {}
	for _, c in ipairs(o:GetChildren()) do if isGui(c) and c.Visible ~= false then table.insert(kids, c) end end
	-- grid and list layouts place the children themselves
	local grade = o:FindFirstChildOfClass("UIGridLayout")
	local lay = o:FindFirstChildOfClass("UIListLayout")
	table.sort(kids, function(a, b) return (a.LayoutOrder or 0) < (b.LayoutOrder or 0) end)
	if grade then
		local cs = grade.CellSize
		local cw, chh = (cs.args[1] or 0) * uw + (cs.args[2] or 0), (cs.args[3] or 0) * uh + (cs.args[4] or 0)
		local pad = 6
		local porLinha = math.max(1, math.floor((uw + pad) / (cw + pad)))
		for i, c in ipairs(kids) do
			local col0, lin = (i - 1) % porLinha, math.floor((i - 1) / porLinha)
			LAYOUT[c] = { x + col0 * (cw + pad) * k, y + lin * (chh + pad) * k }
			rawset(c, "_celula", { cw, chh })
		end
	elseif lay then
		local pad = (type(lay.Padding) == "table" and lay.Padding.args and lay.Padding.args[2] or 0)
		local horiz = tostring(lay.FillDirection) == "FillDirection.Horizontal"
		local cur = horiz and x or y
		for _, c in ipairs(kids) do
			local a, b, cc, d = ud(c.Size)
			local cw, ch = (a * uw + b) * k, (cc * uh + d) * k
			if horiz then LAYOUT[c] = { cur, y } cur = cur + cw + pad * k else
				local cx = x
				if tostring(lay.HorizontalAlignment) == "HorizontalAlignment.Center" then cx = x + (w - cw) / 2 end
				LAYOUT[c] = { cx, cur } cur = cur + ch + pad * k end
		end
	end
	for _, c in ipairs(o:GetChildren()) do
		if isGui(c) then
			if rawget(c, "_celula") then
				-- a grid cell takes the grid's cell size
				local cel = rawget(c, "_celula")
				local old = c.Size
				rawget(c, "_p").Size = UDim2.new(0, cel[1], 0, cel[2])
				walk(c, x, y, uw, uh, k, z + 1)
				rawget(c, "_p").Size = old
			else
				walk(c, x, y, uw, uh, k, z + 1)
			end
		end
	end
end
function DUMP_GUI(gui, w, h)
	W, H = w or W, h or H
	out = {}
	LAYOUT = {}
	local dy = gui.IgnoreGuiInset and 0 or 36
	for _, c in ipairs(gui:GetChildren()) do if isGui(c) then walk(c, 0, dy, W, H - dy, 1, (c.ZIndex or 1) * 10) end end
	return "[" .. table.concat(out, ",") .. "]"
end

-- the boxes of the last dump as a Lua list (for layout checks)
function CAIXAS(gui, w, h)
	DUMP_GUI(gui, w, h)
	local lista = {}
	for _, j in ipairs(out) do
		local x, y, w0, h0 = j:match('"x":([%-%d%.]+),"y":([%-%d%.]+),"w":([%-%d%.]+),"h":([%-%d%.]+)')
		table.insert(lista, { x = tonumber(x), y = tonumber(y), w = tonumber(w0), h = tonumber(h0), c = j:match('"c":"(%a+)"'), n = j:match('"n":"([^"]*)"') })
	end
	return lista
end

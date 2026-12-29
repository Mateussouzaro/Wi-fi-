-- lays out the GUI like Roblox would on a W x H screen and prints boxes as JSON
dofile(GUI_TEST or "test_client_title.lua")
local W, H = GUI_W or 800, GUI_H or 302
local out = {}
LAYOUT = {}
local function ud(u) if type(u) == "table" and u.args then return u.args[1] or 0, u.args[2] or 0, u.args[3] or 0, u.args[4] or 0 end return 0, 0, 0, 0 end
local function col(c) if type(c) == "table" and c.R then return string.format("rgb(%d,%d,%d)", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end return "transparent" end
local function esc(s) return (tostring(s):gsub("<[^>]+>", ""):gsub('[\n"\\]', " ")) end
local GUIC = { Frame = 1, TextLabel = 1, TextButton = 1, ImageLabel = 1, ImageButton = 1, ScrollingFrame = 1, ViewportFrame = 1 }
local function isGui(c) return GUIC[c.ClassName] ~= nil end
local function scaleOf(o) local s = o:FindFirstChildOfClass("UIScale") return s and (s.Scale or 1) or 1 end
local function walk(o, px, py, pw, ph, acc, z)
	if o.Visible == false then return end
	local own = scaleOf(o)
	local sxs, sxo, sys, syo = ud(o.Size)
	local w = sxs * pw + sxo * acc * own
	local h = sys * ph + syo * acc * own
	local x, y
	local lp = LAYOUT[o]
	if lp then x, y = lp[1], lp[2] else
		local xs, xo, ys, yo = ud(o.Position)
		local ax, ay = 0, 0
		if type(o.AnchorPoint) == "table" then ax, ay = o.AnchorPoint.X or 0, o.AnchorPoint.Y or 0 end
		x = px + xs * pw + xo * acc - ax * w
		y = py + ys * ph + yo * acc - ay * h
	end
	local cls = o.ClassName
	if cls == "Frame" or cls == "TextLabel" or cls == "TextButton" or cls == "ImageLabel" or cls == "ScrollingFrame" or cls == "ViewportFrame" then
		table.insert(out, string.format('{"x":%.1f,"y":%.1f,"w":%.1f,"h":%.1f,"bg":"%s","bt":%.2f,"t":"%s","tc":"%s","z":%d,"c":"%s"}', x, y, w, h, col(o.BackgroundColor3), o.BackgroundTransparency or 0, ((cls == "TextLabel" or cls == "TextButton") and esc(o.Text or "") or ""), col(cls ~= "Frame" and cls ~= "ScrollingFrame" and cls ~= "ViewportFrame" and cls ~= "ImageLabel" and o.TextColor3 or nil), z, cls))
	end
	-- list layouts
	local lay = o:FindFirstChildOfClass("UIListLayout")
	local kids = {}
	for _, c in ipairs(o:GetChildren()) do if isGui(c) and c.Visible ~= false then table.insert(kids, c) end end
	if lay then
		table.sort(kids, function(a, b) return (a.LayoutOrder or 0) < (b.LayoutOrder or 0) end)
		local _, pad = ud(lay.Padding)
		pad = (type(lay.Padding) == "table" and lay.Padding.args and lay.Padding.args[2] or 0) * acc * own
		local horiz = tostring(lay.FillDirection) == "FillDirection.Horizontal"
		local total = 0
		for _, c in ipairs(kids) do local a, b, cc, d = ud(c.Size) total = total + (horiz and (a * w + b * acc * own) or (cc * h + d * acc * own)) + pad end
		local cur = horiz and ((tostring(lay.HorizontalAlignment) == "HorizontalAlignment.Right") and (x + w - total + pad) or (tostring(lay.HorizontalAlignment) == "HorizontalAlignment.Center" and (x + (w - total + pad) / 2) or x)) or y
		for _, c in ipairs(kids) do
			local a, b, cc, d = ud(c.Size)
			local cw, ch = a * w + b * acc * own, cc * h + d * acc * own
			if horiz then LAYOUT[c] = { cur, y } cur = cur + cw + pad else
				local cx = x
				if tostring(lay.HorizontalAlignment) == "HorizontalAlignment.Center" then cx = x + (w - cw) / 2 end
				LAYOUT[c] = { cx, cur } cur = cur + ch + pad end
		end
	end
	for _, c in ipairs(o:GetChildren()) do
		if isGui(c) then walk(c, x, y, w, h, acc * own, z + 1) end
	end
end
local gui = game:GetService("Players").LocalPlayer.PlayerGui.HUDGuerreiras
for _, c in ipairs(gui:GetChildren()) do if isGui(c) then walk(c, 0, 0, W, H, 1, (c.ZIndex or 1) * 10) end end
print("@@GUI@@[" .. table.concat(out, ",") .. "]@@END@@")

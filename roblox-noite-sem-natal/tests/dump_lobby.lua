-- NOITE-LOBBY: despeja as partes do lobby (montado pelo Modules/Lobby no mock) em JSON para o preview do Blender
-- (tools/modelagem/lobby_preview.py). Rode: node tests/run_t.js tests/dump_lobby.lua > /tmp/.../lobby.json
dofile("tests/comum.lua")
local pasta = Instance.new("Folder")
pasta.Parent = workspace
local L = require(MODS.Lobby).iniciar({ teste = true, semLaco = true, raiz = pasta, viagem = { paraPartida = function() return true end } })
local t = {}
local function n(x) return string.format("%.3f", x) end
for _, p in ipairs(pasta:GetDescendants()) do
	if p.ClassName == "Part" or p.ClassName == "SpawnLocation" then
		local cf, s, c = p.CFrame, p.Size, p.Color
		local r, u, b = cf.RightVector, cf.UpVector, cf.LookVector
		local luz = p:FindFirstChildOfClass("PointLight") or p:FindFirstChildOfClass("SpotLight")
		table.insert(t, string.format('{"n":"%s","p":[%s,%s,%s],"r":[%s,%s,%s],"u":[%s,%s,%s],"l":[%s,%s,%s],"s":[%s,%s,%s],"c":[%s,%s,%s],"m":"%s","t":%s,"f":"%s","luz":%s}',
			p.Name, n(cf.X), n(cf.Y), n(cf.Z), n(r.X), n(r.Y), n(r.Z), n(u.X), n(u.Y), n(u.Z), n(b.X), n(b.Y), n(b.Z), n(s.X), n(s.Y), n(s.Z),
			n(c.R), n(c.G), n(c.B), tostring(p.Material):gsub("Enum.Material.", ""), n(p.Transparency or 0), tostring(p.Shape or "Block"):gsub("Enum.PartType.", ""),
			luz and n(luz.Brightness * (luz.Range or 10)) or "0"))
	end
end
print("LOBBY_JSON[" .. table.concat(t, ",") .. "]")

-- passeio.lua PASTA lista.txt [semente]: monta o mapa todo e grava uma cena por linha da lista (nome x,y,z tx,ty,tz [fov]; @A,s,lado,altura = ponto pela estrada).
local LISTA = ARGS[2]
dofile("tools/foto/despejo.lua")
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = tonumber(ARGS[3] or "7"), semPerigos = true, tudo = true })
for n = -4, 42 do Mapa.monta(n) end
workspace.CurrentCamera = workspace.CurrentCamera or Instance.new("Camera")
for l in io.lines(LISTA) do
	local nome, a, b, fov = l:match("^(%S+)%s+(%S+)%s+(%S+)%s*(%S*)")
	if nome then
		local function v(s)
			local t = {}
			local rota = s:match("^@(%a),")
			for x in s:gsub("^@%a,", ""):gmatch("[^,]+") do table.insert(t, tonumber(x)) end
			if rota then -- @A,s,lado,altura: ponto pela estrada
				local x, z, r = require(game.ReplicatedStorage.Shared.Rota).ponto(t[1], rota)
				r = math.rad(r)
				return Vector3.new(x - math.sin(r) * t[2], t[3], z + math.cos(r) * t[2])
			end
			return Vector3.new(t[1], t[2], t[3])
		end
		workspace.CurrentCamera.FieldOfView = tonumber(fov) or 70
		CENA("toque-" .. nome, CFrame.lookAt(v(a), v(b)))
	end
end

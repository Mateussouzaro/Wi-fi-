-- Raio de verdade para o simulador (Story: LASTBUS-CAMERA): RAIO_REAL() troca workspace:Raycast por uma conta contra as caixas sólidas do mapa,
-- do ônibus e das portas (giros incluídos). O raio padrão de palco.lua só conhece o chão e os TETOS; este serve para câmera e abrigo.
local function local3(cf, v)
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	return v.X * r.X + v.Y * r.Y + v.Z * r.Z, v.X * u.X + v.Y * u.Y + v.Z * u.Z, -(v.X * l.X + v.Y * l.Y + v.Z * l.Z)
end

--- Primeira caixa que o segmento toca. partes = lista de BasePart -> { Position, Distance, Instance, Normal } ou nil
function RAIO_CAIXAS(partes, o, d)
	local melhor, qual = 1, nil
	for _, p in ipairs(partes) do
		local cf, s = p.CFrame, p.Size
		local rel = o - cf.Position
		local alcance = d.Magnitude + s.Magnitude / 2
		if rel.X * rel.X + rel.Z * rel.Z < alcance * alcance then
			local ox, oy, oz = local3(cf, rel)
			local dx, dy, dz = local3(cf, d)
			local t0, t1 = -1e9, melhor
			local function eixo(a, v, m)
				if math.abs(v) < 1e-9 then
					if math.abs(a) > m then t1 = -1e9 end
				else
					local e, f = (-m - a) / v, (m - a) / v
					if e > f then e, f = f, e end
					if e > t0 then t0 = e end
					if f < t1 then t1 = f end
				end
			end
			eixo(ox, dx, s.X / 2) eixo(oy, dy, s.Y / 2) eixo(oz, dz, s.Z / 2)
			if t0 > 0 and t0 <= t1 then melhor, qual = t0, p end -- como no Roblox: raio que nasce dentro de uma peça não a vê
		end
	end
	if not qual then return nil end
	return { Position = o + d * melhor, Distance = d.Magnitude * melhor, Instance = qual, Normal = Vector3.new(0, 1, 0) }
end

local partes, feita = {}, -1
--- Caixas sólidas do mapa agora (a lista vale meio segundo de jogo: percorrer o mapa inteiro a cada raio seria lento).
function CAIXAS_DO_MAPA()
	if math.abs(AGORA - feita) > 0.5 then
		feita, partes = AGORA, {}
		for _, p in ipairs(workspace.Mapa:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then table.insert(partes, p) end end
	end
	return partes
end

--- liga o raio de verdade; devolve a função que volta ao simples
function RAIO_REAL()
	local simples = workspace.Raycast
	METODO(workspace, "Raycast", function(_, o, d)
		local r = RAIO_CAIXAS(CAIXAS_DO_MAPA(), o, d)
		if d.Y < 0 and o.Y > 0 and o.Y + d.Y <= 0 then -- o chão
			local t = o.Y / -d.Y
			if not r or t * d.Magnitude < r.Distance then return { Position = o + d * t, Distance = t * d.Magnitude, Normal = Vector3.new(0, 1, 0) } end
		end
		return r
	end)
	return function() METODO(workspace, "Raycast", simples) end
end

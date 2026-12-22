-- Camera (copiado e adaptado do jogo anterior): qual câmera vale agora e os efeitos dela, PURO (Story: FACELESS-SISTEMAS).
-- Os efeitos são função do estado do momento, aplicados UMA vez depois da câmera do Roblox (compor) e retirados antes do quadro seguinte
-- (limpar): nunca somam ao quadro anterior, então a câmera não deriva nem chicoteia. Quem escreve é só StarterPlayerScripts/CameraControle.
local Cam = {}

Cam.PRIMEIRA = { modo = "LockFirstPerson", min = 0.5, max = 0.5 }
--- CameraMode e zoom de cada câmera
function Cam.modo(qual, C)
	if qual == "livre" then return { modo = "Classic", min = C.ZOOM_LOBBY[1], max = C.ZOOM_LOBBY[2] } end
	if qual == "caido" then return { modo = "Classic", min = C.ZOOM_CAIDO[1], max = C.ZOOM_CAIDO[2] } end
	if qual == "espectador" then return { modo = "Classic", min = C.ZOOM_ASSISTIR[1], max = C.ZOOM_ASSISTIR[2] } end
	return Cam.PRIMEIRA
end

--- c = { cena (câmera roteirizada pedida), escondido, estado, modo } -> "cena" | "esconderijo" | "espectador" | "caido" | "livre" | "primeira"
function Cam.decidir(c)
	if c.cena then return "cena" end
	if c.modo == "LOBBY" then return "livre" end
	if c.estado == "morto" or c.estado == "fugiu" then return "espectador" end
	if c.escondido then return "esconderijo" end
	if c.estado == "caido" then return "caido" end
	return "primeira"
end
Cam.ROTEIRO = { cena = true, esconderijo = true } -- Scriptable; as outras deixam a câmera do Roblox calcular a base

local function clamp01(x) return math.clamp(x, 0, 1) end
--- entra e sai devagar
function Cam.suave(k)
	k = clamp01(k)
	return k * k * (3 - 2 * k)
end
--- fator da opção "Balanço da câmera"
function Cam.nivel(nome, C) return C.NIVEIS[nome] or C.NIVEIS[C.PADRAO] or 0.5 end

--- s = { qual, t, agora, fase, peso (0..1 andando), correndo, tens (0..1), dist (até ele), nivel, reduzir, tremores = { { amp, t0, dur } }, tranco (t0) }
---   -> { pos, pitch, yaw, roll, fov }: o mesmo estado dá sempre o mesmo resultado, tudo limitado
function Cam.efeitos(s, C)
	local e = { pos = Vector3.new(), pitch = 0, yaw = 0, roll = 0, fov = C.FOV }
	if s.qual == "livre" then e.fov = C.FOV_LOBBY end
	if s.qual ~= "primeira" and s.qual ~= "esconderijo" and s.qual ~= "caido" then return e end
	local k = Cam.nivel(s.nivel, C)
	if s.reduzir then k = math.min(k, C.NIVEIS.baixo or 0.5) end
	local agora = s.agora or s.t or 0
	if s.qual ~= "caido" and k > 0 then
		local peso = s.qual == "primeira" and clamp01(s.peso or 0) * (s.correndo and C.BOB_CORRER or 1) * k or 0
		local f = s.fase or 0
		e.pos = Vector3.new(math.cos(f) * C.BOB_LADO * peso, -(math.sin(f) ^ 2) * C.BOB * peso, 0)
		local r = C.RESPIRAR * (1 + clamp01(s.tens or 0)) * (s.correndo and 1.5 or 1) * k
		e.pitch = math.sin((s.t or 0) * 1.4) * r
		e.yaw = math.sin((s.t or 0) * 0.7) * r * 0.6
	end
	e.fov = C.FOV - C.FOV_APERTO * clamp01(1 - (s.dist or math.huge) / C.FOV_DIST) * (s.reduzir and 0.5 or 1) + (s.correndo and s.qual == "primeira" and C.FOV_CORRER * k or 0)
	if (s.nivel or C.PADRAO) ~= "desligado" then
		local a = 0
		for _, tr in ipairs(s.tremores or {}) do
			local x = 1 - (agora - tr[2]) / tr[3]
			if x > 0 and x <= 1 then a = a + tr[1] * x * x end
		end
		a = math.min(a, C.TREMOR_MAX) * (s.reduzir and 0.3 or 1)
		e.pitch = e.pitch + math.sin(agora * 37.3) * a
		e.yaw = e.yaw + math.sin(agora * 29.1 + 1.7) * a
		e.roll = e.roll + math.sin(agora * 23.7 + 0.4) * a * 0.5
		if s.tranco and not s.reduzir then -- susto: inclina para trás e aperta, some em TRANCO_DUR
			local x = 1 - (agora - s.tranco) / C.TRANCO_DUR
			if x > 0 and x <= 1 then
				e.pitch = e.pitch + C.TRANCO * x * x
				e.fov = e.fov - C.TRANCO_FOV * x * x
			end
		end
	end
	return e
end
function Cam.rotacao(e) return CFrame.Angles(e.pitch, e.yaw, e.roll) end

--- vinheta de perigo 0..1 pela distância até ele
function Cam.vinheta(dist, estado, C)
	local V = C.VINHETA
	local x = Cam.suave((V.LONGE - (dist or math.huge)) / (V.LONGE - V.PERTO)) * V.MAX
	if estado == "CHASE" then x = x + V.CACA * clamp01(1 - (dist or math.huge) / V.CACA_DIST) end
	return math.min(V.MAX, x)
end

--- câmera dentro do esconderijo: olho e frente vêm do servidor; yaw e pitch (rad) são do jogador, com limite por tipo de móvel
function Cam.esconderijo(tipo, olho, frente, yaw, pitch, C)
	local e = C.ESCONDERIJO[tipo] or C.ESCONDERIJO.armario
	local y, p = math.clamp(yaw, -math.rad(e.YAW), math.rad(e.YAW)), math.clamp(pitch, -math.rad(e.PITCH), math.rad(e.PITCH))
	return CFrame.lookAt(olho, olho + frente) * CFrame.Angles(0, y, 0) * CFrame.Angles(p, 0, 0), y, p
end

--- o que foi escrito no quadro anterior, para tirar antes da câmera do Roblox
function Cam.novoControle() return { escrito = nil, off = nil } end
local function igual(a, b) return (a.Position - b.Position).Magnitude < 1e-3 and a.LookVector:Dot(b.LookVector) > 1 - 1e-6 and a.UpVector:Dot(b.UpVector) > 1 - 1e-6 end
--- ANTES da câmera do Roblox: se a câmera ainda é a que escrevemos, devolve sem os efeitos
function Cam.limpar(ctl, cf, custom)
	local w, off = ctl.escrito, ctl.off
	ctl.escrito, ctl.off = nil, nil
	if w and off and custom and igual(cf, w) then return w * off:Inverse() end
	return cf
end
--- DEPOIS dela: base = o que ela calculou; de, k = mistura de uma troca de câmera; perto = a base trazida para dentro da parede
function Cam.compor(ctl, base, e, de, k, perto)
	local final = (perto or base) * CFrame.new(e.pos) * Cam.rotacao(e)
	if de and k and k < 1 then final = de:Lerp(final, Cam.suave(k)) end
	ctl.escrito, ctl.off = final, base:Inverse() * final
	return final
end

return Cam

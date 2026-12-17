-- NOITE SEM NATAL: primeira pessoa (Story: NOITE-MEDO, pedido do dono "o jogo tem que ser em primeira pessoa"). PURO.
-- modo(servidor, estado): o CameraMode do jogador. PARTIDA/DEV = primeira pessoa travada; caído/apagado = câmera livre
-- (olhar em volta, assistir os amigos); LOBBY = livre (ver os outros nos ônibus).
-- decidir(c): qual câmera o cliente desenha neste quadro; tudo que não é uma sobreposição volta a "primeira" (Custom,
-- que o CameraMode trava em primeira pessoa na partida).
local Cam = {}

Cam.PRIMEIRA = { modo = "LockFirstPerson", min = 0.5, max = 0.5 }
Cam.LIVRE = { modo = "Classic", min = 4, max = 16 }
-- NOITE-CAMERA: zoom mínimo 6 no lobby (com 0,5 a câmera herdava o zoom da primeira pessoa do StarterPlayer e ficava
-- "colada" na cabeça; no celular o modo Follow girava junto com o boneco = a câmera chicoteando)
Cam.LOBBY = { modo = "Classic", min = 6, max = 22 }

--- CameraMode e zoom para o modo do servidor e o estado do jogador
function Cam.modo(servidor, estado)
	if servidor == "LOBBY" then return Cam.LOBBY end
	if estado == "caido" or estado == "apagado" then return Cam.LIVRE end
	return Cam.PRIMEIRA
end

--- aplica no jogador (Player real: CameraMode/zoom; falso do smoke: campos da tabela) -> a tabela aplicada
function Cam.aplicar(plr, servidor, estado)
	local m = Cam.modo(servidor, estado)
	if typeof(plr) == "Instance" then
		pcall(function()
			plr.CameraMode = Enum.CameraMode[m.modo]
			plr.CameraMinZoomDistance = m.min
			plr.CameraMaxZoomDistance = m.max
			-- toque: Classic (o padrão do celular é Follow, que gira a câmera atrás do boneco a cada virada do analógico)
			plr.DevTouchCameraMode = Enum.DevTouchCameraMovementMode.Classic
		end)
	else
		plr.CameraMode, plr.CameraMinZoomDistance, plr.CameraMaxZoomDistance = m.modo, m.min, m.max
		plr.DevTouchCameraMode = "Classic"
	end
	return m
end

--- c = { tela, voltarPara, pegou, cena, escondido (spot conhecido), estado, modo } ->
--- "pegou" | "cena" | "menu" | "esconderijo" | "espectador" | "caido" | "primeira" | "livre" (lobby)
function Cam.decidir(c)
	if c.pegou then return "pegou" end
	if c.cena then return "cena" end
	if c.tela == "menu" or c.tela == "creditos" or (c.tela == "config" and c.voltarPara ~= "saguao") then return "menu" end
	if c.escondido then return "esconderijo" end
	if c.modo == "LOBBY" then return "livre" end
	if c.estado == "apagado" then return "espectador" end
	if c.estado == "caido" then return "caido" end
	return "primeira"
end

--- câmeras roteirizadas (Scriptable); as outras usam Custom (o CameraMode decide primeira/terceira pessoa)
Cam.ROTEIRO = { pegou = true, cena = true, menu = true, esconderijo = true }

-- ===================================================================================== NOITE-CAMERA
-- Causa do "a câmera fica desestabilizando": a câmera do Roblox lê Camera.CFrame.LookVector no começo de cada quadro;
-- os efeitos (respiração, tremor do susto/pegou) eram multiplicados POR CIMA e nunca tirados, então cada quadro somava ao
-- anterior (deriva e chicote). Agora: efeitos = função pura do estado (Cam.efeitos), aplicados uma vez depois da câmera do
-- Roblox (Cam.compor) e retirados antes do próximo quadro (Cam.limpar).

local function clamp01(x) return math.clamp(x, 0, 1) end

--- fator do nível "Balanço da câmera" (normal/baixo/desligado; desconhecido = padrão)
function Cam.nivel(nome, C)
	return C.NIVEIS[nome] or C.NIVEIS[C.PADRAO] or 0.5
end

--- s = { qual, modo, t, agora, fase, peso (0..1 do balanço andando), correndo, tens (0..1), dist, nivel, reduzir,
---       tremores = { {amp, t0, dur} }, tranco (t0 ou nil) }  ->  { pos (Vector3 local), pitch, yaw, roll, fov }
--- Puro: o mesmo estado dá sempre o mesmo resultado; tudo limitado (nunca soma ao quadro anterior).
function Cam.efeitos(s, C)
	local e = { pos = Vector3.new(), pitch = 0, yaw = 0, roll = 0, fov = C.FOV }
	if s.modo == "LOBBY" or (s.qual ~= "primeira" and s.qual ~= "caido") then return e end
	local k = Cam.nivel(s.nivel, C)
	if s.reduzir then k = math.min(k, C.NIVEIS.baixo or 0.5) end
	local agora = s.agora or s.t or 0
	if s.qual == "primeira" and k > 0 then
		local peso = clamp01(s.peso or 0) * (s.correndo and C.BOB_CORRER or 1) * k
		local f = s.fase or 0
		e.pos = Vector3.new(math.cos(f) * C.BOB_LADO * peso, -(math.sin(f) ^ 2) * C.BOB * peso, 0)
		local r = C.RESPIRAR * (1 + clamp01(s.tens or 0)) * (s.correndo and 1.5 or 1) * k
		e.pitch = math.sin((s.t or 0) * 1.4) * r
		e.yaw = math.sin((s.t or 0) * 0.7) * r * 0.6
	end
	-- perto dele o campo de visão aperta (no máximo FOV_APERTO graus)
	local perto = clamp01(1 - (s.dist or math.huge) / C.FOV_DIST)
	e.fov = C.FOV - C.FOV_APERTO * perto * (s.reduzir and 0.5 or 1)
	-- tremor só em eventos, sumindo rápido (quadrático); ruído determinístico do tempo (nunca acumula)
	if (s.nivel or C.PADRAO) ~= "desligado" then
		local a = 0
		for _, tr in ipairs(s.tremores or {}) do
			local x = 1 - (agora - tr[2]) / tr[3]
			if x > 0 and x <= 1 then a = a + tr[1] * x * x end
		end
		a = math.min(a, C.TREMOR_MAX) * (s.reduzir and 0.3 or 1)
		e.pitch += math.sin(agora * 37.3) * a
		e.yaw += math.sin(agora * 29.1 + 1.7) * a
		e.roll += math.sin(agora * 23.7 + 0.4) * a * 0.5
		-- o tranco do susto: inclina para trás e aperta, some em TRANCO_DUR
		if s.tranco and not s.reduzir then
			local x = 1 - (agora - s.tranco) / C.TRANCO_DUR
			if x > 0 and x <= 1 then
				e.pitch += C.TRANCO * x * x
				e.fov -= C.TRANCO_FOV * x * x
			end
		end
	end
	return e
end

--- CFrame de rotação dos efeitos
function Cam.rotacao(e) return CFrame.Angles(e.pitch, e.yaw, e.roll) end

--- vinheta vermelha de perigo 0..1 pela distância real ao Sombra (e caçada de perto); 0 com ele longe
function Cam.vinheta(dist, estadoSombra, C)
	local V = C.VINHETA
	local p = clamp01((V.LONGE - (dist or math.huge)) / (V.LONGE - V.PERTO))
	local x = p * p * (3 - 2 * p) * V.MAX
	if estadoSombra == "CHASE" then x = x + V.CACA * clamp01(1 - (dist or math.huge) / V.CACA_DIST) end
	return math.min(V.MAX, x)
end

--- suavização 0..1 (entra e sai devagar)
function Cam.suave(k) k = clamp01(k) return k * k * (3 - 2 * k) end

--- estado do controle (um por cliente): o que escrevemos no quadro anterior, para tirar antes da câmera do Roblox
function Cam.novoControle() return { escrito = nil, off = nil } end

local function igual(a, b)
	return (a.Position - b.Position).Magnitude < 1e-3 and a.LookVector:Dot(b.LookVector) > 1 - 1e-6 and a.UpVector:Dot(b.UpVector) > 1 - 1e-6
end

--- ANTES da câmera do Roblox: se a câmera ainda é a que escrevemos, devolve a câmera sem os efeitos; senão (outro
--- script escreveu, ou câmera roteirizada) não mexe. -> CFrame a usar
function Cam.limpar(ctl, cf, custom)
	local w, off = ctl.escrito, ctl.off
	ctl.escrito, ctl.off = nil, nil
	if w and off and custom and igual(cf, w) then return w * off:Inverse() end
	return cf
end

--- DEPOIS da câmera do Roblox: base = o que ela calculou; e = Cam.efeitos; de/k = mistura de uma troca de câmera
--- (de:Lerp(final, k)). -> CFrame final (escrito uma vez por quadro)
function Cam.compor(ctl, base, e, de, k)
	local final = base * CFrame.new(e.pos) * Cam.rotacao(e)
	if de and k and k < 1 then final = de:Lerp(final, Cam.suave(k)) end
	ctl.escrito, ctl.off = final, base:Inverse() * final
	return final
end

return Cam

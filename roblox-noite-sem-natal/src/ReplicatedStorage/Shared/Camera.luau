-- NOITE SEM NATAL: primeira pessoa (Story: NOITE-MEDO, pedido do dono "o jogo tem que ser em primeira pessoa"). PURO.
-- modo(servidor, estado): o CameraMode do jogador. PARTIDA/DEV = primeira pessoa travada; caído/apagado = câmera livre
-- (olhar em volta, assistir os amigos); LOBBY = livre (ver os outros nos ônibus).
-- decidir(c): qual câmera o cliente desenha neste quadro; tudo que não é uma sobreposição volta a "primeira" (Custom,
-- que o CameraMode trava em primeira pessoa na partida).
local Cam = {}

Cam.PRIMEIRA = { modo = "LockFirstPerson", min = 0.5, max = 0.5 }
Cam.LIVRE = { modo = "Classic", min = 4, max = 16 }
Cam.LOBBY = { modo = "Classic", min = 0.5, max = 20 }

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
		end)
	else
		plr.CameraMode, plr.CameraMinZoomDistance, plr.CameraMaxZoomDistance = m.modo, m.min, m.max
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

--- balanço da cabeça andando/correndo: fase (rad) e velocidade (studs/s) -> deslocamento local da câmera
function Cam.balanco(fase, vel, correndo)
	if vel < 1 then return Vector3.new() end
	local a = math.clamp(vel / 21, 0, 1) * (correndo and 1.6 or 1)
	return Vector3.new(math.cos(fase) * 0.08 * a, -math.abs(math.sin(fase)) * 0.13 * a, 0)
end

return Cam

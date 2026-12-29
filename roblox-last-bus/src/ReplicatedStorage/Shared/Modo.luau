-- Modo: um lugar só, dois modos (Story: LASTBUS-SALAS). Servidor público (ou privado com dono) = TERMINAL, onde as salas se formam; servidor
-- reservado pela sala = VIAGEM, só dela. ServerStorage atributo ModoDev = "TERMINAL" | "VIAGEM" força o modo (Studio, testes).
local Modo = {}
Modo.VALIDOS = { TERMINAL = true, VIAGEM = true }

--- info = { privado = game.PrivateServerId, dono = game.PrivateServerOwnerId, forcado = atributo ModoDev }
function Modo.detectar(info)
	if type(info.forcado) == "string" and Modo.VALIDOS[info.forcado] then return info.forcado end
	if type(info.privado) == "string" and info.privado ~= "" and (info.dono == 0 or info.dono == nil) then return "VIAGEM" end
	return "TERMINAL"
end

return Modo

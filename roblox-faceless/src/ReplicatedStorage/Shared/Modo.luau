-- Modo: um lugar só, dois modos (Story: FACELESS-SISTEMAS). Servidor público = LOBBY (elevadores); servidor reservado = PARTIDA (o hotel).
-- DEV = a partida sem viagem (testes, smoke, Studio). ServerStorage atributo ModoDev = "DEV" | "LOBBY" | "PARTIDA" força o modo.
local Modo = {}
Modo.VALIDOS = { LOBBY = true, PARTIDA = true, DEV = true }

--- info = { privado = game.PrivateServerId, dono = game.PrivateServerOwnerId, forcado = atributo ModoDev, studio = bool }
function Modo.detectar(info)
	info = info or {}
	if type(info.forcado) == "string" and Modo.VALIDOS[info.forcado] then return info.forcado end
	if type(info.privado) == "string" and info.privado ~= "" and (info.dono == 0 or info.dono == nil) then return "PARTIDA" end
	return "LOBBY" -- público, e servidor privado com dono (VIP): lobby só dos amigos dele
end

return Modo

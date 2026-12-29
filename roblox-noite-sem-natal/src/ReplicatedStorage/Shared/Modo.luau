-- NOITE SEM NATAL: em que modo este servidor roda (Story: NOITE-LOBBY). Um lugar só, dois modos (técnica padrão do
-- Roblox): servidor público = LOBBY (ônibus/salas); servidor reservado (TeleportService:ReserveServer) = PARTIDA (a vila,
-- começa quando a sala chega). DEV = a partida antiga com votação no saguão da vila (Studio, testes e o smoke real):
-- ServerStorage atributo ModoDev = "DEV" | "LOBBY" | "PARTIDA" força o modo.
local Modo = {}
Modo.VALIDOS = { LOBBY = true, PARTIDA = true, DEV = true }

--- info = { privado = game.PrivateServerId, dono = game.PrivateServerOwnerId, forcado = atributo ModoDev }
function Modo.detectar(info)
	info = info or {}
	if type(info.forcado) == "string" and Modo.VALIDOS[info.forcado] then return info.forcado end
	if type(info.privado) == "string" and info.privado ~= "" and (info.dono == 0 or info.dono == nil) then return "PARTIDA" end
	return "LOBBY" -- público (e servidor VIP com dono: também lobby, os ônibus funcionam igual)
end

return Modo

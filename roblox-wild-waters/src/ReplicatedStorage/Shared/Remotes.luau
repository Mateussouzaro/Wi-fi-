-- Wild Waters: remotos (ReplicatedStorage.Remotos). Story: WILD-FATIA.
-- Aviso (servidor -> cliente): { chave = "barco_pronto" | "espera" | "limite" | "sem_vaga" }.
local Remotes = {}
Remotes.PASTA = "Remotos"
Remotes.EVENTOS = { "Aviso" }
-- WILD-PESCA (anexado):
--   Pesca (cliente -> servidor): ("lancar", dir: Vector3, forca: number) | ("puxar") | ("segurar", bool) | ("recolher")
--   PescaEvento (servidor -> dono): { tipo = "lancou" | "invalido" | "sombra" | "mordida" | "fisgada" | "perdeu_isca" |
--     "briga" | "fim", ... } (ServidorPesca documenta os campos)
--   Dados (servidor -> cliente): { dinheiro, xp, nivel, xpNivel, xpProx, peixes = { [uid] = peixe }, max, protegerRaros }
--   Mercado (cliente -> servidor): ("vender", uid) | ("vender_sel", { uid }) | ("vender_tudo", proteger: bool) |
--     ("favorito", uid) | ("estado")
table.insert(Remotes.EVENTOS, "Pesca")
table.insert(Remotes.EVENTOS, "PescaEvento")
table.insert(Remotes.EVENTOS, "Dados")
table.insert(Remotes.EVENTOS, "Mercado")

--- Cria (ou reaproveita) a pasta de remotos.
function Remotes.criar(pai)
	local pasta = pai:FindFirstChild(Remotes.PASTA) or Instance.new("Folder")
	pasta.Name = Remotes.PASTA
	for _, n in ipairs(Remotes.EVENTOS) do
		if not pasta:FindFirstChild(n) then
			local r = Instance.new("RemoteEvent")
			r.Name = n
			r.Parent = pasta
		end
	end
	pasta.Parent = pai
	return pasta
end

return Remotes

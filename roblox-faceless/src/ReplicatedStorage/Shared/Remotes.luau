-- Remotes: os canais (Story: FACELESS-SISTEMAS). O cliente só PEDE (Acao); o servidor valida tipo, estado, distância e frequência.
--   Acao    cliente -> servidor: (nome, valor) ver Modules/Partida.acao e Modules/Lobby.acao
--   Estado  servidor -> todos:   resumo da rodada e do capítulo (quando muda, no máximo 5 por segundo)
--   Evento  servidor -> cliente: { tipo = ... } uma vez só (som, legenda, aviso, fita, elevador)
--   Olhar   cliente -> servidor: direção da câmera (sem garantia de entrega, 6 por segundo)
local Remotes = {}
Remotes.EVENTOS = { "Acao", "Estado", "Evento" }

function Remotes.criar(RS)
	local pasta = RS:FindFirstChild("Remotos") or Instance.new("Folder")
	pasta.Name = "Remotos"
	for _, n in ipairs(Remotes.EVENTOS) do
		if not pasta:FindFirstChild(n) then
			local r = Instance.new("RemoteEvent")
			r.Name = n
			r.Parent = pasta
		end
	end
	if not pasta:FindFirstChild("Olhar") then
		local r = Instance.new("UnreliableRemoteEvent")
		r.Name = "Olhar"
		r.Parent = pasta
	end
	pasta.Parent = RS
	return pasta
end

return Remotes

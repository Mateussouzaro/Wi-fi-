-- NOITE SEM NATAL: remotos (Story: NOITE-FATIA). O cliente só PEDE (Acao); o servidor valida e decide.
--   Acao      cliente -> servidor: ("votar", bool) ("correr", bool) ("lanterna") ("sair") ("respirar", "ok"|"falhou") ("ler", i)
--   Rodada    servidor -> todos:   resumo da rodada + objetivos
--   Evento    servidor -> clientes: { tipo = "medo" | "aviso" | "respirar" | "pagina" | "pegou" | "fim" | "esconder" ... }
local Remotes = {}
Remotes.EVENTOS = { "Acao", "Rodada", "Evento" }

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
	pasta.Parent = RS
	return pasta
end

return Remotes

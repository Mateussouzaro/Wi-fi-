-- Wild Waters: remotos (ReplicatedStorage.Remotos). Story: WILD-FATIA.
-- Aviso (servidor -> cliente): { chave = "barco_pronto" | "espera" | "limite" | "sem_vaga" }.
local Remotes = {}
Remotes.PASTA = "Remotos"
Remotes.EVENTOS = { "Aviso" }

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

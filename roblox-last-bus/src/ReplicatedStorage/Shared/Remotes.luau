-- Remotes: os canais (Story: LASTBUS-BASE). O cliente só PEDE; o servidor valida tipo, estado, distância e frequência.
--   Acao    cliente -> servidor: (nome, a, b) ver Modules/Partida.acao
--   Evento  servidor -> cliente: { t = ... } uma vez só (aviso, legenda, buzina, raio, frase, fim)
--   Passo   cliente -> servidor: posição de quem está dentro do ônibus (sem garantia de entrega, até 12 por segundo)
-- O estado contínuo vai em atributos: ReplicatedStorage.Estado, o modelo do ônibus e cada Player (chegam sozinhos a quem entra depois).
local Remotes = {}

function Remotes.criar(RS)
	local pasta = RS:FindFirstChild("Remotos") or Instance.new("Folder")
	pasta.Name = "Remotos"
	for n, classe in pairs({ Acao = "RemoteEvent", Evento = "RemoteEvent", Passo = "UnreliableRemoteEvent" }) do
		if not pasta:FindFirstChild(n) then
			local r = Instance.new(classe)
			r.Name = n
			r.Parent = pasta
		end
	end
	pasta.Parent = RS
	if not RS:FindFirstChild("Estado") then
		local e = Instance.new("Configuration")
		e.Name = "Estado"
		e.Parent = RS
	end
	return pasta
end

return Remotes

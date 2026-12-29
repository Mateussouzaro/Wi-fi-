-- Previa: monta a cidade parada no Roblox Studio, sem jogar (Story: LASTBUS-CIDADE). Na barra de comando:
--   require(game.ServerStorage.Modules.Previa).montar()      -> pasta workspace.Previa (pode olhar, medir e editar)
--   require(game.ServerStorage.Modules.Previa).limpar()
local P = {}

function P.limpar()
	local f = workspace:FindFirstChild("Previa")
	if f then f:Destroy() end
end

--- semente = qual sorteio de prédios (padrão 7)
function P.montar(semente)
	P.limpar()
	local M = script.Parent
	local Mapa, Kit = require(M.Mapa), require(M.Kit)
	local Rota = require(game:GetService("ReplicatedStorage").Shared.Rota)
	local pasta = Mapa.comeca(semente or 7)
	local falta = 1
	while falta > 0 do falta = Mapa.passo(1900, { 0, 1900, 3800 }, -1e9, 5) end
	for _, q in ipairs({ { "onibus", "rodoviaria.Onibus1" } }) do
		local a = Rota.pontos(q[2])[1]
		local m = require(M.OnibusModelo).monta(CFrame.new(a[1], a[2], a[3]) * CFrame.Angles(0, math.rad(a[4]), 0))
		m.Parent = pasta
	end
	pasta.Name = "Previa"
	require(M.Ambiente).aplica()
	print("Prévia montada em workspace.Previa. Peças diferentes no kit: " .. #Kit.lista())
	return pasta
end

return P

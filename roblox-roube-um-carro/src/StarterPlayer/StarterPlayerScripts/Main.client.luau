-- Cliente do Roube um Carro (etapa E, Story: ROUBE-E). Liga a interface: UI/App cria o estado, os painéis e as
-- telas (HUD, menu, garagem, concessionária, raridades, melhorias, ranking, ajustes, roubo, etiquetas da esteira).
-- Só usa Shared/Remotes para falar com o servidor; texto só de Shared/Textos.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Remotes = require(RS.Shared.Remotes)

local remotos = Remotes.obter(RS)
-- (o teste de contrato roda este script solto, sem a pasta UI: aí só devolve os remotos)
if script.Parent then
	local UI = script.Parent:WaitForChild("UI")
	remotos.app = require(UI.App).iniciar({ remotos = remotos, jogador = Players.LocalPlayer, pastaUI = UI })
end

return remotos

-- Cliente do Roube um Carro (etapa E, Story: ROUBE-E). Liga a interface: UI/App cria o estado, os painéis e as
-- telas (HUD, menu, garagem, concessionária, raridades, melhorias, ranking, ajustes, roubo, etiquetas da esteira).
-- Só usa Shared/Remotes para falar com o servidor; texto só de Shared/Textos.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Remotes = require(RS.Shared.Remotes)

local UI = script.Parent:WaitForChild("UI")
local app = require(UI.App).iniciar({ remotos = Remotes.obter(RS), jogador = Players.LocalPlayer, pastaUI = UI })

return app

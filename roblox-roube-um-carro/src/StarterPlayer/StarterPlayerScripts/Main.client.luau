-- STUB da etapa A. Dono: etapa E. Liga a interface: Remotes.obter, depois UI/Tema, HUD, MenuPrincipal, Veiculos,
-- Inventario, Raridades, RouboUI, Notificacoes, Loja, UpgradesUI, Ranking, Configuracoes, EventosUI, Etiquetas,
-- Efeitos, Tutorial (plan.md §2). Só usa Shared/Remotes para falar com o servidor; texto só de Shared/Textos.
local RS = game:GetService("ReplicatedStorage")
local Remotes = require(RS.Shared.Remotes)

local remotos = Remotes.obter(RS)

return remotos

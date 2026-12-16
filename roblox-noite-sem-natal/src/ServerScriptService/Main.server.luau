-- NOITE SEM NATAL: ponto de entrada do servidor (esqueleto). Story: NOITE-SOMBRA
-- O Sombra é carregado por InsertService a partir de Ids.modelos.sombra_corpo (ver PROJECT_CONTEXT.md).
local Ids = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Ids"))
print("[NoiteSemNatal] servidor iniciado; universo", Ids.universo)

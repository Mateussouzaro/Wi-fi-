-- STUB da etapa A. Dono: etapa C. Liga tudo, nesta ordem (C completa os passos marcados):
-- 1. Remotes.criar(ReplicatedStorage)          (feito aqui)
-- 2. MapBuilder.build(workspace) -> MapHandle    (feito aqui)
-- 3. PlayerData, Robux (ProcessReceipt), AntiAbuso
-- 4. GarageService(mapa.garagens), Renda, Esteira(mapa.esteira), Concessionaria, RouboService, Upgrades, Eventos, Progresso
-- 5. Players.PlayerAdded/PlayerRemoving (+ os que já entraram), game:BindToClose (salva todos)
local RS = game:GetService("ReplicatedStorage")
local Modules = game:GetService("ServerStorage").Modules

local Remotes = require(RS.Shared.Remotes)
local MapBuilder = require(Modules.MapBuilder)

Remotes.criar(RS)
local mapa = MapBuilder.build(workspace)

return mapa

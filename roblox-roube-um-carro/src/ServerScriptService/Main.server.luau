-- Servidor do Roube um Carro: todo o boot está em ServerStorage.Modules.Boot (design/plan-v2.md §1.2). ROUBE-V2-G1b.
local Boot = require(game:GetService("ServerStorage").Modules.Boot)
return Boot.iniciar({})

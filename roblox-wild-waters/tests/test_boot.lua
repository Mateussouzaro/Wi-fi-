-- WILD-FATIA: Boot.iniciar no mock com um recorte do terreno: doca + spawn, remotos, barcos, vegetação,
-- Diagnostico sem erros; um passo do Heartbeat roda.
dofile("tests/comum.lua")
local Boot = require(MODS.Boot)
require(MODS.BarcoModelo).carregar = function() error("sem rede") end
local H = Boot.iniciar({ teste = true, areaTerreno = { -64, 64, -128, 128 }, vegetacaoJa = true, esperar = function() end })
local D = H.diagnostico
for _, e in ipairs(D.erros) do print("ERRO", e) end
check(#D.erros == 0, "boot sem erros")
check(D.doca and workspace:FindFirstChild("Doca") and workspace.Doca:FindFirstChild("SpawnDoca"), "doca com SpawnLocation")
check(D.remotos == #require(SHARED.Remotes).EVENTOS and RS:FindFirstChild("Remotos"), "remotos criados")
check(D.terreno and D.terreno.agua > 0, "terreno com água")
check(D.vegetacao and D.vegetacao.partes > 0, "vegetação no recorte (" .. tostring(D.vegetacao and D.vegetacao.partes) .. " partes)")
check(H.ctx.barcos ~= nil and #H.ctx.vagas == require(SHARED.Config).DOCA.VAGAS, "serviço de barcos com as vagas da doca")
check(pcall(H.passo, 1 / 60), "Heartbeat roda")
local bf = game:GetService("ServerStorage"):FindFirstChild("Diagnostico")
local d2 = bf and bf.OnInvoke()
check(d2 and d2.spawn == true and d2.partes > 50, "Diagnostico: spawn e partes")
check(workspace:GetAttribute("ServidorPronto") == true, "ServidorPronto")
check(Boot.iniciar({}) == H, "iniciar é idempotente")
FIM()

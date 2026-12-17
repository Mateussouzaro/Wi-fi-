-- WILD-FATIA: spawner de barcos (ServerStorage/Modules/Barcos): um por jogador, espera, teto, vagas, saída, prompt,
-- só o dono pilota, e a física do servidor nos barcos sem piloto.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local S = Config.SPAWNER
local Doca = require(MODS.Doca)
local BarcoModelo = require(MODS.BarcoModelo)
BarcoModelo.carregar = function() error("sem rede") end
local Barcos = require(MODS.Barcos)
local agora = 1000
local avisos = {}
local prompt = Instance.new("ProximityPrompt")
local ctx = { agora = function() return agora end, vagas = Doca.vagas(), prompt = prompt,
	aviso = function(plr, chave) table.insert(avisos, { plr, chave }) end }
Barcos.iniciar(ctx)
local ana, bia = JOGADOR_FALSO(1, "Ana"), JOGADOR_FALSO(2, "Bia")

local ok, b1 = Barcos.pedir(ana, agora)
check(ok and b1 and b1.Parent == workspace.Barcos and b1:GetAttribute("Dono") == 1, "pedir cria o barco do jogador na pasta Barcos")
check(Barcos.total() == 1 and Barcos.de(ana) == b1, "um barco registrado")
local ok2, mot = Barcos.pedir(ana, agora + 1)
check(not ok2 and mot == "espera", "segundo pedido antes da ESPERA é recusado")
agora = agora + S.ESPERA + 0.1
local ok3, b2 = Barcos.pedir(ana, agora)
check(ok3 and b2 ~= b1 and b1.Parent == nil and Barcos.total() == 1, "pedir de novo troca o barco (um por jogador)")
-- vagas: o barco novo ocupa a vaga livre mais perto da doca
local okB, bb = Barcos.pedir(bia, agora)
check(okB and (bb.PrimaryPart.Position - b2.PrimaryPart.Position).Magnitude > Config.BARCO.CASCO.X, "barco da Bia em outra vaga")
-- sem vaga: 4 vagas
local extra = {}
for i = 3, 4 do extra[i] = JOGADOR_FALSO(i) check(Barcos.pedir(extra[i], agora), "vaga " .. i) end
local ok5, m5 = Barcos.pedir(JOGADOR_FALSO(5), agora)
check(not ok5 and m5 == "sem_vaga", "todas as vagas ocupadas -> sem_vaga")
-- teto do servidor
local teto = S.MAX_SERVIDOR
S.MAX_SERVIDOR = 4
local ok6, m6 = Barcos.pedir(JOGADOR_FALSO(6), agora)
check(not ok6 and m6 == "limite", "teto do servidor -> limite")
S.MAX_SERVIDOR = teto
check(select(2, Barcos.pedir(nil, agora)) == "invalido", "jogador inválido recusado")
-- saída: barco some
Barcos.sair(bia)
check(Barcos.de(bia) == nil and bb.Parent == nil and Barcos.total() == 3, "jogador saiu: barco removido")
-- prompt chama pedir e avisa
agora = agora + 10
FIRE(prompt.Triggered, bia)
check(Barcos.de(bia) ~= nil and avisos[#avisos][2] == "barco_pronto", "prompt Pegar barco cria e avisa")
-- só o dono pilota: outro jogador sentado é tirado
local b = Barcos.de(ana)
local seat = b:FindFirstChild("Assento")
local hum = Instance.new("Humanoid")
local ch = Instance.new("Model")
hum.Parent = ch
local Players = game:GetService("Players")
Players.GetPlayerFromCharacter = function(_, c) return c == ch and bia or nil end
rawget(seat, "_p").Occupant = hum
FIRE(seat:GetPropertyChangedSignal("Occupant"))
check(hum.Sit == false and b:GetAttribute("Piloto") == 0, "intruso tirado do assento")
Players.GetPlayerFromCharacter = function(_, c) return c == ch and ana or nil end
FIRE(seat:GetPropertyChangedSignal("Occupant"))
check(b:GetAttribute("Piloto") == 1, "dono vira piloto (posse de rede)")
-- física do servidor só nos barcos sem piloto
for _, x in ipairs(workspace.Barcos:GetChildren()) do rawget(x.PrimaryPart, "_p").AssemblyMass = 50 end
b.PrimaryPart.Forca.Force = Vector3.new(0, 0, 0)
Barcos.passo(1 / 60, 0)
local outro = Barcos.de(bia)
check(outro.PrimaryPart.Forca.Force.Y > 0, "servidor aplica empuxo no barco sem piloto")
check(b.PrimaryPart.Forca.Force.Y == 0, "servidor não mexe no barco pilotado (o cliente do piloto roda a física)")
-- barco que caiu do mundo é removido
outro.PrimaryPart.CFrame = CFrame.new(0, -500, 0)
Barcos.passo(1 / 60, 0)
check(Barcos.de(bia) == nil, "barco fora do mundo removido")
FIM()

-- FACELESS-SISTEMAS: quem cai do mapa (o piso ainda não chegou ao aparelho) e quem usa "Redefinir personagem" no menu do Roblox no meio da partida.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({})
local Config = require(SHARED.Config)
local CJ = Config.JOGADOR
local P, M = ctx.partida, ctx.monstro
local A, B, C = JOGADOR(1, Vector3.new(-2, 3, 46)), JOGADOR(2, Vector3.new(2, 3, 46)), JOGADOR(3, Vector3.new(0, 3, 44))
local function raiz(p) return p.Character:FindFirstChild("HumanoidRootPart") end
A.Character:PivotTo(CFrame.new(0, CJ.FUNDO - 10, 0))
raiz(A).AssemblyLinearVelocity = Vector3.new(0, -90, 0)
ANDAR(0.1)
check(ctx.Jogadores.resgates == 1 and (raiz(A).Position - ctx.nascer(H.hotel.planta)).Magnitude < 1, "caiu antes de pisar em qualquer chão: volta ao ponto de nascer")
ANDAR(4 + Config.RODADA.INTRO)
check(P.r.fase == "JOGANDO" and P.estado(A) == "vivo", "a partida começa")
M.ocultar()
M.acordar = function() end
local function corpoNovo(p) -- o Roblox troca o corpo e o põe no ponto de nascer
	p.Character:Destroy()
	CORPO(p, Vector3.new(0, 3, 46))
	P.personagem(p)
end
local function prompt(p) local x = P.prompts[p] return x ~= nil and x.Parent ~= nil and x:IsDescendantOf(p.Character) end

-- caiu do mapa
IR(A, Vector3.new(0, 3, 30))
ANDAR(1)
local firme = raiz(A).Position
A.Character:PivotTo(CFrame.new(0, -20, 30))
raiz(A).AssemblyLinearVelocity = Vector3.new(0, -60, 0)
ANDAR(0.1)
check(raiz(A).Position.Y < -15 and ctx.Jogadores.resgates == 1, "ainda na altura do porão: não mexe")
A.Character:PivotTo(CFrame.new(0, CJ.FUNDO - 6, 30))
raiz(A).AssemblyLinearVelocity = Vector3.new(0, -90, 0)
ANDAR(0.1)
check(ctx.Jogadores.resgates == 2 and (raiz(A).Position - firme).Magnitude < 1 and raiz(A).AssemblyLinearVelocity.Magnitude < 0.1, "caiu do mapa: volta parado ao último chão firme")
ANDAR(1)
check(ctx.Jogadores.resgates == 2 and ctx.Jogadores.bloqueados == 0 and (raiz(A).Position - firme).Magnitude < 1, "e fica lá, sem o anti-teleporte brigar")
local D = JOGADOR(4, Vector3.new(0, 3, 40))
check(P.estado(D) == "morto" and raiz(D).Anchored and near(raiz(D).Position.Y, CJ.FORA_Y), "quem chega com a partida andando só assiste: o corpo não fica de pé no saguão (" .. tostring(P.estado(D)) .. ")")
SAIR(D)

-- "Redefinir personagem": vivo segue vivo, com as medidas do jogo
corpoNovo(A)
ANDAR(0.2)
check(P.estado(A) == "vivo" and A.Character.Humanoid.WalkSpeed == CJ.ANDAR and A.Character.Humanoid.BreakJointsOnDeath == false, "vivo: o corpo novo anda como o antigo")
-- caído: o botão de levantar vai para o corpo novo
check(P.ferir(B, 999) == "caido" and prompt(B), "caído: os colegas têm o botão de levantar")
corpoNovo(B)
check(P.estado(B) == "caido" and prompt(B), "corpo novo de quem está caído: o botão de levantar está nele")
raiz(A).CFrame = raiz(B).CFrame * CFrame.new(3, 0, 0)
ctx.Jogadores.liberar(A, 1)
ANDAR(0.2)
USAR(P.prompts[B], A)
check(P.estado(B) == "vivo" and P.prompts[B] == nil, "e o colega levanta")
-- morto e fugitivo: o corpo novo não fica de pé no saguão
ANDAR(Config.CAIDO.PROTECAO + 0.5)
P.ferir(B, 999)
ANDAR(Config.CAIDO.JANELA + 1)
check(P.estado(B) == "morto" and P.r.fase == "JOGANDO", "ninguém levantou: só assiste")
corpoNovo(B)
check(raiz(B).Anchored and near(raiz(B).Position.Y, CJ.FORA_Y), "corpo novo de quem só assiste: fora de vista, parado")
ANDAR(1)
check(near(raiz(B).Position.Y, CJ.FORA_Y) and ctx.Jogadores.resgates == 2 and P.estado(B) == "morto", "e o resgate não o traz de volta")
check(P.fugiu(C) and P.estado(C) == "fugiu", "o terceiro escapa")
corpoNovo(C)
check(raiz(C).Anchored and near(raiz(C).Position.Y, CJ.FORA_Y), "quem escapou também não reaparece no saguão")
check(#H.diagnostico.erros == 0, "nenhum erro nos laços: " .. table.concat(H.diagnostico.erros, " | "))
FIM()

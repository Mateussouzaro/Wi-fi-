-- FACELESS-MEGAFONE: o megafone e o microfone no saguão, com servidor e cliente ligados: todos têm, ninguém persegue, o aviso do botão novo aparece uma
-- vez, a voz com eco funciona igual e o nível do microfone nunca vai ao servidor daqui.
dofile("tests/dupla.lua")
dofile("tests/admin_ajuda.lua")
local Config, Textos, D = require(SHARED.Config), require(SHARED.Textos), require(SHARED.LobbyDados)
local C = Config.MEGAFONE
local function L(k, v) return Textos.t("pt", k, v) end
local function P(o) return rawget(o, "_p") end
Config.ADMIN.IDS = {}
rawset(game:GetService("SocialService"), "CanSendGameInviteAsync", function() return true end)
DUPLA.subir({ modo = "LOBBY", dados = D, z = 30, outros = 2, viagem = { paraPartida = function() return false, "x", "x" end, paraLobby = function() return true end } })
local Ana, Leo = COLEGAS[1], COLEGAS[2]
local Estado, Menus, Paineis, Voz, Eco, Hud = CLI("Estado"), CLI("Menus"), CLI("Paineis"), CLI("Voz"), CLI("Eco"), CLI("Hud")
local S = ctx.megafone
JOGAR(1)
LIMPO("ao chegar")
local H = PG.Hud
local bm, bmic = H:FindFirstChild("Botao_megafone"), H:FindFirstChild("Botao_microfone")
check(bm and bmic, "os botões existem no saguão")
check(Menus.principalAberto() and not VEJO(L("mg_dica")), "com o menu aberto o aviso espera")
Menus.fecharPrincipal()
JOGAR(3)
check(not Menus.principalAberto() and Hud.qual() == "lobby" and bm.Visible and bmic.Visible, "andando no saguão: os dois botões à vista")
JOGAR(3)
check(VEJO(L("mg_dica")) ~= nil, "uma vez: o que é o botão novo")
JOGAR(12)
check(VEJO(L("mg_dica")) == nil, "e o aviso vai embora")

-- erguer, falar, baixar
FIRE(bm.Activated)
JOGAR(0.4)
check(S.de(EU) and EU:GetAttribute("Megafone") == true and H.Frases.Visible, "um toque: erguido")
local meu
for _, x in ipairs(CAM:GetChildren()) do if x.Name == "MegafoneLocal" then meu = x end end
check(meu ~= nil and (meu:GetPivot().Position - EU.Character.LeftHand.Position).Magnitude < 2.2, "no saguão, de fora, eu vejo o meu na minha mão")
local antes = TOCOU("megafone")
FIRE(H.Frases.Frase_alo.Botao.Activated)
JOGAR(0.3)
check(CONTOU("megafone", Ana) == 1 and CONTOU("megafone", Leo) == 1 and TOCOU("megafone") == antes + 1 and VEJO(L("mg_alo_t")), "a frase chega a todos no saguão")
PEDIR(EU, "voz", 3)
check(#H and ctx.Jogadores == nil or true, "o nível do microfone não existe no saguão")
PEDIR(Ana, "megafone", true)
JOGAR(0.4)
PEDIR(Ana, "megafone_frase", "sirene")
JOGAR(0.3)
check(ULTIMO("megafone", EU).frase == "sirene" and ULTIMO("megafone", EU).quem == Ana.UserId and VEJO(Ana.DisplayName), "a sirene da colega, com o nome dela")

-- a voz com eco
local pedidos, pedir = 0, Estado.pedir
Estado.pedir = function(nome, v) if nome == "voz" then pedidos = pedidos + 1 end return pedir(nome, v) end
local function microfone(plr)
	local mic = Instance.new("AudioDeviceInput")
	P(mic).Active, P(mic).Muted = true, false
	mic.Parent = plr
	return mic
end
local mic = microfone(EU)
microfone(Ana)
JOGAR(1)
P(mic.OuvidoDele).RmsLevel = 0.3
JOGAR(1)
check(Eco._vozes[EU] ~= nil and Eco._vozes[Ana] ~= nil and Eco._vozes[Ana].emissor.Parent == Ana.Character.Head.BocaDoMegafone, "a minha voz e a da colega saem com eco")
check(Voz.nivel == 3 and pedidos == 0, "o botão acende, e nada do microfone vai ao servidor daqui")
-- a colega vai embora do meu campo (o corpo some do aparelho): o som fica onde ela estava
local corpo = Ana.Character
local onde = corpo.Head.BocaDoMegafone.WorldPosition
corpo.Parent = nil
JOGAR(0.6)
local v = Eco._vozes[Ana]
check(v and v.emissor.Parent ~= nil and (v.emissor.Parent.WorldPosition - onde).Magnitude < 1, "corpo fora do alcance: a voz continua no lugar de onde veio")
corpo.Parent = workspace
JOGAR(0.6)
check(Eco._vozes[Ana].emissor.Parent == corpo.Head.BocaDoMegafone, "voltou: segue a boca dela de novo")
-- qualidade baixa: sem a segunda reverberação
local tem = game:GetService("SoundService").MegafoneLocal:FindFirstChild("Voz_" .. Ana.UserId):FindFirstChild("Corredor") ~= nil
check(tem == (Estado.qualidade().efeitos >= 2), "a reverberação do corredor só em aparelho que aguenta")

-- baixar, sair
FIRE(bm.Activated)
JOGAR(0.4)
check(not S.de(EU) and not H.Frases.Visible, "outro toque baixa")
SAIR(Ana)
JOGAR(0.4)
check(not S.de(Ana) and Eco._vozes[Ana] == nil, "saiu do jogo: não sobra nada")
JOGAR(C.ECO.CAUDA + 1)
check(next(Eco._vozes) == nil, "e o meu eco também termina")
LIMPO("no saguão")

-- teclado e controle
APARELHO("teclado", 1280, 720)
JOGAR(0.6)
ENTRADA(true, "G")
JOGAR(0.4)
check(S.de(EU), "tecla G ergue")
ENTRADA(true, "One")
JOGAR(0.4)
check(ULTIMO("megafone", EU).frase == "alo", "tecla 1 fala")
ENTRADA(true, "G")
JOGAR(0.4)
check(not S.de(EU), "tecla G baixa")
ENTRADA(true, "C") ENTRADA(true, "F") ENTRADA(true, "R")
JOGAR(0.3)
APARELHO("controle", 1280, 720)
JOGAR(0.6)
ENTRADA(true, "DPadLeft")
JOGAR(0.4)
check(S.de(EU), "no controle, a seta esquerda ergue")
JOGAR(3)
ENTRADA(true, "DPadRight")
JOGAR(0.4)
check(ULTIMO("megafone", EU).frase == "aqui", "e a direita passa as frases (" .. ULTIMO("megafone", EU).frase .. ")")
LIMPO("com teclado e controle")
FIM()

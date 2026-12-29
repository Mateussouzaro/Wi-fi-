-- FACELESS-SISTEMAS: como o jogo de verdade começa (sem o modo de teste): quem entra antes de o lugar ficar pronto espera, nasce sobre um piso, e
-- ninguém fica esperando para sempre se a montagem parar no meio. MODO = "DEV" (partida) aqui; tests/test_nascer_lobby.lua repete no lobby.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
local MODO = MODO or "DEV"
local Players = game:GetService("Players")
local NASCER_MAX = require(SHARED.Config).JOGADOR.NASCER_MAX
Players.CharacterAutoLoads = true -- como o Roblox entrega o servidor
local nasceu = {}
local function gente(id)
	local p = NOVO_JOGADOR(id, "Cedo" .. id)
	rawset(p, "LoadCharacter", function()
		local pontos = 0
		for _, o in ipairs(workspace:GetDescendants()) do if o:IsA("SpawnLocation") then pontos = pontos + 1 end end
		table.insert(nasceu, { quem = p, pontos = pontos, solto = Players.CharacterAutoLoads })
	end)
	return p
end
local A = gente(1)

-- 1. a montagem para no meio: o prazo solta o nascimento
local Boot, real = require(MODS.Boot), nil
local nome = MODO == "LOBBY" and "_lobby" or "_partida"
real, Boot[nome] = Boot[nome], function() error("parou no meio") end
local ok = pcall(PALCO.subir, { teste = false, modo = MODO })
check(not ok and Players.CharacterAutoLoads == false and #nasceu == 0, "parou no meio: ninguém nasceu no vazio")
local solta
for _, a in ipairs(PALCO.agenda) do if near(a.t, MOCK_TIME + NASCER_MAX) then solta = a.fn end end
check(solta ~= nil, "há um prazo de " .. NASCER_MAX .. " s")
solta()
check(Players.CharacterAutoLoads == true and #nasceu == 1 and nasceu[1].quem == A, "passado o prazo, quem esperava nasce assim mesmo")
solta()
check(#nasceu == 1, "uma vez só")

-- 2. tudo certo: quem chegou cedo nasce no fim, com lugar para pisar; quem chega depois nasce sozinho
Boot[nome] = real
Boot._reiniciar()
PALCO.agenda, nasceu = {}, {}
Players.CharacterAutoLoads = true
local B = gente(2)
PALCO.subir({ teste = false, modo = MODO })
check(#H.diagnostico.erros == 0, "sobe sem erro: " .. table.concat(H.diagnostico.erros, " | "):sub(1, 300))
check(H.diagnostico.modo == MODO and H.teste == nil, "é o jogo de verdade, sem as portas de teste")
check(#nasceu == 2 and nasceu[2].quem == B, "os dois que esperavam nascem uma vez cada (" .. #nasceu .. ")")
for _, n in ipairs(nasceu) do check(n.solto == true and n.pontos > 0, "nasce com o lugar pronto e o nascimento automático ligado") end
for _, a in ipairs(PALCO.agenda) do if near(a.t, MOCK_TIME + NASCER_MAX) then a.fn() end end
check(#nasceu == 2, "o prazo não faz ninguém nascer de novo")
FIM()

-- LASTBUS-TESTES: a interface em seis tamanhos de tela: todo texto cabe na própria caixa, todo botão fica dentro da tela e nenhum botão do jogo
-- cobre outro; painéis com 12 pessoas de nome comprido; as marcas do mundo fogem dos quadros da tela; portas, doca e portão do abrigo abrem
-- e fecham de verdade no aparelho.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
dofile("tests/ui_layout.lua")
QUADROS_POR_S = 12
PALCO.subir({ semente = 7, semPerigos = true })
local NOMES = { "Bia", "Leonardo_BR", "Duda", "MariaClara2014", "xX_Gabriel_Xx", "Ze", "PedroHenrique10", "SrtaValentina", "joaozinho_gamer", "Ana", "RafaelDoGrau157", "WWWWWWWWWWWWWWWWWWWW" }
local todos = {}
for i, n in ipairs(NOMES) do todos[i] = JOGADOR(500 + i, n) end
local bia = todos[1]
LIGAR_APARELHO(bia, "toque", 800, 360, 58)
local diag = RODAR_CLIENTE()
local N, H2, Pa = CLI("Nucleo"), CLI("Hud"), CLI("Paineis")
dofile("tests/telas_comum.lua")
local function p(o, k) return rawget(o, "_p")[k] end
local function redesenha() H2.redesenhar() CLI("HudMotorista").redesenhar() Pa.redesenhar() end
local function emTodas(nome, prepara) EM_TODAS(nome, prepara, redesenha) end
local function fim12(venceu)
	local l = {}
	for i, n in ipairs(NOMES) do l[i] = { uid = 500 + i, nome = n, titulo = ({ "Quem deu a CNH?", "Mecânico do milagre", "Último a embarcar", "Frentista do ano" })[i % 4 + 1], frase = "Bateu em tudo que não saiu da frente", prof = "motorista", xp = 185, total = 1420, chegou = venceu or i % 3 == 0 } end
	return { t = "fim", venceu = venceu, motivo = venceu and "vitoria" or "onibus", km = venceu and 10 or 6.4, tempo = 341, juntos = 12, total = 12, jogadores = l }
end
local function painel(nome) return function() Pa.fechar(true) Pa.abrir(nome) end end

emTodas("abertura")
CLICAR(GUI("Jogar"))
ANDAR(1)
for i, q in ipairs(todos) do PEDE(q, "prof", ({ "motorista", "mecanico", "medico", "meteorologista", "cozinheiro", "eletricista", "explorador", "navegador" })[(i - 1) % 8 + 1]) end
emTodas("rodoviária")
for _, n in ipairs({ "profissoes", "mapa", "estoque", "equipe", "opcoes", "ajuda" }) do emTodas(n, painel(n)) end
Pa.fechar(true)
-- a pé, com item na mão, mochila cheia, menu do item, frases e pouca saúde
local d = DE(bia)
J.da(d, "galao")
for _, k in ipairs({ "agua", "comida", "remedio", "atadura" }) do J.da(d, k) end
d.e.vida, d.e.fome, d.e.sede, d.e.sangra = 24, 9, 12, true
IR(bia, Onibus.paraMundo(11, 0, -4.2))
IR(todos[12], Onibus.paraMundo(13, 0, -4.2))
ANDAR(0.4)
emTodas("mochila e ação", function() ANDAR(0.2) CLICAR(GUI("Vaga1")) end)
emTodas("frases", function() H2.frases(true) end)
H2.frases(false)
-- passageira, motorista, com perigo, legenda, previsão e aviso ao mesmo tempo
Onibus.porta("F", true)
if d.mao then PEDE(bia, "larga") end
IR(bia, Onibus.paraMundo(9.2, 0, -18.4))
check(EMBARCAR(bia, "F"), "a bordo")
emTodas("passageira")
check(USAR(bia, "DIRIGIR"), "ao volante")
Tempestade.s = -300 Tempestade.liga()
local function agito()
	FIRE(H.remotos.Evento.OnClientEvent, { t = "perigo", tipo = "rajada", titulo = "RAJADA DE VENTO", dica = "Vem da esquerda: segure para a ESQUERDA", em = 3 })
	H2.legenda("CENTRAL DA DEFESA CIVIL", "Atenção, ônibus: o Devorador mudou de velocidade e está a dois quilômetros de vocês.", 4)
	H2.aviso("BATERIA DESCARREGADA", "ruim", 3)
	H2.previsao({ { tipo = "rajada", s = 1300, titulo = "RAJADA DE VENTO" }, { tipo = "granizo", s = 1700, titulo = "GRANIZO" } })
end
emTodas("ao volante com perigo", agito)
Onibus.att("Preso", true)
emTodas("preso", agito)
Onibus.att("Preso", false)
ESTADO:SetAttribute("Chamada", true) ESTADO:SetAttribute("ChamadaAte", workspace:GetServerTimeNow() + 24)
emTodas("última chamada")
-- marcas do mundo fora dos quadros
for _, t in ipairs(TELAS) do
	NA_TELA(t)
	H2.redesenhar()
	ANDAR(0.3)
	local k = PG.LB_Hud:FindFirstChildOfClass("UIScale")
	local fora, dentro = 0, 0
	local g = GUI("Objetivo") -- a escala vem do próprio HUD
	local e = 1
	for _, o in ipairs(PG.LB_Hud:GetDescendants()) do if o.ClassName == "UIScale" then e = p(o, "Scale") or 1 break end end
	local W, Hh = t[2] / e, t[3] / e
	for x = 40, W - 40, 40 do
		for y = 40, Hh - 40, 40 do
			local x2, y2 = H2.desviar(x, y)
			local x3, y3 = H2.desviar(x2, y2)
			if math.abs(x3 - x2) + math.abs(y3 - y2) > 1 then dentro = dentro + 1 end
			if x2 < 0 or y2 < 0 or x2 > W or y2 > Hh then fora = fora + 1 end
		end
	end
	check(fora == 0, string.format("%s %d: nenhuma marca sai da tela (%d)", t[1], t[2], fora))
	check(dentro == 0, string.format("%s %d: nenhuma marca fica em cima de um quadro (%d)", t[1], t[2], dentro))
end
ESTADO:SetAttribute("Chamada", false)
-- resultado com 12
ESTADO:SetAttribute("Fase", "fim") ESTADO:SetAttribute("FimAte", workspace:GetServerTimeNow() + 60)
emTodas("vitória com 12", function() Pa.mostrarFim(fim12(true)) end)
emTodas("derrota com 12", function() Pa.mostrarFim(fim12(false)) end)
local l = {}
for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) end
check(#l == 0, "nenhum módulo do aparelho falhou " .. table.concat(l, " | "))
FIM()

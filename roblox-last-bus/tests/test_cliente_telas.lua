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
local larguras = dofile("tests/larguras_fontes.lua")
local function p(o, k) return rawget(o, "_p")[k] end
local function largura(txt, tam, fonte)
	local l, w = larguras[(tostring(fonte):gsub("Font%.", ""))] or larguras.Oswald, 0
	for _, c in utf8.codes(txt) do w = w + (l[c] or 0.5) * tam end
	return w
end
local function limpo(t) return (t:gsub("<[^>]->", "")) end

-- confere a árvore: texto cabe; devolve os botões visíveis em pixels da tela
local ruins, botoes
local function ver(no, x, y, W, H, rolando)
	local o = no.o
	x, y = x + no.x, y + no.y
	local alfa = p(o, "BackgroundTransparency") or 0
	if o.ClassName:find("^Text") and (p(o, "Text") or "") ~= "" and (p(o, "TextTransparency") or 0) < 1 then
		local tam, txt = (p(o, "TextSize") or 14) * no.k, limpo(p(o, "Text"))
		local linhas, maior = 1, 0
		if p(o, "TextWrapped") then
			local w = 0
			for palavra in txt:gmatch("[^ \n]+") do
				local q = largura(palavra, tam, p(o, "Font"))
				if w > 0 and w + q > no.w then linhas, w = linhas + 1, 0 end
				w = w + q + largura(" ", tam, p(o, "Font"))
				maior = math.max(maior, q)
			end
			for _ in txt:gmatch("\n") do linhas = linhas + 1 end
		else maior = largura(txt, tam, p(o, "Font")) end
		if maior > no.w + 2 or linhas * tam > no.h + 2.5 then table.insert(ruins, string.format("%s '%s' (%.0fx%.0f em %.0fx%.0f)", o.Name, txt:sub(1, 40), maior, linhas * tam, no.w, no.h)) end
		if tam < 7.2 then table.insert(ruins, string.format("%s '%s' letra de %.1f px", o.Name, txt:sub(1, 30), tam)) end
	end
	if (o.ClassName == "TextButton" or o.ClassName == "ImageButton") and not rolando and o.Name ~= "Fundo" then
		table.insert(botoes, { n = o.Name, x0 = x, y0 = y, x1 = x + no.w, y1 = y + no.h })
		if x < -1 or y < -1 or x + no.w > W + 1 or y + no.h > H + 1 then table.insert(ruins, string.format("botão %s fora da tela (%.0f, %.0f, %.0f, %.0f)", o.Name, x, y, x + no.w, y + no.h)) end
	end
	for _, c in ipairs(no.c) do ver(c, x, y, W, H, rolando or no.rola) end
end
local tela
local function confere(nome)
	ruins, botoes = {}, {}
	for _, g in ipairs(PG:GetChildren()) do
		if g.ClassName == "ScreenGui" and p(g, "Enabled") ~= false and g.Name ~= "LB_Marcas" then
			local cheia = tostring(p(g, "ScreenInsets")):find("None") or tostring(p(g, "ScreenInsets")):find("DeviceSafe")
			local topo = cheia and 0 or 58
			for _, no in ipairs(LAYOUT(g, tela[2], tela[3] - topo)) do ver(no, 0, topo, tela[2], tela[3]) end
		end
	end
	if not N.painel then -- no jogo, um botão nunca cobre outro nem os botões redondos do Roblox
		table.insert(botoes, { n = "menu do Roblox", x0 = 16, y0 = 7, x1 = 60, y1 = 51 })
		table.insert(botoes, { n = "conversa do Roblox", x0 = 72, y0 = 7, x1 = 116, y1 = 51 })
		for i = 1, #botoes do
			for j = i + 1, #botoes do
				local a, b = botoes[i], botoes[j]
				local dx, dy = math.min(a.x1, b.x1) - math.max(a.x0, b.x0), math.min(a.y1, b.y1) - math.max(a.y0, b.y0)
				if dx > 3 and dy > 3 and not (a.n:find("^Frase%d") or b.n:find("^Frase%d")) then table.insert(ruins, a.n .. " cobre " .. b.n) end
			end
		end
	end
	check(#ruins == 0, string.format("%s %dx%d %s: %s", tela[1], tela[2], tela[3], nome, table.concat(ruins, " | "):sub(1, 700)))
end
local TELAS = { { "toque", 800, 360 }, { "toque", 667, 375 }, { "toque", 1024, 768 }, { "teclado", 1366, 768 }, { "teclado", 1000, 560 }, { "controle", 1920, 1080 } }
local function emTodas(nome, prepara)
	for _, t in ipairs(TELAS) do
		tela = t
		APARELHO(t[1], t[2], t[3], 58)
		N.verAparelho()
		H2.redesenhar() CLI("HudMotorista").redesenhar() Pa.redesenhar()
		if prepara then prepara() end
		ANDAR(0.35)
		confere(nome)
	end
end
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
	tela = t
	APARELHO(t[1], t[2], t[3], 58)
	N.verAparelho() H2.redesenhar()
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

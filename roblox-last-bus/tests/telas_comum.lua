-- Conferência das telas em seis tamanhos (Story: LASTBUS-TESTES), usada pelos testes de interface: todo texto cabe na própria caixa, todo botão fica
-- dentro da tela e, no jogo, nenhum botão cobre outro. Depois de comum, palco, aparelho e ui_layout.
--   EM_TODAS(nome, prepara, redesenha[, livre])  redesenha em cada tamanho, prepara a cena e confere (livre = confere os botões mesmo com painel aberto)
--   NA_TELA(t)                                   troca para um dos tamanhos de TELAS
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
local function confere(nome, painelLivre)
	ruins, botoes = {}, {}
	for _, g in ipairs(PG:GetChildren()) do
		if g.ClassName == "ScreenGui" and p(g, "Enabled") ~= false and g.Name ~= "LB_Marcas" then
			local cheia = tostring(p(g, "ScreenInsets")):find("None") or tostring(p(g, "ScreenInsets")):find("DeviceSafe")
			local topo = cheia and 0 or 58
			for _, no in ipairs(LAYOUT(g, tela[2], tela[3] - topo)) do ver(no, 0, topo, tela[2], tela[3]) end
		end
	end
	if painelLivre or not CLI("Nucleo").painel then -- no jogo, um botão nunca cobre outro nem os botões redondos do Roblox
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
TELAS = { { "toque", 800, 360 }, { "toque", 667, 375 }, { "toque", 1024, 768 }, { "teclado", 1366, 768 }, { "teclado", 1000, 560 }, { "controle", 1920, 1080 } }
function NA_TELA(t)
	tela = t
	APARELHO(t[1], t[2], t[3], 58)
	CLI("Nucleo").verAparelho()
end
function EM_TODAS(nome, prepara, redesenha, livre)
	for _, t in ipairs(TELAS) do
		NA_TELA(t)
		redesenha()
		if prepara then prepara() end
		ANDAR(0.35)
		confere(nome, livre)
	end
end

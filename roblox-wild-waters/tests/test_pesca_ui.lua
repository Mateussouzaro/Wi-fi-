-- WILD-PESCA: interface da pesca (PescaUI/Interface) no mock: cada fase mostra o que deve, toques >= 44 px no celular
-- (640 x 360), nada se sobrepõe, textos cabem; fotos para tests/gui_render.js (production/qa/evidence/wild-pesca-*.png).
dofile("tests/comum.lua")
dofile("tests/ui_layout.lua")
Font = Font or { new = function(fam, peso, estilo) return { Family = fam, Weight = peso, Style = estilo } end }
local Config = require(SHARED.Config)
local Textos = require(SHARED.TextosPesca)
local eu = NOVO_JOGADOR(1, "Voce")
PG = Instance.new("Folder")
PG.Name = "PlayerGui"
PG.Parent = eu
local cam = Instance.new("Camera")
cam.Parent = workspace
function TELA(w, h)
	rawget(cam, "_p").ViewportSize = Vector2.new(w, h)
	local sg = rawget(cam, "_p")["_pc_ViewportSize"]
	if sg then FIRE(sg) end
end
TELA(640, 360)
local UIF = Instance.new("Folder")
UIF.Name = "PescaUI"
local L = "tests/_lua/StarterPlayer/StarterPlayerScripts/PescaUI/"
local I = MODULE(UIF, "Interface", L .. "Interface.lua")
MODULE(UIF, "Peixes", L .. "Peixes.lua")
MODULE(UIF, "Visual", L .. "Visual.lua")
local Interface = require(I)
local okV, errV = pcall(require, UIF.Visual)
check(okV, "Visual e Peixes carregam " .. tostring(errV))
check(Interface.numero(1234567) == "1.234.567" and Interface.numero(12) == "12" and Interface.kg(4.5) == "4,50", "formatos")
local ui = Interface.criar(PG, Config, Textos, cam)
local chamadas = {}
for _, n in ipairs({ "acaoInicio", "acaoFim", "recolher", "inventario", "vender", "venderSel", "venderTudo", "favorito", "proteger" }) do
	ui.on[n] = function(...) table.insert(chamadas, { n, ... }) end
end
local peixes = {}
local lista = { { "koi_dourada", 5, 9.4 }, { "esturjao", 4, 41.2 }, { "salmao", 3, 7.1 }, { "lucio", 3, 5.3 }, { "truta", 2, 1.2 },
	{ "black_bass", 2, 1.9 }, { "carpa", 1, 6.3 }, { "bagre", 1, 2.2 } }
local Pesca = require(SHARED.Pesca)
for i, p in ipairs(lista) do
	peixes["u" .. i] = { especie = p[1], raridade = p[2], peso = p[3], comp = Pesca.comprimento(Pesca.especie(p[1]), p[3]),
		preco = Pesca.preco({ especie = p[1], raridade = p[2], peso = p[3] }), favorito = i == 1 }
end
ui:dados({ dinheiro = 12450, xp = 900, nivel = 7, xpNivel = 260, xpProx = 600, peixes = peixes, max = 60, protegerRaros = true })
check(ui.dinheiro.Text == "12.450" and ui.botaoInv.Text == string.format(Textos.INVENTARIO, 8, 60), "HUD com dinheiro e contagem")

local function caixaDe(o, W, H)
	for _, g in ipairs(TELAS()) do
		for _, no in ipairs(LAYOUT(g, W, H)) do if no.o == o then return no end end
	end
end
local function visivel(o)
	while o and o ~= PG do
		if o.Visible == false or (o.ClassName == "ScreenGui" and o.Enabled == false) then return false end
		o = o.Parent
	end
	return true
end
local function sobrepoe(a, b) return a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1 end
local TOPO = { "HUD", "BotaoInventario", "Aviso", "Dica", "Recolher", "Fisgou", "Briga" }
local function conferir(rotulo)
	for _, tam in ipairs({ { 640, 360 }, { 1280, 720 } }) do
		local W, H = tam[1], tam[2]
		TELA(W, H)
		local nos = {}
		for _, n in ipairs(TOPO) do
			local o = ui.raiz:FindFirstChild(n)
			if o and visivel(o) then table.insert(nos, { n, caixaDe(o, W, H) }) end
		end
		if visivel(ui.botao) then table.insert(nos, { "BotaoAcao", caixaDe(ui.botao, W, H) }) end
		for i = 1, #nos do
			local a = nos[i][2]
			if a.x < 0 or a.y < 0 or a.x + a.w > W + 0.5 or a.y + a.h > H + 0.5 then check(false, rotulo .. ": " .. nos[i][1] .. " fora da tela " .. W) end
			for j = i + 1, #nos do
				if sobrepoe(a, nos[j][2]) then check(false, rotulo .. ": " .. nos[i][1] .. " sobre " .. nos[j][1] .. " em " .. W) end
			end
		end
		for _, g in ipairs(TELAS()) do
			for _, no in ipairs(LAYOUT(g, W, H)) do
				local o = no.o
				if visivel(o) and o.ClassName == "TextButton" and W == 640 and (no.w < 43.5 or no.h < 35.5) and o.Parent ~= nil then
					check(false, rotulo .. ": botão " .. o.Name .. " pequeno para toque (" .. math.floor(no.w) .. "x" .. math.floor(no.h) .. ")")
				end
				if visivel(o) and (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and o.Text ~= "" and not o.TextWrapped then
					local n = 0
					for _ in o.Text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end
					if n * o.TextSize * 0.56 * no.acc > no.w + 2 then check(false, rotulo .. ": texto estoura " .. o.Name .. " '" .. o.Text .. "'") end
				end
			end
		end
	end
	TELA(640, 360)
	check(true, rotulo .. " conferido")
end

ui:fase("ocioso")
check(ui.botao.Text == Textos.LANCAR and ui.recolher.Visible == false and ui.brigaPainel.Visible == false, "ocioso: LANÇAR")
conferir("ocioso")
FOTO("hud")
ui:fase("carregando")
ui:forca(0.7)
local acesos = 0
for _, s in ipairs(ui.arco) do if s.BackgroundTransparency == 0 then acesos = acesos + 1 end end
check(acesos == 8, "arco acende com a força (" .. acesos .. "/12)")
conferir("carregando")
FOTO("carga")
ui:fase("espera")
check(ui.recolher.Visible and not ui.arco[1].Visible, "espera: Recolher visível, arco escondido")
conferir("espera")
ui:fase("fisgada")
ui:janela(0.6)
check(ui.botao.Text == Textos.PUXAR and ui.fisgou.Visible, "fisgada: PUXAR!")
conferir("fisgada")
FOTO("puxar")
ui:fase("briga")
ui:briga({ T = 0.62, E = 0.55, D = 28, D0 = 30, corrida = false })
check(ui.brigaPainel.Visible and ui.botao.Text == Textos.REEL, "briga: painel e SEGURAR")
conferir("briga")
FOTO("briga")
ui:briga({ T = 0.93, E = 0.3, D = 12, D0 = 30, corrida = true })
FOTO("briga-tensao-alta")
ui:fase("segura")
ui:cartao({ especie = "koi_dourada", raridade = 5, peso = 9.4, comp = 80, preco = 1980, recorde = true })
check(ui.cartaoQuadro.Visible and ui.cartaoNome.Text == "Carpa koi dourada", "cartão da captura")
conferir("cartao")
FOTO("cartao")
ui.cartaoQuadro.Visible = false
ui:fase("ocioso")
ui:abrirInventario(true, true)
local linhas = 0
for _, c in ipairs(ui.lista:GetChildren()) do if c.ClassName == "Frame" then linhas = linhas + 1 end end
check(linhas == 8 and not ui.dicaVenda.Visible, "inventário com 8 linhas, venda liberada perto do peixeiro")
local primeira = ui.lista:FindFirstChild("Peixe_u1")
check(primeira and primeira.LayoutOrder == 1, "ordenado por raridade (Lendário primeiro)")
FIRE(ui.lista.Peixe_u7.Selecionar.Activated)
FIRE(ui.lista.Peixe_u8.Selecionar.Activated)
FIRE(ui.lista.Peixe_u1.Selecionar.Activated)
check(ui.venderSel.Text == string.format(Textos.VENDER_SEL, 2), "seleção (favorito não entra)")
FIRE(ui.venderSel.Activated)
FIRE(ui.lista.Peixe_u3.Vender.Activated)
FIRE(ui.venderTudo.Activated)
FIRE(ui.lista.Peixe_u2.Favorito.Activated)
local nomes = {}
for _, c in ipairs(chamadas) do nomes[#nomes + 1] = c[1] end
check(table.concat(nomes, ",") == "venderSel,vender,venderTudo,favorito", "botões chamam venderSel, vender, venderTudo, favorito (" .. table.concat(nomes, ",") .. ")")
check(#chamadas[1][2] == 2 and chamadas[2][2] == "u3" and chamadas[3][2] == true, "argumentos da venda")
conferir("inventario")
FOTO("inventario")
ui:abrirInventario(true, false)
check(ui.dicaVenda.Visible and ui.venderTudo.BackgroundTransparency > 0.5, "longe do peixeiro: venda desligada com dica")
FOTO("inventario-longe")
ui:abrirInventario(false)
ui:aviso(Textos.AVISOS.arrebentou)
conferir("aviso")
FOTO("aviso")
FOTOS_IMPRIMIR()
FIM()

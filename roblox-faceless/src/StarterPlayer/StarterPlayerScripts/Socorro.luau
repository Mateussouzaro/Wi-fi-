-- Socorro: o que aparece para quem caiu (Story: FACELESS-LOJA): levantar na hora com um renascimento guardado, comprado ou trocado por fichas, e a última chance
-- quando todos estão no chão. Só oferece quando serve: quem vai levantar sozinho não vê oferta nenhuma. Quem decide e gasta é o servidor (Modules/Loja).
local So = {}
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Toque = require(Shared:WaitForChild("Toque"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Compras = require(script.Parent:WaitForChild("Compras"))
local Vitrine = require(script.Parent:WaitForChild("Vitrine"))
local novo, C, F, L = S.novo, S.C, S.F, Estado.L
local OFF, ESC, V2 = UDim2.fromOffset, UDim2.fromScale, Vector2.new
local ITEM = "renascer1"
local W = 340

local gui, placa, desenho -- desenho = o que a placa mostra agora (muda = refaz)

--- que placa serve agora -> nil | "caido" | "fora" (ficou para trás), é a última chance?
function So.situacao()
	if Estado.modo == "LOBBY" or Estado.fase() ~= "JOGANDO" then return nil end
	local eu, r = Estado.naRodada()
	local v = Estado.vida()
	if not eu or eu.volta or (v ~= "caido" and v ~= "morto") then return nil end
	if Estado.meu("Saldo_renascer", 0) <= 0 and not Compras.id(ITEM) then return nil end
	return v == "caido" and "caido" or "fora", r.ultimaAte ~= nil
end

local function montar(como, ultima)
	if placa then placa:Destroy() end
	gui = gui or S.tela("Socorro", 12)
	local s = gui.AbsoluteSize
	local k = Toque.escala(s.X, s.Y)
	local tenho, fichas = Estado.meu("Saldo_renascer", 0), Estado.meu("Fichas", 0)
	local troca = Config.LOJA.ITENS[ITEM].fichas
	local f = Compras.chave == ITEM and Compras.fase or nil
	local sair = ultima and como == "caido"
	local h = tenho == 0 and 92 or sair and 92 or 58
	-- caído: embaixo do aviso grande; assistindo: no alto, longe da placa de quem se assiste
	local y = como == "caido" and math.min(Hud.caidoY() - Hud.inset().Y + 76 * k, s.Y - (h + 10) * k) or 6
	local q = novo("Frame", gui, { Name = "Oferta", AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = OFF(W, h), BackgroundColor3 = C.noite, BackgroundTransparency = 0.12, Active = true })
	novo("UIScale", q, { Scale = k })
	S.canto(q, 8)
	S.contorno(q, ultima and C.perigo or C.latao, 2)
	placa = q
	local foto = novo("Frame", q, { Position = OFF(8, 8), Size = OFF(h - 16, h - 16), BackgroundColor3 = C.vinhoEscuro })
	S.canto(foto, 5)
	S.contorno(foto, C.latao, 1.5)
	Vitrine.figura(foto, ITEM, { AnchorPoint = V2(0.5, 0.5), Position = ESC(0.5, 0.5), Size = ESC(0.94, 0.94) })
	local x = h
	local w = W - x - 8
	local levantar = L(como == "caido" and "of_levantar" or "of_voltar")
	local function botao(nome, texto, by, bw, bh, bx, tam, fn)
		local t = math.max(10, math.min(tam, tam * (bw - 12) / math.max(1, S.largura(texto, tam, F.placa))))
		return S.botao(q, { Name = nome, Position = OFF(x + (bx or 0), by), Size = OFF(bw, bh) }, texto, fn, { tam = t, margem = 3 })
	end
	if f == "janela" or f == "gravando" or f == "demora" or f == "erro" then
		S.texto(q, L(f == "janela" and "of_esperando" or "loja_" .. f), { Name = "Recado", Position = OFF(x, 0), Size = OFF(w, h), Font = F.maquina, TextSize = f == "demora" and 12 or 15, TextColor3 = f == "erro" and Color3.fromRGB(255, 150, 130) or C.lampada, TextWrapped = true })
		return
	end
	local mim
	if tenho > 0 then
		mim = botao("Levantar", levantar .. "  ·  " .. L("of_tem", { n = tenho }), 8, w, 42, 0, 17, function() Estado.pedir("renascer") end)
		if sair then botao("Desistir", L("of_desistir"), 56, w, 28, 0, 13, function() Estado.pedir("desistir") end) end
	else
		mim = botao("Comprar", levantar .. "  ·  " .. L("loja_preco", { n = Compras.preco(ITEM) }), 8, w, 42, 0, 17, function()
			Estado.pedir("renascer_espera")
			Compras.comprar(ITEM)
		end)
		local meio = sair and (w - 6) / 2 or w
		if fichas >= troca then
			botao("Trocar", L("loja_trocar", { n = troca }), 56, meio, 28, 0, 13, function() Estado.pedir("loja_fichas", ITEM) Estado.pedir("renascer") end)
		else
			S.texto(q, L("loja_trocar", { n = troca }) .. " · " .. L("loja_tem", { n = fichas }), { Name = "Fichas", Position = OFF(x, 56), Size = OFF(meio, 28), Font = F.maquina, TextSize = sair and 10 or 12, TextColor3 = C.papelVelho, TextWrapped = true })
		end
		if sair then botao("Desistir", L("of_desistir"), 56, meio, 28, meio + 6, 13, function() Estado.pedir("desistir") end) end
	end
	if Estado.controle and mim then game:GetService("GuiService").SelectedObject = mim end
end

--- cada quadro: aparece, some e se refaz quando o que ela diz muda
function So.passo()
	local como, ultima = So.situacao()
	if como and (Estado.painel ~= nil or Estado.tapado or Hud.qual() ~= como) then como = nil end
	local chave = como and table.concat({ como, tostring(ultima), Estado.meu("Saldo_renascer", 0), Estado.meu("Fichas", 0), Compras.chave == ITEM and Compras.fase or "", Compras.id(ITEM) and Compras.preco(ITEM) or 0, Estado.idioma, tostring(Estado.controle), workspace.CurrentCamera.ViewportSize.X, workspace.CurrentCamera.ViewportSize.Y,
		como == "caido" and math.floor(Hud.caidoY()) or 0 }, "|") or nil
	if chave == desenho then return end
	desenho = chave
	if como then montar(como, ultima) elseif placa then
		placa:Destroy()
		placa = nil
	end
end

function So.iniciar()
	local abriu = false
	Compras.ouvir(function() -- fechou a janela sem comprar: a partida não espera mais
		local janela = Compras.chave == ITEM and Compras.fase == "janela"
		if abriu and not janela and Compras.fase ~= "gravando" and So.situacao() then Estado.pedir("renascer_nao") end
		abriu = janela
	end)
end

return So

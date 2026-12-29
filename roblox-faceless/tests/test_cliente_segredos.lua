-- FACELESS-SISTEMAS: o que o hotel esconde, neste aparelho e com o servidor inteiro do outro lado: o fundo falso do guarda-roupa (um toque sai pela frente,
-- segurar empurra), as bolhas e o estouro do tanque, a parede do mural, a altura dos olhos e os sons na ventilação, e ele se arrastando lá dentro.
dofile("tests/dupla.lua")
DUPLA.subir({ outros = 1, semente = 9 })
local RS = game:GetService("ReplicatedStorage")
local Config, Dutos, Textos = require(RS.Shared.Config), require(RS.Shared.Dutos), require(RS.Shared.Textos)
local Mundo, Som, Estado, Camera, Hud = CLI("Mundo"), CLI("Som"), CLI("Estado"), CLI("CameraControle"), CLI("Hud")
local P, M, S, Po, R, J, E = ctx.partida, ctx.monstro, ctx.assombro, ctx.Portas, ctx.roteiro, ctx.Jogadores, ctx.Esconderijos
local C, V3, HI = Config.SEGREDO, Vector3.new, H.hotel.itens
local function L(k, v) return Textos.t("pt", k, v) end
JOGAR(13)
check(Estado.fase() == "JOGANDO", "em jogo")
M.ocultar()
local acordar = M.acordar
M.acordar = function() end
S.passo = function() end
for _, t in ipairs({ "chave", "energia", "fusiveis" }) do Po.destrancar(t) end
for _, c in ipairs({ "andar", "terreo", "subsolo", "seguranca" }) do ctx.Luzes.ligar(c, true) end
local colega = COLEGAS[1]
P.r.jogadores[EU.UserId].protegidoAte, P.r.jogadores[colega.UserId].protegidoAte = math.huge, math.huge
IR(colega, V3(-45, 3, 28))
local hrp = EU.Character.HumanoidRootPart
local function mudou(m, k) FIRE(m.AttributeChanged, k) end -- o simulador não repete o sinal do servidor no aparelho
local olha -- para onde a câmera olha
local function quadros(s, fn)
	JOGAR(s, function()
		if olha then
			local h = EU.Character.Head.Position
			workspace.CurrentCamera.CFrame = CFrame.lookAt(h, olha)
			J.olhar(EU, (olha - h).Unit)
		end
		if fn then return fn() end
	end)
end
--- os sons 3D tocando agora com esse nome
local function tocando(nome)
	local l = {}
	for _, s in ipairs(workspace:GetDescendants()) do if s:IsA("Sound") and s.Name == nome then table.insert(l, s) end end
	return l
end

-- 1. o fundo falso do guarda-roupa do porão ----------------------------------------------------------------------------------------
local arm, fundo = E.porId["porao/guarda_roupa_porao"], Po.porId.lab_secreta
local function esconder()
	IR(EU, arm.entrada + V3(0, 3, 0))
	JOGAR(0.3)
	check(P.esconder(EU, arm.id) == true, "entra no guarda-roupa do porão")
	JOGAR(0.8)
end
esconder()
check(Estado.vida() == "escondido" and VEJO(L("esc_fundo")) ~= nil, "lá dentro a placa conta que o fundo cede")
Hud.acoes.usar(true)
JOGAR(0.2)
Hud.acoes.usar(false)
JOGAR(1)
check(Estado.vida() == "vivo" and Mundo.sala == "porao" and not fundo.aberta, "um toque curto sai pela frente (" .. tostring(Mundo.sala) .. ")")
esconder()
Hud.acoes.usar(true)
JOGAR(C.FUNDO_SEGURAR * 0.5)
check(Estado.vida() == "escondido" and not fundo.aberta, "antes da hora o fundo ainda segura")
JOGAR(C.FUNDO_SEGURAR * 0.5 + 0.5)
check(fundo.aberta and Estado.vida() == "vivo" and Mundo.sala == "laboratorio", "segurando, empurra e sai no laboratório (" .. tostring(Mundo.sala) .. ")")
check(Camera.qual == "primeira" and VEJO(L("esc_fundo")) == nil, "a câmera volta aos olhos e a placa some")
Hud.acoes.usar(false)
JOGAR(0.5)
check(Mundo.sala == "laboratorio" and Estado.vida() == "vivo", "soltar depois não desfaz nada")
check(VEJO(L("av_fundo")) ~= nil, "o aviso explica por onde se saiu")
for _, k in ipairs({ "PortaE", "PortaD", "Fundo" }) do mudou(arm.modelo, k) end
JOGAR(2)
check(near(Mundo.abertura(arm.modelo, "PortaE"), 1, 0.05) and near(Mundo.abertura(arm.modelo, "Fundo"), 1, 0.05), "as portas e o fundo do móvel ficam abertos também aqui")
check(Mundo.ve("porao"), "do laboratório se vê o porão pela passagem")

-- 2. o tanque ----------------------------------------------------------------------------------------------------------------------
local tanque = HI.tanque_lab.modelo
local T = tanque:GetPivot().Position
local bolhas = TOCOU("tanque_borbulha")
IR(EU, V3(52, -11, -58))
olha = T + V3(0, 6, 0)
quadros(25)
check(TOCOU("tanque_borbulha") >= bolhas + 2, "o tanque borbulha de vez em quando (" .. TOCOU("tanque_borbulha") - bolhas .. ")")
CHEGAR(EU, R.itens.fixos.doc_lab.prompt)
JOGAR(0.1)
check(R.usar(EU, "documento", "doc_lab") == true, "pega o caderno")
JOGAR(0.5)
check(VEJO(L("doc_lab_t"):sub(1, 40)) ~= nil, "o caderno abre na tela")
CLI("Paineis").fechar()
IR(EU, V3(52, -11, -58))
quadros(C.TANQUE.ESPERA + 4)
check(tanque.Parent ~= nil and TOCOU("vidro_estoura") == 0, "enquanto se olha para ele, fica inteiro")
olha = V3(80, -9, -58)
quadros(0.6)
check(tanque.Parent == nil and TOCOU("vidro_estoura") == 1 and VEJO(L("som_vidro_estoura")) ~= nil, "de costas: o vidro estoura, com legenda")
bolhas = TOCOU("tanque_borbulha")
local antes, anda = TOCOU("passos_molhados"), {}
quadros(C.TANQUE.SILENCIO + C.TANQUE.PASSOS_S + 1, function()
	for _, s in ipairs(tocando("passos_molhados")) do if s.Parent:IsA("Attachment") then table.insert(anda, s.Parent.WorldPosition) end end
end)
check(TOCOU("passos_molhados") == antes + 1 and #anda > 5, "depois, passos molhados")
local porta = Po.porId.laboratorio.centro
check(#anda > 5 and (anda[1] - T).Magnitude < 8 and (anda[#anda] - porta).Magnitude < 6, "e o som anda do tanque até a porta")
quadros(20)
check(TOCOU("tanque_borbulha") == bolhas, "quebrado não borbulha mais")
olha = nil

-- 3. a parede do mural entre o 106 e o 107 -----------------------------------------------------------------------------------------
IR(EU, V3(47, 17, 15))
JOGAR(1)
check(Mundo.sala == "q106" and not Mundo.ve("q107"), "com a parede fechada o 107 não é desenhado do 106")
local b6 = H.hotel.pasta.Segredos.Painel_q106.Prompt
CHEGAR(EU, b6)
JOGAR(0.1)
for _ = 1, 3 do if not Po.porId.q106_107.aberta then USAR(b6, EU) JOGAR(1) end end
check(Po.porId.q106_107.aberta and TOCOU("painel_corre") == 1, "examinar o mural mostra o jeito, empurrar abre")
mudou(Po.porId.q106_107.modelo, "Painel")
JOGAR(5)
check(Mundo.ve("q107") and near(Mundo.abertura(Po.porId.q106_107.modelo, "Painel"), 1, 0.05), "aberta, a parede corre aqui também e o 107 aparece")

-- 4. a ventilação ------------------------------------------------------------------------------------------------------------------
local Tu = H.hotel.planta.dutos
local function noRamo(id, s)
	local x, y, z, dx, dz = Dutos.ponto(Tu.porId[id], s)
	return V3(x, y + 3, z), V3(dx, 0, dz)
end
local coz = Po.porId.duto_cozinha
local boca, dir = noRamo("duto_cozinha", 0)
IR(EU, boca - dir * 2.2)
JOGAR(0.5)
local grade0 = TOCOU("grade")
check(ctx.usarPorta(EU, coz) == true, "tira a grade da cozinha")
mudou(coz.modelo, "Grade")
JOGAR(1)
check(TOCOU("grade") == grade0 + 1 and VEJO(L("som_grade")) == nil, "a grade faz o som dela, sem legenda para quem abriu")
check(VEJO(L("av_duto_agache")) ~= nil, "de pé diante da boca: 'agache-se'")
local function altura() return workspace.CurrentCamera.CFrame.Position.Y - (hrp.Position.Y - 3) end -- da câmera ao chão debaixo dos pés
JOGAR(0.5)
local a0 = altura()
Hud.acoes.agachar()
JOGAR(1)
local a1 = altura()
IR(EU, (noRamo("duto_cozinha", 12)))
JOGAR(1.2)
local a2 = altura()
check(a0 > a1 + 1 and a1 > a2 + 0.5 and a2 > 1 and a2 < 3.4, string.format("os olhos descem: de pé %.1f, agachado %.1f, na chapa %.1f", a0, a1, a2))
check(Mundo.sala == "duto_cozinha", "o aparelho sabe que está no duto (" .. tostring(Mundo.sala) .. ")")
Hud.acoes.agachar()
JOGAR(0.5)
check(EU:GetAttribute("Agachado") == true and VEJO(L("av_duto_baixo")) ~= nil and near(altura(), a2, 0.2), "tentar levantar só mostra o aviso")
IR(colega, (noRamo("duto_cozinha", 20)))
P.acao(colega, "agachar", true)
JOGAR(0.5)
local poses = CLI("Corpos").poses(colega)
check(poses.engatinha and not poses.agachado and not poses.lanterna, "quem vai junto aparece engatinhando")
local chapa, metal = TOCOU("duto_rasteja"), TOCOU("passo_metal")
EU.Character.Humanoid.MoveDirection = dir
hrp.AssemblyLinearVelocity = dir * Config.JOGADOR.AGACHADO
JOGAR(2.5)
check(TOCOU("duto_rasteja") > chapa and TOCOU("passo_metal") > metal and #tocando("duto_rasteja") == 1, "arrastando-se, a chapa soa")
EU.Character.Humanoid.MoveDirection = V3()
hrp.AssemblyLinearVelocity = V3()
JOGAR(1)
check(#tocando("duto_rasteja") == 0, "parou: o som para junto")
-- ele entra pela segurança: a chapa range ao longe, com legenda, e ele se vê de rastro
IR(EU, (noRamo("duto_cozinha", 30)))
JOGAR(0.5)
Po.abrir(Po.porId.duto_seguranca, EU)
Po.abrir(Po.porId.duto_no, EU)
JOGAR(1)
local range = TOCOU("ele_duto")
M.pos = V3(42, 0, 8)
acordar()
M.rondar("duto_seguranca_atravessa")
local visto, chegou = false, false
JOGAR(60, function()
	if M.modelo:GetAttribute("Rastro") == true and TOCOU("ele_duto") > range and VEJO(L("som_ele_duto")) then visto = true end
	local r = M.rastro.dentro
	chegou = chegou or (r and CLI("MonstroVisual").rastro == true)
	return visto and chegou
end)
check(visto and chegou, "ele no duto: som de chapa vindo de longe, com legenda, e o corpo de rastro no aparelho")
M.ocultar()
JOGAR(1.5)
check(#tocando("ele_duto") == 0, "sumiu: a chapa cala")
IR(EU, boca - dir * 5)
JOGAR(1)
check(EU:GetAttribute("Duto") == nil and near(altura(), a0, 0.3), "fora do duto a pessoa se levanta e os olhos voltam para o lugar")

local l = {}
for k, v in pairs(DIAG.falhas) do table.insert(l, k .. ": " .. tostring(v):sub(1, 300)) end
check(#l == 0, "cliente sem erro: " .. table.concat(l, " | "))
FIM()

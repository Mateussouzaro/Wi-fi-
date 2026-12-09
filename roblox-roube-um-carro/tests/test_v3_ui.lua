-- v3 (Story: ROUBE-V3-VOO): a interface do voo e do ESCONDIDO no cliente completo (roda tests/test_ui_mobile.lua com os
-- módulos do loop + UI/Voo na pasta UI). Confere: controles travados/destravados pelo atributo Voando; câmera volta ao
-- personagem; faixa "VOANDO ATÉ A CHAVE!" e linhas de vento; rastro e poeira; poses do voo (puras); selo ESCONDIDO só
-- carregando e escondido; laser com a mira perdida apaga. Fotos (tests/shots_v3.lua): v3-voo, v3-escondido.
local MODS_UI = { "Poses", "Medidor", "Revelacao", "Carga", "Ameacas", "Voo" }
local dofile0 = dofile
local FIM0
dofile = function(p)
	local r = dofile0(p)
	if p == "tests/comum.lua" then
		local MODULE0 = MODULE
		MODULE = function(parent, name, path)
			local m = MODULE0(parent, name, path)
			if name == "MenuPrincipal" and parent.Name == "UI" then
				for _, n in ipairs(MODS_UI) do MODULE0(parent, n, "tests/_lua/StarterPlayer/StarterPlayerScripts/UI/" .. n .. ".lua") end
			end
			return m
		end
		FIM0 = FIM
		FIM = function() end
	end
	return r
end

local function minhas()
	local ctx, M = CTX, CTX.modulos
	local Config = ctx.Config
	local eu = ctx.jogador
	local pg = eu.PlayerGui
	local RunService = game:GetService("RunService")
	local function quadro() FIRE(RunService.RenderStepped, 1 / 60) end
	local function no(g, nome, W, H)
		for _, n in ipairs(LAYOUT(g, W or 640, H or 360)) do if n.o.Name == nome then return n end end
	end
	local function sobrepoe(a, b) return a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1 end
	for _, n in ipairs(MODS_UI) do check(M[n] ~= nil, "módulo sobe: " .. n) end
	M.MenuPrincipal.fechar()
	ctx.fechar()
	if M.RouboUI then M.RouboUI.fixo = false M.RouboUI.alvo(nil) end
	for _, t in ipairs(M.Notificacoes.coluna:GetChildren()) do if t.Name == "Toast" then t:Destroy() end end
	for _, n in ipairs({ "BarraRoubo", "Seta" }) do local o = pg:FindFirstChild("RoubeRoubo") and pg.RoubeRoubo.Raiz:FindFirstChild(n) if o then o.Visible = false end end
	local VU, P, Am = M.Voo, M.Poses, M.Ameacas
	local hrp = eu.Character.HumanoidRootPart

	-- ------------------------------------------------------------- espera (a chave voa): controles travados
	eu:SetAttribute("Voando", true)
	eu:SetAttribute("VooInicio", MOCK_TIME + 1)
	quadro()
	check(VU.travado == true, "Voando: controles travados")
	check(VU.faixa.Visible and not VU.vento.Visible, "faixa VOANDO; vento só depois de decolar")
	M.Medidor.atualizar()
	check(not M.Medidor.caixa.Visible and not M.Medidor.dica.Visible, "voando: sem medidor nem dica da linha")
	-- ------------------------------------------------------------- decolagem
	MOCK_TIME = MOCK_TIME + 1
	local de, ate = hrp.Position, hrp.Position + Vector3.new(0, 0, 180)
	eu:SetAttribute("VooDe", de)
	eu:SetAttribute("VooAte", ate)
	eu:SetAttribute("VooInicio", MOCK_TIME)
	eu:SetAttribute("VooFim", MOCK_TIME + 1.6)
	local cam = workspace.CurrentCamera
	check(cam.CameraType == Enum.CameraType.Custom, "câmera volta da chave para o personagem e segue o voo")
	check(hrp:FindFirstChild("Vento") and hrp.Vento.ClassName == "Trail", "rastro de vento no personagem")
	local fx = workspace:FindFirstChild("VooFX")
	check(fx and #fx:GetChildren() >= 6, "poeira na decolagem")
	MOCK_TIME = MOCK_TIME + 0.8
	quadro()
	check(VU.vento.Visible and VU.vento.Linha1.BackgroundTransparency < 1, "linhas de vento no meio do voo")
	local fv = no(VU.tela, "Faixa")
	check(fv and fv.x >= 0 and fv.x + fv.w <= 640 and fv.w >= 200, "faixa cabe no celular")
	local VC = Config.VOO
	local d0, ar, pouso = P.anguloVoo(0.05, 0, VC), P.anguloVoo(0.5, 0, VC), P.anguloVoo(1, 0, VC)
	check(d0 and d0.dir < 0 and d0.qdir > 0, "decolagem: braços para trás, joelhos dobrados")
	check(ar and near(ar.dir, P.AJUSTES.VOO.AR_BRACO) and ar.qdir < 0, "no ar: braços esticados (para a frente com o corpo deitado)")
	check(pouso and near(pouso.dir, P.AJUSTES.VOO.POUSA_BRACO) and P.anguloVoo(nil, 0, VC) == nil and P.anguloVoo(2, 0, VC) == nil, "pouso e fim da pose")
	for _, t in ipairs(M.Notificacoes.coluna:GetChildren()) do if t.Name == "Toast" then t:Destroy() end end
	if FOTO then FOTO("v3-voo") end
	-- ------------------------------------------------------------- pouso
	MOCK_TIME = MOCK_TIME + 0.85
	eu:SetAttribute("VooPousoEm", MOCK_TIME)
	eu:SetAttribute("Voando", false)
	eu:SetAttribute("VooFim", 0)
	eu:SetAttribute("VooInicio", 0)
	quadro()
	check(VU.travado == false and not VU.faixa.Visible and not VU.vento.Visible, "pousou: controles livres, sem faixa")
	check(hrp:FindFirstChild("Vento") == nil, "rastro some no pouso")

	-- ------------------------------------------------------------- ESCONDIDO e laser perdido
	eu:SetAttribute("Escondido", true)
	quadro()
	check(not Am.escondido.Visible, "sem carro: sem selo")
	eu:SetAttribute("Carregando", "bolinha")
	quadro()
	check(Am.escondido.Visible and Am.escondido.Texto.Text:find(ctx.t("escondido"), 1, true), "carregando atrás da cobertura: ESCONDIDO")
	local re, ra = no(Am.tela, "Escondido"), no(Am.tela, "Aviso")
	check(re and re.x >= 0 and re.x + re.w <= 640 and re.y >= 0, "selo cabe no celular")
	local Ca = M.Carga
	local rc = Ca and Ca.tela and no(Ca.tela, "Carga")
	check(not rc or not sobrepoe(re, rc), "selo não cobre a caixa de carga")
	local _ = ra
	for _, t in ipairs(M.Notificacoes.coluna:GetChildren()) do if t.Name == "Toast" then t:Destroy() end end
	if M.Revelacao and M.Revelacao.banner then M.Revelacao.banner.Visible, M.Revelacao.flash.Visible = false, false end
	if FOTO then FOTO("v3-escondido") end
	-- laser com mira perdida apaga
	local snipers = Instance.new("Folder")
	snipers.Name = "Snipers"
	local sn = Instance.new("Model")
	local rifle = Instance.new("Part")
	rifle.Name = "Rifle"
	rifle.CFrame = CFrame.new(0, 29, 401)
	rifle.Parent = sn
	sn.PrimaryPart = rifle
	sn.Parent = snipers
	snipers.Parent = workspace
	sn:SetAttribute("AlvoId", eu.UserId)
	sn:SetAttribute("MiraEm", MOCK_TIME - 1)
	quadro()
	local laser = workspace:FindFirstChild("Laser")
	check(laser ~= nil and not Am.escondido.Visible, "mirando: laser aceso, sem selo")
	sn:SetAttribute("MiraEm", 0)
	sn:SetAttribute("PerdidaEm", MOCK_TIME)
	MOCK_TIME = MOCK_TIME + Config.SNIPER.PERDE / 2
	quadro()
	check(laser.Parent and laser.Transparency > 0.6 and laser.Transparency < 1 and Am.aviso.Carga.Visible == false, "mira perdida: o laser apaga e a carga zera")
	MOCK_TIME = MOCK_TIME + Config.SNIPER.PERDE
	quadro()
	check(workspace:FindFirstChild("Laser") == nil and Am.escondido.Visible, "laser sumiu; ESCONDIDO")
	local t1, vis1 = Am.sumir(0, 0, 0.6)
	local t2, vis2 = Am.sumir(0, 0.6, 0.6)
	check(near(t1, 0.35) and vis1 and t2 == 1 and not vis2, "Ameacas.sumir")
	eu:SetAttribute("Escondido", false)
	quadro()
	check(not Am.escondido.Visible, "visível: sem selo")
	-- limpa para as fotos da etapa E
	eu:SetAttribute("Carregando", "")
	snipers:Destroy()
	Am.aviso.Visible, Am.borda.Visible = false, false
	ctx.mudou("estado")
end

local FIM_E = FIM_FOTOS
FIM_FOTOS = function()
	minhas()
	if FIM_E then FIM_E() end
end
dofile("tests/test_ui_mobile.lua")
dofile = dofile0
FIM0()

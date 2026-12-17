-- WILD-EXPERIENCIA: o que o jogador vive no celular, no mock. Spawn no píer olhando o rio, corredores sem obstáculo
-- (píer, cabeça em T, peixeiro), barco ao lado do píer com Embarcar/Sentar, saída sempre no píer ou no convés (nunca
-- na água), câmera (zoom/oclusão, guarda do casco e da água, perseguição), mira automática na água, pesca inteira do
-- píer e do barco -> contador de peixes -> venda -> moedas -> save, cardume ao lado da doca dentro da água, e a UI do
-- celular (dica da 1ª vez, botões >= 44 px, nada sobre o pulo/analógico do Roblox, cartão com a carpa 3D).
dofile("tests/comum.lua")
dofile("tests/ui_layout.lua")
Font = Font or { new = function(fam, peso, estilo) return { Family = fam, Weight = peso, Style = estilo } end }
STORE = DATASTORE_MEMORIA()
MOCK_DATASTORE = function() return STORE end
local Boot = require(MODS.Boot)
require(MODS.BarcoModelo).carregar = function() error("sem rede") end
require(MODS.Modelos).carregar = function() error("sem rede") end
local H = Boot.iniciar({ teste = true, areaTerreno = { 64, 176, -128, 128 }, semVegetacao = true, esperar = function() end })
check(#H.diagnostico.erros == 0, "boot sem erros")
local Config = require(SHARED.Config)
local E = Config.EXPERIENCIA
local Experiencia = require(SHARED.Experiencia)
local Pesca = require(SHARED.Pesca)
local Terreno = require(SHARED.Terreno)
local Doca = require(MODS.Doca)
local PD = require(MODS.PlayerData)
local Vara = require(MODS.Vara)
local C = H.ctx
local g = Doca.geometria()
local areas = Doca.areas()
local NIVEL = Config.AGUA.NIVEL
C.adiar = function(f) f() end -- o task.defer do mock não roda

-- 1. spawn no píer, sobre a água, olhando o rio, com o ponto de pesca à frente
local doca = workspace.Doca
local sp = doca.SpawnDoca
local spos = sp.CFrame.Position
check(spos.Z < g.borda and spos.Z > g.zAgua and math.abs(spos.X - g.x0) < 0.01, "spawn no píer sobre a água")
check(sp.CFrame.LookVector.Z < -0.99, "spawn olhando para o rio (-Z)")
check(near(spos.Y + sp.Size.Y / 2, g.topo, 1e-3), "topo do spawn no nível do deck")
local ponto = doca.PontoDePesca.Ponto.Position
check(ponto.Z < spos.Z and (ponto - spos).Magnitude < 40, "ponto de pesca à frente e perto do spawn")
local h0, _, ag0 = Terreno.coluna(spos.X, spos.Z)
check(ag0 ~= nil and h0 < NIVEL, "debaixo do spawn é água")

-- 2. corredores sem obstáculo (caixa do personagem: 2 x 5 x 2 acima do chão)
local function aabb(p)
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
		local c = p.CFrame * Vector3.new(sx * p.Size.X / 2, sy * p.Size.Y / 2, sz * p.Size.Z / 2)
		lo = Vector3.new(math.min(lo.X, c.X), math.min(lo.Y, c.Y), math.min(lo.Z, c.Z))
		hi = Vector3.new(math.max(hi.X, c.X), math.max(hi.Y, c.Y), math.max(hi.Z, c.Z))
	end end end
	return lo, hi
end
local solidos = {}
for _, m in ipairs({ doca, workspace.MercadoDePeixe, workspace.LojaDeBarcos, workspace.LojaDePesca }) do -- WILD-LOJAS: lojas também
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.CanCollide ~= false then
			local lo, hi = aabb(d)
			table.insert(solidos, { d = d, lo = lo, hi = hi })
		end
	end
end
local function livre(a, b, nome)
	local passos = math.ceil((b - a).Magnitude / 0.5)
	for i = 0, passos do
		local p = a:Lerp(b, i / passos)
		for _, s in ipairs(solidos) do
			-- chão: o topo até 0,45 acima dos pés é degrau (o Humanoid sobe)
			if s.hi.Y > p.Y + 0.45 and s.lo.Y < p.Y + 5 and s.lo.X < p.X + 1 and s.hi.X > p.X - 1 and s.lo.Z < p.Z + 1 and s.hi.Z > p.Z - 1 then
				check(false, nome .. ": " .. s.d.Name .. " no caminho em " .. tostring(p))
				return false
			end
		end
	end
	check(true, nome)
	return true
end
local pe = function(x, z, y) return Vector3.new(x, y or g.topo, z) end
livre(pe(g.x0, spos.Z), pe(g.x0, g.zCabeca + 1.5), "spawn -> cabeça em T")
livre(pe(g.x0, g.zAgua - 4), pe(g.x0 - 6, g.zAgua - 5), "cabeça: lado do banco")
livre(pe(g.x0, g.zAgua - 4), pe(g.x0 + 6.5, g.zAgua - 5), "cabeça: lado do lampião")
livre(pe(g.x0, spos.Z), pe(g.x0, g.zTerra + 2, 1.85), "spawn -> margem (rampa do píer para a terra)")
local balcao = workspace.MercadoDePeixe.Balcao.Position
livre(pe(g.x0, g.zTerra - 4), pe(balcao.X + 1.8, balcao.Z, g.topo), "píer -> balcão do peixeiro")
check((pe(balcao.X + 1.8, balcao.Z) - balcao).Magnitude <= Config.VENDA.DIST, "frente do balcão ao alcance da venda")
-- WILD-LOJAS: do píer até a frente do balcão de cada loja (loja de pesca de frente para +X, de barcos para -X)
local function frenteLoja(m, lado)
	local b, t = m.Balcao.Position, m.Tablado
	return pe(b.X + lado * 2.8, b.Z, t.Position.Y + t.Size.Y / 2), t.Position.Y + t.Size.Y / 2
end
local fP, yP = frenteLoja(workspace.LojaDePesca, 1)
livre(pe(g.x0, g.zTerra + 2, math.max(g.topo, yP)), pe(fP.X, fP.Z, math.max(g.topo, yP)), "píer -> balcão da loja de pesca")
local fB, yB = frenteLoja(workspace.LojaDeBarcos, -1)
livre(pe(g.x0, g.zTerra + 2, math.max(g.topo, yB)), pe(fB.X, fB.Z, math.max(g.topo, yB)), "píer -> balcão da loja de barcos")
check((fP - workspace.LojaDePesca.Balcao.Position).Magnitude <= Config.LOJA.PROMPT_DIST and (fB - workspace.LojaDeBarcos.Balcao.Position).Magnitude <= Config.LOJA.PROMPT_DIST,
	"frente dos balcões ao alcance do prompt das lojas")

-- 3. câmera: zoom e oclusão no jogador; guarda do casco e da água; perseguição do barco
local plr = NOVO_JOGADOR(201, "Pescadora")
check(plr.CameraMinZoomDistance == E.CAMERA.MIN_ZOOM and plr.CameraMaxZoomDistance == E.CAMERA.MAX_ZOOM
	and plr.DevCameraOcclusionMode == "DevCameraOcclusionMode.Zoom", "câmera do jogador: zoom mín/máx e oclusão Zoom")
check(E.CAMERA.MIN_ZOOM >= 4, "sem primeira pessoa (a câmera entrava no casco)")
local cascoCF = CFrame.new(150, NIVEL - Config.BARCO.CALADO + Config.BARCO.CASCO.Y / 2, 30) * CFrame.Angles(0, 0.6, 0)
local cx = Experiencia.caixaCasco(cascoCF)
local dentro = cascoCF * Vector3.new(0.5, 0.2, 2)
local fora, mudou = Experiencia.guardaCamera(dentro, cascoCF.Position + Vector3.new(0, 3, 0), { cx }, NIVEL)
local l = cx.cf:PointToObjectSpace(fora)
check(mudou and l.Y >= cx.size.Y / 2 + E.CAMERA.FOLGA_CASCO - 1e-3, "câmera dentro do casco sobe para fora")
local sob = Experiencia.guardaCamera(Vector3.new(g.x0, g.topo - 1.5, g.zAgua + 3), Vector3.new(g.x0, g.topo + 4.5, g.zAgua - 2), {}, NIVEL)
check(sob.Y >= NIVEL + E.CAMERA.ACIMA_AGUA - 1e-6, "câmera debaixo do píer sobe acima da água")
local livreCam, mud2 = Experiencia.guardaCamera(Vector3.new(0, 20, 0), Vector3.new(0, 5, 10), { cx }, NIVEL)
check(not mud2 and livreCam.Y == 20, "câmera livre não muda")
local okPer = true
for k = 0, 7 do
	local cf = CFrame.new(140, NIVEL - Config.BARCO.CALADO + 0.7, 20) * CFrame.Angles(0.15 * math.sin(k), k * math.pi / 4, 0.1)
	local c = Experiencia.cameraBarco(cf, NIVEL)
	local lc = Experiencia.caixaCasco(cf).cf:PointToObjectSpace(c.Position)
	local h = Experiencia.caixaCasco(cf).size / 2
	if c.Position.Y < NIVEL + E.CAMERA.ACIMA_AGUA or (math.abs(lc.X) < h.X and math.abs(lc.Y) < h.Y and math.abs(lc.Z) < h.Z) then okPer = false end
end
check(okPer, "câmera de perseguição sempre acima da água e fora do casco (8 rumos)")
local a1, l1 = Experiencia.entradaBarco(0, 0, Vector3.new(0.5, 0, -0.9))
local a2, l2 = Experiencia.entradaBarco(1, -1, Vector3.new(0, 0, 1))
local a3 = Experiencia.entradaBarco(0, 0, Vector3.new(0.02, 0, 0.03))
check(near(a1, 0.9) and near(l1, 0.5) and a2 == 1 and l2 == -1 and a3 == 0, "analógico do celular dirige quando o VehicleSeat está zerado")

-- 4. barco: na vaga ao lado do píer, prompts, piloto/passageiro, saída segura
local function personagem(p, pos)
	local ch = Instance.new("Model")
	ch.Name = p.Name
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.CFrame = CFrame.new(pos)
	hrp.Parent = ch
	ch.PrimaryPart = hrp
	local hum = Instance.new("Humanoid")
	hum.Parent = ch
	ch.Parent = workspace
	p.Character = ch
	return ch, hum, hrp
end
local donaCh, donaHum, donaHrp = personagem(plr, pe(g.x0, spos.Z, g.topo + 3))
local amigo = NOVO_JOGADOR(202, "Amigo")
local amigoCh, amigoHum, amigoHrp = personagem(amigo, pe(g.x0 + 1, spos.Z, g.topo + 3))
local avisos = {}
local avisoOrig = C.aviso
C.aviso = function(p, k) table.insert(avisos, k) end
FIRE(C.prompt.Triggered, plr)
local barco = C.barcos.de(plr)
check(barco ~= nil and avisos[#avisos] == "barco_pronto", "Pegar barco cria o barco e avisa (texto existe: "
	.. tostring(require(SHARED.TextosPesca).AVISOS.barco_pronto ~= nil) .. ")")
check(require(SHARED.TextosPesca).AVISOS.barco_pronto ~= nil and require(SHARED.TextosPesca).AVISOS.espera ~= nil, "avisos do barco têm texto")
local casco = barco.PrimaryPart
local _, dDoca = Experiencia.pontoNaDoca(areas, casco.Position, 0)
check(dDoca > Config.BARCO.CASCO.X / 2 and dDoca < 9, "barco na vaga AO LADO do píer (" .. string.format("%.1f", dDoca) .. " studs)")
check(barco.Assento.Occupant == nil, "não senta sozinho: o jogador escolhe Embarcar")
local embarcar, sentar = barco:FindFirstChild("Embarcar", true), barco:FindFirstChild("Sentar", true)
check(embarcar and sentar and embarcar.ActionText == "Embarcar" and sentar.ActionText == "Sentar", "prompts Embarcar e Sentar no barco")
local function mudou(seat) FIRE(seat:GetPropertyChangedSignal("Occupant")) end
FIRE(embarcar.Triggered, amigo)
check(barco.Assento.Occupant == nil and avisos[#avisos] == "barco_de_outro", "outro jogador não pilota o barco alheio")
FIRE(embarcar.Triggered, plr)
mudou(barco.Assento)
check(barco.Assento.Occupant == donaHum and barco:GetAttribute("Piloto") == 201 and embarcar.Enabled == false, "Embarcar senta a dona no piloto (posse de rede)")
FIRE(sentar.Triggered, amigo)
mudou(barco.Passageiro)
check(barco.Passageiro.Occupant == amigoHum and barco:GetAttribute("Piloto") == 201, "passageiro senta sem virar piloto")
local function levantar(seat, hum)
	rawget(seat, "_p").Occupant = nil
	hum.SeatPart = nil
	mudou(seat)
end
levantar(barco.Assento, donaHum)
local p1 = donaHrp.Position
local q1, d1 = Experiencia.pontoNaDoca(areas, p1, 0)
check(d1 < 1e-6 and near(p1.Y, g.topo + E.SAIDA.ALTURA, 1e-3) and embarcar.Enabled == true and barco:GetAttribute("Piloto") == 0,
	"Sair perto do píer: em pé no píer (" .. tostring(p1) .. ")")
-- longe do píer: no convés
casco.CFrame = CFrame.new(g.x0 + 60, casco.Position.Y, 30) * CFrame.Angles(0, 1.1, 0)
for _, d in ipairs(barco:GetDescendants()) do if d:IsA("BasePart") and d ~= casco then d.CFrame = casco.CFrame end end
FIRE(embarcar.Triggered, plr)
mudou(barco.Assento)
levantar(barco.Assento, donaHum)
local p2 = donaHrp.Position
local l2c = casco.CFrame:PointToObjectSpace(p2)
check(p2.Y > NIVEL + 2.5 and math.abs(l2c.X) < Config.BARCO.CASCO.X / 2 and math.abs(l2c.Z) < Config.BARCO.CASCO.Z / 2,
	"Sair longe do píer: em pé no convés, acima da água (" .. tostring(p2) .. ")")
-- barco removido com o passageiro sentado: o passageiro vai para um lugar seguro
C.barcos.remover(plr)
check(amigoHrp.Position.Y > NIVEL + 2.5, "barco removido: passageiro fica em pé no convés/píer, não na água")
C.aviso = avisoOrig

-- 5. mira automática (pura): da cabeça em T mirando a terra -> água; do meio do mato -> nada
local function aguaF(x, z) local h, _, a = Terreno.coluna(x, z) if not a then return nil end return a, a - h end
local function noPier(p)
	for _, a in ipairs(areas) do if p.X >= a.x0 - 0.5 and p.X <= a.x1 + 0.5 and p.Z >= a.z0 - 0.5 and p.Z <= a.z1 + 0.5 then return true end end
	return false
end
local cab = pe(g.x0, g.zCabeca + 2, g.topo + 3)
local dv, fv, pv = Pesca.mirarAgua(cab, Vector3.new(0, 0, 1), 0.5, aguaF, noPier)
check(dv and pv and select(1, Pesca.validarLance(cab, dv, fv, aguaF, noPier)) == true and not noPier(pv), "mira em terra/píer vira água livre perto")
local d0, f0 = Pesca.mirarAgua(cab, Vector3.new(0, 0, -1), 0.2, aguaF, noPier)
check(d0 and d0.Z < -0.99 and near(f0, 0.2, 0.051), "mira já na água não muda")
check(Pesca.mirarAgua(pe(g.x0, g.zTerra + 80), Vector3.new(0, 0, 1), 1, aguaF, nil) == nil, "sem água ao alcance: nada")

-- 6. pesca inteira do píer e do barco -> Peixes +1 -> vender -> moedas -> save
local mochila = Instance.new("Folder")
mochila.Name = "Backpack"
mochila.Parent = plr
rawget(mochila, "_p").ClassName = "Backpack"
local d = PD.carregar(plr)
local tool = Vara.dar(plr, C.modeloVara)
tool.Parent = donaCh
local S = C.pesca
local P = Config.PESCA
local function contar() local n = 0 for _ in pairs(PD.resumo(plr).peixes) do n = n + 1 end return n end
local function pescar(rotulo, dir, forca)
	local okL, pt, aj = S.lancar(plr, dir, forca)
	check(okL == true, rotulo .. ": lance aceito" .. (aj and " (mira automática)" or ""))
	for _ = 1, 60 do if S.estado(plr).fase ~= "voo" then break end S.passo(0.05) end
	check(S.estado(plr).fase == "espera", rotulo .. ": boia pousou na água")
	S.forcarPeixe(plr, { especie = "carpa", raridade = 1, peso = 3.5, comp = 57 })
	S.fisgarJa(plr)
	S.passo(0.05)
	check(S.estado(plr).fase == "fisgada" and S.puxar(plr) == true, rotulo .. ": fisgada -> PUXAR")
	local n = 0
	while S.estado(plr).fase == "briga" and n < 4000 do
		local b = S.estado(plr).briga
		S.segurar(plr, b.T < (P.VERDE[1] + P.VERDE[2]) / 2)
		S.passo(0.05)
		n = n + 1
	end
	check(S.estado(plr).fase == "segura" and plr:GetAttribute("PescaPeixe") == "carpa", rotulo .. ": peixe na mão")
	for _ = 1, math.ceil(P.SEGURA_T / 0.05) + 2 do S.passo(0.05) end
end
donaHrp.CFrame = CFrame.new(pe(g.x0, g.zCabeca + 1.5, g.topo + 3))
local n0 = contar()
pescar("do píer, mirando a terra", Vector3.new(0, 0, 1), 1)
check(contar() == n0 + 1, "contador Peixes +1 depois da captura")
C.barcos.pedir(plr, 1e6)
local b2 = C.barcos.de(plr)
b2.PrimaryPart.CFrame = CFrame.new(g.x0 + 40, b2.PrimaryPart.Position.Y, 30)
donaHrp.CFrame = b2.PrimaryPart.CFrame * CFrame.new(Config.BARCO.ASSENTO + Vector3.new(0, 2, 0))
pescar("do barco", Vector3.new(0, 0, -1), 0.4)
check(contar() == n0 + 2, "contador Peixes +2 (barco)")
donaHrp.CFrame = CFrame.new(balcao + Vector3.new(2.5, 0, 0))
local antes = d.dinheiro
C.mercado.pedido(plr, "vender_tudo", false)
local resumo = PD.resumo(plr)
check(d.dinheiro > antes and resumo.dinheiro == d.dinheiro and contar() == 0, "vender no peixeiro: moedas sobem, inventário zera")
PD.salvarSujos()
local salvo = nil
for _, v in pairs(STORE.dados) do salvo = v end
check(salvo ~= nil and salvo.dinheiro == d.dinheiro, "dados salvos com as moedas")
check(resumo.lances >= 2, "resumo traz os lances (dica da 1ª vez some)")

-- 7. cardume ao lado da doca: zona perto do píer, peixes dentro da água (nunca no terreno nem fora d'água)
local UIF = Instance.new("Folder")
UIF.Name = "PescaUI"
local L = "tests/_lua/StarterPlayer/StarterPlayerScripts/PescaUI/"
for _, n in ipairs({ "Interface", "Peixes", "Visual", "PainelBarco" }) do MODULE(UIF, n, L .. n .. ".lua") end
local Peixes = require(UIF.Peixes)
local perto = false
for _, x in ipairs(Config.CARDUMES.ZONAS) do if math.abs(x - g.x0) < 10 then perto = true end end
check(perto, "há uma zona de cardume ao lado da doca")
local okN = true
for x = g.x0 - 30, g.x0 + 30, 3 do
	for dz = -20, 20, 4 do
		for _, prof in ipairs({ Config.CARDUMES.PROF[1], Config.CARDUMES.PROF[2] + 1 }) do
			local p = Peixes.dentroDaAgua(x, Terreno.centro(x) + dz, prof)
			local h = Terreno.coluna(p.X, p.Z)
			if not (p.Y <= NIVEL - 0.5 + 1e-6 and p.Y >= h + 0.5) then okN = false end
		end
	end
end
check(okN, "peixes perto da doca sempre dentro da água (acima do fundo, abaixo da superfície)")
check(Config.CARDUMES.PROF[1] <= 1, "nado raso o bastante para ver do píer")

-- 8. UI do celular: 780 x 360 (19,5:9) com a barra do Roblox (36) e 1280 x 720; pulo e analógico livres
local Interface = require(UIF.Interface)
local Textos = require(SHARED.TextosPesca)
PG = Instance.new("Folder")
PG.Name = "PlayerGui"
PG.Parent = plr
local cam = Instance.new("Camera")
cam.Parent = workspace
function TELA(w, h)
	rawget(cam, "_p").ViewportSize = Vector2.new(w, h)
	local s = rawget(cam, "_p")["_pc_ViewportSize"]
	if s then FIRE(s) end
end
TELA(780, 360)
local ui = Interface.criar(PG, Config, Textos, cam)
local painel = require(UIF.PainelBarco).criar(PG, cam)
local function caixaDe(o, W, Ha)
	for _, gg in ipairs(TELAS()) do for _, no in ipairs(LAYOUT(gg, W, Ha)) do if no.o == o then return no end end end
end
local function visivel(o)
	while o and o ~= PG do
		if o.Visible == false or (o.ClassName == "ScreenGui" and o.Enabled == false) then return false end
		o = o.Parent
	end
	return true
end
local function toca(a, r) return a.x < r[1] + r[3] - 1 and r[1] < a.x + a.w - 1 and a.y < r[2] + r[4] - 1 and r[2] < a.y + a.h - 1 end
local function conferir(rotulo, objs, modal)
	for _, tam in ipairs({ { 780, 360, 36 }, { 640, 360, 36 }, { 1280, 720, 58 } }) do
		local W, Hs, ins = tam[1], tam[2], tam[3]
		TELA(W, Hs)
		local Ha = Hs - ins
		local z = Experiencia.zonasToque(W, Ha)
		local nos = {}
		for _, o in ipairs(objs) do
			if visivel(o) then
				local no = caixaDe(o, W, Ha)
				table.insert(nos, { o.Name, no })
				if toca(no, z.pulo) then check(false, rotulo .. ": " .. o.Name .. " sobre o pulo do Roblox em " .. W) end
				if not modal and toca(no, z.analogico) then check(false, rotulo .. ": " .. o.Name .. " na área do analógico em " .. W) end
				if no.x < 0 or no.y < 0 or no.x + no.w > W + 0.5 or no.y + no.h > Ha + 0.5 then check(false, rotulo .. ": " .. o.Name .. " fora da tela em " .. W) end
				if o.ClassName == "TextButton" and (no.w < 44 or no.h < 44) then check(false, rotulo .. ": botão " .. o.Name .. " < 44 px") end
			end
		end
		for i = 1, #nos do for j = i + 1, #nos do
			local a, b = nos[i][2], nos[j][2]
			if toca(a, { b.x, b.y, b.w, b.h }) then check(false, rotulo .. ": " .. nos[i][1] .. " sobre " .. nos[j][1] .. " em " .. W) end
		end end
	end
	TELA(780, 360)
	check(true, rotulo .. ": layout conferido")
end
local principais = { ui.botao, ui.recolher, ui.dicaPrimeira, ui.dica, ui.brigaPainel, ui.fisgou, ui.botaoInv, ui.raiz.HUD, ui.toast, painel.botao, painel.velocidade }
ui:dados(PD.resumo(plr))
ui:fase("sem_vara")
ui:dicaInicial(true)
check(ui.botao.Text == Textos.EQUIPAR and ui.botao.Parent.Visible, "sem a vara: botão PEGAR VARA (não some)")
ui:fase("ocioso")
check(ui.dicaPrimeira.Visible and ui.dicaPrimeira.Texto.Text == Textos.DICA_PRIMEIRA and not ui.dica.Visible, "dica da primeira vez no ocioso")
conferir("dica", principais)
FOTO_TAM = { celular = { 780, 360 } }
FOTO("dica")
ui:fase("carregando")
ui:forca(0.65)
conferir("carregando", principais)
FOTO("lancando")
ui:dicaInicial(false)
check(not ui.dicaPrimeira.Visible, "dica some depois do 1º lance")
ui:fase("briga")
ui:briga({ T = 0.6, E = 0.5, D = 22, D0 = 30, corrida = false })
painel.mostrar(true)
conferir("briga no barco", principais)
FOTO("briga")
painel.esconder()
ui:fase("segura")
ui:cartao({ especie = "carpa", raridade = 1, peso = 3.5, comp = 57, preco = 21 })
local passo = Peixes.vitrine(ui.cartaoVista, "carpa")
check(passo ~= nil and ui.cartaoVista:FindFirstChild("Mundo") and ui.cartaoVista.Mundo:FindFirstChildOfClass("Model")
	and ui.cartaoVista.CurrentCamera ~= nil, "cartão: carpa 3D num WorldModel do ViewportFrame")
if passo then passo(0.1) end
check(ui.cartaoQuadro.Visible and visivel(ui.cartaoVista), "cartão da captura visível com a vista 3D")
conferir("cartao", { ui.cartaoQuadro }, true) -- modal: cobre o analógico de propósito, mas nunca o pulo
FOTO("cartao")
ui.cartaoQuadro.Visible = false
ui:fase("ocioso")
ui:dados({ dinheiro = 30, xp = 40, nivel = 1, xpNivel = 40, xpProx = 60, max = 60, protegerRaros = true, lances = 3, peixes = {
	a = { especie = "carpa", raridade = 1, peso = 3.5, comp = 57, preco = 21 },
	b = { especie = "truta", raridade = 2, peso = 1.2, comp = 45, preco = 33 } } })
ui:abrirInventario(true, true)
check(ui.botaoInv.Text == string.format(Textos.INVENTARIO, 2, 60) and not ui.dicaVenda.Visible, "no peixeiro: Peixes 2/60 e venda liberada")
FOTO("venda")
ui:dados({ dinheiro = 84, xp = 40, nivel = 1, xpNivel = 40, xpProx = 60, max = 60, protegerRaros = true, lances = 3, peixes = {} })
check(ui.dinheiro.Text == "84" and ui.botaoInv.Text == string.format(Textos.INVENTARIO, 0, 60), "depois da venda: moedas e contador atualizados")
ui:aviso(string.format(Textos.AVISOS.vendido, "54"))
FOTO("vendido")
ui:abrirInventario(false)
FOTOS_IMPRIMIR()
FIM()

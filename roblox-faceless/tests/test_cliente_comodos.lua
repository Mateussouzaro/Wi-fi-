-- FACELESS-SISTEMAS: restaurante, cozinha e lavanderia neste aparelho, com o servidor inteiro do outro lado: portas de vaivém e panelas que balançam
-- e param, lençóis que cedem para quem passa, a silhueta atrás do pano (some com a lanterna, de perto, de lado e com o tempo), sons e avisos.
dofile("tests/dupla.lua")
DUPLA.subir({ outros = 1, semente = 5 })
local RS = game:GetService("ReplicatedStorage")
local Config, Planta, Art, Textos = require(RS.Shared.Config), require(RS.Shared.Planta), require(RS.Shared.Articulacoes), require(RS.Shared.Textos)
local Mundo, Som, Estado, Comodos, Luzes = CLI("Mundo"), CLI("Som"), CLI("Estado"), CLI("Comodos"), CLI("LuzesCliente")
local MV = CLI("MonstroVisual")
local PPS = game:GetService("ProximityPromptService")
local P, M, S, Po, R = ctx.partida, ctx.monstro, ctx.assombro, ctx.Portas, ctx.roteiro
local V3, HI = Vector3.new, H.hotel.itens
local V, CO = Config.VARAL.VULTO, Config.DIRETOR.COMODOS
local function L(k, v) return Textos.t("pt", k, v) end
JOGAR(13)
check(Estado.fase() == "JOGANDO", "em jogo")
M.ocultar()
M.acordar = function() end
S.passo = function() end
for _, t in ipairs({ "chave", "energia" }) do Po.destrancar(t) end
for _, c in ipairs({ "andar", "terreo", "subsolo" }) do ctx.Luzes.ligar(c, true) end
local colega = COLEGAS[1]
P.r.jogadores[EU.UserId].protegidoAte, P.r.jogadores[colega.UserId].protegidoAte = math.huge, math.huge
IR(colega, V3(-45, 3, 28))
local function peca(id) return HI[id].modelo end
local function mover(m, k, v) m:SetAttribute(k, v) FIRE(m.AttributeChanged, k) end -- o simulador não repete o sinal do servidor no aparelho
local olha -- para onde a câmera olha
local function em(x, y, z, alvo)
	IR(EU, V3(x, y + 3, z))
	olha = alvo
	EU.Character:PivotTo(CFrame.lookAt(V3(x, y + 3, z), V3(alvo.X, y + 3, alvo.Z)))
end
--- quadros com a câmera presa no olhar pedido
local function quadros(s, fn)
	for _ = 1, math.max(1, math.floor(s * 30 + 0.5)) do
		QUADRO(1 / 30)
		if olha then
			local h = EU.Character.Head.Position
			workspace.CurrentCamera.CFrame = CFrame.lookAt(h, olha)
		end
		if fn then fn() end
	end
end

-- 1. porta de vaivém: passa do ponto, volta e assenta; atrás dela se vê enquanto balança
do
	local e = Po.porId.cozinha_o
	em(-60, 0, -6, e.centro + V3(0, 4, 0))
	quadros(3)
	check(Mundo.sala == "restaurante" and Mundo.ve("cozinha"), "do restaurante a cozinha é desenhada: o passa-pratos nunca fecha")
	mover(e.modelo, "Folha", 1)
	local maior = 0
	quadros(1.2, function() maior = math.max(maior, Mundo.abertura(e.modelo, "Folha")) end)
	check(near(Mundo.abertura(e.modelo, "Folha"), 1, 0.05) and maior < 1.15, "empurrada, a folha abre e fica")
	mover(e.modelo, "Folha", 0)
	local menor, trocas, antes = 1, 0, 1
	quadros(6, function()
		local t = Mundo.abertura(e.modelo, "Folha")
		menor = math.min(menor, t)
		if t * antes < 0 then trocas = trocas + 1 end
		if t ~= 0 then antes = t end
	end)
	check(menor < -0.15 and trocas >= 2, "solta, passa do meio e volta (" .. trocas .. " vezes, até " .. string.format("%.2f", menor) .. ")")
	check(Mundo.abertura(e.modelo, "Folha") == 0, "e para encostada")
	mover(e.modelo, "Folha", -0.8)
	quadros(1.5)
	check(near(Mundo.abertura(e.modelo, "Folha"), -0.8, 0.05), "para o outro lado, devagar")
	mover(e.modelo, "Folha", 0)
	quadros(6)
end
-- 2. panelas: um toque do servidor e elas balançam sozinhas
do
	local m = peca("panelas")
	mover(m, "Toque", (m:GetAttribute("Toque") or 0) + 1)
	local maior = 0
	quadros(1, function() maior = math.max(maior, math.abs(Mundo.abertura(m, "Fixo"))) end)
	check(maior > 0.2 and maior <= 1.2, "as panelas balançam (" .. string.format("%.2f", maior) .. ")")
	quadros(16)
	check(Mundo.abertura(m, "Fixo") == 0, "e param")
end
-- 3. lavadora: o painel acende e a porta treme; desligou, tudo quieto
do
	local m = peca("lavadora_1")
	local porta
	for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and Art.grupo(p.Name) == "Porta" then porta = p end end
	local de, mexeu = porta.CFrame, 0
	mover(m, "Ligada", true)
	quadros(1, function() mexeu = math.max(mexeu, (porta.CFrame.Position - de.Position).Magnitude) end)
	local painel
	for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and p.Name:sub(1, 9) == "LuzPainel" then painel = p end end
	check(mexeu > 0.002 and mexeu < 0.2, "ligada, a porta treme sem abrir (" .. string.format("%.3f", mexeu) .. ")")
	em(-26, -14, -36, m:GetPivot().Position + V3(0, 5, 0))
	quadros(2)
	check(painel and painel.Material == Enum.Material.Neon, "o painel acende")
	mover(m, "Ligada", false)
	quadros(1)
	check((porta.CFrame.Position - de.Position).Magnitude < 1e-3 and painel.Material ~= Enum.Material.Neon, "desligada, volta ao lugar e apaga")
end
-- 4. lençóis: cedem para o lado de quem passa, fazem som e assentam
do
	local m = peca("varal_1")
	local cf, c = m:GetPivot(), Planta.panos("varal_lencois")[2]
	em(-6, -14, -31, V3(-20, -9, -38))
	quadros(1)
	check(next(Comodos._varais) ~= nil and Comodos._varais[m] ~= nil, "o aparelho conhece os varais")
	local antes, maior = TOCOU("lencol"), 0
	for i = 0, 20 do -- EU atravessa o pano do meio, de +Z para -Z
		local p = cf * V3(c[1], 0, 3 - i * 0.3)
		EU.Character:PivotTo(CFrame.new(p.X, -11, p.Z))
		QUADRO(1 / 30)
		QUADRO(1 / 30)
		local t = Mundo.abertura(m, "Pano2")
		if math.abs(t) > math.abs(maior) then maior = t end
	end
	check(TOCOU("lencol") > antes and math.abs(maior) > 0.12, "quem passa mexe o lençol (" .. string.format("%.2f", maior) .. ")")
	local barra = Art.cf(Art.DEFS.varal_lencois.Pano2, maior) * V3(c[1], -9, 0)
	check(barra.Z < -0.3, "a barra vai para onde a pessoa vai")
	check(Mundo.abertura(m, "Pano1") == 0 and Mundo.abertura(m, "Pano3") == 0 or math.abs(Mundo.abertura(m, "Pano1")) < math.abs(maior), "os outros panos não vão junto")
	olha = nil
	quadros(14)
	check(Mundo.abertura(m, "Pano2") == 0, "e assenta")
end
-- 5. a silhueta atrás do pano
local function varalVisto() -- um lugar de onde se vê um pano de frente
	for _, l in ipairs({ { "varal_1", 1 }, { "varal_1", -1 }, { "varal_2", 1 }, { "varal_2", -1 }, { "varal_3", 1 }, { "varal_3", -1 } }) do
		local e = peca(l[1]):GetPivot()
		local de = e * V3(0, 0, 10 * l[2])
		if Planta.livre(de.X, -14, de.Z, 1, 5) and Planta.sala(de.X, -13, de.Z).id == "lavanderia" then return l[1], l[2], de, e * V3(0, -5, 0) end
	end
end
local qual, lado, de, meio = varalVisto()
local cfv, pano = peca(qual):GetPivot(), Planta.panos("varal_lencois")[2]
local base = cfv * V3(pano[1], 0, 0.5 * lado)
local EVENTO = { tipo = "vulto", pos = V3(base.X, -14, base.Z), rot = 0, lado = lado, pano = 2, s = CO.VULTO.S }
local function lanterna(sim) if (EU:GetAttribute("Lanterna") == true) ~= sim then ENTRADA(true, "F") ENTRADA(false, "F") JOGAR(0.2) end end
local function aparecer(alvo)
	em(de.X, -14, de.Z, alvo or meio)
	quadros(0.6)
	Comodos.fim = nil
	local ok = Comodos.vulto(EVENTO)
	quadros(0.1)
	return ok
end
lanterna(false)
do
	local antes = TOCOU("lencol")
	check(aparecer() and Comodos.atual ~= nil and TOCOU("lencol") == antes + 1, "ele surge atrás do lençol, com o som do pano")
	local a = Comodos.atual
	check(a.gui.GroupTransparency > 0.5, "aos poucos")
	quadros(V.FORMA + 0.3)
	check(near(a.gui.GroupTransparency, 0, 0.01) and a.pasta.Parent == workspace.CurrentCamera, "a sombra se forma")
	local l = cfv:PointToObjectSpace(a.parte.Position)
	check(l.Z * lado > 0.2 and l.Z * lado < 1.2 and near(l.X, pano[1], 0.4) and a.parte.CFrame.LookVector:Dot(cfv:VectorToWorldSpace(V3(0, 0, lado))) > 0.95, "no lado do pano que a pessoa vê, virada para ela")
	check(a.parte.CanCollide == false and a.parte.CanQuery == false and #a.gui:GetDescendants() > 20, "sem colisão; é um desenho macio")
	if a.corpo then
		local b = cfv:PointToObjectSpace(a.corpo:GetPivot().Position) -- os pés no piso são medidos nos ossos de verdade (teste_cliente_no_roblox)
		check(b.Z * lado < 0, "o corpo está do outro lado")
		local posto = 0
		for _, x in ipairs(a.corpo:GetDescendants()) do if x:IsA("Bone") and x.Transform ~= CFrame.new() then posto = posto + 1 end end
		check(posto > 20, "em pé, na pose de quem espera (" .. posto .. " ossos)")
	end
	check(Comodos.vulto(EVENTO) == false, "uma silhueta de cada vez")
	lanterna(true)
	quadros(0.4)
	check(Comodos.atual == nil and Comodos.fim == "luz", "a luz da lanterna chega: não há ninguém (" .. tostring(Comodos.fim) .. ")")
	check(workspace.CurrentCamera:FindFirstChild("VultoLocal") == nil and TOCOU("lencol") == antes + 2, "some sem deixar nada, e o pano balança")
end
do -- lanterna acesa olhando para outro lado não apaga
	aparecer(de + V3(0, 0, 40 * lado))
	quadros(V.FORMA + 0.5)
	check(Comodos.atual ~= nil, "com a luz virada para outro lado ela fica")
	olha = meio
	quadros(0.4)
	check(Comodos.fim == "luz", "virou a luz para ela: some")
	lanterna(false)
end
do
	aparecer()
	quadros(V.FORMA + 0.2)
	local perto = cfv * V3(pano[1], 0, 2.4 * lado)
	em(perto.X, -14, perto.Z, meio)
	quadros(0.2)
	check(Comodos.fim == "perto", "chegar perto: some (" .. tostring(Comodos.fim) .. ")")
	aparecer()
	quadros(V.FORMA + 0.2)
	local canto = cfv * V3(pano[1] + 9, 0, 4 * lado)
	EU.Character:PivotTo(CFrame.new(canto.X, -11, canto.Z))
	quadros(0.2)
	check(Comodos.fim == "lado", "de lado não dá para ver que é um pano (" .. tostring(Comodos.fim) .. ")")
	aparecer()
	quadros(V.FORMA + CO.VULTO.S + 0.3)
	check(Comodos.fim == "tempo" and Comodos.atual == nil, "e com o tempo ela some sozinha")
end
-- pelo caminho inteiro: o servidor pede, o aparelho mostra
do
	local a, v
	for _, l in ipairs({ { "varal_1", 1 }, { "varal_1", -1 }, { "varal_2", 1 }, { "varal_2", -1 }, { "varal_3", 1 }, { "varal_3", -1 } }) do
		local c = peca(l[1]):GetPivot()
		local p = c * V3(0, 0, 9 * l[2])
		if not v and Planta.livre(p.X, -14, p.Z, 1, 5) then
			em(p.X, -14, p.Z, c * V3(0, -5, 0))
			ctx.Jogadores.olhar(EU, (olha - EU.Character.Head.Position).Unit)
			ANDAR(0.1)
			for _, x in ipairs(P.alvos()) do if x.id == EU.UserId then a = x end end
			a.sala = Planta.sala(a.pos.X, a.pos.Y, a.pos.Z)
			v = S.pano(a)
		end
	end
	check(v ~= nil and S.POSSIVEL.lencois(a) and S.fazer("lencois", a), "o susto dos lençóis vale aqui")
	quadros(0.2)
	check(v ~= nil and Comodos.atual ~= nil and Comodos.atual.m == peca(v.id) and Comodos.atual.nome == "Pano" .. v.pano, "a silhueta aparece no pano que o servidor escolheu")
	quadros(V.FORMA + CO.VULTO.S + 0.5)
end
-- 6. sons: o jantar cala de uma vez; louça e geladeira
olha = nil
em(-24, 0, 10, V3(-43, 5, 10))
do
	local n = TOCOU("jantar_fantasma")
	P.todos({ tipo = "som3d", som = "jantar_fantasma", pos = V3(-56, 4, 11), alcance = 60, dur = 6, id = "jantar" })
	quadros(0.3)
	check(TOCOU("jantar_fantasma") == n + 1 and VEJO(L("som_jantar_fantasma")) ~= nil, "vozes e talheres, com legenda")
	local vivos = 0
	for _, s in ipairs(workspace:GetDescendants()) do if s:IsA("Sound") and s.Name == "jantar_fantasma" and s.Parent ~= nil then vivos = vivos + 1 end end
	P.todos({ tipo = "cala", id = "jantar" })
	quadros(0.4)
	local depois = 0
	for _, s in ipairs(workspace:GetDescendants()) do if s:IsA("Sound") and s.Name == "jantar_fantasma" and s.Parent ~= nil and s.Volume > 0 and (s.IsPlaying ~= false) then depois = depois + 1 end end
	check(vivos == 1 and depois == 0, "cala de uma vez (" .. vivos .. " -> " .. depois .. ")")
	P.todos({ tipo = "cala", id = "nada" })
	quadros(0.1)
end
do
	em(-44, 0, -28, V3(-44, 5, -47))
	local n = TOCOU("geladeira_zumbe")
	quadros(2)
	check(TOCOU("geladeira_zumbe") > n, "com luz no térreo a geladeira zumbe")
	n = TOCOU("louca")
	quadros(3)
	check(TOCOU("louca") == n, "sem ele por perto a louça fica quieta")
	M.acordar = nil
end
-- 7. o trinco: de dentro a placa diz Destrancar; de fora, Trancada
do
	local e = Po.porId.rest_servico
	local function placa()
		e.prompt.Style = Enum.ProximityPromptStyle.Custom
		FIRE(PPS.PromptShown, e.prompt)
		quadros(0.2)
		local dentro, fora = VEJO(Textos.alto(L("ac_destrancar"))) ~= nil, VEJO(Textos.alto(L("ac_trancada"))) ~= nil
		FIRE(PPS.PromptHidden, e.prompt)
		quadros(0.1)
		return dentro, fora
	end
	em(-33, 0, -5, V3(-30, 4, -5))
	quadros(1)
	local a, b = placa()
	check(a and not b, "de dentro: Destrancar")
	em(-27, 0, -5, V3(-30, 4, -5))
	quadros(1)
	a, b = placa()
	check(b and not a, "de fora: Trancada")
end
-- 8. escondido na geladeira, a placa diz onde
do
	local g
	for _, e in ipairs(ctx.Esconderijos.lista) do if e.modelo == peca("geladeira_1") then g = e end end
	check(g ~= nil, "a geladeira é esconderijo")
	IR(EU, g.entrada + V3(0, 3, 0))
	olha = nil
	quadros(0.2)
	local antes = TOCOU("geladeira_fecha")
	P.esconder(EU, g.id)
	JOGAR(0.6)
	check(Estado.vida() == "escondido" and VEJO(L("ob_geladeira")) ~= nil and TOCOU("geladeira_fecha") > antes, "dentro da geladeira: a placa e o som são dela")
end
local l = {}
for k, v in pairs(DIAG.falhas) do table.insert(l, k .. ": " .. tostring(v):sub(1, 300)) end
check(#l == 0, "cliente sem erro: " .. table.concat(l, " | "))
FIM()

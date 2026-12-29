-- FACELESS-SISTEMAS: o que o aparelho decide sozinho, com o servidor inteiro do outro lado: ambientes escondidos quando ninguém os vê, orçamento
-- de luzes por qualidade, corpos dos colegas, câmera que não acumula desvio, microfone opcional e a tela de carregamento.
dofile("tests/dupla.lua")
DUPLA.subir({ outros = 1 })
local P = function(o) return rawget(o, "_p") end
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Planta = require(game:GetService("ReplicatedStorage").Shared.Planta)
local Vis = require(game:GetService("ReplicatedStorage").Shared.Visibilidade)
local Mundo, Luzes, Estado, Camera, Corpos, Voz = CLI("Mundo"), CLI("LuzesCliente"), CLI("Estado"), CLI("CameraControle"), CLI("Corpos"), CLI("Voz")
local PLANTA = Planta.montar()
local hotel = workspace.Hotel
Config.AR.RAIO.CHANCE = -1 -- sem relâmpago enquanto se contam as luzes (a parte dele: tests/test_luz_no_ar.lua)
JOGAR(13)
check(Estado.fase() == "JOGANDO", "em jogo: " .. tostring(Estado.fase()))
local colega = COLEGAS[1]

-- 1. ambientes: só o que pode ser visto continua desenhado ---------------------------------------------------------------------------------
local function estar(sala, dx, dz)
	local a = PLANTA.porId[sala]
	EU.Character:PivotTo(CFrame.new((a.x0 + a.x1) / 2 + (dx or 0), a.y + 3, (a.z0 + a.z1) / 2 + (dz or 0)))
	for _ = 1, 100 do QUADRO(1 / 30) end -- passa a espera e a fila
end
local function desenhadas()
	local n, total, fora, sumiu = 0, 0, {}, {}
	for _, s in ipairs(hotel.Salas:GetChildren()) do
		for _, p in ipairs(s:GetDescendants()) do
			if p:IsA("BasePart") and p.Transparency < 1 then
				total = total + 1
				local some = (p.LocalTransparencyModifier or 0) >= 1
				if not some then n = n + 1 end
				if Vis[s.Name] then
					if not some and not Mundo.ve(s.Name) then fora[s.Name] = true end
					if some and Mundo.ve(s.Name) then sumiu[s.Name] = true end
				end
			end
		end
	end
	return n, total, fora, sumiu
end
local fora, sumiu
local function lista(t) local r = {} for k in pairs(t) do table.insert(r, k) end table.sort(r) return table.concat(r, ",") end
for _, x in ipairs({ { "saguao", 0, 12 }, { "corredor_a", 0, 0 }, { "q104", 0, 0 }, { "tecnico_a", 0, 0 }, { "estacionamento", 0, 0 }, { "seguranca", 0, 4 } }) do
	estar(x[1], x[2], x[3])
	check(Mundo.sala == x[1], x[1] .. ": o cliente sabe onde está (" .. tostring(Mundo.sala) .. ")")
	local n, total, fora, sumiu = desenhadas()
	print(string.format("%s\t%d de %d peças desenhadas", x[1], n, total))
	check(next(fora) == nil, x[1] .. ": escondeu o que não se vê (" .. lista(fora) .. ")")
	check(next(sumiu) == nil, x[1] .. ": nada à vista sumiu (" .. lista(sumiu) .. ")")
	check(n < total * 0.45, x[1] .. ": com as portas fechadas, menos de metade do hotel desenhada")
end
-- suítes: o banheiro só tem batente. De dentro do quarto e do hall, com a porta do corredor fechada, os três ambientes estão desenhados (v47 do dono:
-- o banheiro sumia e pelo batente se via o céu)
for _, q in ipairs({ "q101", "q103", "q104", "q106", "q107", "q108" }) do
	for _, onde in ipairs({ q, q .. "h", q .. "b" }) do
		estar(onde)
		check(Mundo.sala == onde, onde .. ": o cliente sabe onde está (" .. tostring(Mundo.sala) .. ")")
		check(Mundo.ve(q) and Mundo.ve(q .. "h") and Mundo.ve(q .. "b"), onde .. ": quarto, hall e banheiro aparecem com a porta fechada")
		local _, _, _, sumiu = desenhadas()
		check(next(sumiu) == nil, onde .. ": nada à vista sumiu (" .. lista(sumiu) .. ")")
	end
end
-- porta que deixa ver mesmo fechada (visor, folha arrombada): o outro lado continua desenhado
for _, v in ipairs(PLANTA.vaos) do
	if v.porta and Planta.vazado(v) and not v.semFolha then
		local a, b = Planta.salasDoVao(v)
		a, b = a and a.id or a, b and b.id or b
		if a and b and Vis[a] and Vis[a][b] then
			estar(a)
			check(Mundo.sala == a and Mundo.ve(b), "por " .. v.id .. " fechada se vê " .. b .. " de " .. a)
		end
	end
end
-- porta: abre e o quarto atrás aparece no mesmo quadro; fecha e some depois
estar("corredor_a", -10)
check(not Mundo.ve("q101") and not Mundo.ve("q101h"), "porta fechada tapa o quarto")
ctx.Portas.porId.q101.modelo:SetAttribute("Folha", 1)
FIRE(ctx.Portas.porId.q101.modelo.AttributeChanged, "Folha")
QUADRO(1 / 30)
check(Mundo.ve("q101h") and Mundo.ve("q101"), "porta abrindo: o quarto já está lá")
_, _, _, sumiu = desenhadas()
check(next(sumiu) == nil, "e tudo o que aparece foi desenhado (" .. lista(sumiu) .. ")")
ctx.Portas.porId.q101.modelo:SetAttribute("Folha", 0)
FIRE(ctx.Portas.porId.q101.modelo.AttributeChanged, "Folha")
for _ = 1, 90 do QUADRO(1 / 30) end
_, _, fora = desenhadas()
check(not Mundo.ve("q101") and not fora.q101, "fechou: some de novo")
-- duas portas em linha: só com as duas abertas se vê o quarto da frente
local function folha(id, n)
	local m = ctx.Portas.porId[id].modelo
	m:SetAttribute("Folha", n)
	FIRE(m.AttributeChanged, "Folha")
	for _ = 1, 90 do QUADRO(1 / 30) end
end
estar("q103h")
for _, e in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 }, { 0, 0 } }) do
	folha("q103", e[1])
	folha("q106", e[2])
	check(Mundo.sala == "q103h" and Mundo.ve("corredor_a") == (e[1] == 1) and Mundo.ve("q106h") == (e[1] == 1 and e[2] == 1),
		string.format("do hall do 103, com 103 %d e 106 %d: corredor %s, 106 %s", e[1], e[2], tostring(Mundo.ve("corredor_a")), tostring(Mundo.ve("q106h"))))
	local _, _, fora, sumiu = desenhadas()
	check(next(fora) == nil and next(sumiu) == nil, "e o desenhado confere (" .. lista(fora) .. " / " .. lista(sumiu) .. ")")
end
estar("q104")
local antes = desenhadas()
EU.Character:PivotTo(CFrame.new(0, 3, 40))
QUADRO(1 / 30)
for _ = 1, 6 do QUADRO(1 / 30) end -- uma volta da escolha (8 por segundo)
_, _, _, sumiu = desenhadas()
check(next(sumiu) == nil, "voltar a um lugar mostra tudo na hora, sem esperar a fila (" .. lista(sumiu) .. ")")

-- 2. luzes: nunca mais do que a qualidade permite, nunca através da parede, nunca sem energia -----------------------------------------------
local function contarLuzes()
	local n, sombras, ruins = 0, 0, {}
	for _, e in ipairs(Luzes._lista) do
		if e.luz and e.luz.Enabled then
			n = n + 1
			if e.luz.Shadows then sombras = sombras + 1 end
			if not Mundo.ve(e.sala) then table.insert(ruins, e.peca .. "@" .. e.sala) end
			if not e.acesa then table.insert(ruins, e.peca .. " sem energia") end
		end
		for i, a in ipairs(e.aneis or {}) do -- os anéis seguem a lâmpada: acendem, apagam e enfraquecem junto, sem sombra própria
			if not a.luz or a.luz.Enabled ~= e.luz.Enabled or a.luz.Shadows then table.insert(ruins, e.peca .. " anel " .. i) end
			if a.luz and a.luz.Enabled and math.abs(a.luz.Brightness / a.brilho - e.luz.Brightness / e.d.brilho) > 1e-3 then table.insert(ruins, e.peca .. " anel com outra força") end
		end
	end
	return n, sombras, ruins
end
local pior = 0
for _, energia in ipairs({ false, true }) do
	if energia then for _, c in ipairs(ctx.Luzes.CIRCUITOS) do ctx.Luzes.ligar(c, true) end end
	for _, q in ipairs({ "baixa", "media", "alta", "ultra" }) do
		Estado.config.qualidade = q
		Estado.avisar("config")
		for _, s in ipairs({ "saguao", "corredor_a", "estacionamento", "geradores" }) do
			estar(s, 0, s == "saguao" and 10 or 0)
			local n, sombras, ruins = contarLuzes()
			local Q = Config.QUALIDADE[q]
			pior = math.max(pior, n)
			check(n <= Q.luzes and sombras <= Q.sombras, string.format("%s, %s, energia %s: %d luzes (até %d), %d sombras (até %d)", s, q, tostring(energia), n, Q.luzes, sombras, Q.sombras))
			check(#ruins == 0, s .. ", " .. q .. ": " .. tostring(ruins[1]))
			if energia then check(n > 0, s .. ", " .. q .. ": com energia há luz") end
		end
	end
end
print("mais luzes acesas ao mesmo tempo", pior)
Estado.config.qualidade = "media"
Estado.avisar("config")
do -- barra "Brilho": no meio é a luz desenhada; nas pontas clareia e escurece; volta sem somar
	local L = game:GetService("Lighting")
	local base = Config.AMBIENTE.Exposicao
	for _, t in ipairs({ { 0.5, 0 }, { 1, 0.5 }, { 0, -0.5 }, { 1, 0.5 }, { 0.5, 0 } }) do
		Estado.config.brilho = t[1]
		Estado.avisar("config")
		check(math.abs(L.ExposureCompensation - base - t[2] * Config.BRILHO) < 1e-6, "brilho " .. t[1] .. ": exposição " .. tostring(L.ExposureCompensation))
	end
end

-- 3. corpo do colega: agacha, volta, e as poses não se somam quando o Animator pula um quadro -----------------------------------------------
estar("saguao", 0, 12)
local ch = colega.Character
ch:PivotTo(EU.Character:GetPivot() * CFrame.new(3, 0, -6))
local root = ch.UpperTorso.Root
local parado = CFrame.new(0, 0.05, 0)
local function quadros(n, animador)
	for _ = 1, n do
		if animador then for _, j in ipairs(ch.UpperTorso:GetChildren()) do if j:IsA("Motor6D") then j.Transform = parado end end end
		QUADRO(1 / 30)
	end
end
quadros(5, true)
check(near(root.Transform.Position.Y, 0.05), "em pé: só a animação do Roblox")
colega:SetAttribute("Agachado", true)
quadros(40, true)
local y = root.Transform.Position.Y
check(y < -0.4, "agachado desce o quadril (" .. string.format("%.2f", y) .. ")")
quadros(40, false) -- o Animator longe não escreve: a pose tem de ficar onde está
check(near(root.Transform.Position.Y, y, 0.02), "a pose não se soma quando a animação pula quadros (" .. string.format("%.2f", root.Transform.Position.Y) .. ")")
colega:SetAttribute("Agachado", false)
quadros(60, true)
check(near(root.Transform.Position.Y, 0.05, 0.02), "levantou: volta à animação")
check(Corpos._corpos[colega] ~= nil, "corpo do colega conhecido")
colega:SetAttribute("Lanterna", true)
colega:SetAttribute("Bateria", 80)
quadros(3, true)
check(CAM:FindFirstChild("LanternaLocal") ~= nil, "a lanterna aparece na mão do colega")
colega:SetAttribute("Lanterna", false)
quadros(3, true)
check(CAM:FindFirstChild("LanternaLocal") == nil, "e some quando apaga")

-- 4. câmera: andar, tremer e parar não deixam desvio no olhar -------------------------------------------------------------------------------
estar("saguao", 0, 12)
Estado.config.balanco = 1
CAM.CFrame = CFrame.lookAt(CAM.CFrame.Position, CAM.CFrame.Position + Vector3.new(0.3, 0, -1))
for _ = 1, 30 do QUADRO(1 / 60) end
local reto = CAM.CFrame.LookVector
local raiz = EU.Character.HumanoidRootPart
local maior = 0
for i = 1, 900 do
	raiz.AssemblyLinearVelocity = Vector3.new(0, 0, -14)
	if i % 120 == 0 then Camera.tremer(0.03, 0.4) end
	QUADRO(1 / 60)
	maior = math.max(maior, math.acos(math.min(1, CAM.CFrame.LookVector:Dot(reto))))
end
raiz.AssemblyLinearVelocity = Vector3.new()
for _ = 1, 240 do QUADRO(1 / 60) end
local desvio = math.deg(math.acos(math.min(1, CAM.CFrame.LookVector:Dot(reto))))
check(maior > 1e-4, "o balanço existe")
check(desvio < 0.4, string.format("quinze segundos andando e tremendo: o olhar volta (%.3f graus)", desvio))
check(math.abs(CAM.CFrame.RightVector.Y) < 0.01, "horizonte reto")

-- 5. microfone: o botão mostra o que o aparelho capta; ELE só ouve com a opção ligada (ou com o megafone), e só sai um número ------------------
local pedidos = {}
local pedir = Estado.pedir
Estado.pedir = function(nome, v) table.insert(pedidos, { nome, v }) return pedir(nome, v) end
local function vozes() local t = {} for _, x in ipairs(pedidos) do if x[1] == "voz" then table.insert(t, x[2]) end end return t end
check(Voz.quantizar(0) == 0 and Voz.quantizar(nil) == 0 and Voz.quantizar(0 / 0) == 0, "silêncio e valor inválido valem 0")
check(Voz.quantizar(Config.VOZ.NIVEIS[1]) == 1 and Voz.quantizar(1) == 3 and Voz.quantizar(1e9) == 3, "o nível nunca passa de 3")
JOGAR(1)
check(#vozes() == 0 and Voz.como == "espera" and EU:FindFirstChildWhichIsA("AudioDeviceInput") == nil, "sem microfone nada é enviado, e o motivo é conhecido (" .. Voz.como .. ")")
Estado.config.voz = true
JOGAR(1)
check(Estado.vozNegada == true and #vozes() == 0 and Voz.nivel == 0, "sem voz habilitada no Roblox o jogo segue igual, mesmo com a opção ligada")
Estado.config.voz = false
local mic = Instance.new("AudioDeviceInput")
P(mic).Active, P(mic).Muted = true, false
mic.Parent = EU
JOGAR(1)
local ouvido = mic:FindFirstChild("OuvidoDele")
check(ouvido ~= nil and ouvido:FindFirstChildOfClass("Wire") ~= nil and Voz.como == "ligado" and Estado.vozNegada == false, "o microfone chegou: o medidor é ligado")
if ouvido then
	P(ouvido).RmsLevel = 0.15
	JOGAR(1)
	check(Voz.nivel == 2 and #vozes() == 0, "o botão acende com a voz, e ELE não ouve nada: a opção está desligada")
	Estado.config.voz = true
	JOGAR(2)
	local v = vozes()
	check(#v >= 5 and #v <= 7 and v[1] == 2 and v[#v] == 2, "opção ligada: o número é confirmado enquanto a pessoa fala (" .. #v .. " vezes em 2 s)")
	check(ctx.Jogadores.dados[EU].voz == 2 and ctx.agora() <= ctx.Jogadores.dados[EU].vozAte, "e o servidor não esquece no meio da frase")
	P(mic).Muted = true
	JOGAR(1)
	v = vozes()
	local n = #v
	check(v[n] == 0 and Voz.como == "mudo" and Voz.nivel == 0, "mudo = silêncio aqui")
	JOGAR(2)
	check(#vozes() == n, "em silêncio nada mais é enviado")
	P(mic).Muted, P(mic).Active = false, false
	JOGAR(0.5)
	check(Voz.como == "fechado" and #vozes() == n, "desligado no botão do Roblox: nem escuta")
	P(mic).Active = true
	JOGAR(1)
	check(#vozes() > n, "ligou de novo: volta a ouvir")
	Estado.config.voz = false
	JOGAR(1)
	v = vozes()
	check(v[#v] == 0, "desligou a opção: o nível volta a 0")
	for _, x in ipairs(v) do check(x == 0 or x == 1 or x == 2 or x == 3, "só números de 0 a 3") end
	mic.Parent = nil
	JOGAR(1)
	check(Voz.como ~= "ligado" and Estado.vozNegada == true and Voz.nivel == 0, "o microfone sumiu: nada quebra")
end
Estado.pedir = pedir

-- 6. tela de carregamento: aparece, troca o texto pelo logo e sai ---------------------------------------------------------------------------
local RF = game:GetService("ReplicatedFirst")
local tirou, novo = 0, Instance.new
Instance.new = function(c, pai) -- a imagem ainda vai chegar da rede
	local o = novo(c, pai)
	if c == "ImageLabel" then P(o).IsLoaded = false end
	return o
end
rawset(RF, "RemoveDefaultLoadingScreen", function() tirou = tirou + 1 end)
local function carregar(pronto)
	EU:SetAttribute("ClientePronto", pronto)
	local s = Instance.new("LocalScript")
	s.Parent = RF
	coroutine.wrap(function() task.spawn(function() RUNSCRIPT("tests/_lua/ReplicatedFirst/Carregando.lua", s) end) end)()
	return PG:FindFirstChild("Carregando")
end
local g = carregar(nil)
check(g ~= nil and tirou == 1, "a tela do Roblox sai e entra a nossa")
local logo = g and g.Fundo:FindFirstChild("Logo")
check(logo ~= nil and logo.Image:find("89801222351228", 1, true) ~= nil, "logo pedido")
check(g.Fundo.Nome.Text == "FACELESS" and (g.Fundo.Nome.TextTransparency or 0) == 0, "enquanto o logo não chega, o texto")
P(logo).IsLoaded = true
PASSAR(0.5)
check(logo.ImageTransparency == 0 and g.Fundo.Nome.TextTransparency == 1, "logo carregado troca com o texto")
PASSAR(3)
check(g.Parent == PG, "sem o cliente pronto a tela fica")
EU:SetAttribute("ClientePronto", true)
PASSAR(2)
check(PG:FindFirstChild("Carregando") == nil, "cliente pronto: sai")
g = carregar(nil)
PASSAR(39)
check(PG:FindFirstChild("Carregando") ~= nil, "ainda esperando aos 39 s")
PASSAR(4, 0.1)
check(PG:FindFirstChild("Carregando") == nil, "nunca prende ninguém: sai aos 40 s mesmo sem resposta")
EU:SetAttribute("ClientePronto", true)

check(#DIAG.falhas == 0, "nenhuma falha nos passos do cliente: " .. tostring(DIAG.falhas[1]))
FIM()

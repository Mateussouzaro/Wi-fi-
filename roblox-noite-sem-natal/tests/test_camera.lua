-- NOITE-CAMERA ("a câmera fica desestabilizando"): o controle da câmera é idempotente (N quadros com o mesmo estado = o
-- mesmo deslocamento, sem deriva da câmera do Roblox), os efeitos são limitados, o lobby não tem primeira pessoa nem
-- efeitos, as configurações (Balanço da câmera, Reduzir sustos) são respeitadas e a vinheta só aparece com ele perto.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Cam = require(SHARED.Camera)
local C = Config.CAMERA

-- a câmera do Roblox em primeira pessoa (simplificada): posição da cabeça + o LookVector da câmera do quadro anterior
local CABECA = Vector3.new(10, 5, 20)
local function cameraRoblox(cam, giro)
	local olhar = cam.LookVector
	if giro then olhar = CFrame.Angles(0, giro, 0):VectorToWorldSpace(olhar) end
	return CFrame.new(CABECA, CABECA + olhar)
end
local function angulo(a, b) return math.acos(math.clamp(a:Dot(b), -1, 1)) end
local function rodar(quadros, estadoDe, limpar)
	local ctl = Cam.novoControle()
	local cam = CFrame.new(CABECA, CABECA + Vector3.new(0.3, -0.1, -1).Unit)
	local olhar0 = cam.LookVector
	local offs = {}
	for i = 1, quadros do
		if limpar then cam = Cam.limpar(ctl, cam, true) end
		local base = cameraRoblox(cam)
		cam = Cam.compor(ctl, base, Cam.efeitos(estadoDe(i), C))
		offs[i] = base:Inverse() * cam
	end
	return angulo(cameraRoblox(Cam.limpar(ctl, cam, true)).LookVector, olhar0), offs, cam
end
local andando = function(t) return { qual = "primeira", modo = "PARTIDA", t = t, agora = t, fase = 1.1, peso = 1, correndo = true, tens = 1, dist = 12,
	nivel = "normal", tremores = { { 0.5, t - 0.05, 0.5 } }, tranco = t - 0.1 } end

-- 1. idempotente: mesmo estado N quadros -> mesmo deslocamento, câmera do Roblox sem deriva
local deriva, offs = rodar(300, function() return andando(5) end, true)
check(deriva < 1e-6, "mesmo estado 300 quadros: a câmera do Roblox não deriva (" .. deriva .. " rad)")
local igual = true
for i = 2, #offs do
	local d = offs[i]
	if (d.Position - offs[1].Position).Magnitude > 1e-6 or angulo(d.LookVector, offs[1].LookVector) > 1e-6 then igual = false end
end
check(igual, "mesmo estado: o mesmo deslocamento em todos os quadros")
-- estado variando (respiração, tremor, tranco, passos) por 20 s a 60 qps: ainda sem deriva
local deriva2 = rodar(1200, function(i) local t = i / 60 local s = andando(t) s.fase = t * 7 s.tremores = { { 0.5, math.floor(t), 0.5 } } s.tranco = math.floor(t / 3) * 3 return s end, true)
check(deriva2 < 1e-6, "efeitos variando por 20 s: sem deriva (" .. deriva2 .. " rad)")
-- prova de que o teste pega o bug antigo: sem limpar, o tremor/respiração soma quadro a quadro
local derivaVelha = rodar(1200, function(i) local t = i / 60 local s = andando(t) s.tremores = { { 0.5, math.floor(t), 0.5 } } return s end, false)
check(derivaVelha > 0.05, "sem limpar (o código antigo) a câmera deriva (" .. string.format("%.3f", derivaVelha) .. " rad)")
-- o jogador girando: limpar devolve exatamente a câmera do Roblox (o giro dele não se perde nem dobra)
do
	local ctl = Cam.novoControle()
	local cam = CFrame.new(CABECA, CABECA + Vector3.new(0, 0, -1))
	for i = 1, 90 do
		cam = Cam.limpar(ctl, cam, true)
		cam = Cam.compor(ctl, cameraRoblox(cam, math.rad(1)), Cam.efeitos(andando(i / 60), C))
	end
	local v = cameraRoblox(Cam.limpar(ctl, cam, true)).LookVector
	check(math.abs(angulo(Vector3.new(v.X, 0, v.Z).Unit, Vector3.new(0, 0, -1)) - math.rad(90)) < 1e-3, "90 quadros girando 1°: exatamente 90° (o efeito não rouba nem soma giro)")
end
-- limpar não mexe em câmera escrita por outro script nem em câmera roteirizada
do
	local ctl = Cam.novoControle()
	local base = CFrame.new(CABECA)
	local w = Cam.compor(ctl, base, Cam.efeitos(andando(1), C))
	local outra = CFrame.new(0, 50, 0)
	check(Cam.limpar(ctl, outra, true) == outra, "outro script escreveu: limpar não mexe")
	Cam.compor(ctl, base, Cam.efeitos(andando(1), C))
	check(Cam.limpar(ctl, w, false) == w, "câmera roteirizada (Scriptable): limpar não mexe")
	Cam.compor(ctl, base, Cam.efeitos(andando(1), C))
	check((Cam.limpar(ctl, w, true).Position - base.Position).Magnitude < 1e-9, "nossa câmera: limpar devolve a do Roblox")
end

-- 2. limitados
local maxPos, maxRot, minFov = 0, 0, math.huge
for f = 0, 6.3, 0.15 do
	for _, nv in ipairs({ "normal", "baixo", "desligado" }) do
		for _, t in ipairs({ 0, 0.05, 0.2, 1.3, 7 }) do
			local s = andando(t) s.fase, s.nivel, s.dist = f, nv, 0
			s.tremores = { { 9, t, 1 }, { 9, t, 1 }, { 9, t - 0.01, 1 } }
			s.tranco = t
			local e = Cam.efeitos(s, C)
			maxPos = math.max(maxPos, e.pos.Magnitude)
			maxRot = math.max(maxRot, math.abs(e.pitch), math.abs(e.yaw), math.abs(e.roll))
			minFov = math.min(minFov, e.fov)
		end
	end
end
check(maxPos <= (C.BOB + C.BOB_LADO) * C.BOB_CORRER + 1e-9 and maxPos <= 0.15, "balanço limitado (" .. string.format("%.3f", maxPos) .. " studs)")
check(maxRot <= C.RESPIRAR * 3 + C.TREMOR_MAX + C.TRANCO + 1e-9 and maxRot < 0.12, "rotação limitada mesmo com tremores empilhados (" .. string.format("%.3f", maxRot) .. " rad)")
check(minFov >= C.FOV - C.FOV_APERTO - C.TRANCO_FOV - 1e-9, "FOV limitado (" .. minFov .. ")")
check(C.FOV_APERTO <= 6 and C.BOB >= 0.05 and C.BOB <= 0.08, "padrões suaves: aperto <= 6°, balanço 0,05-0,08")
local calmo = Cam.efeitos({ qual = "primeira", modo = "PARTIDA", t = 3, agora = 3, fase = 1, peso = 0, dist = math.huge }, C)
check(calmo.pos.Magnitude == 0 and calmo.fov == C.FOV and math.abs(calmo.pitch) <= C.RESPIRAR, "parado e calmo: sem balanço, FOV normal, respiração quase invisível")
local perto = Cam.efeitos({ qual = "primeira", modo = "PARTIDA", t = 3, agora = 3, dist = 0 }, C)
check(near(perto.fov, C.FOV - C.FOV_APERTO), "ele colado: aperta FOV_APERTO graus")
local depois = Cam.efeitos({ qual = "primeira", modo = "PARTIDA", t = 3, agora = 3, nivel = "normal", tremores = { { 0.5, 1, 0.5 } }, tranco = 1 }, C)
check(math.abs(depois.pitch) <= C.RESPIRAR * 2 and depois.fov == C.FOV, "tremor e tranco somem depois da duração")

-- 3. lobby: sem primeira pessoa e sem efeitos
check(Cam.modo("LOBBY").modo == "Classic" and Cam.modo("LOBBY").min >= 4, "lobby: Classic com zoom mínimo de terceira pessoa (não herda o 0,5)")
check(Cam.decidir({ tela = "lobby", modo = "LOBBY" }) == "livre", "lobby: câmera livre")
local lob = andando(2) lob.qual, lob.modo = "livre", "LOBBY"
local el = Cam.efeitos(lob, C)
check(el.pos.Magnitude == 0 and el.pitch == 0 and el.yaw == 0 and el.roll == 0 and el.fov == C.FOV, "lobby: nenhum efeito")
lob.qual = "primeira"
check(Cam.efeitos(lob, C).pos.Magnitude == 0, "modo LOBBY nunca tem efeito, mesmo com câmera errada")
for _, q in ipairs({ "menu", "esconderijo", "pegou", "cena", "espectador" }) do
	local s = andando(2) s.qual = q
	check(Cam.efeitos(s, C).pos.Magnitude == 0, "sem balanço em " .. q)
end
local f = {}
Cam.aplicar(f, "LOBBY")
check(f.CameraMode == "Classic" and f.CameraMinZoomDistance >= 4 and f.DevTouchCameraMode == "Classic", "aplicar no lobby: terceira pessoa, toque Classic (sem Follow)")

-- 4. configurações
local function amp(nv, red) local s = andando(2) s.nivel, s.reduzir, s.tremores, s.tranco, s.fase = nv, red, {}, nil, math.pi / 2 return Cam.efeitos(s, C) end
local n, b, d = amp("normal"), amp("baixo"), amp("desligado")
check(near(b.pos.Y, n.pos.Y * 0.5, 1e-9) and n.pos.Y < 0, "Baixo = metade do Normal")
check(d.pos.Magnitude == 0 and d.pitch == 0 and d.yaw == 0, "Desligado: câmera parada")
check(near(amp(nil).pos.Y, b.pos.Y, 1e-9) and C.PADRAO == "baixo", "padrão = Baixo")
check(near(amp("normal", true).pos.Y, b.pos.Y, 1e-9), "Reduzir sustos limita o balanço a Baixo")
local s = andando(2) s.nivel = "desligado"
local ed = Cam.efeitos(s, C)
check(ed.pitch == 0 and ed.roll == 0 and ed.fov == C.FOV - C.FOV_APERTO * (1 - 12 / C.FOV_DIST) + 0, "Desligado: sem tremor nem tranco")
local sr = andando(2) sr.reduzir = true
local er, en = Cam.efeitos(sr, C), Cam.efeitos(andando(2), C)
check(er.fov > en.fov and math.abs(er.roll) < math.abs(en.roll) + 1e-9, "Reduzir sustos: sem tranco, tremor e aperto menores")

-- 5. vinheta de perigo proporcional
check(Cam.vinheta(math.huge, "IDLE", C) == 0 and Cam.vinheta(60, "STALK", C) == 0 and Cam.vinheta(100, "CHASE", C) == 0, "vinheta invisível com ele longe (mesmo caçando)")
check(near(Cam.vinheta(C.VINHETA.PERTO, "IDLE", C), C.VINHETA.MAX), "colado: vinheta máxima")
local ant, mono = -1, true
for dd = 60, 0, -1 do local v = Cam.vinheta(dd, "STALK", C) if v < ant then mono = false end ant = v end
check(mono and Cam.vinheta(30, "STALK", C) < 0.25, "vinheta cresce só com a proximidade (30 studs ainda fraca)")
check(Cam.vinheta(30, "CHASE", C) > Cam.vinheta(30, "STALK", C) and Cam.vinheta(30, "CHASE", C) <= C.VINHETA.MAX, "caçada perto: um pouco mais, limitada")

-- 6. transição sem salto
do
	local ctl = Cam.novoControle()
	local de, base = CFrame.new(0, 10, 0), CFrame.new(5, 5, 5)
	local e0 = Cam.efeitos({ qual = "livre", modo = "LOBBY" }, C)
	check((Cam.compor(ctl, base, e0, de, 0).Position - de.Position).Magnitude < 1e-9, "troca: começa onde a câmera estava")
	local meio = Cam.compor(ctl, base, e0, de, 0.5).Position
	check(meio.Y < 10 and meio.Y > 5, "troca: no meio do caminho")
	check((Cam.compor(ctl, base, e0, de, 1).Position - base.Position).Magnitude < 1e-9, "troca: termina na câmera nova")
	check(near(Cam.suave(0), 0) and near(Cam.suave(1), 1) and Cam.suave(0.25) < 0.25, "suavização entra devagar")
end
FIM()

-- v3 (Story: ROUBE-V3-VOO): voo do jogador até a chave. bash tests/run_all.sh test_v3_voo
-- Confere: tabela de transições; duração 1,2–2 s pela distância; arco termina EXATO no destino (perto do ponto, do lado
-- da plataforma); corpo deitado no meio e em pé no fim; Arremesso.soltar começa o voo (espera -> voando -> livre);
-- controles travados (WalkSpeed/pulo/AutoRotate) e destravados; servidor dono da física com AlignPosition rígido;
-- personagem preso recolocado no arco; pouso exato + pega o carro sozinho (revelação ali); cancelamento seguro.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Voo = require(SHARED.Voo)
local VC = require(MODS.VooChave)
local Corr = require(MODS.Corredor)
local Arr = require(MODS.Arremesso)
local Lona = require(MODS.Lona)
local Car = require(MODS.Carregar)
local V, L, K = Config.VOO, Config.LOOP, Config.CARREGAR

local function dist(a, b) return (a - b).Magnitude end

-- ------------------------------------------------------------------ contas puras (Shared/Voo)
check(Voo.pode("livre", "espera") and Voo.pode("espera", "voando") and Voo.pode("espera", "livre") and Voo.pode("voando", "livre"), "transições válidas")
check(not Voo.pode("livre", "voando") and not Voo.pode("voando", "espera") and not Voo.pode("livre", "livre"), "transições inválidas recusadas")
check(near(Voo.duracao(0), V.DUR_MIN) and near(Voo.duracao(200), 1.6) and near(Voo.duracao(400), 2.0), "duração = 1,2 + 0,002 × dist (0 / 200 / 400 studs)")
check(Voo.duracao(5000) == V.DUR_MAX and Voo.duracao(100) < Voo.duracao(300), "mais longe = mais tempo, teto 2 s")
check(near(Voo.duracaoChave(170), 1) and Voo.duracaoChave(1) == L.VOO_MIN and Voo.duracaoChave(1e4) == L.VOO_MAX, "duração da chave = a do UI/Medidor")
local de, ate = Vector3.new(0, 3, -5), Vector3.new(10, 3, 200)
check(Voo.posicao(de, ate, 30, 0) == de and Voo.posicao(de, ate, 30, 1) == ate, "o arco começa na plataforma e termina EXATO no destino")
check(near(Voo.posicao(de, ate, 30, 0.5).Y, 33, 1e-9), "no meio o arco está h acima")
local frente = Vector3.new(10, 0, 205).Unit
local cMeio, cFim = Voo.cframe(de, ate, 30, 0.5), Voo.cframe(de, ate, 30, 1)
local inclina = cMeio.UpVector.X * frente.X + cMeio.UpVector.Z * frente.Z
check(near(inclina, math.sin(V.INCLINACAO), 1e-6), "no ar o corpo deita para a frente (braços para a frente)")
check(cFim.Position == ate and near(cFim.UpVector.Y, 1, 1e-9), "pousa em pé")
check(Voo.inclinacao(0) == 0 and Voo.inclinacao(1) == 0 and Voo.fase(0.05) == "decola" and Voo.fase(0.5) == "ar" and Voo.fase(0.95) == "pousa", "fases do voo")
local ponto = Vector3.new(0, 0, 100)
local pe = Voo.destino(ponto, Vector3.new(0, 3, -5))
check(near(dist(pe, ponto), V.POUSO_RECUO, 1e-9) and pe.Z < ponto.Z and pe.Y == 0, "pouso a POUSO_RECUO do ponto, do lado da plataforma")
check(V.POUSO_RECUO <= K.PEGAR_DISTANCIA and Voo.destino(ponto, ponto) == ponto, "pouso dentro do alcance de pegar")
check(Voo.progresso(10, 12, 11) == 0.5 and Voo.progresso(10, 12, 9) == nil and Voo.progresso(10, 0, 11) == nil, "progresso pelo relógio do servidor")

-- ------------------------------------------------------------------ servidor (mock, ctx falso)
MOCK_TIME = 1000
local corr = Corr.essencial(workspace, CFrame.new())
local marca = Instance.new("Part")
marca.CFrame = CFrame.new(0, 1, -7)
marca.Parent = workspace
local piso = Instance.new("Part")
piso.Name = "Piso"
local dados, log = {}, {}
local ctx = { rng = Random.new(3), agora = function() return MOCK_TIME end,
	mapa = { corredor = corr, telhados = {}, plataforma = { marca = marca } } }
function ctx.enviar(plr, nome, p) table.insert(log, { plr = plr, nome = nome, p = p }) end
function ctx.todos(nome, p) table.insert(log, { nome = nome, p = p }) end
function ctx.aviso(plr, chave) table.insert(log, { plr = plr, nome = "Aviso", p = { chave = chave } }) end
function ctx.sujo() end
local sondas = 0
ctx.raycast = function(o, d) -- só o raio para baixo do pouso acha o chão (Y = 0)
	if d.X == 0 and d.Z == 0 and d.Y < 0 then sondas = sondas + 1 return { Position = Vector3.new(o.X, 0, o.Z), Instance = piso } end
	return nil
end
ctx.anti = { AJUSTES = { FOLGA_DISTANCIA = 6 } }
ctx.dados = { get = function(plr) return dados[plr] end }
ctx.garagens = { de = function() return nil end, montarModelo = function(def, cf)
	local m = Instance.new("Model")
	local p = Instance.new("Part")
	p.CFrame = cf
	p.Parent = m
	m.PrimaryPart = p
	return m
end }
for _, par in ipairs({ { "carregar", Car }, { "lona", Lona }, { "arremesso", Arr }, { "voo", VC } }) do ctx[par[1]] = par[2] end
for _, m in ipairs({ Car, Lona, Arr, VC }) do m.iniciar(ctx) end

local function jogador(id)
	local plr = NOVO_JOGADOR(id, "J" .. id)
	local ch = Instance.new("Model")
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.CFrame = CFrame.new(0, 3, -5)
	hrp.Parent = ch
	ch.PrimaryPart = hrp
	local hum = Instance.new("Humanoid")
	hum.WalkSpeed, hum.JumpPower, hum.JumpHeight, hum.AutoRotate, hum.HipHeight, hum.Health = 16, 50, 7.2, true, 2, 100
	hum.Parent = ch
	ch.Parent = workspace
	plr.Character = ch
	dados[plr] = { arremessos = 0, stats = {}, colecao = {} }
	return plr, hrp, hum
end
local function passo(t)
	MOCK_TIME = t
	for _, m in ipairs({ Arr, Lona, VC, Car }) do m.passo(MOCK_TIME) end
end

local a, hrpA, humA = jogador(1)
local ok, m = Arr.iniciarMedidor(a, MOCK_TIME)
local t = MOCK_TIME + 0.25 * m.ciclo
local okS, r = Arr.soltar(a, t, t)
MOCK_TIME = t
check(okS and r.pontoId and r.voo == true, "chave aceita: o voo começa")
local pt = Arr.ponto(r.pontoId)
local v = VC.de(a)
local chave = (pt.mundo - (Vector3.new(0, 3, -5) + Vector3.new(0, 2, 0))).Magnitude
check(VC.estado(a) == "espera" and near(v.inicio, t + Voo.duracaoChave(chave), 1e-9), "espera a chave pousar (mesma duração do voo da chave)")
check(humA.WalkSpeed == 0 and humA.JumpPower == 0 and humA.JumpHeight == 0 and humA.AutoRotate == false, "controles travados no servidor")
check(a:GetAttribute("Voando") == true and near(a:GetAttribute("VooInicio"), v.inicio) and a:GetAttribute("VooFim") == 0, "atributos: Voando, VooInicio")
check(select(2, Arr.iniciarMedidor(a, MOCK_TIME + 1)) == "voando", "não arremessa de novo voando")
check(select(2, Car.pegar(a, r.pontoId, MOCK_TIME)) == "voando", "não pega com o prompt no meio do voo")
local okC, mc = VC.comecar(a, pt, MOCK_TIME)
check(not okC and mc == "voando", "um voo por vez")
passo(v.inicio - 0.05)
check(VC.estado(a) == "espera" and hrpA:FindFirstChild("VooPosicao") == nil, "ainda não decolou")

-- decolagem
passo(v.inicio)
check(VC.estado(a) == "voando", "decolou quando a chave pousou")
local ap, ao = hrpA:FindFirstChild("VooPosicao"), hrpA:FindFirstChild("VooGiro")
check(ap and ap.ClassName == "AlignPosition" and ap.RigidityEnabled == true and ap.Attachment0 == hrpA:FindFirstChild("VooAnexo"), "AlignPosition rígido na HRP")
check(ao and ao.ClassName == "AlignOrientation" and ao.RigidityEnabled == true, "AlignOrientation rígido na HRP")
check(humA.PlatformStand == true and humA.WalkSpeed == 0, "PlatformStand e controles travados no ar")
local esperado = Voo.destino(Vector3.new(pt.mundo.X, 0, pt.mundo.Z), Vector3.new(0, 3, -5)) + Vector3.new(0, 3, 0)
check(sondas >= 1 and dist(v.ate, esperado) < 1e-9, "destino = chão do ponto (raio) + altura da HRP (HipHeight 2 + 1)")
local horiz = Vector3.new(v.ate.X - pt.mundo.X, 0, v.ate.Z - pt.mundo.Z).Magnitude
check(near(horiz, V.POUSO_RECUO, 1e-6) and horiz <= K.PEGAR_DISTANCIA, "pousa ao lado do carro (≤ distância de pegar)")
check(near(v.dur, Voo.duracao(dist(v.ate, v.de)), 1e-9) and v.dur >= V.DUR_MIN and v.dur <= V.DUR_MAX, "duração do voo pela distância (" .. string.format("%.2f", v.dur) .. " s)")
check(near(a:GetAttribute("VooFim") - a:GetAttribute("VooInicio"), v.dur, 1e-9) and a:GetAttribute("VooAte") == v.ate, "atributos do voo para o cliente")

-- no ar: segue o arco; preso = recolocado
passo(v.t0 + v.dur / 2)
local meio = Voo.cframe(v.de, v.ate, v.h, 0.5)
check(dist(ap.Position, meio.Position) < 1e-6, "AlignPosition segue o arco")
check(ap.Position.Y > v.de.Y + V.ALTURA_MIN - 1e-6, "no alto no meio do voo")
hrpA.CFrame = CFrame.new(0, -30, 50) -- preso/caindo
passo(v.t0 + v.dur * 0.6)
check(dist(hrpA.Position, Voo.posicao(v.de, v.ate, v.h, 0.6)) < 1e-6, "desvio > DESVIO_MAX: recolocado no arco (sem cair nem travar)")

-- pouso exato + pega
passo(v.fim + 0.01)
check(VC.estado(a) == "livre" and VC.de(a) == nil, "pousou: livre")
check(dist(hrpA.Position, v.ate) < 1e-9, "pousa EXATO no destino")
check(hrpA:FindFirstChild("VooPosicao") == nil and hrpA:FindFirstChild("VooGiro") == nil and hrpA:FindFirstChild("VooAnexo") == nil, "restrições removidas")
check(humA.PlatformStand == false and humA.AutoRotate == true and humA.JumpPower == 50 and near(humA.JumpHeight, 7.2), "controles destravados")
check(a:GetAttribute("Voando") == false and near(a:GetAttribute("VooPousoEm"), MOCK_TIME), "atributos do pouso")
check(Car.carregando(a) ~= nil and Car.carregando(a).pontoId == pt.id, "pegou o carro sozinho ao pousar")
check(Lona.de(pt.id):GetAttribute("Revelando") == true, "a lona é revelada ali mesmo")
check(humA.WalkSpeed == K.WALKSPEED, "volta a pé carregando (WalkSpeed 14)")

-- ------------------------------------------------------------------ cancelamentos seguros
Car.devolver(a, "teste")
local b, hrpB, humB = jogador(2)
MOCK_TIME = MOCK_TIME + 5
ok, m = Arr.iniciarMedidor(b, MOCK_TIME)
t = MOCK_TIME + 0.3 * m.ciclo
Arr.soltar(b, t, t)
local vb = VC.de(b)
passo(vb.inicio)
check(VC.estado(b) == "voando", "b decolou")
b.Character.Parent = nil -- morreu/resetou no ar
passo(vb.inicio + 0.3)
check(VC.estado(b) == "livre" and humB.WalkSpeed == 16 and humB.PlatformStand == false and b:GetAttribute("Voando") == false, "personagem sumiu no ar: cancela e destrava")
check(Car.carregando(b) == nil and hrpB:FindFirstChild("VooPosicao") == nil, "cancelado não pega o carro")

local c, _, humC = jogador(3)
MOCK_TIME = MOCK_TIME + 5
ok, m = Arr.iniciarMedidor(c, MOCK_TIME)
t = MOCK_TIME + 0.2 * m.ciclo
Arr.soltar(c, t, t)
check(VC.estado(c) == "espera" and humC.WalkSpeed == 0, "c esperando a chave")
VC.sair(c)
check(VC.estado(c) == "livre" and humC.WalkSpeed == 16 and c:GetAttribute("Voando") == false, "saiu: destrava")

-- sem o serviço de voo (flag vooChave desligada) o loop da v2 continua: andar e pegar
ctx.voo = nil
local d, hrpD = jogador(4)
MOCK_TIME = MOCK_TIME + 5
ok, m = Arr.iniciarMedidor(d, MOCK_TIME)
t = MOCK_TIME + 0.2 * m.ciclo
local okD, rd = Arr.soltar(d, t, t)
check(okD and rd.voo == false and VC.de(d) == nil, "sem VooChave: não voa")
hrpD.CFrame = CFrame.new(Arr.ponto(rd.pontoId).mundo + Vector3.new(0, 3, 3))
check(Car.pegar(d, rd.pontoId, t), "e pega andando como antes")
FIM()

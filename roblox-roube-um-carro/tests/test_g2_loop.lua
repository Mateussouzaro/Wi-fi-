-- G2 (Story: ROUBE-V2-G2): o loop do servidor no mock, com um ctx falso (injeção de dependência).
-- bash tests/run_all.sh test_g2_loop
-- Confere: 50 lonas/donos e 3 snipers; medidor (longe da linha, tempo fora da janela, p = 50 -> faixa 5); reserva 20 s;
-- faixa cheia (recarga 2 s); pegar (longe, reservado, ok, já carregando); revelação 1,5 s; WalkSpeed 14 e volta;
-- entrega só na base e com tempo mínimo; reaparece em 45 s; dono (aggro, coleira, pega -> 2 s, carro volta ao MESMO
-- ponto, renasce na base); sniper (só carregador, cobertura salva, recarga 6 s, imune); saída devolve; uid único.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Corr = require(MODS.Corredor)
local Arr = require(MODS.Arremesso)
local Lona = require(MODS.Lona)
local Car = require(MODS.Carregar)
local Dono = require(MODS.DonoNPC)
local Sniper = require(MODS.Sniper)
local C, K, D, S, A = Config.CORREDOR, Config.CARREGAR, Config.DONO, Config.SNIPER, Config.ARREMESSO

MOCK_TIME = 1000
local corr = Corr.essencial(workspace, CFrame.new())
local marca = Instance.new("Part")
marca.CFrame = CFrame.new(0, 1, -7)
marca.Parent = workspace
local area = Instance.new("Part")
area.Size = Vector3.new(40, 20, 72)
area.CFrame = CFrame.new(0, 10, -150)
area.Parent = workspace
local base = { area = area }

-- ------------------------------------------------------------------ ctx falso
local log, dados, uids, teleportados, bloqueio = {}, {}, {}, {}, nil
local ctx = { rng = Random.new(7), agora = function() return MOCK_TIME end,
	mapa = { corredor = corr, telhados = { corr.telhados[1] }, plataforma = { marca = marca } } } -- v3: torre única
function ctx.enviar(plr, nome, p) table.insert(log, { plr = plr, nome = nome, p = p }) end
function ctx.todos(nome, p) table.insert(log, { nome = nome, p = p }) end
function ctx.aviso(plr, chave) table.insert(log, { plr = plr, nome = "Aviso", p = { chave = chave } }) end
function ctx.sujo() end
function ctx.teleportar(plr) teleportados[plr] = true end
ctx.raycast = function() return bloqueio end
ctx.anti = { AJUSTES = { FOLGA_DISTANCIA = 6 } }
ctx.dados = { get = function(plr) return dados[plr] end }
ctx.progresso = { xp = function() end, marcarCarro = function() end }
local nUid = 0
ctx.garagens = {
	de = function() return base end,
	adicionarCarro = function(plr, id)
		nUid = nUid + 1
		local uid = "uid" .. nUid
		check(not uids[uid], "uid novo")
		uids[uid] = id
		return uid, nUid
	end,
	montarModelo = function(def, cf)
		local m = Instance.new("Model")
		local p = Instance.new("Part")
		p.Name = "Corpo"
		p.CFrame = cf
		p.Parent = m
		m.PrimaryPart = p
		m:SetAttribute("CarroId", def.id)
		return m
	end,
}
for _, par in ipairs({ { "carregar", Car }, { "lona", Lona }, { "arremesso", Arr }, { "donos", Dono }, { "sniper", Sniper } }) do ctx[par[1]] = par[2] end
for _, m in ipairs({ Car, Lona, Arr, Dono, Sniper }) do m.iniciar(ctx) end
for _, p in ipairs(Arr.pontos()) do
	local d = Dono.de(p.id)
	d.hum.MoveTo = function(_, pos) d.moveTo = pos end
end

local function jogador(id)
	local plr = NOVO_JOGADOR(id, "J" .. id)
	local ch = Instance.new("Model")
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.CFrame = CFrame.new(0, 3, -5)
	hrp.Parent = ch
	ch.PrimaryPart = hrp
	local hum = Instance.new("Humanoid")
	hum.WalkSpeed, hum.Health = 16, 100
	hum.Parent = ch
	ch.Parent = workspace
	plr.Character = ch
	dados[plr] = { arremessos = 0, stats = {}, colecao = {} }
	return plr, hrp, hum
end
local function em(hrp, pos) hrp.CFrame = CFrame.new(pos) end
local function tique(dt)
	MOCK_TIME = MOCK_TIME + (dt or 0.11)
	for _, m in ipairs({ Arr, Lona, Car, Dono, Sniper }) do m.passo(MOCK_TIME) end
end
local function ultimo(nome) for i = #log, 1, -1 do if log[i].nome == nome then return log[i] end end end

-- ------------------------------------------------------------------ mundo
check(#Arr.pontos() == 50, "50 pontos")
check(#workspace.Lonas:GetChildren() == 50 and #workspace.Donos:GetChildren() == 50 and #workspace.Snipers:GetChildren() == 1, "50 lonas, 50 donos, 1 sniper (v3)")
local lona1 = Lona.de(1)
check(lona1:GetAttribute("Raridade") == Arr.ponto(1).raridade and lona1.PrimaryPart.Color == Config.RARIDADES[Arr.ponto(1).raridade].cor, "lona na cor da raridade")
check(lona1:GetAttribute("CarroId") == "", "o carro fica escondido até a revelação")
check(lona1.PrimaryPart:FindFirstChild("PegarPrompt").HoldDuration == K.PEGAR_SEGURAR, "prompt de segurar 0,5 s")
for _, p in ipairs(Arr.pontos()) do
	check(Config.CORREDOR.BIOMAS[p.faixa].pesos[p.raridade] ~= nil, "raridade do ponto " .. p.id .. " é da faixa")
end
check(Dono.de(1).estado == "parado" and Dono.de(1).hrp.Anchored, "dono parado e ancorado")

-- ------------------------------------------------------------------ medidor
local a, hrpA, humA = jogador(1)
em(hrpA, Vector3.new(0, 3, -60))
check(select(2, Arr.iniciarMedidor(a, MOCK_TIME)) == "longe_linha", "medidor só perto da linha")
em(hrpA, Vector3.new(0, 3, -5))
local ok, m = Arr.iniciarMedidor(a, MOCK_TIME)
check(ok and m.t0 == MOCK_TIME and m.ciclo == A.CICLO_TUTORIAL, "medidor começa (ciclo do tutorial)")
check(select(2, Arr.soltar(a, MOCK_TIME + 0.5, MOCK_TIME + 0.1)) == "tempo", "soltar fora da janela de tempo é recusado")
check(select(2, Arr.soltar(a, MOCK_TIME, MOCK_TIME)) == "sem_medidor", "soltar sem medidor é recusado")
ok, m = Arr.iniciarMedidor(a, MOCK_TIME)
local t = MOCK_TIME + 0.25 * m.ciclo
local ok2, r = Arr.soltar(a, t, t)
check(ok2 and r.faixa == 5 and near(r.p, 50, 1e-6), "p = 50 -> faixa 5 (" .. tostring(r and r.faixa) .. ")")
local pid = r.pontoId
local pt = Arr.ponto(pid)
check(pt.reservadoPor == 1 and near(pt.reservaAte, t + C.RESERVA) and pt.part:GetAttribute("ReservadoPor") == 1, "ponto reservado 20 s")
local ch = ultimo("Chave")
check(ch and ch.p.pontoId == pid and ch.p.jogadorId == 1 and ch.p.ate == pt.mundo, "evento Chave para todos")
check(dados[a].arremessos == 1, "conta arremessos (tutorial)")

-- ------------------------------------------------------------------ reserva e pegar
local b, hrpB = jogador(2)
em(hrpB, pt.mundo + Vector3.new(0, 3, 2))
check(select(2, Car.pegar(b, pid, MOCK_TIME)) == "reservado", "outro jogador não pega o reservado")
em(hrpA, pt.mundo + Vector3.new(0, 3, 20))
check(select(2, Car.pegar(a, pid, MOCK_TIME)) == "longe", "pegar a > 8 studs (+folga) é recusado")
em(hrpA, pt.mundo + Vector3.new(0, 3, 3))
MOCK_TIME = MOCK_TIME + 1
local okP, rp = Car.pegar(a, pid, MOCK_TIME)
local tPegou = MOCK_TIME
check(okP and rp.raridade == pt.raridade and near(rp.revelaEm, MOCK_TIME + Config.LONA.REVELACAO), "pegou; revelação 1,5 s")
check(a:GetAttribute("Carregando") == pt.carroId and a:GetAttribute("CarregandoPonto") == pid, "atributos de carga")
check(humA.WalkSpeed == K.WALKSPEED, "carregando anda a 14")
local carro = a.Character:FindFirstChild("CarroCarregado")
check(carro and carro.PrimaryPart.Massless and not carro.PrimaryPart.CanCollide and carro.PrimaryPart:FindFirstChild("SoldaCarga"), "carro erguido, soldado, sem massa e sem colisão")
check(Lona.de(pid):GetAttribute("Revelando") and Lona.de(pid):GetAttribute("CarroId") == pt.carroId, "lona revela o carro")
check(Dono.de(pid).estado == "susto" and Dono.de(pid).model:GetAttribute("AlvoId") == 1, "dono se assusta")
check(select(2, Car.pegar(a, 1, MOCK_TIME)) == "ja_carregando", "um carro por vez")
check(select(2, Arr.iniciarMedidor(a, MOCK_TIME)) == "carregando", "não arremessa carregando")
-- dono: aggro -> volta (o ladrão já está longe quando o susto acaba)
em(hrpA, pt.mundo + Vector3.new(0, 3, -(D.AGGRO + 5)))
tique(Config.LONA.REVELACAO)
check(Lona.de(pid) == nil, "a lona some depois da revelação")
check(Dono.de(pid).estado == "volta", "fim do susto com o ladrão longe (> aggro): o dono volta")
Dono.de(pid).hrp.CFrame = Dono.de(pid).origem
tique()
check(Dono.de(pid).estado == "parado" and Dono.de(pid).hrp.Anchored, "voltou e parou")
em(hrpA, Vector3.new(0, 3, -150))
MOCK_TIME = tPegou + 1
tique()
check(Car.carregando(a) ~= nil, "chegada rápida demais não entrega")
check(Car.carregando(a) ~= nil and select(2, Car.entregar(a, MOCK_TIME)) == "rapido_demais", "tempo mínimo anti-teleporte")
em(hrpA, Vector3.new(0, 3, -40))
MOCK_TIME = tPegou + 60
check(select(2, Car.entregar(a, MOCK_TIME)) == "fora_da_base", "entrega só dentro da base")
em(hrpA, Vector3.new(0, 3, -150))
tique()
local ent = ultimo("Entrega")
check(Car.carregando(a) == nil and ent and ent.p.carroId == pt.carroId and ent.p.xp == K.XP_ENTREGA_POR_R * pt.raridade, "entregou na base")
check(humA.WalkSpeed == K.VELOCIDADE_NORMAL and a:GetAttribute("Carregando") == "", "velocidade volta ao normal")
check(dados[a].stats.entregas == 1 and dados[a].colecao[pt.carroId], "stats e coleção")
check(not pt.livre and near(pt.reapareceEm, MOCK_TIME + C.REAPARECE), "ponto vazio, reaparece em 45 s")
em(hrpA, pt.mundo + Vector3.new(0, 3, 2))
check(select(2, Car.pegar(a, pid, MOCK_TIME)) == "ja_levado", "carro levado não se pega de novo (sem dupe)")
tique(C.REAPARECE)
check(pt.livre and Lona.de(pid) ~= nil, "reapareceu coberto 45 s depois")

-- ------------------------------------------------------------------ faixa cheia
for _, p in ipairs(Arr.pontos()) do if p.faixa == 1 then p.livre = false end end
em(hrpA, Vector3.new(0, 3, -5))
MOCK_TIME = MOCK_TIME + 5
Arr.iniciarMedidor(a, MOCK_TIME)
check(select(2, Arr.soltar(a, MOCK_TIME, MOCK_TIME)) == "faixa_cheia", "faixa cheia: a chave volta")
check(select(2, Arr.iniciarMedidor(a, MOCK_TIME + 1)) == "recarga", "recarga de 2 s")
check(Arr.iniciarMedidor(a, MOCK_TIME + C.RECARGA_FAIXA_CHEIA + 0.01), "depois da recarga pode")
for _, p in ipairs(Arr.pontos()) do if p.faixa == 1 then p.livre = true end end
Arr.soltar(a, MOCK_TIME + C.RECARGA_FAIXA_CHEIA + 0.02, MOCK_TIME + C.RECARGA_FAIXA_CHEIA + 0.02)
MOCK_TIME = MOCK_TIME + 3

-- reserva vence em 20 s
local reservado = Arr.ponto(log[#log].p.pontoId or 1)
tique(C.RESERVA + 0.1)
check(reservado.reservadoPor == nil, "reserva vence depois de 20 s")

-- ------------------------------------------------------------------ dono pega: 2 s, carro volta ao mesmo ponto, renasce
local q = Arr.ponto(30)
local carroQ = q.carroId
em(hrpA, q.mundo + Vector3.new(0, 3, 3))
check(Car.pegar(a, 30, MOCK_TIME), "pega o ponto 30")
local dq = Dono.de(30)
em(hrpA, q.mundo + Vector3.new(0, 3, -10))
tique(D.SUSTO)
check(dq.estado == "persegue" and dq.hum.WalkSpeed == 16 + 2 * q.faixa and not dq.hrp.Anchored, "persegue a 16 + 2·tier")
check(dq.moveTo == hrpA.Position, "MoveTo no ladrão")
check(Dono.perseguindo() == 1, "1 perseguindo")
em(hrpA, dq.hrp.Position + Vector3.new(0, 0, D.PEGA - 0.5))
tique()
local pego = ultimo("Pego")
check(Car.carregando(a) == nil and q.livre and q.carroId == carroQ and Lona.de(30) ~= nil, "pego: o MESMO carro volta coberto ao ponto")
check(pego and pego.p.por == "dono" and near(pego.p.ate, MOCK_TIME + D.ATORDOA), "atordoado 2 s")
check(humA.WalkSpeed == 0 and Car.atordoado(a, MOCK_TIME), "parado enquanto atordoado")
check(dq.estado == "volta", "o dono volta")
check(select(2, Car.pegar(a, 30, MOCK_TIME)) == "atordoado", "atordoado não pega")
tique(D.ATORDOA)
check(teleportados[a] and humA.WalkSpeed == K.VELOCIDADE_NORMAL, "renasce na base e anda de novo")
check(dados[a].stats.pegoPeloDono == 1, "stat pego pelo dono")

-- coleira
dq.hrp.CFrame = dq.origem
tique()
em(hrpA, q.mundo + Vector3.new(0, 3, 3))
check(Car.pegar(a, 30, MOCK_TIME), "pega de novo")
em(hrpA, q.mundo + Vector3.new(0, 3, -10))
tique(D.SUSTO)
check(dq.estado == "persegue", "persegue de novo")
dq.hrp.CFrame = dq.origem * CFrame.new(0, 0, D.COLEIRA + 2)
em(hrpA, dq.hrp.Position + Vector3.new(0, 0, 10))
tique()
check(dq.estado == "volta" and Car.carregando(a) ~= nil, "passou da coleira: desiste e o ladrão escapa")

-- ------------------------------------------------------------------ sniper (v3: torre única, qualquer faixa no alcance)
local s1 = Sniper.de(1)
em(hrpA, Vector3.new(0, 3, -40)) -- fora do corredor (entre a base e a linha) até a recarga passar
tique(S.RECARGA + 0.1)
check(Sniper.alvo(1) == nil, "fora do corredor: sem mira")
local z6 = 220 -- faixa 6
em(hrpB, Vector3.new(0, 3, z6))
tique()
check(Sniper.alvo(1) == nil, "não mira em quem não carrega")
em(hrpA, Vector3.new(0, 3, z6))
tique()
check(Sniper.alvo(1) == a and s1.model:GetAttribute("MiraEm") == MOCK_TIME and s1.model:GetAttribute("AlvoId") == 1, "mira o carregador (laser)")
tique(S.LASER)
local tiro = ultimo("Pego")
check(tiro.p.por == "sniper" and near(tiro.p.empurrao.Magnitude, S.IMPULSO * Vector3.new(1 - Config.LOOP.SNIPER_CIMA, Config.LOOP.SNIPER_CIMA, 0).Magnitude, 1e-3), "tiro: atordoa e empurra (impulso 60)")
check(near(a:GetAttribute("AtordoadoAte"), MOCK_TIME + S.ATORDOA) and s1.model:GetAttribute("Acertou") == true, "atordoado 1,2 s")
check(near(s1.recargaAte, MOCK_TIME + S.RECARGA), "recarga 6 s")
check(Car.carregando(a) ~= nil, "o tiro não tira o carro (o dono é que pega)")
em(hrpA, Vector3.new(0, 3, 100)) -- faixa 3: a torre única cobre qualquer faixa no alcance
tique()
check(Sniper.alvo(1) == nil, "na recarga não mira")
tique(S.RECARGA)
check(Sniper.alvo(1) == a, "depois da recarga mira de novo, em outra faixa")
bloqueio = { Instance = area } -- cobertura entre o olho e o alvo
tique(S.LASER)
check(not Car.atordoado(a, MOCK_TIME) and s1.model:GetAttribute("MiraEm") == 0 and s1.model:GetAttribute("PerdidaEm") == MOCK_TIME, "cobertura salva: mira perdida (raycast na hora do tiro)")
bloqueio = nil
em(hrpA, Vector3.new(0, 3, -40)) -- sai do corredor: a mira cai
tique()
check(Sniper.alvo(1) == nil, "fora do corredor a mira cai")

-- ------------------------------------------------------------------ buffs da Barracas (G3): medidor, janela, atordoamento, velocidade
ctx.buffs = { multMedidor = function() return 1.25 end, janelaPerfeita = function() return 10 end, multAtordoamento = function() return 0.6 end }
MOCK_TIME = MOCK_TIME + 10
em(hrpB, Vector3.new(0, 3, -5))
local okB, mb = Arr.iniciarMedidor(b, MOCK_TIME)
check(okB and near(mb.ciclo, A.CICLO_TUTORIAL * 1.25), "cachorro-quente: ciclo × multMedidor")
local tb = MOCK_TIME + 0.5 * mb.ciclo * (88 / 100) -- p = 88: perfeita só com a janela do lanche (≥ 84)
local okR, rb = Arr.soltar(b, tb, tb)
check(okR and rb.perfeita and near(rb.p, 88, 1e-6), "janela perfeita maior com o lanche")
check(near(Car.atordoar(b, 2, nil, MOCK_TIME) - MOCK_TIME, 1.2), "sorvete: atordoamento × multAtordoamento")
ctx.buffs = nil
tique(2)
a:SetAttribute("BonusVelocidade", 0.3)
tique()
check(near(humA.WalkSpeed, K.WALKSPEED * 1.3), "carregando com o bônus de velocidade (atributo BonusVelocidade)")
a:SetAttribute("BonusVelocidade", 1)
tique()
check(near(humA.WalkSpeed, K.WALKSPEED * (1 + K.BONUS_TETO)), "bônus com teto de +45%")
a:SetAttribute("BonusVelocidade", nil)
check(type(Car.vender) == "function", "Carregar.vender existe para a barraca Vender")

-- ------------------------------------------------------------------ saída
local pidA = Car.carregando(a).pontoId
SAIR(a)
Car.sair(a) Arr.sair(a) Dono.sair(a) Sniper.sair(a)
check(Car.carregando(a) == nil and Arr.ponto(pidA).livre, "saiu: o carro volta ao ponto")
FIM()

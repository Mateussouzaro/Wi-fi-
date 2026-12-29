-- Arremesso (v2, plan-v2 §2; design/brief-v2.md §1-§2; Story: ROUBE-V2-G2): medidor autoritativo da chave (padrão
-- Chute: iniciar -> t0; soltar(tCliente) aceito se |t − agora| ≤ Config.ARREMESSO.TOLERANCIA_TEMPO), pouso, encaixe,
-- reserva e reaparecimento dos 50 pontos do corredor. As contas são de Shared/Arremesso e Shared/Faixas (puras).
-- Estado do ponto: livre (carro coberto) -> pego (nas costas de alguém) -> levado (entregue/vendido; reaparece em
-- Config.CORREDOR.REAPARECE s) | devolvido (o mesmo carro volta coberto). Atributos: Remotes.ATRIBUTOS.Ponto.
-- Jogador "injetado" ({ UserId, Name, Character }) funciona como Player (smoke sem cliente).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Regras = require(RS.Shared.Arremesso)
local Faixas = require(RS.Shared.Faixas)
local Economia = require(RS.Shared.Economia)
local Voo = require(RS.Shared.Voo)

local A, C, LOOP = Config.ARREMESSO, Config.CORREDOR, Config.LOOP
local Arremesso = {}

local ctx = nil
local pontos = {} -- [id] = Ponto
local lista = {} -- Ponto em ordem de id
local medidor = {} -- [plr] = { t0, ciclo, janela }
local reservaDe = {} -- [plr] = pontoId da chave ativa
local recargaAte = {} -- [plr] = tempo do servidor
local corredor = nil

local function hrpDe(plr)
	local ch = plr and plr.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function publicar(p)
	local part = p.part
	if not part then return end
	part:SetAttribute("PontoId", p.id)
	part:SetAttribute("Faixa", p.faixa)
	part:SetAttribute("Raridade", p.raridade)
	part:SetAttribute("Livre", p.livre)
	part:SetAttribute("ReservadoPor", p.reservadoPor or 0)
	part:SetAttribute("ReservaAte", p.reservaAte or 0)
	part:SetAttribute("ReapareceEm", p.reapareceEm or 0)
end

local function eventoAtual()
	local ok, ev = pcall(function() return ctx.eventos and ctx.eventos.atual() end)
	return ok and ev or nil
end

--- Sorteia raridade (peso da faixa) e carro (Economia.sortearCarro) do ponto e cobre com a lona.
local function sortear(p)
	local ev = eventoAtual()
	p.raridade = Faixas.sortearRaridade(p.faixa, ctx.rng:NextNumber(), ev)
	p.carroId = Economia.sortearCarro(p.raridade, ev, ctx.rng:NextNumber()).id
	p.livre, p.reservadoPor, p.reservaAte, p.reapareceEm, p.pegoPor = true, nil, nil, nil, nil
	if ctx.lona then ctx.lona.cobrir(p, p.raridade) end
	publicar(p)
end

function Arremesso.iniciar(c)
	ctx = c
	pontos, lista, medidor, reservaDe, recargaAte = {}, {}, {}, {}, {}
	corredor = c.mapa and c.mapa.corredor
	if not corredor then return end
	for id, pt in pairs(corredor.pontos) do
		local cf = pt.cf or (corredor.cf or CFrame.new()) * CFrame.new(pt.pos)
		pontos[id] = { id = id, faixa = pt.faixa, pos = pt.pos, cf = cf, mundo = cf.Position, part = pt.part, livre = true }
	end
	for id = 1, #corredor.pontos do if pontos[id] then table.insert(lista, pontos[id]) end end
	for _, p in ipairs(lista) do sortear(p) end
end

--- Todos os pontos (ordem de id). Os serviços (DonoNPC, testes) leem; só este módulo muda.
function Arremesso.pontos() return lista end

--- Ponto pontoId (nil = não existe).
function Arremesso.ponto(pontoId: number)
	return pontos[pontoId]
end

--- O ponto está disponível para `uid` agora? (carro coberto e sem reserva de outro jogador)
function Arremesso.disponivel(p, uid: number?, agora: number): boolean
	if not p.livre then return false end
	return not (p.reservadoPor and p.reservadoPor ~= uid and (p.reservaAte or 0) > agora)
end

--- Encaixe (puro): ponto disponível mais próximo de `alvo` (local, plano XZ) a ≤ ENCAIXE_RAIO; senão o disponível mais
--- próximo da faixa; senão nil (faixa cheia). lista = { Ponto }.
function Arremesso.encaixar(l, alvo: Vector3, faixa: number, uid: number?, agora: number)
	local function d2(p) local dx, dz = p.pos.X - alvo.X, p.pos.Z - alvo.Z return dx * dx + dz * dz end
	local melhor, md = nil, C.ENCAIXE_RAIO * C.ENCAIXE_RAIO
	for _, p in ipairs(l) do
		if Arremesso.disponivel(p, uid, agora) and d2(p) <= md then melhor, md = p, d2(p) end
	end
	if melhor then return melhor end
	md = math.huge
	for _, p in ipairs(l) do
		if p.faixa == faixa and Arremesso.disponivel(p, uid, agora) and d2(p) < md then melhor, md = p, d2(p) end
	end
	return melhor
end

local function bonus(plr, fn, padrao)
	local b = ctx.buffs or ctx.barracas -- G3: ctx.buffs = Barracas (multMedidor, janelaPerfeita)
	if not (b and b[fn]) then return padrao end
	local ok, v = pcall(b[fn], plr, ctx.agora())
	return (ok and type(v) == "number") and v or padrao
end

local function soltarReserva(plr)
	local id = reservaDe[plr]
	reservaDe[plr] = nil
	local p = id and pontos[id]
	if p and p.reservadoPor == plr.UserId then
		p.reservadoPor, p.reservaAte = nil, nil
		publicar(p)
	end
end

--- Remoto Arremesso("iniciar"): começa o medidor. -> ok, motivo|{ t0, ciclo }
function Arremesso.iniciarMedidor(plr, agora: number)
	local d = ctx.dados and ctx.dados.get(plr)
	if not d or not corredor then return false, "invalido" end
	if ctx.carregar and ctx.carregar.carregando(plr) then return false, "carregando" end
	if ctx.carregar and ctx.carregar.atordoado(plr, agora) then return false, "atordoado" end
	if ctx.voo and ctx.voo.ocupado(plr) then return false, "voando" end -- v3: voando até a chave
	if (recargaAte[plr] or 0) > agora then return false, "recarga" end
	local hrp = hrpDe(plr)
	local marca = ctx.mapa.plataforma and ctx.mapa.plataforma.marca
	local centro = (marca and marca.Position) or corredor.linha.cf.Position
	if not hrp or (hrp.Position - centro).Magnitude > LOOP.LINHA_RAIO then return false, "longe_linha" end
	local ciclo = Regras.ciclo(d.arremessos or 0) * bonus(plr, "multMedidor", 1)
	local janela = (100 - A.PERFEITA_P) + bonus(plr, "janelaPerfeita", 0)
	medidor[plr] = { t0 = agora, ciclo = ciclo, janela = janela }
	if plr.SetAttribute then plr:SetAttribute("Arremessando", true) end
	return true, { t0 = agora, ciclo = ciclo }
end

--- Remoto Arremesso("soltar", tCliente): confere o tempo, calcula p, d e faixa, encaixa e reserva o ponto.
--- -> ok, motivo|{ p, d, faixa, perfeita, pontoId? }
function Arremesso.soltar(plr, tCliente: number, agora: number)
	local m = medidor[plr]
	medidor[plr] = nil
	if plr.SetAttribute then plr:SetAttribute("Arremessando", false) end
	if not m or agora - m.t0 > LOOP.MEDIDOR_MAX then return false, "sem_medidor" end
	if not Regras.tempoAceito(tCliente, agora) then return false, "tempo" end
	local hrp = hrpDe(plr)
	if not hrp then return false, "invalido" end
	local p = Regras.p(math.max(0, tCliente - m.t0), m.ciclo)
	local r = Regras.resolver(p, m.janela)
	local cf0 = corredor.cf or CFrame.new()
	local xLocal = math.clamp(cf0:PointToObjectSpace(hrp.Position).X, -C.LARGURA / 2 + 4, C.LARGURA / 2 - 4)
	local alvo = Vector3.new(xLocal, 0, C.Z0 + r.d)
	recargaAte[plr] = agora + LOOP.ARREMESSO_RECARGA
	soltarReserva(plr) -- uma chave ativa por jogador: arremessar de novo devolve a anterior
	local ponto = Arremesso.encaixar(lista, alvo, r.faixa, plr.UserId, agora)
	local d = ctx.dados.get(plr)
	if d then
		d.arremessos = (d.arremessos or 0) + 1
		if r.perfeita and d.stats then d.stats.perfeitos = (d.stats.perfeitos or 0) + 1 end
	end
	if ctx.progresso then pcall(ctx.progresso.xp, plr, A.XP) end
	local de = hrp.Position + Vector3.new(0, 2, 0)
	if not ponto then
		recargaAte[plr] = agora + C.RECARGA_FAIXA_CHEIA
		ctx.todos("Chave", { jogadorId = plr.UserId, de = de, ate = cf0 * alvo, faixa = r.faixa, perfeita = r.perfeita })
		return false, "faixa_cheia"
	end
	ponto.reservadoPor, ponto.reservaAte = plr.UserId, agora + C.RESERVA
	reservaDe[plr] = ponto.id
	publicar(ponto)
	ctx.todos("Chave", { jogadorId = plr.UserId, de = de, ate = ponto.mundo, faixa = ponto.faixa, perfeita = r.perfeita, pontoId = ponto.id })
	-- v3 (ROUBE-V3-VOO): o jogador voa até o ponto quando a chave pousa (mesma duração do voo da chave no cliente)
	local voa = ctx.voo ~= nil and ctx.voo.comecar(plr, ponto, agora, agora + Voo.duracaoChave((ponto.mundo - de).Magnitude)) == true
	return true, { p = p, d = r.d, faixa = ponto.faixa, perfeita = r.perfeita, pontoId = ponto.id, voo = voa }
end

--- O carro do ponto foi pego por plr (Carregar): sai do chão, a reserva acaba.
function Arremesso.pego(pontoId: number, plr, agora: number)
	local p = pontos[pontoId]
	if not p then return end
	p.livre, p.pegoPor, p.reservadoPor, p.reservaAte = false, plr and plr.UserId, nil, nil
	if plr and reservaDe[plr] == pontoId then reservaDe[plr] = nil end
	publicar(p)
end

--- O carro do ponto foi levado (entregue ou vendido): reaparece outro em Config.CORREDOR.REAPARECE s.
function Arremesso.levado(pontoId: number, agora: number)
	local p = pontos[pontoId]
	if not p then return end
	p.livre, p.pegoPor, p.reapareceEm = false, nil, agora + C.REAPARECE
	publicar(p)
end

--- O carro voltou ao ponto (pego pelo dono, saiu, morreu): o MESMO carro, coberto de novo.
function Arremesso.devolvido(pontoId: number, agora: number)
	local p = pontos[pontoId]
	if not p then return end
	p.livre, p.pegoPor, p.reapareceEm, p.reservadoPor, p.reservaAte = true, nil, nil, nil, nil
	if ctx.lona then ctx.lona.cobrir(p, p.raridade) end
	publicar(p)
end

--- Passo (Heartbeat): reservas vencidas, medidores esquecidos e reaparecimento.
function Arremesso.passo(agora: number)
	for _, p in ipairs(lista) do
		if p.reservadoPor and (p.reservaAte or 0) <= agora then
			p.reservadoPor, p.reservaAte = nil, nil
			publicar(p)
		end
		if not p.livre and p.reapareceEm and agora >= p.reapareceEm then sortear(p) end
	end
	for plr, r in pairs(reservaDe) do
		if not (pontos[r] and pontos[r].reservadoPor == plr.UserId) then reservaDe[plr] = nil end
	end
	for plr, m in pairs(medidor) do
		if agora - m.t0 > LOOP.MEDIDOR_MAX then medidor[plr] = nil end
	end
end

--- O jogador saiu: solta a reserva e o medidor.
function Arremesso.sair(plr)
	soltarReserva(plr)
	medidor[plr], recargaAte[plr] = nil, nil
end

return Arremesso

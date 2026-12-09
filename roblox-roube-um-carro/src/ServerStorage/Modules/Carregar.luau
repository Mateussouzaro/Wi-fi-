-- Carregar (v2, plan-v2 §2; design/brief-v2.md §1.4-§1.7 e §2; Story: ROUBE-V2-G2): pegar o carro do ponto (prompt
-- da lona, 0,5 s, ≤ PEGAR_DISTANCIA), erguer o carro em miniatura (Config.CARREGAR.ESCALA) sobre a cabeça (solda na
-- HumanoidRootPart, Massless, sem colisão), andar mais devagar (WALKSPEED), entregar ao entrar na área da PRÓPRIA base
-- (conferido no passo, com tempo mínimo anti-teleporte Economia.tempoMinEntrega) e devolver ao ponto (dono, morte,
-- saída). Helper atordoar: o único que mexe no WalkSpeed enquanto o jogador carrega ou está atordoado (livre: a
-- Barracas aplica os bônus). Atributos do jogador: Carregando (carroId|""), CarregandoPonto, AtordoadoAte.
-- A pose (braços para cima) e o laser são do cliente (UI/Poses, UI/Ameacas).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economia = require(RS.Shared.Economia)
local CarCatalog = require(RS.Shared.CarCatalog)

local K, LOOP = Config.CARREGAR, Config.LOOP
local Carregar = {}

local ctx = nil
local carga = {} -- [plr] = { pontoId, carroId, raridade, desde, origem: Vector3, model, ch, avisouCheia }
local atordoado = {} -- [plr] = { ate, renascer }
local ultimo = -math.huge

local function setA(plr, k, v) if plr and plr.SetAttribute then plr:SetAttribute(k, v) end end
local function hrpDe(plr)
	local ch = plr and plr.Character
	return ch and ch:FindFirstChild("HumanoidRootPart"), ch
end
local function humDe(plr)
	local ch = plr and plr.Character
	return ch and ch:FindFirstChildOfClass("Humanoid")
end

function Carregar.iniciar(c)
	ctx = c
	carga, atordoado, ultimo = {}, {}, -math.huge
end

--- Soma dos bônus de velocidade (Barracas: boost + lanche); 0 sem a barraca.
local function bonusVel(plr)
	local attr = plr and plr.GetAttribute and plr:GetAttribute("BonusVelocidade") -- publicado pela Barracas (G3)
	if type(attr) == "number" then return attr end
	local b = ctx and (ctx.buffs or ctx.barracas)
	if not (b and b.bonusVelocidade) then return 0 end
	local ok, v = pcall(b.bonusVelocidade, plr, ctx.agora())
	return (ok and type(v) == "number") and v or 0
end

--- WalkSpeed do jogador (normal/carregando × bônus, teto Config.CARREGAR.BONUS_TETO).
function Carregar.velocidade(plr): number
	local base = carga[plr] and K.WALKSPEED or K.VELOCIDADE_NORMAL
	return Economia.velocidade(base, bonusVel(plr))
end

--- O jogador está atordoado agora?
function Carregar.atordoado(plr, agora: number): boolean
	local a = atordoado[plr]
	return a ~= nil and a.ate > agora
end

local function aplicarVelocidade(plr, agora)
	local hum = humDe(plr)
	if not hum then return end
	local ws = Carregar.atordoado(plr, agora) and 0 or Carregar.velocidade(plr)
	if hum.WalkSpeed ~= ws then hum.WalkSpeed = ws end
end

--- O que o jogador carrega: { pontoId, carroId, raridade, desde } ou nil.
function Carregar.carregando(plr)
	return carga[plr]
end

--- Todos os carregadores agora: { [plr] = carga } (o Sniper escolhe o alvo daqui).
function Carregar.carregadores() return carga end

--- Monta a miniatura do carro sobre a cabeça (solda na HRP). Devolve o Model (ou nil sem personagem).
local function erguer(plr, def)
	local hrp, ch = hrpDe(plr)
	if not hrp then return nil end
	local alvo = hrp.CFrame * CFrame.new(0, LOOP.CARRO_ALTURA, 0)
	local montar = ctx.garagens and ctx.garagens.montarModelo
	local ok, m = pcall(function()
		if montar then return montar(def, alvo, { escala = K.ESCALA, ancorado = false }) end
		return require(script.Parent.CarBuilder).build(def, alvo, { escala = K.ESCALA, ancorado = false })
	end)
	if not ok or not m then return nil end
	m.Name = "CarroCarregado"
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.Massless = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
		end
	end
	if m.PrimaryPart then
		m:PivotTo(alvo)
		local w = Instance.new("WeldConstraint")
		w.Name = "SoldaCarga"
		w.Part0 = hrp
		w.Part1 = m.PrimaryPart
		w.Parent = m.PrimaryPart
	end
	m.Parent = ch
	return m
end

--- Pega o carro do ponto (≤ PEGAR_DISTANCIA studs, livre ou reservado ao próprio jogador).
--- -> ok, motivo|{ raridade, revelaEm, carroId, pontoId }
function Carregar.pegar(plr, pontoId: number, agora: number)
	local d = ctx.dados and ctx.dados.get(plr)
	if not d or not ctx.arremesso then return false, "invalido" end
	if carga[plr] then return false, "ja_carregando" end
	if ctx.voo and ctx.voo.ocupado(plr) then return false, "voando" end -- v3: pega sozinho ao pousar
	if Carregar.atordoado(plr, agora) then return false, "atordoado" end
	local p = ctx.arremesso.ponto(pontoId)
	if not p then return false, "invalido" end
	if not p.livre then return false, "ja_levado" end
	if not ctx.arremesso.disponivel(p, plr.UserId, agora) then return false, "reservado" end
	local hrp = hrpDe(plr)
	if not hrp then return false, "invalido" end
	local folga = ctx.anti and ctx.anti.AJUSTES and ctx.anti.AJUSTES.FOLGA_DISTANCIA or 0
	local dx, dz = hrp.Position.X - p.mundo.X, hrp.Position.Z - p.mundo.Z
	if math.sqrt(dx * dx + dz * dz) > K.PEGAR_DISTANCIA + folga then return false, "longe" end
	local def = CarCatalog.get(p.carroId)
	if not def then return false, "invalido" end
	ctx.arremesso.pego(pontoId, plr, agora)
	local _, ch = hrpDe(plr)
	carga[plr] = { pontoId = pontoId, carroId = def.id, raridade = def.raridade, desde = agora, origem = p.mundo, ch = ch }
	carga[plr].model = erguer(plr, def)
	setA(plr, "Carregando", def.id)
	setA(plr, "CarregandoPonto", pontoId)
	local revelaEm = (ctx.lona and ctx.lona.revelar(p, agora)) or (agora + Config.LONA.REVELACAO)
	if ctx.donos then ctx.donos.assustar(pontoId, plr, agora) end
	aplicarVelocidade(plr, agora)
	return true, { raridade = def.raridade, revelaEm = revelaEm, carroId = def.id, pontoId = pontoId }
end

local function soltarCarga(plr, agora)
	local c = carga[plr]
	carga[plr] = nil
	if c and c.model then c.model:Destroy() end
	setA(plr, "Carregando", "")
	setA(plr, "CarregandoPonto", 0)
	aplicarVelocidade(plr, agora)
	return c
end

--- O jogador está dentro da área da própria base?
function Carregar.naBase(plr): boolean
	local h = ctx.garagens and ctx.garagens.de(plr)
	local hrp = hrpDe(plr)
	if not (h and h.area and hrp) then return false end
	local rel = h.area.CFrame:PointToObjectSpace(hrp.Position)
	local s = h.area.Size
	return math.abs(rel.X) <= s.X / 2 and math.abs(rel.Y) <= s.Y / 2 + 4 and math.abs(rel.Z) <= s.Z / 2
end

--- Entrega na própria base (dentro da cerca, tempo ≥ Economia.tempoMinEntrega). -> ok, motivo|{ uid, vaga }
function Carregar.entregar(plr, agora: number)
	local c = carga[plr]
	if not c then return false, "invalido" end
	local h = ctx.garagens and ctx.garagens.de(plr)
	if not h or not Carregar.naBase(plr) then return false, "fora_da_base" end
	local dist = (h.area.Position - c.origem).Magnitude
	if agora - c.desde < Economia.tempoMinEntrega(dist) then return false, "rapido_demais" end
	local hrp = hrpDe(plr)
	local uid, vaga = ctx.garagens.adicionarCarro(plr, c.carroId, nil, hrp and hrp.Position, "entrega")
	if not uid then
		if not c.avisouCheia then c.avisouCheia = true ctx.aviso(plr, "carga_cheia", "erro") end
		return false, vaga or "garagem_cheia"
	end
	soltarCarga(plr, agora)
	ctx.arremesso.levado(c.pontoId, agora)
	local d = ctx.dados.get(plr)
	if d and d.stats then d.stats.entregas = (d.stats.entregas or 0) + 1 end
	local def = CarCatalog.get(c.carroId)
	local xp = K.XP_ENTREGA_POR_R * c.raridade
	if ctx.progresso then
		pcall(ctx.progresso.xp, plr, xp)
		pcall(ctx.progresso.marcarCarro, plr, def)
	end
	local novo = false
	if ctx.barracas and ctx.barracas.colecionar then
		local ok, n = pcall(ctx.barracas.colecionar, plr, c.carroId)
		novo = ok and n == true
	elseif d and d.colecao and not d.colecao[c.carroId] then
		d.colecao[c.carroId], novo = true, true
	end
	ctx.enviar(plr, "Entrega", { uid = uid, carroId = c.carroId, raridade = c.raridade, vaga = vaga, novoNaColecao = novo, xp = xp })
	ctx.sujo(plr)
	return true, { uid = uid, vaga = vaga }
end

--- Vende o carro carregado (barraca Vender, G3): sai das costas como "levado" (o ponto reaparece). -> carga ou false
function Carregar.vender(plr)
	local agora = ctx.agora()
	if not carga[plr] then return false end
	local c = soltarCarga(plr, agora)
	ctx.arremesso.levado(c.pontoId, agora)
	return c
end

--- Devolve o carro ao ponto de origem (pego pelo dono, saiu do jogo, morreu).
function Carregar.devolver(plr, motivo: string)
	if not carga[plr] then return end
	local agora = ctx.agora()
	local c = soltarCarga(plr, agora)
	if ctx.arremesso then ctx.arremesso.devolvido(c.pontoId, agora) end
end

--- Atordoa (WalkSpeed 0) por `segundos` × Barracas.multAtordoamento, com empurrão opcional (studs/s). por = "dono" |
--- "sniper" manda o evento Pego (o cliente aplica o empurrão no próprio personagem: ele é o dono da física).
--- renascer = true: volta para a base quando o atordoamento acaba (pego pelo dono). -> ate
function Carregar.atordoar(plr, segundos: number, empurrao: Vector3?, agora: number, por: string?, renascer: boolean?)
	local mult = 1
	local buffs = ctx.buffs or ctx.barracas
	if buffs and buffs.multAtordoamento then
		local ok, v = pcall(buffs.multAtordoamento, plr, agora)
		if ok and type(v) == "number" then mult = math.max(0, v) end
	end
	local ate = agora + segundos * mult
	atordoado[plr] = { ate = ate, renascer = renascer == true }
	setA(plr, "AtordoadoAte", ate)
	aplicarVelocidade(plr, agora)
	local hrp = hrpDe(plr)
	if hrp and empurrao then pcall(function() hrp.AssemblyLinearVelocity = empurrao end) end
	if por then
		ctx.enviar(plr, "Pego", { por = por, ate = ate, empurrao = empurrao })
		local d = ctx.dados and ctx.dados.get(plr)
		if d and d.stats then
			local k = por == "dono" and "pegoPeloDono" or "atingidoSniper"
			d.stats[k] = (d.stats[k] or 0) + 1
		end
	end
	return ate
end

--- Passo (Heartbeat): entrega na base, personagem que morreu/trocou (devolve), fim do atordoamento, velocidade.
function Carregar.passo(agora: number)
	if agora - ultimo < 1 / LOOP.ENTREGA_HZ then return end
	ultimo = agora
	for plr, a in pairs(atordoado) do
		if agora >= a.ate then
			atordoado[plr] = nil
			aplicarVelocidade(plr, agora)
			if a.renascer and ctx.teleportar and plr.Character then pcall(ctx.teleportar, plr, plr.Character) end
		end
	end
	for plr, c in pairs(carga) do
		local hum = humDe(plr)
		if c.ch and (plr.Character ~= c.ch or not c.ch.Parent or (hum and (hum.Health or 1) <= 0)) then
			Carregar.devolver(plr, "morreu")
		elseif Carregar.naBase(plr) then
			Carregar.entregar(plr, agora)
		end
	end
	-- velocidade dos carregadores e atordoados (a Barracas cuida de quem está livre)
	for plr in pairs(carga) do aplicarVelocidade(plr, agora) end
	for plr in pairs(atordoado) do aplicarVelocidade(plr, agora) end
end

--- O jogador saiu: o carro volta ao ponto.
function Carregar.sair(plr)
	if carga[plr] then Carregar.devolver(plr, "saiu") end
	atordoado[plr] = nil
end

return Carregar

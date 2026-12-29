-- Som: tudo o que se ouve (Story: LASTBUS-SONS). Um grupo Mestre com compressor protege o ouvido. Dentro do ônibus fechado o mundo fica
-- abafado. O motor são dois laços (marcha lenta e puxando) que se cruzam pelo giro; vento, tornado, chuva e música são camadas que sobem e
-- descem com a viagem. Gravações e volumes vêm de Shared/Sons (vários ids = sorteia sem repetir o anterior); os números, de Config.SOM.
local Som = {}
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local Fisica = require(Shared:WaitForChild("OnibusFisica"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local D = require(script.Parent:WaitForChild("Direcao"))
local V = require(script.Parent:WaitForChild("OnibusVisual"))
local C = require(script.Parent:WaitForChild("ClimaVisual"))
local K, B, eu = Config.SOM, Config.ONIBUS, N.eu
local V3 = Vector3.new
local clamp = math.clamp

local grupos, tocando, camadas, ultimo = {}, {}, {}, {}
local rng = Random.new()
Som._tocando, Som._camadas = tocando, camadas

local GRUPO = { Musica = { "menu", "forro", "tensao", "fuga", "vitoria", "derrota" }, Voz = { "radio_voz", "chiado", "radio_liga" },
	Interface = { "clique", "papel", "placa", "voto", "certo", "erro", "perigo", "alarme" },
	Fora = { "vento", "tornado", "tornado_agua", "chuva", "folhas", "trovao", "raio", "vidro", "telhado", "desaba", "poste", "faisca", "impacto", "galho", "vaca", "sirene", "gerador", "bomba", "porta_aco", "portao", "energia", "apagao" } }
local grupoDe = {}
for g, l in pairs(GRUPO) do
	for _, n in ipairs(l) do grupoDe[n] = g end
end

local function volumes()
	grupos.Mestre.Volume = N.config.volume
	grupos.Musica.Volume = N.config.musica
end
local abafador
local function montarGrupos()
	local function g(nome, pai)
		local s = SoundService:FindFirstChild(nome, true)
		if not (s and s:IsA("SoundGroup")) then s = Instance.new("SoundGroup") end
		s.Name, s.Volume, s.Parent = nome, 1, pai
		grupos[nome] = s
		return s
	end
	local m = g("Mestre", SoundService)
	for _, n in ipairs({ "Fora", "Efeitos", "Musica", "Voz", "Interface" }) do g(n, m) end
	local c = m:FindFirstChildOfClass("CompressorSoundEffect") or Instance.new("CompressorSoundEffect")
	c.Threshold, c.Ratio, c.Attack, c.Release, c.GainMakeup = K.COMPRESSOR.LIMIAR, K.COMPRESSOR.RAZAO, K.COMPRESSOR.ATAQUE, K.COMPRESSOR.SOLTA, 0
	c.Parent = m
	abafador = grupos.Fora:FindFirstChildOfClass("EqualizerSoundEffect") or Instance.new("EqualizerSoundEffect")
	abafador.LowGain, abafador.MidGain, abafador.HighGain = 0, 0, 0
	abafador.Parent = grupos.Fora
	volumes()
end

local function sortear(nome, n)
	if n == 1 then return 1 end
	local i = rng:NextInteger(1, n)
	if i == ultimo[nome] then i = i % n + 1 end
	ultimo[nome] = i
	return i
end

local function lugar(h)
	if h.pai then return h.pai:IsA("Attachment") and h.pai.WorldPosition or h.pai:IsA("BasePart") and h.pai.Position or h.pos end
	return h.pos
end
local function acabar(h)
	tocando[h] = nil
	h.fim = true
	if h.som then h.som:Destroy() end
	if h.ponto then h.ponto:Destroy() end
end
local function limite() return K.MAX[N.qualidade()] end
local quantos = 0

--- toca um som. o = { pos | pai (sai de um lugar do mundo), vol, vel, alcance, dur (corta com fade), entra (fade de entrada), laco, trecho
--- (chave do pedaço, em gravações com vários), leve (pode ser pulado quando há sons demais), sempre (nunca é pulado) } -> alça ou nil
function Som.tocar(nome, o)
	local d = Sons[nome]
	o = o or {}
	if not d or not grupos.Mestre then return nil end
	local alcance = o.alcance or d.alcance
	local em3d = alcance > 0 and (o.pos or o.pai) and true or false
	local laco = o.laco
	if laco == nil then laco = d.laco == true end
	if em3d and not laco then
		local p = lugar(o)
		if p and (p - workspace.CurrentCamera.CFrame.Position).Magnitude > alcance then return nil end
	end
	if quantos >= limite() - (o.leve and 6 or 0) and not o.sempre then return nil end
	local i = sortear(nome, #d.ids)
	local s = Instance.new("Sound")
	s.Name = nome
	s.SoundId = "rbxassetid://" .. string.format("%.0f", d.ids[i])
	s.Looped = laco
	s.SoundGroup = grupos[grupoDe[nome] or "Efeitos"]
	local trecho -- um pedaço de um arquivo com várias gravações: o pedido, ou um sorteado
	if d.trechos then
		if o.trecho then trecho = d.trechos[o.trecho] elseif #d.trechos > 0 then trecho = d.trechos[sortear(nome .. "#", #d.trechos)] end
		if not trecho then
			s:Destroy()
			return nil
		end
	end
	local vel = (o.vel or 1) * (1 + (rng:NextNumber() * 2 - 1) * ((laco or o.trecho) and 0 or K.VARIA))
	s.PlaybackSpeed = vel
	local dur = o.dur
	local regiao = trecho or d.regiao
	if regiao then
		s.PlaybackRegionsEnabled = true
		s.PlaybackRegion = NumberRange.new(regiao[1], regiao[2])
		s.LoopRegion = NumberRange.new(regiao[1], regiao[2])
		if not laco then dur = (regiao[2] - regiao[1]) / vel + 0.1 end
	end
	local h = { nome = nome, som = s, pos = o.pos, pai = o.pai, vol = (d.vols and d.vols[i] or 1) * (o.vol or 1), ganho = o.entra and 0 or 1, quer = 1, taxa = o.entra and 1 / o.entra or 4, desde = os.clock(), dur = dur, laco = laco, em3d = em3d, espera = regiao ~= nil, criado = os.clock() }
	s.Volume = math.min(10, h.vol * h.ganho)
	if em3d then
		s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, o.minimo or d.minimo or K.MIN_DIST, alcance
		if o.pai then s.Parent = o.pai else
			h.ponto = Instance.new("Attachment")
			h.ponto.Name = "Som"
			h.ponto.Parent = workspace.Terrain
			h.ponto.WorldPosition = o.pos
			s.Parent = h.ponto
		end
	else
		s.Parent = SoundService
	end
	tocando[h] = true
	quantos = quantos + 1
	s:Play()
	return h
end
--- para com fade de s segundos
function Som.parar(h, s)
	if not h or h.fim then return end
	h.quer, h.taxa, h.morre = 0, 1 / math.max(0.03, s or 0.4), true
end
--- volume de um som que já toca (multiplica o da tabela), chegando em s segundos
function Som.volume(h, k, s)
	if h and not h.fim then h.quer, h.taxa = k, math.max(1, math.abs(k - h.ganho)) / math.max(0.03, s or 0.5) end
end
--- camada contínua (motor, vento, música): quer = 0..n multiplica o volume da tabela; entra e sai devagar; nunca duas iguais.
--- o = { entra, sai (s), vel, pai, alcance, pos }
function Som.camada(nome, quer, o)
	o = o or {}
	local h = camadas[nome]
	if h and (h.fim or o.pai and h.pai ~= o.pai) then
		if not h.fim then Som.parar(h, 0.1) end
		h = nil
	end
	if not h then
		camadas[nome] = nil
		if quer <= 0.004 then return nil end
		h = Som.tocar(nome, { laco = Sons[nome] and Sons[nome].laco or false, entra = o.entra or 1, sempre = true, pai = o.pai, pos = o.pos, alcance = o.alcance })
		if not h then return nil end
		camadas[nome] = h
	end
	if math.abs(quer - h.quer) > 0.004 or quer <= 0 and h.quer > 0 then Som.volume(h, quer, quer > h.ganho and (o.entra or 1) or (o.sai or 1.5)) end
	if quer <= 0.004 and h.ganho <= 0.004 then
		acabar(h)
		camadas[nome] = nil
		return nil
	end
	if o.vel and math.abs(h.som.PlaybackSpeed - o.vel) > 0.004 then h.som.PlaybackSpeed = o.vel end
	if o.pos and h.ponto then h.ponto.WorldPosition = o.pos end
	return h
end

local function sobe(x, a, b) return clamp((x - a) / (b - a), 0, 1) end

-- ônibus --------------------------------------------------------------------------------------------------------------------
local giro, puxa, marcha, freiaAte = 0, 0, 1, 0
Som.motor = { giro = 0 }
--- Giro do motor para quem ouve: o motorista tem o de verdade; os outros calculam pela velocidade.
local function rotacao(dt, m, v)
	local ligado = m:GetAttribute("Motor") == true
	local alvo, forca
	if N.dirigindo() then
		alvo, forca = D.rpm, D.ent.acel
	else
		local g = m:GetAttribute("Manual") and m:GetAttribute("Marcha") or nil
		if type(g) ~= "number" then
			marcha = Fisica.marchaAuto(math.abs(v), marcha, B)
			g = marcha
		end
		forca = clamp(V.e.a / 8, 0, 1)
		alvo = Fisica.rpm(v, g, forca, ligado, B)
	end
	if not ligado then alvo, forca = 0, 0 end
	giro = giro + (alvo - giro) * math.min(1, dt * 7)
	puxa = puxa + (forca - puxa) * math.min(1, dt * 5)
	Som.motor.giro = giro
	return ligado
end

local function onibus(dt)
	local b = N.onibus()
	if not b then
		for _, n in ipairs({ "motor_lento", "motor_giro", "pista", "lataria", "limpador", "chuva_teto", "granizo" }) do Som.camada(n, 0) end
		return
	end
	local m, c = b.modelo, b.chassi
	local v = V.e.v
	local a = math.abs(v)
	local ligado = rotacao(dt, m, v)
	local saude = m:GetAttribute("SaudeMotor") or 100
	local falha = ligado and saude <= 40 and math.noise(os.clock() * 7, 3, 0) * (1 - saude / 40) * 0.35 or 0 -- motor ruim engasga
	local rot = K.MOTOR.LENTA + (K.MOTOR.MAXIMA - K.MOTOR.LENTA) * clamp(giro, 0, 1) -- giros por minuto
	local som = c:FindFirstChild("SomMotor") or c
	local dentro = C.dentro and 0.8 or 1
	Som.camada("motor_lento", ligado and (1 - sobe(giro, 0.16, 0.42)) * dentro * (1 + falha) or 0, { entra = 0.35, sai = 0.5, vel = rot / K.MOTOR.TOM.motor_lento, pai = som })
	Som.camada("motor_giro", ligado and sobe(giro, 0.1, 0.36) * (0.55 + 0.45 * puxa) * dentro * (1 + falha) or 0, { entra = 0.3, sai = 0.4, vel = rot / K.MOTOR.TOM.motor_giro * (1 + falha * 0.12), pai = som })
	local solo = sobe(a, 3, B.VMAX)
	Som.camada("pista", solo * dentro, { entra = 0.6, sai = 0.4, vel = 0.7 + 0.4 * solo, pai = c })
	local tremida = clamp(solo * 0.5 + math.abs(V.e.vRolagem) * 1.6 + N.T.vento * 0.9, 0, 1.4)
	Som.camada("lataria", (a > 2 or N.T.vento > 0.1) and tremida or 0, { entra = 0.4, sai = 0.8, pai = c })
	Som.camada("limpador", C.dentro and m:GetAttribute("Limpador") == true and 1 or 0, { entra = 0.2, sai = 0.2 })
	-- freada forte: pneu arrastando
	local agora = os.clock()
	if V.e.a < -19 and a > 14 and agora > freiaAte then
		freiaAte = agora + 2.2
		Som.tocar("freia", { pai = c, dur = 1.4, vol = clamp(a / 45, 0.4, 1) })
	end
end

-- mudanças de atributo do ônibus que fazem barulho em qualquer aparelho
local antes, antesDe = {}, nil
local function mudancas()
	local b = N.onibus()
	if not b then return end
	local m, c = b.modelo, b.chassi
	local novo = antesDe ~= m
	antesDe = m
	local function mudou(nome, fn)
		local x = m:GetAttribute(nome)
		if not novo and antes[nome] ~= x then fn(x) end
		antes[nome] = x
	end
	mudou("Motor", function(x) if x then Som.tocar("motor_liga", { pai = c:FindFirstChild("SomMotor") or c, dur = 1.8, sempre = true }) else Som.tocar("ar", { pai = c, vol = 0.5 }) end end)
	mudou("Freio", function() Som.tocar("ar", { pai = c }) end)
	mudou("PortaF", function() Som.tocar("porta", { pai = c:FindFirstChild("SomPortaF") or c, sempre = true }) end)
	mudou("PortaT", function() Som.tocar("porta", { pai = c:FindFirstChild("SomPortaT") or c, sempre = true }) end)
	for _, n in ipairs({ "Farol", "Limpador", "LuzInterna", "Manual" }) do mudou(n, function() if N.dentro() then Som.tocar("clique", { vol = 1.4 }) end end) end
	mudou("Cargas", function() Som.tocar("galao", { pai = c }) end)
end

local reAte = 0
local function marchaRe(agora)
	local b = N.onibus()
	if b and V.e.v < -0.8 and b.modelo:GetAttribute("Motor") == true and agora > reAte then
		reAte = agora + 0.84
		Som.tocar("bipe_re", { pai = b.chassi:FindFirstChild("Traseira") or b.chassi, leve = true })
	end
end

-- tempo ---------------------------------------------------------------------------------------------------------------------
local fechado = 0
local function tempo(dt, agora)
	local b, o = N.onibus(), N.T
	-- o ônibus fechado abafa a rua; porta aberta deixa entrar
	local aberta = b and (b.modelo:GetAttribute("PortaF") or b.modelo:GetAttribute("PortaT"))
	local alvo = C.dentro and (aberta and 0.45 or 1) or C.teto and 0.55 or 0
	fechado = fechado + (alvo - fechado) * math.min(1, dt * 4)
	abafador.MidGain, abafador.HighGain = K.ABAFA.MEDIO * fechado, K.ABAFA.AGUDO * fechado
	local cam = workspace.CurrentCamera.CFrame.Position
	local vento = clamp(0.1 + o.vento * 0.95 + (C.rajada and 0.5 or 0), 0, 1.25)
	if not o.ativa then vento = 0.1 end
	Som.camada("vento", vento * (1 - 0.35 * fechado), { entra = 1.2, sai = 2.5, vel = 0.9 + 0.25 * math.min(1, vento) })
	Som.camada("vento_dentro", C.dentro and math.max(0, vento - 0.16) or 0, { entra = 1, sai = 1.5 })
	-- O Devorador: a caixa de som fica sempre a 40 studs da câmera, na direção dele; quem manda no volume é a distância de verdade
	local perto = o.ativa and sobe(o.dist, K.TORNADO.LONGE, K.TORNADO.PERTO) or 0
	local dir = V3(o.x - cam.X, 14, o.z - cam.Z)
	local pos = cam + (dir.Magnitude > 1 and dir.Unit or V3(0, 1, 0)) * 40
	Som.camada("tornado", perto ^ 1.7, { entra = 1.5, sai = 3, vel = 0.72 + 0.3 * perto, pos = pos, alcance = 4000 })
	Som.camada("tornado_agua", sobe(perto, 0.45, 1) ^ 1.4, { entra = 1.5, sai = 3, vel = 0.5 + 0.16 * perto, pos = pos, alcance = 4000 })
	-- chuva: lá fora, no teto do ônibus ou batendo no telhado dos outros lugares
	Som.camada("chuva", C.chuva * (C.dentro and 0.35 or C.teto and 0.5 or 1), { entra = 1.5, sai = 1.5 })
	Som.camada("chuva_teto", C.dentro and not C.teto and C.chuva or 0, { entra = 0.6, sai = 0.6 })
	Som.camada("granizo", C.granizo * (C.dentro and 1 or 0.45) * (C.teto and 0.3 or 1), { entra = 0.4, sai = 0.8, vel = 1.25 })
	-- folhas passando
	if C.folhas > 0.35 and agora > (Som._folhas or 0) and not C.dentro then
		Som._folhas = agora + rng:NextNumber(3, 7) / math.min(1.4, C.folhas)
		Som.tocar("folhas", { pos = cam + V3(rng:NextNumber(-14, 14), 1, rng:NextNumber(-14, 14)), dur = 3, leve = true, vol = 0.6 + 0.5 * C.folhas })
	end
	-- bem perto dele a carroceria torce
	if o.vento > 0.45 and C.dentro and agora > (Som._range or 0) then
		Som._range = agora + rng:NextNumber(2.5, 5)
		if b then Som.tocar("range", { pai = b.carroceria, dur = 2.4, leve = true }) end
	end
end

-- música e corpo ----------------------------------------------------------------------------------------------------------------
Som.radioLigado = true
Som.falando = 0 -- até quando o rádio está falando: a música abaixa
local function musica(agora)
	local fase, faixa = N.fase(), N.T.faixa
	local fala = agora < Som.falando and 0.3 or 1
	local b = N.onibus()
	local viagem = fase == "viagem"
	local corre = viagem and N.T.ativa and (faixa == "perto" or faixa == "aqui")
	local tensa = viagem and N.T.ativa and faixa == "chegando"
	Som.camada("menu", (N.escondido and fase ~= "fim" or fase == "rodoviaria" and not N.T.ativa) and fala * (N.escondido and 1 or 0.55) or 0, { entra = 2.5, sai = 2.5 })
	Som.camada("tensao", tensa and not N.escondido and fala or 0, { entra = 3, sai = 3 })
	Som.camada("fuga", corre and not N.escondido and fala or 0, { entra = 1.2, sai = 3 })
	-- o rádio do ônibus toca forró; ele some quando a coisa aperta
	local bateria = b and (b.modelo:GetAttribute("Bateria") or 100) > 2
	local forro = viagem and bateria and Som.radioLigado and not corre and not N.escondido
	Som.camada("forro", forro and (tensa and 0.35 or 1) * fala or 0, { entra = 2, sai = 1.5, pai = b and (b.chassi:FindFirstChild("UsoRadio") or b.chassi) })
	Som.camada("chiado", agora < Som.falando and 1 or 0, { entra = 0.1, sai = 0.2 })
	-- vida por um fio e falta de ar
	local vida = N.meu("Vida", 100)
	local medo = N.meu("Caido") and 0.9 or vida < 35 and (35 - vida) / 35 * 0.8 + 0.2 or 0
	Som.camada("coracao", fase ~= "fim" and medo or 0, { entra = 0.5, sai = 1, vel = 0.9 + 0.35 * medo })
	if N.meu("Energia", 100) < 12 and N.meu("Corre") and agora > (Som._folego or 0) then
		Som._folego = agora + 6
		Som.tocar("ofegante", { dur = 4 })
	end
end

-- quem está trabalhando faz barulho ------------------------------------------------------------------------------------------------
local TAREFA = { abastece = "despeja", manivela = "manivela", motor = "chave", pneu = "chave", bancada = "chave", lataria = "chave", registro = "chave", despeja = "despeja", mangueira = "despeja", cozinha = "frigideira", busca = "busca", eletrica = "faisca", levantar = "busca" }
local fazendo = {}
local function tarefas()
	for _, plr in ipairs(Players:GetPlayers()) do
		local t = plr:GetAttribute("Fazendo")
		local f = fazendo[plr]
		if f and f.t ~= t then
			Som.parar(f.h, 0.25)
			fazendo[plr] = nil
			f = nil
		end
		if t and not f then
			local _, hrp = N.corpo(plr)
			local nome = TAREFA[t]
			if t == "abastece" and plr:GetAttribute("Mao") ~= "galao" then nome = "bomba" end -- com o galão na mão é despejar; sem ele, é a mangueira do posto
			fazendo[plr] = { t = t, h = nome and hrp and Som.tocar(nome, { pai = hrp, entra = 0.15 }) or nil }
			if t == "gerador" and hrp then Som.tocar("gerador_puxa", { pai = hrp }) end
		end
	end
	for plr, f in pairs(fazendo) do
		if not plr.Parent then
			Som.parar(f.h, 0.2)
			fazendo[plr] = nil
		end
	end
end

-- passos ---------------------------------------------------------------------------------------------------------------------------
local pes = {}
local METAL = { Metal = true, DiamondPlate = true, CorrodedMetal = true, Foil = true }
local function passos(dt)
	local cam = workspace.CurrentCamera.CFrame.Position
	for _, plr in ipairs(Players:GetPlayers()) do
		local _, hrp, hum = N.corpo(plr)
		local p = pes[plr] or { anda = 0 }
		pes[plr] = p
		if hrp and hum and (hrp.Position - cam).Magnitude < K.PASSO.ALCANCE then
			local bp = plr:GetAttribute("BP")
			local d, metal = 0, false
			if bp then
				metal = true
				if p.bp and not plr:GetAttribute("Assento") then d = math.sqrt((bp.X - p.bp.X) ^ 2 + (bp.Z - p.bp.Z) ^ 2) end
			else
				local v = hrp.AssemblyLinearVelocity
				local chao = hum.FloorMaterial
				if chao ~= Enum.Material.Air and not plr:GetAttribute("LevadoPor") and not plr:GetAttribute("Caido") then d = math.sqrt(v.X * v.X + v.Z * v.Z) * dt end
				metal = METAL[chao.Name] == true
			end
			p.bp = bp
			if d < 4 then p.anda = p.anda + d end
			if p.anda > K.PASSO.PASSADA then
				p.anda = 0
				Som.tocar(metal and "passo_metal" or "passo_chao", { pai = hrp, leve = true, vol = plr == eu and K.PASSO.MEU or 1 })
			end
		else
			p.bp = nil
		end
	end
end

-- máquinas ligadas no cenário (gerador do posto) --------------------------------------------------------------------------------------
local function maquinas()
	local pos = N.est("GeradorPos")
	Som.camada("gerador", pos and 1 or 0, { entra = 1.5, sai = 1, vel = 0.62, pos = pos })
end

--- O rádio fala: chiado por baixo, música mais baixa. -> alça, segundos
function Som.radio(chave)
	local d = Sons.radio_voz
	local t = d and d.trechos and d.trechos[chave]
	if not t then return nil, 0 end
	if Som._voz and not Som._voz.fim then Som.parar(Som._voz, 0.08) end
	Som._voz = Som.tocar("radio_voz", { trecho = chave, sempre = true })
	local s = t[2] - t[1]
	Som.falando = os.clock() + s
	return Som._voz, s
end

-- quadro --------------------------------------------------------------------------------------------------------------------------------
local lento = 0
--- Uma vez por quadro, depois dos visuais.
function Som.passo(dt)
	if not grupos.Mestre then return end
	local agora = os.clock()
	onibus(dt)
	passos(dt)
	marchaRe(agora)
	lento = lento + dt
	if lento >= 0.1 then
		tempo(lento, agora)
		musica(agora)
		mudancas()
		tarefas()
		maquinas()
		lento = 0
	end
	local n = 0
	for h in pairs(tocando) do
		n = n + 1
		local s = h.som
		if h.espera and s.TimeLength == 0 and agora - h.criado < 8 then h.desde = agora end -- trecho: o tempo só corre depois que o arquivo chegou
		if h.dur and agora - h.desde > h.dur and not h.morre then Som.parar(h, h.espera and not h.laco and 0.05 or 0.35) end
		if h.ganho ~= h.quer then
			local p = h.taxa * dt
			h.ganho = h.ganho + clamp(h.quer - h.ganho, -p, p)
		end
		local v = math.min(10, h.vol * h.ganho)
		if math.abs(s.Volume - v) > 1e-3 then s.Volume = v end
		local passou = agora - h.desde
		local acabou = not h.laco and passou > 0.6 and (s.TimeLength > 0 and not h.espera and passou > s.TimeLength / math.max(0.1, s.PlaybackSpeed) + 0.3 or s.TimeLength == 0 and passou > 12)
		if h.morre and h.ganho <= 0 or s.Parent == nil or acabou then acabar(h) end
	end
	quantos = n
end

--- Nova partida: cala o que sobrou da anterior.
function Som.zerar()
	fazendo, pes, antesDe = {}, {}, nil
	Som.radioLigado = true
	if camadas.forro then Som.parar(camadas.forro, 0.5) end
end

-- dentro do ônibus o Roblox não sabe que a pessoa está andando: os passos daqui valem para todos os pisos
function Som.iniciar()
	montarGrupos()
	N.ouvir("config", volumes)
	N.ouvir("som", function(nome) Som.tocar(nome) end)
	N.ouvir("som3d", function(nome, pos) Som.tocar(nome, { pos = pos, vel = nome == "desaba" and 0.85 or nil }) end)
	N.ouvir("trovao", function(dist)
		task.delay(clamp(dist / 900, 0.1, 3), function() Som.tocar("trovao", { vol = clamp(1.15 - dist / 2600, 0.3, 1), vel = clamp(1.05 - dist / 6000, 0.7, 1) }) end)
	end)
	N.ouvir("catraca", function(plr)
		local b = N.onibus()
		if b then Som.tocar("catraca", { pai = b.chassi, vol = plr == eu and 1 or 0.7 }) end
	end)
	-- os que não podem atrasar já ficam na memória
	task.spawn(function()
		local l = {}
		for _, n in ipairs({ "radio_voz", "buzina", "buzina_dupla", "porta", "motor_liga", "motor_lento", "motor_giro", "batida", "tornado", "vento", "fuga", "vidro", "raio" }) do
			for _, id in ipairs(Sons[n] and Sons[n].ids or {}) do
				local s = Instance.new("Sound")
				s.SoundId = "rbxassetid://" .. string.format("%.0f", id)
				table.insert(l, s)
			end
		end
		pcall(function() game:GetService("ContentProvider"):PreloadAsync(l) end)
	end)
end

return Som

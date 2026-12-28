-- Som: tudo o que se ouve (Story: FACELESS-SISTEMAS). Um grupo Mestre com compressor protege o ouvido; sons 3D saem do lugar certo e ficam
-- abafados atrás de parede; o silêncio é a regra: os sons ao longe vêm de 18 em 50 s e nunca durante a perseguição. Legendas dos sons
-- importantes. As gravações e volumes vêm de Shared/Sons (vários ids = sorteia sem repetir o anterior); os números, de Config.SOM.
local Som = { perseguindo = false, dist = math.huge }
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local Textos = require(Shared:WaitForChild("Textos"))
local Planta = require(Shared:WaitForChild("Planta"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local Mundo = require(script.Parent:WaitForChild("Mundo"))
local K, eu = Config.SOM, Estado.eu
local V3 = Vector3.new

local grupos, tocando, camadas, ultimo = {}, {}, {}, {}
local rng = Random.new()
Som._tocando, Som._camadas = tocando, camadas

local CRIATURA = { passo_ele = true }
local MUSICA = { tensao = true, perseguicao = true, perseguicao_final = true, menu = true, vitoria = true, derrota = true, revelacao = true }
local AMBIENTE = { chuva = true, vento = true, ambiente_hotel = true, ambiente_quarto = true, ambiente_subsolo = true, predio = true, metal_longe = true, tubo_geme = true, gota = true, janela = true, trovao = true, zumbido = true }
local INTERFACE = { clique = true, maquina_escrever = true, papel = true, tecla = true, erro = true, certo = true }
local function grupoDe(nome)
	if nome:sub(1, 4) == "ele_" or CRIATURA[nome] then return "Criatura" end
	return MUSICA[nome] and "Musica" or AMBIENTE[nome] and "Ambiente" or INTERFACE[nome] and "Interface" or "Efeitos"
end
local ALTOS = { susto_forte = true, ele_grito = true, ele_pega = true, apagao = true }

local function volumes()
	local c = Estado.config
	grupos.Mestre.Volume = c.volume * (c.sons and K.REDUZIDO.MESTRE or 1)
	grupos.Musica.Volume = c.musica
end
local function montarGrupos()
	local function g(nome, pai)
		local s = SoundService:FindFirstChild(nome, true)
		if not (s and s:IsA("SoundGroup")) then s = Instance.new("SoundGroup") end
		s.Name, s.Volume, s.Parent = nome, 1, pai
		grupos[nome] = s
		return s
	end
	local m = g("Mestre", SoundService)
	for _, n in ipairs({ "Ambiente", "Efeitos", "Criatura", "Musica", "Interface" }) do g(n, m) end
	local c = m:FindFirstChildOfClass("CompressorSoundEffect") or Instance.new("CompressorSoundEffect")
	c.Threshold, c.Ratio, c.Attack, c.Release, c.GainMakeup = K.COMPRESSOR.LIMIAR, K.COMPRESSOR.RAZAO, K.COMPRESSOR.ATAQUE, K.COMPRESSOR.SOLTA, 0
	c.Parent = m
	volumes()
end

local function sortear(nome, d)
	local n = #d.ids
	if n == 1 then return d.ids[1] end
	local i = rng:NextInteger(1, n)
	if d.ids[i] == ultimo[nome] then i = i % n + 1 end
	ultimo[nome] = d.ids[i]
	return d.ids[i]
end

local filtro = RaycastParams.new()
filtro.FilterType = Enum.RaycastFilterType.Exclude
local function semGente()
	local t = { workspace.CurrentCamera }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(t, p.Character) end end
	filtro.FilterDescendantsInstances = Estado.semVazadas(t)
end
local function lugar(h)
	if h.pai then return h.pai:IsA("Attachment") and h.pai.WorldPosition or h.pai:IsA("BasePart") and h.pai.Position or h.pos end
	return h.pos
end
--- parede entre mim e o som: grave passa, agudo não
local function abafar(h)
	local p = lugar(h)
	if not p then return end
	local de = workspace.CurrentCamera.CFrame.Position
	local d = p - de
	local r = d.Magnitude > 2 and workspace:Raycast(de, d * 0.97, filtro)
	local sim = r ~= nil and r ~= false
	if sim == h.atras then return end
	h.atras = sim
	if sim and not h.eq then
		h.eq = Instance.new("EqualizerSoundEffect")
		h.eq.LowGain, h.eq.MidGain, h.eq.HighGain = K.PAREDE.GRAVE, K.PAREDE.MEDIO, K.PAREDE.AGUDO
		h.eq.Parent = h.som
	end
	if h.eq then h.eq.Enabled = sim end
end

local function acabar(h)
	tocando[h] = nil
	h.fim = true
	if h.som then h.som:Destroy() end
	if h.ponto then h.ponto:Destroy() end
end
local function limite() return K.MAX[Estado.toque and "toque" or "mesa"] end
local quantos = 0

--- toca um som. o = { pos | pai (sai de um lugar do mundo), vol, vel, alcance, dur (corta com fade), entra (fade de entrada), laco, leve (pode
--- ser pulado quando há sons demais), legenda (chave) } -> alça ou nil
function Som.tocar(nome, o)
	local d = Sons[nome]
	o = o or {}
	if not d or not grupos.Mestre then return nil end
	local alcance = o.alcance or d.alcance
	local em3d = alcance > 0 and (o.pos or o.pai)
	if em3d then
		local p = o.pos or (o.pai:IsA("Attachment") and o.pai.WorldPosition or o.pai:IsA("BasePart") and o.pai.Position)
		if p and (p - workspace.CurrentCamera.CFrame.Position).Magnitude > alcance and not (o.laco or d.laco) then return nil end
	end
	if quantos >= limite() - (o.leve and 5 or 0) and not o.sempre then return nil end
	local s = Instance.new("Sound")
	s.Name = nome
	s.SoundId = "rbxassetid://" .. string.format("%.0f", sortear(nome, d))
	s.Looped = o.laco == true or (o.laco == nil and d.laco)
	s.SoundGroup = grupos[o.grupo or grupoDe(nome)]
	local trecho = o.trecho and d.trechos and d.trechos[o.trecho] -- um pedaço de um arquivo com várias gravações
	local vel = (o.vel or 1) * (1 + (rng:NextNumber() * 2 - 1) * ((d.laco or trecho) and 0 or K.VARIA))
	s.PlaybackSpeed = vel
	if trecho then
		s.PlaybackRegionsEnabled, s.PlaybackRegion = true, NumberRange.new(trecho[1], trecho[2])
		o.dur = (trecho[2] - trecho[1]) / vel + 0.1
	end
	local h = { nome = nome, som = s, pos = o.pos, pai = o.pai, vol = d.vol * (o.vol or 1), ganho = o.entra and 0 or 1, quer = 1, taxa = o.entra and 1 / o.entra or 4, desde = os.clock(), dur = o.dur, criatura = grupoDe(nome) == "Criatura", laco = s.Looped, em3d = em3d ~= nil and em3d ~= false, espera = trecho ~= nil, criado = os.clock() }
	if o.ate and o.pos then h.leva = { de = o.pos, ate = o.ate, s = o.dur or 1 } end -- o som vai andando até lá
	if ALTOS[nome] and (Estado.config.sons or Estado.config.reduzir) then h.vol = h.vol * K.REDUZIDO.SUSTO end
	s.Volume = h.vol * h.ganho
	if em3d then
		s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, o.minimo or K.MIN_DIST, alcance
		if o.pai then s.Parent = o.pai else
			h.ponto = Instance.new("Attachment")
			h.ponto.Name = "Som"
			h.ponto.Parent = workspace.Terrain
			h.ponto.WorldPosition = o.pos
			s.Parent = h.ponto
		end
		if not o.leve then abafar(h) end
	else
		s.Parent = SoundService
	end
	tocando[h] = true
	quantos = quantos + 1
	s:Play()
	if o.legenda and Som.aoLegendar and Textos.TEXTOS[o.legenda] then Som.aoLegendar(o.legenda) end
	return h
end
--- para com fade de s segundos
function Som.parar(h, s)
	if not h or h.fim then return end
	h.quer, h.taxa, h.morre = 0, 1 / math.max(0.03, s or 0.4), true
end
--- volume de um som que já toca (0..1 do volume dele), chegando em s segundos
function Som.volume(h, k, s)
	if h and not h.fim then h.quer, h.taxa = k, 1 / math.max(0.03, s or 0.5) end
end
--- camada contínua (fundo, música, coração): quer = 0..n multiplica o volume da tabela; entra e sai devagar; nunca duas iguais
function Som.camada(nome, quer, entra, sai, vel)
	local h = camadas[nome]
	if h and h.fim then h = nil end
	if not h then
		camadas[nome] = nil
		if quer <= 0 then return nil end
		h = Som.tocar(nome, { laco = true, entra = entra or 2, sempre = true })
		if not h then return nil end
		camadas[nome] = h
	end
	if quer ~= h.quer then
		h.quer = quer
		h.taxa = 1 / math.max(0.05, quer > h.ganho and (entra or 2) or (sai or 3))
	end
	if vel then h.som.PlaybackSpeed = vel end
	return h
end

local fortes = 0
--- susto: o forte no máximo K.SUSTOS_FORTES vezes por partida; depois vira o leve
function Som.susto(forte)
	if forte and fortes < K.SUSTOS_FORTES then
		fortes = fortes + 1
		return Som.tocar("susto_forte", { sempre = true })
	end
	return Som.tocar("susto_leve", { sempre = true })
end
--- nova partida
function Som.recomecar() fortes = 0 end

------------------------------------------------------------------------------------------------------------------- lugar e criatura
local ZONA = { restaurante = "salao", cozinha = "cozinha", laboratorio = "laboratorio", duto_cozinha = "duto", duto_lavanderia = "duto", duto_seguranca = "duto", saguao = "saguao", hall = "saguao", cab1 = "saguao", cab2 = "saguao", cab3 = "saguao", cab4 = "saguao", corredor_a = "corredor", corredor_b = "corredor", escritorio = "quarto", seguranca = "quarto", estacionamento = "garagem", rampa = "fora", escada_servico = "escada", emerg_alta = "escada", emerg_patamar = "escada", emerg_baixa = "escada", elevador1 = "escada", elevador2 = "escada", elevador2s = "escada" }
--- zona sonora de um ambiente
function Som.zona(id)
	if not id then return "corredor" end
	if ZONA[id] then return ZONA[id] end
	if id:match("^q%d+b$") then return "banheiro" elseif id:match("^q%d+") then return "quarto" end
	return "subsolo"
end
local zonaAtual, proxLonge, ultimoLonge = nil, nil, nil
local prende = false
--- trovão do raio que acabou de cair (LuzNoAr): tão alto quanto a chuva se ouve neste ambiente; no subsolo nada
function Som.trovejar(forca)
	local chuva = math.min(K.ZONAS[Som.zona(Mundo.sala)].chuva, 1)
	return chuva > 0 and Som.tocar("trovao", { vol = (0.45 + 0.55 * forca) * (0.4 + 0.6 * chuva) * (prende and 0.4 or 1) }) or nil
end
--- segurando a respiração: o mundo cala, sobra o coração
function Som.prender(sim) prende = sim end

local function ambiente(agora)
	local z = K.ZONAS[Som.zona(Mundo.sala)]
	if zonaAtual ~= z then
		zonaAtual = z
		SoundService.AmbientReverb = Enum.ReverbType[z.reverb]
	end
	local k = prende and 0.2 or 1
	for _, n in ipairs({ "ambiente_hotel", "ambiente_quarto", "ambiente_subsolo" }) do Som.camada(n, n == z.fundo and k or 0, 2.5, 2.5) end
	Som.camada("chuva", z.chuva * k, 2, 2)
	Som.camada("vento", z.vento * k, 2, 2)
	-- ao longe: raro, nunca o mesmo em seguida, nunca na perseguição
	if not proxLonge then proxLonge = agora + rng:NextNumber(K.LONGE.ESPERA[1], K.LONGE.ESPERA[2]) end
	if agora < proxLonge then return end
	proxLonge = agora + rng:NextNumber(K.LONGE.ESPERA[1], K.LONGE.ESPERA[2])
	if Som.perseguindo or prende or Estado.modo == "LOBBY" then return end
	local nomes, total = {}, 0
	for n, w in pairs(z.longe) do if n ~= ultimoLonge then
		table.insert(nomes, n)
		total = total + w
	end end
	table.sort(nomes)
	local x = rng:NextNumber() * total
	for _, n in ipairs(nomes) do
		x = x - z.longe[n]
		if x <= 0 then
			ultimoLonge = n
			local a, d = rng:NextNumber() * 2 * math.pi, rng:NextNumber(K.LONGE.DIST[1], K.LONGE.DIST[2])
			if Sons[n].alcance > 0 then d = math.min(d, Sons[n].alcance * 0.6) end
			Som.tocar(n, { pos = workspace.CurrentCamera.CFrame.Position + V3(math.cos(a) * d, rng:NextNumber(-2, 5), math.sin(a) * d) })
			return n
		end
	end
end

local bicho = { estado = nil, respira = nil, prox = 0 }
local function criatura(agora)
	local h = workspace:FindFirstChild("Hotel")
	local m = h and h:FindFirstChild("Monstro")
	local raiz = m and m.PrimaryPart
	local estado = raiz and m:GetAttribute("Estado") or "OCULTO"
	local calado = not raiz or m:GetAttribute("Silencio") == true or m:GetAttribute("Oculto") == true or estado == "OCULTO"
	local dist = raiz and not m:GetAttribute("Oculto") and (raiz.Position + V3(0, 6, 0) - workspace.CurrentCamera.CFrame.Position).Magnitude or math.huge
	Som.dist = dist
	Som.perseguindo = estado == "CHASE"
	bicho.pos = not calado and raiz and (m:GetAttribute("Vel") or 0) > 1 and raiz.Position or nil -- andando: o que treme perto dele treme
	-- respiração presa ao corpo
	if not calado and (not bicho.respira or bicho.respira.fim) then bicho.respira = Som.tocar("ele_respira", { pai = raiz, vel = 0.82, entra = 1.2, laco = true, sempre = true }) end
	if bicho.respira then Som.volume(bicho.respira, calado and 0 or (prende and 1.5 or 1), 0.6) end
	if raiz and estado ~= bicho.estado then
		if (estado == "INVESTIGATE" or estado == "DUTO") and not calado then Som.tocar("ele_rosna", { pai = raiz, vel = 0.8 }) end
		if estado == "SEARCH" and not calado then Som.tocar("ele_estalo", { pai = raiz }) end
		bicho.estado, bicho.prox = estado, agora + (estado == "RASTEJAR" and 0 or rng:NextNumber(4, 9))
	end
	-- na ventilação: a chapa range enquanto ele se arrasta, e ouve-se de longe
	local chapa = raiz ~= nil and m:GetAttribute("Rastro") == true and not calado
	if chapa and bicho.pos and (not bicho.chapa or bicho.chapa.fim) then bicho.chapa = Som.tocar("ele_duto", { pai = raiz, entra = 0.3, sempre = true, legenda = dist < K.CHAPA_LEGENDA and "som_ele_duto" or nil }) end
	if bicho.chapa then
		if chapa then Som.volume(bicho.chapa, bicho.pos and 1 or 0, 0.5) else
			Som.parar(bicho.chapa, 0.8)
			bicho.chapa = nil
		end
	end
	local boca = chapa and m:GetAttribute("Acao") == "boca" -- a mão que tateia
	if boca and not bicho.boca then bicho.prox = agora + 0.4 end
	bicho.boca = boca
	if not calado and agora >= bicho.prox then
		local perto = Estado.meu("EscTipo") ~= nil and dist < 13
		local nome = perto and "ele_respira_perto" or boca and "ele_unhas" or estado == "SEARCH" and "ele_unhas" or estado == "RASTEJAR" and "ele_arrasta" or (estado == "PATROL" or estado == "RETURN" or estado == "INVESTIGATE") and "ele_murmura" or nil
		bicho.prox = agora + (perto and rng:NextNumber(3, 5) or boca and rng:NextNumber(1.2, 2.2) or estado == "SEARCH" and rng:NextNumber(4, 8) or estado == "RASTEJAR" and rng:NextNumber(1.8, 2.8) or rng:NextNumber(13, 28))
		if nome then Som.tocar(nome, { pai = raiz, legenda = perto and "som_perto" or boca and dist < 30 and "som_ele_boca" or estado == "RASTEJAR" and dist < 45 and "som_ele_duto" or nil }) end
	end
	-- música e coração
	local vivo = Estado.vida() == "vivo" or Estado.vida() == "escondido" or Estado.vida() == "caido"
	local caca = estado == "CHASE" and dist < K.CACA_DIST and vivo
	local final = Estado.resumo and Estado.resumo.capitulo and Estado.resumo.capitulo.etapa == "fuga"
	Som.camada("perseguicao_final", caca and final and 1 or 0, 0.3, 3)
	Som.camada("perseguicao", caca and not final and 1 or 0, 0.3, 3)
	local T = K.TENSAO
	local x = estado ~= "OCULTO" and math.clamp((T.LONGE - dist) / (T.LONGE - T.PERTO), 0, 1) or 0
	Som.camada("tensao", (caca or prende or not vivo or x < 0.04) and 0 or x, 2.5, 4)
	local C = K.CORACAO
	local medo = estado ~= "OCULTO" and vivo and (Estado.meu("EscTipo") ~= nil or caca or prende) and math.clamp((C.DIST - dist) / C.DIST, 0, 1) or 0
	if prende then medo = math.max(medo, 0.7) end
	Som.camada("coracao", medo > 0.02 and 0.35 + medo or 0, 0.8, 1.5, C.VEL[1] + (C.VEL[2] - C.VEL[1]) * medo)
	Som.camada("chuvisco", (dist < 15 and vivo and not calado) and 0.5 * (1 - dist / 15) or 0, 0.4, 0.8)
end

------------------------------------------------------------------------------------------------------------------- objetos que soam
local objetos = {} -- modelo -> { peca, som, prox }
local ruidosas = { gerador = true, telefone = true, geladeira_industrial = true, prateleira_louca = true, aparador = true, tanque_vidro = true }
local function objetoNovo(m)
	local peca = m:GetAttribute("Peca")
	if ruidosas[peca] and not (peca == "tanque_vidro" and m:GetAttribute("Estrago")) then objetos[m] = { peca = peca, prox = 0 } end
end
local zumbidos = {}
local function mundo(agora, luzes)
	for m, o in pairs(objetos) do
		if not m.Parent then
			if o.som then Som.parar(o.som, 0.2) end
			objetos[m] = nil
		elseif o.peca == "gerador" then
			local liga = m:GetAttribute("Ventoinha") == true
			if liga and (not o.som or o.som.fim) then o.som = Som.tocar("gerador", { pos = m:GetPivot().Position + V3(0, 3, 0), laco = true, entra = 3, sempre = true }) elseif not liga and o.som then
				Som.parar(o.som, 1.5)
				o.som = nil
			end
		elseif o.peca == "geladeira_industrial" then -- o motor, enquanto o térreo tem luz
			local p, h = m:GetPivot().Position + V3(0, 1, 0), workspace:FindFirstChild("Hotel")
			local liga = h ~= nil and h:GetAttribute("Luz_terreo") == true and (p - workspace.CurrentCamera.CFrame.Position).Magnitude < Sons.geladeira_zumbe.alcance * 1.2
			if liga and (not o.som or o.som.fim) then o.som = Som.tocar("geladeira_zumbe", { pos = p, laco = true, entra = 1, leve = true }) elseif not liga and o.som then
				Som.parar(o.som, 0.8)
				o.som = nil
			end
		elseif o.peca == "prateleira_louca" or o.peca == "aparador" then -- ele passa perto e a louça treme
			local p = m:GetPivot().Position + V3(0, 3.5, 0)
			if agora >= o.prox and bicho.pos and (bicho.pos - p).Magnitude < K.LOUCA.DIST then
				o.prox = agora + rng:NextNumber(K.LOUCA.CADA[1], K.LOUCA.CADA[2])
				Som.tocar("louca", { pos = p, legenda = "som_louca" })
			end
		elseif o.peca == "tanque_vidro" then -- uma bolha grossa de vez em quando
			if agora >= o.prox then
				o.prox = agora + rng:NextNumber(K.TANQUE[1], K.TANQUE[2])
				Som.tocar("tanque_borbulha", { pos = m:GetPivot().Position + V3(0, 5, 0), leve = true })
			end
		elseif m:GetAttribute("Tocando") == true then
			if agora >= o.prox then
				o.prox = agora + 4.2
				o.som = Som.tocar("telefone", { pos = m:GetPivot().Position + V3(0, 1, 0), dur = 2.6, legenda = "som_telefone", sempre = true })
			end
		elseif o.som then
			Som.parar(o.som, 0.05)
			o.som, o.prox = nil, 0
		end
	end
	-- zumbido nas lâmpadas acesas mais próximas
	local cam, t = workspace.CurrentCamera.CFrame.Position, {}
	for _, e in ipairs(luzes or {}) do
		if e.acesa and e.ve and (e.peca == "lampada_tubular" or e.modo == "falha") then
			local d = (e.pos - cam).Magnitude
			if d < Sons.zumbido.alcance then table.insert(t, { d, e }) end
		end
	end
	table.sort(t, function(a, b) return a[1] < b[1] end)
	local fica = {}
	for i = 1, math.min(#t, K.ZUMBIDOS) do fica[t[i][2]] = true end
	for e, h in pairs(zumbidos) do if not fica[e] or h.fim then
		Som.parar(h, 0.3)
		zumbidos[e] = nil
	end end
	for e in pairs(fica) do if not zumbidos[e] then zumbidos[e] = Som.tocar("zumbido", { pos = e.pos, laco = true, entra = 0.4, leve = true }) end end
end

--- som de porta conforme o tipo e quem abriu
function Som.porta(ev)
	if ev.grade then return Som.tocar(ev.quem == "monstro" and "ele_grade_duto" or "grade", { pos = ev.pos, legenda = ev.quem and "som_grade" or nil, sempre = ev.quem ~= nil or nil }) end
	local metal = false
	local h = workspace:FindFirstChild("Hotel")
	local portas = h and h:FindFirstChild("Portas")
	for _, m in ipairs(portas and portas:GetChildren() or {}) do
		if m:IsA("Model") and (m:GetPivot().Position - ev.pos).Magnitude < 6 then
			local p = m:GetAttribute("Peca")
			metal = p == "porta_corta_fogo" or p == "porta_servico" or p == "porta_seguranca"
			break
		end
	end
	local nome = metal and "porta_metal" or ev.quem == "assombro" and "porta_devagar" or ev.quem == "monstro" and (ev.abriu and "porta_abre" or "porta_bate") or ev.devagar and "porta_devagar" or ev.abriu and "porta_abre" or "porta_fecha"
	return Som.tocar(nome, { pos = ev.pos + V3(0, 4, 0), vol = ev.devagar and 0.6 or 1, legenda = ev.quem and "som_porta" or nil })
end

------------------------------------------------------------------------------------------------------------------- quadro
local proxAbafo, proxLento, cansado = 0, 0, nil
function Som.passo(dt, luzes)
	if not grupos.Mestre then return end
	local agora = os.clock()
	local abafa = agora >= proxAbafo
	if abafa then
		proxAbafo = agora + K.PAREDE.CADA
		semGente()
	end
	local n = 0
	for h in pairs(tocando) do
		n = n + 1
		local s = h.som
		if h.espera and s.TimeLength == 0 and agora - h.criado < 8 then h.desde = agora end -- trecho: o tempo só corre depois que o arquivo chegou
		if h.dur and agora - h.desde > h.dur and not h.morre then Som.parar(h, 0.4) end
		if h.leva and h.ponto then h.ponto.WorldPosition = h.leva.de:Lerp(h.leva.ate, math.min(1, (agora - h.desde) / h.leva.s)) end
		if h.ganho ~= h.quer then
			local p = h.taxa * dt
			h.ganho = h.ganho + math.clamp(h.quer - h.ganho, -p, p)
		end
		if abafa and h.em3d and (h.criatura or h.laco or h.dur) then abafar(h) end
		local v = h.vol * h.ganho * (h.atras and K.PAREDE.VOLUME or 1)
		if math.abs(s.Volume - v) > 1e-3 then s.Volume = v end
		if (h.morre and h.ganho <= 0) or s.Parent == nil or (not h.laco and agora - h.desde > 0.6 and (s.TimeLength > 0 and agora - h.desde > s.TimeLength / math.max(0.1, s.PlaybackSpeed) + 0.3 or agora - h.desde > 12)) then acabar(h) end
	end
	quantos = n
	if agora >= proxLento then
		proxLento = agora + 0.1
		if Estado.modo ~= "LOBBY" then
			criatura(agora)
			mundo(agora, luzes)
			local f = Estado.meu("Folego", 100)
			if f < K.FOLEGO and Estado.vida() == "vivo" and (not cansado or cansado.fim) then cansado = Som.tocar("ofegante", { sempre = true, dur = 6 }) end
		end
		ambiente(agora)
	end
end

function Som.iniciar()
	montarGrupos()
	semGente()
	Estado.ouvir("config", volumes)
	CollectionService:GetInstanceAddedSignal("Articulado"):Connect(objetoNovo)
	for _, m in ipairs(CollectionService:GetTagged("Articulado")) do objetoNovo(m) end
	for _, m in ipairs(CollectionService:GetTagged("Soa")) do objetoNovo(m) end
	CollectionService:GetInstanceAddedSignal("Soa"):Connect(objetoNovo)
	-- os que não podem atrasar já ficam na memória
	task.spawn(function()
		local l = {}
		for _, n in ipairs({ "susto_forte", "susto_leve", "ele_grito", "ele_pega", "ele_abre", "ele_estalo", "perseguicao", "porta_abre", "apagao", "megafone" }) do
			for _, id in ipairs(Sons[n].ids) do
				local s = Instance.new("Sound")
				s.SoundId = "rbxassetid://" .. string.format("%.0f", id)
				table.insert(l, s)
			end
		end
		pcall(function() game:GetService("ContentProvider"):PreloadAsync(l) end)
	end)
end
Som._planta = Planta

return Som

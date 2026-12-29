-- LuzesCliente: acende o hotel neste aparelho (Story: FACELESS-SISTEMAS). O servidor diz que circuito tem energia; aqui se escolhe quais
-- lâmpadas perto da câmera têm luz de verdade e sombra (Shared/LuzRegra, conforme a qualidade), o pisca de cada uma e o vidro aceso.
-- Uma luz sem sombra atravessa a parede: por isso só valem as de ambientes à vista (Mundo.ve).
local LC = { acesas = 0, sombras = 0 }
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dados = require(Shared:WaitForChild("LuzDados"))
local Kit = require(Shared:WaitForChild("Kit"))
local Regra = require(Shared:WaitForChild("LuzRegra"))
local Planta = require(Shared:WaitForChild("Planta"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local Mundo = require(script.Parent:WaitForChild("Mundo"))
local Ar = require(script.Parent:WaitForChild("LuzNoAr"))
local V = Config.VISTA

local lista, porParte = {}, {}
local energia, t, proxima = {}, 0, 0

local function entrou(p)
	local d = Dados[p:GetAttribute("Peca") or ""]
	if porParte[p] or not d then return end
	local x = p.Position
	local e = { parte = p, d = d, peca = p:GetAttribute("Peca"), sala = p:GetAttribute("Sala"), circuito = p:GetAttribute("Circuito"), pos = x, alcance = d.alcance or 0, pri = d.pri, sombra = d.sombra == true,
		s = math.abs(x.X * 0.137 + x.Z * 0.731 + x.Y * 0.31) % 7, b = 0, desde = -math.huge, visivel = false, acesa = false, vidro = nil }
	e.modo = d.pisca or (p:GetAttribute("Falha") and "falha") or nil
	if Kit[e.peca] and Kit[e.peca].pivo == "parede" and p.Parent and p.Parent:IsA("Model") then e.frente = p.Parent:GetPivot().LookVector end
	porParte[p] = e
	table.insert(lista, e)
end
local function saiu(p)
	local e = porParte[p]
	if not e then return end
	porParte[p] = nil
	Ar.saiu(e)
	local i = table.find(lista, e)
	if i then table.remove(lista, i) end
end

local function circuitoDaSala(id)
	local a = Planta.montar().porId[id]
	return a and a.luz
end
--- vidro da lâmpada: neon na cor dela, ou vidro apagado
local function vidro(e, k)
	local d, cor = e.d, nil
	if d.circuito == "estado" then cor = e.parte.Parent and e.parte.Parent:GetAttribute("Estado") == 1 and d.cor2 or d.cor else cor = d.vidro or d.cor end
	local passo = math.floor(k * 6 + 0.5)
	local chave = passo * 10 + (cor == d.cor2 and 1 or 0)
	if e.vidro == chave then return end
	e.vidro = chave
	if passo == 0 then
		e.parte.Material, e.parte.Color = Enum.Material.Glass, cor:Lerp(Color3.fromRGB(28, 26, 24), 0.82)
	else
		e.parte.Material, e.parte.Color = Enum.Material.Neon, Color3.new():Lerp(cor, 0.25 + 0.75 * passo / 6)
	end
end

--- refaz a escolha (Config.VISTA.HZ vezes por segundo)
local function escolher()
	local h = workspace:FindFirstChild("Hotel")
	if not h then return end
	for k, v in pairs(h:GetAttributes()) do if k:sub(1, 4) == "Luz_" then energia[k:sub(5)] = v == true end end
	local agora = Estado.agora()
	for _, e in ipairs(lista) do
		local acesa
		if e.peca == "tv_antiga" or e.circuito == "ligada" then acesa = e.parte.Parent ~= nil and e.parte.Parent:GetAttribute("Ligada") == true else
			acesa = Regra.acesa({ circuito = e.circuito, sala = e.sala, de = e.parte:GetAttribute("ApagadaDe"), ate = e.parte:GetAttribute("ApagadaAte"), alarme = e.parte.Parent ~= nil and e.parte.Parent:GetAttribute("Alarme") == true }, energia, agora, circuitoDaSala) == true
		end
		if acesa and not e.acesa then e.desde = t end
		e.acesa = acesa
		e.ve = Mundo.ve(e.sala)
		e.visivel = acesa and e.ve and not e.d.semLuz
	end
	local q = Estado.qualidade()
	local r = Regra.escolher(lista, workspace.CurrentCamera.CFrame.Position, q)
	LC.acesas, LC.sombras = 0, 0
	for i, e in ipairs(lista) do
		e.papel = r[i]
		if r[i] then LC.acesas = LC.acesas + 1 end
		if r[i] == "sombra" then LC.sombras = LC.sombras + 1 end
		e.halo = false
	end
	local h2 = {}
	for _, e in ipairs(lista) do if e.visivel and e.d.halo and e.luz then table.insert(h2, e) end end
	for i in pairs(Regra.escolher(h2, workspace.CurrentCamera.CFrame.Position, { luzes = q.halos, sombras = 0, dist = Config.AR.HALO.DIST })) do h2[i].halo = true end
end
LC.escolher = escolher

--- cada quadro: brilho, pisca e a volta da energia lâmpada por lâmpada
function LC.passo(dt)
	t = t + dt
	if t >= proxima then
		proxima = t + 1 / V.HZ
		escolher()
	end
	local reduzir = Estado.config.reduzir
	local raio = Ar.passo(lista, Estado.agora(), reduzir, Estado.qualidade())
	for _, e in ipairs(lista) do
		if e.ve or e.b > 0 then
			local k = 0
			if e.acesa then
				k = Regra.brilho(e.modo, t, e.s, reduzir)
				local n = t - e.desde - (e.s % 1) * V.ACENDE_ATE -- cada lâmpada volta no seu tempo
				if n < 0 then k = 0 elseif n < 0.35 and not reduzir and e.circuito ~= "sempre" and e.circuito ~= "carro" then k = k * ((n * 9) % 1 < 0.5 and 0.25 or 1) end
			end
			vidro(e, k)
			e.k = k
			local alvo = e.papel and k or 0
			e.b = e.b + (alvo - e.b) * math.min(1, dt * (e.modo and 24 or V.LUZ_SOBE))
			if e.b < 0.01 and alvo == 0 then e.b = 0 end
			local l = e.luz
			if not l and not e.d.semLuz then
				l = e.parte:FindFirstChild("Luz", true)
				e.luz, e.aneis = l, {}
				for i, a in ipairs(l and e.d.aneis or {}) do e.aneis[i] = { luz = l.Parent:FindFirstChild("Anel" .. i), brilho = a.brilho } end
			end
			if l then
				local claro = e.d.ceu and e.ve and raio or 0 -- o relâmpago entra por toda janela à vista
				local liga = e.b > 0.01 or claro > 0.02
				if l.Enabled ~= liga then l.Enabled = liga end
				if e.d.ceu then l.Range = claro > 0.02 and Config.AR.RAIO.ALCANCE or e.d.alcance end
				if liga then
					l.Brightness = e.d.brilho * e.b + claro * Config.AR.RAIO.LUZ
					local s = e.papel == "sombra"
					if l.Shadows ~= s then l.Shadows = s end
				end
				for _, a in ipairs(e.aneis) do
					if a.luz then
						if a.luz.Enabled ~= liga then a.luz.Enabled = liga end
						if liga then a.luz.Brightness = a.brilho * e.b end
					end
				end
			end
		end
	end
end

local nevoa, exposicao = nil, nil
--- névoa e efeitos de tela conforme a qualidade; brilho escolhido pelo jogador
function LC.efeitos()
	local q = Estado.qualidade()
	exposicao = exposicao or Lighting.ExposureCompensation -- a do servidor
	Lighting.ExposureCompensation = exposicao + (Estado.config.brilho - 0.5) * Config.BRILHO
	local at = Lighting:FindFirstChild("Atmosfera")
	if at then
		nevoa = nevoa or at.Density -- a do servidor (o lobby tem menos)
		at.Density = math.min(1, nevoa * q.neblina)
	end
	local br = Lighting:FindFirstChild("Brilho")
	if br then br.Enabled = q.efeitos >= 1 end
	proxima = 0
end

function LC.iniciar()
	CollectionService:GetInstanceAddedSignal("Acende"):Connect(entrou)
	CollectionService:GetInstanceRemovedSignal("Acende"):Connect(saiu)
	for _, p in ipairs(CollectionService:GetTagged("Acende")) do entrou(p) end
	Estado.ouvir("config", LC.efeitos)
	LC.efeitos()
end
LC._lista = lista
LC.Ar = Ar

return LC

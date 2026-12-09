-- Smoke real do Roube um Carro (design/plan-v2.md §0 e G1b), rodado por tools/testar_no_roblox.py numa sessão de Luau
-- Execution (Open Cloud) sobre uma versão SAVED do lugar. Story: ROUBE-V2-G1b.
-- 1. espera até ESPERA_AUTO s o servidor subir sozinho (ServidorPronto) e registra autoRun;
-- 2. se não subiu, chama require(ServerStorage.Modules.Boot).iniciar({ teste = true });
-- 3. confere pelo ServerStorage.Diagnostico: partes > MIN_PARTES, Config.BASES.QUANTIDADE bases, SpawnLocation,
--    remotos criados e ligados, ida e volta do PedirEstado, Diagnostico.erros vazio, nenhum MessageError no log;
-- 4. G5 (Story: ROUBE-V2-G5), loop da v2: cada módulo v2 com "iniciar/X: ok"; remotos Arremesso, Pegar, Barraca,
--    Fusao e Colecao respondem pelo handler REAL (não o stub "nao_implementado"); 50 pontos, 1 poleiro (v3: torre), 7 tapetes;
--    o dono NPC do ponto 1 nasce no chão e, solto na física por ESPERA_FISICA s, fica em pé sobre o piso;
--    arremesso e pegar pela API dos módulos com um jogador INJETADO (tabela com Character de verdade; a sessão de
--    Luau Execution não tem Player real): soltar reserva um ponto, pegar revela a lona e devolve o carroId.
--    O jogador injetado é limpo de forma síncrona (sair) antes do próximo Heartbeat; depois, Diagnostico.erros de novo.
-- Tudo em xpcall com traceback (falha do harness ≠ falha do jogo). Nunca lê Lighting.Technology nem outra
-- propriedade restrita. Imprime "SMOKE_JSON {...}" (o .py grava production/qa/smoke-roblox-<versão>.json).
local AJUSTES = { ESPERA_AUTO = 5, MIN_PARTES = 2000, PONTOS = 50, POLEIROS = 1, TAPETES = 7, ESPERA_DECOR = 40,
	ESPERA_FISICA = 3, ALTURA_HRP = { 1.5, 5 } } -- MIN_PARTES: piso do mapa v2 (~2.315 peças offline); os 3.000 eram da v1
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local SS = game:GetService("ServerStorage")
local R = { ok = false, checks = {}, erros = {}, harness = {}, log = {} }
local function check(nome, cond, detalhe)
	table.insert(R.checks, { nome = nome, ok = cond == true, detalhe = detalhe and tostring(detalhe) or nil })
	print((cond and "ok     " or "FALHOU ") .. nome .. (detalhe and (" (" .. tostring(detalhe) .. ")") or ""))
end
local function seguro(nome, f, ...)
	local ok, a = xpcall(f, debug.traceback, ...)
	if not ok then
		table.insert(R.harness, nome .. ": " .. tostring(a))
		print("HARNESS " .. nome .. ": " .. tostring(a))
	end
	return ok, a
end

seguro("log", function()
	LogService.MessageOut:Connect(function(m, t) if t == Enum.MessageType.MessageError then table.insert(R.log, m) end end)
end)
local t0 = os.clock()
while os.clock() - t0 < AJUSTES.ESPERA_AUTO and workspace:GetAttribute("ServidorPronto") ~= true do task.wait(0.25) end
R.autoRun = workspace:GetAttribute("ServidorPronto") == true
print("autoRun = " .. tostring(R.autoRun) .. " (o Script do lugar " .. (R.autoRun and "rodou sozinho)" or "não rodou; chamando o Boot)"))
if not R.autoRun then
	seguro("Boot.iniciar", function() require(SS.Modules.Boot).iniciar({ teste = true }) end)
end

local okD, D = seguro("Diagnostico", function() return SS:WaitForChild("Diagnostico", 10):Invoke() end)
if okD and D then
	local okC, BASES = seguro("Config", function() return require(game:GetService("ReplicatedStorage").Shared.Config).BASES.QUANTIDADE end)
	check("partes > " .. AJUSTES.MIN_PARTES, D.partes > AJUSTES.MIN_PARTES, D.partes)
	check("bases = " .. tostring(BASES), okC and D.bases == BASES, D.bases)
	check("SpawnLocation presente", D.spawn)
	check("remotos criados", D.remotos > 0, D.remotos)
	check("remotos ligados", D.ligados > 0, D.ligados)
	local okRt, rt = seguro("ida e volta", function() return SS.Diagnostico:Invoke("remoto", "PedirEstado") end)
	check("ida e volta do PedirEstado (servidor)", okRt and rt and rt.ok == true and type(rt.a) == "boolean", rt and tostring(rt.a) .. "/" .. tostring(rt.erro))
	R.diagnostico = { partes = D.partes, bases = D.bases, spawn = D.spawn, remotos = D.remotos, ligados = D.ligados, passos = D.passos }
	for _, e in ipairs(D.erros or {}) do table.insert(R.erros, e) print("ERRO NO BOOT: " .. e) end
	check("Diagnostico.erros vazio", #(D.erros or {}) == 0, #(D.erros or {}))
else
	check("ServerStorage.Diagnostico respondeu", false)
end
-- 4. G5: loop da v2 pela API do servidor
local RECURSOS = require(game:GetService("ReplicatedStorage").Shared.Config).RECURSOS
local V2 = { "Carregar", "Lona", "Arremesso", "Sniper", "Barracas", "Fusao" } -- v3: + VooChave; DonoNPC só com a flag
if RECURSOS.vooChave then table.insert(V2, "VooChave") end
if RECURSOS.donoNPC then table.insert(V2, "DonoNPC") end
local REMOTOS_V2 = { Arremesso = { "iniciar" }, Pegar = { 0 }, Barraca = { "smoke", "smoke" }, Fusao = { "a", "b", "c" }, Colecao = {} }
local STUB = { nao_implementado = true, desligado = true, iniciando = true }
R.v2 = {}
seguro("v2", function()
	local H = require(SS.Modules.Boot).iniciar({ teste = true }) -- idempotente: devolve o boot que já subiu
	local ctx = H.ctx
	local passos = {}
	for _, ps in ipairs(H.diagnostico.passos or {}) do passos[ps] = true end
	for _, m in ipairs(V2) do
		local errosDoModulo = 0
		for _, e in ipairs(H.diagnostico.erros) do if string.find(e, m, 1, true) then errosDoModulo = errosDoModulo + 1 end end
		check("módulo " .. m .. " iniciou", passos["iniciar/" .. m .. ": ok"] == true and errosDoModulo == 0, errosDoModulo)
	end
	for nome, args in pairs(REMOTOS_V2) do
		local rt = SS.Diagnostico:Invoke("remoto", nome, table.unpack(args))
		check("remoto " .. nome .. " ligado ao handler real", rt and rt.ok == true and not STUB[tostring(rt.b)],
			rt and (tostring(rt.a) .. "/" .. tostring(rt.b) .. "/" .. tostring(rt.erro)))
	end
	-- contagens
	local pontos = ctx.arremesso and ctx.arremesso.pontos() or {}
	R.v2.pontos = #pontos
	check("pontos = " .. AJUSTES.PONTOS, #pontos == AJUSTES.PONTOS, #pontos)
	local snipers = workspace:FindFirstChild("Snipers")
	local nS = 0
	for k = 1, 10 do if ctx.sniper and ctx.sniper.de(k) then nS = nS + 1 end end
	R.v2.poleiros = nS
	check("poleiros de sniper = " .. AJUSTES.POLEIROS, nS == AJUSTES.POLEIROS and snipers and #snipers:GetChildren() == nS, nS)
	local nT, t0 = 0, os.clock()
	repeat
		nT = 0
		for _, b in pairs(ctx.mapa and ctx.mapa.barracas or {}) do if b.tapete and b.tapete.Parent then nT = nT + 1 end end
		if nT < AJUSTES.TAPETES then task.wait(0.5) end
	until nT >= AJUSTES.TAPETES or os.clock() - t0 > AJUSTES.ESPERA_DECOR
	R.v2.tapetes = nT
	check("tapetes de barraca = " .. AJUSTES.TAPETES, nT == AJUSTES.TAPETES, nT)

	-- dono NPC do ponto 1: nasce no chão e fica em pé solto na física
	local function chao(pos, ignorar)
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = ignorar
		local hit = workspace:Raycast(pos, Vector3.new(0, -60, 0), rp)
		return hit and (pos.Y - hit.Position.Y) or nil, hit and hit.Instance:GetFullName()
	end
	local p1 = pontos[1]
	local d1 = p1 and ctx.donos and ctx.donos.de(p1.id)
	if not RECURSOS.donoNPC then -- v3 (ROUBE-V3-VOO): dono desligado = nenhum NPC
		check("dono NPC desligado (sem pasta Donos)", workspace:FindFirstChild("Donos") == nil and ctx.donos == nil)
	else
		check("dono criado no ponto 1", d1 ~= nil and d1.model.Parent ~= nil)
	end
	if d1 then
		local ignorar = { d1.model, workspace:FindFirstChild("Lonas") or d1.model }
		local alt0 = chao(d1.hrp.Position, ignorar)
		local hum = d1.hum
		d1.hrp.Anchored = false
		pcall(function() d1.hrp:SetNetworkOwner(nil) end)
		task.wait(AJUSTES.ESPERA_FISICA)
		local pos, up = d1.hrp.Position, d1.hrp.CFrame.UpVector
		local nan = pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z
		local alt, sob = chao(pos, ignorar)
		R.v2.dono = { alturaInicial = alt0, altura = alt, piso = sob, upY = up.Y, y = pos.Y, estado = hum and hum:GetState().Name,
			deslocou = (pos - d1.origem.Position).Magnitude }
		print("dono 1: " .. HttpService:JSONEncode(R.v2.dono))
		check("dono nasce no chão", alt0 ~= nil and alt0 >= AJUSTES.ALTURA_HRP[1] and alt0 <= AJUSTES.ALTURA_HRP[2], alt0)
		check("dono em pé no piso após " .. AJUSTES.ESPERA_FISICA .. " s de física", not nan and alt ~= nil
			and alt >= AJUSTES.ALTURA_HRP[1] and alt <= AJUSTES.ALTURA_HRP[2] and up.Y > 0.8 and hum and hum.Health > 0,
			tostring(alt) .. " / upY " .. tostring(up.Y))
		d1.hrp.Anchored = true
		d1.model:PivotTo(d1.origem)
	end

	-- arremesso + pegar com um jogador injetado (sem Player real na sessão)
	local atrib = {}
	local fake = { Name = "SmokeG5", UserId = -505,
		SetAttribute = function(_, k, v) atrib[k] = v end, GetAttribute = function(_, k) return atrib[k] end }
	local ch = Instance.new("Model")
	ch.Name = "SmokeG5"
	local hp = Instance.new("Part")
	hp.Name, hp.Anchored, hp.CanCollide, hp.Transparency, hp.Size = "HumanoidRootPart", true, false, 1, Vector3.new(2, 2, 1)
	local marca = ctx.mapa.plataforma and ctx.mapa.plataforma.marca
	hp.CFrame = CFrame.new((marca and marca.Position or ctx.mapa.corredor.linha.cf.Position) + Vector3.new(0, 3, 0))
	hp.Parent = ch
	ch.PrimaryPart = hp
	ch.Parent = workspace
	fake.Character = ch
	local dadosReal = ctx.dados
	local dadosFake = { arremessos = 0, stats = {} }
	ctx.dados = setmetatable({ get = function(p) if p == fake then return dadosFake end return dadosReal.get(p) end }, { __index = dadosReal })
	local okT, errT = xpcall(function()
		local LOOP = require(game:GetService("ReplicatedStorage").Shared.Config).LOOP
		local agora = ctx.agora()
		local ok1, r1 = ctx.arremesso.iniciarMedidor(fake, agora)
		check("medidor abre na linha (jogador injetado)", ok1 == true and type(r1) == "table", ok1 and r1.ciclo or r1)
		if not ok1 then return end
		local t = agora + math.min(r1.ciclo * 0.6, LOOP.MEDIDOR_MAX * 0.5)
		local ok2, r2 = ctx.arremesso.soltar(fake, t, t)
		local ponto = ok2 and ctx.arremesso.ponto(r2.pontoId)
		R.v2.arremesso = ok2 and { p = r2.p, d = r2.d, faixa = r2.faixa, pontoId = r2.pontoId } or { motivo = r2 }
		check("soltar reserva um ponto", ok2 == true and ponto ~= nil and ponto.reservadoPor == fake.UserId and ponto.livre == true,
			ok2 and ("ponto " .. r2.pontoId .. " faixa " .. r2.faixa) or r2)
		if not ponto then return end
		hp.CFrame = CFrame.new(ponto.mundo + Vector3.new(0, 3, 0))
		local ok3, r3 = ctx.carregar.pegar(fake, ponto.id, ctx.agora())
		local lona = ctx.lona.de(ponto.id)
		local carroLona = lona and lona:GetAttribute("CarroId")
		local def = ok3 and require(game:GetService("ReplicatedStorage").Shared.CarCatalog).get(r3.carroId)
		R.v2.pegar = ok3 and { carroId = r3.carroId, raridade = r3.raridade, lona = carroLona } or { motivo = r3 }
		check("pegar revela a lona com um carroId do catálogo", ok3 == true and def ~= nil and carroLona == r3.carroId
			and r3.carroId == ponto.carroId and lona:GetAttribute("Revelando") == true, ok3 and r3.carroId or r3)
		check("carro erguido no personagem", ch:FindFirstChild("CarroCarregado") ~= nil)
	end, debug.traceback)
	-- limpeza síncrona (nenhum Heartbeat vê o jogador injetado)
	for _, k in ipairs({ "carregar", "arremesso", "donos", "sniper", "lona" }) do
		if ctx[k] and ctx[k].sair then pcall(ctx[k].sair, fake) end
	end
	ctx.dados = dadosReal
	ch:Destroy()
	if not okT then error(errT, 0) end
	task.wait(1) -- deixa o Heartbeat rodar com o estado limpo
	local D2 = SS.Diagnostico:Invoke()
	for _, e in ipairs(D2.erros or {}) do if not table.find(R.erros, e) then table.insert(R.erros, e) print("ERRO DEPOIS DO LOOP: " .. e) end end
	check("Diagnostico.erros vazio depois do loop", #(D2.erros or {}) == 0, #(D2.erros or {}))
end)
seguro("historico", function()
	for _, e in ipairs(LogService:GetLogHistory()) do
		if e.messageType == Enum.MessageType.MessageError and not table.find(R.log, e.message) then table.insert(R.log, e.message) end
	end
end)
for _, m in ipairs(R.log) do print("ERRO NO LOG: " .. m) end
check("nenhum MessageError no log", #R.log == 0, #R.log)
check("harness sem falha própria", #R.harness == 0, #R.harness)
local falhas = 0
for _, c in ipairs(R.checks) do if not c.ok then falhas += 1 end end
R.ok = falhas == 0
print(R.ok and "SMOKE OK" or ("SMOKE FALHOU: " .. falhas))
local okJ, j = pcall(HttpService.JSONEncode, HttpService, R)
print("SMOKE_JSON " .. (okJ and j or "{}"))
return falhas

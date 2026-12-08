-- Servidor do Roube um Carro: liga tudo (design/plan.md §2 e §4-C). Story: ROUBE-C.
-- Ordem: Remotes -> mapa -> PlayerData/Robux/AntiAbuso -> serviços -> jogadores -> BindToClose -> Heartbeat.
-- Todo o estado anda pelo `ctx` (injeção de dependência; os testes rodam este script e usam o handle devolvido).
-- ctx.rodar(fn, ...) = task.spawn (os testes trocam por chamada direta). Estado ao cliente: no máx. ESTADO_HZ por s.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Modules = game:GetService("ServerStorage").Modules

local Remotes = require(RS.Shared.Remotes)
local Economia = require(RS.Shared.Economia)
local MapBuilder = require(Modules.MapBuilder)
local Boot = require(Modules.Boot)
local RECURSOS = require(RS.Shared.Config).RECURSOS -- v2: esteira, compra e roubo desligados (plan-v2 §2)

local AJUSTES = { ESTADO_HZ = 4, AUTOSAVE = 60, PREFS = { graficos = { "auto", "alto", "medio", "baixo" } } }

local pasta = Remotes.criar(RS)
local mapa = MapBuilder.build(workspace)
-- vitrine da Área Secreta: os carros Secretos parados nos pedestais (só enfeite, sem prompt; a compra é pela UI)
do
	local CarCatalog = require(RS.Shared.CarCatalog)
	local CarBuilder = require(Modules.CarBuilder)
	local lista = CarCatalog.daRaridade[require(RS.Shared.Config).R.secreto] or {}
	local pasta = Instance.new("Folder")
	pasta.Name = "VitrineSecreta"
	for k, cf in ipairs(MapBuilder.pedestaisSecretos(mapa.model)) do
		if lista[k] then pcall(function() CarBuilder.build(lista[k], cf, { ancorado = true }).Parent = pasta end) end
	end
	pasta.Parent = mapa.model:FindFirstChild("AreaSecreta", true) or mapa.model
end
-- Streaming: a esteira fica sempre no cliente; garagens Atomic (GarageBuilder) — compra/roubo nunca pela metade.
pcall(function() mapa.model.Esteira.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)
for _, h in ipairs(mapa.garagens) do pcall(function() h.model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end) end

local function mod(n) return require(Modules[n]) end
local ctx = {
	mapa = mapa, remotos = pasta, rng = Random.new(),
	agora = function() return workspace:GetServerTimeNow() end,
	rodar = function(f, ...) task.spawn(f, ...) end,
	log = nil, -- testes: tabela que recebe { plr, nome, payload } de cada envio
}
local sujos = {}
function ctx.enviar(plr, nome, payload)
	if ctx.log then table.insert(ctx.log, { plr = plr, nome = nome, payload = payload }) end
	pasta[nome]:FireClient(plr, payload)
end
function ctx.todos(nome, payload)
	if ctx.log then table.insert(ctx.log, { nome = nome, payload = payload }) end
	pasta[nome]:FireAllClients(payload)
end
function ctx.aviso(plr, chave, tipo, args) ctx.enviar(plr, "Aviso", { chave = chave, args = args or {}, tipo = tipo or "info" }) end
function ctx.sujo(plr) sujos[plr] = true end

-- serviços ligados (Boot.servicos): os desligados por Config.RECURSOS ficam nil em ctx e não são iniciados
local servicos = Boot.servicos(RECURSOS)
for _, sv in ipairs(servicos) do ctx[sv.chave] = mod(sv.modulo) end
for _, sv in ipairs(servicos) do ctx[sv.chave].iniciar(ctx) end

--- Estado completo do jogador (remoto Estado / PedirEstado; formato em Remotes.EVENTOS.Estado).
function ctx.estado(plr)
	local d = ctx.dados.get(plr)
	if not d then return nil end
	local agora = ctx.agora()
	local nivel = Economia.nivelDeXP(d.xp)
	local carros = {}
	for uid, c in pairs(d.carros) do carros[uid] = { id = c.id, vaga = c.vaga } end
	local e = { dinheiro = d.dinheiro, rendaPorSeg = ctx.renda.porSeg(plr), cofre = math.floor(ctx.renda.cofre(plr)), nivel = nivel,
		xp = d.xp, xpProx = Economia.xpParaNivel(nivel + 1), carros = carros, upgrades = d.upgrades,
		tetoVagas = Economia.tetoVagas(d.upgrades.expansao) }
	if ctx.roubo then for k, v in pairs(ctx.roubo.estado(plr, agora)) do e[k] = v end end
	return e
end

-- ---------------------------------------------------------------- remotos (todos por AntiAbuso)
local F = {
	Comprar = function(plr, id) return ctx.esteira.comprar(plr, id) end,
	ComprarConcessionaria = function(plr, id) return ctx.conc.comprar(plr, id) end,
	ComprarUpgrade = function(plr, tipo, item)
		if (tipo == "portao" and not RECURSOS.travaPortao) or (tipo == "escudo" and not RECURSOS.escudo) then return false, "desligado" end
		return ctx.upgrades.comprar(plr, tipo, item)
	end,
	TrancarPortao = function(plr) return ctx.roubo.trancar(plr) end,
	IniciarRoubo = function(plr, uid) return ctx.roubo.comecar(plr, uid) end,
	Coletar = function(plr) if not ctx.dados.get(plr) then return false, "invalido" end return true, ctx.renda.coletar(plr) end,
	MudarPref = function(plr, chave, valor)
		local d = ctx.dados.get(plr)
		if not d or d.prefs[chave] == nil then return false, "invalido" end
		local ok = type(valor) == type(d.prefs[chave]) and (AJUSTES.PREFS[chave] == nil or table.find(AJUSTES.PREFS[chave], valor) ~= nil)
		if not ok then return false, "invalido" end
		d.prefs[chave] = valor
		if chave == "graficos" then plr:SetAttribute("Graficos", valor) end
		return true
	end,
	PedirEstado = function(plr) local e = ctx.estado(plr) return e ~= nil, e end,
}
-- v2 (stubs do G1.0; o G1b/G2/G3 ligam no Boot)
local function naoImpl() return false, "nao_implementado" end
for _, nome in ipairs({ "Arremesso", "Pegar", "Barraca", "Fusao", "Colecao" }) do F[nome] = naoImpl end
local function desligado() return false, "desligado" end
for nome, fn in pairs(F) do
	if not Remotes.ligado(nome, RECURSOS) then fn = desligado end
	pasta[nome].OnServerInvoke = ctx.anti.envolverFuncao(nome, fn)
end
if Remotes.ligado("SoltarRoubo", RECURSOS) then
	pasta.SoltarRoubo.OnServerEvent:Connect(ctx.anti.envolverEvento("SoltarRoubo", function(plr) ctx.roubo.soltar(plr) end))
	pasta.Golpear.OnServerEvent:Connect(ctx.anti.envolverEvento("Golpear", function(plr, id) ctx.roubo.golpear(plr, id) end))
end

-- ---------------------------------------------------------------- jogadores
local function entrar(plr)
	local d = ctx.dados.carregar(plr)
	if not d then return end
	if not ctx.garagens.atribuir(plr) then
		ctx.dados.soltar(plr)
		plr:Kick("Servidor cheio")
		return
	end
	ctx.garagens.montarTudo(plr)
	ctx.progresso.entrar(plr)
	ctx.renda.entrar(plr, ctx.agora())
	d.ultimaSaida = 0
	plr:SetAttribute("Graficos", d.prefs.graficos)
	plr.CharacterAdded:Connect(function(ch)
		task.defer(function()
			local cf = ctx.garagens.nascimento(plr)
			if cf and ch.Parent then ch:PivotTo(cf) end
		end)
	end)
	ctx.enviar(plr, "Evento", ctx.eventos.payload(ctx.agora()))
	ctx.sujo(plr)
end

local function sair(plr)
	if not ctx.dados.get(plr) then return end
	if ctx.roubo then ctx.roubo.sair(plr) end
	ctx.renda.sair(plr)
	ctx.dados.get(plr).ultimaSaida = os.time()
	ctx.dados.soltar(plr)
	ctx.garagens.liberar(plr)
	ctx.progresso.sair(plr)
	ctx.robux.sair(plr)
	ctx.anti.sair(plr)
	sujos[plr] = nil
end

Players.PlayerAdded:Connect(entrar)
Players.PlayerRemoving:Connect(sair)
for _, p in ipairs(Players:GetPlayers()) do ctx.rodar(entrar, p) end
pcall(function() game:BindToClose(function() ctx.dados.fecharTodos() end) end)

-- ---------------------------------------------------------------- laço
local acEstado, acSave = 0, 0
local function passo(dt: number)
	local agora = ctx.agora()
	ctx.eventos.passo(agora)
	if ctx.conc then ctx.conc.passo(agora) end
	if ctx.esteira then ctx.esteira.passo(agora) end
	if ctx.roubo then ctx.roubo.passo(agora) end
	ctx.renda.passo(agora)
	ctx.garagens.passo(agora)
	ctx.progresso.passo(dt)
	acEstado += dt
	if acEstado >= 1 / AJUSTES.ESTADO_HZ then
		acEstado = 0
		for plr in pairs(sujos) do
			sujos[plr] = nil
			local e = ctx.estado(plr)
			if e then ctx.enviar(plr, "Estado", e) end
		end
	end
	acSave += dt
	if acSave >= AJUSTES.AUTOSAVE then
		acSave = 0
		for _, p in ipairs(Players:GetPlayers()) do ctx.rodar(ctx.dados.salvar, p) end
	end
end
RunService.Heartbeat:Connect(passo)

return { mapa = mapa, garagens = mapa.garagens, ctx = ctx, passo = passo, entrar = entrar, sair = sair, remotos = pasta }

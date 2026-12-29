-- Etapa C (ROUBE-C): esteira — spawn, movimento, etiqueta, contagem, garantia (pity), eventos e ganchos de FX.
-- Montagem comum (etapa C): servidor inteiro (Main.server) com DataStore em memória e relógio MOCK_TIME.
dofile("tests/comum.lua")
STORE = DATASTORE_MEMORIA()
MOCK_DATASTORE = function() return STORE end
MOCK_TIME = 1000
LIGAR_V1() -- módulos da v1 preservados (desligados no jogo v2 por Config.RECURSOS; ROUBE-V2-G1.0)
S = RUNSCRIPT("tests/_lua/ServerScriptService/Main.lua", Instance.new("Script"))
C = S.ctx
C.rodar = function(f, ...) f(...) end
C.log = {}
Config = require(SHARED.Config)
Economia = require(SHARED.Economia)
CarCatalog = require(SHARED.CarCatalog)
function CORPO(plr, pos)
	local ch = Instance.new("Model")
	ch.Name = plr.Name
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.CFrame = CFrame.new(pos or Vector3.new(0, 3, -215))
	hrp.Parent = ch
	local h = Instance.new("Humanoid")
	h.WalkSpeed = 16
	h.Health = 100
	h.Parent = ch
	ch.Parent = workspace
	plr.Character = ch
	return ch
end
function IR(plr, pos) plr.Character.HumanoidRootPart.CFrame = CFrame.new(pos) end
function AVANCAR(seg, dt)
	dt = dt or 0.5
	for _ = 1, math.floor(seg / dt + 0.5) do
		MOCK_TIME = MOCK_TIME + dt
		S.passo(dt)
	end
end
function INV(plr, nome, ...) return S.remotos[nome].OnServerInvoke(plr, ...) end
function ENVIOS(nome, plr)
	local n = 0
	for _, e in ipairs(C.log) do if e.nome == nome and (plr == nil or e.plr == plr) then n = n + 1 end end
	return n
end
function DADOS(plr) return C.dados.get(plr) end
function UIDS(d) local t = {} for uid in pairs(d.carros) do table.insert(t, uid) end return t end
function NCARROS(d) local n = 0 for _ in pairs(d.carros) do n = n + 1 end return n end
function POSCARRO(uid) return C.garagens.carro(uid).model:GetPivot().Position + Vector3.new(0, 1, 0) end
function CASA(plr) return C.garagens.nascimento(plr).Position end
function JOGADOR(id, veterano)
	local p = NOVO_JOGADOR(id, "J" .. id)
	CORPO(p, CASA(p))
	if veterano then DADOS(p).tempoJogo = 1000 end
	return p
end
function MAIS_TEMPO(seg) MOCK_TIME = MOCK_TIME + seg end
-- ---------------------------------------------------------------- fim da montagem comum
local E = C.esteira
local ES = Config.ESTEIRA
local hooks = 0
table.insert(E.aoSurgir, function(u) hooks = hooks + 1 end)
AVANCAR(0.5)
local function n() local k = 0 for _ in pairs(E.unidades()) do k = k + 1 end return k end
check(n() == 1, "primeiro carro no primeiro passo")
local pasta = S.mapa.model.Esteira.Unidades
check(pasta:GetAttribute("ProximoEm") == 1000.5 + ES.INTERVALO, "contagem regressiva até o próximo")
local u
for _, x in pairs(E.unidades()) do u = x end
local p0 = u.model:GetPivot().Position
check(near(p0.Z, 150, 0.01), "nasce em z=+150 e anda para -z")
for _, k in ipairs({ "UnidadeId", "CarroId", "Raridade", "Preco", "Renda", "ExpiraEm", "Vendida", "Fx" }) do
	check(u.model:GetAttribute(k) ~= nil, "atributo " .. k)
end
check(u.model:GetAttribute("ExpiraEm") == 1000.5 + ES.COMPRIMENTO / ES.VELOCIDADE, "ExpiraEm = chegada ao túnel")
local et = u.model.PrimaryPart:FindFirstChild("Etiqueta")
check(et and et:IsA("BillboardGui") and et.Nome and et.Preco and et.Renda and et.Raridade, "etiqueta com nome, preço, renda e raridade")
check(et.Raridade.TextColor3 == (Config.RARIDADES[u.def.raridade].cor2 or Config.RARIDADES[u.def.raridade].cor), "raridade na cor")
local pr = u.model.PrimaryPart:FindFirstChild("Comprar")
check(pr and pr:IsA("ProximityPrompt") and pr.ActionText == "COMPRAR", "prompt COMPRAR")
check(hooks == 1, "gancho aoSurgir")
AVANCAR(3.5)
check(n() == 1, "intervalo de 4 s")
AVANCAR(0.5)
check(n() == 2, "segundo carro aos 4 s")
check(near(u.model:GetPivot().Position.Z, 150 - ES.VELOCIDADE * 4, 0.01), "8 studs/s")
AVANCAR(60)
check(n() <= ES.MAX_UNIDADES and n() >= 9, "máx. 10 unidades vivas (" .. n() .. ")")
check(E.unidades()[u.id] == nil and u.model.Parent == nil, "some no túnel após 300 studs")
-- prompt compra pelo servidor
local A = JOGADOR(1)
local alvo
for _, x in pairs(E.unidades()) do if x.preco <= 250 and (not alvo or x.id < alvo.id) then alvo = x end end
if alvo then
	IR(A, alvo.model:GetPivot().Position)
	PROMPT(alvo.model.PrimaryPart.Comprar, A)
	check(E.unidades()[alvo.id] == nil and NCARROS(DADOS(A)) == 2, "prompt Triggered compra")
end
-- garantia (pity): com o sorteio sempre no mínimo só sai Comum; o 151º é Lendário+
local function limpar() for id, x in pairs(E.unidades()) do x.model:Destroy() E.unidades()[id] = nil end end
local real = C.rng
C.rng = { NextNumber = function() return 0 end, NextInteger = function(_, a) return a end }
limpar()
local semPremio0 = E.semPremio()
local premio, conta = nil, 0
for i = 1, 200 do
	local x = E.spawnar(MOCK_TIME)
	limpar()
	conta = conta + 1
	if x.def.raridade >= Config.PITY.RARIDADE then premio = conta break end
	check(x.def.raridade == 1, "u=0 dá Comum")
end
check(premio == Config.PITY.LIMITE - semPremio0 + 1, "garantia depois de 150 sem Lendário+ (" .. tostring(premio) .. ")")
check(E.semPremio() == 0, "contador zera")
-- eventos mudam as chances
C.rng = Random.new(7)
local function contar(ev)
	C.eventos.forcar(ev)
	local k = 0
	for _ = 1, 3000 do
		local x = E.spawnar(MOCK_TIME)
		if x.def.raridade >= 5 then k = k + 1 end
		limpar()
	end
	return k
end
local base, lend = contar(false), contar("lendarios")
check(lend > base * 1.5, "Veículos Lendários: mais Lendário+ (" .. base .. " -> " .. lend .. ")")
C.eventos.forcar(false)
local lim = 0
for _ = 1, 3000 do local x = E.spawnar(MOCK_TIME) if x.def.raridade == 8 then lim = lim + 1 end limpar() end
check(lim == 0, "Edição Limitada nunca fora de evento")
C.eventos.forcar(nil)
-- Revelacao para raros
C.log = {}
E.spawnar(MOCK_TIME, CarCatalog.get("trovao"))
E.spawnar(MOCK_TIME, CarCatalog.get("bolinha"))
check(ENVIOS("Revelacao") == 1, "Revelacao só para Épico+")
C.rng = real
FIM()

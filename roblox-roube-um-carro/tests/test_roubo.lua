-- Etapa C (ROUBE-C): roubo completo, impedido (toque, golpes, morte, prazo, área, teleporte) e anti-dupe.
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
local A, T = JOGADOR(1, true), JOGADOR(2, true)
local dA, dT = DADOS(A), DADOS(T)
local RB = C.roubo
local function carroDe(d) return UIDS(d)[1] end
local function ocorrencias(uid)
	local k = 0
	for _, s in pairs(STORE.dados) do if s.carros[uid] then k = k + 1 end end
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do local d = DADOS(p) if d and d.carros[uid] then k = k + 1 end end
	return k
end
local function pegar(uid, dono)
	IR(T, POSCARRO(uid))
	local ok, t = INV(T, "IniciarRoubo", uid)
	AVANCAR(t + 0.5)
	return ok, t
end
-- 1. roubo completo
local uid = carroDe(dA)
IR(T, POSCARRO(uid))
C.log = {}
local ok, t = INV(T, "IniciarRoubo", uid)
check(ok and t == 3 + 0.5 * 1 + 0, "tempo segurando 3 + 0,5·r + 0,5·portão (" .. tostring(t) .. ")")
check(ENVIOS("RouboAlerta", A) == 1, "dono recebe RouboAlerta")
check(C.garagens.carro(uid).model:GetAttribute("SendoRoubado") == true, "SendoRoubado")
check(C.renda.porSeg(A) == 0, "carro sendo roubado não rende")
AVANCAR(3)
check(RB.de(T).fase == "segurando", "ainda segurando antes do tempo")
AVANCAR(1)
check(RB.de(T).fase == "carregando", "carregando depois do tempo")
check(T:GetAttribute("Carregando") == uid and T.Character:FindFirstChild("CarroRoubado") ~= nil, "miniatura acima do personagem")
check(T.Character.CarroRoubado.PrimaryPart:FindFirstChildOfClass("WeldConstraint") ~= nil, "soldada no personagem")
check(near(T.Character.Humanoid.WalkSpeed, 16 * 0.7), "70% da velocidade")
check(C.garagens.carro(uid).model.Parent == nil, "some da vaga")
AVANCAR(30)
IR(T, CASA(T))
AVANCAR(0.5)
check(RB.de(T) == nil, "roubo terminou")
check(dA.carros[uid] == nil and dT.carros[uid] ~= nil, "uid passou para o ladrão")
check(STORE.dados["J_1"] and STORE.dados["J_1"].carros[uid] == nil, "vítima salva sem o carro")
check(STORE.dados["J_2"] and STORE.dados["J_2"].carros[uid] ~= nil, "ladrão salvo com o carro")
check(ocorrencias(uid) == 2, "uid só no ladrão (sessão + save)")
check(C.garagens.carro(uid).plr == T, "Model na garagem do ladrão")
check(C.garagens.carro(uid).model:GetAttribute("ChegadaTipo") == "roubo", "carro roubado chega pelo portão (animação do cliente)")
check(C.garagens.carro(uid).model:GetAttribute("ChegadaDe") == C.garagens.de(T).entrada.Position, "roubo: origem = portão do ladrão")
check(near(T.Character.Humanoid.WalkSpeed, 16) and T:GetAttribute("Carregando") == nil, "velocidade volta")
check(dT.stats.roubos == 1 and dT.conquistas.primeiro_roubo, "stats e conquista do ladrão")
AVANCAR(1)
check(dT.carros[uid] ~= nil and ocorrencias(uid) == 2, "transferência só uma vez")
-- a vítima recebe carros para os próximos testes
local function dar(plr, id) return C.garagens.adicionarCarro(plr, id) end
local B = JOGADOR(3, true) -- segunda vítima (A está protegida 45 s)
local dB = DADOS(B)
local function novoRoubo(vit)
	MAIS_TEMPO(25) -- recarga do ladrão
	local dv = DADOS(vit)
	for uidv, c in pairs(dv.carros) do if c.vaga > 1 then dv.carros[uidv] = nil C.garagens.removerModelo(uidv) end end
	local u2 = dar(vit, "pastel")
	local ok2 = pegar(u2)
	check(ok2 and RB.de(T) and RB.de(T).fase == "carregando", "começa a carregar")
	return u2
end
-- 2. teleporte na entrega
local u2 = novoRoubo(B)
IR(T, CASA(T))
AVANCAR(0.5)
check(dB.carros[u2] ~= nil and dT.carros[u2] == nil and RB.de(T) == nil, "teleporte: entrega recusada, carro volta")
check(C.garagens.carro(u2).model.Parent ~= nil and C.garagens.carro(u2).model:GetAttribute("SendoRoubado") == false, "volta para a vaga")
-- 3. prazo
MAIS_TEMPO(130)
u2 = novoRoubo(B)
IR(T, Vector3.new(0, 3, 50))
AVANCAR(61)
check(RB.de(T) == nil and dB.carros[u2] ~= nil, "prazo de 60 s: volta")
-- 4. morreu
MAIS_TEMPO(130)
u2 = novoRoubo(B)
T.Character.Humanoid.Health = 0
AVANCAR(0.5)
check(RB.de(T) == nil and dB.carros[u2] ~= nil, "morreu: volta")
T.Character.Humanoid.Health = 100
-- 5. área proibida
MAIS_TEMPO(130)
u2 = novoRoubo(B)
IR(T, S.mapa.areas.praca.Position)
AVANCAR(0.5)
check(RB.de(T) == nil and dB.carros[u2] ~= nil, "área proibida: volta")
-- 6. toque do dono
MAIS_TEMPO(130)
u2 = novoRoubo(B)
IR(T, Vector3.new(0, 3, 40))
IR(B, Vector3.new(2, 3, 40))
AVANCAR(0.5)
check(RB.de(T) == nil and dB.carros[u2] ~= nil and dB.stats.defesas == 1, "dono encostou: volta e conta defesa")
IR(B, CASA(B))
-- 7. golpes do dono (2)
MAIS_TEMPO(130)
u2 = novoRoubo(B)
IR(T, Vector3.new(0, 3, 40))
IR(B, Vector3.new(7, 3, 40))
FIRE(S.remotos.Golpear.OnServerEvent, B, T.UserId)
check(RB.de(T) ~= nil, "1 golpe do dono não basta")
MAIS_TEMPO(1)
FIRE(S.remotos.Golpear.OnServerEvent, B, T.UserId)
check(RB.de(T) == nil and dB.carros[u2] ~= nil, "2 golpes do dono: volta")
FIRE(S.remotos.Golpear.OnServerEvent, B, "x")
IR(B, CASA(B))
-- 8. soltar durante a barra
MAIS_TEMPO(130)
local u3 = dar(B, "pastel")
IR(T, POSCARRO(u3))
check(INV(T, "IniciarRoubo", u3) == true, "segura")
FIRE(S.remotos.SoltarRoubo.OnServerEvent, T)
check(RB.de(T) == nil and C.garagens.carro(u3).model:GetAttribute("SendoRoubado") == false, "soltar cancela")
check(select(2, INV(T, "IniciarRoubo", u3)) == "recarga", "recarga de 10 s após falha")
-- 9. sair da garagem durante a barra
MAIS_TEMPO(11)
IR(T, POSCARRO(u3))
INV(T, "IniciarRoubo", u3)
IR(T, Vector3.new(0, 3, 0))
AVANCAR(0.5)
check(RB.de(T) == nil, "saiu da garagem segurando: cancela")
-- 10. falha do DataStore na entrega: a vítima fica com o carro
MAIS_TEMPO(130)
u2 = novoRoubo(B)
AVANCAR(30)
IR(T, CASA(T))
STORE.falhar = 1
AVANCAR(0.5)
check(dB.carros[u2] ~= nil and dT.carros[u2] == nil and ocorrencias(u2) == 1, "save da vítima falhou: nada passa (sem dupe)")
check(dB.removidosPendentes[u2] == nil or dB.carros[u2] ~= nil, "uid restaurado na vítima")
-- 11. ladrão sai carregando (dupe por sair)
MAIS_TEMPO(130)
u2 = novoRoubo(B)
SAIR(T)
check(dB.carros[u2] ~= nil and C.garagens.carro(u2).model.Parent ~= nil, "ladrão saiu: carro volta")
check(STORE.dados["J_2"].carros[u2] == nil, "save do ladrão sem o carro")
check(ocorrencias(u2) == 1, "uid em um lugar só")
-- 12. vítima sai enquanto o carro é carregado
T = NOVO_JOGADOR(2, "J2")
CORPO(T, CASA(T))
dT = DADOS(T)
MAIS_TEMPO(130)
u2 = novoRoubo(B)
SAIR(B)
check(RB.de(T) == nil and STORE.dados["J_3"].carros[u2] ~= nil and dT.carros[u2] == nil, "vítima saiu: o carro fica no save dela")
check(T.Character:FindFirstChild("CarroRoubado") == nil, "miniatura removida")
-- 13. garagem do ladrão cheia
B = JOGADOR(3, true)
dB = DADOS(B)
MAIS_TEMPO(130)
for n = 1, dT.upgrades.vagas do if not C.garagens.vagaLivre(T) then break end C.garagens.adicionarCarro(T, "bolinha") end
local u4 = dar(B, "pastel")
IR(T, POSCARRO(u4))
check(select(2, INV(T, "IniciarRoubo", u4)) == "garagem_cheia", "garagem do ladrão cheia: não começa")
check(select(2, INV(T, "IniciarRoubo", 5)) == "invalido", "uid de tipo errado")
check(select(2, INV(T, "IniciarRoubo", "nao-existe")) == "invalido", "uid inexistente")
FIM()

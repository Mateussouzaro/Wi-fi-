-- v3 (Story: ROUBE-V3-VOO): Sniper com UM poleiro (torre no fim do corredor), qualquer faixa no alcance, cobertura.
-- Arrange: ctx falso (carregar falso, raycast injetável: `bloqueio` no caminho até ser excluído pelo filtro).
-- Confere: 1 modelo; mira em qualquer faixa no alcance, nunca fora do corredor nem longe demais; laser 1,5 s e
-- recarga 6 s; linha bloqueada = sem tiro, mira perdida (PerdidaEm), carga zerada, Escondido; ver de novo recomeça a
-- carga do zero; PERDE s escondido larga o alvo; decoração sem colisão não protege, tag "Cobertura" protege.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Sniper = require(MODS.Sniper)
local S = Config.SNIPER

MOCK_TIME = 1000
local bloqueio, tags = nil, {}
local carga, atordoados, tiros = {}, {}, {}
local function filtrado(params, inst)
	for _, f in ipairs(params.FilterDescendantsInstances or {}) do
		if f == inst or inst:IsDescendantOf(f) then return true end
	end
	return false
end
local ctx = { agora = function() return MOCK_TIME end, mapa = { corredor = { cf = CFrame.new() },
	telhados = { { cf = CFrame.new(0, 26, 401), olho = Vector3.new(0, 29, 402), part = nil } } } }
ctx.raycast = function(o, d, params)
	if bloqueio and not filtrado(params, bloqueio) then return { Instance = bloqueio, Position = o + d * 0.5 } end
	return nil
end
ctx.temTag = function(inst, tag) return tags[inst] == tag end
ctx.carregar = {
	carregadores = function() return carga end,
	carregando = function(plr) return carga[plr] end,
	atordoado = function(plr, agora) return (atordoados[plr] or 0) > agora end,
	atordoar = function(plr, seg, emp, agora, por) atordoados[plr] = agora + seg table.insert(tiros, { plr = plr, por = por }) return agora + seg end,
}
Sniper.iniciar(ctx)

local function jogador(id, pos)
	local plr = NOVO_JOGADOR(id, "S" .. id)
	local ch = Instance.new("Model")
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.CFrame = CFrame.new(pos)
	hrp.Parent = ch
	ch.PrimaryPart = hrp
	ch.Parent = workspace
	plr.Character = ch
	return plr, hrp
end
local function tique(dt) MOCK_TIME = MOCK_TIME + (dt or 0.11) Sniper.passo(MOCK_TIME) end
local s = Sniper.de(1)
local m = s.model

check(#workspace.Snipers:GetChildren() == 1 and Sniper.de(2) == nil, "um sniper só (torre única)")

-- fora do corredor / longe demais / não carrega
local a, hrpA = jogador(1, Vector3.new(0, 3, -40))
carga[a] = { pontoId = 1 }
tique()
check(Sniper.alvo(1) == nil, "fora do corredor (base): sem mira")
local olho0 = s.olho
s.olho = Vector3.new(0, 29, 900) -- olho afastado: o corredor fica além do ALCANCE
hrpA.CFrame = CFrame.new(0, 3, 20)
tique()
check(Sniper.alvo(1) == nil and (hrpA.Position - s.olho).Magnitude > S.ALCANCE, "longe demais (> ALCANCE): sem mira")
s.olho = olho0
hrpA.CFrame = CFrame.new(0, 3, -40) -- volta para fora do corredor
check(Sniper.noAlcance(s, Vector3.new(30, 3, 1)) and not Sniper.noAlcance(s, Vector3.new(0, 3, -10)), "torre cobre até a linha (faixa 1); base/praça (Z < 0) fora")
local b = jogador(2, Vector3.new(5, 3, 300))
tique()
check(Sniper.alvo(1) == nil, "quem não carrega não é alvo")

-- qualquer faixa no alcance: mira, laser 1,5 s, tiro, recarga 6 s
for _, z in ipairs({ 5, 100, 250, 390 }) do
	check(Sniper.noAlcance(s, Vector3.new(0, 3, z)), "faixa do Z " .. z .. " no alcance")
end
hrpA.CFrame = CFrame.new(0, 3, 250)
tique()
local mira0 = MOCK_TIME
check(Sniper.alvo(1) == a and m:GetAttribute("MiraEm") == mira0 and m:GetAttribute("AlvoId") == 1, "mira o carregador na faixa 7")
tique(S.LASER - 0.2)
check(#tiros == 0, "antes de 1,5 s não atira")
tique(0.25)
check(#tiros == 1 and tiros[1].por == "sniper" and m:GetAttribute("Acertou") == true, "atira com 1,5 s de laser")
check(near(s.recargaAte, MOCK_TIME + S.RECARGA) and Sniper.alvo(1) == nil, "recarga 6 s")

-- cobertura durante a carga: mira perdida, carga zera, Escondido; volta a ver = carga do zero
atordoados[a] = nil
tique(S.RECARGA + 3.5) -- recarga e imunidade passam
check(Sniper.alvo(1) == a, "mira de novo depois da recarga")
local miraA = m:GetAttribute("MiraEm")
tique(0.8)
local caixa = Instance.new("Part") -- cobertura com colisão
caixa.Name = "Caixote"
caixa.Parent = workspace
bloqueio = caixa
tique()
local perdeu = MOCK_TIME
check(m:GetAttribute("MiraEm") == 0 and m:GetAttribute("PerdidaEm") == perdeu and Sniper.alvo(1) == a, "linha bloqueada: mira perdida e carga zerada")
check(a:GetAttribute("Escondido") == true and Sniper.escondido(a), "carregador escondido (atributo Escondido)")
tique(S.LASER) -- passaria da hora do tiro: não atira atrás da cobertura
check(#tiros == 1, "bloqueado na hora do tiro: sem acerto")
check(Sniper.alvo(1) == nil and m:GetAttribute("AlvoId") == 0, "escondido por PERDE s: larga o alvo")
bloqueio = nil
tique()
check(a:GetAttribute("Escondido") == false and Sniper.alvo(1) == a and m:GetAttribute("MiraEm") == MOCK_TIME and MOCK_TIME > miraA, "visível de novo: nova mira do zero")
local nova = MOCK_TIME
tique(0.5)
bloqueio = caixa
tique()
check(m:GetAttribute("PerdidaEm") == MOCK_TIME, "perde de novo")
bloqueio = nil
tique()
check(m:GetAttribute("MiraEm") == MOCK_TIME and m:GetAttribute("PerdidaEm") == 0, "volta a ver dentro de PERDE: a carga recomeça")
tique(S.LASER - 0.2)
check(#tiros == 1 and MOCK_TIME > nova + S.LASER, "a carga recomeçou: ainda sem tiro depois de 1,5 s da 1ª mira")
tique(0.25)
check(#tiros == 2, "tiro 1,5 s depois de ver de novo")

-- decoração sem colisão não protege; marcada "Cobertura" protege
atordoados[a] = nil
tique(S.RECARGA + 3.5)
local folha = Instance.new("Part")
folha.CanCollide = false
folha.Parent = workspace
bloqueio = folha
check(Sniper.visivel(s, hrpA.Position, a.Character), "decoração sem colisão: o tiro atravessa")
tags[folha] = S.COBERTURA_TAG
check(not Sniper.visivel(s, hrpA.Position, a.Character), "peça marcada Cobertura (mesmo sem colisão) protege")
check(Sniper.visivel(s, hrpA.Position, a.Character) == false and Sniper.bloqueia(caixa) and not Sniper.bloqueia(nil), "Sniper.bloqueia")
bloqueio = nil

-- largar o carro limpa o Escondido
bloqueio = caixa
tique()
check(a:GetAttribute("Escondido") == true, "escondido de novo")
carga[a] = nil
bloqueio = nil
tique()
check(a:GetAttribute("Escondido") == false and Sniper.alvo(1) == nil, "sem carro: não está escondido nem é alvo")
local _ = b
FIM()

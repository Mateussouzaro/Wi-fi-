-- WILD-TEMPO-ECONOMIA: simulador de sessões de pesca (modelo do jogador de design/economia.md §2). Usa as regras REAIS
-- (Shared/Pesca: agenda, rolagem, briga, preço; Shared/Loja: equipamento e sorte; Shared/Tempo + Ambiente: noite/chuva).
-- Sim.sessao(tier, segundos, semente, t0) -> { moedas (líquidas da isca), bruto, isca, peixes, perdidos, classe = {[i] = n} }
-- Sim.progressao(ordem, segundosMax, semente) -> { [id] = minuto em que comprou }
local Config = require(SHARED.Config)
local Pesca = require(SHARED.Pesca)
local Loja = require(SHARED.Loja)
local Amb = require(SHARED.Ambiente)
local Tempo = require(SHARED.Tempo)
local P = Config.PESCA
local Sim = {}

--- Jogador competente no celular (design/economia.md §2): segura carga ~0,9 s (força 0,8), reage em 0,5 s à fisgada,
--- segura PUXAR com a tensão abaixo de LIGA e solta acima de DESLIGA, relança 1 s depois; vende a cada VENDA_CADA
--- peixes (VENDA_S s de ida e volta ao peixeiro).
Sim.JOGADOR = { CARGA = 0.9, FORCA = 0.8, REACAO = 0.5, RELANCE = 1.0, LIGA = 0.5, DESLIGA = 0.66, DT = 0.1,
	VENDA_CADA = 30, VENDA_S = 40 }

--- Tiers (design/economia.md §3): o que está equipado.
Sim.TIERS = {
	inicial = { vara = "vara_bambu", molinete = "molinete_basico" },
	primeiros = { vara = "vara_fibra", molinete = "molinete_rapido", isca = "isca_minhoca" },
	meio = { vara = "vara_carbono", molinete = "molinete_forte", isca = "isca_artificial" },
	topo = { vara = "vara_mestre", molinete = "molinete_pro", isca = "isca_artificial" },
}

local function lcg(semente)
	local s = semente % 2147483647
	if s <= 0 then s = s + 2147483646 end
	return function()
		s = (s * 48271) % 2147483647
		return (s - 1) / 2147483646
	end
end
Sim.rng = lcg

local function equip(t)
	local lj = { equip = { vara = t.vara, molinete = t.molinete, isca = t.isca or "" }, iscas = {} }
	if t.isca then lj.iscas[t.isca] = 1e9 end
	return Loja.equipamento(lj)
end

--- Um lance completo (do aperto do botão até poder lançar de novo). -> segundos, peixe (ou nil), custo da isca
function Sim.lance(eq, rng, t, regiao)
	local J = Sim.JOGADOR
	local dist = math.max(Pesca.distancia(J.FORCA, eq.alcance), P.POUSO + 4)
	local _, espera = Pesca.agenda(rng)
	local s = J.CARGA + Pesca.vooT(dist) + espera + J.REACAO
	local amb = Pesca.ambiente(Tempo.hora(t + s), Amb.chuva(t + s))
	local peixe = Pesca.rolarPeixe(regiao, rng, Loja.modsPeixe(eq, regiao), amb)
	local custo = eq.isca and (eq.isca.preco / eq.isca.pacote) or 0
	local b = Pesca.novaBriga(peixe, dist, { TENSAO = Config.VARA.TENSAO * eq.tensao, RECOLHER = Config.VARA.RECOLHER * eq.recolher })
	local seg = true
	while not b.resultado and b.t < 180 do
		if b.T < J.LIGA then seg = true elseif b.T > J.DESLIGA then seg = false end
		Pesca.passoBriga(b, seg, J.DT, rng)
	end
	s = s + b.t + J.RELANCE
	if b.resultado == "pego" then return s + P.SEGURA_T, peixe, custo end
	return s, nil, custo
end

--- Sessão de `segundos` no tier (nome em Sim.TIERS ou tabela) a partir do tempo do servidor t0.
function Sim.sessao(tier, segundos, semente, t0, regiao)
	local eq = equip(type(tier) == "table" and tier or Sim.TIERS[tier])
	local rng = lcg(semente or 1)
	local J = Sim.JOGADOR
	local r = { moedas = 0, bruto = 0, isca = 0, peixes = 0, perdidos = 0, classe = {} }
	local t, bolsa = 0, 0
	t0 = t0 or 0
	while t < segundos do
		local s, peixe, custo = Sim.lance(eq, rng, t0 + t, regiao or Config.REGIAO_PADRAO)
		t = t + s
		r.isca = r.isca + custo
		if peixe then
			r.peixes = r.peixes + 1
			r.bruto = r.bruto + Pesca.preco(peixe)
			r.classe[peixe.raridade] = (r.classe[peixe.raridade] or 0) + 1
			bolsa = bolsa + 1
			if bolsa >= J.VENDA_CADA then bolsa = 0 t = t + J.VENDA_S end
		else
			r.perdidos = r.perdidos + 1
		end
	end
	r.moedas = r.bruto - r.isca
	r.porMin = r.moedas / (segundos / 60)
	return r
end

--- Progressão: começa no inicial e compra os itens de `ordem` ({ {cat, id} }) assim que tem as moedas; o equipamento
--- melhora na hora (iscas: a melhor que já comprou é a equipada e repõe sozinha). -> { [id] = minuto }, moedas
function Sim.progressao(ordem, segundosMax, semente, t0)
	local rng = lcg(semente or 1)
	local cfg = { vara = "vara_bambu", molinete = "molinete_basico" }
	local eq = equip(cfg)
	local quando, moedas, t, i = {}, 0, 0, 1
	t0 = t0 or 0
	while t < segundosMax and ordem[i] do
		local s, peixe, custo = Sim.lance(eq, rng, t0 + t, Config.REGIAO_PADRAO)
		t = t + s
		moedas = moedas + (peixe and Pesca.preco(peixe) or 0) - custo
		while ordem[i] do
			local cat, id = ordem[i][1], ordem[i][2]
			local it = Loja.item(cat, id)
			local preco = it.preco or 0
			if moedas < preco then break end
			moedas = moedas - preco
			quando[id] = t / 60
			if cat == "varas" then cfg.vara = id elseif cat == "molinetes" then cfg.molinete = id elseif cat == "iscas" then cfg.isca = id end
			eq = equip(cfg)
			i = i + 1
		end
	end
	return quando, moedas
end

return Sim

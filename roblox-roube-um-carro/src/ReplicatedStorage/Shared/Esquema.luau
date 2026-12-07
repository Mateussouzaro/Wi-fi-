-- CONTRATO CONGELADO (etapa A): esquema do save do jogador. PlayerData (etapa C) guarda exatamente isto.
-- Mudança de campo depois da etapa A: pedir ao Diretor Técnico e subir VERSAO com migração em Esquema.migrar.
--
-- carros[uid] = { id = carroId do catálogo, vaga = 1..20 }      uid = GUID (HttpService:GenerateGUID(false))
-- Roubo (anti-dupe): tira o uid da vítima -> salva a vítima -> só então o uid entra no save do ladrão.
-- removidosPendentes[uid] = true: uids tirados mas ainda não confirmados no save (PlayerData limpa ao salvar).
local Esquema = {}

Esquema.VERSAO = 1

local PADRAO = {
	versao = 1,
	dinheiro = 0, -- Config.ECONOMIA.DINHEIRO_INICIAL é dado na primeira entrada (presenteDado)
	presenteDado = false, -- 250 + Bolinha já entregues
	carros = {}, -- [uid] = { id, vaga }
	upgrades = { vagas = 6, expansao = 0, portao = 0, bonusRenda = 0, iluminacao = 0, decoracao = {} },
	xp = 0,
	conquistas = {}, -- [conquistaId] = true
	stats = { compras = 0, roubos = 0, defesas = 0, rendaAcumulada = 0, carrosVistos = {} },
	tempoJogo = 0, -- s de jogo no total (proteção de novato, conta nova)
	perdeuNovato = false, -- roubou alguém: a proteção de novato acaba
	ultimaSaida = 0, -- os.time() ao sair (renda offline)
	escudoRecargaAte = 0,
	recibos = {}, -- [PurchaseId] = true (livro de recibos Robux)
	removidosPendentes = {},
	historico = {}, -- últimas compras { id, preco, t }
	prefs = { graficos = "auto", musica = true, sons = true },
}

local function copia(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = copia(x) end
	return t
end

--- Save novo (cópia profunda do padrão).
function Esquema.novo()
	return copia(PADRAO)
end

--- Completa um save antigo/parcial com os campos que faltam (não apaga nada). Devolve o próprio save.
function Esquema.migrar(dados)
	if type(dados) ~= "table" then return Esquema.novo() end
	local function completar(d, p)
		for k, v in pairs(p) do
			if d[k] == nil then
				d[k] = copia(v)
			elseif type(v) == "table" and type(d[k]) == "table" and next(v) ~= nil then
				completar(d[k], v)
			end
		end
	end
	completar(dados, PADRAO)
	dados.versao = Esquema.VERSAO
	return dados
end

return Esquema

-- CONTRATO CONGELADO (etapa A; v2 no G1.0): esquema do save do jogador. PlayerData guarda exatamente isto.
-- Mudança de campo: pedir ao Diretor Técnico e subir VERSAO com migração em Esquema.migrar.
--
-- carros[uid] = { id = carroId do catálogo, vaga = 1..20 }      uid = GUID (HttpService:GenerateGUID(false))
-- Fusão (v2, anti-dupe): os 3 uids saem e o novo entra no MESMO UpdateAsync (Fusao.luau).
-- removidosPendentes[uid] = true: uids tirados mas ainda não confirmados no save (PlayerData limpa ao salvar).
--
-- v1 → v2 (Esquema.migrar): mantém dinheiro, carros, vagas, upgrades (portão/escudo ficam guardados, desligados por
-- Config.RECURSOS), bônus, xp, conquistas, stats, recibos e prefs; ganha colecao (semeada com os carros que o jogador
-- já tem), rastros, rastroAtivo, pinturas, boostsAte, arremessos e os stats novos. Nada é apagado.
local Config = require(script.Parent.Config)

local Esquema = {}

Esquema.VERSAO = 2

local PADRAO = {
	versao = 2,
	dinheiro = 0, -- Config.ECONOMIA.DINHEIRO_INICIAL é dado na primeira entrada (presenteDado)
	presenteDado = false, -- 250 + Bolinha já entregues
	carros = {}, -- [uid] = { id, vaga }
	upgrades = { vagas = Config.BASES.VAGAS_INICIAIS, expansao = 0, portao = 0, bonusRenda = 0, iluminacao = 0, decoracao = {} },
	xp = 0,
	conquistas = {}, -- [conquistaId] = true
	stats = {
		compras = 0, roubos = 0, defesas = 0, rendaAcumulada = 0, carrosVistos = {},
		-- v2
		entregas = 0, fusoes = 0, vendas = 0, pegoPeloDono = 0, atingidoSniper = 0, perfeitos = 0,
	},
	tempoJogo = 0, -- s de jogo no total
	perdeuNovato = false, -- v1 (roubo entre jogadores, desligado)
	ultimaSaida = 0, -- os.time() ao sair (renda offline)
	escudoRecargaAte = 0, -- v1 (escudo, desligado)
	recibos = {}, -- [PurchaseId] = true (livro de recibos Robux)
	removidosPendentes = {},
	historico = {}, -- últimas compras { id, preco, t }
	prefs = { graficos = "auto", musica = true, sons = true },
	-- v2
	colecao = {}, -- [carroId] = true: entrou na coleção (entregue ou fundido)
	insignias = {}, -- [raridadeIndice] = true: raridade completa (bônus Config.COLECAO)
	rastros = {}, -- [rastroId] = true (comprados)
	rastroAtivo = "", -- "" = nenhum
	pinturas = {}, -- [alvo ("cerca"|"vagas")] = pinturaId
	boostsAte = {}, -- [boostId] = os.time() de expiração (Config.BOOSTS)
	arremessos = 0, -- total (tutorial: Config.ARREMESSO.TUTORIAL_ARREMESSOS primeiros)
	-- G3 (campo novo, completado por Esquema.migrar em saves antigos)
	passesAplicados = {}, -- [chave de Config.LOJA_ROBUX] = true: efeito permanente do passe já dado (ex.: vagas_vip)
}

local function copia(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = copia(x) end
	return t
end

local function completar(d, p)
	for k, v in pairs(p) do
		if d[k] == nil then
			d[k] = copia(v)
		elseif type(v) == "table" and type(d[k]) == "table" and next(v) ~= nil then
			completar(d[k], v)
		end
	end
end

--- Save novo (cópia profunda do padrão).
function Esquema.novo()
	return copia(PADRAO)
end

--- v1 → v2: semeia a coleção com os modelos que o jogador já tem. Não apaga nem altera campos da v1.
local function v1paraV2(d)
	d.colecao = type(d.colecao) == "table" and d.colecao or {}
	if type(d.carros) == "table" then
		for _, c in pairs(d.carros) do
			if type(c) == "table" and type(c.id) == "string" then d.colecao[c.id] = true end
		end
	end
end

--- Completa um save antigo/parcial com os campos que faltam e aplica as migrações de versão (não apaga nada).
--- Devolve o próprio save (ou um novo se `dados` não for tabela).
function Esquema.migrar(dados)
	if type(dados) ~= "table" then return Esquema.novo() end
	local de = tonumber(dados.versao) or 1
	if de < 2 then v1paraV2(dados) end
	completar(dados, PADRAO)
	dados.versao = Esquema.VERSAO
	return dados
end

return Esquema

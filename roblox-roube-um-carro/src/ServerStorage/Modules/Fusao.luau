-- Fusão (v2; design/brief-v2.md §4 "Fusão", design/plan-v2.md §2 e §4 "G3"). Story: ROUBE-V2-G3.
-- 3 carros da MESMA raridade r (da base do jogador) -> 1 carro sorteado da raridade r+1 (até Secreto; Limitada não se
-- funde nem sai de fusão: Economia.fusaoResultado). Taxa = Economia.taxaFusao(r+1). Sempre dá certo.
-- Anti-dupe / save atômico: a taxa sai, os 3 uids saem e o novo entra no save em memória e um único
-- PlayerData.salvar (um UpdateAsync) grava tudo. Se o DataStore falhar, tudo é desfeito (nada muda) e o remoto
-- responde (false, "falha_save"). Só depois do save os Models da base mudam. Uma fusão por vez por jogador.
-- Remoto Fusao(uid1, uid2, uid3), ligado aqui por AntiAbuso (o Boot do G2 pode usar Fusao.REMOTOS).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economia = require(RS.Shared.Economia)
local CarCatalog = require(RS.Shared.CarCatalog)

local Fusao = {}
local ctx = nil
local ocupado = {}

--- Confere os 3 uids sem mudar nada. -> ok, motivo | { r, rNovo, taxa }
function Fusao.validar(plr, uids)
	local d = ctx.dados.get(plr)
	if not d or type(uids) ~= "table" or #uids ~= Config.FUSAO.ENTRADA then return false, "invalido" end
	local vistos, r = {}, nil
	for _, uid in ipairs(uids) do
		if type(uid) ~= "string" or vistos[uid] then return false, "invalido" end
		vistos[uid] = true
		local c = d.carros[uid]
		if not c then return false, "nao_e_seu" end
		local reg = ctx.garagens and ctx.garagens.carro(uid)
		if reg and reg.model:GetAttribute("SendoRoubado") then return false, "carro_ocupado" end
		local def = CarCatalog.porId[c.id]
		if not def then return false, "invalido" end
		if r and def.raridade ~= r then return false, "raridade_diferente" end
		r = def.raridade
	end
	local rNovo = Economia.fusaoResultado(r)
	if not rNovo then return false, "nao_funde" end
	local taxa = Economia.taxaFusao(rNovo)
	if d.dinheiro < taxa then return false, "sem_dinheiro" end
	return true, { r = r, rNovo = rNovo, taxa = taxa }
end

--- Funde. -> ok, motivo | { uid, carroId, raridade, taxa }
function Fusao.fundir(plr, uids)
	if not ctx then return false, "invalido" end
	local d = ctx.dados.get(plr)
	if not d then return false, "invalido" end
	if ocupado[plr] then return false, "recarga" end
	if ctx.barracas and not ctx.barracas.perto(plr, "fusao") then return false, "longe_barraca" end
	local ok, info = Fusao.validar(plr, uids)
	if not ok then return false, info end
	local defNovo = Economia.sortearCarro(info.rNovo, nil, ctx.rng:NextNumber())
	ocupado[plr] = true
	-- 1. o save em memória muda de uma vez
	local vaga = d.carros[uids[1]].vaga
	ctx.dados.gastar(plr, info.taxa)
	local tirados = {}
	for i, uid in ipairs(uids) do tirados[i] = ctx.dados.tirarCarro(plr, uid) end
	local novo = ctx.dados.addCarro(plr, defNovo.id, vaga)
	-- 2. um único save; falhou = desfaz tudo
	local salvou = novo ~= nil
	if salvou and ctx.dados.podeSalvar(plr) then salvou = ctx.dados.salvar(plr) end
	if not salvou then
		if novo then d.carros[novo] = nil d.removidosPendentes[novo] = nil end
		for i, uid in ipairs(uids) do
			d.carros[uid] = tirados[i]
			d.removidosPendentes[uid] = nil
		end
		ctx.dados.addDinheiro(plr, info.taxa)
		ocupado[plr] = nil
		return false, "falha_save"
	end
	-- 3. mundo, coleção, XP
	if ctx.garagens then
		for _, uid in ipairs(uids) do ctx.garagens.removerModelo(uid) end
		local m = ctx.garagens.colocar(plr, novo)
		if m then m:SetAttribute("FusaoEm", ctx.agora()) end
	end
	d.stats.fusoes = (d.stats.fusoes or 0) + 1
	if ctx.progresso then ctx.progresso.xp(plr, Economia.xpDe("fusao")) end
	if ctx.barracas then ctx.barracas.colecionar(plr, defNovo.id) end
	ctx.sujo(plr)
	ocupado[plr] = nil
	return true, { uid = novo, carroId = defNovo.id, raridade = info.rNovo, taxa = info.taxa }
end

--- Passo do laço: nada (a fusão é instantânea).
function Fusao.passo(_agora: number) end

--- O jogador saiu: limpa o estado dele.
function Fusao.sair(plr) ocupado[plr] = nil end

Fusao.REMOTOS = {
	Fusao = function(plr, a, b, c) return Fusao.fundir(plr, { a, b, c }) end,
}

--- Guarda o ctx e liga o remoto Fusao (por AntiAbuso).
function Fusao.iniciar(c)
	ctx = c
	local pasta = c.remotos
	if pasta and c.anti then
		for nome, fn in pairs(Fusao.REMOTOS) do
			local r = pasta:FindFirstChild(nome)
			if c.ligarRemoto then c.ligarRemoto(nome, fn) -- Boot (G5): o Diagnostico vê o handler real
			elseif r then r.OnServerInvoke = c.anti.envolverFuncao(nome, fn) end
		end
	end
end

return Fusao

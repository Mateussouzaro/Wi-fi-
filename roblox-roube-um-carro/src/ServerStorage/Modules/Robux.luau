-- Produtos Robux (design/plan.md §3; adaptado de roblox-porto-solaris-novo Robux.luau). Story: ROUBE-C.
-- ProcessReceipt com livro de recibos no save (recibos[PurchaseId]): entrega uma vez e só devolve PurchaseGranted
-- depois de salvo. Sem save possível (dados temporários) = NotProcessedYet (o Roblox tenta de novo).
-- Produtos (Ids.produtos): dinheiro_dobro = renda ×2 por 15 min; escudo = escudo de 120 s; vaga_vip = +1 vaga
-- (sobe a expansão se precisar). Ids 0 = produto ainda não criado (nada a vender).
-- v2 (G3, Story: ROUBE-V2-G3): o escudo NÃO é entregue com Config.RECURSOS.escudo = false (roubo desligado);
-- produto pacote_dinheiro = max(LOJA.PACOTE_DINHEIRO_MIN, ROBUX_V2.PACOTE_DINHEIRO_R × renda/s); dinheiro_dobro dura
-- ROBUX_V2.RENDA2X_PRODUTO s. Passes (Ids.passes; Config.LOJA_ROBUX): vagas_vip (+ROBUX_V2.VAGAS_VIP vagas, uma vez,
-- passesAplicados no save), ima_eterno (ímã sempre ligado, Barracas.ativo), chave_de_ouro (atributo ChaveOuro).
-- multRenda = max(produto ×2, bônus Renda ×2 da barraca) × (1 + bônus da coleção): é por aqui que a renda os recebe.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local Economia = require(RS.Shared.Economia)
local Ids = require(RS.Shared.Ids)

local Robux = {}
Robux.AJUSTES = { DOBRO_DURACAO = Config.ROBUX_V2.RENDA2X_PRODUTO, MULT_DOBRO = 2 }

local ctx
local dobroAte = {}
local passes = {} -- [plr] = { [chave] = true }

function Robux.iniciar(c)
	ctx = c
	pcall(function() game:GetService("MarketplaceService").ProcessReceipt = Robux.processarRecibo end)
	pcall(function()
		game:GetService("MarketplaceService").PromptGamePassPurchaseFinished:Connect(function(plr, _id, comprou)
			if comprou then Robux.conferirPasses(plr) end
		end)
	end)
end

function Robux.multRenda(plr): number
	local m = (dobroAte[plr] or 0) > ctx.agora() and Robux.AJUSTES.MULT_DOBRO or 1
	local b = ctx.buffs
	if b then m = math.max(m, b.multRenda(plr)) * (1 + b.bonusColecao(plr)) end
	return m
end

--- O jogador tem o passe `chave` (Config.LOJA_ROBUX)? Só lê o cache (Robux.conferirPasses consulta o Roblox).
function Robux.temPasse(plr, chave: string): boolean
	return (passes[plr] or {})[chave] == true
end

local function darVagas(d, n)
	local up = d.upgrades
	up.vagas = math.min(Config.UPGRADES.VAGAS_MAX, up.vagas + n)
	while Economia.tetoVagas(up.expansao) < up.vagas and up.expansao < #Config.UPGRADES.EXPANSAO do up.expansao = up.expansao + 1 end
end

--- Consulta os passes (UserOwnsGamePassAsync; id 0 = passe ainda não criado) e aplica o efeito permanente uma vez.
function Robux.conferirPasses(plr)
	local d = ctx.dados.get(plr)
	if not d then return end
	local t = passes[plr] or {}
	passes[plr] = t
	for _, it in ipairs(Config.LOJA_ROBUX) do
		local id = it.tipo == "passe" and (Ids.passes or {})[it.chave] or 0
		if type(id) == "number" and id > 0 and not t[it.chave] then
			local ok, tem = pcall(function() return game:GetService("MarketplaceService"):UserOwnsGamePassAsync(plr.UserId, id) end)
			if ok and tem then t[it.chave] = true end
		end
	end
	if t.vagas_vip and not d.passesAplicados.vagas_vip then
		d.passesAplicados.vagas_vip = true
		darVagas(d, Config.ROBUX_V2.VAGAS_VIP)
		if ctx.garagens then ctx.garagens.aplicarUpgrades(plr) end
	end
	ctx.sujo(plr)
end

local function chaveDe(productId)
	for k, id in pairs(Ids.produtos) do
		if id ~= 0 and id == productId then return k end
	end
	return nil
end

--- Aplica o efeito do produto (sem salvar). Devolve true se a chave existe.
function Robux.aplicar(plr, chave: string): boolean
	local d = ctx.dados.get(plr)
	if not d then return false end
	local agora = ctx.agora()
	if chave == "dinheiro_dobro" then
		dobroAte[plr] = math.max(agora, dobroAte[plr] or 0) + Robux.AJUSTES.DOBRO_DURACAO
	elseif chave == "escudo" then
		if not (Config.RECURSOS.escudo and ctx.roubo) then return false end -- v2: escudo desligado
		ctx.roubo.darEscudo(plr, agora + Config.UPGRADES.ESCUDO_DURACAO)
	elseif chave == "pacote_dinheiro" then
		local R = ctx.renda and ctx.renda.porSeg(plr) or 0
		ctx.dados.addDinheiro(plr, math.max(Config.LOJA.PACOTE_DINHEIRO_MIN, Config.ROBUX_V2.PACOTE_DINHEIRO_R * R))
	elseif chave == "vaga_vip" then
		local up = d.upgrades
		if up.vagas < Config.UPGRADES.VAGAS_MAX then
			up.vagas += 1
			while Economia.tetoVagas(up.expansao) < up.vagas do up.expansao = up.expansao + 1 end
			ctx.garagens.aplicarUpgrades(plr)
		end
	else
		return false
	end
	ctx.sujo(plr)
	return true
end

--- MarketplaceService.ProcessReceipt.
function Robux.processarRecibo(info)
	local D = Enum.ProductPurchaseDecision
	local plr = Players:GetPlayerByUserId(info.PlayerId)
	if not plr or not ctx.dados.podeSalvar(plr) then return D.NotProcessedYet end
	local d = ctx.dados.get(plr)
	if d.recibos[info.PurchaseId] then return D.PurchaseGranted end
	local chave = chaveDe(info.ProductId)
	if not chave then return D.NotProcessedYet end
	if not Robux.aplicar(plr, chave) then return D.NotProcessedYet end
	d.recibos[info.PurchaseId] = true
	if ctx.dados.salvar(plr) then return D.PurchaseGranted end
	return D.NotProcessedYet -- o recibo fica na sessão: a nova tentativa nesta sessão não dá de novo
end

function Robux.sair(plr) dobroAte[plr] = nil passes[plr] = nil end

return Robux

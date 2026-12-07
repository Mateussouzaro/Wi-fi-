-- Produtos Robux (design/plan.md §3; adaptado de roblox-porto-solaris-novo Robux.luau). Story: ROUBE-C.
-- ProcessReceipt com livro de recibos no save (recibos[PurchaseId]): entrega uma vez e só devolve PurchaseGranted
-- depois de salvo. Sem save possível (dados temporários) = NotProcessedYet (o Roblox tenta de novo).
-- Produtos (Ids.produtos): dinheiro_dobro = renda ×2 por 15 min; escudo = escudo de 120 s; vaga_vip = +1 vaga
-- (sobe a expansão se precisar). Ids 0 = produto ainda não criado (nada a vender).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local Economia = require(RS.Shared.Economia)
local Ids = require(RS.Shared.Ids)

local Robux = {}
Robux.AJUSTES = { DOBRO_DURACAO = 900, MULT_DOBRO = 2 }

local ctx
local dobroAte = {}

function Robux.iniciar(c)
	ctx = c
	pcall(function() game:GetService("MarketplaceService").ProcessReceipt = Robux.processarRecibo end)
end

function Robux.multRenda(plr): number
	return (dobroAte[plr] or 0) > ctx.agora() and Robux.AJUSTES.MULT_DOBRO or 1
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
		ctx.roubo.darEscudo(plr, agora + Config.UPGRADES.ESCUDO_DURACAO)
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
	Robux.aplicar(plr, chave)
	d.recibos[info.PurchaseId] = true
	if ctx.dados.salvar(plr) then return D.PurchaseGranted end
	return D.NotProcessedYet -- o recibo fica na sessão: a nova tentativa nesta sessão não dá de novo
end

function Robux.sair(plr) dobroAte[plr] = nil end

return Robux

-- Barracas (v2, plan-v2 §2): tapetes da praça, compras, buffs com expiração (ctx.buffs:ativo(plr, id)), lanches, rastros, pinturas/decoração.
-- STUB do G1.0: API congelada; o miolo é do G3 (plan-v2 §3). Funções devolvem (false, "nao_implementado") ou vazio.
-- Serviço: Barracas.iniciar(ctx) é chamado pelo boot (Boot.SERVICOS) com o ctx do servidor (injeção de dependência).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

local Barracas = {}
local ctx = nil -- luacheck: ignore

--- Guarda o ctx do servidor. Não liga nada no stub.
function Barracas.iniciar(c)
	ctx = c
end

--- Passo do laço (Heartbeat). Stub: nada.
function Barracas.passo(agora: number) end

--- O jogador saiu: limpa o estado dele.
function Barracas.sair(plr) end

--- Remoto Barraca(barracaId, itemId, extra?). -> ok, motivo|valor
function Barracas.comprar(plr, barracaId: string, itemId: string, extra: string?)
	return false, "nao_implementado"
end

--- Vende um carro (uid da base, ou "carregado"). -> ok, motivo|valor (Economia.venda)
function Barracas.vender(plr, uid: string)
	return false, "nao_implementado"
end

--- O bônus/lanche `id` está ativo para plr agora?
function Barracas.ativo(plr, id: string, agora: number): boolean
	return false
end

return Barracas

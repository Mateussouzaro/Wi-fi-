-- Fusao (v2, plan-v2 §2): 3 → 1 com uid novo; save único (os 3 saem e o novo entra no mesmo UpdateAsync).
-- STUB do G1.0: API congelada; o miolo é do G3 (plan-v2 §3). Funções devolvem (false, "nao_implementado") ou vazio.
-- Serviço: Fusao.iniciar(ctx) é chamado pelo boot (Boot.SERVICOS) com o ctx do servidor (injeção de dependência).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

local Fusao = {}
local ctx = nil -- luacheck: ignore

--- Guarda o ctx do servidor. Não liga nada no stub.
function Fusao.iniciar(c)
	ctx = c
end

--- Passo do laço (Heartbeat). Stub: nada.
function Fusao.passo(agora: number) end

--- O jogador saiu: limpa o estado dele.
function Fusao.sair(plr) end

--- Remoto Fusao(uid1, uid2, uid3): mesma raridade, Economia.fusaoResultado, taxa Economia.taxaFusao, save atômico.
--- -> ok, motivo|{ uid, carroId }
function Fusao.fundir(plr, uids)
	return false, "nao_implementado"
end

return Fusao

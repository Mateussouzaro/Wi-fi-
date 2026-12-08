-- Lona (v2, plan-v2 §2): lona por tier e sequência de revelação (atributos Revelando/RevelaEm/Raridade; a animação é do cliente).
-- STUB do G1.0: API congelada; o miolo é do G2 (plan-v2 §3). Funções devolvem (false, "nao_implementado") ou vazio.
-- Serviço: Lona.iniciar(ctx) é chamado pelo boot (Boot.SERVICOS) com o ctx do servidor (injeção de dependência).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

local Lona = {}
local ctx = nil -- luacheck: ignore

--- Guarda o ctx do servidor. Não liga nada no stub.
function Lona.iniciar(c)
	ctx = c
end

--- Passo do laço (Heartbeat). Stub: nada.
function Lona.passo(agora: number) end

--- O jogador saiu: limpa o estado dele.
function Lona.sair(plr) end

--- Cobre o carro do ponto com a lona da raridade r (cor = Shared/Faixas.corLona(r)). -> Model da lona
function Lona.cobrir(ponto, r: number)
	return nil
end

--- Começa a revelação (Config.LONA.REVELACAO s). -> revelaEm (tempo do servidor) ou nil
function Lona.revelar(ponto, agora: number): number?
	return nil
end

return Lona

-- Sniper (v2, plan-v2 §2): 3 poleiros; alvo = carregador no alcance com linha de visão; atributo MiraEm; tiro = raycast; atordoar + empurrão.
-- STUB do G1.0: API congelada; o miolo é do G2 (plan-v2 §3). Funções devolvem (false, "nao_implementado") ou vazio.
-- Serviço: Sniper.iniciar(ctx) é chamado pelo boot (Boot.SERVICOS) com o ctx do servidor (injeção de dependência).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

local Sniper = {}
local ctx = nil -- luacheck: ignore

--- Guarda o ctx do servidor. Não liga nada no stub.
function Sniper.iniciar(c)
	ctx = c
end

--- Passo do laço (Heartbeat). Stub: nada.
function Sniper.passo(agora: number) end

--- O jogador saiu: limpa o estado dele.
function Sniper.sair(plr) end

--- Alvo atual do poleiro k (Player ou nil).
function Sniper.alvo(k: number)
	return nil
end

return Sniper

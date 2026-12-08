-- DonoNPC (v2, plan-v2 §2): 50 donos parados (ancorados); ao pegar: susto, perseguição por Humanoid:MoveTo a 10 Hz, coleira, pega, volta.
-- STUB do G1.0: API congelada; o miolo é do G2 (plan-v2 §3). Funções devolvem (false, "nao_implementado") ou vazio.
-- Serviço: DonoNPC.iniciar(ctx) é chamado pelo boot (Boot.SERVICOS) com o ctx do servidor (injeção de dependência).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

local DonoNPC = {}
local ctx = nil -- luacheck: ignore

--- Guarda o ctx do servidor. Não liga nada no stub.
function DonoNPC.iniciar(c)
	ctx = c
end

--- Passo do laço (Heartbeat). Stub: nada.
function DonoNPC.passo(agora: number) end

--- O jogador saiu: limpa o estado dele.
function DonoNPC.sair(plr) end

--- Cria o dono parado ao lado do ponto (Config.DONO.DISTANCIA_CARRO).
function DonoNPC.criar(ponto) end

--- O carro do ponto foi pego por plr: susto (Config.DONO.SUSTO) e depois perseguição.
function DonoNPC.assustar(pontoId: number, plr, agora: number) end

--- Quantos donos perseguem agora (orçamento: Config.DONO.MAX_PERSEGUINDO).
function DonoNPC.perseguindo(): number
	return 0
end

return DonoNPC

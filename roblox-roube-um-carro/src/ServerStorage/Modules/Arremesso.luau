-- Arremesso (v2, plan-v2 §2): medidor autoritativo da chave (padrão Chute: iniciar -> t0; soltar(tCliente) aceito se |t − agora| ≤ 0,3 s), pouso, encaixe, reserva e reaparecimento dos pontos.
-- STUB do G1.0: API congelada; o miolo é do G2 (plan-v2 §3). Funções devolvem (false, "nao_implementado") ou vazio.
-- Serviço: Arremesso.iniciar(ctx) é chamado pelo boot (Boot.SERVICOS) com o ctx do servidor (injeção de dependência).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

local Arremesso = {}
local ctx = nil -- luacheck: ignore

--- Guarda o ctx do servidor. Não liga nada no stub.
function Arremesso.iniciar(c)
	ctx = c
end

--- Passo do laço (Heartbeat). Stub: nada.
function Arremesso.passo(agora: number) end

--- O jogador saiu: limpa o estado dele.
function Arremesso.sair(plr) end

--- Remoto Arremesso("iniciar"): começa o medidor. -> ok, motivo|{ t0, ciclo }
function Arremesso.iniciarMedidor(plr, agora: number)
	return false, "nao_implementado"
end

--- Remoto Arremesso("soltar", tCliente): confere o tempo (Shared/Arremesso.tempoAceito), calcula p, d e faixa e encaixa
--- a chave (raio Config.CORREDOR.ENCAIXE_RAIO; senão o livre mais próximo da faixa; faixa cheia -> "faixa_cheia").
--- -> ok, motivo|{ p, d, faixa, perfeita, pontoId? }
function Arremesso.soltar(plr, tCliente: number, agora: number)
	return false, "nao_implementado"
end

--- Ponto pontoId: { id, faixa, raridade, livre, reservadoPor?, reservaAte?, reapareceEm? } (nil = não existe).
function Arremesso.ponto(pontoId: number)
	return nil
end

--- O carro do ponto foi levado/devolvido: marca reaparecimento (Config.CORREDOR.REAPARECE) ou cobre de novo.
function Arremesso.levado(pontoId: number, agora: number) end
function Arremesso.devolvido(pontoId: number, agora: number) end

return Arremesso

-- Carregar (v2, plan-v2 §2): pegar (prompt 0,5 s), encolher às costas, velocidade, entregar na cerca, devolver; helper Atordoar (único dono do WalkSpeed).
-- STUB do G1.0: API congelada; o miolo é do G2 (plan-v2 §3). Funções devolvem (false, "nao_implementado") ou vazio.
-- Serviço: Carregar.iniciar(ctx) é chamado pelo boot (Boot.SERVICOS) com o ctx do servidor (injeção de dependência).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

local Carregar = {}
local ctx = nil -- luacheck: ignore

--- Guarda o ctx do servidor. Não liga nada no stub.
function Carregar.iniciar(c)
	ctx = c
end

--- Passo do laço (Heartbeat). Stub: nada.
function Carregar.passo(agora: number) end

--- O jogador saiu: limpa o estado dele.
function Carregar.sair(plr) end

--- Pega o carro do ponto (≤ Config.CARREGAR.PEGAR_DISTANCIA studs, reservado ou livre). -> ok, motivo|{ raridade, revelaEm }
function Carregar.pegar(plr, pontoId: number, agora: number)
	return false, "nao_implementado"
end

--- O que o jogador carrega: { pontoId, carroId, raridade, desde } ou nil.
function Carregar.carregando(plr)
	return nil
end

--- Entrega na própria base (dentro da cerca, tempo ≥ Economia.tempoMinEntrega). -> ok, motivo|{ uid, vaga }
function Carregar.entregar(plr, agora: number)
	return false, "nao_implementado"
end

--- Devolve o carro ao ponto de origem (pego pelo dono, saiu do jogo, morreu).
function Carregar.devolver(plr, motivo: string) end

--- Atordoa (WalkSpeed 0) por `segundos`, com empurrão opcional. Único lugar que mexe no WalkSpeed.
function Carregar.atordoar(plr, segundos: number, empurrao: Vector3?, agora: number) end

--- WalkSpeed atual do jogador (normal/carregando × bônus, teto Config.CARREGAR.BONUS_TETO).
function Carregar.velocidade(plr): number
	return Config.CARREGAR.VELOCIDADE_NORMAL
end

return Carregar

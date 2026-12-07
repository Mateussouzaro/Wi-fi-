-- Todo o texto pt-BR do jogo (chave -> frase). Dono a partir da etapa E (interface); C só lê.
-- Textos.f(chave, ...) aplica string.format; chave desconhecida devolve a própria chave (aparece no teste de UI).
local Textos = {}

Textos.T = {
	comprar = "COMPRAR",
	sua_garagem = "Esta é sua garagem!",
	pise_tapete = "Pise no tapete verde para coletar",
	mais_raro = "Quanto mais raro, mais rende",
	roubando = "Roubando %s...",
	alerta_roubo = "%s está roubando seu %s!",
	roubo_ok = "Você roubou %s!",
	roubo_impedido = "Roubo impedido!",
	carro_voltou = "Seu %s voltou para a garagem",
	compra_ok = "Você comprou %s!",
	evento_em = "Próximo evento em %s",
	evento_comeca = "%s começa em 30 s!",
	portao_trancado = "Portão trancado por %s",
	nivel = "Nível %d",
	offline = "Enquanto você estava fora, sua garagem rendeu %s",
}

--- Motivos de recusa (servidor → Aviso). Chaves de Roubo.MOTIVOS e das compras.
Textos.MOTIVOS = {
	propria_garagem = "Esse carro já é seu",
	conta_nova = "Jogue mais um pouco antes de roubar",
	ja_carregando = "Você já está carregando um carro",
	recarga = "Espere um pouco antes de tentar de novo",
	garagem_cheia = "Sua garagem está cheia",
	fora_da_garagem = "Entre na garagem para roubar",
	longe = "Chegue mais perto do carro",
	portao_trancado = "O portão está trancado",
	escudo = "Essa garagem está com escudo",
	protegido = "Essa garagem acabou de ser roubada",
	novato = "Jogador novo: protegido por enquanto",
	mesma_vitima = "Você roubou esse jogador há pouco",
	sem_dinheiro = "Dinheiro insuficiente",
	vendido = "Alguém comprou primeiro",
	maximo = "Já está no máximo",
	sem_portao = "Compre um portão primeiro",
	invalido = "Ação inválida",
}

--- Frase da chave com os argumentos (string.format).
function Textos.f(chave: string, ...): string
	local s = Textos.T[chave] or Textos.MOTIVOS[chave] or chave
	if select("#", ...) > 0 then return string.format(s, ...) end
	return s
end

return Textos

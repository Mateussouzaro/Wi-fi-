-- Todo o texto pt-BR do jogo (chave -> frase). Dono a partir da etapa E (interface); C só lê.
-- Textos.f(chave, ...) aplica string.format; chave desconhecida devolve a própria chave (aparece no teste de UI).
-- Nomes de carros, raridades e eventos ficam nos dados (CarCatalog, Config) e não se repetem aqui.
local Textos = {}

Textos.T = {
	-- mensagens do servidor (Aviso)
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

	-- HUD
	hud_loja = "LOJA", hud_inventario = "GARAGEM", hud_melhorias = "MELHORIAS", hud_config = "AJUSTES",
	hud_por_seg = "+%s/s",
	hud_nivel = "NÍVEL %d",
	hud_xp = "%s / %s XP",
	hud_trancar = "TRANCAR",
	hud_trancado = "TRANCADO %s",
	hud_espere = "ESPERE %s",
	hud_coletar = "COLETAR %s",
	hud_protegido = "PROTEGIDO %s",
	ev_agora = "%s · %s",
	ev_proximo = "Próximo: %s em %s",

	-- menu principal
	menu_logo1 = "ROUBE UM",
	menu_logo2 = "CARRO",
	menu_slogan = "Compre, colecione e roube os carros mais raros!",
	menu_jogar = "JOGAR",
	menu_dicas = "DICAS RÁPIDAS",
	dica_1 = "Compre carros na esteira da avenida",
	dica_2 = "Segure o botão no carro alheio para roubar",
	dica_3 = "Tranque o portão e use escudo para se proteger",
	menu_raridades = "RARIDADES",

	-- títulos dos painéis
	tit_loja = "CONCESSIONÁRIA",
	tit_inventario = "MINHA GARAGEM",
	tit_melhorias = "MELHORIAS",
	tit_raridades = "RARIDADES",
	tit_ranking = "RANKING",
	tit_config = "CONFIGURAÇÕES",

	-- inventário
	inv_vagas = "Vagas %d/%d",
	inv_renda = "Renda %s/s",
	inv_ordenar = "ORDEM: %s",
	ordem_renda = "RENDA",
	ordem_raridade = "RARIDADE",
	ordem_nome = "NOME",
	inv_vazio = "Sua garagem está vazia. Compre carros na esteira da avenida!",
	inv_vaga = "Vaga %d",
	por_seg = "+%s/s",
	inv_raridades = "RARIDADES",

	-- concessionária
	loja_vazia = "Carregando o estoque...",
	loja_bloqueado = "BLOQUEADO",
	loja_secreta = "Libere a área secreta para comprar este carro",
	loja_especial = "EVENTO",
	loja_dica = "Compre direto, sem esperar a esteira",

	-- raridades
	rar_dica = "Chance de cada carro na esteira",
	rar_renda = "%s/s",
	rar_so_evento = "SÓ EM EVENTO",

	-- melhorias
	upg_vaga = "Vaga extra", upg_vaga_d = "+1 vaga na sua garagem",
	upg_expansao = "Expansão", upg_expansao_d = "Aumenta o limite de vagas",
	upg_portao = "Portão", upg_portao_d = "Tranca o portão por mais tempo",
	upg_bonusRenda = "Bônus de renda", upg_bonusRenda_d = "+10% de renda por nível",
	upg_escudo = "Escudo", upg_escudo_d = "Ninguém rouba por 2 minutos",
	upg_iluminacao = "Neon da garagem", upg_iluminacao_d = "Luzes coloridas na garagem",
	upg_decoracao = "Decoração", upg_decoracao_d = "Enfeites para a garagem",
	upg_nivel = "Nv %d/%d",
	upg_maximo = "MÁXIMO",
	upg_ativo = "ATIVO",

	-- ranking
	rk_renda = "RENDA/S",
	rk_dinheiro = "DINHEIRO",
	rk_roubos = "ROUBOS",
	rk_vazio = "Ninguém no ranking ainda",
	placar_titulo = "TOP GARAGENS",

	-- configurações
	cfg_graficos = "Gráficos",
	cfg_musica = "Música",
	cfg_sons = "Efeitos sonoros",
	cfg_escala = "Tamanho da interface",
	graf_auto = "AUTO", graf_alto = "ALTO", graf_medio = "MÉDIO", graf_baixo = "BAIXO",
	porcento = "%d%%",

	-- roubo
	roubo_segure = "ROUBANDO %s",
	roubo_leve = "LEVE PARA SUA GARAGEM!",
	alerta_titulo = "ALERTA DE ROUBO!",
	alerta_corra = "Corra para a garagem e golpeie o ladrão!",
	golpear = "GOLPEAR",
	segundos = "%s s",

	-- esteira
	etq_proximo = "PRÓXIMO CARRO EM %s",
	etq_comprado = "COMPRADO!",
	etq_aguarde = "...",

	-- notificações
	revelacao = "Um carro %s apareceu na esteira!",
	coleta = "+%s coletado",
	conquista = "Conquista: %s",
}

--- Motivos de recusa (servidor → Aviso). Chaves de Roubo.MOTIVOS e das compras.
Textos.MOTIVOS = {
	desligado = "Isso não existe mais nesta versão",
	nao_implementado = "Em breve!",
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

-- G2/G4a (Story: ROUBE-V2-G2): loop da chave, revelação, carga e ameaças.
for k, v in pairs({
	arr_botao = "ARREMESSAR", arr_segure = "SEGURE E SOLTE!", arr_perfeito = "PERFEITO!", arr_faixa = "Faixa %d: %s",
	arr_va_linha = "🔑 Vá até a linha de arremesso!", arr_sua_chave = "SUA CHAVE", arr_pegue = "Pegue o carro! %d s",
	rev_pegou = "PEGOU!", rev_corra = "CORRA PARA A BASE!", carga_leve = "Leve até sua base!", carga_dist = "%d m",
	carga_cheia = "Base cheia! Venda na barraca VENDER", amea_sniper = "SNIPER MIRANDO!", amea_dono = "O DONO ESTÁ ATRÁS DE VOCÊ!",
	pego_dono = "O dono te pegou! O carro voltou.", pego_sniper = "Atingido pelo sniper!", atordoado = "ATORDOADO!",
	entrega_ok = "%s entregue na sua base!", dono_escapou = "Você escapou do dono!",
}) do Textos.T[k] = v end
for k, v in pairs({
	longe_linha = "Vá até a linha de arremesso", faixa_cheia = "Todos os carros daqui já têm dono!",
	carregando = "Entregue o carro antes de arremessar", sem_medidor = "Segure o botão para arremessar",
	tempo = "Arremesso fora do tempo", reservado = "Esse carro está reservado para outro jogador",
	ja_levado = "Esse carro já foi levado", atordoado = "Você está atordoado!", fora_da_base = "Leve o carro até a sua base",
	rapido_demais = "Rápido demais! Tente de novo",
}) do Textos.MOTIVOS[k] = v end

--- Fim do roubo (RouboProgresso fase "fim", campo resultado) visto pelo ladrão.
Textos.RESULTADOS = {
	ok = "Carro entregue na sua garagem!",
	golpe = "Você levou um golpe e largou o carro!",
	morreu = "Você caiu e perdeu o carro",
	saiu = "O dono saiu do jogo",
	prazo = "O tempo acabou! O carro voltou",
	area = "Área proibida: o carro voltou",
	invalido = "Roubo cancelado",
	solto = "Você soltou o carro",
	longe = "Você se afastou demais do carro",
	garagem_cheia = "Sua garagem está cheia",
}

--- Nomes das conquistas (Config.CONQUISTAS).
Textos.CONQUISTAS = {
	primeira_compra = "Primeira compra", primeiro_roubo = "Primeiro roubo", primeiro_epico = "Primeiro Épico",
	primeiro_lendario = "Primeiro Lendário", primeiro_mitico = "Primeiro Mítico", primeiro_secreto = "Primeiro Secreto",
	dez_roubos = "10 roubos", dez_defesas = "10 defesas", garagem_cheia = "Garagem cheia", um_milhao = "Um milhão",
	todos_comuns = "Todos os Comuns", carro_de_evento = "Carro de evento", chuva_de_grana = "Chuva de grana",
}

--- Frase da chave com os argumentos (string.format).
function Textos.f(chave: string, ...): string
	local s = Textos.T[chave] or Textos.MOTIVOS[chave] or chave
	if select("#", ...) > 0 then return string.format(s, ...) end
	return s
end

return Textos

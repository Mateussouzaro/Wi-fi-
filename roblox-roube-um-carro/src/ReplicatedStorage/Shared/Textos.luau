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
	-- G3 (loja da praça)
	longe_barraca = "Chegue mais perto da barraca",
	nada_carregado = "Você não está carregando nenhum carro",
	nao_e_seu = "Esse carro não é seu",
	carro_ocupado = "Esse carro está ocupado agora",
	raridade_diferente = "Os 3 carros precisam ser da mesma raridade",
	nao_funde = "Essa raridade não pode ser fundida",
	falha_save = "Não deu para salvar agora. Nada mudou, tente de novo",
	em_breve = "Em breve!",
	escolha_carro = "Escolha um carro primeiro",
	escolha_tres = "Escolha 3 carros da mesma raridade",
	sem_rastro = "Você não está usando nenhum rastro",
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

-- ------------------------------------------------------------------ G3/G4b: barracas da praça e álbum (ROUBE-V2-G3)
local LOJA = {
	lj_abrir = "ABRIR",
	lj_nome_vender = "VENDER", lj_nome_fusao = "FUSÃO", lj_nome_rastros = "RASTROS", lj_nome_bonus = "BOOSTS",
	lj_nome_lanches = "LANCHES", lj_nome_pinturas = "PINTURAS", lj_nome_robux = "ROBUX",
	lj_sub_vender = "Venda por 2 min de renda do carro", lj_sub_fusao = "3 iguais em raridade viram 1 da próxima",
	lj_sub_rastros = "Um rastro colorido atrás de você", lj_sub_bonus = "Bônus por tempo limitado",
	lj_sub_lanches = "Um lanche por vez, dura 60 s", lj_sub_pinturas = "Pinte e decore a sua base",
	lj_sub_robux = "Passes e pacotes da loja",
	lj_vender = "VENDER", lj_sem_carros = "Você ainda não tem carros. Lance a chave!",
	lj_carregado = "Nas costas: %s", lj_renda = "+%s/s",
	lj_conf_vender = "Vender %s por %s?", lj_sim = "SIM", lj_nao = "NÃO",
	lj_vendeu = "Vendeu %s por %s!",
	lj_fundir = "FUNDIR %s", lj_fundir_vazio = "FUNDIR", lj_slots = "%d / 3", lj_limpar = "LIMPAR", lj_auto = "AUTO",
	lj_conf_fusao = "Fundir 3 %s por %s?", lj_resultado = "Sai 1 %s surpresa",
	lj_fusao_nova = "NOVO CARRO!", lj_fusao_ok = "Você ganhou %s!", lj_legal = "LEGAL!",
	lj_equipar = "USAR", lj_equipado = "EM USO", lj_tirar = "TIRAR RASTRO",
	lj_ativo = "ATIVO %s", lj_eterno = "PARA SEMPRE",
	lj_boost_velocidade = "Velocidade", lj_boost_velocidade_d = "+30% andar e carregar",
	lj_boost_ima = "Ímã de dinheiro", lj_boost_ima_d = "Coleta a renda sozinho",
	lj_boost_renda2x = "Renda ×2", lj_boost_renda2x_d = "Toda a sua renda em dobro",
	lj_lanche_pastel = "Pastel", lj_lanche_pastel_d = "Pulo +40%",
	lj_lanche_acai = "Açaí", lj_lanche_acai_d = "Velocidade +15%",
	lj_lanche_cachorro_quente = "Cachorro-quente", lj_lanche_cachorro_quente_d = "Medidor lento, perfeito maior",
	lj_lanche_sorvete = "Sorvete", lj_lanche_sorvete_d = "Atordoado 40% menos",
	lj_rastro_fumaca = "Fumaça", lj_rastro_faisca = "Faísca", lj_rastro_folhas = "Folhas", lj_rastro_bolhas = "Bolhas",
	lj_rastro_fogo = "Fogo", lj_rastro_neon = "Neon", lj_rastro_estrelas = "Estrelas", lj_rastro_arco_iris = "Arco-íris",
	lj_alvo = "PINTAR: %s", lj_alvo_cerca = "CERCA", lj_alvo_vagas = "VAGAS", lj_pintado = "PINTADO",
	lj_cor_vermelho = "Vermelho", lj_cor_azul = "Azul", lj_cor_verde = "Verde", lj_cor_roxo = "Roxo",
	lj_cor_dourado = "Dourado", lj_cor_preto = "Preto",
	lj_tem = "TEM", lj_luz = "Luz neon", lj_deco = "Decoração",
	lj_robux_preco = "R$ %d", lj_em_breve = "EM BREVE",
	lj_robux_vagas_vip = "Vagas VIP", lj_robux_vagas_vip_d = "+4 vagas na base",
	lj_robux_ima_eterno = "Ímã eterno", lj_robux_ima_eterno_d = "Coleta sozinho sempre",
	lj_robux_chave_de_ouro = "Chave de Ouro", lj_robux_chave_de_ouro_d = "Chave e rastro dourados",
	lj_robux_dinheiro_dobro = "Renda ×2 15 min", lj_robux_dinheiro_dobro_d = "Toda a renda em dobro",
	lj_robux_pacote_dinheiro = "Pacote de dinheiro", lj_robux_pacote_dinheiro_d = "10 min de renda na hora",
	lj_passe = "PASSE", lj_produto = "PRODUTO",
	-- álbum
	hud_colecao = "ÁLBUM", tit_colecao = "📖 ÁLBUM DE CARROS",
	col_progresso = "%d / %d", col_bonus = "Bônus do álbum: +%d%% de renda (máx. %d%%)",
	col_completa = "COMPLETA +5%", col_falta = "Complete para +5%", col_oculto = "???",
	lj_tit_vender = "💰 VENDER", lj_tit_fusao = "✨ FUSÃO", lj_tit_rastros = "💨 RASTROS", lj_tit_bonus = "⚡ BOOSTS",
	lj_tit_lanches = "🍦 LANCHES", lj_tit_pinturas = "🎨 PINTURAS", lj_tit_robux = "💎 ROBUX",
	lj_vender_por = "VENDER %s", lj_taxa = "Taxa: %s", lj_dura_t = "Dura %s",
	lj_luz_neon_azul = "Neon azul", lj_luz_neon_rosa = "Neon rosa", lj_luz_neon_verde = "Neon verde", lj_luz_neon_ouro = "Neon ouro",
	lj_deco_vaso = "Vaso", lj_deco_placa_neon = "Placa neon", lj_deco_cone = "Cone", lj_deco_pneus = "Pneus",
	lj_deco_bandeira = "Bandeira", lj_deco_luminaria = "Luminária", lj_deco_sofa = "Sofá", lj_deco_maquina_refri = "Refri",
	lj_deco_estatua = "Estátua", lj_deco_fonte = "Fonte", lj_deco_trofeu_prata = "Troféu prata", lj_deco_trofeu_ouro = "Troféu ouro",
	col_novo = "Novo no álbum: %s!", col_rar_completa = "%s completo! +5%% de renda",
}
for k, v in pairs(LOJA) do Textos.T[k] = v end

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

-- v3 (Story: ROUBE-V3-VOO): voo até a chave e cobertura do sniper.
Textos.T.voo_voando = "VOANDO ATÉ A CHAVE!"
Textos.T.escondido = "ESCONDIDO"
Textos.T.escondido_sub = "o sniper perdeu a mira"
Textos.MOTIVOS.voando = "Espere: você está voando até a chave"

-- Efeitos (Story: ROUBE-BONITO-FX)
Textos.T.fx_renda = "+%s/s"
Textos.T.fx_novo = "NOVO!"
Textos.T.fx_vendido = "+%s"

return Textos

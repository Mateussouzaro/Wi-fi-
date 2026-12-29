-- CONTRATO CONGELADO (etapa A; v2 no G1.0, plan-v2 §2): nomes, direção e formato dos remotos servidor↔cliente, e atributos das Instances
-- que o cliente lê. O cliente só PEDE; o servidor valida tudo (tipos aqui + regras em Roubo/Economia).
-- Mudança: pedir ao Diretor Técnico (servidor e UI dependem disto ao mesmo tempo).
-- v2: os remotos da v1 continuam na lista (módulos preservados); os de Remotes.DESLIGADOS respondem
-- (false, "desligado") enquanto a flag de Config.RECURSOS estiver false.
--
-- Servidor: Remotes.criar(ReplicatedStorage) uma vez no início (Main.server). Cliente: Remotes.obter(ReplicatedStorage).
-- Funções devolvem sempre (ok: boolean, motivoOuDado). motivo = chave de Textos.MOTIVOS.
local Remotes = {}

Remotes.PASTA = "Remotes"

--- Cliente -> servidor (RemoteFunction). args = tipos Luau aceitos, na ordem; "?" no fim = opcional.
Remotes.FUNCOES = {
	Comprar = { args = { "number" } }, -- unidadeId da esteira -> ok, motivo
	ComprarConcessionaria = { args = { "string" } }, -- carroId -> ok, motivo
	ComprarUpgrade = { args = { "string", "string?" } }, -- tipo ("vaga"|"expansao"|"portao"|"bonusRenda"|"escudo"|"iluminacao"|"decoracao"), itemId -> ok, motivo
	TrancarPortao = { args = {} }, -- -> ok, motivo|duracao
	IniciarRoubo = { args = { "string" } }, -- uid do carro alvo -> ok, motivo|tempoRoubo
	Coletar = { args = {} }, -- coleta o cofre (o tapete faz o mesmo no servidor) -> ok, valor
	MudarPref = { args = { "string", "any" } }, -- chave de Esquema.prefs, valor -> ok
	PedirEstado = { args = {} }, -- -> ok, Estado (formato abaixo)
	-- v2
	Arremesso = { args = { "string", "number?" } }, -- ("iniciar") -> ok, motivo|{ t0, ciclo }; ("soltar", tServidorNoCliente) -> ok, motivo|{ p, d, faixa, perfeita, pontoId? }
	Pegar = { args = { "number" } }, -- pontoId -> ok, motivo|{ raridade, revelaEm }
	Barraca = { args = { "string", "string", "string?" } }, -- barracaId (Config.BARRACAS.LISTA), itemId, extra? (uid na venda; alvo na pintura) -> ok, motivo|valor
	Fusao = { args = { "string", "string", "string" } }, -- 3 uids da mesma raridade -> ok, motivo|{ uid, carroId }
	Colecao = { args = {} }, -- -> ok, { modelos = { [carroId] = true }, completas = { [r] = true }, bonus }
}

--- Cliente -> servidor (RemoteEvent, sem resposta).
Remotes.PEDIDOS = {
	SoltarRoubo = { args = {} }, -- soltou o botão: cancela a barra
	Golpear = { args = { "number" } }, -- userId do alvo (servidor confere distância e recarga)
}

--- Servidor -> cliente (RemoteEvent). payload = uma tabela com os campos listados.
Remotes.EVENTOS = {
	Estado = "{ dinheiro, rendaPorSeg, cofre, nivel, xp, xpProx, carros = { [uid] = { id, vaga } }, upgrades, tetoVagas, novatoAte?, escudoAte?, travaAte? } (parcial: só campos que mudaram)",
	Aviso = "{ chave, args = {...}, tipo = 'info'|'erro'|'sucesso' } -> Textos.f(chave, unpack(args))",
	RouboAlerta = "{ ladraoId, ladraoNome, uid, carroId, garagem } para a vítima",
	RouboProgresso = "{ fase = 'segurando'|'carregando'|'fim', uid, carroId, t, total, prazoAte?, resultado? = 'ok'|motivo de Roubo.impedido }",
	Revelacao = "{ carroId, raridade, unidadeId } carro raro na esteira (FX e aviso no servidor)",
	Venda = "{ unidadeId, compradorId, carroId } a unidade saiu da esteira",
	Evento = "{ id|nil, fim?, proximoId, proximoInicio } (tempos em workspace:GetServerTimeNow())",
	Conquista = "{ id, xp }",
	Coleta = "{ valor, garagem } chuva de moedas",
	-- v2
	Chave = "{ jogadorId, de: Vector3, ate: Vector3, faixa, perfeita, pontoId? } voo da chave (todos veem)",
	Entrega = "{ uid, carroId, raridade, vaga, novoNaColecao, xp } carro entregue na base",
	Pego = "{ por = 'dono'|'sniper', ate } o jogador foi atordoado (ate em workspace:GetServerTimeNow())",
	ColecaoNova = "{ carroId, raridadeCompleta?, bonus } entrou um modelo novo no álbum",
	-- G3 (loja da praça)
	BarracaAbrir = "{ id, pos: Vector3, loja = LojaEstado } o jogador pisou no tapete (ou usou o prompt) da barraca id",
	Loja = "LojaEstado = { rastros = {[id]=true}, rastroAtivo, pinturas = {[alvo]=id}, boosts = {[id]=ate (-1 = eterno)}, lanche, lancheAte, precos = {[boostId]=preco}, passes = {[chave]=true}, renda, colecao = { modelos, completas, bonus } } (tempos em workspace:GetServerTimeNow())",
}

--- Remotos da v1 que dependem de uma flag de Config.RECURSOS (false = o servidor responde (false, "desligado")).
Remotes.DESLIGADOS = {
	Comprar = "esteira",
	ComprarConcessionaria = "compra",
	TrancarPortao = "travaPortao",
	IniciarRoubo = "rouboPvP",
	SoltarRoubo = "rouboPvP",
	Golpear = "rouboPvP",
}

--- O remoto está ligado com estas flags? (remotos fora de DESLIGADOS estão sempre ligados)
function Remotes.ligado(nome: string, recursos): boolean
	local flag = Remotes.DESLIGADOS[nome]
	return flag == nil or (recursos and recursos[flag] == true) or false
end

--- Atributos que o servidor põe nas Instances (o cliente lê com GetAttribute / GetAttributeChangedSignal).
Remotes.ATRIBUTOS = {
	Unidade = { "UnidadeId:number", "CarroId:string", "Raridade:number", "Preco:number", "Renda:number", "ExpiraEm:number", "Vendida:boolean" },
	Garagem = { "Indice:number", "DonoId:number", "DonoNome:string", "Trancada:boolean", "TravaAte:number", "EscudoAte:number" },
	CarroNaVaga = { "Uid:string", "CarroId:string", "DonoId:number", "Vaga:number", "SendoRoubado:boolean" },
	Jogador = { "Graficos:string", "Carregando:string", "AtordoadoAte:number", "Rastro:string", "Lanche:string", "LancheAte:number" },
	-- v2
	Ponto = { "PontoId:number", "Faixa:number", "Raridade:number", "Livre:boolean", "ReservadoPor:number", "ReservaAte:number", "ReapareceEm:number" },
	Lona = { "Revelando:boolean", "RevelaEm:number", "Raridade:number", "CarroId:string" },
	Dono = { "PontoId:number", "Estado:string", "AlvoId:number" }, -- Estado: parado|susto|persegue|volta
	Sniper = { "Poleiro:number", "MiraEm:number", "AlvoId:number", "RecargaAte:number" },
	Workspace = { "ServidorPronto:boolean" },
	-- G3 (Barracas.aplicar; o Carregar do G2 lê BonusVelocidade ao carregar)
	JogadorLoja = { "BonusVelocidade:number", "BonusPulo:number", "ImaAte:number", "MedidorLento:number", "JanelaPerfeita:number", "Atordoamento:number", "ChaveOuro:boolean" },
}

-- v3 (Story: ROUBE-V3-VOO): voo até a chave (jogador) e mira perdida atrás da cobertura (Model do sniper).
Remotes.ATRIBUTOS.JogadorVoo = { "Voando:boolean", "VooInicio:number", "VooFim:number", "VooDe:Vector3", "VooAte:Vector3", "VooPousoEm:number", "Escondido:boolean" }
Remotes.ATRIBUTOS.SniperV3 = { "PerdidaEm:number" }

local function tipoOk(esperado: string, v): boolean
	local opcional = string.sub(esperado, -1) == "?"
	local t = opcional and string.sub(esperado, 1, -2) or esperado
	if v == nil then return opcional or t == "any" end
	if t == "any" then return true end
	if t == "number" then return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge end
	return type(v) == t
end

--- Os argumentos batem com o contrato? (nome desconhecido, tipo errado, NaN/inf e argumentos a mais = false)
function Remotes.validar(nome: string, ...): boolean
	local spec = Remotes.FUNCOES[nome] or Remotes.PEDIDOS[nome]
	if not spec then return false end
	local n = select("#", ...)
	if n > #spec.args then return false end
	local args = { ... }
	for i, esperado in ipairs(spec.args) do
		if not tipoOk(esperado, args[i]) then return false end
	end
	return true
end

--- Servidor: cria a pasta com um RemoteFunction por FUNCOES e um RemoteEvent por PEDIDOS e EVENTOS.
function Remotes.criar(pai: Instance): Folder
	local pasta = Instance.new("Folder")
	pasta.Name = Remotes.PASTA
	for nome in pairs(Remotes.FUNCOES) do
		local f = Instance.new("RemoteFunction")
		f.Name = nome
		f.Parent = pasta
	end
	for _, grupo in ipairs({ Remotes.PEDIDOS, Remotes.EVENTOS }) do
		for nome in pairs(grupo) do
			local e = Instance.new("RemoteEvent")
			e.Name = nome
			e.Parent = pasta
		end
	end
	pasta.Parent = pai
	return pasta
end

--- Cliente: espera a pasta e devolve { [nome] = remoto }.
function Remotes.obter(pai: Instance)
	local pasta = pai:WaitForChild(Remotes.PASTA)
	local t = {}
	for _, grupo in ipairs({ Remotes.FUNCOES, Remotes.PEDIDOS, Remotes.EVENTOS }) do
		for nome in pairs(grupo) do t[nome] = pasta:WaitForChild(nome) end
	end
	return t
end

return Remotes

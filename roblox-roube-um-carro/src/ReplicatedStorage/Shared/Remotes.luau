-- CONTRATO CONGELADO (etapa A): nomes, direção e formato dos remotos servidor↔cliente, e atributos das Instances
-- que o cliente lê. O cliente só PEDE; o servidor valida tudo (tipos aqui + regras em Roubo/Economia).
-- Mudança depois da etapa A: pedir ao Diretor Técnico (C e E dependem disto ao mesmo tempo).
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
}

--- Atributos que o servidor põe nas Instances (o cliente lê com GetAttribute / GetAttributeChangedSignal).
Remotes.ATRIBUTOS = {
	Unidade = { "UnidadeId:number", "CarroId:string", "Raridade:number", "Preco:number", "Renda:number", "ExpiraEm:number", "Vendida:boolean" },
	Garagem = { "Indice:number", "DonoId:number", "DonoNome:string", "Trancada:boolean", "TravaAte:number", "EscudoAte:number" },
	CarroNaVaga = { "Uid:string", "CarroId:string", "DonoId:number", "Vaga:number", "SendoRoubado:boolean" },
	Jogador = { "Graficos:string", "Carregando:string" },
}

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

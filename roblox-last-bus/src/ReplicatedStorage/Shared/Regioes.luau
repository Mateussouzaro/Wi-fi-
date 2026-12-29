-- Regioes: o que cada região diz e oferece (PURO): nome, as duas opções da bifurcação, textos da parada. A estrada em si vem de RotaDados
-- (tools/mapa) e os números de Config. Story: LASTBUS-VIAGEM
local R = {}

-- parada: A (esquerda) e B (direita) = { nome, o = "O POSTO", no = "NO POSTO", pelo = "PELO POSTO", icone, chega = dica ao parar, acha = onde está o diesel,
-- tem = três vantagens { ícone, texto } }. tarefa = o que mais a parada da região pede além do diesel (ServerStorage/Modules/Tarefas)
R.LISTA = {
	{
		nome = "BOM SOSSEGO", sub = "A cidade ficou vazia em uma tarde",
		via = "SIGA A AVENIDA", caminho = "A avenida",
		A = { nome = "POSTO", o = "O POSTO", no = "NO POSTO", pelo = "PELO POSTO", icone = "posto", chega = "Bomba com gerador ou tambor de manivela", acha = "Ligue o gerador para usar a bomba, ou gire a manivela do tambor",
			tem = { { "galao", "Bomba: ligue o gerador e abasteça rápido" }, { "forca", "Tambor de manivela: devagar, sem luz" }, { "coxinha", "Lanchonete com comida e água" } } },
		B = { nome = "MERCADO", o = "O MERCADO", no = "NO MERCADO", pelo = "PELO MERCADO", icone = "mercado", chega = "Diesel na oficina, atrás do mercado", acha = "Atravesse o mercado até a oficina, ou vá pelo beco", junto = " e oficina",
			tem = { { "galao", "Galões na oficina, nos fundos" }, { "comida", "Muita comida, água e remédio" }, { "porta", "Duas saídas: se uma fechar, use a outra" } } },
	},
	{
		nome = "VALE DO SOSSEGO", sub = "Quem planta aqui colhe vento",
		via = "SIGA A ESTRADA DA ROÇA", caminho = "A estrada", tarefa = "radiador",
		A = { nome = "FAZENDA", o = "A FAZENDA", no = "NA FAZENDA", pelo = "PELA FAZENDA", icone = "fazenda", chega = "Poço com balde e tanque de diesel com manivela", acha = "O tanque fica à direita do galpão: encha um galão na manivela",
			tem = { { "balde", "Poço e cocho: água de balde em balde" }, { "galao", "Tanque de diesel com manivela, sem luz" }, { "comida", "Casa aberta: comida, fogão a lenha e cama" } } },
		B = { nome = "COOPERATIVA", o = "A COOPERATIVA", no = "NA COOPERATIVA", pelo = "PELA COOPERATIVA", icone = "cooperativa", chega = "Torre de água com mangueira e bomba de diesel", acha = "A bomba fica na ilha, do lado direito do ônibus",
			tem = { { "balde", "Torre de água com mangueira: enche rápido" }, { "galao", "Bomba de diesel ligada, enquanto houver luz" }, { "ferramenta", "Loja com peças e ferramentas. Pouca comida" } } },
	},
}

-- lugares com energia própria, bomba, itens... luz = já tem luz quando se chega; gerador = um gerador devolve a luz; bomba = litros que restam nela;
-- tambor = manivela que enche galões; diesel = ponto mostrado a quem procura diesel (com gerador desligado, mostra o gerador); agua = idem, para água
R.LUGARES = {
	rodoviaria = { luz = true },
	posto = { gerador = true, bomba = 40, tambor = true, diesel = "bomba_diesel.Uso1" },
	mercado = { diesel = "oficina.Uso1" },
	oficina = { diesel = "oficina.Uso1" },
	fazenda = { luz = true, tambor = true, diesel = "tanque_diesel.Uso1", agua = "poco.Uso1" },
	cooperativa = { luz = true, bomba = 60, diesel = "bomba_diesel.Uso1", agua = "torre_agua.Uso1" },
}

--- Textos do lugar da parada (parada = item de Rota.paradas). Paradas de um lado só respondem o mesmo para os dois.
function R.lugar(parada, lado)
	local r = R.LISTA[parada.regiao]
	return lado == "B" and r.B or r.A
end

--- "ESQUERDA: posto  ·  DIREITA: mercado e oficina"
function R.escolha(parada)
	local r = R.LISTA[parada.regiao]
	if not r.B then return "Parada: " .. string.lower(r.A.nome) end
	return "ESQUERDA: " .. string.lower(r.A.nome) .. (r.A.junto or "") .. "  ·  DIREITA: " .. string.lower(r.B.nome) .. (r.B.junto or "")
end

--- "VAMOS PELO POSTO" / "ALGUÉM SUGERE O POSTO": n = parada que ainda não passou, ou a última
function R.nomeDe(n, lado)
	local r = R.LISTA[math.clamp(n or 1, 1, #R.LISTA)]
	return lado == "B" and r.B or r.A
end

--- "posto ou mercado"
function R.opcoes(parada)
	local r = R.LISTA[parada.regiao]
	return string.lower(r.A.nome) .. (r.B and " ou " .. string.lower(r.B.nome) or "")
end

return R

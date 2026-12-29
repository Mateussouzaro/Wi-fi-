-- Regioes: o que cada região diz e oferece (PURO): nome, as duas opções da bifurcação, textos da parada. A estrada em si vem de RotaDados
-- (tools/mapa) e os números de Config. Story: LASTBUS-VIAGEM
local R = {}

-- parada: A (esquerda) e B (direita) = { nome, no = "NO POSTO", icone, chega = dica ao parar, acha = onde está o diesel, tem = três vantagens { ícone, texto } }
R.LISTA = {
	{
		nome = "BOM SOSSEGO", sub = "A cidade ficou vazia em uma tarde",
		via = "SIGA A AVENIDA", caminho = "A avenida",
		A = { nome = "POSTO", no = "NO POSTO", icone = "posto", chega = "Bomba com gerador ou tambor de manivela", acha = "Ligue o gerador para usar a bomba, ou gire a manivela do tambor",
			tem = { { "galao", "Bomba: ligue o gerador e abasteça rápido" }, { "forca", "Tambor de manivela: devagar, sem luz" }, { "coxinha", "Lanchonete com comida e água" } } },
		B = { nome = "MERCADO", no = "NO MERCADO", icone = "mercado", chega = "Diesel na oficina, atrás do mercado", acha = "Atravesse o mercado até a oficina, ou vá pelo beco", junto = " e oficina",
			tem = { { "galao", "Galões na oficina, nos fundos" }, { "comida", "Muita comida, água e remédio" }, { "porta", "Duas saídas: se uma fechar, use a outra" } } },
	},
}

-- lugares com energia própria, bomba, itens... luz = já tem luz quando se chega; gerador = um gerador devolve a luz; bomba = litros que restam nela;
-- tambor = manivela que enche galões; diesel = ponto mostrado a quem procura diesel (com gerador desligado, mostra o gerador)
R.LUGARES = {
	rodoviaria = { luz = true },
	posto = { gerador = true, bomba = 40, tambor = true, diesel = "bomba_diesel.Uso1" },
	mercado = { diesel = "oficina.Uso1" },
	oficina = { diesel = "oficina.Uso1" },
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

--- "posto ou mercado"
function R.opcoes(parada)
	local r = R.LISTA[parada.regiao]
	return string.lower(r.A.nome) .. (r.B and " ou " .. string.lower(r.B.nome) or "")
end

return R

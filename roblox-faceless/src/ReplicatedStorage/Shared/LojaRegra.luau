-- LojaRegra: a loja "Achados e perdidos", PURA (Story: FACELESS-LOJA): o que existe, o que cada item muda e que roupa cada um pode usar. Servidor e aparelho
-- leem os mesmos números (Config.LOJA); quem cobra é o Roblox e quem concede é o servidor (Modules/Loja).
local R = {}

R.PELES = { "propria", "mensageiro", "governanta", "zelador", "gerente", "honra" } -- roupas; a primeira é a do próprio avatar e "honra" é do VIP
R.PASTA = "Uniforme" -- pasta dentro do personagem com as cascas da roupa do hotel (Modules/Uniformes), uma por membro, com o nome dele

--- o que há para vender agora: ids = { [chave] = id do produto } -> lista { chave, id, ... de Config.LOJA.ITENS } na ordem da vitrine, com os grátis
function R.catalogo(ids, C)
	local t = {}
	for _, chave in ipairs(C.ORDEM) do
		local it, id = C.ITENS[chave], ids and ids[chave]
		if it.gratis or (type(id) == "number" and id > 0) then table.insert(t, { chave = chave, id = id, preco = it.preco, conta = it.conta, n = it.n, fichas = it.fichas, gratis = it.gratis }) end
	end
	return t
end
--- existe alguma coisa à venda? (só o megafone grátis não é loja)
function R.vende(ids, C)
	for _, x in ipairs(R.catalogo(ids, C)) do if x.id then return true end end
	return false
end
--- compra que fica para sempre?
function R.fixo(chave, C)
	local it = C.ITENS[chave]
	return it ~= nil and it.preco ~= nil and it.conta == nil
end

--- { radar = true, vip = true } <-> "radar,vip" (atributo Itens do jogador)
function R.texto(itens)
	local t = {}
	for k, v in pairs(itens) do if v then table.insert(t, k) end end
	table.sort(t)
	return table.concat(t, ",")
end
function R.lista(texto)
	local t = {}
	for k in string.gmatch(type(texto) == "string" and texto or "", "[^,]+") do t[k] = true end
	return t
end

--- o item está na lista? (atributo Itens, sem montar a tabela)
function R.tem(texto, chave) return type(texto) == "string" and string.find("," .. texto .. ",", "," .. chave .. ",", 1, true) ~= nil end

--- o item da loja que libera esta roupa (nil: nenhum; é a do próprio avatar)
function R.itemDe(pele)
	if pele == "propria" or not table.find(R.PELES, pele) then return nil end
	return pele == "honra" and "vip" or "skins"
end
--- esta pessoa pode vestir esta roupa?
function R.podeVestir(itens, pele)
	local item = R.itemDe(pele)
	return pele == "propria" or (item ~= nil and itens[item] == true)
end
--- a roupa que vale: a pedida, se for dela
function R.pele(itens, quer) return R.podeVestir(itens, quer) and quer or "propria" end

--- fôlego e corrida -> gasto por s, volta por s, velocidade
function R.corrida(mais, CJ, C)
	if not mais then return CJ.FOLEGO_GASTO, CJ.FOLEGO_VOLTA, CJ.CORRER end
	return CJ.FOLEGO_GASTO * C.CORRIDA.GASTO, CJ.FOLEGO_VOLTA * C.CORRIDA.VOLTA, C.CORRIDA.CORRER
end
--- números da lanterna -> a tabela inteira (o que a especial não muda continua igual ao da comum), vezes o gasto da bateria
local especiais = setmetatable({}, { __mode = "k" })
function R.lanterna(mais, LT, C)
	if not mais then return LT, 1 end
	local x = especiais[LT]
	if not x then
		x = table.clone(LT)
		for _, k in ipairs({ "ALCANCE", "ANGULO", "BRILHO", "COR" }) do x[k] = C.LANTERNA[k] end
		especiais[LT] = x
	end
	return x, C.LANTERNA.GASTO
end

--- radar: vale mostrar? distância em studs (andares contam pela altura)
function R.noRadar(dist, C) return dist <= C.RADAR.ALCANCE end
--- o ponteiro: para onde ele está em relação a para onde a câmera olha -> graus (0 = em frente, 90 = à direita), distância no plano, andar (-1, 0, 1)
function R.ponteiro(meu, olhar, dele)
	local dx, dz = dele.X - meu.X, dele.Z - meu.Z
	local graus = math.deg(math.atan2(dx * -olhar.Z + dz * olhar.X, dx * olhar.X + dz * olhar.Z))
	local dy = dele.Y - meu.Y
	return graus, math.sqrt(dx * dx + dz * dz), dy > 9 and 1 or dy < -9 and -1 or 0
end
--- s até o próximo bipe
function R.bip(dist, C)
	local B = C.RADAR
	return B.BIP[1] + (B.BIP[2] - B.BIP[1]) * math.clamp((dist - B.PERTO) / (B.ALCANCE - B.PERTO), 0, 1)
end

return R

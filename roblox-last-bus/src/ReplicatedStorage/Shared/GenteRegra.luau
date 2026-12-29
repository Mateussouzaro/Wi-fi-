-- GenteRegra: as contas dos sobreviventes (PURO): quem espera em cada parada, o caminho a pé até o ônibus, o banco de cada um, o que comem, o que
-- a conversa oferece e a frase do final. Quem são e o que dizem: GenteDados. Story: LASTBUS-GENTE
local D = require(script.Parent.GenteDados)
local O = require(script.Parent.OnibusDados)
local R = { PASSADA = 2.4, PERTO = 1.2, PEGADAS = 420 }

-- quem aparece ----------------------------------------------------------------------------------------------------------
--- Quem espera nesta parada. lugares = os do braço por onde o ônibus veio; usados[id] = já apareceu nesta viagem; quer[id] = vem antes dos outros;
--- pontos(lugar) = quantos pontos de espera o lugar tem. -> { { id, lugar, ponto }, ... }
function R.escolhe(sorte, lugares, usados, n, quer, pontos)
	local livres, r, ja = {}, {}, {}
	for _, l in ipairs(lugares) do
		livres[l] = {}
		for i = 1, pontos(l) do table.insert(livres[l], i) end
	end
	local function onde(d)
		if d.perto and livres[d.perto] and #livres[d.perto] > 0 then return { d.perto } end
		local c = {}
		for _, l in ipairs(lugares) do
			if d.onde[l] and #livres[l] > 0 then table.insert(c, l) end
		end
		return c
	end
	for _ = 1, n do
		local lista, soma = {}, 0
		for _, id in ipairs(D.ORDEM) do
			local d = D.GENTE[id]
			local c = not usados[id] and not ja[id] and onde(d) or {}
			if #c > 0 then
				soma = soma + d.peso * (quer and quer[id] and 1000 or 1)
				table.insert(lista, { id = id, ate = soma, c = c })
			end
		end
		if #lista == 0 then break end
		local q, x = lista[#lista], sorte() * soma
		for _, k in ipairs(lista) do
			if x < k.ate then
				q = k
				break
			end
		end
		ja[q.id] = true
		local lugar = q.c[1 + math.floor(sorte() * #q.c) % #q.c]
		local ponto = table.remove(livres[lugar], 1 + math.floor(sorte() * #livres[lugar]) % #livres[lugar])
		table.insert(r, { id = q.id, lugar = lugar, ponto = ponto })
	end
	return r
end

-- a bordo ----------------------------------------------------------------------------------------------------------------
-- do fundo para a frente; quem joga continua com a frente e as janelas
R.BANCOS = { "Fundo2", "Fundo4", "Assento8", "Assento11", "Fundo1", "Assento7", "Fundo3", "Assento6", "Assento10", "Assento5", "Assento9", "Assento4", "Assento3", "Assento2", "Assento1", "Fundo5" }
function R.banco(ocupado)
	for _, n in ipairs(R.BANCOS) do
		if not ocupado(n) then return n end
	end
	return nil
end

local BANCOS = 0
for _ in pairs(O.ASSENTOS) do BANCOS = BANCOS + 1 end
--- Quantas pessoas ainda cabem: nunca tira o banco de um jogador.
function R.vagas(jogadores, aBordo, max) return math.max(0, math.min(max, BANCOS - jogadores) - aBordo) end

--- O que a pessoa come (vez ímpar) ou bebe (par) do que o ônibus tem. tem(coisa) -> bool. -> "pratos" | "comida" | "coxinha" | "filtro" | "agua" | nil
local COME, BEBE = { "pratos", "comida", "coxinha" }, { "filtro", "agua" }
function R.refeicao(vez, tem)
	for _, k in ipairs(vez % 2 == 1 and COME or BEBE) do
		if tem(k) then return k end
	end
	return nil
end

-- pegadas: por onde quem chamou andou desde que desceu do ônibus. A pessoa volta por elas, então nunca atravessa parede -----------------------
local function cruza(a, b, c, d)
	local rx, rz, sx, sz = b[1] - a[1], b[3] - a[3], d[1] - c[1], d[3] - c[3]
	local k = rx * sz - rz * sx
	if math.abs(k) < 1e-9 then return nil end
	local t = ((c[1] - a[1]) * sz - (c[3] - a[3]) * sx) / k
	local u = ((c[1] - a[1]) * rz - (c[3] - a[3]) * rx) / k
	if t < 0 or t > 1 or u < 0 or u > 1 then return nil end
	return { a[1] + rx * t, a[2] + (b[2] - a[2]) * t, a[3] + rz * t }
end
local function corta(t, n) for k = #t, n + 1, -1 do t[k] = nil end end

--- Mais uma pegada. Voltas são apagadas: cruzou o próprio caminho, ou pisou de novo no mesmo lugar, o laço some.
function R.marca(t, x, y, z)
	local u = t[#t]
	if u and (u[1] - x) ^ 2 + (u[3] - z) ^ 2 < R.PASSADA ^ 2 then return end
	local novo = { x, y, z }
	for i = 1, #t - 2 do
		if (t[i][1] - x) ^ 2 + (t[i][3] - z) ^ 2 < R.PERTO ^ 2 then
			corta(t, i)
			break
		end
		local q = cruza(t[i], t[i + 1], u, novo)
		if q then
			corta(t, i)
			table.insert(t, q)
			break
		end
	end
	table.insert(t, novo)
	if #t > R.PEGADAS then table.remove(t, 1) end
end

--- Caminho de `de` até `ate` ({ x, y, z }): reto quando livre(a, b), senão pelas pegadas, de trás para a frente, cortando onde dá para ver.
function R.caminho(de, ate, pegadas, livre)
	local c = { de }
	if not livre(de, ate) then
		for i = #pegadas, 1, -1 do table.insert(c, pegadas[i]) end
	end
	table.insert(c, ate)
	local r, i = { c[1] }, 1
	while i < #c do
		local k = #c
		while k > i + 1 and not livre(c[i], c[k]) do k = k - 1 end
		i = k
		table.insert(r, c[i])
	end
	return R.mede(r)
end

--- Guarda quanto já se andou em cada ponto.
function R.mede(c)
	c.ate = { 0 }
	for i = 2, #c do
		local a, b = c[i - 1], c[i]
		c.ate[i] = c.ate[i - 1] + math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2 + (b[3] - a[3]) ^ 2)
	end
	c.comp = c.ate[#c]
	return c
end

--- Onde se está depois de andar d. -> x, y, z, giro (radianos; frente = -Z), chegou
function R.em(c, d)
	local n = #c
	if n == 1 then return c[1][1], c[1][2], c[1][3], 0, true end
	local i = 2
	while i < n and c.ate[i] < d do i = i + 1 end
	while i > 2 and c.ate[i] - c.ate[i - 1] < 1e-6 do i = i - 1 end
	local a, b = c[i - 1], c[i]
	local k = math.max(0, math.min(1, (d - c.ate[i - 1]) / math.max(1e-6, c.ate[i] - c.ate[i - 1])))
	return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, math.atan2(a[1] - b[1], a[3] - b[3]), d >= c.comp
end

--- O caminho vai para os aparelhos num atributo de texto.
function R.escreve(c)
	local r = {}
	for _, p in ipairs(c) do table.insert(r, string.format("%.1f %.1f %.1f", p[1], p[2], p[3])) end
	return table.concat(r, ";")
end
function R.le(texto)
	local c = {}
	for x, y, z in string.gmatch(texto or "", "(%-?[%d%.]+) (%-?[%d%.]+) (%-?[%d%.]+)") do table.insert(c, { tonumber(x), tonumber(y), tonumber(z) }) end
	return #c > 0 and R.mede(c) or nil
end

-- por dentro do ônibus: porta -> degraus -> corredor -> lugar, em coordenadas do ônibus ---------------------------------------------------------
R.CORREDOR = 1.0
R.CHAO = { 1.75, 14.2, 58 } -- onde o cachorro deita: x, z, giro
local ENTRA = {
	F = { { 9.2, 0, -18.4 }, { 6.4, 2.25, -18.4 }, { 4.4, 3.1, -18.2 }, { 3.2, 3.9, -17.4 }, { 0.3, 3.9, -16 }, { 0.3, 3.9, -11 } },
	T = { { 9.2, 0, 3.5 }, { 6.4, 2.25, 3.5 }, { 4.4, 3.1, 3.5 }, { 3.2, 3.9, 3.5 } },
}
--- Do lado de fora da porta até o lugar (assento, ou nil = no chão). O último trecho é o de sentar.
function R.porDentro(porta, assento)
	local c = {}
	for _, p in ipairs(ENTRA[porta]) do table.insert(c, p) end
	local a = assento and O.ASSENTOS[assento]
	local x, z = R.CHAO[1], R.CHAO[2]
	if a then x, z = a[1], a[3] end
	local zc = math.min(z, 17.4)
	table.insert(c, { R.CORREDOR, O.PISO, porta == "T" and 4.2 or -10 })
	table.insert(c, { R.CORREDOR, O.PISO, a and zc - 0.6 or zc })
	if z > 19 then table.insert(c, { x, O.altura(x, z), 18.7 }) end
	table.insert(c, { x, O.altura(x, z), z })
	return R.mede(c)
end

-- conversa -----------------------------------------------------------------------------------------------------------------
--- O que dá para responder. q = { id, estado, flagra, roubou }; eu = { manda (dirige ou foi quem convidou), parado, sucata, carinho }
function R.opcoes(q, eu)
	local d = D.GENTE[q.id]
	if q.estado == "espera" then return { "vem", "revista", "nao" } end
	local r = {}
	if d.bicho then
		if eu.carinho then table.insert(r, "carinho") end
	else
		if q.id == "valdo" and q.flagra then
			if eu.sucata then table.insert(r, "troca") end
		else
			table.insert(r, "revista")
		end
	end
	if eu.manda and eu.parado then table.insert(r, "desce") end
	table.insert(r, "fecha")
	return r
end

--- Quem é, agora (o "cabo" muda de história depois que confessa).
function R.ficha(id, flagra)
	local d = D.GENTE[id]
	local x = flagra and d.depois or d
	return { nome = x.nome or d.nome, quem = x.quem or d.quem, diz = x.diz or d.diz, conta = x.conta or d.conta }
end

-- fim ----------------------------------------------------------------------------------------------------------------------
--- A frase do final conforme quem chegou junto. salvos = { id, ... } -> texto ou nil
function R.desfecho(salvos)
	local tem = {}
	for _, id in ipairs(salvos) do tem[id] = true end
	if #salvos == 0 then return nil end
	if tem.zefa and tem.bento then return "Dona Zefa e Bento chegaram juntos. Hoje tem bolo no abrigo." end
	if #salvos == 1 then return D.GENTE[salvos[1]].nome .. " chegou ao abrigo com vocês." end
	return #salvos .. " sobreviventes chegaram ao abrigo com vocês."
end

return R

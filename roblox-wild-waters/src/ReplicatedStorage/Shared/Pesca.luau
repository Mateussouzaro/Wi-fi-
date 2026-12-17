-- Wild Waters: REGRAS PURAS da pesca (sem Instances; servidor decide, cliente só desenha a prévia). Story: WILD-PESCA.
-- Fonte: design/peixes-venda-raridade.md (raridades, preço) e Config.PESCA/ESPECIES/RARIDADES/PESO/NIVEL.
-- Todo sorteio recebe rng: () -> [0, 1) (servidor: Random.new; testes: gerador com semente) => determinístico.
--   lance: forcaCarga (vai e vem) -> distancia -> validarLance (água funda, nada por cima) -> arco/vooT
--   espera: agenda (sombra, mordiscadas, fisgada)
--   peixe: rolarRaridade (só classes com espécie na região, chances renormalizadas) -> espécie -> peso (assimétrico) -> comprimento
--   briga: novaBriga/passoBriga (tensão x fôlego x linha; corridas; arrebenta/escapa/pego)
--   economia: preco = base × (peso / peso médio)^EXP_PESO × mult da raridade × bônus (design/economia.md); xp; nivelDe
local Config = require(script.Parent.Config)
local P = Config.PESCA
local Pesca = {}

local function lerp(a, b, t) return a + (b - a) * t end
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
local function numero(x) return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge end
local function arred(x, casas) local m = 10 ^ casas return math.floor(x * m + 0.5) / m end
Pesca.numero = numero

-- ----------------------------------------------------------------------------------------------- catálogo
local porId = {}
for _, e in ipairs(Config.ESPECIES) do porId[e.id] = e end
--- Espécie pelo id (ou nil).
function Pesca.especie(id) return porId[id] end

--- Peso da espécie na região (WILD-PEIXES): 1 = nativa, < 1 = visitante (chance menor), 0 = não ocorre. "*" = todas.
function Pesca.pesoRegiao(e, regiao)
	local r = e.regioes or {}
	return r[regiao] or r["*"] or 0
end

--- Noite pela hora do Lighting (Config.PESCA.NOITE = { início, fim }).
function Pesca.noite(hora)
	if not numero(hora) then return false end
	return hora >= P.NOITE[1] or hora < P.NOITE[2]
end

--- Ambiente da rolagem: { noite = bool, chuva = 0..1 } (hora = Lighting.ClockTime, chuva = Ambiente.chuva(t)).
function Pesca.ambiente(hora, chuva) return { noite = Pesca.noite(hora), chuva = numero(chuva) and chuva or 0 } end

--- A espécie pode sair neste ambiente? (condicao "noite_ou_chuva": só à noite ou com chuva >= CHUVA_MIN; sem amb = dia seco)
function Pesca.condicaoOk(e, amb)
	if e.condicao == "noite_ou_chuva" then
		return amb ~= nil and (amb.noite == true or (amb.chuva or 0) >= P.CHUVA_MIN)
	end
	return true
end

--- Espécies de uma raridade numa região (com peso > 0 e a condição atendida pelo ambiente amb).
function Pesca.especiesDe(regiao, raridade, amb)
	local t = {}
	for _, e in ipairs(Config.ESPECIES) do
		if e.raridade == raridade and Pesca.pesoRegiao(e, regiao) > 0 and Pesca.condicaoOk(e, amb) then table.insert(t, e) end
	end
	return t
end

--- Região de pesca do ponto (x, z) (Config.REGIOES[id].zonas; fora de todas = REGIAO_PADRAO). WILD-REGIAO2: x E z.
function Pesca.regiaoEm(x, z)
	z = z or 0
	for id, r in pairs(Config.REGIOES) do
		for _, q in ipairs(r.zonas or {}) do
			if x >= q.x0 and x <= q.x1 and z >= q.z0 and z <= q.z1 then return id end
		end
	end
	return Config.REGIAO_PADRAO
end

-- ----------------------------------------------------------------------------------------------- lance
--- Força da carga depois de t s segurando: 0 -> 1 em CARGA_T e volta (vai e vem, bom para toque).
function Pesca.forcaCarga(t)
	if not numero(t) or t <= 0 then return 0 end
	local c = (t / P.CARGA_T) % 2
	return c <= 1 and c or 2 - c
end

--- Distância horizontal do lance para a força f (0..1). alcance = multiplicador da vara (WILD-LOJAS; nil = 1).
function Pesca.distancia(f, alcance) return lerp(P.DIST_MIN, P.DIST_MAX * (alcance or 1), clamp(f, 0, 1)) end

--- Tempo de voo da boia para a distância d.
function Pesca.vooT(d)
	return lerp(P.VOO_T[1], P.VOO_T[2], clamp((d - P.DIST_MIN) / (P.DIST_MAX - P.DIST_MIN), 0, 1))
end

--- Ponto do arco (parábola) entre a ponta a e o ponto b em u (0..1); a altura extra é ARCO_ALTURA * distância.
function Pesca.arco(a, b, u)
	local d = math.sqrt((b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2)
	local h = P.ARCO_ALTURA * d
	return Vector3.new(lerp(a.X, b.X, u), lerp(a.Y, b.Y, u) + 4 * h * u * (1 - u), lerp(a.Z, b.Z, u))
end

--- Valida o lance. origem = posição do personagem (Vector3), dir = direção da mira (Vector3, só XZ conta),
--- forca 0..1. agua(x, z) -> nivel, profundidade (nil = sem água). bloqueado(ponto) -> true se algo cobre a água ali.
--- alcance = multiplicador da vara equipada (WILD-LOJAS; nil = 1).
--- -> true, ponto (na superfície), distancia | false, motivo ("argumento" | "direcao" | "terra" | "raso" | "bloqueado")
function Pesca.validarLance(origem, dir, forca, agua, bloqueado, alcance)
	if type(origem) ~= "table" and typeof(origem) ~= "Vector3" then return false, "argumento" end
	if (type(dir) ~= "table" and typeof(dir) ~= "Vector3") or not numero(forca) then return false, "argumento" end
	if not (numero(dir.X) and numero(dir.Z) and numero(origem.X) and numero(origem.Z)) then return false, "argumento" end
	if forca < 0 or forca > 1 then return false, "argumento" end
	local m = math.sqrt(dir.X * dir.X + dir.Z * dir.Z)
	if m < 0.3 then return false, "direcao" end
	local f = math.max(forca, P.FORCA_MIN)
	local d = Pesca.distancia(f, alcance)
	local x, z = origem.X + dir.X / m * d, origem.Z + dir.Z / m * d
	local nivel, prof = agua(x, z)
	if not nivel then return false, "terra" end
	if (prof or 0) < P.PROF_MIN then return false, "raso" end
	local ponto = Vector3.new(x, nivel, z)
	if bloqueado and bloqueado(ponto) then return false, "bloqueado" end
	return true, ponto, d
end

--- Mira automática (WILD-EXPERIENCIA): o lance caiu fora d'água. Procura, entre os lances possíveis (ângulos de
--- EXPERIENCIA.MIRA.PASSO_ANGULO em volta, forças de PASSO_FORCA), o ponto VÁLIDO mais perto do ponto mirado.
--- -> dir (Vector3 unitário), forca, ponto, distancia | nil (nenhuma água ao alcance)
function Pesca.mirarAgua(origem, dir, forca, agua, bloqueado, alcance)
	if typeof(origem) ~= "Vector3" and type(origem) ~= "table" then return nil end
	local M = Config.EXPERIENCIA.MIRA
	local dx, dz = 0, -1
	if (typeof(dir) == "Vector3" or type(dir) == "table") and numero(dir.X) and numero(dir.Z) then
		local m = math.sqrt(dir.X * dir.X + dir.Z * dir.Z)
		if m >= 0.3 then dx, dz = dir.X / m, dir.Z / m end
	end
	local f0 = clamp(numero(forca) and forca or 0, P.FORCA_MIN, 1)
	local d0 = Pesca.distancia(f0, alcance)
	local ax, az = origem.X + dx * d0, origem.Z + dz * d0
	local a0 = math.atan2(dz, dx)
	local cands = {}
	for k = 0, 359, M.PASSO_ANGULO do
		local f = P.FORCA_MIN
		while f <= 1 + 1e-9 do
			local a = a0 + math.rad(k)
			local d = Pesca.distancia(f, alcance)
			local x, z = origem.X + math.cos(a) * d, origem.Z + math.sin(a) * d
			table.insert(cands, { a = a, f = math.min(f, 1), e = (x - ax) ^ 2 + (z - az) ^ 2, i = #cands + 1 })
			f += M.PASSO_FORCA
		end
	end
	table.sort(cands, function(p, q) if p.e ~= q.e then return p.e < q.e end return p.i < q.i end)
	for _, c in ipairs(cands) do
		local v = Vector3.new(math.cos(c.a), 0, math.sin(c.a))
		local ok, ponto, dist = Pesca.validarLance(origem, v, c.f, agua, bloqueado, alcance)
		if ok then return v, c.f, ponto, dist end
	end
	return nil
end

-- ----------------------------------------------------------------------------------------------- espera
--- Agenda da espera (tempos em s desde que a boia pousou), em ordem:
--- { { t, "sombra" }, { t, "mordida" } x n, { t, "fisgada" } }
function Pesca.agenda(rng)
	local espera = lerp(P.ESPERA[1], P.ESPERA[2], rng())
	local n = P.MORDIDAS[1] + math.floor(rng() * (P.MORDIDAS[2] - P.MORDIDAS[1] + 1))
	n = math.min(n, P.MORDIDAS[2])
	local ini, fim = espera * 0.4, espera - 0.45
	local t = {}
	local primeira = math.huge
	for i = 1, n do
		local tm = lerp(ini, fim, (i - 1 + rng() * 0.8) / n)
		primeira = math.min(primeira, tm)
		table.insert(t, { tm, "mordida" })
	end
	table.insert(t, 1, { math.max(0.3, primeira - P.SOMBRA_ANTES), "sombra" })
	table.insert(t, { espera, "fisgada" })
	table.sort(t, function(a, b) return a[1] < b[1] end)
	return t, espera
end

-- ----------------------------------------------------------------------------------------------- peixe
--- Peso médio da espécie (média da distribuição assimétrica) = mín + (máx - mín) / (ASSIMETRIA + 1).
function Pesca.pesoMedio(e) return e.peso[1] + (e.peso[2] - e.peso[1]) / (Config.PESO.ASSIMETRIA + 1) end

--- Peso sorteado (kg, CASAS decimais), sempre dentro de [mín, máx].
function Pesca.rolarPeso(e, rng)
	local u = clamp(rng(), 0, 1)
	return clamp(arred(e.peso[1] + (e.peso[2] - e.peso[1]) * u ^ Config.PESO.ASSIMETRIA, Config.PESO.CASAS), e.peso[1], e.peso[2])
end

--- Comprimento em cm (inteiro) para kg (WILD-PEIXES): interpolação em kg^(1/3) entre as faixas reais da espécie
--- (peso[1] -> comp[1], peso[2] -> comp[2]): sempre dentro de [comp[1], comp[2]].
function Pesca.comprimento(e, kg)
	local a, b = e.peso[1] ^ (1 / 3), e.peso[2] ^ (1 / 3)
	local u = b > a and clamp((clamp(kg, e.peso[1], e.peso[2]) ^ (1 / 3) - a) / (b - a), 0, 1) or 0
	return math.floor(lerp(e.comp[1], e.comp[2], u) + 0.5)
end

--- Raridades possíveis na região (com espécie no ambiente amb) e a soma das chances. fator[i] = min(1, soma dos pesos
--- das espécies da classe na região): uma classe só de visitantes (peso 0,3) sai com 0,3 x a chance. -> { idx }, total, fator
function Pesca.raridadesDe(regiao, amb)
	local t, soma, fator = {}, 0, {}
	for i, r in ipairs(Config.RARIDADES) do
		local w = 0
		for _, e in ipairs(Pesca.especiesDe(regiao, i, amb)) do
			w += Pesca.pesoRegiao(e, regiao)
		end
		if w > 0 then
			table.insert(t, i)
			fator[i] = math.min(1, w)
			soma += r.chance * fator[i]
		end
	end
	return t, soma, fator
end

--- Peso de cada raridade com a sorte (WILD-LOJAS: vara + molinete + isca): chance_i × fator_i × (1 + sorte × (i - 1)).
--- sorte 0 = as chances do design. fator (opcional, Pesca.raridadesDe) = visitantes. -> { [i] = peso }
function Pesca.pesosRaridade(lista, sorte, fator)
	local t = {}
	sorte = numero(sorte) and math.max(0, sorte) or 0
	for _, i in ipairs(lista) do t[i] = Config.RARIDADES[i].chance * (fator and fator[i] or 1) * (1 + sorte * (i - 1)) end
	return t
end

--- Sorteia a raridade (índice em Config.RARIDADES) entre as classes da região (chances renormalizadas).
--- sorte (opcional) aumenta o peso das classes altas (Pesca.pesosRaridade); amb = Pesca.ambiente (noite/chuva).
function Pesca.rolarRaridade(regiao, rng, sorte, amb)
	local lista, _, fator = Pesca.raridadesDe(regiao, amb)
	if #lista == 0 then return nil end
	local pesos = Pesca.pesosRaridade(lista, sorte, fator)
	local soma = 0
	for _, i in ipairs(lista) do
		soma += pesos[i]
	end
	local u = clamp(rng(), 0, 0.999999) * soma
	for _, i in ipairs(lista) do
		u -= pesos[i]
		if u < 0 then return i end
	end
	return lista[#lista]
end

--- Peixe completo para a região: { especie, raridade, peso, comp }. amb (opcional) = Pesca.ambiente (noite/chuva).
--- mods (opcional, WILD-LOJAS: Loja.modsPeixe) = { sorte, especies = { [id] = multiplicador da chance da espécie } }.
--- Dentro da classe a espécie sai pelo peso na região (visitantes menos) x o multiplicador da isca.
function Pesca.rolarPeixe(regiao, rng, mods, amb)
	mods = mods or {}
	local r = Pesca.rolarRaridade(regiao, rng, mods.sorte, amb) or 1
	local lista = Pesca.especiesDe(regiao, r, amb)
	local u = clamp(rng(), 0, 0.999999)
	local function w(x) return Pesca.pesoRegiao(x, regiao) * ((mods.especies and mods.especies[x.id]) or 1) end
	local soma = 0
	for _, x in ipairs(lista) do
		soma += w(x)
	end
	u *= soma
	local e
	for _, x in ipairs(lista) do
		u -= w(x)
		if u < 0 then e = x break end
	end
	e = e or lista[#lista] or Config.ESPECIES[1]
	return Pesca.peixeDe(e, rng)
end

--- Peixe da espécie e (peso sorteado, comprimento pelo peso). Usado pela rolagem e pelo smoke (captura forçada).
function Pesca.peixeDe(e, rng)
	local kg = Pesca.rolarPeso(e, rng)
	return { especie = e.id, raridade = e.raridade, peso = kg, comp = Pesca.comprimento(e, kg) }
end

--- Fator do peso no preço (WILD-TEMPO-ECONOMIA): (peso / peso médio)^VENDA.EXP_PESO.
function Pesca.fatorPeso(e, kg) return (kg / Pesca.pesoMedio(e)) ^ (Config.VENDA.EXP_PESO or 1) end

--- Preço de venda (moedas, inteiro >= 1): base × fatorPeso × mult × bônus (design/economia.md). nil se o peixe for inválido.
function Pesca.preco(p, bonus)
	local e = p and porId[p.especie]
	local r = p and Config.RARIDADES[p.raridade]
	if not e or not r or not numero(p.peso) or p.peso <= 0 then return nil end
	return math.max(1, math.floor(e.base * Pesca.fatorPeso(e, p.peso) * r.mult * (bonus or Config.VENDA.BONUS_EVENTO) + 0.5))
end

--- XP da captura: XP_BASE × raridade.xp × (peso / médio)^0.5 (inteiro >= 1).
function Pesca.xp(p)
	local e = porId[p.especie]
	local r = Config.RARIDADES[p.raridade]
	if not e or not r then return 0 end
	return math.max(1, math.floor(P.XP_BASE * r.xp * math.sqrt(p.peso / Pesca.pesoMedio(e)) + 0.5))
end

--- XP para ir do nível n ao n+1.
function Pesca.xpDoNivel(n) return math.floor(Config.NIVEL.BASE * n ^ Config.NIVEL.EXP + 0.5) end

--- Nível pelo XP total. -> nivel, xp dentro do nível, xp para o próximo
function Pesca.nivelDe(xp)
	local n = 1
	xp = math.max(0, math.floor(tonumber(xp) or 0))
	while n < Config.NIVEL.MAX and xp >= Pesca.xpDoNivel(n) do
		xp -= Pesca.xpDoNivel(n)
		n += 1
	end
	return n, xp, Pesca.xpDoNivel(n)
end

-- ----------------------------------------------------------------------------------------------- briga
--- Começa a briga com o peixe (de Pesca.rolarPeixe) a `dist` studs. vara = Config.VARA (ou molinete melhor).
function Pesca.novaBriga(peixe, dist, vara)
	local e = porId[peixe.especie] or Config.ESPECIES[1]
	vara = vara or Config.VARA
	local puxao = e.briga.forca * (peixe.peso / Pesca.pesoMedio(e)) ^ P.PUXAO_PESO
	return { T = (P.VERDE[1] + P.VERDE[2]) / 2, E = 1, D = dist, D0 = dist, folga = 0, corrida = 0, corridaForca = 0,
		puxao = puxao, e = e, vara = vara, t = 0, resultado = nil }
end

--- Na zona verde?
function Pesca.verde(T) return T >= P.VERDE[1] and T <= P.VERDE[2] end

--- Um passo da briga (dt s; segurando = botão REEL apertado). Muda e devolve b; b.resultado vira
--- "pego" | "arrebentou" | "escapou" quando acaba (depois disso não muda mais).
function Pesca.passoBriga(b, segurando, dt, rng)
	if b.resultado or not numero(dt) or dt <= 0 then return b end
	dt = math.min(dt, 0.25)
	b.t += dt
	local c = b.e.briga.corrida
	-- corridas: chance por segundo, maior com o peixe descansado
	if b.corrida <= 0 then
		if rng() < c.chance * (0.3 + 0.7 * b.E) * dt then
			b.corrida = c.duracao * (0.7 + 0.6 * rng())
			b.corridaForca = c.forca
		end
	else
		b.corrida = math.max(0, b.corrida - dt)
	end
	local correndo = b.corrida > 0
	local puxao = b.puxao * (0.45 + 0.55 * b.E) + (correndo and b.corridaForca or 0)
	local alvo = segurando and (P.ALVO_SEGURA + puxao) or (P.ALVO_SOLTO + puxao * P.SOLTO_PUXAO)
	alvo = alvo / (b.vara.TENSAO or 1)
	b.T += (alvo - b.T) * math.min(1, P.RESPOSTA * dt)
	-- linha: segurando recolhe (mais rápido com o peixe cansado); corrida leva linha; solto o peixe se afasta
	if segurando then
		b.D -= P.RECOLHER * (b.vara.RECOLHER or 1) * (1 - 0.5 * b.E) * dt
	end
	if correndo then
		b.D += c.linha * dt
	elseif not segurando then
		b.D += P.SOLTA_LINHA * b.E * dt
	end
	-- fôlego
	local gasto = (Pesca.verde(b.T) and P.CANSA_VERDE or P.CANSA_FORA) * (correndo and 1.5 or 1)
	b.E = math.max(0, b.E - gasto * dt / b.e.briga.folego)
	-- folga
	if b.T < P.VERDE[1] then
		b.folga += dt
	else
		b.folga = 0
	end
	if b.T >= 1 then
		b.resultado = "arrebentou"
	elseif b.folga >= P.FOLGA_T or b.D >= P.LINHA_MAX then
		b.resultado = "escapou"
	elseif b.D <= P.POUSO then
		b.resultado = "pego"
	end
	return b
end

return Pesca

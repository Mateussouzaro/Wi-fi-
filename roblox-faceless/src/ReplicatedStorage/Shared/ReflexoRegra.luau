-- ReflexoRegra: a etapa "identificar a imitação", PURA (Story: FACELESS-SISTEMAS). Digitado o código, o saguão apaga e quatro reflexos de quem
-- está vivo ficam de pé no escuro (sozinho: quatro de você). Reflexo obedece ao dono: a lanterna acende e apaga com a dele, agacha e cai com
-- ele, vira para ele e segura a lanterna na outra mão, como no espelho. Um dos quatro é ele: não pisca, não agacha, encara quem estiver mais
-- perto, segura a lanterna na mão direita e, com o tempo, repete sempre a mesma frase, chega mais perto sem som quando ninguém olha e entorta a
-- cabeça. Apontou o certo: o elevador abre. Errou: ele vem. Três erros ou tempo demais: o elevador abre assim mesmo, com ele atrás.
local R = {}
R.CAMPOS = { "lanterna", "agachado", "caido" } -- o que um reflexo copia do dono

local function embaralhar(t, rng)
	for i = #t, 2, -1 do
		local j = math.floor(rng() * i) + 1
		t[i], t[j] = t[j], t[i]
	end
	return t
end
local function entre(f, rng) return f[1] + (f[2] - f[1]) * rng() end

--- etapa nova -> { fase = "apaga" | "roda" | "castigo" | "certo" | "fim", erros, rodas, tempo, livre, figuras }
function R.nova() return { fase = "apaga", erros = 0, rodas = 0, tempo = 0, livre = math.huge, desde = 0, figuras = {} } end

--- quatro figuras novas, uma delas falsa. donos = { { id, pos, lanterna, agachado, caido } } em pé; pontos = { Vector3 }; imita = o falso também pisca, tarde
function R.sortear(st, donos, pontos, C, rng, agora, imita)
	local livres, perto = {}, {}
	for _, p in ipairs(pontos) do
		local d = math.huge
		for _, g in ipairs(donos) do d = math.min(d, (Vector3.new(p.X, 0, p.Z) - Vector3.new(g.pos.X, 0, g.pos.Z)).Magnitude + math.abs(p.Y - g.pos.Y) / 4) end
		table.insert(d >= C.LONGE and livres or perto, p) -- ninguém ganha um reflexo em cima do nariz
	end
	embaralhar(livres, rng)
	while #livres < C.QUANTOS and #perto > 0 do table.insert(livres, table.remove(perto)) end
	local fila, falso = embaralhar(table.clone(donos), rng), math.floor(rng() * C.QUANTOS) + 1
	st.figuras = {}
	for i = 1, math.min(C.QUANTOS, #livres) do
		local dono = fila[(i - 1) % #fila + 1]
		local f = { i = i, dono = dono.id, falso = i == falso, pos = livres[i], visto = {}, fila = {}, passos = 0 }
		f.tarde = f.falso and imita == true
		f.atraso = entre(f.tarde and C.TARDE or C.ATRASO, rng)
		for _, k in ipairs(R.CAMPOS) do f[k], f.visto[k] = dono[k] == true, dono[k] == true end
		st.figuras[i] = f
	end
	st.fase, st.rodas, st.tempo, st.desde, st.livre = "roda", st.rodas + 1, 0, agora, agora + C.ESPERA
	return st.figuras
end

--- o que o dono faz chega ao reflexo com um pequeno atraso, cada piscada inteira; o falso não obedece -> mudou agora?
function R.obedecer(f, dono, agora)
	for _, k in ipairs(R.CAMPOS) do
		local v = dono[k] == true
		if v ~= f.visto[k] then
			f.visto[k] = v
			if not f.falso or (f.tarde and k == "lanterna") then table.insert(f.fila, { em = agora + f.atraso, k = k, v = v }) end
		end
	end
	local mudou = false
	while f.fila[1] and agora >= f.fila[1].em do
		local x = table.remove(f.fila, 1)
		if f[x.k] ~= x.v then f[x.k], mudou = x.v, true end
	end
	return mudou
end

--- para onde a figura se vira: o reflexo para o dono, ele para quem estiver mais perto. gente = { { id, pos } } -> Vector3 | nil
function R.mirar(f, gente)
	local melhor, bd = nil, math.huge
	for _, g in ipairs(gente) do
		local d = (g.pos - f.pos).Magnitude
		if not f.falso and g.id == f.dono then return g.pos end
		if f.falso and d < bd then melhor, bd = g.pos, d end
	end
	return melhor
end

--- sinais que o falso vai dando com o tempo; cada erro adianta todos -> { dica, fala, anda, inclina = 0 a 1 }
function R.sinais(st, C)
	local t = st.tempo + st.erros * C.ADIANTA
	return { dica = t >= C.DICA, fala = t >= C.FALA, anda = t >= C.ANDA, inclina = math.clamp((t - C.INCLINA) / C.INCLINA_S, 0, 1) }
end

--- passo escondido do falso na direção de alguém, sem encostar -> Vector3 | nil. livre(p) = cabe ali e ninguém vê nem o ponto velho nem o novo
function R.chegar(f, alvo, C, livre)
	local d = Vector3.new(alvo.X - f.pos.X, 0, alvo.Z - f.pos.Z)
	local anda = math.min(C.ANDA_PASSO, d.Magnitude - C.ANDA_PERTO)
	if anda < 1 or math.abs(alvo.Y - f.pos.Y) > 7 then return nil end
	local p = f.pos + d.Unit * anda
	return livre(p) and p or nil
end

--- alguém apontou a figura i (nil = o tempo acabou) -> "certo" | "errado" (ele vem, depois a roda recomeça) | "ultimo" | nil (ainda não vale)
function R.apontar(st, i, agora, C)
	if st.fase ~= "roda" or (i and (agora < st.livre or not st.figuras[i])) then return nil end
	st.desde = agora
	if i and st.figuras[i].falso then
		st.fase = "certo"
		return "certo"
	end
	st.erros = st.erros + 1
	st.fase = st.erros >= C.CHANCES and "fim" or "castigo"
	return st.fase == "fim" and "ultimo" or "errado"
end

--- a caçada depois de um erro já pode acabar? cacando = ele persegue alguém agora; perto = tem gente em pé no saguão
function R.volta(st, agora, cacando, perto, C)
	local t = agora - st.desde
	if st.fase ~= "castigo" or t < C.CASTIGO[1] then return false end
	return t >= C.CASTIGO[2] or (not cacando and (perto or t >= C.CASTIGO[1] + C.VOLTA))
end

--- de onde ele surge quando erram: o lugar do falso, se não for em cima de alguém; senão o ponto do saguão a uma distância justa
function R.surge(f, pontos, gente, C)
	local melhor, nota = f.pos, -math.huge
	local function ver(p, bonus)
		local d = math.huge
		for _, g in ipairs(gente) do d = math.min(d, (g.pos - p).Magnitude) end
		local n = d < C.SURGE[1] and -1000 + d or bonus - math.abs(d - C.SURGE[2])
		if n > nota then melhor, nota = p, n end
	end
	ver(f.pos, 12)
	for _, p in ipairs(pontos) do ver(p, 0) end
	return melhor
end

return R

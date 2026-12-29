-- SalasRegra: as salas do terminal (PURO, Story: LASTBUS-SALAS). Uma plataforma = uma sala = um ônibus, de 1 a 12 pessoas.
--   VAZIA -> ABERTA (alguém criou) -> SAINDO (contagem; o anfitrião pode cancelar) -> VIAJANDO (travada) -> VAZIA quando todos saíram do
--   servidor, ou ABERTA de novo se o Roblox não conseguiu levar. Quem cria é o anfitrião; saiu, o próximo da fila assume.
-- Motivos de recusa são chaves de Textos.SALAS. Modules/Terminal executa o que Regra.passo devolve.
local R = {}

local function limpa(s)
	s.ids, s.fora = {}, {}
	s.estado, s.tam, s.amigos, s.codigo = "VAZIA", 0, false, nil
	s.fim, s.trava, s.visto, s.segura = nil, nil, 0, false
	s.trajeto = nil
	return s
end
function R.nova(id) return limpa({ id = id, viagens = 0, falhas = 0 }) end

function R.tem(s, uid) return table.find(s.ids, uid) ~= nil end
function R.dono(s) return s.ids[1] end
function R.cheia(s) return s.tam > 0 and #s.ids >= s.tam end

local function tamanhoValido(n, cfg) return type(n) == "number" and n == n and n % 1 == 0 and n >= 1 and n <= cfg.MAX end

--- lotou: a contagem começa sozinha (a sala de uma pessoa sai quase na hora)
local function lotou(s, agora, cfg)
	if s.estado == "ABERTA" and R.cheia(s) and not s.segura then
		s.estado, s.fim = "SAINDO", agora + (s.tam == 1 and cfg.JA or cfg.CHEIA)
	end
end

--- Abre a sala vazia com `uid` de anfitrião. -> ok, motivo ("ocupada" | "invalido")
function R.criar(s, uid, tam, amigos, codigo, agora, cfg)
	if s.estado ~= "VAZIA" then return false, "ocupada" end
	if not tamanhoValido(tam, cfg) then return false, "invalido" end
	s.ids, s.fora = { uid }, {}
	s.estado, s.tam, s.amigos, s.codigo, s.visto, s.segura = "ABERTA", tam, amigos == true, codigo, agora, false
	s.trajeto = cfg.TRAJETO
	lotou(s, agora, cfg)
	return true
end

--- passe = { amigo = é amigo do anfitrião, codigo = o que digitou ou veio no convite }. -> ok, motivo ("ja" | "vazia" | "saiu" | "cheia" | "fora" | "amigos")
function R.entrar(s, uid, passe, agora, cfg)
	passe = passe or {}
	if R.tem(s, uid) then return false, "ja" end
	if s.estado == "VAZIA" then return false, "vazia" end
	if s.estado == "VIAJANDO" then return false, "saiu" end
	if s.fora[uid] then return false, "fora" end
	if R.cheia(s) then return false, "cheia" end
	if s.amigos and passe.amigo ~= true and (s.codigo == nil or passe.codigo ~= s.codigo) then return false, "amigos" end
	table.insert(s.ids, uid)
	s.segura = false
	lotou(s, agora, cfg)
	return true
end

--- forcado = saiu do servidor (vale até com a sala viajando). -> ok, motivo; terceiro valor = novo anfitrião, se mudou
function R.sair(s, uid, forcado, agora)
	local i = table.find(s.ids, uid)
	if not i then return false, "nenhuma" end
	if s.estado == "VIAJANDO" and not forcado then return false, "saiu" end
	table.remove(s.ids, i)
	if #s.ids == 0 then
		limpa(s)
		return true
	end
	if s.estado == "SAINDO" then s.estado, s.fim = "ABERTA", nil end -- a turma mudou: quem ficou decide de novo
	s.segura = false
	if i == 1 then
		s.visto = agora or 0
		return true, nil, s.ids[1]
	end
	return true
end

local function soDono(s, uid)
	if R.dono(s) ~= uid then return false, "dono" end
	if s.estado ~= "ABERTA" then return false, "saindo" end
	return true
end

function R.tamanho(s, uid, n, agora, cfg)
	local ok, m = soDono(s, uid)
	if not ok then return false, m end
	if not tamanhoValido(n, cfg) then return false, "invalido" end
	if n < #s.ids then return false, "gente" end
	s.visto = agora
	if n ~= s.tam then
		s.tam, s.segura = n, #s.ids >= n -- diminuir até lotar não é pedido de partida: quem parte é o anfitrião
	end
	return true
end

function R.privada(s, uid, sim, agora)
	local ok, m = soDono(s, uid)
	if not ok then return false, m end
	s.amigos, s.visto = sim == true, agora
	return true
end

--- Até onde esta turma vai: "curta" ou "longa" (Config.VIAGENS).
function R.trajeto(s, uid, id, agora, cfg)
	local ok, m = soDono(s, uid)
	if not ok then return false, m end
	if not table.find(cfg.TRAJETOS, id) then return false, "invalido" end
	s.trajeto, s.visto = id, agora
	return true
end

--- O anfitrião tira alguém; essa pessoa não volta para esta sala.
function R.tirar(s, uid, alvo, agora)
	local ok, m = soDono(s, uid)
	if not ok then return false, m end
	local i = table.find(s.ids, alvo)
	if not i or alvo == uid then return false, "nenhuma" end
	table.remove(s.ids, i)
	s.fora[alvo], s.visto, s.segura = true, agora, false
	return true
end

function R.partir(s, uid, agora, cfg)
	local ok, m = soDono(s, uid)
	if not ok then return false, m end
	s.estado, s.fim, s.visto = "SAINDO", agora + (#s.ids == 1 and cfg.JA or cfg.CONTAGEM), agora
	return true
end

function R.cancelar(s, uid, agora)
	if R.dono(s) ~= uid then return false, "dono" end
	if s.estado ~= "SAINDO" then return false, "nenhuma" end
	s.estado, s.fim, s.segura, s.visto = "ABERTA", nil, true, agora
	return true
end

--- O Roblox não levou: quem ainda está aqui volta para a sala aberta.
function R.falhou(s, agora)
	if s.estado ~= "VIAJANDO" then return false end
	s.falhas, s.trava = s.falhas + 1, nil
	if #s.ids == 0 then limpa(s) else s.estado, s.fim, s.segura, s.visto = "ABERTA", nil, true, agora end
	return true
end

--- -> eventos { tipo = "viajar" | "falhou", ids } | { tipo = "dono", uid = novo anfitrião, antes }
function R.passo(s, agora, cfg)
	local ev = {}
	if s.estado == "SAINDO" and agora >= s.fim then
		s.estado, s.fim, s.trava, s.viagens = "VIAJANDO", nil, agora + cfg.TRAVA, s.viagens + 1
		table.insert(ev, { tipo = "viajar", ids = table.clone(s.ids) })
	elseif s.estado == "VIAJANDO" and agora >= s.trava then
		local ids = table.clone(s.ids)
		R.falhou(s, agora)
		table.insert(ev, { tipo = "falhou", ids = ids })
	elseif s.estado == "ABERTA" and #s.ids > 1 and agora - s.visto > cfg.PARADO then -- anfitrião sumiu com a turma esperando
		local antes = table.remove(s.ids, 1)
		table.insert(s.ids, antes)
		s.visto = agora
		table.insert(ev, { tipo = "dono", uid = s.ids[1], antes = antes })
	end
	return ev
end

--- O que todo mundo pode ver (atributos de ReplicatedStorage.Salas.SalaN). O código nunca vai aqui: só para quem está na sala.
function R.resumo(s)
	local ids = {}
	for i, uid in ipairs(s.ids) do ids[i] = string.format("%.0f", uid) end
	return { Estado = s.estado, N = #s.ids, Tam = s.tam, Dono = s.ids[1] or 0, Fim = s.fim or 0, Amigos = s.amigos, Trajeto = s.trajeto or "", Ids = table.concat(ids, ",") }
end

--- Código de quatro algarismos que nenhuma sala da lista usa. sorte() = 0..1
function R.codigo(salas, sorte)
	local usados = {}
	for _, s in ipairs(salas) do if s.codigo then usados[s.codigo] = true end end
	local c = 1000 + math.floor(sorte() * 9000) % 9000
	while usados[c] do c = 1000 + (c - 1000 + 1) % 9000 end
	return c
end
--- texto ou número digitado -> código válido | nil
function R.lerCodigo(v)
	if type(v) == "string" then v = tonumber((string.gsub(v, "%D", ""))) end
	if type(v) == "number" and v % 1 == 0 and v >= 1000 and v <= 9999 then return v end
	return nil
end

--- Bagagem da viagem: o servidor da partida lê de volta com lerDados (o aparelho do jogador carrega isto, então nada aqui vale prêmio).
function R.dados(s, ids) return { v = 1, sala = s.id, trajeto = s.trajeto, jogadores = table.clone(ids) } end
--- -> { jogadores = { UserId }, trajeto } | nil quando não é uma bagagem nossa
function R.lerDados(d, max)
	if type(d) ~= "table" or type(d.jogadores) ~= "table" then return nil end
	local ids, visto = {}, {}
	for i, v in ipairs(d.jogadores) do
		if i > max or type(v) ~= "number" or v % 1 ~= 0 or visto[v] then return nil end
		visto[v] = true
		table.insert(ids, v)
	end
	if #ids == 0 then return nil end
	return { jogadores = ids, trajeto = type(d.trajeto) == "string" and d.trajeto or nil }
end

return R

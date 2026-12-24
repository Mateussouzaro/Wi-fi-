-- Capitulo: as regras do Capítulo 1, "Entraram quatro", PURAS (Story: FACELESS-SISTEMAS). O servidor (Modules/Partida) valida distância e
-- estado do jogador, chama estas funções e muda o mundo conforme o que elas devolvem. Tudo é sorteado no começo e fica só no servidor.
--   chave -> energia (2 geradores) -> fusiveis (um em cada zona de HotelDados.ZONAS, na caixa do saguão) -> gravacoes (3 fitas dão o código)
--   -> codigo (teclado do elevador) -> imitacao (apontar o reflexo falso no saguão) -> elevador (desce) -> fuga (segurar a alavanca, abrir o portão, cruzar a rampa) -> fim
local C = {}
C.ETAPAS = { "chave", "energia", "fusiveis", "gravacoes", "codigo", "imitacao", "elevador", "fuga", "fim" }
C.INDICE = {}
for i, e in ipairs(C.ETAPAS) do C.INDICE[e] = i end

local function um(lista, rng) return lista[math.floor(rng() * #lista) + 1] end

--- capítulo novo. D = HotelDados, cfg = Config.CAPITULO, n = quantos entraram, rng() -> [0, 1)
function C.novo(D, cfg, n, rng)
	local cap = { etapa = "chave", n = n, geradores = {}, fusiveis = {}, fitas = {}, erros = 0, portao = 0, embarcou = {}, historico = {}, docs = {} }
	cap.chave = { ponto = math.floor(rng() * #D.CHAVE) + 1, onde = "mundo" }
	for i = 1, cfg.GERADORES do cap.geradores[i] = false end
	for i, z in ipairs(D.ZONAS) do
		local q = um(z.salas, rng)
		cap.fusiveis[i] = { zona = z.id, quarto = q, ponto = math.floor(rng() * #D.FUSIVEIS[q]) + 1, onde = "mundo" }
	end
	-- código: a hora em que o relógio parou, o quarto onde ele bate na porta, quantos saíram (um a mais do que entrou)
	cap.codigo = { math.floor(rng() * 9) + 1, tonumber(um(D.ZONAS[1].salas, rng):sub(-1)), n + 1 }
	return cap
end

local function avancar(cap, etapa)
	assert(C.INDICE[etapa] == C.INDICE[cap.etapa] + 1, "Capitulo: etapa fora de ordem " .. cap.etapa .. " -> " .. etapa)
	cap.etapa = etapa
	table.insert(cap.historico, etapa)
	return etapa
end

--- pegou a chave de serviço -> nova etapa | nil, motivo
function C.pegarChave(cap)
	if cap.etapa ~= "chave" or cap.chave.onde ~= "mundo" then return nil, "etapa" end
	cap.chave.onde = "usada"
	return avancar(cap, "energia")
end

--- ligou o gerador i -> "ligou" | nova etapa ("fusiveis") | nil, motivo
function C.gerador(cap, i)
	if cap.etapa ~= "energia" then return nil, "etapa" end
	if cap.geradores[i] == nil then return nil, "invalido" end
	if cap.geradores[i] then return nil, "ja" end
	cap.geradores[i] = true
	for _, g in ipairs(cap.geradores) do if not g then return "ligou" end end
	return avancar(cap, "fusiveis")
end

--- fusível i: do mundo (ou do chão) para o bolso de quem = UserId. Pode ser achado antes da energia voltar.
function C.pegarFusivel(cap, i, quem)
	local f = cap.fusiveis[i]
	if not f or f.onde ~= "mundo" or C.INDICE[cap.etapa] > C.INDICE.fusiveis then return nil, "invalido" end
	f.onde = quem
	return "fusivel"
end

--- quantos fusíveis esta pessoa leva
function C.comigo(cap, quem)
	local n = 0
	for _, f in ipairs(cap.fusiveis) do if f.onde == quem then n = n + 1 end end
	return n
end

--- quem caiu de vez ou saiu larga os fusíveis no chão -> índices largados (o servidor os recoloca em pos)
function C.largar(cap, quem, pos)
	local t = {}
	for i, f in ipairs(cap.fusiveis) do
		if f.onde == quem then
			f.onde, f.pos = "mundo", pos
			table.insert(t, i)
		end
	end
	return t
end

function C.colocados(cap)
	local n = 0
	for _, f in ipairs(cap.fusiveis) do if f.onde == "caixa" then n = n + 1 end end
	return n
end

--- põe na caixa todos os fusíveis de quem -> quantos pôs, nova etapa ("gravacoes") | nil
function C.colocarFusiveis(cap, quem)
	if cap.etapa ~= "fusiveis" then return 0, nil, "etapa" end
	local n = 0
	for _, f in ipairs(cap.fusiveis) do
		if f.onde == quem then f.onde, n = "caixa", n + 1 end
	end
	if n == 0 then return 0, nil, "sem_fusivel" end
	return n, C.colocados(cap) == #cap.fusiveis and avancar(cap, "gravacoes") or nil
end

--- próxima fita ainda não vista (1 a 3) | nil
function C.proximaFita(cap, cfg)
	for i = 1, cfg.GRAVACOES do if not cap.fitas[i] then return i end end
	return nil
end

--- terminou de ver a fita i -> dígito revelado, nova etapa ("codigo") | nil
function C.viuFita(cap, i, cfg)
	if cap.etapa ~= "gravacoes" or i ~= C.proximaFita(cap, cfg) then return nil, nil, "etapa" end
	cap.fitas[i] = true
	return cap.codigo[i], i == cfg.GRAVACOES and avancar(cap, "codigo") or nil
end

--- teclado do elevador: lista de dígitos -> "imitacao" | nil, motivo ("errado" conta e faz barulho)
function C.digitar(cap, digitos)
	if cap.etapa ~= "codigo" then return nil, "etapa" end
	if type(digitos) ~= "table" or #digitos ~= #cap.codigo then return nil, "invalido" end
	for i, d in ipairs(cap.codigo) do
		if digitos[i] ~= d then
			cap.erros = cap.erros + 1
			return nil, "errado"
		end
	end
	return avancar(cap, "imitacao")
end

--- a etapa do saguão acabou: certo = alguém apontou a imitação (vale prêmio); senão o elevador abre assim mesmo -> "elevador" | nil
function C.identificar(cap, certo)
	if cap.etapa ~= "imitacao" then return nil end
	cap.descobriu = certo == true
	return avancar(cap, "elevador")
end

--- a cabine desceu e abriu na garagem
function C.desceu(cap) return cap.etapa == "elevador" and avancar(cap, "fuga") or nil end

--- alavanca do portão: segurando = alguém a segura; sobe em PORTAO_S segundos (PORTAO_SOLO para quem joga só) e fecha devagar se soltarem -> 0 a 1, abriu agora?
function C.alavanca(cap, segurando, dt, cfg)
	if cap.etapa ~= "fuga" then return 0, false end
	if cap.portao >= 1 then return 1, false end
	local total = cap.n == 1 and cfg.PORTAO_SOLO or cfg.PORTAO_S
	if segurando then cap.portao = math.min(1, cap.portao + dt / total) else cap.portao = math.max(0, cap.portao - cfg.PORTAO_VOLTA / total * dt) end
	return cap.portao, cap.portao >= 1
end

--- a partida acabou
function C.fim(cap) return cap.etapa == "fuga" and avancar(cap, "fim") or nil end

--- leu um documento (conta uma vez por partida) -> novo?
function C.documento(cap, id)
	if cap.docs[id] then return false end
	cap.docs[id] = true
	return true
end

--- 0 a 1 para o diretor de tensão
function C.progresso(cap)
	local i, parte = C.INDICE[cap.etapa], 0
	if cap.etapa == "fusiveis" then parte = C.colocados(cap) / #cap.fusiveis end
	return math.clamp((i - 1 + parte) / (#C.ETAPAS - 1), 0, 1)
end

--- zonas que ainda têm fusível por achar ("chao" = largado por quem caiu), na ordem dos dados
function C.faltam(cap)
	local t = {}
	for _, f in ipairs(cap.fusiveis) do if f.onde == "mundo" then table.insert(t, f.pos and "chao" or f.zona) end end
	return t
end

--- o que o cliente pode saber: objetivo = chave de Shared/Textos + números; o código só com os dígitos já revelados
function C.resumo(cap, cfg)
	local achados, ligados, dig = 0, 0, {}
	for _, f in ipairs(cap.fusiveis) do if f.onde ~= "mundo" then achados = achados + 1 end end
	for _, g in ipairs(cap.geradores) do if g then ligados = ligados + 1 end end
	for i = 1, cfg.CODIGO do dig[i] = cap.fitas[i] and cap.codigo[i] or -1 end
	local e, a, b = cap.etapa, nil, nil
	local texto = "obj_" .. e
	if e == "energia" then a, b = ligados, #cap.geradores
	elseif e == "fusiveis" then
		a, b = achados, #cap.fusiveis
		if achados == #cap.fusiveis then texto, a = "obj_caixa", C.colocados(cap) end
	elseif e == "gravacoes" then a, b = (C.proximaFita(cap, cfg) or cfg.GRAVACOES + 1) - 1, cfg.GRAVACOES
	elseif e == "fuga" and cap.portao >= 1 then texto = "obj_corra" end
	return { etapa = e, texto = texto, a = a, b = b, faltam = e == "fusiveis" and C.faltam(cap) or nil, codigo = dig, portao = math.floor(cap.portao * 100 + 0.5) / 100, geradores = table.clone(cap.geradores), colocados = C.colocados(cap), n = cap.n }
end

return C

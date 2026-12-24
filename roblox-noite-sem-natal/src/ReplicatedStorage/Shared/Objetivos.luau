-- NOITE SEM NATAL: objetivos do Capítulo 1 "A Chegada" (Story: NOITE-FATIA), lógica PURA e autoritativa no servidor:
-- 3 chaves de latão -> destrancar o portão da prefeitura -> 3 páginas do Diário do Prefeito -> chegar à torre do relógio.
local O = {}
O.ETAPAS = { "chaves", "portao", "paginas", "torre", "fim" }

--- sorteio = Mapa.sortear(...) (posições da rodada)
function O.novo(sorteio, cfg)
	local o = { etapa = "chaves", chaves = {}, paginas = {}, pilhas = {}, nChaves = 0, nPaginas = 0, cfg = cfg, ordemPaginas = {} }
	for i, p in ipairs(sorteio.chaves) do o.chaves[i] = { pos = p.pos, casa = p.casa, pego = false } end
	for i, p in ipairs(sorteio.paginas) do o.paginas[i] = { pos = p.pos, casa = p.casa, pego = false } end
	for i, p in ipairs(sorteio.pilhas or {}) do o.pilhas[i] = { pos = p.pos, casa = p.casa, pego = false } end
	return o
end

local function perto(item, pos, cfg)
	return pos == nil or (item.pos - pos).Magnitude <= cfg.DIST_PEGAR
end

--- pos = posição do jogador (validação de distância no servidor)
function O.pegarChave(o, i, pos)
	local c = o.chaves[i]
	if o.etapa ~= "chaves" then return false, "etapa" end
	if not c or c.pego then return false, "inexistente" end
	if not perto(c, pos, o.cfg) then return false, "longe" end
	c.pego = true
	o.nChaves += 1
	if o.nChaves >= #o.chaves then o.etapa = "portao" end
	return true
end

function O.abrirPortao(o)
	if o.etapa ~= "portao" then return false, o.etapa == "chaves" and "faltam_chaves" or "etapa" end
	o.etapa = "paginas"
	return true
end

--- devolve o número da página no diário (ordem em que foram achadas)
function O.pegarPagina(o, i, pos)
	local p = o.paginas[i]
	if o.etapa ~= "paginas" then return false, "etapa" end
	if not p or p.pego then return false, "inexistente" end
	if not perto(p, pos, o.cfg) then return false, "longe" end
	p.pego = true
	o.nPaginas += 1
	table.insert(o.ordemPaginas, i)
	if o.nPaginas >= #o.paginas then o.etapa = "torre" end
	return true, o.nPaginas
end

function O.pegarPilha(o, i, pos)
	local p = o.pilhas[i]
	if not p or p.pego then return false, "inexistente" end
	if not perto(p, pos, o.cfg) then return false, "longe" end
	p.pego = true
	return true
end

function O.chegarTorre(o)
	if o.etapa ~= "torre" then return false, "etapa" end
	o.etapa = "fim"
	return true
end

--- texto do objetivo atual (HUD)
function O.texto(o)
	if o.etapa == "chaves" then
		return string.format("Encontre as chaves de latão nas casas (%d/%d)", o.nChaves, #o.chaves)
	elseif o.etapa == "portao" then
		return "Destranque o portão da prefeitura, ao norte da praça"
	elseif o.etapa == "paginas" then
		return string.format("Encontre as páginas do Diário do Prefeito (%d/%d)", o.nPaginas, #o.paginas)
	elseif o.etapa == "torre" then
		return "Chegue à torre do relógio da igreja"
	end
	return "Capítulo 1 concluído"
end

--- progresso 0..1 (sobe a tensão dos eventos de medo)
function O.progresso(o)
	local i = table.find(O.ETAPAS, o.etapa) or 1
	local sub = 0
	if o.etapa == "chaves" then sub = o.nChaves / math.max(1, #o.chaves) end
	if o.etapa == "paginas" then sub = o.nPaginas / math.max(1, #o.paginas) end
	return math.clamp((i - 1 + sub) / (#O.ETAPAS - 1), 0, 1)
end

function O.resumo(o)
	return { etapa = o.etapa, texto = O.texto(o), chaves = o.nChaves, totalChaves = #o.chaves, paginas = o.nPaginas,
		totalPaginas = #o.paginas, lidas = table.clone(o.ordemPaginas) }
end

return O

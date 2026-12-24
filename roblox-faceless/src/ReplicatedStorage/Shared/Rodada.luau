-- Rodada: quem está na partida e em que estado, PURA (Story: FACELESS-SISTEMAS).
-- Fases: ESPERA (a sala chegando) -> INTRO (fala de abertura) -> JOGANDO -> FIM. Jogador: espera | vivo | escondido | caido | morto | fugiu.
-- Vida só no servidor; caído rasteja até alguém levantar ou o tempo acabar; sozinho levanta uma vez por conta própria.
local R = {}
R.FASES = { ESPERA = { INTRO = true }, INTRO = { JOGANDO = true, FIM = true }, JOGANDO = { FIM = true }, FIM = {} }
R.EM_JOGO = { vivo = true, escondido = true, caido = true }

--- partida nova; cfg = Config.RODADA
function R.nova(agora, cfg) return { fase = "ESPERA", desde = agora, prazo = agora + cfg.ESPERA_CHEGADA, jogadores = {}, ordem = {}, esperados = {}, fugiram = 0 } end

local function mudar(r, fase, agora)
	assert(R.FASES[r.fase][fase], "Rodada: fase inválida " .. r.fase .. " -> " .. fase)
	r.fase, r.desde = fase, agora
end

--- lista de UserIds que a sala do lobby mandou (só a primeira vale)
function R.esperar(r, ids) if #r.esperados == 0 then r.esperados = table.clone(ids) end end

--- entrou no servidor -> estado. Atrasado que era esperado entra direto no jogo; outro assiste.
function R.entrar(r, id, cfgJ)
	local j = r.jogadores[id]
	if not j then
		j = { estado = "espera", vida = cfgJ.VIDA_MAX, apanhou = -math.huge, quedas = 0, segundo = 0 }
		r.jogadores[id] = j
		table.insert(r.ordem, id)
		if r.fase == "JOGANDO" or r.fase == "INTRO" then j.estado = table.find(r.esperados, id) and "vivo" or "morto" elseif r.fase == "FIM" then j.estado = "morto" end
	end
	return j.estado
end

function R.sair(r, id)
	r.jogadores[id] = nil
	local i = table.find(r.ordem, id)
	if i then table.remove(r.ordem, i) end
end

function R.estado(r, id) return r.jogadores[id] and r.jogadores[id].estado or "espera" end
--- pode agir e ser caçado
function R.ativo(r, id)
	local e = R.estado(r, id)
	return r.fase == "JOGANDO" and (e == "vivo" or e == "escondido")
end

function R.contar(r, estado)
	local n = 0
	for _, j in pairs(r.jogadores) do if j.estado == estado then n = n + 1 end end
	return n
end

--- dano do monstro -> "ferido" | "caido" | nil
function R.ferir(r, id, dano, agora, cfg)
	local j = r.jogadores[id]
	if not R.ativo(r, id) or agora < (j.protegidoAte or 0) then return nil end
	j.vida, j.apanhou, j.esconderijo = math.max(0, j.vida - dano), agora, nil
	if j.vida > 0 then
		j.estado, j.protegidoAte = "vivo", agora + cfg.PROTEGIDO
		return "ferido"
	end
	j.estado, j.ate, j.caiuEm, j.quedas = "caido", agora + cfg.JANELA, agora, j.quedas + 1
	return "caido"
end

--- levantar um colega
function R.reviver(r, id, por, agora, cfg, dist)
	local j, k = r.jogadores[id], r.jogadores[por]
	if r.fase ~= "JOGANDO" or id == por or not j or not k or j.estado ~= "caido" or k.estado ~= "vivo" then return false, "estado" end
	if dist and dist > cfg.DIST then return false, "longe" end
	j.estado, j.vida, j.protegidoAte, j.ate = "vivo", cfg.VIDA_VOLTA, agora + cfg.PROTECAO, nil
	return true
end

function R.esconder(r, id, spot)
	local j = r.jogadores[id]
	if r.fase ~= "JOGANDO" or not j or j.estado ~= "vivo" then return false end
	j.estado, j.esconderijo = "escondido", spot
	return true
end

function R.sairEsconderijo(r, id)
	local j = r.jogadores[id]
	if not j or j.estado ~= "escondido" then return false end
	j.estado, j.esconderijo = "vivo", nil
	return true
end

--- cruzou a saída -> é o primeiro?
function R.fugir(r, id, agora, fugaS)
	if not R.ativo(r, id) then return false end
	r.jogadores[id].estado = "fugiu"
	r.fugiram = r.fugiram + 1
	if r.fugiram == 1 then r.fugaFim = agora + fugaS return true, true end
	return true, false
end

--- relógio -> eventos { tipo = "intro" | "comecar" | "morreu" | "levantou_sozinho" | "fim" (resultado) | "voltar_lobby" }
function R.passo(r, agora, dt, cfg)
	local ev, CR, CJ, CC = {}, cfg.RODADA, cfg.JOGADOR, cfg.CAIDO
	if r.fase == "ESPERA" then
		local chegaram = #r.esperados > 0
		for _, id in ipairs(r.esperados) do if not r.jogadores[id] then chegaram = false end end
		if #r.ordem > 0 and (chegaram or agora >= r.prazo) then
			mudar(r, "INTRO", agora)
			r.n = #r.ordem
			for _, j in pairs(r.jogadores) do j.estado = "vivo" end
			table.insert(ev, { tipo = "intro", n = r.n })
		end
	elseif r.fase == "INTRO" then
		if #r.ordem == 0 then mudar(r, "FIM", agora) elseif agora - r.desde >= CR.INTRO then
			mudar(r, "JOGANDO", agora)
			r.inicio = agora
			table.insert(ev, { tipo = "comecar" })
		end
	elseif r.fase == "JOGANDO" then
		local emPe, chance = 0, 0
		for _, id in ipairs(r.ordem) do
			local j = r.jogadores[id]
			if j.estado == "vivo" or j.estado == "escondido" then
				emPe = emPe + 1
				if j.vida < CJ.VIDA_MAX and agora - j.apanhou >= CJ.VIDA_ESPERA then j.vida = math.min(CJ.VIDA_MAX, j.vida + CJ.VIDA_VOLTA * dt) end
			end
		end
		for _, id in ipairs(r.ordem) do
			local j = r.jogadores[id]
			if j.estado == "caido" then
				local sozinho = r.n == 1 and j.segundo < CC.SEGUNDO_FOLEGO
				if sozinho then
					chance = chance + 1
					if agora - j.caiuEm >= CC.SEGUNDO_S then
						j.segundo, j.estado, j.vida, j.protegidoAte, j.ate = j.segundo + 1, "vivo", CC.VIDA_VOLTA, agora + CC.PROTECAO, nil
						table.insert(ev, { tipo = "levantou_sozinho", id = id })
					end
				elseif agora >= j.ate then
					j.estado, j.ate = "morto", nil
					table.insert(ev, { tipo = "morreu", id = id })
				end
			end
		end
		local resultado
		if emPe + chance == 0 then resultado = r.fugiram > 0 and "vitoria" or "derrota" elseif r.fugaFim and agora >= r.fugaFim then resultado = "vitoria" end
		if resultado then
			r.resultado = resultado
			for _, j in pairs(r.jogadores) do if R.EM_JOGO[j.estado] then j.estado = "morto" end end
			mudar(r, "FIM", agora)
			r.fimAte = agora + CR.VOLTA_AUTO
			table.insert(ev, { tipo = "fim", resultado = resultado })
		end
	elseif #r.ordem > 0 and agora >= (r.fimAte or 0) then
		r.fimAte = agora + CR.VOLTA_REPETIR
		table.insert(ev, { tipo = "voltar_lobby", ids = table.clone(r.ordem) })
	end
	return ev
end

--- resumo para os clientes
function R.resumo(r)
	local js = {}
	for _, id in ipairs(r.ordem) do
		local j = r.jogadores[id]
		table.insert(js, { id = id, estado = j.estado, vida = math.floor(j.vida + 0.5), ate = j.ate })
	end
	return { fase = r.fase, jogadores = js, resultado = r.resultado, inicio = r.inicio, fugaFim = r.fugaFim, fimAte = r.fimAte, fugiram = r.fugiram, n = r.n, faltam = math.max(#r.esperados - #r.ordem, 0) }
end

return R

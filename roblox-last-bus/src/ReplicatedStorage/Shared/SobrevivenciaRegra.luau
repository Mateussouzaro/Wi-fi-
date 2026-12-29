-- SobrevivenciaRegra: fome, sede, energia e vida de uma pessoa (PURO). e = { vida, fome, sede, energia, sangra }. Story: LASTBUS-PARTIDA
local S = {}
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end

function S.novo(V) return { vida = 100, fome = V.FOME_INICIAL, sede = V.SEDE_INICIAL, energia = V.ENERGIA_INICIAL, sangra = false } end

--- Um passo de dt segundos. m = { correndo, carga, sentado, solo, folego (fração do cansaço ao correr) }. -> avisos novos { "fome", "sede", ... }
function S.passo(e, dt, m, V)
	local avisos = {}
	local f = m.solo and V.SOLO_CONSUMO or 1
	local function gasta(campo, q)
		local antes = e[campo]
		e[campo] = clamp(antes - q, 0, 100)
		for _, lim in ipairs({ V.AVISO, V.CRITICO, 0.01 }) do
			if antes > lim and e[campo] <= lim then table.insert(avisos, { campo, lim <= 0.01 and "zerou" or lim == V.CRITICO and "critico" or "aviso" }) end
		end
	end
	gasta("fome", V.FOME_POR_S * f * dt)
	gasta("sede", V.SEDE_POR_S * f * dt * (m.correndo and 1.6 or 1))
	if m.correndo then
		e.energia = clamp(e.energia - (V.CORRE_GASTA + (m.carga and V.CORRE_CARGA or 0)) * (m.folego or 1) * dt, 0, 100)
	else
		local teto = (e.fome <= V.CRITICO or e.sede <= V.CRITICO) and 45 or 100
		if e.energia < teto then e.energia = clamp(e.energia + (m.sentado and V.DESCANSA_SENTADO or V.DESCANSA) * dt, 0, teto) end
	end
	local dv = 0
	if e.fome <= 0 then dv = dv - V.DANO_ZERADO end
	if e.sede <= 0 then dv = dv - V.DANO_ZERADO end
	if e.sangra then dv = dv - V.SANGRA end
	if dv == 0 and e.fome > V.AVISO and e.sede > V.AVISO then dv = V.REGENERA * (m.sentado and 1.6 or 1) end
	e.vida = clamp(e.vida + dv * dt, 0, 100)
	return avisos
end

--- Aplica um item. fator = 2 para médico (remédio) ou cozinheiro (comida). -> mudou alguma coisa?
function S.usa(e, item, fator)
	local mudou = false
	for campo, de in pairs({ vida = item.vida, fome = item.fome, sede = item.sede, energia = item.energia }) do
		if de and e[campo] < 100 then
			e[campo] = clamp(e[campo] + de * (fator or 1), 0, 100)
			mudou = true
		end
	end
	if item.estanca and e.sangra then
		e.sangra = false
		mudou = true
	end
	return mudou
end

--- Velocidade de andar.
function S.velocidade(e, m, A, V)
	if m.caido then return 0 end
	local v = A.NORMAL
	if m.amigo then v = A.AMIGO
	elseif m.carga then v = m.correndo and A.CARGA_CORRE or A.CARGA
	elseif m.correndo then v = A.CORRE * (m.explorador and 1.1 or 1) end
	if e.vida <= 25 or (e.fome <= 0 and e.sede <= 0) then v = math.min(v, A.FRACO) end
	return v
end

--- "Água para mais uma parada": quanto dura o que resta, em segundos.
function S.dura(e, V, solo)
	local f = solo and V.SOLO_CONSUMO or 1
	return e.fome / (V.FOME_POR_S * f), e.sede / (V.SEDE_POR_S * f)
end

return S

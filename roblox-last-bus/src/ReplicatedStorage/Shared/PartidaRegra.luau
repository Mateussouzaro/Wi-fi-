-- PartidaRegra: o que o grupo precisa fazer agora (PURO). Recebe um retrato da partida e devolve o objetivo na tela; também decide
-- a Última chamada e o fim. Nada aqui mexe no mundo. Story: LASTBUS-PARTIDA
local R = {}

local function km(v) return string.format("%d", math.max(0, math.floor(v + 0.5))) end

--- r = { fase, s, lado, separa, parada = { ini, fim, s }, fim, motorista, motor, freio, estacionado, porta, tombado, preso, diesel, autonomia,
---       litros, precisa, galoes = { mão, chão }, aBordo, total, noTunel, portao, KM, solo }
--- -> { texto, sub, alvo = nome de alvo para o marcador }
function R.objetivo(r)
	local falta = math.max(0, r.precisa - r.litros)
	local lugar = r.lado == "B" and "MERCADO" or "POSTO"
	if r.tombado then
		return { "DESVIREM O ÔNIBUS", "Desçam e empurrem todos juntos", "onibus" }
	end
	if r.fase == "rodoviaria" then
		if not r.motorista then return { "EMBARQUE NO ÔNIBUS", "Escolha a profissão no quadro. Alguém pega o volante", "porta" } end
		if not r.motor then return { "LIGUE O MOTOR", "Depois solte o freio de mão", "volante" } end
		if r.aBordo < r.total then return { "FALTA GENTE: " .. r.aBordo .. " DE " .. r.total, "Buzine duas vezes para chamar", "porta" } end
		return { "SAIAM PARA A AVENIDA", "Segure o acelerador. A avenida começa logo à frente", "estrada" }
	end
	if r.preso then return { "O ÔNIBUS PRENDEU", "Peça o reboque: custa tempo", "volante" } end
	if r.fase == "abrigo" then
		if r.portao == "fechado" then return { "VOCÊS CHEGARAM!", "Abrigo provisório do km 10", nil } end
		if r.portao == "fechando" then return { "SEGUREM FIRME", "O portão está fechando", nil } end
		return { "FECHEM O PORTÃO", "Alavanca amarela, ao lado da entrada", "alavanca" }
	end
	if r.diesel <= 0 then
		return { "SEM DIESEL!", r.galoes[1] > 0 and "Despeje o galão no bocal do ônibus" or "Tem um galão perto daqui. Sigam a marca", r.galoes[1] > 0 and "bocal" or "galao" }
	end
	if falta > 0 and r.s < r.parada.fim then
		if r.s < r.separa - 480 then
			return { "SIGA A AVENIDA", "O diesel só dá para " .. km(r.autonomia) .. " km. O abrigo fica no km 10", "estrada" }
		elseif r.s < r.separa + 60 then
			return { "ESCOLHAM O CAMINHO", "ESQUERDA: posto  ·  DIREITA: mercado e oficina", "estrada" }
		elseif r.s < r.parada.ini then
			return { "PAREM NO " .. lugar, r.lado == "B" and "Diesel na oficina, atrás do mercado" or "Bomba com gerador ou tambor de manivela", "parada" }
		elseif not r.estacionado then
			return { "ESTACIONE NO " .. lugar, "Pare, puxe o freio de mão e abra a porta", "parada" }
		elseif r.galoes[1] > 0 then
			return { "LEVE O GALÃO AO BOCAL", "Lado direito do ônibus, perto da porta da frente", "bocal" }
		end
		return { "ACHEM DIESEL: FALTAM " .. km(falta) .. " L", r.lado == "B" and "Atravesse o mercado até a oficina, ou vá pelo beco" or "Ligue o gerador para usar a bomba, ou gire a manivela do tambor", "diesel" }
	end
	if r.s < r.parada.fim and r.s > r.parada.ini and r.estacionado then
		if r.aBordo < r.total then return { "TANQUE PRONTO. VOLTEM!", "Se der tempo, procurem comida e água", "porta" } end
		return { "PÉ NA ESTRADA", "Solte o freio: diesel para " .. km(r.autonomia) .. " km", "volante" }
	end
	local resta = (r.fim - r.s) / r.KM
	if r.s > r.fim - 330 then return { "ENTREM NO TÚNEL", "Pare lá dentro e feche o portão", "abrigo" } end
	if r.autonomia < resta then
		return { "DIESEL PARA " .. km(r.autonomia) .. " KM", "Faltam " .. km(resta) .. " km. Procurem um galão na beira da estrada", "galao" }
	end
	return { "FUJAM PARA O ABRIGO", "Faltam " .. km(resta) .. " km. Não olhem para trás", "abrigo" }
end

--- Última chamada vale quando a tempestade está perto e ainda tem gente fora (ou o ônibus parado). -> ligada?
function R.chamada(ligada, eta, fora, parado, T)
	if eta == math.huge then return false end
	if ligada then return eta < T.AVISO_ETA + 12 and (fora > 0 or parado) end
	return eta <= T.AVISO_ETA and (fora > 0 or parado)
end

--- Alguma coisa terminou a viagem? r = { portao, casco, dePe, total, noTunel } -> nil | "vitoria" | "onibus" | "todos"
function R.fim(r)
	if r.portao == "fechado" then return "vitoria" end
	if r.casco <= 0 then return "onibus" end
	if r.total > 0 and r.dePe <= 0 then return "todos" end
	return nil
end

return R

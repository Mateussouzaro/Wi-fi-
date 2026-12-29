-- PartidaRegra: o que o grupo precisa fazer agora (PURO). Recebe um retrato da partida e devolve o objetivo na tela; também decide
-- a Última chamada e o fim. Nada aqui mexe no mundo. Story: LASTBUS-PARTIDA
local R = {}

local function km(v) return string.format("%d", math.max(0, math.floor(v + 0.5))) end

--- r = { fase, s, lado, parada = { separa, ini, fim, s } (nil = daqui é só a reta final), textos = { nome, no, chega, acha }, via, escolha, opcoes,
---       tarefa = { texto, sub, alvo } ainda por fazer, fez = a parada pedia uma tarefa e ela acabou, seguinte = s da parada depois desta, fim, chegada (km), motorista, motor, freio, estacionado, porta, tombado, preso, diesel, autonomia,
---       litros, precisa, galoes = { mão, chão }, aBordo, total, chegando (da turma, ainda a caminho), noTunel, portao, KM, solo }
--- -> { texto, sub, alvo = nome de alvo para o marcador }
function R.objetivo(r)
	local q, L = r.parada, r.textos
	local falta = q and math.max(0, r.precisa - r.litros) or 0
	local tarefa = q and r.tarefa
	if r.tombado then
		return { "DESVIREM O ÔNIBUS", "Desçam e empurrem todos juntos", "onibus" }
	end
	if r.fase == "rodoviaria" then
		local n = r.chegando or 0
		local espera = n > 0 and (n == 1 and "Falta chegar 1 pessoa da turma" or "Faltam chegar " .. n .. " pessoas da turma")
		if not r.motorista then return { "EMBARQUE NO ÔNIBUS", espera or "Escolha a profissão no quadro. Alguém pega o volante", "porta" } end
		if not r.motor then return { "LIGUE O MOTOR", espera or "Depois solte o freio de mão", "volante" } end
		if espera then return { "ESPEREM A TURMA", espera, nil } end
		if r.aBordo < r.total then return { "FALTA GENTE: " .. r.aBordo .. " DE " .. r.total, "Buzine duas vezes para chamar", "porta" } end
		return { "SAIAM PARA A AVENIDA", "Segure o acelerador. A avenida começa logo à frente", "estrada" }
	end
	if r.preso then return { "O ÔNIBUS PRENDEU", "Peça o reboque: custa tempo", "volante" } end
	if r.fase == "abrigo" then
		if r.portao == "fechado" then return { "VOCÊS CHEGARAM!", r.chegada > 50 and "Abrigo Nacional do km " .. r.chegada or "Abrigo provisório do km " .. r.chegada, nil } end
		if r.portao == "fechando" then return { "SEGUREM FIRME", "O portão está fechando", nil } end
		return { "FECHEM O PORTÃO", "Alavanca amarela, ao lado da entrada", "alavanca" }
	end
	if r.diesel <= 0 then
		return { "SEM DIESEL!", r.galoes[1] > 0 and "Despeje o galão no bocal do ônibus" or "Tem um galão perto daqui. Sigam a marca", r.galoes[1] > 0 and "bocal" or "galao" }
	end
	local servico = q and (falta > 0 or tarefa) and r.s < q.fim
	if servico then
		local entrada = q.separa or q.ini - 200
		if r.s < entrada - 480 then
			local dist = (q.s - r.s) / r.KM
			if r.n > 1 and r.autonomia < dist then
				return { "DIESEL PARA " .. km(r.autonomia) .. " KM", "A próxima parada fica a " .. km(dist) .. " km. Procurem um galão na beira da estrada", "galao" }
			elseif r.n > 1 then
				return { "PRÓXIMA PARADA: KM " .. km(q.s / r.KM), string.upper(string.sub(r.opcoes, 1, 1)) .. string.sub(r.opcoes, 2) .. ". Diesel para " .. km(r.autonomia) .. " km", "estrada" }
			end
			return { r.via, "O diesel só dá para " .. km(r.autonomia) .. " km. O abrigo fica no km " .. r.chegada, "estrada" }
		elseif q.separa and r.s < q.separa + 60 then
			return { "ESCOLHAM O CAMINHO", r.escolha, "estrada" }
		elseif r.s < q.ini then
			return { "PAREM " .. L.no, L.chega, "parada" }
		elseif not r.estacionado then
			return { "ESTACIONE " .. L.no, "Pare, puxe o freio de mão e abra a porta", "parada" }
		elseif r.galoes[1] > 0 and falta > 0 then
			return { "LEVE O GALÃO AO BOCAL", "Lado direito do ônibus, perto da porta da frente", "bocal" }
		elseif tarefa then
			return { tarefa.texto, falta > 0 and tarefa.sub .. ". Faltam também " .. km(falta) .. " L de diesel" or tarefa.sub, tarefa.alvo }
		end
		return { "ACHEM DIESEL: FALTAM " .. km(falta) .. " L", L.acha, "diesel" }
	end
	if q and r.s < q.fim and r.s > q.ini and r.estacionado then
		if r.aBordo < r.total then return { r.fez and "TUDO PRONTO. VOLTEM!" or "TANQUE PRONTO. VOLTEM!", "Se der tempo, procurem comida e água", "porta" } end
		return { "PÉ NA ESTRADA", "Solte o freio: diesel para " .. km(r.autonomia) .. " km", "volante" }
	end
	if q and r.s < q.fim and r.seguinte then return { "SIGAM VIAGEM", "Próxima parada no km " .. km(r.seguinte / r.KM), "estrada" } end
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

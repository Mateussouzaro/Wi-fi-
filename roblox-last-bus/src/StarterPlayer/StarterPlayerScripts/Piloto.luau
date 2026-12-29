-- Piloto: a direção automática (Story: LASTBUS-PILOTO). Quem dirige só acelera e freia: o ônibus faz as curvas, desvia do que caiu na pista,
-- entra na parada e no túnel sozinho. Aqui se olha o que é sólido à frente e se decide para onde ir; a conta do caminho é de Shared/Caminho.
-- Dirigir na mão continua em Opções; no teclado e no controle, virar toma o volante enquanto a pessoa segura.
local P = { escolha = nil, para = nil, chegou = nil, plano = nil, naMao = false }
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Regioes = require(Shared:WaitForChild("Regioes"))
local Rota = require(Shared:WaitForChild("Rota"))
local Viagem = require(Shared:WaitForChild("Viagem"))
local Caminho = require(Shared:WaitForChild("Caminho"))
local Solidos = require(Shared:WaitForChild("Solidos"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local E = require(script.Parent:WaitForChild("Entrada"))
local B, C = Config.ONIBUS, Config.PILOTO
local DS = Caminho.PASSO

local lado, sAgora, foraAgora, erroAgora = "A", 0, 0, 0
local plano, conta -- o caminho em uso e o que está sendo calculado
local proxLado = 0
local proximo, desde = 0, -9 -- próxima conferência do caminho; quando o caminho em uso começou
local feitas, vontade = {}, {} -- paradas já atendidas; o que o motorista escolheu: [chave] = true (parar) | false (seguir)
local avisos = {} -- o que ainda vai cair na pista: { sólido, até quando }
local vagas = {} -- [chave do resgate] = { desvio em que dá para encostar, até quando vale }
local soltou, chegouEm, estacionou, virou = false, 0, false, false
local travado, tentativas, travouEm, manobra, parado = 0, 0, -1e9, nil, 0
local chega = 0 -- quanto anda ao lado da linha, contra a rajada

function P.automatica() return N.config.automatica == true end

-- paradas ------------------------------------------------------------------------------------------------------------------------------
--- O pátio da parada: ali se pode sair da pista (e na rodoviária, de onde se parte).
local function largo(s)
	if s < 130 then return true end
	local q = Viagem.parada(s - 175)
	return q ~= nil and math.abs(s - (Viagem.vaga(q, lado))) < 175
end
local function faixa(s) -- a mão certa; no túnel, o meio
	if s > Viagem.fim() - 150 then return 0, 0.3 end
	return Caminho.FAIXA, 0.04
end

--- Quanto dá para encostar do lado de quem espera resgate: um carro largado no acostamento pode não deixar chegar pertinho.
local function encostar(chave, ps, quer)
	local v, agora = vagas[chave], os.clock()
	if not v or agora > v[2] then
		quer = math.floor(math.clamp(quer, Caminho.FAIXA, 18))
		v = { Caminho.vaga(lado, ps, quer, Caminho.FAIXA, Solidos.perto(lado, ps - 40, ps + 40)) or Caminho.FAIXA, agora + 0.7 }
		vagas[chave] = v
	end
	return v[1]
end

--- Tudo em que se pode parar à frente, do mais perto para o mais longe: { chave, tipo, s, desvio, quer }
local function paradas(s)
	local l = {}
	local function poe(chave, tipo, ps, d, quer)
		if ps < s - 6 or feitas[chave] then return end
		if vontade[chave] ~= nil then quer = vontade[chave] end
		table.insert(l, { chave = chave, tipo = tipo, s = ps, desvio = d, quer = quer })
	end
	local q, n = Viagem.parada(s)
	if q then
		local ps, d = Viagem.vaga(q, lado)
		poe("parada" .. n .. lado, "parada", ps, d, N.est("Pendente", false) == true)
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= N.eu and plr:GetAttribute("Resgate") then
			local _, h = N.corpo(plr)
			if h then
				local ps, d = Rota.projeta(h.Position.X, h.Position.Z, lado)
				local chave = "resgate" .. plr.UserId .. ":" .. math.floor(ps / 40)
				if math.abs(d) < 60 and ps > s - 10 and not feitas[chave] then
					-- a porta do meio fica um pouco atrás do centro do ônibus: ele passa 3,5 studs da pessoa
					poe(chave, "resgate", ps + 3.5, encostar(chave, ps + 3.5, d - 13), true)
				end
			end
		end
	end
	poe("tunel", "tunel", Viagem.fim() + C.TUNEL, 0, true)
	table.sort(l, function(a, b) return a.s < b.s end)
	return l
end

-- o que é sólido à frente, mais o que ainda vai cair ---------------------------------------------------------------------------------------
local function solidos(s0, s1)
	local r = Solidos.perto(lado, s0, s1, largo)
	local agora = os.clock()
	for i = #avisos, 1, -1 do
		if agora > avisos[i][2] then table.remove(avisos, i) else table.insert(r, avisos[i][1]) end
	end
	return r
end

--- O rádio avisou que algo vai cair: o caminho já conta com ele antes de cair.
function P.perigo(ev)
	if not (ev.x and ev.z) then return end
	local ate = os.clock() + (ev.em or 3) + 3
	if ev.tipo == "carro" then table.insert(avisos, { Solidos.carro(ev.x, ev.z), ate })
	elseif ev.tipo == "raio" and ev.s then table.insert(avisos, { Solidos.poste(ev.x, ev.z, ev.s, lado), ate })
	else return end
	proximo = 0
end

-- caminho --------------------------------------------------------------------------------------------------------------------------------
--- Manda calcular um caminho novo. emenda = continua a linha de agora a partir de dois passos à frente (ninguém sente a troca)
local function calcular(emenda, d, inclina)
	local s0, o0, k0, junta = sAgora, d, inclina * DS, nil
	if emenda and plano then
		junta = math.floor((sAgora - plano.s0) / DS) + 2
		if junta >= 1 and junta < plano.n then s0, o0, k0 = plano.s0 + junta * DS, plano.o[junta], plano.o[junta] - plano.o[junta - 1] else junta = nil end
	end
	local s1 = math.min(s0 + C.HORIZONTE, Viagem.fim() + C.TUNEL + 24)
	local marcas = {}
	if P.para then marcas[1] = { P.para.s, P.para.desvio } end
	conta = Caminho.comeca({ lado = lado, s0 = s0, o0 = o0, k0 = k0, s1 = s1, solidos = solidos(sAgora - 30, s1 + 24), paradas = marcas, faixa = faixa, largo = largo })
	conta.junta, conta.de, conta.para, conta.desvio = junta, plano, P.para and P.para.chave, P.para and P.para.desvio
end

local function avancar(camadas)
	if not Caminho.avanca(conta, camadas) then return end
	local novo = conta.plano
	if conta.junta and conta.de == plano then
		local tira = math.max(0, math.floor((sAgora - plano.s0) / DS) - 2) -- o que já ficou para trás não precisa ir junto
		local velho = { s0 = plano.s0 + tira * DS, o = {} }
		for i = tira, conta.junta do velho.o[i - tira] = plano.o[i] end
		novo = Caminho.emenda(velho, conta.junta - tira, novo)
	end
	novo.para, novo.desvio = conta.para, conta.desvio
	novo.pior = Caminho.confere(novo, conta.solidos, math.max(1, math.floor((sAgora - novo.s0) / DS)))
	plano, conta, desde = novo, nil, os.clock()
	P.plano = plano
end

--- Confere o caminho e decide se precisa de outro.
local function pensar(dt, d, inclina, re)
	if manobra then -- dando ré: a cada caminho calculado daqui, vê se já dá para passar
		if not conta then calcular(false, d, inclina) end
		avancar(C.CAMADAS)
		if not conta and not plano.trava and plano.pior < 2 then manobra.passa = true end
		return
	end
	if conta then return avancar(C.CAMADAS) end
	proximo = proximo - dt
	if proximo > 0 or re then return end
	proximo = C.CONFERE_S
	local agora = os.clock()
	local alvo = P.para and P.para.chave
	if not plano then
		calcular(false, d, inclina)
		return avancar(nil)
	elseif plano.lado ~= lado or plano.para ~= alvo or alvo and plano.desvio ~= P.para.desvio then
		return calcular(plano.lado == lado and math.abs(foraAgora) < 3, d, inclina)
	elseif (math.abs(foraAgora) > 4 or math.abs(erroAgora) > 0.55) and agora - desde > 0.6 then
		return calcular(false, d, inclina)
	elseif plano.s1 - sAgora < C.HORIZONTE_MIN and plano.s1 < Viagem.fim() + C.TUNEL then
		return calcular(true, d, inclina)
	end
	local pior = Caminho.confere(plano, solidos(sAgora - 30, plano.s1 + 24), math.max(1, math.floor((sAgora - plano.s0) / DS) + 1))
	if pior > plano.pior or pior > 0 and agora - desde > 1.2 then calcular(math.abs(foraAgora) < 3 and pior < 2, d, inclina) end
	plano.pior = pior
end

-- escolhas de quem dirige: o lado na bifurcação, parar ou seguir ----------------------------------------------------------------------------
local function escolhas(s, lista)
	local nova
	local q = Viagem.forquilha(s)
	if q and s > math.max(C.RUMO_DE, q.separa - C.RUMO_LONGE) and s < q.separa - C.RUMO_ATE then
		local a, b = Regioes.lugar(q, "A"), Regioes.lugar(q, "B")
		nova = { tipo = "rumo", s = q.separa, titulo = "NA BIFURCAÇÃO", a = { a.icone, a.nome, N.est("VotoA", 0) }, b = { b.icone, b.nome, N.est("VotoB", 0) }, sel = N.est("Rumo", "A") == "B" and "b" or "a" }
	else
		for _, p in ipairs(lista) do
			if p.tipo ~= "tunel" and p.s - s < C.PARADA_DE and p.s - s > (p.tipo == "parada" and C.PARADA_ATE or C.RESGATE_ATE) then
				nova = { tipo = p.tipo, chave = p.chave, s = p.s, titulo = p.tipo == "resgate" and "RESGATE À FRENTE" or Regioes.lugar(Viagem.parada(s), lado).nome .. " À FRENTE",
					a = { p.tipo == "resgate" and "ajuda" or "freio", "PARAR" }, b = { "seta", "SEGUIR" }, sel = p.quer and "a" or "b" }
				break
			end
		end
	end
	local velha = P.escolha
	P.escolha = nova
	if (nova and (nova.chave or nova.tipo)) ~= (velha and (velha.chave or velha.tipo)) then N.avisar("escolha", nova) end
end
--- "a" (esquerda) ou "b" (direita)
function P.escolher(qual)
	local e = P.escolha
	if not e or not N.dirigindo() then return end
	if e.tipo == "rumo" then N.pedir("rumo", qual == "b" and "B" or "A") else vontade[e.chave] = qual == "a" end
	proximo = 0
	N.avisar("som", "clique")
end

--- De que lado da estrada dividida se está (ou se vai).
local function acharLado(x, z, s)
	local _, l = Rota.onde(x, z)
	if l ~= "T" then return l end
	local q = Viagem.forquilha(s)
	if not q then return lado end
	if s < q.separa - C.RUMO_ATE then return N.est("Rumo", "A") == "B" and "B" or "A" end
	if s < q.junta and s < q.separa + 400 and not plano then -- assumiu o volante bem no meio da divisão
		local _, da = Rota.projeta(x, z, "A")
		local _, db = Rota.projeta(x, z, "B")
		return math.abs(da - Caminho.FAIXA) <= math.abs(db - Caminho.FAIXA) and "A" or "B"
	end
	return lado
end

-- a cada passo da física -------------------------------------------------------------------------------------------------------------------
--- Chegou no lugar marcado: espera o freio de mão ou um novo toque no acelerador para seguir.
local function chegada(acel, v, freioMao)
	local p = P.para
	local agora = os.clock()
	if not P.chegou then
		if p and math.abs(p.s - sAgora) < 4 and math.abs(v) < 1 then
			P.chegou, chegouEm, soltou, estacionou = p, agora, false, false
			N.avisar("chegou", p.tipo)
		end
		return
	end
	if acel < 0.05 then soltou = true end
	if freioMao then estacionou = true end
	local segue = not freioMao and (estacionou or soltou and acel > 0.3 and agora - chegouEm > 0.6)
	if segue and P.chegou.tipo ~= "tunel" or math.abs(P.chegou.s - sAgora) > 25 then
		feitas[P.chegou.chave] = true
		P.chegou = nil
		proximo = 0
	end
end

P.bois = nil -- function(cf, sinal, de, ate): Boiada.frente (ligada pelo Cliente)
P.andando = nil -- o mesmo, para sobreviventes a caminho do ônibus: Gente.frente
--- A que distância do centro está a pessoa a pé (ou o boi) mais próxima no caminho do ônibus, entre `de` e `ate` studs. sinal: -1 na frente, 1 atrás.
local function gente(cf, sinal, de, ate)
	local perto = P.bois and P.bois(cf, sinal, de, ate)
	local outro = P.andando and P.andando(cf, sinal, de, ate)
	if outro and outro < (perto or 1e9) then perto = outro end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= N.eu and not plr:GetAttribute("BP") then
			local _, h = N.corpo(plr)
			if h then
				local l = cf:PointToObjectSpace(h.Position)
				local z = l.Z * sinal
				if math.abs(l.X) < 8 and z > de and z < ate and z < (perto or 1e9) then perto = z end
			end
		end
	end
	return perto
end

--- Dá para andar mais um pouco para trás?
local function atrasLivre(cf, s)
	if gente(cf, 1, 20, 34) then return false end
	local f = cf.LookVector
	local x, z = cf.Position.X - f.X * 3, cf.Position.Z - f.Z * 3
	for _, a in ipairs(Solidos.perto(lado, s - 60, s, largo)) do
		if Caminho.toca(a, x, z, f.X, f.Z, 0.2) and not Caminho.toca(a, cf.Position.X, cf.Position.Z, f.X, f.Z, 0.2) then return false end
	end
	return true
end

local function limpar()
	plano, conta, P.plano, P.para, P.chegou, manobra, travado, tentativas, virou, chega = nil, nil, nil, nil, nil, nil, 0, 0, false, 0
	proximo = 0
	if P.escolha then
		P.escolha = nil
		N.avisar("escolha", nil)
	end
end
P.limpar = limpar

--- Preenche os comandos do ônibus. ent já traz acelerador, freio e ré de quem dirige; aqui entram o volante e o limite de velocidade.
function P.guia(dt, b, ent)
	local cf = b.chassi.CFrame
	local f, pos = cf.LookVector, cf.Position
	local v = b.chassi.AssemblyLinearVelocity:Dot(f)
	parado = 0
	local s, d, rumo = Rota.projeta(pos.X, pos.Z, lado)
	proxLado = proxLado - dt
	if proxLado <= 0 or not plano then
		proxLado = 0.1
		local l = acharLado(pos.X, pos.Z, s)
		if l ~= lado then
			lado = l
			s, d, rumo = Rota.projeta(pos.X, pos.Z, lado)
		end
	end
	sAgora = s
	local lista = paradas(s)
	local p
	for _, q in ipairs(lista) do if q.quer then p = q break end end
	if not P.chegou then P.para = p end
	escolhas(s, lista)

	-- virar com a mão: escolhe quando há o que escolher; senão toma o volante enquanto segura
	local forte = math.abs(E.volante)
	if P.escolha then
		if forte > 0.5 and not virou then P.escolher(E.volante < 0 and "a" or "b") end
		virou = forte > 0.3
		P.naMao = false
	else
		P.naMao = forte > 0.25 and not virou
		if forte < 0.2 then virou = false end
	end

	local freioMao = b.modelo:GetAttribute("Freio") == true
	chegada(ent.re and 0 or ent.acel, v, freioMao)
	local r = math.rad(rumo)
	local erroRumo = math.atan2(f.Z, f.X) - r
	erroRumo = math.atan2(math.sin(erroRumo), math.cos(erroRumo))
	pensar(dt, d, math.clamp(math.tan(math.clamp(erroRumo, -0.6, 0.6)), -0.5, 0.5), ent.re)
	if P.naMao or not plano then return end

	-- preso com o pé embaixo: dá ré sozinho até ter espaço para passar
	local livre = b.modelo:GetAttribute("Motor") == true and (b.modelo:GetAttribute("Diesel") or 0) > 0 and not freioMao and (b.modelo:GetAttribute("Tombado") or 0) == 0
	if manobra then
		manobra.t = manobra.t - dt
		if os.clock() > manobra.olha then manobra.olha, manobra.solta = os.clock() + 0.25, atrasLivre(cf, s) end
		if manobra.t <= 0 or manobra.passa and s < manobra.ate or s < manobra.limite or ent.acel < 0.05 or not livre or not manobra.solta then
			manobra = nil
			plano, conta = nil, nil
			proximo = 0
			ent.acel, ent.freio = 0, 1
			return
		end
		ent.re, ent.freio, ent.acel = true, 0, 0.8
	elseif livre and not ent.re and ent.acel > 0.3 and math.abs(v) < 0.8 and not P.chegou and (b.modelo:GetAttribute("Puxao") or 0) < 5 then
		travado = travado + dt
		if travado > C.PRESO_S and tentativas < 3 then
			travado, tentativas, travouEm = 0, tentativas + 1, s
			if tentativas > 1 and P.para and P.para.tipo ~= "tunel" then feitas[P.para.chave] = true end -- não dá para chegar ali: segue viagem
			manobra = { t = 9, ate = s - 8, limite = s - 90, olha = 0, solta = true }
			conta = nil
			return
		end
	else
		travado = 0
	end
	if tentativas > 0 and s > travouEm + 40 then tentativas = 0 end

	-- rajada de lado: em pista livre o vento balança o ônibus, mais quanto mais rápido se vai; com algo perto do lado para onde ele empurra,
	-- o piloto segura firme, contra o vento, e alivia o pé
	local agora, firme, vento, limVento, querChegar = N.agora(), 1, nil, nil, 0
	local ini, ate, forca = b.modelo:GetAttribute("RajadaIni") or 0, b.modelo:GetAttribute("RajadaFim") or 0, b.modelo:GetAttribute("Rajada") or 0
	if agora < ate and agora > ini - 1.5 and forca ~= 0 and plano then
		local frente = s + math.max(30, v * (ate - math.max(agora, ini) + 1.5))
		local livre = Caminho.folga(plano, s, frente, forca)
		local solto = math.clamp((livre - C.RAJADA_JUSTO) / (C.RAJADA_LIVRE - C.RAJADA_JUSTO), 0, 1)
		if solto < 1 then
			limVento = C.RAJADA_APERTO_V + solto * 30
			querChegar = (forca > 0 and -1 or 1) * (1 - solto) * math.min(C.RAJADA_CHEGA, Caminho.folga(plano, s, frente, -forca) * 0.5)
		end
		if agora > ini then
			solto = solto * math.clamp(1 - (math.abs(foraAgora) - C.RAJADA_SAI) / C.RAJADA_SAI, 0, 1) -- já saiu bastante da linha: segura
			firme = 1 - solto * (1 - math.clamp(1 - (math.abs(v) - C.RAJADA_V) / C.RAJADA_FAIXA, C.RAJADA_MIN, 1))
			vento = forca * (1 - solto)
		end
	end
	chega = chega + math.clamp(querChegar - chega, -2.6 * dt, 2.6 * dt)
	local volante, _, fora, erro = Caminho.volante(plano or { s0 = s, n = 1, o = { [0] = d, [1] = d }, lado = lado }, pos.X, pos.Z, f.X, f.Z, v, ent.re, B, firme, vento, chega)
	foraAgora, erroAgora = fora, erro
	ent.volante = volante
	if ent.re or not plano then return end

	-- limite de velocidade: curva, aperto, o que está fechado, a parada e gente na frente
	local lim = Caminho.velocidade(plano, s + v * 0.08)
	if plano.trava and travado > 0.6 or tentativas >= 3 then lim = math.max(lim, 7) end
	local alvo = P.chegou or P.para
	if alvo then lim = math.min(lim, math.sqrt(2 * C.FREADA * math.max(0, alvo.s - s - 0.6))) end
	if limVento then lim = math.min(lim, limVento) end
	local pessoa = gente(cf, -1, 18, C.GENTE_ATE)
	if pessoa then lim = math.min(lim, math.sqrt(C.GENTE_V ^ 2 + 2 * C.FREADA * math.max(0, pessoa - C.GENTE_PARA))) end
	P.limite = lim
	if v > lim + 0.8 then
		ent.acel = 0
		ent.freio = math.max(ent.freio, math.clamp((v - lim) / 6, 0.05, 1))
	elseif v > lim - 2 then
		ent.acel = ent.acel * math.clamp((lim - v + 0.2) / 2.2, 0, 1)
	end
	if P.chegou then ent.acel, ent.freio = 0, 1 end
end

--- Parado com o freio de mão puxado. Quem estacionou perto do lugar marcado já parou ali: ao soltar o freio, segue viagem.
function P.estacionado(dt, b)
	if P.chegou then estacionou = true end
	parado = parado + dt
	if parado > 3 and P.para and P.para.tipo ~= "tunel" then
		local pos = b.chassi.CFrame.Position
		if math.abs(Rota.projeta(pos.X, pos.Z, lado) - P.para.s) < C.ESTACIONOU then feitas[P.para.chave] = true end
	end
end

--- Onde o ônibus está em relação à linha (testes e radar).
function P.situacao() return { lado = lado, s = sAgora, fora = foraAgora, erro = erroAgora, plano = plano, tentativas = tentativas, manobra = manobra ~= nil } end

function P.zerar()
	limpar()
	for k in pairs(feitas) do feitas[k] = nil end
	for k in pairs(vontade) do vontade[k] = nil end
	for i = #avisos, 1, -1 do avisos[i] = nil end
	for k in pairs(vagas) do vagas[k] = nil end
	lado = "A"
end

function P.iniciar()
	N.ouvir("volante", function() limpar() end)
	N.ouvir("config", function(nome) if nome == "automatica" then limpar() end end)
end

return P

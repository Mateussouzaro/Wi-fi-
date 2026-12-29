-- Perigos: o que a tempestade joga na estrada (Story: LASTBUS-TORNADO). Rajada de lado, raio que derruba poste, granizo, carro que cai
-- do céu, apagão e a vaca; na roça, boiada, poeirão e tornado menor. Tudo avisa antes, diz o que fazer e sempre sobra um lado livre.
-- Lista e números em Config.PERIGOS, PERIGO, BOIADA, POEIRAO e TORNADINHO.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Relogio = require(script.Parent.Relogio)
local Rota = require(Shared.Rota)
local Viagem = require(Shared.Viagem)
local Kit = require(script.Parent.Kit)
local Mapa = require(script.Parent.Mapa)
local Solidos = require(Shared.Solidos)
local BoiadaRegra = require(Shared.BoiadaRegra)
local TornadinhoRegra = require(Shared.TornadinhoRegra)
local Onibus = require(script.Parent.Onibus)
local J = require(script.Parent.Jogadores)
local C, B, W = Config.PERIGO, Config.BOIADA, Config.TORNADINHO
local X = {}

X.evento = nil
X.antes = nil -- function() -> segundos a mais de aviso (Sobreviventes)
X.sorte = math.random
X.espera = function(s, f) return Relogio.depois(s, f) end

local lista, estado, granizoAte, prox
local bois, poeira, mini = {}, nil, nil -- boiadas desta viagem; poeirão { de, ate }; tornado menor { te, s, l, lado }
local vem = {} -- o que já foi avisado e ainda vai cair: { retângulo, até quando }

local TEXTO = {
	rajada = { "RAJADA DE VENTO", "Tire o pé do acelerador" },
	raio = { "RAIO NA PISTA", "Um poste vai cair: devagar" },
	granizo = { "GRANIZO", "Reduza a velocidade ou procure um teto" },
	carro = { "CARRO VOANDO", "Vai cair na sua frente: devagar" },
	vaca = { "UMA VACA?!", "Olhem para cima" },
	apagao = { "APAGÃO", "Acenda os faróis" },
	boiada = { "BOIADA NA PISTA", "Buzine para abrir caminho" },
	poeirao = { "POEIRÃO", "Acenda o farol e tire o pé" },
	tornadinho = { "TORNADO MENOR", "Tire o pé: espere ele atravessar" },
}
X.TEXTO = TEXTO

function X.comeca(sorte)
	estado = RS:WaitForChild("Estado")
	X.sorte = sorte or math.random
	lista, granizoAte, prox, vem = {}, 0, 1, {}
	for i, p in ipairs(Config.PERIGOS) do
		if p.s < Viagem.fim() - 100 then -- o que fica depois do abrigo desta viagem não existe
			table.insert(lista, { s = p.s + X.sorte() * C.ATRASO, tipo = p.tipos[1 + math.floor(X.sorte() * #p.tipos) % #p.tipos], forca = p.forca or 1, lado = X.sorte() < 0.5 and -1 or 1, n = i })
		end
	end
	poeira, mini = nil, nil
	for _, h in ipairs(bois) do estado:SetAttribute("Boi_" .. h.nome, nil) end
	bois = X.boiadas()
	for _, h in ipairs(bois) do X.publicaBoiada(h) end
	estado:SetAttribute("GranizoAte", 0)
	estado:SetAttribute("PoeiraAte", 0)
	estado:SetAttribute("Apagao", false)
end

function X.publicaBoiada(h) estado:SetAttribute("Boi_" .. h.nome, BoiadaRegra.escreve(h)) end

--- Sorteia em quais lugares marcados do mapa ("boiada2A.Direita1" = lugar 2, braço A, vem da direita) tem boiada nesta viagem.
function X.boiadas()
	local lugares, nomes, marcas = {}, {}, {}
	for k = 1, 9 do
		for _, braco in ipairs({ "", "A", "B" }) do
			for _, q in ipairs(Rota.pontosCom("boiada" .. k .. braco .. ".")) do table.insert(marcas, q) end
		end
	end
	for _, q in ipairs(marcas) do
		local lugar, braco, vem_de = string.match(q[1], "^boiada(%d+)(%a?)%.(%a+)%d+$")
		local s = Rota.projeta(q[2], q[4], braco ~= "" and braco or "A")
		if lugar and s < Viagem.fim() - 200 then
			if not lugares[lugar] then
				lugares[lugar] = {}
				table.insert(nomes, lugar)
			end
			table.insert(lugares[lugar], { nome = lugar .. braco, braco = braco ~= "" and braco or "T", l = vem_de == "Direita" and 1 or -1, s = s, x = q[2], z = q[4], rumo = math.rad(select(3, Rota.ponto(s, braco ~= "" and braco or "A"))),
				te = 0, tb = 0, fora = {} })
		end
	end
	table.sort(nomes)
	while #nomes > B.POR_VIAGEM do table.remove(nomes, 1 + math.floor(X.sorte() * #nomes) % #nomes) end
	local r = {}
	for _, lugar in ipairs(nomes) do
		for _, h in ipairs(lugares[lugar]) do
			h.n = 1 + math.floor(X.sorte() * 997)
			table.insert(r, h)
		end
	end
	return r
end
function X.bois() return bois end

function X.lista() return lista end

--- Os próximos n perigos à frente: { { tipo, s, titulo } } (radar e meteorologista)
function X.previsao(n)
	local r = {}
	for i = prox, #lista do
		if #r >= n then break end
		if lista[i].tipo ~= "vaca" then table.insert(r, { tipo = lista[i].tipo, s = math.floor(lista[i].s), titulo = TEXTO[lista[i].tipo][1] }) end
	end
	return r
end

local function temProf(id)
	for _, j in ipairs(J.todos()) do
		if j.prof == id and j.bp and not j.caido then return true end
	end
	return false
end

local function avisa(p, em, extra)
	local t = TEXTO[p.tipo]
	local ev = { t = "perigo", tipo = p.tipo, titulo = t[1], dica = t[2], em = em, lado = p.lado }
	for k, v in pairs(extra or {}) do ev[k] = v end
	if X.evento then X.evento(nil, ev) end
end

--- Este obstáculo, mais os que ainda estão no ar, deixam o ônibus passar? Se sim, ele entra na conta dos próximos.
local function cabe(lado, s, novo, em)
	local agora, l = Relogio.agora(), { novo }
	for i = #vem, 1, -1 do
		if agora > vem[i][2] then table.remove(vem, i) else table.insert(l, vem[i][1]) end
	end
	if not Solidos.passa(lado, s, l) then return false end
	table.insert(vem, { novo, agora + em + 3 })
	return true
end

--- Poste de pé mais perto de `s` na pista do ônibus que pode cair sem fechar a estrada. -> modelo, s
local function poste(s, lado, em)
	local l = {}
	for _, f in ipairs(Mapa.pasta():GetChildren()) do
		if string.sub(f.Name, 1, 6) == "Trecho" then
			for _, m in ipairs(f:GetChildren()) do
				if (m.Name == "poste" or m.Name == "poste_rural") and not m:GetAttribute("Caiu") and not m:GetAttribute("Marca") then
					local ms = m:GetAttribute("S")
					if math.abs(ms - s) < 190 then
						local p = m:GetPivot().Position
						local _, onde, desvio = Rota.onde(p.X, p.Z)
						if (onde == "T" or onde == lado) and math.abs(desvio) < 60 then table.insert(l, { m, ms, math.abs(ms - s), p.X, p.Z }) end
					end
				end
			end
		end
	end
	table.sort(l, function(a, b) return a[3] < b[3] or a[3] == b[3] and a[5] < b[5] end)
	for i = 1, math.min(#l, C.TENTA_POSTES) do
		local q = l[i]
		if cabe(lado, q[2], Solidos.poste(q[4], q[5], q[2], lado), em) then return q[1], q[2] end
	end
	return nil, 0
end

--- Tomba um modelo em pé na direção `alvo` (ponto no chão), acelerando como quem cai.
function X.tomba(m, alvo, graus, passos)
	local base = m:GetPivot()
	local rumo = CFrame.lookAt(base.Position, Vector3.new(alvo.X, base.Position.Y, alvo.Z))
	local rel = rumo:ToObjectSpace(base)
	m:SetAttribute("Caiu", true)
	Relogio.solta(function()
		for i = 1, passos do
			if not m.Parent then return end
			m:PivotTo(rumo * CFrame.Angles(-math.rad(graus) * (i / passos) ^ 2.2, 0, 0) * rel)
			if i < passos then Relogio.espera(0.045) end
		end
	end)
end

--- Poste da roça que cai leva junto os dois vãos de fio presos nele.
local function soltaFios(m)
	local p = m:GetPivot().Position
	for _, f in ipairs(Mapa.pasta():GetChildren()) do
		for _, o in ipairs(string.sub(f.Name, 1, 6) == "Trecho" and f:GetChildren() or {}) do
			local vao = string.match(o.Name, "^fio_rural(%d+)$")
			if vao then
				local a = o:GetPivot()
				local b = (a * CFrame.new(0, 0, -tonumber(vao))).Position
				if (Vector3.new(a.X, 0, a.Z) - Vector3.new(p.X, 0, p.Z)).Magnitude < 5 or (Vector3.new(b.X, 0, b.Z) - Vector3.new(p.X, 0, p.Z)).Magnitude < 5 then o:Destroy() end
			end
		end
	end
end

local AGE = {}

function AGE.rajada(p, em)
	-- lado = para onde empurra (+1 direita)
	avisa(p, em, { dica = p.lado > 0 and "Vem da esquerda: tire o pé" or "Vem da direita: tire o pé" })
	local agora = Relogio.servidor()
	Onibus.att("Rajada", p.lado * C.RAJADA * p.forca)
	Onibus.att("RajadaIni", agora + em)
	Onibus.att("RajadaFim", agora + em + C.RAJADA_DUR)
end

function AGE.raio(p, em)
	local e = Onibus.e
	local m, s = poste(e.s + 250 + math.max(0, e.v) * em, e.lado, em)
	if not m then return false end
	local b = m:GetPivot().Position
	local _, _, desvio = Rota.onde(b.X, b.Z)
	local livre = desvio < 0 and "DIREITA" or "ESQUERDA"
	avisa(p, em, { s = s, x = b.X, z = b.Z, dica = "Poste vai cair: devagar, pela " .. livre, livre = livre })
	X.espera(em, function()
		if not m.Parent then return end
		local x, z = Rota.ponto(s, e.lado)
		if X.evento then X.evento(nil, { t = "raio", x = b.X, y = 30, z = b.Z }) end
		if m.Name == "poste_rural" then soltaFios(m) end
		X.tomba(m, Vector3.new(x, 0, z), 84, 22)
	end)
	return true
end

function AGE.granizo(p, em)
	avisa(p, em)
	granizoAte = Relogio.agora() + em + C.GRANIZO_DUR
	X.granizoDe = Relogio.agora() + em
	estado:SetAttribute("GranizoDe", Relogio.servidor() + em)
	estado:SetAttribute("GranizoAte", Relogio.servidor() + em + C.GRANIZO_DUR)
end

function AGE.carro(p, em)
	local e = Onibus.e
	local base, s, r, px, pz, cai = e.s + 270 + math.max(0, e.v) * em, nil, 0, 0, 0, p.lado
	for k = 0, 5 do -- procura um lugar que não feche a estrada: de um lado, do outro, e um pouco mais à frente
		cai = k % 2 == 0 and p.lado or -p.lado
		local ps = math.min(Viagem.fim() - 260, base + math.floor(k / 2) * 45)
		local x, z, rumo = Rota.ponto(ps, e.lado)
		r = math.rad(rumo)
		px, pz = x - math.sin(r) * 13 * cai, z + math.cos(r) * 13 * cai -- lateral para a direita = (-sen, cos)
		if cabe(e.lado, ps, Solidos.carro(px, pz), em) then
			s = ps
			break
		end
	end
	if not s then return false end
	local livre = cai > 0 and "ESQUERDA" or "DIREITA"
	avisa(p, em, { s = math.floor(s), x = px, z = pz, dica = "Vai cair na pista: devagar, pela " .. livre, livre = livre })
	local chaves = { "carro_sedan", "carro_hatch", "carro_perua" }
	local pasta = Mapa.pasta()
	Relogio.solta(function()
		Relogio.espera(math.max(0, em - 1.6))
		if Mapa.pasta() ~= pasta then return end
		local alvo = CFrame.new(px, 0.06, pz) * CFrame.Angles(0, X.sorte() * 6.28, 0)
		local de = alvo * CFrame.new(0, 150, 0) * CFrame.Angles(1.2, 0.6, 2.4) + Vector3.new(-math.cos(r) * 190, 0, -math.sin(r) * 190)
		local m = Kit.poe(chaves[1 + math.floor(X.sorte() * #chaves) % #chaves], de, pasta)
		if not m then return end
		m.Name = "CarroCaido"
		m:SetAttribute("S", math.floor(s))
		for i = 1, 32 do
			local t = i / 32
			if not m.Parent then return end
			m:PivotTo(de:Lerp(alvo, t) + Vector3.new(0, 26 * math.sin(math.pi * t) * (1 - t), 0))
			Relogio.espera(0.045)
		end
		if X.evento then X.evento(nil, { t = "impacto", x = px, z = pz }) end
	end)
	return true
end

function AGE.vaca(p, em)
	avisa(p, em)
	if X.evento then X.evento(nil, { t = "vaca", lado = p.lado }) end
end

function AGE.apagao(p, em)
	avisa(p, em)
	X.espera(em, function() estado:SetAttribute("Apagao", true) end)
end

function AGE.poeirao(p, em)
	avisa(p, em, { dur = Config.POEIRAO.DUR })
	local agora = Relogio.servidor()
	poeira = { de = agora + em, ate = agora + em + Config.POEIRAO.DUR }
	estado:SetAttribute("PoeiraDe", poeira.de)
	estado:SetAttribute("PoeiraAte", poeira.ate)
end

function AGE.tornadinho(p, em)
	local e = Onibus.e
	local s = e.s + W.NA_FRENTE + math.max(0, e.v) * em
	local q = Viagem.parada(s)
	if s > Viagem.fim() - 220 or q and s > q.ini - 160 and s < q.fim + 60 then return false end -- nunca em cima do abrigo nem de uma parada
	local _, f = Rota.forquilha(s)
	if f and not e.rumos[f] then return false end -- cruza um braço que o ônibus ainda não escolheu: assustaria à toa
	mini = { te = Relogio.servidor() + em, s = s, l = p.lado, lado = f and e.rumos[f] or e.lado }
	avisa(p, em, { s = math.floor(s), te = mini.te, l = mini.l, braco = mini.lado, ponto = s })
	return true
end

--- Onde o tornado menor está agora. -> Vector3, força ou nil
function X.tornadinho()
	if not mini then return nil end
	local o, ds, forca = TornadinhoRegra.onde(mini, Relogio.servidor())
	local x, z, rumo = Rota.ponto(mini.s + ds, mini.lado)
	local r = math.rad(rumo)
	return Vector3.new(x - math.sin(r) * o, 0, z + math.cos(r) * o), forca
end

--- Distância de um ponto até a carroceria (0 = encostado nela).
local function ateOnibus(p)
	local l = Onibus.paraLocal(p)
	local dx, dz = math.max(0, math.abs(l.X) - 6.3), math.max(0, math.abs(l.Z) - 22.7)
	return math.sqrt(dx * dx + dz * dz)
end

local function passaMini(dt)
	local t = Relogio.servidor()
	if t > mini.te + TornadinhoRegra.DURA then
		mini = nil
		return
	end
	local p, forca = X.tornadinho()
	local k = TornadinhoRegra.pega(ateOnibus(p), forca)
	if k > 0 then
		Onibus.dano(W.DANO * k * dt, "vento")
		Onibus.att("Rajada", -mini.l * W.EMPURRA * k)
		Onibus.att("RajadaIni", t - 1)
		Onibus.att("RajadaFim", t + 0.45)
	end
	for _, j in ipairs(J.todos()) do
		local q = not j.bp and not j.perdido and not j.caido and J.posicao(j.plr)
		local kj = q and TornadinhoRegra.pega((Vector3.new(q.X, 0, q.Z) - p).Magnitude, forca) or 0
		if kj > 0 then J.machuca(j, W.DANO * 1.6 * kj * dt) end
	end
end

--- Boi i no mundo agora.
local function boiEm(h, i, t)
	local o, d, anda = BoiadaRegra.boi(h, i, t)
	local c, s = math.cos(h.rumo), math.sin(h.rumo)
	return Vector3.new(h.x + c * d - s * o, 0, h.z + s * d + c * o), anda
end
X.boiEm = boiEm

local function passaBoiada(h, e)
	if h.braco ~= "T" and Onibus.braco() ~= h.braco then return end
	local t, dist = Relogio.servidor(), h.s - e.s
	if h.te == 0 then
		if e.v > 8 and dist > 60 and dist < B.DISPARA + B.DISPARA_V * e.v then
			h.te = t
			X.publicaBoiada(h)
			avisa({ tipo = "boiada", lado = h.l }, 0, { s = math.floor(h.s), x = h.x, z = h.z })
		end
		return
	end
	if math.abs(e.v) < 4 or math.abs(dist) > 90 then return end
	for i = 1, BoiadaRegra.quantos(h.n) do
		if not h.fora[i] then
			local q = boiEm(h, i, t)
			if ateOnibus(q) < 0.9 then
				h.fora[i] = t
				e.ultimaBatida = Relogio.agora() -- a freada brusca daqui não conta de novo como batida
				Onibus.dano(B.DANO)
				X.publicaBoiada(h)
				if X.evento then X.evento(nil, { t = "boi", x = q.X, z = q.Z }) end
			end
		end
	end
end

--- Buzinaram: a boiada que está perto sai da frente. -> alguma escutou?
function X.buzina()
	local e, t, ouviu = Onibus.e, Relogio.servidor(), false
	for _, h in ipairs(bois) do
		if h.te > 0 and h.tb == 0 and t > h.te + 0.3 and math.abs(h.s - e.s) < B.BUZINA and (h.braco == "T" or Onibus.braco() == h.braco) then
			h.tb = t
			X.publicaBoiada(h)
			ouviu = true
		end
	end
	return ouviu
end

--- Dispara agora (testes e smoke usam direto).
function X.dispara(p, em)
	if not em then
		em = C.AVISO + (temProf("meteorologista") and C.AVISO_ESPECIALISTA or 0)
		if X.antes then em = math.min(C.AVISO_MAX, em + X.antes()) end
	end
	local ok = AGE[p.tipo](p, em)
	return ok ~= false
end

--- Tem teto em cima deste ponto?
function X.abrigado(pos)
	local r = RaycastParams.new()
	r.FilterType = Enum.RaycastFilterType.Exclude
	local fora = {}
	for _, j in ipairs(J.todos()) do if j.plr.Character then table.insert(fora, j.plr.Character) end end
	r.FilterDescendantsInstances = fora
	return workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, 60, 0), r) ~= nil
end

--- 5 vezes por segundo.
function X.passo(dt, agora)
	local e = Onibus.e
	if not lista or not e then return end
	while lista[prox] and e.maiorS >= lista[prox].s do
		local p = lista[prox]
		prox = prox + 1
		if e.maiorS - p.s < 160 then X.dispara(p) end -- depois de um reboque ou salto, os velhos não disparam juntos
	end
	for _, h in ipairs(bois) do passaBoiada(h, e) end
	if mini then passaMini(dt) end
	if poeira then
		local t, P = Relogio.servidor(), Config.POEIRAO
		if t > poeira.ate then
			poeira = nil
		elseif t >= poeira.de and math.abs(e.v) > (Onibus.modelo:GetAttribute("Farol") and P.VEL_FAROL or P.VEL) then
			Onibus.dano(P.DANO * dt)
			if X.sorte() < P.FURA * dt then Onibus.furaPneu() end
		end
	end
	if granizoAte and agora < granizoAte and agora >= (X.granizoDe or 0) then
		if math.abs(e.v) > C.GRANIZO_VEL then
			Onibus.dano(C.GRANIZO_DANO * dt)
			if X.sorte() < C.GRANIZO_FURA * dt then Onibus.furaPneu() end
		end
		for _, j in ipairs(J.todos()) do
			if not j.bp and not j.perdido and not j.caido then
				local pos = J.posicao(j.plr)
				if pos and not X.abrigado(pos) then J.machuca(j, C.GRANIZO_PESSOA * dt) end
			end
		end
	end
end

return X

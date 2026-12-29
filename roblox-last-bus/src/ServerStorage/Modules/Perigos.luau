-- Perigos: o que a tempestade joga na estrada (Story: LASTBUS-TORNADO). Rajada de lado, raio que derruba poste, granizo, carro que cai
-- do céu, apagão e a vaca. Tudo avisa antes, diz o que fazer e sempre sobra um lado livre. Lista e números em Config.PERIGOS.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Relogio = require(script.Parent.Relogio)
local Rota = require(Shared.Rota)
local Viagem = require(Shared.Viagem)
local Kit = require(script.Parent.Kit)
local Mapa = require(script.Parent.Mapa)
local Solidos = require(Shared.Solidos)
local Onibus = require(script.Parent.Onibus)
local J = require(script.Parent.Jogadores)
local C = Config.PERIGO
local X = {}

X.evento = nil
X.sorte = math.random
X.espera = function(s, f) return Relogio.depois(s, f) end

local lista, estado, granizoAte, prox
local vem = {} -- o que já foi avisado e ainda vai cair: { retângulo, até quando }

local TEXTO = {
	rajada = { "RAJADA DE VENTO", "Tire o pé do acelerador" },
	raio = { "RAIO NA PISTA", "Um poste vai cair: devagar" },
	granizo = { "GRANIZO", "Reduza a velocidade ou procure um teto" },
	carro = { "CARRO VOANDO", "Vai cair na sua frente: devagar" },
	vaca = { "UMA VACA?!", "Olhem para cima" },
	apagao = { "APAGÃO", "Acenda os faróis" },
}
X.TEXTO = TEXTO

function X.comeca(sorte)
	estado = RS:WaitForChild("Estado")
	X.sorte = sorte or math.random
	lista, granizoAte, prox, vem = {}, 0, 1, {}
	for i, p in ipairs(Config.PERIGOS) do
		table.insert(lista, { s = p.s + X.sorte() * C.ATRASO, tipo = p.tipos[1 + math.floor(X.sorte() * #p.tipos) % #p.tipos], forca = p.forca or 1, lado = X.sorte() < 0.5 and -1 or 1, n = i })
	end
	estado:SetAttribute("GranizoAte", 0)
	estado:SetAttribute("Apagao", false)
end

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
				if m.Name == "poste" and not m:GetAttribute("Caiu") and not m:GetAttribute("Marca") then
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

--- Dispara agora (testes e smoke usam direto).
function X.dispara(p, em)
	local ok = AGE[p.tipo](p, em or C.AVISO + (temProf("meteorologista") and C.AVISO_ESPECIALISTA or 0))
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

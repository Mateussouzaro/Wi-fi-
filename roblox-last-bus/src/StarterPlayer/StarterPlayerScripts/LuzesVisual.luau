-- LuzesVisual: postes, lojas e túnel acesos ou no escuro (Story: LASTBUS-CIDADE). Toda lâmpada muda de cara com a energia do lugar; luz de
-- verdade (que ilumina) só nas mais perto da câmera, com uma quantidade fixa por qualidade. Antes de o Devorador chegar elas piscam e apagam.
local L = {}
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dados = require(Shared:WaitForChild("LuzesDados"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local P = require(script.Parent:WaitForChild("Pecas"))

L.QUANTAS = { 4, 8, 14 }
L.ALCANCE = 150
local LUGARES = { posto = true, mercado = true, oficina = true, rodoviaria = true }
-- como cada lâmpada ilumina: alcance, força, cor, feixe para baixo
local TIPO = {
	LuzPoste = { r = 46, b = 2.6, cor = Color3.fromRGB(255, 204, 138), feixe = 118 },
	LuzTeto = { r = 34, b = 1.5, cor = Color3.fromRGB(236, 244, 240), feixe = 150 },
	LuzEmerg = { r = 24, b = 1.1, cor = Color3.fromRGB(255, 236, 200), feixe = 160 },
	LuzAlerta = { r = 30, b = 2.4, cor = Color3.fromRGB(255, 138, 42) },
	LuzSinal = { r = 26, b = 2.6, cor = Color3.fromRGB(255, 70, 50) },
	Giro = { r = 26, b = 2.2, cor = Color3.fromRGB(242, 154, 46) },
}
local lampadas, versao, pool, pasta = {}, -1, {}, nil
local estados = setmetatable({}, { __mode = "k" }) -- MeshPart -> { cor, aceso }
local t = 0

--- Esta lâmpada tem energia? -> aceso (bool), piscando (bool)
local function energia(q)
	local lugar = q.lugar
	if q.parte == "LuzEmerg" then return not N.est("Luz_" .. lugar, false), true end
	if q.parte == "LuzAlerta" or q.parte == "Giro" then return true, false end
	if q.parte == "LuzSinal" then -- alguém esperando resgate naquele ponto
		for _, plr in ipairs(Players:GetPlayers()) do
			local _, h = N.corpo(plr)
			if plr:GetAttribute("Resgate") and h and (h.Position - q.pos).Magnitude < 60 then return true, false end
		end
		return false, false
	end
	if q.chave == "abrigo" or q.chave == "radio_emergencia" or q.chave == "alavanca_portao" then return true, false end
	if lugar then return N.est("Luz_" .. lugar, false), false end
	-- rua: apaga no apagão, com poste caído e quando a tempestade alcança o quarteirão
	if N.est("Apagao", false) or q.i.m:GetAttribute("Caiu") or q.i.estagio >= 2 then return false, false end
	local d = q.i.s - N.T.s
	if N.T.ativa and d < Config.TORNADO.RAIO_ESTRAGO[1] + 90 then return d > Config.TORNADO.RAIO_ESTRAGO[2] * 0.6 and d > -200, true end
	return true, false
end

--- Lugar (posto, mercado...) mais perto desta peça, para as que dividem a energia dele.
local function lugarDe(i)
	if LUGARES[i.chave] then return i.chave end
	if i.chave ~= "bomba_diesel" and i.chave ~= "bomba_gas" and i.chave ~= "gerador" and i.chave ~= "maquina_lanche" then return nil end
	local melhor, d = nil, 130
	for _, o in ipairs(P.lista) do
		if LUGARES[o.chave] then
			local x = (o.base.Position - i.base.Position).Magnitude
			if x < d then melhor, d = o.chave, x end
		end
	end
	return melhor
end

local function refazer()
	versao = P.versao
	lampadas = {}
	for _, i in ipairs(P.lista) do
		local d = Dados[i.chave]
		if d then
			local lugar = lugarDe(i)
			for parte, l in pairs(d) do
				for n, c in ipairs(l) do
					table.insert(lampadas, { i = i, chave = i.chave, parte = parte, lugar = lugar, pos = i.base * Vector3.new(c[1], c[2], c[3]), n = n, comp = c[4], tipo = TIPO[parte], fase = (n * 0.37 + i.azar) % 1 })
				end
			end
		end
	end
end
L._lista = function() return lampadas end

local function piscar(q) return math.noise(t * 7.3, q.fase * 91, 0) > -0.12 end

local function pintar(q, aceso)
	for _, p in ipairs(P.partes(q.i.m, q.parte)) do
		if string.find(p.Name, "__luz") then
			local e = estados[p]
			if not e then
				e = { cor = p.Color }
				estados[p] = e
			end
			if e.aceso ~= aceso then
				e.aceso = aceso
				p.Material = aceso and Enum.Material.Neon or Enum.Material.SmoothPlastic
				p.Color = aceso and e.cor or Color3.new(e.cor.R * 0.3, e.cor.G * 0.3, e.cor.B * 0.32)
			end
		end
	end
end

local function lampada(k)
	local a = pool[k]
	if a then return a end
	if not pasta then
		pasta = Instance.new("Folder")
		pasta.Name = "Luzes"
		pasta.Parent = workspace
	end
	local p = Instance.new("Part")
	p.Name = "Luz"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = true, false, false, false, 1, Vector3.new(0.2, 0.2, 0.2)
	local f, o = Instance.new("SpotLight"), Instance.new("PointLight")
	f.Face, f.Enabled, o.Enabled = Enum.NormalId.Bottom, false, false
	f.Parent, o.Parent = p, p
	p.Parent = pasta
	a = { p = p, feixe = f, ponto = o }
	pool[k] = a
	return a
end

--- Cinco vezes por segundo.
function L.passo(dt)
	t = t + dt
	if versao ~= P.versao then refazer() end
	local cam = workspace.CurrentCamera.CFrame.Position
	local perto, feitas = {}, {}
	for _, q in ipairs(lampadas) do
		local d = (q.pos - cam).Magnitude
		if d < 520 then
			local aceso, falha = energia(q)
			if aceso and falha then aceso = piscar(q) end
			local chave = q.i
			feitas[chave] = feitas[chave] or {}
			if not feitas[chave][q.parte] then
				feitas[chave][q.parte] = true
				pintar(q, aceso and (q.parte ~= "LuzAlerta" and q.parte ~= "LuzSinal" or t % 1.1 < 0.6))
			end
			if aceso and q.tipo and d < L.ALCANCE then table.insert(perto, { d, q }) end
		end
	end
	table.sort(perto, function(a, b) return a[1] < b[1] end)
	local quantas = L.QUANTAS[N.qualidade()]
	for k = 1, math.max(quantas, #pool) do
		local q = k <= quantas and perto[k] and perto[k][2]
		if q or pool[k] then
			local a = lampada(k)
			if not q then
				a.feixe.Enabled, a.ponto.Enabled = false, false
			else
				local c = q.tipo
				local some = math.clamp((L.ALCANCE - perto[k][1]) / 40, 0, 1)
				if a.q ~= q then
					a.q = q
					a.p.CFrame = CFrame.new(q.pos - Vector3.new(0, 0.4, 0))
				end
				local l = c.feixe and a.feixe or a.ponto
				a.feixe.Enabled, a.ponto.Enabled = c.feixe ~= nil, c.feixe == nil
				l.Range, l.Color = c.r, c.cor
				l.Brightness = c.b * some * ((q.parte == "LuzAlerta" or q.parte == "LuzSinal") and (t % 1.1 < 0.6 and 1 or 0.1) or 1)
				if c.feixe then l.Angle = c.feixe end
			end
		end
	end
end

return L

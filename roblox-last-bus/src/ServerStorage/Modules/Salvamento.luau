-- Salvamento: experiência e números de cada pessoa (Story: LASTBUS-BASE). Guarda só a DIFERENÇA da sessão e soma dentro do UpdateAsync:
-- leitura que falha nunca apaga o que estava salvo, e cada gravação leva um número próprio: se só a resposta se perder, repetir não conta duas
-- vezes. Sem DataStore (Studio sem acesso, testes) vive na memória e o jogo segue igual.
local S = {}
local HttpService = game:GetService("HttpService")

S.LOJA = "LastBus_v1"
S.loja = nil -- DataStore (Boot liga); nil = memória
S.espera = task.wait
S.falhas = 0

local sessoes = {}
local CAMPOS = { "xp", "viagens", "chegadas", "resgates", "km" }

--- Qualquer coisa que venha do armazenamento vira um registro válido.
function S.saneia(d)
	local r = { profs = {} }
	d = type(d) == "table" and d or {}
	for _, c in ipairs(CAMPOS) do
		local v = d[c]
		r[c] = type(v) == "number" and v == v and v > 0 and v < 1e12 and math.floor(v) or 0
	end
	for k, v in pairs(type(d.profs) == "table" and d.profs or {}) do
		if type(k) == "string" and type(v) == "number" and v > 0 and v < 1e9 then r.profs[k] = math.floor(v) end
	end
	r.prof = type(d.prof) == "string" and d.prof or nil
	return r
end

--- velho + diferença
function S.junta(velho, dif)
	local r = S.saneia(velho)
	for _, c in ipairs(CAMPOS) do r[c] = r[c] + (dif[c] or 0) end
	for k, v in pairs(dif.profs or {}) do r.profs[k] = (r.profs[k] or 0) + v end
	if dif.prof then r.prof = dif.prof end
	return r
end

local function vazio(d)
	for _, c in ipairs(CAMPOS) do if (d[c] or 0) ~= 0 then return false end end
	return next(d.profs or {}) == nil and d.prof == nil
end

local function tenta(fn)
	local t = 1
	for i = 1, 4 do
		local ok, r = pcall(fn)
		if ok then return true, r end
		S.falhas = S.falhas + 1
		if i == 4 then return false, r end
		S.espera(t)
		t = t * 2
	end
	return false
end

local function chave(plr) return "j_" .. string.format("%.0f", plr.UserId) end

--- Lê (não trava quem entra: aoChegar roda quando os dados vêm).
function S.carrega(plr, aoChegar)
	local s = { base = S.saneia(nil), dif = { profs = {} }, lido = false }
	sessoes[plr] = s
	task.spawn(function()
		if S.loja then
			local ok, d = tenta(function() return S.loja:GetAsync(chave(plr)) end)
			if ok then s.base, s.lido = S.saneia(d), true end
		end
		if sessoes[plr] == s and aoChegar then aoChegar(S.de(plr)) end
	end)
end

--- O que vale agora: o salvo + a sessão (+ o que está sendo gravado neste instante).
function S.de(plr)
	local s = sessoes[plr]
	if not s then return S.saneia(nil) end
	return S.junta(s.voando and S.junta(s.base, s.voando) or s.base, s.dif)
end

--- Soma números da viagem. d = { xp, viagens, chegadas, resgates, km, prof }
function S.soma(plr, d)
	local s = sessoes[plr]
	if not s then return end
	for _, c in ipairs(CAMPOS) do s.dif[c] = (s.dif[c] or 0) + (d[c] or 0) end
	if d.prof then
		s.dif.prof = d.prof
		if (d.viagens or 0) > 0 then s.dif.profs[d.prof] = (s.dif.profs[d.prof] or 0) + 1 end
	end
	if typeof(plr) == "Instance" and plr.Parent then
		local v = S.de(plr)
		plr:SetAttribute("XP", v.xp)
		plr:SetAttribute("Viagens", v.viagens)
		plr:SetAttribute("Chegadas", v.chegadas)
	end
	task.spawn(S.grava, plr)
end

--- Grava o que falta. O pacote que não entrou fica em `voando` e vai de novo, com o mesmo número, na próxima vez.
function S.grava(plr)
	local s = sessoes[plr]
	if not s or s.gravando then return true end
	if not s.voando and vazio(s.dif) then return true end
	if not S.loja then return false end
	if not s.voando then
		s.voando, s.dif = s.dif, { profs = {} }
		s.voando.id = HttpService:GenerateGUID(false)
	end
	local x = s.voando
	s.gravando = true
	local ok, novo = tenta(function()
		return S.loja:UpdateAsync(chave(plr), function(velho)
			if type(velho) == "table" and velho.pacote == x.id then return velho end -- já tinha entrado
			local r = S.junta(velho, x)
			r.pacote = x.id
			return r
		end)
	end)
	s.gravando = false
	if not ok then return false end
	s.base, s.lido, s.voando = S.saneia(novo), true, nil
	return S.grava(plr) -- o que chegou enquanto gravava
end

function S.sai(plr)
	local s = sessoes[plr]
	if not s then return end
	for _ = 1, 40 do
		if not s.gravando then break end
		S.espera(0.25)
	end
	S.grava(plr)
	if sessoes[plr] == s then sessoes[plr] = nil end
end

--- Servidor desligando: grava todo mundo ao mesmo tempo.
function S.fecha()
	local falta = 0
	for plr in pairs(sessoes) do
		falta = falta + 1
		task.spawn(function()
			pcall(S.grava, plr)
			falta = falta - 1
		end)
	end
	local t = 0
	while falta > 0 and t < 25 do
		S.espera(0.25)
		t = t + 0.25
	end
end

return S

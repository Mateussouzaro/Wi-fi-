-- NOITE SEM NATAL: malhas enviadas (Ids.modelos) por InsertService, com o giro do upload desfeito (Story: NOITE-FATIA).
-- Sonda real (production/qa/noite-vila-sonda.json): o upload gira TUDO 180° em Y em volta da origem (posição (-x, y, -z),
-- CFrame das partes = identidade, malha assada girada). Desfaz: cada parte -> Ry(pi) * CFrame. Depois disso o molde está
-- no referencial do *_info.json (VilaDados) com origem no chão, e colocar(chave, cf) = cf * CFrame(parte).
local Modelos = {}
local RS = game:GetService("ReplicatedStorage")
local Ids = require(RS.Shared.Ids)
local GIRO = CFrame.Angles(0, math.pi, 0)

Modelos.estado = {} -- chave -> "ok" | "sem_id" | "erro: ..."
local cache = {}

--- troca nos testes (o mock não tem InsertService)
function Modelos.carregar(id) return game:GetService("InsertService"):LoadAsset(id) end

--- molde corrigido (não parentado) ou nil
function Modelos.molde(chave)
	if cache[chave] ~= nil then return cache[chave] or nil end
	local id = Ids.modelos[chave] or (Ids.malhas and Ids.malhas[chave])
	if not id or id == 0 then
		Modelos.estado[chave] = "sem_id"
		cache[chave] = false
		return nil
	end
	local ok, m = pcall(Modelos.carregar, id)
	if not ok or not m then
		Modelos.estado[chave] = "erro: " .. tostring(m)
		cache[chave] = false
		warn("[Modelos] " .. chave .. ": " .. tostring(m))
		return nil
	end
	local n = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CFrame = GIRO * d.CFrame
			d.Anchored = true
			n += 1
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy() -- um Model enviado nunca deveria ter scripts; por garantia
		end
	end
	m.Name = chave
	Modelos.estado[chave] = "ok"
	cache[chave] = m
	return m
end

--- carrega vários moldes em paralelo (o LoadAsset leva ~1-3 s cada; em série o boot passava de 90 s)
function Modelos.precarregar(chaves, limite)
	local faltam = #chaves
	for _, k in ipairs(chaves) do
		task.spawn(function()
			pcall(Modelos.molde, k)
			faltam -= 1
		end)
	end
	local t0 = os.clock()
	while faltam > 0 and os.clock() - t0 < (limite or 60) do task.wait(0.1) end
	return faltam == 0
end

--- clona o molde e coloca em cf (origem do info) -> Model ou nil
function Modelos.colocar(chave, cf, pai, nome)
	local molde = Modelos.molde(chave)
	if not molde then return nil end
	local m = molde:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.CFrame = cf * d.CFrame end
	end
	pcall(function() m.WorldPivot = cf end)
	m.Name = nome or chave
	m.Parent = pai
	return m
end

--- partes (BasePart) do modelo por nome
function Modelos.partes(m)
	local t = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then t[d.Name] = d end
	end
	return t
end

function Modelos._reiniciar()
	cache = {}
	Modelos.estado = {}
end

return Modelos

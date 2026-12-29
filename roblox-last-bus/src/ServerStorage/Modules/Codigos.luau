-- Codigos: em que terminal está a sala de cada código (Story: LASTBUS-SALAS). Os terminais dividem uma lista no MemoryStore, que o Roblox
-- apaga sozinho depois de `vale` segundos; quem tem sala aberta renova. Sem MemoryStore (Studio, testes) cada servidor só conhece as suas.
local K = { mapa = nil, falhas = 0 }

function K.liga()
	local ok, m = pcall(function() return game:GetService("MemoryStoreService"):GetHashMap("LastBusSalas_v1") end)
	if ok then K.mapa = m end
	return ok
end

local function tenta(fn)
	local ok, r = pcall(fn)
	if not ok then K.falhas = K.falhas + 1 end
	return ok, r
end

--- Guarda ou renova. -> false só quando OUTRO servidor já usa este código
function K.guarda(codigo, servidor, vale)
	if not K.mapa then return true end
	local outro = false
	tenta(function()
		return K.mapa:UpdateAsync(tostring(codigo), function(v)
			outro = type(v) == "table" and v.servidor ~= servidor
			if outro then return nil end
			return { servidor = servidor }
		end, vale)
	end)
	return not outro
end

--- -> id do servidor onde a sala está | nil
function K.acha(codigo)
	if not K.mapa then return nil end
	local ok, v = tenta(function() return K.mapa:GetAsync(tostring(codigo)) end)
	return ok and type(v) == "table" and type(v.servidor) == "string" and v.servidor or nil
end

function K.solta(codigo)
	if K.mapa then tenta(function() return K.mapa:RemoveAsync(tostring(codigo)) end) end
end

return K

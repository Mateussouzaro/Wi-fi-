-- Pecas: a lista das peças do mapa que este aparelho conhece agora (Story: LASTBUS-TORNADO). O mapa entra e sai em trechos; destruição e luzes
-- consultam daqui em vez de varrer o mundo cada uma. Cada item: { m, chave, s, azar, largura, marca, base (CFrame de fábrica) }.
local P = { lista = {}, versao = 0 }
local trechos = {} -- pasta -> { n, itens }

local function item(m)
	local chave = m:GetAttribute("Chave") or m.Name
	return { m = m, chave = chave, s = m:GetAttribute("S") or 0, azar = m:GetAttribute("Azar") or 0.5, largura = m:GetAttribute("Largura"), marca = m:GetAttribute("Marca"), base = m:GetPivot(), estagio = 0 }
end

--- Duas vezes por segundo: refaz só os trechos que mudaram.
function P.passo()
	local mapa = workspace:FindFirstChild("Mapa")
	local mudou = false
	if P.mapa ~= mapa then
		P.mapa, trechos, mudou = mapa, {}, true
	end
	if mapa then
		for _, f in ipairs(mapa:GetChildren()) do
			if string.sub(f.Name, 1, 6) == "Trecho" then
				local filhos = f:GetChildren()
				local t = trechos[f]
				if not t or t.n ~= #filhos then
					local antes = {}
					for _, i in ipairs(t and t.itens or {}) do antes[i.m] = i end
					t = { n = #filhos, itens = {} }
					for _, m in ipairs(filhos) do
						if m:IsA("Model") then table.insert(t.itens, antes[m] or item(m)) end
					end
					trechos[f] = t
					mudou = true
				end
			end
		end
	end
	for f in pairs(trechos) do
		if f.Parent ~= mapa then
			trechos[f] = nil
			mudou = true
		end
	end
	if not mudou then return end
	P.versao = P.versao + 1
	P.lista = {}
	for _, t in pairs(trechos) do
		for _, i in ipairs(t.itens) do table.insert(P.lista, i) end
	end
	table.sort(P.lista, function(a, b) return a.s < b.s end)
end

--- Partes desenhadas de uma peça cujo nome começa por `parte` (as malhas podem chegar depois do modelo).
function P.partes(m, parte)
	local r = {}
	local n = #parte
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("MeshPart") and string.sub(p.Name, 1, n) == parte and string.sub(p.Name, n + 1, n + 2) == "__" then table.insert(r, p) end
	end
	return r
end

return P

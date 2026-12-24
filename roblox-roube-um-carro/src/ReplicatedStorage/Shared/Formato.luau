-- Números e tempos em pt-BR para a interface ("1,5 mil", "2,3 mi", "4 bi", "01:05"). Puro.
-- maiusculas() adaptado de roblox-fazenda-amiga/src/Craques.lua (string.upper não conhece acentos).
local Formato = {}

local SUFIXOS = { { 1e12, "tri" }, { 1e9, "bi" }, { 1e6, "mi" }, { 1e3, "mil" } }

local function virgula(s: string): string
	return (string.gsub(s, "%.", ","))
end

--- Número curto: < 1000 inteiro; depois 1 casa abaixo de 100 da unidade ("1,5 mil", "12,3 mi", "250 mil"). Trunca.
function Formato.numero(n: number): string
	n = tonumber(n) or 0
	local neg = n < 0
	n = math.abs(n)
	local s = tostring(math.floor(n))
	for _, suf in ipairs(SUFIXOS) do
		if n >= suf[1] then
			local v = n / suf[1]
			if v < 100 then
				local t = math.floor(v * 10 + 1e-9) / 10
				s = (t == math.floor(t)) and string.format("%d", t) or virgula(string.format("%.1f", t))
			else
				s = string.format("%d", math.floor(v))
			end
			s = s .. " " .. suf[2]
			break
		end
	end
	return (neg and "-" or "") .. s
end

--- Dinheiro do jogo: "$1,5 mil".
function Formato.dinheiro(n: number): string
	local s = Formato.numero(n)
	if string.sub(s, 1, 1) == "-" then return "-$" .. string.sub(s, 2) end
	return "$" .. s
end

--- Inteiro com ponto de milhar: 12000 -> "12.000".
function Formato.milhar(n: number): string
	local s = tostring(math.floor(math.abs(n)))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1.")))
	if string.sub(out, 1, 1) == "." then out = string.sub(out, 2) end
	return (n < 0 and "-" or "") .. out
end

--- Tempo mm:ss (≥ 1 h: h:mm:ss). Negativo vira 00:00.
function Formato.tempo(seg: number): string
	seg = math.max(0, math.floor(seg))
	local h, m, s = math.floor(seg / 3600), math.floor(seg / 60) % 60, seg % 60
	if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
	return string.format("%02d:%02d", m, s)
end

--- Porcentagem com vírgula, sem zeros sobrando: 0.29 -> "0,29%", 50 -> "50%".
function Formato.porcentagem(p: number): string
	local s = string.format("%.2f", p)
	s = string.gsub(s, "0+$", "")
	s = string.gsub(s, "%.$", "")
	return virgula(s) .. "%"
end

local MAIUSCULA = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ú"] = "Ú", ["ç"] = "Ç" }
--- Maiúsculas com acentos do português.
function Formato.maiusculas(s: string): string
	s = string.upper(tostring(s))
	for a, b in pairs(MAIUSCULA) do s = string.gsub(s, a, b) end
	return s
end

return Formato

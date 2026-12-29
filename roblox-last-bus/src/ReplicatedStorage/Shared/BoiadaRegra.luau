-- BoiadaRegra: a boiada que atravessa a estrada (PURO: servidor e aparelhos fazem a mesma conta). Story: LASTBUS-ROCA
-- Os bois esperam no acostamento do lado l (-1 esquerda, 1 direita). Quando o ônibus chega perto, atravessam em fila solta. A buzina apressa quem já
-- está na pista, faz voltar quem mal entrou e segura quem ainda não saiu do acostamento.
local C = require(script.Parent.Config).BOIADA
local R = {}

--- Sorte fixa de cada boi: a mesma em todos os aparelhos. -> 0..1
local function sorte(n, i, k)
	local x = math.sin(n * 12.9898 + i * 78.233 + k * 37.719) * 43758.5453
	return x - math.floor(x)
end
R.sorte = sorte

--- Quantos bois tem a boiada n.
function R.quantos(n) return C.BOIS[1] + math.floor(sorte(n, 0, 1) * (C.BOIS[2] - C.BOIS[1] + 1)) end

--- O jeito do boi i: { a = onde espera, b = onde para do outro lado (laterais, sempre positivas), d = posição ao longo da estrada, v, atraso, cor }
function R.jeito(n, i)
	local q = R.quantos(n)
	return {
		a = C.FICA + 3.5 * sorte(n, i, 2), b = C.FICA + 3.5 * sorte(n, i, 3), d = (i - (q + 1) / 2) * 4.8 + (sorte(n, i, 4) - 0.5) * 2.6,
		v = C.VEL + C.VARIA * sorte(n, i, 5), atraso = 0.45 * ((i * 5) % q) + 0.8 * sorte(n, i, 6), cor = sorte(n, i, 7),
	}
end

--- Boi i da boiada h na hora t. h = { n, l, te = hora em que começaram (0 = esperando), tb = hora do susto (0 = ninguém buzinou), fora = { [i] = hora da batida } }
--- -> o (lateral), d (ao longo da estrada a partir da marca), anda (studs/s; negativo = voltando), jeito
function R.boi(h, i, t)
	local j = R.jeito(h.n, i)
	local L = j.a + j.b
	local te, tb = h.te or 0, h.tb or 0
	local p, anda = 0, 0
	if te > 0 and t > te + j.atraso then
		p, anda = j.v * (t - te - j.atraso), j.v
		if tb > 0 and t > tb then
			local pb = j.v * (tb - te - j.atraso) -- até onde tinha ido quando buzinaram
			if pb <= j.a - 28 then -- ainda no acostamento: espera o ônibus passar
				p, anda = math.max(0, pb), 0
				if t > tb + C.SEGURA + j.atraso then p, anda = p + j.v * (t - tb - C.SEGURA - j.atraso), j.v end
			elseif pb < j.a - 14 then
				p, anda = pb - C.CORRE * (t - tb), -C.CORRE
				if p <= 0 then p, anda = 0, 0 end
			else
				p, anda = pb + C.CORRE * (t - tb), C.CORRE
			end
		end
	end
	local tf = h.fora and h.fora[i]
	if tf and t > tf then
		local antes = R.boi({ n = h.n, l = h.l, te = te, tb = tb }, i, tf)
		p, anda = j.a - antes * h.l + C.CORRE * 1.25 * (t - tf), C.CORRE * 1.25
	end
	if p >= L then p, anda = L, 0 end
	return h.l * (j.a - p), j.d, anda, j
end

--- Ainda tem boi a menos de `meia` do eixo da estrada?
function R.naPista(h, t, meia)
	for i = 1, R.quantos(h.n) do
		if math.abs((R.boi(h, i, t))) < meia then return true end
	end
	return false
end

--- Estado em texto, para viajar num atributo só: "n;l;te;tb;i:tf,i:tf"
function R.escreve(h)
	local f = {}
	for i = 1, R.quantos(h.n) do
		if h.fora and h.fora[i] then table.insert(f, string.format("%d:%.2f", i, h.fora[i])) end
	end
	return string.format("%d;%d;%.2f;%.2f;%s", h.n, h.l, h.te or 0, h.tb or 0, table.concat(f, ","))
end

function R.le(texto)
	local n, l, te, tb, f = string.match(tostring(texto or ""), "^(%d+);(%-?%d+);([%d%.]+);([%d%.]+);(.*)$")
	if not n then return nil end
	local h = { n = tonumber(n), l = tonumber(l), te = tonumber(te), tb = tonumber(tb), fora = {} }
	for i, tf in string.gmatch(f, "(%d+):([%d%.]+)") do h.fora[tonumber(i)] = tonumber(tf) end
	return h
end

return R

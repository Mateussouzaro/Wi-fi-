-- Mapa: monta a estrada em trechos de 100 studs conforme o ônibus avança e retira os que ficaram para trás vazios.
-- A semente da partida decide prédios e cores. Peças em ServerStorage/Mapas (uma tabela por região, tools/mapa). Story: LASTBUS-CIDADE
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rota = require(Shared.Rota)
local Regioes = require(Shared.Regioes)
local Viagem = require(Shared.Viagem)
local Materiais = require(Shared.Materiais)
local Kit = require(script.Parent.Kit)
local Mapa = {}

Mapa.FRENTE, Mapa.TRAS = 1250, 760 -- studs mantidos à frente e atrás do ônibus
Mapa.LIMITE = 510 -- parede invisível dos dois lados
Mapa.aoMontar = nil -- function(chave, modelo, marca, cf, trecho)
Mapa.aoRetirar = nil -- function(trecho)

local pasta, montados, semente
local trechos -- [n] = { { região, trecho }, ... }: na emenda de duas regiões um trecho tem peças das duas
local PAREDES = { 0xE8D3A0, 0xE3A35A, 0xD98A6A, 0xA9C6B2, 0x9FB9CC, 0xE9E3D2, 0xD7B7A2, 0xC9D0A6, 0xE6C15C, 0xC77F6B, 0x8FB0A8, 0xEBDCC0 }

local function cor(h) return Color3.fromRGB(math.floor(h / 65536) % 256, math.floor(h / 256) % 256, h % 256) end

--- 0..1 que depende só da semente e do lugar.
local function sorte(a, b, c)
	local r = math.sin(a * 12.9898 + b * 78.233 + c * 37.719 + (semente or 1) * 0.6180339) * 43758.5453
	return r - math.floor(r)
end

local MAIOR = 2000 -- uma peça da Roblox vai até 2048 studs de lado

--- Fim do mundo desta viagem, em x (a curta termina atrás do abrigo do km 10).
local function ultimoX()
	local s, x = Viagem.fim(), 0
	for _, r in ipairs(Rota.regioes) do
		if s > r.ini then x = r.x1 end
	end
	return x + 45
end

local function chao()
	local f = Instance.new("Folder")
	f.Name = "Chao"
	local function peca(nome, x, y, z, sx, sy, sz)
		local p = Instance.new("Part")
		p.Name = nome
		p.Anchored = true
		p.CastShadow = false
		p.Size = Vector3.new(sx, sy, sz)
		p.CFrame = CFrame.new(x, y, z)
		p.Parent = f
		return p
	end
	local fim, n = ultimoX(), #Rota.regioes
	for i, r in ipairs(Rota.regioes) do
		local x0, x1 = i == 1 and r.x0 - 1620 or r.x0, (i == n or r.x1 + 45 >= fim) and r.x1 + 1620 or r.x1
		if x0 < fim then
			local m = Materiais[r.chao] or Materiais.terra
			local partes = math.ceil((x1 - x0) / MAIOR)
			local passo = (x1 - x0) / partes
			for k = 1, partes do
				for iz = -1, 0 do
					local p = peca("Terra", x0 + passo * (k - 0.5), r.y - 4, 700 + 1400 * iz, passo, 8, 1400)
					p.Color = cor(r.cor)
					p.Material = Enum.Material[m and m[1] or "Ground"]
					if m then p.MaterialVariant = m[2] end
					p.TopSurface = Enum.SurfaceType.Smooth
				end
			end
		end
	end
	-- limites: ninguém sai andando pelo descampado (a oficina termina em z = 482)
	local L = Mapa.LIMITE
	local function parede(x, z, sx, sz)
		local p = peca("Limite", x, 60, z, sx, 200, sz)
		p.Transparency = 1
		p.CanQuery = false
	end
	local partes = math.ceil((fim + 395) / MAIOR)
	local passo = (fim + 395) / partes
	for k = 1, partes do
		parede(-395 + passo * (k - 0.5), L, passo, 4)
		parede(-395 + passo * (k - 0.5), -L, passo, 4)
	end
	parede(-395, 0, 4, L * 2)
	parede(fim, 0, 4, L * 2)
	f.Parent = pasta
end

local lugares = {} -- [lugar] = { primeiro trecho, último }

--- Trechos que um lugar ocupa -> { primeiro, último } | nil
function Mapa.lugar(nome) return lugares[nome] end

--- Junta os trechos de todas as regiões por número (x / 100).
local function indice()
	local r = {}
	local mapas = script.Parent.Parent:WaitForChild("Mapas")
	for i = 1, #Rota.regioes do
		local D = require(mapas:WaitForChild("Regiao" .. i))
		for n, T in pairs(D.trechos) do
			r[n] = r[n] or {}
			table.insert(r[n], { D, T })
			for _, q in ipairs(T.p) do
				local lugar = q[6] and (string.match(q[6], "^([%w_]+)%.") or q[6])
				if lugar and Regioes.LUGARES[lugar] then
					local l = lugares[lugar] or { n, n }
					l[1], l[2] = math.min(l[1], n), math.max(l[2], n)
					lugares[lugar] = l
				end
			end
		end
	end
	return r
end

local function giro(g) return CFrame.Angles(0, math.rad(g), 0) end

--- Peças e prédios de uma região neste trecho.
local function monta(n, Dados, T, f)
	local destino = Viagem.id()
	for i, q in ipairs(T.p) do
		local chave = Dados.CHAVES[q[1]]
		local cf = CFrame.new(q[2], q[3], q[4]) * giro(q[5])
		local m = (not q[7] or q[7] == destino) and Kit.poe(chave, cf, f)
		if m then
			m:SetAttribute("S", math.floor((Rota.onde(q[2], q[4]))))
			m:SetAttribute("Azar", math.floor(sorte(n, i, 1) * 100) / 100)
			if q[6] and q[6] ~= "" then m:SetAttribute("Marca", q[6]) end
			m.Parent = f
			if Mapa.aoMontar then Mapa.aoMontar(chave, m, q[6] or "", cf, n) end
		end
	end
	for i, q in ipairs(T.l) do
		local L = (q[6] == 1 and Dados.LISOS or Dados.LOTES)[q[1]] -- 1 = atrás de um ponto de ônibus: prédio sem toldo
		local acaso = q[7] and sorte(q[7], 7, 6) or sorte(n, i, 2) -- lotes do mesmo bloco saem iguais: uma lavoura inteira de milho
		local chave = L[1 + math.floor(acaso * #L) % #L]
		local m = Kit.poe(chave, CFrame.new(q[2], q[3], q[4]) * giro(q[5]), f)
		if m then
			m.Name = "Predio"
			m:SetAttribute("Chave", chave)
			m:SetAttribute("Largura", q[1])
			m:SetAttribute("S", math.floor((Rota.onde(q[2], q[4]))))
			m:SetAttribute("Azar", math.floor(sorte(n, i, 3) * 100) / 100)
			if sorte(n, i, 4) < 0.72 then Kit.pinta(m, cor(PAREDES[1 + math.floor(sorte(n, i, 5) * #PAREDES) % #PAREDES])) end
		end
	end
end

--- Monta um trecho inteiro.
function Mapa.monta(n)
	if not trechos[n] or montados[n] or n * 100 >= ultimoX() then return false end
	local f = Instance.new("Folder")
	f.Name = "Trecho" .. n
	montados[n] = f
	for _, q in ipairs(trechos[n]) do monta(n, q[1], q[2], f) end
	f.Parent = pasta
	return true
end

function Mapa.retira(n)
	local f = montados[n]
	if not f then return end
	if Mapa.aoRetirar then Mapa.aoRetirar(n) end
	montados[n] = nil
	f:Destroy()
end

function Mapa.montado(n) return montados ~= nil and montados[n] ~= nil end

--- Começa um mapa novo (apaga o anterior). Nada além do chão é montado aqui: quem monta é passo().
function Mapa.comeca(s)
	if pasta then
		for n in pairs(montados) do
			if Mapa.aoRetirar then Mapa.aoRetirar(n) end
		end
		pasta:Destroy()
	end
	semente = s
	trechos = trechos or indice()
	montados = {}
	pasta = Instance.new("Folder")
	pasta.Name = "Mapa"
	chao()
	pasta.Parent = workspace
	return pasta
end

function Mapa.pasta() return pasta end

--- O destino mudou antes da saída: chão e paredes de novo, até o fim novo.
function Mapa.refazLimites()
	pasta.Chao:Destroy()
	chao()
end

--- Mantém a janela em volta do ônibus (x) e de quem está a pé. xs = posições x a preservar; xTornado = onde ele está.
--- Monta no máximo `limite` trechos por chamada, do mais perto para o mais longe. -> quantos faltam
function Mapa.passo(xOnibus, xs, xTornado, limite)
	local falta, fim = {}, ultimoX()
	for n in pairs(trechos) do
		local a, b = n * 100, n * 100 + 100
		local perto = b > xOnibus - Mapa.TRAS and a < xOnibus + Mapa.FRENTE
		for _, x in ipairs(xs or {}) do
			if b > x - 320 and a < x + 700 then perto = true end
		end
		if perto and not montados[n] and a < fim then
			table.insert(falta, { n, math.abs((a + b) / 2 - xOnibus - 200) })
		elseif not perto and montados[n] and b < xOnibus and (xTornado or -1e9) > b + 250 then
			Mapa.retira(n)
		end
	end
	table.sort(falta, function(p, q) return p[2] < q[2] end)
	for i = 1, math.min(limite or 1, #falta) do Mapa.monta(falta[i][1]) end
	return math.max(0, #falta - (limite or 1))
end

return Mapa

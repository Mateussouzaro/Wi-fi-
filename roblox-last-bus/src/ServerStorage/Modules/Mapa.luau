-- Mapa: monta a estrada em trechos de 100 studs conforme o ônibus avança e retira os que ficaram para trás vazios.
-- A semente da partida decide prédios e cores. Dados de Shared/MapaDados (tools/mapa/regiao1.py). Story: LASTBUS-CIDADE
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Dados = require(Shared.MapaDados)
local Rota = require(Shared.Rota)
local Materiais = require(Shared.Materiais)
local Kit = require(script.Parent.Kit)
local Mapa = {}

Mapa.FRENTE, Mapa.TRAS = 1250, 760 -- studs mantidos à frente e atrás do ônibus
Mapa.LIMITE = 510 -- parede invisível dos dois lados
Mapa.aoMontar = nil -- function(chave, modelo, marca, cf, trecho)
Mapa.aoRetirar = nil -- function(trecho)

local pasta, montados, semente
local PAREDES = { 0xE8D3A0, 0xE3A35A, 0xD98A6A, 0xA9C6B2, 0x9FB9CC, 0xE9E3D2, 0xD7B7A2, 0xC9D0A6, 0xE6C15C, 0xC77F6B, 0x8FB0A8, 0xEBDCC0 }

local function cor(h) return Color3.fromRGB(math.floor(h / 65536) % 256, math.floor(h / 256) % 256, h % 256) end

--- 0..1 que depende só da semente e do lugar.
local function sorte(a, b, c)
	local r = math.sin(a * 12.9898 + b * 78.233 + c * 37.719 + (semente or 1) * 0.6180339) * 43758.5453
	return r - math.floor(r)
end

local function chao()
	local f = Instance.new("Folder")
	f.Name = "Chao"
	local m = Materiais.terra
	for ix = 0, 2 do
		for iz = -1, 0 do
			local p = Instance.new("Part")
			p.Name = "Terra"
			p.Anchored = true
			p.Size = Vector3.new(2040, 8, 1400)
			p.CFrame = CFrame.new(-1020 + 2040 * ix + 420, -4, 700 + 1400 * iz)
			p.Color = Color3.fromRGB(255, 255, 255)
			p.Material = Enum.Material[m and m[1] or "Ground"]
			if m then p.MaterialVariant = m[2] end
			p.TopSurface = Enum.SurfaceType.Smooth
			p.CastShadow = false
			p.Parent = f
		end
	end
	-- limites: ninguém sai andando pelo descampado (a oficina termina em z = 482)
	local L = Mapa.LIMITE
	for _, w in ipairs({ { 1800, 60, L, 5200, 4 }, { 1800, 60, -L, 5200, 4 }, { -395, 60, 0, 4, L * 2 }, { 4110, 60, 0, 4, L * 2 } }) do
		local p = Instance.new("Part")
		p.Name = "Limite"
		p.Anchored = true
		p.Transparency = 1
		p.CanQuery = false
		p.CastShadow = false
		p.Size = Vector3.new(w[4], 200, w[5])
		p.CFrame = CFrame.new(w[1], w[2], w[3])
		p.Parent = f
	end
	f.Parent = pasta
end

local function giro(g) return CFrame.Angles(0, math.rad(g), 0) end

--- Monta um trecho inteiro.
function Mapa.monta(n)
	local T = Dados.trechos[n]
	if not T or montados[n] then return false end
	local f = Instance.new("Folder")
	f.Name = "Trecho" .. n
	montados[n] = f
	for i, q in ipairs(T.p) do
		local chave = Dados.CHAVES[q[1]]
		local cf = CFrame.new(q[2], q[3], q[4]) * giro(q[5])
		local m = Kit.poe(chave, cf, f)
		if m then
			m:SetAttribute("S", math.floor((Rota.onde(q[2], q[4]))))
			m:SetAttribute("Azar", math.floor(sorte(n, i, 1) * 100) / 100)
			if q[6] then m:SetAttribute("Marca", q[6]) end
			m.Parent = f
			if Mapa.aoMontar then Mapa.aoMontar(chave, m, q[6] or "", cf, n) end
		end
	end
	for i, q in ipairs(T.l) do
		local L = (q[6] and Dados.LISOS or Dados.LOTES)[q[1]] -- 1 = atrás de um ponto de ônibus: prédio sem toldo
		local chave = L[1 + math.floor(sorte(n, i, 2) * #L) % #L]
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
	montados = {}
	pasta = Instance.new("Folder")
	pasta.Name = "Mapa"
	chao()
	pasta.Parent = workspace
	return pasta
end

function Mapa.pasta() return pasta end

--- Mantém a janela em volta do ônibus (x) e de quem está a pé. xs = posições x a preservar; xTornado = onde ele está.
--- Monta no máximo `limite` trechos por chamada, do mais perto para o mais longe. -> quantos faltam
function Mapa.passo(xOnibus, xs, xTornado, limite)
	local falta = {}
	for n in pairs(Dados.trechos) do
		local a, b = n * 100, n * 100 + 100
		local perto = b > xOnibus - Mapa.TRAS and a < xOnibus + Mapa.FRENTE
		for _, x in ipairs(xs or {}) do
			if b > x - 320 and a < x + 700 then perto = true end
		end
		if perto and not montados[n] then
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

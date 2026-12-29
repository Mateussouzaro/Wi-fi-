-- Detalhe: de longe, a miudeza que ocuparia poucos pixels deixa de ser desenhada (Story: LASTBUS-CELULAR). Um prédio tem umas 20 malhas e metade
-- delas (ferragem, cortina, cano) some na distância; lixeira, cone e móvel longe somem inteiros. O que fecha buraco de parede nunca some sozinho.
local D = {}
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Miudezas = require(Shared:WaitForChild("Miudezas"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local P = require(script.Parent:WaitForChild("Pecas"))
local FOLGA = 1.08 -- some num ponto e volta um pouco antes dele, para não piscar na divisa

local listas = {}
--- { raio, { alcance, malha }... } da peça, do que some primeiro ao que some por último; a linha sem malha vale a peça inteira. Alcance em raízes de área.
function D.lista(chave)
	local l = listas[chave]
	if l == nil then
		local a = Miudezas[chave]
		l = false
		if a then
			l = { raio = math.sqrt(a[1]) / 4 }
			for k = 2, #a do table.insert(l, { math.sqrt(a[k][1]), a[k][2] }) end
			table.insert(l, { math.sqrt(a[1]) })
		end
		listas[chave] = l
	end
	return l
end

--- Quantas linhas da lista ficam escondidas a esta distância; `antes` = quantas estão agora.
function D.quantas(l, d, k, antes)
	local n = antes
	while n < #l and l[n + 1][1] * k < d do n = n + 1 end
	while n > 0 and l[n][1] * k > d * FOLGA do n = n - 1 end
	return n
end

local function aplica(m, l, n)
	local fora, tudo = {}, n > 0 and l[n][2] == nil
	for k = 1, n do
		if l[k][2] then fora[l[k][2]] = true end
	end
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("MeshPart") then
			local v = (tudo or fora[p.Name] or p:GetAttribute("Fora")) and 1 or 0
			if p.LocalTransparencyModifier ~= v then p.LocalTransparencyModifier = v end
		end
	end
end

local volta = 0
--- Duas vezes por segundo: cada peça ganha ou perde a miudeza conforme a distância da câmera.
function D.passo()
	local cam = workspace.CurrentCamera.CFrame.Position
	local k = Config.DETALHE[N.qualidade()]
	volta = (volta + 1) % 4
	for q, i in ipairs(P.lista) do
		local l = not i.foi and D.lista(i.chave)
		if l then
			local d = (i.base.Position - cam).Magnitude - l.raio
			local n = D.quantas(l, d, k, i.detalhe or 0)
			local chegou = false
			if n > 0 and q % 4 == volta then -- malhas que o streaming entregou depois do modelo
				local filhos = #i.m:GetChildren()
				chegou, i.filhos = filhos ~= i.filhos, filhos
			end
			if n ~= (i.detalhe or 0) or chegou then
				i.detalhe = n
				aplica(i.m, l, n)
			end
			local r = i.ruina and D.lista("ruina" .. tostring(i.largura or 0))
			if r then
				local nr = D.quantas(r, d, k, i.detalheRuina or 0)
				if nr ~= (i.detalheRuina or 0) then
					i.detalheRuina = nr
					aplica(i.ruina, r, nr)
				end
			end
		end
	end
end

return D

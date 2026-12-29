-- Detalhe por distância (Story: LASTBUS-CELULAR): de longe a miudeza não é desenhada, o que fecha a parede continua, e o que o tornado levou não volta.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
PALCO.subir({ semente = 7, tudo = true, semPerigos = true })
LIGAR_APARELHO(JOGADOR(1, "Ana"), "toque")
local diag = RODAR_CLIENTE()
ANDAR(0.5)
for n = -4, 42 do Mapa.monta(n) end
local Pecas, Detalhe, N = CLI("Pecas"), CLI("Detalhe"), CLI("Nucleo")
Pecas.passo()

local function olha(x, z, q)
	N.opcao("qualidade", q)
	CAM.CFrame = CFrame.new(x, 12, z)
	for _ = 1, 4 do Detalhe.passo() end
end
local function conta(x, z, alcance)
	local n, o = 0, Vector3.new(x, 12, z)
	for _, f in ipairs(workspace.Mapa:GetChildren()) do
		for _, m in ipairs(f:GetChildren()) do
			for _, p in ipairs(m:GetChildren()) do
				if p:IsA("MeshPart") and p.LocalTransparencyModifier < 1 and (p.Position - o).Magnitude < alcance then n = n + 1 end
			end
		end
	end
	return n
end

-- o orçamento de peças, onde a cidade é mais cheia
local LUGARES = { rodoviaria = { 0, 60 }, rua = { 1000, -100 }, posto = { 1815, -160 }, mercado = { 1814, 300 } }
local LIMITE = { 2200, 2650, 3500 }
for nome, l in pairs(LUGARES) do
	for q = 1, 3 do
		olha(l[1], l[2], q)
		local n = conta(l[1], l[2], 720)
		check(n > 100 and n <= LIMITE[q], string.format("%s, qualidade %d: %d malhas desenhadas até 720 studs (limite %d)", nome, q, n, LIMITE[q]))
		print(string.format("%s q%d: %d (a 220 studs: %d)", nome, q, n, conta(l[1], l[2], 220)))
	end
end

-- um prédio, chegando perto e indo embora
local predio
for _, i in ipairs(Pecas.lista) do if i.chave == "predio40" then predio = i break end end
local function visiveis()
	local v, n = {}, 0
	for _, p in ipairs(predio.m:GetChildren()) do if p:IsA("MeshPart") and p.LocalTransparencyModifier < 1 then v[p.Name], n = true, n + 1 end end
	return v, n
end
local b = predio.base.Position
olha(b.X, b.Z + 40, 2)
local perto, nPerto = visiveis()
check(nPerto == 33, "de perto o prédio está inteiro: " .. nPerto)
olha(b.X, b.Z + 600, 2)
local longe, nLonge = visiveis()
check(nLonge < nPerto * 0.6, "a 600 studs, menos de 60% das malhas: " .. nLonge)
check(longe["Cima__parede__D9C79C"] and longe["Cima__liso__15120F"] and longe["Fixo__porta_aco__7E8A8C"], "parede, fundo das janelas e porta de aço continuam (o resto é conferido em test_modelos.py)")
olha(b.X, b.Z + 40, 2)
check(select(2, visiveis()) == nPerto, "chegando perto, volta tudo")

-- na divisa, tremer a câmera não faz piscar
local l = Detalhe.lista("predio40")
local d = l[6][1] * 44
local n1 = Detalhe.quantas(l, d + 0.5, 44, 0)
check(n1 >= 6 and Detalhe.quantas(l, d - 3, 44, n1) == n1 and Detalhe.quantas(l, d * 0.9, 44, n1) < n1, "some num ponto e só volta bem antes dele")

-- o que o tornado levou não volta quando a câmera chega perto
local E = CLI("EstragoVisual")
olha(b.X, b.Z + 600, 2)
E.aplicar(predio, 3, false)
olha(b.X, b.Z + 40, 2)
local depois = visiveis()
local sobrou = {}
for n in pairs(depois) do if n:find("^Vidro") or n:find("^Placa") then table.insert(sobrou, n) end end
check(#sobrou == 0 and depois["Fixo__parede__B9AC97"], "vidro e placa arrancados continuam fora: " .. table.concat(sobrou, ", "))

-- malha que o streaming entrega depois do modelo
olha(b.X, b.Z + 600, 2)
local nova = predio.m:FindFirstChild("Cima__borracha"):Clone()
nova.LocalTransparencyModifier = 0
predio.m:FindFirstChild("Cima__borracha"):Destroy()
nova.Parent = predio.m
local extra = Instance.new("Folder")
extra.Parent = predio.m
for _ = 1, 4 do Detalhe.passo() end
check(nova.LocalTransparencyModifier == 1, "malha que chega atrasada também é escondida")
check(next(diag.falhas) == nil, "sem erro no aparelho")
FIM()

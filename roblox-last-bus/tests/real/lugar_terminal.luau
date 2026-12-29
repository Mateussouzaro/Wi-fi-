-- LASTBUS-SALAS: o terminal montado pelo motor: arquivo, malhas no lugar, chão sem buraco, pontos de chegada e de volta livres, turma de doze corpos
-- de verdade sentada sem um entrar no outro, e a conta de peças (para o celular).
local function primeiros(l, n) return #l .. ": " .. table.concat(l, ", ", 1, math.min(n or 6, #l)) end
local SPS, faltam = game:GetService("StarterPlayer").StarterPlayerScripts, {}
for _, x in ipairs({ "Terminal", "TerminalCena", "TerminalPaineis", "Viajando" }) do if not SPS:FindFirstChild(x) then table.insert(faltam, x) end end
for _, x in ipairs({ "Terminal", "RotaDados" }) do if not SS.Mapas:FindFirstChild(x) and not SHARED:FindFirstChild(x) then table.insert(faltam, "mapa " .. x) end end
local chegada = game:GetService("ReplicatedFirst"):FindFirstChild("Chegada")
check(#faltam == 0 and chegada and chegada:IsA("LocalScript") and chegada.Enabled, "peças do lobby no arquivo; faltam " .. primeiros(faltam))

PALCO.subir({ modo = "TERMINAL" })
check(#H.erros == 0 and workspace:GetAttribute("Modo") == "TERMINAL", "terminal sobe sem erro " .. (H.erros[1] or ""))
ANDAR(0.5)
local pior, onde, conferidas = 0, "", 0
for _, m in ipairs(workspace.Mapa:GetDescendants()) do
	local molde = m:IsA("Model") and SS.Kit:FindFirstChild(m:GetAttribute("Chave") or m.Name)
	if molde then
		local pivo = m:GetPivot()
		for _, p in ipairs(m:GetChildren()) do
			local q = p:IsA("MeshPart") and molde:FindFirstChild(p.Name)
			if q then
				conferidas += 1
				local d = (pivo:PointToObjectSpace(p.Position) - q.Position).Magnitude + (p.Size - q.Size).Magnitude
				if d > pior then pior, onde = d, m.Name .. "/" .. p.Name end
			end
		end
	end
end
check(conferidas > 1500 and pior < 0.02, string.format("cada malha no lugar certo da peça: %d malhas, pior erro %.3f %s", conferidas, pior, onde))

-- chão: olhando de cima (abaixo da cobertura), no saguão, na plataforma e no pátio sempre há onde pisar
local so = RaycastParams.new()
so.FilterType = Enum.RaycastFilterType.Include
so.FilterDescendantsInstances = { workspace.Mapa }
so.RespectCanCollide = true
local raios, buracos = 0, {}
for x = -132, 132, 6 do
	for y = -70, 116, 6 do
		if y > 1 or math.abs(x) < 95 then
			raios += 1
			local toca = workspace:Raycast(Vector3.new(x, 11, -y), Vector3.new(0, -16, 0), so)
			if not toca or toca.Position.Y < -0.6 then table.insert(buracos, x .. "," .. y) end
		end
	end
end
check(raios > 1200 and #buracos == 0, raios .. " raios para o chão; buracos " .. primeiros(buracos))

-- onde se nasce e onde se desce do ônibus: cabe uma pessoa em pé, com piso debaixo
local function livre(cf)
	local p = OverlapParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = { workspace.Mapa }
	p.RespectCanCollide = true
	local l = workspace:GetPartBoundsInBox(cf * CFrame.new(0, 3.2, 0), Vector3.new(2, 4.6, 1.2), p)
	return #l == 0 and workspace:Raycast(cf.Position + Vector3.new(0, 2, 0), Vector3.new(0, -4, 0), so) ~= nil, l[1] and l[1]:GetFullName()
end
local presos = {}
local gente = {}
for i = 1, 12 do gente[i] = JOGADOR(700 + i, "P" .. i) end
ANDAR(2.5)
for i, plr in ipairs(gente) do
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then table.insert(presos, plr.Name .. " sem corpo") else
		local p = hrp.Position
		local chao = workspace:Raycast(p, Vector3.new(0, -8, 0), so)
		local ok, quem = false, "sem chão"
		if chao then ok, quem = livre(CFrame.new(p.X, chao.Position.Y, p.Z)) end
		if not ok then table.insert(presos, plr.Name .. " " .. tostring(quem)) end
	end
end
check(#presos == 0, "doze pessoas nascem em lugar livre; presas " .. primeiros(presos))

-- a turma inteira no mesmo ônibus: ninguém em cima de ninguém, e todos no corredor do fundo
PEDE(gente[1], "cria", { tam = 12, amigos = false, sala = 3 })
for i = 2, 12 do PEDE(gente[i], "entra", 3) end
ANDAR(0.5)
check(RS.Salas.Sala3:GetAttribute("N") == 12, "doze na sala: " .. tostring(RS.Salas.Sala3:GetAttribute("N")))
local perto, base = 99, RS.Salas.Sala3:GetAttribute("Onibus")
local forade = {}
for i = 1, 12 do
	local a = gente[i].Character.HumanoidRootPart
	local rel = base:PointToObjectSpace(a.Position)
	if not a.Anchored or math.abs(rel.X) > 6 or rel.Y < 4.4 or rel.Y > 9.5 or rel.Z < 4 or rel.Z > 22 then table.insert(forade, string.format("P%d %.1f %.1f %.1f", i, rel.X, rel.Y, rel.Z)) end
	for j = i + 1, 12 do perto = math.min(perto, (a.Position - gente[j].Character.HumanoidRootPart.Position).Magnitude) end
end
check(#forade == 0 and perto > 1.7, string.format("todos sentados dentro do ônibus, o par mais junto a %.2f studs; fora %s", perto, primeiros(forade)))
PEDE(gente[1], "saiSala")
for i = 2, 12 do PEDE(gente[i], "saiSala") end
ANDAR(0.5)
presos = {}
for _, plr in ipairs(gente) do
	local p = plr.Character.HumanoidRootPart.Position
	local chao = workspace:Raycast(p, Vector3.new(0, -8, 0), so)
	local ok, quem = false, "sem chão"
	if chao then ok, quem = livre(CFrame.new(p.X, chao.Position.Y, p.Z)) end
	if not ok then table.insert(presos, plr.Name .. " " .. tostring(quem)) end
end
check(#presos == 0, "quem desce do ônibus fica em lugar livre; presas " .. primeiros(presos))

-- peças por perto, para o celular
local a, b, o = 0, 0, Vector3.new(0, 0, 0)
for _, q in ipairs(workspace:GetDescendants()) do
	if q:IsA("BasePart") and q.Transparency < 1 then
		local d = (q.Position - o).Magnitude
		if d < 220 then a += 1 end
		if d < 720 then b += 1 end
	end
end
R.pecas = { terminal = { a, b } }
check(b < 3500, "peças do terminal até 720 studs: " .. b)
FIM()

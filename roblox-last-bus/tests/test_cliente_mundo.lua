-- LASTBUS-TESTES: o que se mexe no cenário do lado do aparelho: porta lateral, câmara fria e doca do mercado abrem girando ou enrolando, com som;
-- a alavanca desce e o portão do abrigo fecha (e aparece fechado para quem chega depois); o rádio fala uma coisa por vez, na ordem do que é urgente.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 20
PALCO.subir({ semente = 9, tudo = true, semPerigos = true })
local A = JOGADOR(1, "Ana")
LIGAR_APARELHO(A, "teclado", 1366, 768, 58)
local diag = RODAR_CLIENTE()
local N, Portas, Eventos, Kit = CLI("Nucleo"), CLI("Portas"), CLI("Eventos"), require(game.ReplicatedStorage.Shared.KitDados)
CLICAR(GUI("Jogar"))
ANDAR(1)
for n = -4, 42 do Mapa.monta(n) end
local function peca(chave)
	for _, o in ipairs(workspace.Mapa:GetDescendants()) do if o:IsA("Model") and (o:GetAttribute("Chave") or o.Name) == chave then return o end end
end
local function malha(m) -- a maior (a folha, e não o puxador)
	local r
	for _, q in ipairs(m:GetDescendants()) do if q:IsA("MeshPart") and (not r or q.Size.Y > r.Size.Y) then r = q end end
	return r
end

-- portas do mercado
for _, q in ipairs({ { "mercado_porta_lateral", "porta_ferro" }, { "camara_porta", "geladeira" }, { "mercado_porta_doca", "porta_aco" } }) do
	local m = peca(q[1])
	check(m ~= nil and m:GetAttribute("Aberta") == false, q[1] .. " existe e começa fechada")
	local alvo = malha(m)
	IR(A, m:GetPivot().Position + Vector3.new(0, 0, 0)) ANDAR(1.2)
	local cf, tam = alvo.CFrame, alvo.Size
	m:SetAttribute("Aberta", true)
	ANDAR(0.2)
	check(TOCANDO(q[2]) > 0, q[1] .. ": faz barulho ao abrir")
	local meioCF, meioTam = alvo.CFrame, alvo.Size
	ANDAR(3)
	local giro = math.deg(math.acos(math.clamp(cf.LookVector:Dot(alvo.CFrame.LookVector), -1, 1)))
	if q[1] == "mercado_porta_doca" then
		check(alvo.Size.Y < tam.Y * 0.2 and alvo.Position.Y > cf.Position.Y, string.format("a porta de aço enrola para cima: %.1f -> %.1f", tam.Y, alvo.Size.Y))
		check(meioTam.Y < tam.Y and meioTam.Y > alvo.Size.Y, "e aos poucos")
	else
		check(giro > 80, string.format("%s gira %.0f graus", q[1], giro))
		check((meioCF.Position - cf.Position).Magnitude > 0.05 and (meioCF.Position - alvo.CFrame.Position).Magnitude > 0.05, q[1] .. " abre aos poucos")
	end
	local parada = alvo.CFrame
	ANDAR(0.5)
	check((alvo.CFrame.Position - parada.Position).Magnitude < 1e-3, q[1] .. " fica aberta, parada")
end

-- rádio: uma fala por vez; a urgente passa na frente; o que ficou esperando sai depois; nada se repete na mesma viagem
Eventos.zerar()
local Som, Textos = CLI("Som"), require(game.ReplicatedStorage.Shared.Textos)
local ar = {}
local original = Som.radio
Som.radio = function(chave) table.insert(ar, { chave, os.clock() }) return original(chave) end
ANDAR(12)
ar = {}
check(Eventos.radio("partiu", 3) == true, "a primeira fala sai na hora")
check(Eventos.radio("bifurcacao", 3) == false, "a segunda espera a vez")
ANDAR(0.5)
check(#ar == 1 and GUI("Legenda") ~= nil and GUI("Legenda"):FindFirstChildWhichIsA("TextLabel").Text:find(Textos.RADIO_NOME, 1, true) ~= nil, "a legenda mostra quem fala")
ANDAR(14)
check(#ar >= 2 and ar[2][1] == "bifurcacao" and ar[2][2] - ar[1][2] > 2, string.format("e sai quando a primeira termina: %s depois de %.1f s", ar[2] and ar[2][1] or "nada", ar[2] and ar[2][2] - ar[1][2] or 0))
check(Eventos.radio("partiu", 3) == false, "não repete a mesma fala na viagem")

-- portão do abrigo: a alavanca desce, as folhas fecham e a luz gira
local g = workspace.Mapa.Portao
local f1, f2 = g.Folha1, g.Folha2
local braco, luz
for _, p in ipairs(g.alavanca_portao:GetChildren()) do
	if p.Name:find("^Alavanca__") then braco = p elseif p.Name:find("^Giro__") then luz = p end
end
local a1, b0, l0 = f1:GetPivot(), braco.CFrame, luz.CFrame
IR(A, g.alavanca_portao:GetPivot().Position + Vector3.new(-8, 0, 0)) ANDAR(0.5)
Partida.fechaPortao()
ANDAR(Config.PARTIDA.PORTAO_SEGUNDOS * 0.5)
local m1 = f1:GetPivot()
check((m1.Position - a1.Position).Magnitude > 2, string.format("folha em movimento: %.1f studs", (m1.Position - a1.Position).Magnitude))
check((braco.CFrame.LookVector - b0.LookVector).Magnitude > 0.4 or (braco.CFrame.UpVector - b0.UpVector).Magnitude > 0.4, "a alavanca desceu")
check((luz.CFrame.LookVector - l0.LookVector).Magnitude > 0.01, "a luz do portão gira")
ANDAR(Config.PARTIDA.PORTAO_SEGUNDOS * 0.7)
check((f1:GetPivot().Position - f1:GetAttribute("Fechada").Position).Magnitude < 0.05 and (f2:GetPivot().Position - f2:GetAttribute("Fechada").Position).Magnitude < 0.05, "as duas folhas encostam")
-- quem chega depois já encontra o portão fechado
f1:PivotTo(a1)
Portas.zerar()
ANDAR(0.2)
check((f1:GetPivot().Position - f1:GetAttribute("Fechada").Position).Magnitude < 0.05, "para quem acabou de entrar, o portão já está fechado")
local l = {}
for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) end
check(#l == 0, "nenhum módulo do aparelho falhou " .. table.concat(l, " | "))
FIM()

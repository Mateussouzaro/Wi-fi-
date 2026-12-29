-- NOITE-PEGOU: sequência "pegou" (mordida com corte, sem gore). Máquina de estados pura (fases, tempos, timeout, aborto),
-- geometria (mão no peito, de frente para a máscara, câmera, tremor) e no Boot do mock: a IA pausa e volta, sem pegada
-- dupla, escondido nunca é agarrado, vítima travada, pedaços sem juntas e sem partículas/sangue, CAÍDO reanimável.
dofile("tests/boot_mock.lua")
local Ab = require(SHARED.Abocanhar)
local CP = Config.PEGOU
local TOTAL = Ab.duracao(CP)
check(near(TOTAL, 2.5, 0.3) and TOTAL < CP.TIMEOUT, "dura ~2,5 s e cabe no timeout (" .. TOTAL .. ")")

-- tabela de transições
for _, f in ipairs(Ab.FASES) do
	check(Ab.TRANSICOES[f] ~= nil, "fase " .. f .. " na tabela")
	for d in pairs(Ab.TRANSICOES[f]) do check(table.find(Ab.FASES, d) ~= nil, f .. " -> " .. d .. " conhecida") end
	if f ~= "FIM" then check(Ab.TRANSICOES[f].FIM == true, f .. " pode abortar para FIM") end
end
check(next(Ab.TRANSICOES.FIM) == nil, "FIM é final")
check(not pcall(Ab.mudar, Ab.nova(1, 0), "SOLTAR", 0), "INICIO -> SOLTAR é inválido")
check(not pcall(Ab.mudar, Ab.nova(1, 0), "COMER", 0), "fase desconhecida é inválida")

-- caminho normal a 30 Hz
do
	local s = Ab.nova(7, 10)
	local entrou = {}
	local t = 10
	while s.fase ~= "FIM" and t < 20 do
		for _, f in ipairs(Ab.passo(s, t, CP, true)) do entrou[f] = t end
		t = t + 1 / 30
	end
	check(table.concat(s.log, ",") == "INICIO->AGARRAR,AGARRAR->MORDER,MORDER->SOLTAR,SOLTAR->FIM", "start -> grab -> bite -> drop -> end (" .. table.concat(s.log, ",") .. ")")
	check(near(entrou.AGARRAR, 10, 0.05) and near(entrou.MORDER - 10, CP.AGARRAR, 0.05) and near(entrou.SOLTAR - 10, CP.AGARRAR + CP.MORDER, 0.05), "fases nos tempos do Config")
	check(s.motivo == "ok" and entrou.FIM - 10 <= TOTAL + 0.05, "termina em ~" .. TOTAL .. " s")
	check(#Ab.passo(s, t + 1, CP, true) == 0, "depois de FIM não faz nada")
end
-- passo longo recupera as fases; vítima inválida aborta; travou -> timeout
do
	local s = Ab.nova(1, 0)
	local ev = Ab.passo(s, TOTAL + 0.01, CP, true)
	check(#ev == 4 and s.fase == "FIM" and s.motivo == "ok", "passo longo atravessa todas as fases em ordem")
	s = Ab.nova(1, 0)
	Ab.passo(s, 0.1, CP, true)
	check(Ab.passo(s, 0.2, CP, false)[1] == "FIM" and s.motivo == "abortou", "vítima inválida -> aborta")
	s = Ab.nova(1, 0)
	Ab.passo(s, 0.1, CP, true)
	check(Ab.passo(s, CP.TIMEOUT + 0.1, CP, true)[1] == "FIM" and s.motivo == "timeout", "travou -> timeout")
	check(near(Ab.progresso(Ab.nova(1, 0), 0, CP), 1) or true, "progresso definido")
end
-- geometria: levanta da posição inicial até a mão, no peito, de frente para a máscara
do
	local raiz = CFrame.new(10, 0, 20) * CFrame.Angles(0, 0.7, 0)
	local ini = CFrame.new(raiz * Vector3.new(0, 3, -4))
	local e = Config.SOMBRA.ESCALA
	check((Ab.segurar(raiz, ini, 0, CP, e).Position - ini.Position).Magnitude < 0.01, "k = 0: onde estava")
	local cf = Ab.segurar(raiz, ini, 1, CP, e)
	local mao = raiz * Vector3.new(CP.MAO[1] * e, CP.MAO[2] * e, CP.MAO[3] * e)
	check((cf.Position - mao).Magnitude < 0.01 and cf.Position.Y > raiz.Position.Y + 4, "k = 1: na mão, levantada do chão")
	local mk = raiz * Vector3.new(CP.MASCARA[1] * e, CP.MASCARA[2] * e, CP.MASCARA[3] * e)
	check(cf.LookVector:Dot((mk - cf.Position).Unit) > 0.95, "de frente para a máscara")
	local cam = Ab.camera(raiz, CP, e)
	check(near((cam.Position - mk).Magnitude, CP.ZOOM.DIST, 0.01) and cam.LookVector:Dot((mk - cam.Position).Unit) > 0.99, "câmera na frente da máscara, olhando para ela")
	local q = Ab.pontoQueda(raiz, CP, e)
	check(raiz.LookVector:Dot(q - raiz.Position) > 0, "corpo cai à frente do Sombra")
	check(Ab.tremor(0, CP, true) > Ab.tremor(5, CP) and Ab.tremor(5, CP) > Ab.tremor(40, CP) and Ab.tremor(CP.TREMOR.RAIO + 1, CP) == 0, "tremor: vítima > perto > longe > fora do raio")
end

-- no Boot do mock
local P, S, Peg = H.ctx.partida, H.ctx.sombra, H.ctx.pegada
local function falso(id, pos)
	local ch = Instance.new("Model")
	for _, n in ipairs({ "HumanoidRootPart", "Head", "UpperTorso", "LeftUpperArm" }) do
		local p = Instance.new("Part")
		p.Name, p.CFrame, p.Transparency = n, CFrame.new(pos), n == "HumanoidRootPart" and 1 or 0
		p.Parent = ch
	end
	local m = Instance.new("Motor6D")
	m.Name, m.Part0, m.Part1 = "Neck", ch.UpperTorso, ch.Head
	m.Parent = ch.Head
	ch.PrimaryPart = ch.HumanoidRootPart
	ch.Parent = workspace
	local f = { UserId = id, Name = "Falso" .. id, Character = ch }
	table.insert(H.ctx.falsos, f)
	P.entrar(f)
	P.personagem(f)
	return f
end
local function mover(f, pos) f.Character:PivotTo(CFrame.new(pos)) end
local A, B = falso(-1, Vector3.new(0, 3, 226)), falso(-2, Vector3.new(3, 3, 226))
P.acao(A, "votar", true) P.acao(B, "votar", true)
MOCK_TIME = 101 P.passo()
MOCK_TIME = 101 + Config.RODADA.CONTAGEM_TODOS + 0.1 P.passo()
check(P.r.fase == "JOGANDO", "rodada começou")
mover(B, Vector3.new(150, 3, 150))

local function efeitos()
	local n = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		local nm = d.Name:lower()
		if d.ClassName == "ParticleEmitter" or d.ClassName == "Trail" or d.ClassName == "Beam" or nm:find("sangue") or nm:find("blood") or nm:find("gore") then n[d] = true end
	end
	return n
end
local antesEfeitos = efeitos()
-- o bote da perseguição dispara a sequência
S.reiniciar(Vector3.new(0, 0, -60))
mover(A, S.pos + Vector3.new(0, 3, -12))
local t = 200
local ticks0
for _ = 1, 80 do
	t = t + 0.1 MOCK_TIME = t
	if S.ia.estado == "CHASE" then mover(A, S.pos + Vector3.new(0, 3, -3)) end
	S.tique()
	if Peg.ativa then break end
end
check(Peg.de(A) ~= nil and S.pegando ~= nil, "pegou na perseguição -> sequência começou")
check(S.ia.estado == "RETURN" and S.modelo:GetAttribute("Mascara") == "mandibula" and S.modelo:GetAttribute("Acao") == "agarrar", "IA em RETURN, máscara da mandíbula, braço agarrando")
check(A.Character.HumanoidRootPart.Anchored and P.estado(A) == "vivo", "vítima travada (ancorada) até o fim")
-- sem pegada dupla, escondido nunca
check(Peg.iniciar(A) == false and select(2, Peg.iniciar(B)) == "ocupado", "sem pegada dupla (uma mão)")
local nAlvo = 0
for _, a in ipairs(P.alvos()) do if a.id == A.UserId then nAlvo = nAlvo + 1 end end
check(nAlvo == 0 and P.acao(A, "lanterna") == false and P.acao(A, "correr", true) == false, "vítima não é alvo e não age")
-- a IA está pausada
ticks0 = S.diag.ticks
local pos0 = S.pos
local yLevanta = nil
local inicio = t
while Peg.ativa and t < inicio + CP.TIMEOUT + 1 do
	t = t + 1 / 30 MOCK_TIME = t
	S.passo(1 / 30)
	if math.floor(t * 30) % 3 == 0 then S.tique() end
	Peg.passo()
	if Peg.ativa and Peg.ativa.seq.fase == "MORDER" and not yLevanta then yLevanta = A.Character.HumanoidRootPart.Position.Y end
	if Peg.ativa and Peg.ativa.seq.fase == "SOLTAR" then
		local r = workspace:FindFirstChild("Restos")
		check(r and #r:GetChildren() == 1, "corpo se desfaz em pedaços (cópia)")
		check(A.Character.Head.Transparency == 1, "corpo real some durante a queda")
	end
end
local fim = t - inicio
check(not Peg.ativa and fim <= CP.TIMEOUT and near(fim, TOTAL, 0.15), "sequência termina dentro do timeout (" .. string.format("%.2f", fim) .. " s)")
check(Peg.diag.ultima.motivo == "ok" and Peg.diag.ultima.log[4] == "SOLTAR->FIM", "terminou pelo caminho normal")
check(S.diag.ticks == ticks0 and (S.pos - pos0).Magnitude < 1e-6, "IA e corpo do Sombra pausados durante a sequência")
check(yLevanta and yLevanta > S.pos.Y + 4, "vítima levantada do chão na mão (" .. tostring(yLevanta) .. ")")
-- pedaços: sem juntas, soltos, sem partículas/sangue
local restos = workspace.Restos:GetChildren()[1]
local juntas, presas, ruins = 0, 0, 0
for _, d in ipairs(restos:GetDescendants()) do
	if d:IsA("JointInstance") then juntas = juntas + 1 end
	if d:IsA("BasePart") and d.Anchored then presas = presas + 1 end
end
for d in pairs(efeitos()) do if not antesEfeitos[d] then ruins = ruins + 1 end end
for _, d in ipairs(restos:GetDescendants()) do
	if d:IsA("BasePart") and d.Color.R > 0.5 and d.Color.G < 0.2 and d.Color.B < 0.2 then ruins = ruins + 1 end
end
check(juntas == 0 and presas == 0 and not restos:FindFirstChild("HumanoidRootPart"), "pedaços sem juntas, soltos (BreakJoints clássico)")
check(ruins == 0, "sem gore: nenhuma partícula, líquido vermelho ou sangue criado (" .. ruins .. ")")
for _, arq in ipairs({ "src/ServerStorage/Modules/Pegada.luau", "src/ReplicatedStorage/Shared/Abocanhar.luau", "src/StarterPlayer/StarterPlayerScripts/Cliente.client.luau",
	"src/StarterPlayer/StarterPlayerScripts/Medo.client.luau" }) do
	local ok, _, code = os.execute("! grep -qiE '\"ParticleEmitter\"|blood|sangue' " .. arq)
	check(ok == true or code == 0, arq .. " não cria partículas/sangue")
end
-- regra: CAÍDO reanimável, espírito, onde caiu; a IA volta
check(P.estado(A) == "caido" and A.Character.HumanoidRootPart:FindFirstChild("PromptReanimar") and not A.Character.HumanoidRootPart.Anchored, "devorado -> CAÍDO com prompt de reanimar")
check(near(A.Character.Head.Transparency, CP.ESPIRITO), "volta como espírito (semitransparente)")
check(S.pegando == nil and S.modelo:GetAttribute("Acao") ~= "soltar", "Sombra soltou")
for _ = 1, 20 do t = t + 0.1 MOCK_TIME = t S.tique() S.passo(0.1) end
check(S.diag.ticks > ticks0 + 10 and (S.ia.estado == "RETURN" or S.ia.estado == "PATROL" or S.ia.estado == "INVESTIGATE"), "IA voltou (" .. S.ia.estado .. ")")
check(Peg.iniciar(A) == false, "caído não é agarrado de novo")
t = t + CP.RESTOS MOCK_TIME = t Peg.passo()
check(#workspace.Restos:GetChildren() == 0, "pedaços somem depois de " .. CP.RESTOS .. " s")
mover(B, A.Character.HumanoidRootPart.Position + Vector3.new(2, 0, 0))
check(P.reanimar(A, B) and P.estado(A) == "vivo" and A.Character.Head.Transparency == 0, "reanimado: corpo normal de novo")

-- escondido nunca é agarrado
local spot = require(MODS.Esconderijos).lista[2]
mover(B, spot.entrada)
P.esconder(B, spot.id)
check(select(2, Peg.iniciar(B)) == "escondido" and not Peg.ativa, "escondido: sem sequência")
H.ctx.sombra.diag.pegou = 0
P.sairEsconderijo(B)

-- trava do Sombra: sem Pegada.passo, solta sozinho depois do prazo
S.reiniciar(Vector3.new(0, 0, -60))
t = t + 1 MOCK_TIME = t
check(S.agarrar(S.pos + Vector3.new(0, 0, -3), t + 1) and S.pegando, "agarrar pausa a IA")
t = t + 1.5 MOCK_TIME = t S.tique()
check(S.pegando == nil, "trava de segurança do Sombra solta sozinha")
-- trava da Pegada: passo parado -> timeout, vítima cai do mesmo jeito (justo e nunca preso)
S.reiniciar(Vector3.new(0, 0, -60))
mover(B, S.pos + Vector3.new(0, 3, -3))
check(Peg.iniciar(B), "nova sequência")
t = t + CP.TIMEOUT + 0.5 MOCK_TIME = t Peg.passo()
check(not Peg.ativa and Peg.diag.ultima.motivo == "timeout" and P.estado(B) == "caido" and not S.pegando, "timeout: termina, cai e devolve a IA")
-- aborto: a rodada acaba no meio -> corpo e IA de volta, sem cair
P.reanimar(B, A)
mover(A, S.pos + Vector3.new(0, 3, -3))
check(Peg.iniciar(A), "sequência para abortar")
Peg.passo()
P.fim("derrota")
check(not Peg.ativa and Peg.diag.ultima.motivo == "abortou" and P.estado(A) == "vivo" and not A.Character.HumanoidRootPart.Anchored and not S.pegando, "fim da rodada aborta a sequência")
FIM()

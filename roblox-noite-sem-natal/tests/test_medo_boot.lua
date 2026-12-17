-- NOITE-MEDO no Boot do mock: o diretor tiquetaqueia e publica a tensão, espreita (para quando olhado, volta a andar),
-- sino falso do lado errado, todas as assombrações executam, sustos nunca em escondidos nem com "Reduzir sustos",
-- objetos novos na vila, halo da lanterna, nenhum asset de sangue/gore.
dofile("tests/boot_mock.lua")
local P, S, M = H.ctx.partida, H.ctx.sombra, H.ctx.Medo
local ES, CD = Config.ESPREITA, Config.DIRETOR
local function falso(id, pos)
	local ch = Instance.new("Model")
	for _, n in ipairs({ "HumanoidRootPart", "Head" }) do
		local p = Instance.new("Part")
		p.Name, p.CFrame = n, CFrame.new(pos)
		p.Parent = ch
	end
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
check(A.Character.Head:FindFirstChild("Lanterna") and A.Character.Head:FindFirstChild("LanternaHalo"), "lanterna com cone + halo")
P.acao(A, "votar", true) P.acao(B, "votar", true)
MOCK_TIME = 101 P.passo()
MOCK_TIME = 101 + Config.RODADA.CONTAGEM_TODOS + 0.1 P.passo()
check(A.CameraMode == "LockFirstPerson" and A.CameraMaxZoomDistance <= 0.5, "partida: jogador em primeira pessoa travada")
check(P.r.fase == "JOGANDO" and M.ativo and M.st and M.st.fase == "CALMA", "rodada começou e o diretor está ativo")
local V = H.ctx.Vila
check(#V.caixinhas >= 3 and #V.radios >= 2 and #V.bonecos == #Mapa.BONECOS, "caixinhas, rádios e bonecos de neve na vila")
local t = MOCK_TIME
local function rodar(n)
	for _ = 1, n do
		t = t + 0.1
		MOCK_TIME = t
		S.tique()
		S.passo(0.1)
		M.passo()
	end
end
mover(A, Vector3.new(0, 3, 70))
mover(B, Vector3.new(150, 3, 150))
S.reiniciar(Vector3.new(0, 0, -60))
rodar(5)
check(M.diag.ticks >= 5 and workspace:GetAttribute("TensaoFase") == "CALMA" and type(workspace:GetAttribute("Tensao")) == "number", "diretor tiquetaqueia e publica Tensao/TensaoFase")
-- espreita
A.olhar = Vector3.new(0, 0, 1) -- de costas para o Sombra (ele vem do norte)
M.espreitar(-1, 30)
rodar(3)
check(S.ia.estado == "STALK" and M.diag.espreitas == 1, "espreita: STALK (" .. S.ia.estado .. ")")
rodar(10)
local moveu = S.cmd.vel
check(moveu == Config.SOMBRA.VEL.STALK, "não olhado: anda até o ponto escuro (" .. tostring(moveu) .. ")")
local h = S.cabeca()
A.olhar = (h - (A.Character.HumanoidRootPart.Position + Vector3.new(0, 1.5, 0))).Unit
rodar(3)
check(S.cmd.vel == 0 and S.modelo:GetAttribute("Acao") == "espiar" and M.diag.olhado >= 1, "olhado: para e espia (" .. tostring(S.cmd.vel) .. ")")
A.olhar = Vector3.new(0, 0, 1)
rodar(3)
check(S.cmd.vel > 0, "parou de olhar: volta a se mover")
M.espreitaAlvo = nil
rodar(3)
check(S.ia.estado ~= "STALK", "fim da espreita")
-- sino falso do lado errado
local jA
for _, j in ipairs(M.medir()) do if j.id == -1 then jA = j end end
check(jA and jA.sozinho, "medir: A está sozinho")
M.disparar("sino_falso", jA)
local dcy = M.ultimoDecoy
check(dcy and (dcy.pos - dcy.jogador).Unit:Dot((dcy.sombra - dcy.jogador).Unit) < 0, "sino falso vem do lado oposto ao Sombra")
-- todas as assombrações executam sem erro
local falhou = {}
for nome in pairs(CD.PESOS_EVENTO) do
	local ok, err = pcall(M.disparar, nome, jA)
	if not ok then table.insert(falhou, nome .. ": " .. tostring(err)) end
	if S.aparicao then S.sumir() M.aparicao = nil end
end
check(#falhou == 0, "assombrações executam " .. table.concat(falhou, "; "))
check(M.diag.eventos >= 8, "eventos contados (" .. M.diag.eventos .. ")")
-- porta lenta
local e0 = nil
for _, e in ipairs(H.ctx.Portas.lista) do if e.alvo == 0 then e0 = e break end end
H.ctx.Portas.abrirDevagar(e0, "medo", 0.3)
check(e0.vel == 0.3 and e0.alvo > 0, "porta abre devagar")
-- sustos: nunca em escondido, nunca com Reduzir sustos; ele aparece atrás e o susto sai quando o alvo se vira
local spot = H.ctx.Esconderijos.lista[1]
mover(B, spot.entrada + Vector3.new(0, 3, 0))
check(P.esconder(B, spot.id) == true, "B se escondeu")
check(S.ia.lembrar == spot.id, "o Sombra lembra o último esconderijo")
local jB
for _, j in ipairs(M.medir()) do if j.id == -2 then jB = j end end
check(M.susto("atras", jB) == false and not S.aparicao, "sem susto em quem está escondido")
P.acao(A, "medo_cfg", { intensidade = "normal", reduzir = true })
for _, j in ipairs(M.medir()) do if j.id == -1 then jA = j end end
check(jA.reduzir and M.susto("atras", jA) == false, "\"Reduzir sustos\" respeitado")
P.acao(A, "medo_cfg", { intensidade = "alta", reduzir = false })
for _, j in ipairs(M.medir()) do if j.id == -1 then jA = j end end
check(jA.alta and not jA.reduzir, "Intensidade Alta registrada")
A.olhar = Vector3.new(0, 0, -1)
for _, j in ipairs(M.medir()) do if j.id == -1 then jA = j end end
check(M.susto("atras", jA) == true and S.aparicao and S.modelo:GetAttribute("Acao") == "susto" and S.modelo:GetAttribute("Silencioso"), "susto: ele aparece atrás, em silêncio")
local s0 = M.diag.sustos
rodar(2)
check(M.diag.sustos == s0, "ainda não se virou: sem susto")
A.olhar = (S.cabeca() - (A.Character.HumanoidRootPart.Position + Vector3.new(0, 1.5, 0))).Unit
rodar(2)
check(M.diag.sustos == s0 + 1, "virou: susto")
rodar(math.ceil(ES.SUSTO_MOSTRA * 10) + 3)
check(not S.aparicao and S.modelo:GetAttribute("Silencioso") == false, "ele some depois do susto (sem dano)")
check(P.estado(A) == "vivo", "susto não fere")
check(P.cair(A) and A.CameraMode == "Classic", "caído: câmera livre")
H.ctx.partida.r.jogadores[-1].estado = "vivo" P.camera(A)
check(A.CameraMode == "LockFirstPerson", "de pé de novo: primeira pessoa")
-- pico com perseguição e arrancada avisada
P.sairEsconderijo(B)
M.forcar = { alvo = -1, arranque = true, ate = t + 1.5 }
rodar(2)
check(S.ia.estado == "CHASE" and S.modelo:GetAttribute("Acao") == "rasgar" and S.modelo:GetAttribute("Sino") > 1.5, "ataque do pico: aviso (máscara rasgando, sino acelerado)")
-- simulação longa: nunca mais sustos que o limite
M.iniciar()
local sustos0 = M.diag.sustos
for _ = 1, 3000 do
	t = t + 0.1
	MOCK_TIME = t
	M.passo()
	if S.aparicao and M.aparicao and M.aparicao.tipo == "susto" then
		A.olhar = (S.cabeca() - (A.Character.HumanoidRootPart.Position + Vector3.new(0, 1.5, 0))).Unit
	end
	S.tique()
end
check(M.diag.sustos - sustos0 <= CD.SUSTOS.alta, "sustos por partida no limite (" .. (M.diag.sustos - sustos0) .. ")")
local fs = {}
for _, f in ipairs(M.diag.fases) do fs[f] = true end
check(fs.TENSAO and fs.PICO, "diretor percorre as fases no Boot")
-- sem gore: nenhum asset com nome de sangue, nenhum efeito vermelho de partículas
local Ids = require(SHARED.Ids)
local ruins = {}
for _, g in ipairs({ "sons", "imagens" }) do
	for k in pairs(Ids[g]) do
		local n = k:lower()
		if n:find("sangue") or n:find("blood") or n:find("gore") or n:find("tripa") then table.insert(ruins, k) end
	end
end
for _, d in ipairs(workspace:GetDescendants()) do
	local n = d.Name:lower()
	if n:find("sangue") or n:find("blood") or n:find("gore") then table.insert(ruins, d.Name) end
end
for _, d in ipairs(S.modelo:GetDescendants()) do if d.ClassName == "ParticleEmitter" then table.insert(ruins, "Sombra/" .. d.Name) end end
check(#ruins == 0, "nenhum asset/efeito de sangue ou gore " .. table.concat(ruins, ","))
local faltam = {}
for _, k in ipairs({ "sussurro", "caixinha_desafinada", "correntes", "treno", "brinquedo", "passos_telhado", "rangido_lento", "radio_estatica",
	"radio_voz", "presenca", "susto_a", "susto_b", "susto_c" }) do if (Ids.sons[k] or 0) == 0 then table.insert(faltam, k) end end
for _, k in ipairs({ "geada", "grao", "vinheta_escura", "lua_vermelha" }) do if (Ids.imagens[k] or 0) == 0 then table.insert(faltam, k) end end
check(#faltam == 0, "sons e imagens do medo têm id " .. table.concat(faltam, ","))
FIM()

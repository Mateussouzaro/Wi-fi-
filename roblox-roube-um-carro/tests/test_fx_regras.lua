-- ROUBE-BONITO-FX: regras dos efeitos (Config.FX, contas puras de UI/Efeitos), efeitos só no cliente e a duração do voo.
-- Voo: o smoke real da v10 mediu 305 studs em 4,7 s, mas o relógio dele começa no `soltar` com t no futuro (o harness
-- solta em t = agora + 0,6 × ciclo do tutorial) e inclui o voo da CHAVE; o voo do JOGADOR é 1,2 + 0,002·d ≤ 2 s.
-- Aqui: a conta do smoke fecha (1,08 + 1,80 + 1,81 ≈ 4,7 s), o VooChave pousa em exatamente Voo.duracao(d) s pelo
-- Heartbeat e as restrições são rígidas (RigidityEnabled: MaxVelocity/Responsiveness não limitam a velocidade).
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Voo = require(SHARED.Voo)
local F = Config.FX
local UIf = Instance.new("Folder")
UIf.Name = "UI"
UIf.Parent = game:GetService("StarterPlayer")
MODULE(UIf, "Efeitos", "tests/_lua/StarterPlayer/StarterPlayerScripts/UI/Efeitos.lua")
local FX = require(UIf.Efeitos)

-- ------------------------------------------------------------------ Config.FX
local numeros = { "MAX_ATIVOS", "DISTANCIA", "CHAVE_GIRO", "CHAVE_BRILHO", "PERFEITO_FOV", "PERFEITO_FOV_T", "PERFEITO_RAIOS", "PERFEITO_T",
	"PERFEITO_PULSO", "ANEL_RAIO", "ANEL_T", "VOO_FOV_SOBE", "VOO_FOV_DESCE", "NUVEM_INTERVALO", "NUVEM_TAM", "NUVEM_T", "CHOQUE_RAIO",
	"CHOQUE_T", "TREMOR", "TREMOR_T", "LONA_ONDA", "FEIXES_MIN_R", "FEIXES", "FEIXE_ALT", "FEIXE_GIRO", "BRILHOS_BASE", "BRILHOS_POR_R",
	"NOME_T", "CAMERA_SEGURA", "BALANCO_AMP", "BALANCO_FREQ", "BALANCO_INCLINA", "SUOR_TAXA", "POEIRA_PASSO", "POEIRA_VEL", "LASER_BRILHO",
	"TRACO_T", "FAISCAS", "FLASH_ACERTO", "VINHETA_MAX", "COBERTURA_RAIO", "QUEDA_ALT", "QUEDA_T", "MOEDAS", "CONFETE", "POPUP_T",
	"VORTICE_T", "VORTICE_PECAS", "VENDA_MOEDAS", "RASTRO_BRILHO_T", "COMEMORA_T" }
for _, k in ipairs(numeros) do check(type(F[k]) == "number" and F[k] >= 0, "Config.FX." .. k) end
check(type(F.LASER_DE.R) == "number" and type(F.LASER_ATE.R) == "number", "Config.FX: cores do laser")
check(F.QUALIDADE.baixo < F.QUALIDADE.medio and F.QUALIDADE.medio < F.QUALIDADE.alto and F.QUALIDADE.alto <= 1, "qualidade: baixo < medio < alto")
check(F.MAX_ATIVOS <= 80, "teto de efeitos vivos pensado para celular")
check(F.VOO_FOV_SOBE < F.VOO_FOV_DESCE and F.VOO_FOV_DESCE < 1, "rampa do FOV: sobe antes de descer")
check(F.SUAVIZAR == true, "voo liso para todos ligado")

-- ------------------------------------------------------------------ contas puras
local function cnear(a, b) return near(a.R, b.R, 1e-4) and near(a.G, b.G, 1e-4) and near(a.B, b.B, 1e-4) end
check(cnear(FX.corLaser(0), F.LASER_DE) and cnear(FX.corLaser(1), F.LASER_ATE) and cnear(FX.corLaser(2), F.LASER_ATE), "laser: amarelo -> vermelho")
local meio = FX.corLaser(0.5)
check(meio.G < F.LASER_DE.G and meio.G > F.LASER_ATE.G, "laser: meio do caminho")
check(FX.fovVoo(70, 84, nil) == 70 and FX.fovVoo(70, 84, 0) == 70 and FX.fovVoo(70, 84, 1) == 70, "FOV do voo: base fora do ar")
check(near(FX.fovVoo(70, 84, 0.5), 84), "FOV do voo: alvo no meio")
local s1, s2 = FX.fovVoo(70, 84, F.VOO_FOV_SOBE * 0.5), FX.fovVoo(70, 84, (F.VOO_FOV_DESCE + 1) / 2)
check(s1 > 70 and s1 < 84 and s2 > 70 and s2 < 84, "FOV do voo: rampas")
check(FX.queda(0) == 1 and FX.queda(1) == 0 and FX.queda(0.55) < 0.01, "queda: cai do alto até a vaga")
local ant, desce = 2, true
for i = 0, 55 do local h = FX.queda(i / 100) if h > ant + 1e-9 then desce = false end ant = h end
check(desce, "queda: só desce até o impacto")
local alto, fora = 0, false
for i = 56, 100 do local h = FX.queda(i / 100) alto = math.max(alto, h) if h < 0 or h > 1 then fora = true end end
check(alto > 0.1 and alto <= 0.2 and not fora, "queda: quica (até 20%)")
local maxP, maxC = 0, 0
for i = 0, 200 do
	local t = i / 37
	maxP = math.max(maxP, (FX.balanco(t, 0)))
	maxC = math.max(maxC, (FX.balanco(t, 30)))
end
check(maxP <= F.BALANCO_AMP * 0.25 + 1e-6 and maxC <= F.BALANCO_AMP + 1e-6 and maxC > maxP, "balanço: parado pouco, correndo mais")
check(FX.tremor(F.TREMOR_T, 1, F.TREMOR_T).Magnitude == 0 and FX.tremor(-1, 1, 1).Magnitude == 0, "tremor acaba")
check(FX.tremor(0.01, 1, 0.35).Magnitude <= math.sqrt(2) + 1e-6, "tremor limitado")
check(cnear(FX.corResultado(3, true), Color3.fromRGB(255, 205, 50)), "PERFEITO = rastro dourado")
local r5 = Config.RARIDADES[5]
check(cnear(FX.corResultado(5, false), r5.cor2 or r5.cor), "rastro na cor da raridade da faixa")
check(FX.mult("baixo") == F.QUALIDADE.baixo and FX.mult("lixo") > 0, "multiplicador por nível gráfico")
check(FX.n(10) >= 1 and FX.n(0) == 1, "quantidade mínima de partículas")

-- ------------------------------------------------------------------ só no cliente
local RunService = game:GetService("RunService")
RunService.IsClient = function() return false end
check(FX.ativo() == false, "no servidor Efeitos.ativo() = false")
local p = Instance.new("Part")
p.Parent = workspace
check(FX.registrar(p, 1) == nil and p.Parent == nil, "no servidor: registrar destrói e não guarda")
check(FX.anel(Vector3.new(), Color3.new(1, 1, 1)) == nil and FX.vivos() == 0, "no servidor: nenhum efeito vivo")
check(workspace:FindFirstChild("EfeitosFX") == nil, "no servidor: nenhuma pasta de efeitos")
RunService.IsClient = function() return true end
check(FX.ativo() == true, "no cliente: ativo")
-- teto e limpeza (sem UI: o relógio é os.clock; a limpeza pela vida é coberta em test_fx_ui)
for _ = 1, F.MAX_ATIVOS * 2 do FX.bola(Vector3.new(), Color3.new(1, 1, 1), 4, 30) end
check(FX.vivos() == F.MAX_ATIVOS, "teto: no máximo MAX_ATIVOS efeitos vivos")
local n0 = #workspace.EfeitosFX:GetChildren()
check(n0 == F.MAX_ATIVOS, "o excedente é destruído na hora (" .. n0 .. ")")
for _, c in ipairs(workspace.EfeitosFX:GetChildren()) do c:Destroy() end
check(FX.vivos() == 0, "peça destruída sai da lista")
RunService.IsClient = nil

-- servidor não usa os efeitos do cliente: require de todos os módulos do servidor sem tocar em UI/Efeitos, UI/Juice
-- nem Config.FX
local lidos, req0 = {}, require
local fxReal = Config.FX
Config.FX = setmetatable({}, { __index = function(_, k) lidos[#lidos + 1] = k return fxReal[k] end })
local pedidos = {}
require = function(m) pedidos[#pedidos + 1] = m and m.Name return req0(m) end
for _, m in ipairs(MODS:GetChildren()) do pcall(require, m) end
require = req0
Config.FX = fxReal
local proibido = false
for _, n in ipairs(pedidos) do if n == "Efeitos" or n == "Juice" then proibido = true end end
check(#pedidos > 0 and not proibido, "módulos do servidor não pedem UI/Efeitos nem UI/Juice")
check(#lidos == 0, "módulos do servidor não leem Config.FX")
check(loadfile("tests/_lua/StarterPlayer/StarterPlayerScripts/UI/Efeitos.lua") ~= nil and loadfile("tests/_lua/StarterPlayer/StarterPlayerScripts/UI/Juice.lua") ~= nil
	and loadfile("tests/_lua/ServerStorage/Modules/Efeitos.lua") == nil and loadfile("tests/_lua/ReplicatedStorage/Shared/Efeitos.lua") == nil,
	"Efeitos e Juice ficam só em StarterPlayerScripts (cliente)")

-- ------------------------------------------------------------------ duração do voo (bug real ou harness?)
local V, L, A = Config.VOO, Config.LOOP, Config.ARREMESSO
local okDur = true
for d = 0, 2000, 25 do local t = Voo.duracao(d) if t < V.DUR_MIN - 1e-9 or t > V.DUR_MAX + 1e-9 then okDur = false end end
check(okDur, "voo do jogador sempre entre DUR_MIN e DUR_MAX")
check(near(Voo.duracao(305), 1.2 + 0.002 * 305, 1e-9) and Voo.duracao(305) <= 2, "305 studs = 1,81 s de voo do jogador")
-- smoke v10 (production/qa/smoke-roblox-10.json): de (0, 4,12, -5,8), ponto (-7,5, 0, 306), pouso (-7,33, 3,4, 299)
local hrp0, ponto, pouso = Vector3.new(0, 4.12, -5.8), Vector3.new(-7.5, 0, 306), Vector3.new(-7.33, 3.4, 299)
local atraso = math.min(A.CICLO_TUTORIAL * 0.6, L.MEDIDOR_MAX * 0.5) -- o harness solta em t = agora + isto
local chave = Voo.duracaoChave((ponto - (hrp0 + Vector3.new(0, 2, 0))).Magnitude)
local jog = Voo.duracao((pouso - hrp0).Magnitude)
check(near(atraso + chave + jog, 4.716, 0.1), string.format("smoke 4,7 s = %.2f atraso + %.2f chave + %.2f voo (harness, não é bug)", atraso, chave, jog))
check(jog <= V.DUR_MAX, "o voo do jogador no smoke cabe nos 2 s do design")

-- VooChave pelo Heartbeat a 60 Hz: pousa em Voo.duracao(d) s depois de decolar, restrições rígidas
local VC = require(MODS.VooChave)
MOCK_TIME = 100
local ctx = { agora = function() return MOCK_TIME end, raycast = function(o, d) if d.Y < 0 then return { Position = Vector3.new(o.X, 0, o.Z) } end end }
VC.iniciar(ctx)
local plr = NOVO_JOGADOR(77, "Voa")
local ch = Instance.new("Model")
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.Size = Vector3.new(2, 2, 1)
hrp.CFrame = CFrame.new(hrp0)
hrp.Parent = ch
ch.PrimaryPart = hrp
local hum = Instance.new("Humanoid")
hum.WalkSpeed, hum.HipHeight, hum.Health = 16, 2, 100
hum.Parent = ch
ch.Parent = workspace
plr.Character = ch
local okC = VC.comecar(plr, { id = 40, mundo = ponto }, MOCK_TIME, MOCK_TIME + chave)
check(okC and VC.estado(plr) == "espera", "espera a chave")
local quadros, decolou, pousou = 0, nil, nil
while quadros < 600 and not pousou do
	MOCK_TIME = MOCK_TIME + 1 / 60
	quadros = quadros + 1
	VC.passo(MOCK_TIME)
	if not decolou and VC.estado(plr) == "voando" then
		decolou = MOCK_TIME
		local ap = hrp:FindFirstChild("VooPosicao")
		check(ap and ap.RigidityEnabled == true and ap.MaxVelocity == nil, "AlignPosition rígido, sem MaxVelocity (não limita a velocidade)")
	end
	if decolou and VC.estado(plr) == "livre" then pousou = MOCK_TIME end
end
local v = decolou and pousou and (pousou - decolou)
local esperado = Voo.duracao((plr:GetAttribute("VooAte") - plr:GetAttribute("VooDe")).Magnitude)
check(v and v <= esperado + 1 / 60 + 1e-9 and v >= esperado - 1e-9, string.format("VooChave pousa em %.3f s (design %.3f s)", v or -1, esperado))
check(v and v <= V.DUR_MAX + 1 / 60, "voo de ~305 studs em até 2 s")
check(near((hrp.Position - plr:GetAttribute("VooAte")).Magnitude, 0, 1e-6), "pousa exato no destino")

FIM()

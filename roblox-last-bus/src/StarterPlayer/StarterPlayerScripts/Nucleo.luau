-- Nucleo: o que todos os módulos do aparelho compartilham (Story: LASTBUS-CLIENTE). Lê os atributos publicados pelo servidor, calcula onde
-- O Devorador está agora, guarda as opções do jogador e diz que aparelho é este. Regra nenhuma se decide aqui: o servidor manda.
local N = {}
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Rota = require(Shared:WaitForChild("Rota"))
local Regra = require(Shared:WaitForChild("TempestadeRegra"))
local T = Config.TORNADO

local eu = Players.LocalPlayer
N.eu = eu
N.estado = RS:WaitForChild("Estado")
N.remotos = RS:WaitForChild("Remotos")
N.aparelho = "toque" -- "toque" | "teclado" | "controle"
N.painel = nil -- nome do painel aberto
N.escondido = false -- abertura e fim: some com a interface da viagem
N.config = { volume = 0.9, musica = 0.7, legendas = true, tremor = true, clarao = true, qualidade = "auto", sensibilidade = 1, automatica = true }

-- conversa entre módulos ------------------------------------------------------------------------------------------------
local ouvintes = {}
function N.ouvir(nome, fn)
	ouvintes[nome] = ouvintes[nome] or {}
	table.insert(ouvintes[nome], fn)
end
function N.avisar(nome, ...)
	for _, fn in ipairs(ouvintes[nome] or {}) do
		local ok, e = pcall(fn, ...)
		if not ok then warn("[Nucleo] " .. nome .. ": " .. tostring(e)) end
	end
end

--- Pede algo ao servidor (ver Modules/Partida.acao).
function N.pedir(nome, a, b) N.remotos.Acao:FireServer(nome, a, b) end

-- leitura ---------------------------------------------------------------------------------------------------------------
local function att(o, nome, padrao)
	local v = o and o:GetAttribute(nome)
	if v == nil then return padrao end
	return v
end
function N.est(nome, padrao) return att(N.estado, nome, padrao) end
function N.meu(nome, padrao) return att(eu, nome, padrao) end
function N.de(plr, nome, padrao) return att(plr, nome, padrao) end
function N.agora() return workspace:GetServerTimeNow() end
function N.fase() return N.est("Fase", "rodoviaria") end

local bus
--- O ônibus atual (depois de um recomeço é outro modelo) -> { modelo, chassi, carroceria } | nil enquanto não chegou.
function N.onibus()
	if bus and bus.modelo.Parent and bus.chassi.Parent and bus.carroceria.Parent then return bus end
	bus = nil
	local m = workspace:FindFirstChild("Onibus")
	local c, k = m and m:FindFirstChild("Chassi"), m and m:FindFirstChild("Carroceria")
	if not (c and k) then return nil end
	bus = { modelo = m, chassi = c, carroceria = k }
	N.avisar("onibus", bus)
	return bus
end
function N.bus(nome, padrao)
	local b = N.onibus()
	return att(b and b.modelo, nome, padrao)
end

--- Personagem, raiz e humanoide de alguém (nil enquanto não existe).
function N.corpo(plr)
	local ch = (plr or eu).Character
	if not ch then return nil end
	return ch, ch:FindFirstChild("HumanoidRootPart"), ch:FindFirstChildOfClass("Humanoid")
end
function N.dentro() return eu:GetAttribute("BP") ~= nil end
function N.dirigindo() return N.bus("Motorista", 0) == eu.UserId end
function N.livre() return not (N.meu("Caido") or N.meu("Resgate") or N.meu("Perdido")) end

--- Onde eu estou para efeito de som, vento e distância: o corpo; sem corpo, a câmera.
function N.lugar()
	local _, h = N.corpo()
	return h and h.Position or workspace.CurrentCamera.CFrame.Position
end

-- O Devorador -------------------------------------------------------------------------------------------------------------
-- N.T = { ativa, s, v, x, z, dist (até mim), vento 0..1, eta (até o ônibus, s) }
N.T = { ativa = false, s = T.INICIO, v = 0, x = -1500, z = 0, dist = 9999, vento = 0, eta = math.huge }
local lento = 0
local function tornado(dt)
	local t = N.T
	t.ativa = N.est("Ativa", false)
	local s, v = N.est("TS", T.INICIO), N.est("TV", 0)
	if t.ativa then s = s + v * math.clamp(N.agora() - N.est("TT", 0), 0, 4) end
	-- segue sem pular; longe demais do calculado (entrou agora, recomeçou) vai direto
	if math.abs(s - t.s) > 220 then t.s = s else t.s = t.s + (s - t.s) * math.min(1, dt * 5) end
	t.v = v
	t.x, t.z = Rota.ponto(t.s, N.est("TLado", "A"))
	local p = N.lugar()
	t.dist = math.sqrt((p.X - t.x) ^ 2 + (p.Z - t.z) ^ 2)
	t.vento = t.ativa and Regra.vento(t.dist, T) * (N.meu("Guardado", false) and 0.3 or 1) or 0 -- atrás de um portão fechado ele só treme
	lento = lento - dt
	if lento <= 0 then
		lento = 0.2
		N.meuS, N.meuLado = Rota.onde(p.X, p.Z)
		local livre = N.est("TLivre", 0) -- preso num portão: vale a velocidade de quando se soltar, mais o tempo que o portão aguenta
		t.eta = t.ativa and Regra.eta(t.s, math.max(livre > 0 and livre or v, 1), N.bus("S", 0), T) + N.est("TMais", 0) or math.huge
		t.faixa = Regra.faixa(t.eta, T)
	end
end
N.meuS, N.meuLado = 0, "T"

-- qualidade ---------------------------------------------------------------------------------------------------------------
-- 1 leve, 2 média, 3 alta. No automático começa pelo aparelho e desce sozinha se os quadros não acompanham.
N.fps = 60
local teto, ruim = 3, 0
function N.qualidade()
	local q = N.config.qualidade
	if q == "auto" then return math.min(teto, N.aparelho == "toque" and 2 or 3) end
	return q
end
local function medir(dt)
	if dt <= 0 or dt > 1 then return end
	N.fps = N.fps + (1 / dt - N.fps) * math.min(1, dt * 0.8)
	if N.fps < 25 then ruim = ruim + dt else ruim = math.max(0, ruim - dt * 0.5) end
	if ruim > 6 and N.config.qualidade == "auto" and N.qualidade() > 1 then
		teto, ruim = N.qualidade() - 1, 0
		N.avisar("qualidade", N.qualidade())
	end
end
--- Troca uma opção e avisa quem usa.
function N.opcao(nome, valor)
	if N.config[nome] == valor then return end
	N.config[nome] = valor
	if nome == "qualidade" then
		teto, ruim = 3, 0
		N.avisar("qualidade", N.qualidade())
	end
	N.avisar("config", nome)
end

-- aparelho ----------------------------------------------------------------------------------------------------------------
--- Que aparelho é este agora (pode trocar no meio: ligou um controle, encostou na tela).
function N.verAparelho()
	local qual
	local ok, p = pcall(function() return UIS.PreferredInput end)
	if ok and p then
		p = tostring(p)
		qual = p:find("Touch") and "toque" or p:find("Gamepad") and "controle" or "teclado"
	else
		qual = UIS.TouchEnabled and not UIS.MouseEnabled and "toque" or "teclado"
	end
	if qual ~= N.aparelho then
		N.aparelho = qual
		return true
	end
	return false
end

--- Uma vez por quadro, antes dos outros.
function N.passo(dt)
	medir(dt)
	N.onibus()
	tornado(dt)
end

return N

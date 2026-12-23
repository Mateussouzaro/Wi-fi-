-- Imitacao: ele com a aparência de um colega (Story: FACELESS-SISTEMAS). DESLIGADA em Config.IMITACAO.LIGADA: é da etapa 2; aqui fica a
-- estrutura pronta e testada. Usa a HumanoidDescription do corpo do colega; nunca a voz nem o chat de ninguém: as falas são textos do jogo e o
-- aparelho mostra com o rótulo MENSAGEM DO JOGO. Sinais para descobrir: parado, sem lanterna, sem som de passo, repetindo a mesma frase.
local Imitacao = {}
local Players = game:GetService("Players")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local FRASES = 3 -- imita_1..3 em Shared/Textos

--- quem está mais isolado e o colega mais distante dessa pessoa -> vítima, copiado (nil = ninguém está sozinho o bastante)
function Imitacao.escolher(alvos, C)
	local vitima, copia, maior = nil, nil, C.ISOLADO
	for _, a in ipairs(alvos) do
		local perto, longe, quem = math.huge, -1, nil
		for _, b in ipairs(alvos) do
			if b ~= a then
				local d = (a.pos - b.pos).Magnitude
				perto = math.min(perto, d)
				if d > longe then longe, quem = d, b end
			end
		end
		if quem and not a.escondido and perto > maior then vitima, copia, maior = a, quem, perto end
	end
	return vitima, copia
end

--- o ponto mais distante que a vítima enxerga, dentro do alcance -> Vector3 | nil
function Imitacao.lugar(vitima, pontos, C, linha)
	local melhor, maior = nil, C.DIST[1]
	for _, p in ipairs(pontos) do
		local d = (p - vitima.pos).Magnitude
		if d > maior and d <= C.DIST[2] and math.abs(p.Y - vitima.pos.Y) < 6 and linha(vitima.pos + Vector3.new(0, 2, 0), p + Vector3.new(0, 4, 0)) then melhor, maior = p, d end
	end
	return melhor
end

--- ctx = { agora, rng, spawn, alvos(), porId(id), pontos = { Vector3 }, pasta, linha(a, b), enviar(id, ev), provocar(), corpo(plr) (testes) }
function Imitacao.criar(ctx)
	local C = Config.IMITACAO
	local S = { ativa = nil, proxima = ctx.agora() + C.PAUSA, diag = { vezes = 0, descobertas = 0, falhas = 0 } }
	local corpo = ctx.corpo or function(plr)
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		local d = hum and hum:GetAppliedDescription()
		return d and Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15, Enum.AssetTypeVerification.Default)
	end
	local function falar() ctx.enviar(S.ativa.vitima, { tipo = "imitacao", id = S.ativa.copia, i = S.ativa.frase }) end
	function S.sumir(motivo)
		local a = S.ativa
		if not a then return end
		S.ativa, S.proxima = nil, ctx.agora() + C.PAUSA
		a.modelo:Destroy()
		if motivo == "perto" then
			S.diag.descobertas = S.diag.descobertas + 1
			ctx.provocar()
		end
	end
	--- põe a cópia em pé no ponto, virada para a vítima
	function S.aparecer(vitima, copia, ponto)
		local plr = ctx.porId(copia.id)
		local ok, m = pcall(corpo, plr)
		if not ok or not m then
			S.diag.falhas = S.diag.falhas + 1
			return false
		end
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then p.CanCollide, p.CanTouch, p.CanQuery, p.Anchored = false, false, false, p.Name == "HumanoidRootPart" end
		end
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end -- sem nome em cima: é um dos sinais
		m.Name = "Imitacao"
		S.ativa = { modelo = m, vitima = vitima.id, copia = copia.id, ponto = ponto, ate = ctx.agora() + C.DUR, fala = ctx.agora() + C.REPETE, frase = math.floor(ctx.rng() * FRASES) + 1 }
		m:PivotTo(CFrame.lookAt(ponto + Vector3.new(0, 3, 0), Vector3.new(vitima.pos.X, ponto.Y + 3, vitima.pos.Z)))
		m.Parent = ctx.pasta
		S.diag.vezes = S.diag.vezes + 1
		falar()
		return true
	end
	--- 10 Hz
	function S.passo()
		if not C.LIGADA then return end
		local agora, alvos = ctx.agora(), ctx.alvos()
		local a = S.ativa
		if a then
			local v = nil
			for _, x in ipairs(alvos) do
				if x.id == a.vitima then v = x elseif (x.pos - a.ponto).Magnitude < C.PERTO * 2 then return S.sumir("gente") end -- outra pessoa veria os dois
			end
			if not v or agora > a.ate then return S.sumir("tempo") end
			if (v.pos - a.ponto).Magnitude < C.PERTO then return S.sumir("perto") end
			if agora > a.fala then
				a.fala = agora + C.REPETE
				falar() -- a mesma frase, igualzinha
			end
			return
		end
		if agora < S.proxima or #alvos < 2 then return end
		S.proxima = agora + 5
		local vitima, copia = Imitacao.escolher(alvos, C)
		local ponto = vitima and Imitacao.lugar(vitima, ctx.pontos, C, ctx.linha)
		if ponto then ctx.spawn(function() S.aparecer(vitima, copia, ponto) end) end
	end
	return S
end

return Imitacao

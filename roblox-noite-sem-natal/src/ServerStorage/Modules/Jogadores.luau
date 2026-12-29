-- NOITE SEM NATAL: fôlego (correr), lanterna com bateria e barulho dos jogadores (Story: NOITE-FATIA). Autoritativo:
-- o cliente só pede "correr"/"lanterna"; o servidor decide WalkSpeed, gasta a estamina e a bateria e publica atributos
-- (Estamina, Bateria, Lanterna, Correndo) que o HUD e os colegas leem. Barulhos alimentam a audição do Sombra.
local J = {}
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)

function J.criar(ctx)
	local JG, LT = Config.JOGADOR, Config.LANTERNA
	local S = { dados = {}, ruidosAtivos = {} }

	local function attr(plr, k, v)
		if typeof(plr) == "Instance" and plr:GetAttribute(k) ~= v then plr:SetAttribute(k, v) end
	end
	local function partes(plr)
		local ch = plr.Character
		return ch, ch and ch:FindFirstChildOfClass("Humanoid"), ch and ch:FindFirstChild("HumanoidRootPart")
	end

	function S.entrar(plr)
		S.dados[plr] = { estamina = JG.ESTAMINA_MAX, bateria = LT.BATERIA_MAX, lanterna = false, quer = false, correndo = false, esgotado = false, parou = 0, ultimaPos = nil }
		attr(plr, "Estamina", JG.ESTAMINA_MAX)
		attr(plr, "Bateria", LT.BATERIA_MAX)
		attr(plr, "Lanterna", false)
	end
	function S.sair(plr) S.dados[plr] = nil end

	--- personagem novo: lanterna (SpotLight na cabeça), grupo de colisão, velocidade
	function S.prepararPersonagem(plr, grupo)
		local ch, hum = partes(plr)
		if not ch then return end
		local cabeca = ch:FindFirstChild("Head")
		if cabeca and not cabeca:FindFirstChild("Lanterna") then
			local l = Instance.new("SpotLight")
			l.Name = "Lanterna"
			l.Face, l.Range, l.Angle, l.Brightness = Enum.NormalId.Front, LT.ALCANCE, LT.ANGULO, LT.BRILHO
			l.Color, l.Shadows, l.Enabled = Color3.fromRGB(LT.COR[1], LT.COR[2], LT.COR[3]), true, false
			l.Parent = cabeca
			-- NOITE-MEDO: halo largo e fraco em volta do cone (a luz que vaza)
			local h = Instance.new("SpotLight")
			h.Name = "LanternaHalo"
			h.Face, h.Range, h.Angle, h.Brightness = Enum.NormalId.Front, LT.HALO.ALCANCE, LT.HALO.ANGULO, LT.HALO.BRILHO
			h.Color, h.Shadows, h.Enabled = l.Color, false, false
			h.Parent = cabeca
		end
		if hum then
			hum.WalkSpeed = JG.ANDAR
			hum.BreakJointsOnDeath = false
		end
		if grupo then S.grupo(plr, grupo) end
		local d = S.dados[plr]
		if d then S.ligar(plr, false) end
	end

	function S.grupo(plr, nome)
		local ch = plr.Character
		if not ch then return end
		for _, p in ipairs(ch:GetDescendants()) do
			if p:IsA("BasePart") then p.CollisionGroup = nome end
		end
	end

	function S.ligar(plr, sim)
		local d = S.dados[plr]
		if not d then return false end
		if sim and d.bateria <= 0 then
			if ctx.aviso then ctx.aviso(plr, "sem_bateria") end
			sim = false
		end
		d.lanterna = sim
		local ch = plr.Character
		local l = ch and ch:FindFirstChild("Head") and ch.Head:FindFirstChild("Lanterna")
		if l then l.Enabled = sim end
		local h = ch and ch:FindFirstChild("Head") and ch.Head:FindFirstChild("LanternaHalo")
		if h then h.Enabled = sim end
		attr(plr, "Lanterna", sim)
		return sim
	end
	function S.alternarLanterna(plr)
		local d = S.dados[plr]
		return d and S.ligar(plr, not d.lanterna)
	end
	function S.querCorrer(plr, sim)
		local d = S.dados[plr]
		if d then d.quer = sim == true end
	end
	function S.recarregar(plr, n)
		local d = S.dados[plr]
		if not d then return end
		d.bateria = math.min(LT.BATERIA_MAX, d.bateria + n)
		attr(plr, "Bateria", math.floor(d.bateria + 0.5))
	end
	function S.reiniciar(plr)
		local d = S.dados[plr]
		if not d then return end
		d.estamina, d.bateria, d.esgotado, d.quer = JG.ESTAMINA_MAX, LT.BATERIA_MAX, false, false
		S.ligar(plr, false)
		attr(plr, "Estamina", JG.ESTAMINA_MAX)
		attr(plr, "Bateria", LT.BATERIA_MAX)
	end
	function S.estamina(plr, v)
		local d = S.dados[plr]
		if d and v then d.estamina = v end
		return d and d.estamina
	end

	--- barulho no mundo (raio = alcance da audição do Sombra)
	function S.ruido(pos, raio, tipo, dur)
		table.insert(S.ruidosAtivos, { pos = pos, raio = raio, tipo = tipo, ate = ctx.agora() + (dur or 0.6) })
	end
	function S.ruidos()
		local agora = ctx.agora()
		local t = {}
		for i = #S.ruidosAtivos, 1, -1 do
			local r = S.ruidosAtivos[i]
			if r.ate < agora then table.remove(S.ruidosAtivos, i) else table.insert(t, r) end
		end
		return t
	end

	--- estado de cada jogador para a percepção do Sombra
	function S.info(plr)
		local d = S.dados[plr]
		local _, _, hrp = partes(plr)
		if not d or not hrp then return nil end
		return { pos = hrp.Position, lanterna = d.lanterna, correndo = d.correndo, olhar = d.olhar or plr.olhar }
	end

	--- NOITE-MEDO: direção da câmera do jogador (remoto Acao "olhar", ~6 Hz; validada: vetor finito e não nulo)
	function S.olhar(plr, v)
		local d = S.dados[plr]
		if not d or typeof(v) ~= "Vector3" or v.Magnitude < 0.5 or v.Magnitude > 2 or v.X ~= v.X then return false end
		d.olhar = v.Unit
		return true
	end

	function S.passo(dt)
		for plr, d in pairs(S.dados) do
			local _, hum, hrp = partes(plr)
			local estado = ctx.estado and ctx.estado(plr) or "vivo"
			local podeAgir = estado == "vivo"
			local vel = 0
			if hrp then
				local v = hrp.AssemblyLinearVelocity
				vel = Vector3.new(v.X, 0, v.Z).Magnitude
				if d.ultimaPos and dt > 0 then
					local dp = hrp.Position - d.ultimaPos
					vel = math.max(vel, Vector3.new(dp.X, 0, dp.Z).Magnitude / dt)
				end
				d.ultimaPos = hrp.Position
			end
			local movendo = vel > JG.VEL_MOVENDO or (hum and hum.MoveDirection.Magnitude > 0.1)
			if d.esgotado and d.estamina >= JG.ESTAMINA_MIN then d.esgotado = false end
			d.correndo = podeAgir and d.quer and movendo and d.estamina > 0 and not d.esgotado
			if d.correndo then
				d.estamina = math.max(0, d.estamina - JG.ESTAMINA_GASTO * dt)
				d.parou = 0
				if d.estamina <= 0 then d.esgotado = true end
			else
				d.parou += dt
				if d.parou >= JG.ESTAMINA_ESPERA then d.estamina = math.min(JG.ESTAMINA_MAX, d.estamina + JG.ESTAMINA_VOLTA * dt) end
			end
			if hum then
				if estado == "caido" or estado == "apagado" then
					hum.WalkSpeed = estado == "caido" and 2 or 0
				else
					hum.WalkSpeed = d.correndo and JG.CORRER or JG.ANDAR
				end
			end
			if d.lanterna then
				d.bateria = math.max(0, d.bateria - LT.GASTO * dt)
				if d.bateria <= 0 or not podeAgir then
					if d.bateria <= 0 and ctx.aviso then ctx.aviso(plr, "sem_bateria") end
					S.ligar(plr, false)
				end
			end
			if hrp and podeAgir and movendo then
				S.ruido(hrp.Position, d.correndo and Config.SOMBRA.AUDICAO.CORRER or Config.SOMBRA.AUDICAO.ANDAR, d.correndo and "correr" or "andar", 0.35)
			end
			attr(plr, "Estamina", math.floor(d.estamina + 0.5))
			attr(plr, "Bateria", math.floor(d.bateria + 0.5))
			attr(plr, "Correndo", d.correndo)
		end
	end
	return S
end

return J

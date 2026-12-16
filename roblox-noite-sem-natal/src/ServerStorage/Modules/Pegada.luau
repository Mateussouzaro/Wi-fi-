-- NOITE SEM NATAL: "pegou" no servidor (Story: NOITE-PEGOU), autoritativo. Quando o Sombra alcança alguém (bote da
-- perseguição ou respiração falhada no esconderijo) roda Shared/Abocanhar (~2,5 s): AGARRAR (vira para a vítima, prende o
-- HumanoidRootPart ancorado na mão direita, na altura do peito, e levanta) -> MORDER (vítima de frente para a máscara da
-- mandíbula) -> SOLTAR (o corpo se desfaz em pedaços no estilo clássico do Roblox: uma CÓPIA sem juntas cai no chão,
-- sem sangue, sem partículas, sem gore) -> FIM.
-- Regra (documentada no PROJECT_CONTEXT): ser devorado = CAÍDO como antes. O corpo real fica invisível durante a queda e
-- volta como "espírito" (semitransparente) onde caiu; os colegas reanimam dentro da janela de sempre (Config.CAIDO), e
-- quem levanta volta ao normal. A IA e a vítima ficam travadas durante a sequência; trava de segurança Config.PEGOU.TIMEOUT.
-- Uma sequência por vez (o Sombra tem uma mão): sem pegada dupla. Escondido nunca é agarrado.
local Pegada = {}
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Abocanhar = require(RS.Shared.Abocanhar)

-- o que não vai para os pedaços (scripts, sons, luzes, prompts, nomes flutuantes)
local FORA = { Script = true, LocalScript = true, ModuleScript = true, Sound = true, ProximityPrompt = true, SpotLight = true,
	PointLight = true, SurfaceLight = true, BillboardGui = true, ForceField = true }
local JUNTAS = { WeldConstraint = true, RigidConstraint = true, AnimationConstraint = true, BallSocketConstraint = true, HingeConstraint = true }

--- ctx = { agora, rng, Sombra, partida (estado, cair, r), raiz (workspace), enviarTodos(ev) }
function Pegada.criar(ctx)
	local CP = Config.PEGOU
	local P = { ativa = nil, restos = {}, diag = { iniciadas = 0, terminadas = 0, timeouts = 0, abortadas = 0, recusadas = 0, ultima = nil } }

	local function hrp(plr) return plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") end
	local function escala() return Config.SOMBRA.ESCALA end
	local function enviar(ev) if ctx.enviarTodos then ctx.enviarTodos(ev) end end

	--- esconde o corpo real (guarda a transparência original em atributo) ou o deixa como espírito (k = transparência mínima)
	local function visual(plr, modo)
		local ch = plr.Character
		if not ch then return end
		for _, d in ipairs(ch:GetDescendants()) do
			if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
				local orig = d:GetAttribute("PegouTransp")
				if orig == nil then
					orig = d.Transparency
					if modo ~= "normal" then d:SetAttribute("PegouTransp", orig) end
				end
				if modo == "sumir" then d.Transparency = 1
				elseif modo == "espirito" then d.Transparency = orig >= 1 and 1 or math.max(orig, CP.ESPIRITO)
				else
					d.Transparency = orig
					d:SetAttribute("PegouTransp", nil)
				end
			end
		end
	end
	--- devolve o corpo normal (levantou, rodada nova, saguão)
	function P.restaurar(plr) visual(plr, "normal") end

	--- pedaços: cópia do personagem sem juntas, sem scripts, caindo do ponto onde estava (BreakJoints clássico, sem gore)
	local function desfazer(a)
		local ch = a.plr.Character
		if not ch then return nil end
		local arq = ch.Archivable
		ch.Archivable = true
		local ok, c = pcall(function() return ch:Clone() end)
		ch.Archivable = arq
		if not ok or not c then return nil end
		c.Name = "Restos_" .. tostring(a.plr.UserId)
		for _, d in ipairs(c:GetDescendants()) do
			if FORA[d.ClassName] or d:IsA("JointInstance") or JUNTAS[d.ClassName] then d:Destroy() end
		end
		local raizC = c:FindFirstChild("HumanoidRootPart")
		if raizC then raizC:Destroy() end
		local hum = c:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end)
			pcall(function() hum.BreakJointsOnDeath = true hum.Health = 0 end)
		end
		local centro = a.hrp.Position
		for _, d in ipairs(c:GetDescendants()) do
			if d:IsA("BasePart") then
				local att = d:GetAttribute("PegouTransp")
				if att ~= nil then d.Transparency = att d:SetAttribute("PegouTransp", nil) end
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.Massless = false, true, false, false, false
				local fora = d.Position - centro
				local dir = (fora.Magnitude > 0.05 and fora.Unit or Vector3.new(0, 1, 0)) + Vector3.new((ctx.rng() - 0.5) * 0.6, 0.4, (ctx.rng() - 0.5) * 0.6)
				d.AssemblyLinearVelocity = dir.Unit * CP.IMPULSO * (0.6 + 0.4 * ctx.rng())
			end
		end
		local pasta = ctx.raiz:FindFirstChild("Restos")
		if not pasta then
			pasta = Instance.new("Folder")
			pasta.Name = "Restos"
			pasta.Parent = ctx.raiz
		end
		c.Parent = pasta
		table.insert(P.restos, { modelo = c, ate = ctx.agora() + CP.RESTOS })
		return c
	end

	--- a sequência de `plr` (ou nil)
	function P.de(plr) return P.ativa and P.ativa.plr == plr and P.ativa or nil end

	--- começa a sequência. -> ok, motivo ("ocupado" | "estado" | "escondido" | "sem_corpo" | "sombra")
	function P.iniciar(plr)
		local function nao(m)
			P.diag.recusadas += 1
			return false, m
		end
		if P.ativa then return nao("ocupado") end
		local est = ctx.partida.estado(plr)
		if est == "escondido" then return nao("escondido") end
		if est ~= "vivo" or ctx.partida.r.fase ~= "JOGANDO" then return nao("estado") end
		local h = hrp(plr)
		if not h then return nao("sem_corpo") end
		local agora = ctx.agora()
		if not ctx.Sombra.agarrar(h.Position, agora + CP.TIMEOUT + 0.5) then return nao("sombra") end
		local seq = Abocanhar.nova(plr.UserId, agora)
		P.ativa = { plr = plr, hrp = h, ini = h.CFrame, seq = seq, ancorado = h.Anchored, desfeito = false }
		h.Anchored = true
		P.diag.iniciadas += 1
		enviar({ tipo = "abocanhar", id = plr.UserId, nome = plr.Name, pos = h.Position, inicio = agora,
			agarrar = CP.AGARRAR, morder = CP.MORDER, soltar = CP.SOLTAR })
		P.passo()
		return true
	end

	local function terminar(a)
		local motivo = a.seq.motivo
		P.ativa = nil
		P.diag.ultima = { motivo = motivo, log = table.clone(a.seq.log), dur = ctx.agora() - a.seq.inicio }
		ctx.Sombra.soltar()
		if motivo == "abortou" then
			P.diag.abortadas += 1
			if a.hrp.Parent then a.hrp.Anchored = a.ancorado end
			visual(a.plr, "normal")
			return
		end
		if motivo == "timeout" then
			P.diag.timeouts += 1
		end
		P.diag.terminadas += 1
		-- cai no chão à frente do Sombra (ou onde estava, se não houver chão) e vira CAÍDO pela regra de sempre
		local queda = Abocanhar.pontoQueda(ctx.Sombra.cf(), CP, escala())
		local y = ctx.chao and ctx.chao(queda + Vector3.new(0, 4, 0))
		local alvo = Vector3.new(queda.X, (y or queda.Y) + 3, queda.Z)
		if a.hrp.Parent then
			a.hrp.Anchored = a.ancorado
			local ch = a.plr.Character
			if ch then ch:PivotTo(CFrame.new(alvo)) end
		end
		visual(a.plr, "espirito")
		ctx.partida.cair(a.plr)
	end

	local function entrar(a, fase)
		if fase == "AGARRAR" then ctx.Sombra.fasePegada("agarrar")
		elseif fase == "MORDER" then ctx.Sombra.fasePegada("morder")
		elseif fase == "SOLTAR" then
			ctx.Sombra.fasePegada("soltar")
			desfazer(a)
			a.desfeito = true
			visual(a.plr, "sumir")
		elseif fase == "FIM" then
			terminar(a)
		end
	end

	--- cancela a sequência (rodada acabou, vítima saiu): sem cair, corpo e IA de volta
	function P.cancelar()
		local a = P.ativa
		if not a then return false end
		if a.seq.fase ~= "FIM" then Abocanhar.mudar(a.seq, "FIM", ctx.agora(), "abortou") end
		terminar(a)
		return true
	end

	--- a cada quadro (Heartbeat): avança as fases, segura a vítima na mão, limpa pedaços velhos
	function P.passo()
		local agora = ctx.agora()
		for i = #P.restos, 1, -1 do
			local r = P.restos[i]
			if agora >= r.ate or not r.modelo.Parent then
				r.modelo:Destroy()
				table.remove(P.restos, i)
			end
		end
		local a = P.ativa
		if not a then return end
		local valido = a.plr.Character ~= nil and a.hrp.Parent ~= nil and ctx.partida.r.fase == "JOGANDO"
			and ctx.partida.estado(a.plr) == "vivo"
		for _, fase in ipairs(Abocanhar.passo(a.seq, agora, CP, valido)) do
			entrar(a, fase)
			if P.ativa ~= a then return end
		end
		local fase = a.seq.fase
		if fase == "AGARRAR" or fase == "MORDER" then
			local k = fase == "AGARRAR" and Abocanhar.progresso(a.seq, agora, CP) or 1
			local cf = Abocanhar.segurar(ctx.Sombra.cf(), a.ini, k, CP, escala())
			if fase == "MORDER" then cf = cf * CFrame.Angles(0.1 * math.sin((agora - a.seq.desde) * 38), 0, 0) end -- a mordida sacode
			local ch = a.plr.Character
			if ch then ch:PivotTo(cf) end
		end
	end

	return P
end

return Pegada

-- Jogadores: corpo de cada pessoa no servidor (Story: FACELESS-SISTEMAS): fôlego, agachar, pulo, lanterna, bateria, respiração presa,
-- barulho e trava contra teleporte. O cliente só pede; velocidade, gasto e barulho são daqui. O HUD lê atributos do Player.
local J = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Inventario = require(Shared.Inventario)
local LojaRegra = require(Shared.LojaRegra)

--- a luz da lanterna na cabeça de um corpo (a que os colegas veem); cada cliente vira este ponto para onde a pessoa olha (atributo Olhar).
--- especial = a lanterna da loja; chamar de novo só troca os números
function J.feixe(ch, sombra, especial)
	local cab, LT = ch:FindFirstChild("Head"), LojaRegra.lanterna(especial, Config.LANTERNA, Config.LOJA)
	if not cab then return end
	local a = cab:FindFirstChild("Feixe")
	local l = a and a:FindFirstChild("Lanterna")
	if not l then
		a = Instance.new("Attachment")
		a.Name, a.Position = "Feixe", Vector3.new(0.5, -0.3, -0.8)
		a.Parent = cab
		l = Instance.new("SpotLight")
		l.Name, l.Face, l.Shadows, l.Enabled = "Lanterna", Enum.NormalId.Front, sombra, false
		l.Parent = a
	end
	l.Range, l.Angle, l.Brightness, l.Color = LT.ALCANCE, LT.ANGULO, LT.BRILHO, Color3.fromRGB(LT.COR[1], LT.COR[2], LT.COR[3])
end

--- ctx = { agora(), estado(plr) -> string, aviso(plr, chave), dutos = Ventilacao ou nil, nascer = Vector3 (onde se nasce),
---   tem(plr, item), saldo(plr, conta) e gastar(plr, conta) (loja; nil = sem loja) }
function J.criar(ctx)
	local CJ, LT, CR, AU, CD = Config.JOGADOR, Config.LANTERNA, Config.RESPIRAR, Config.MONSTRO.AUDICAO, Config.DUTO
	local S = { dados = {}, sons = {}, gasto = 1, bloqueados = 0, resgates = 0 }

	local function attr(plr, k, v) if typeof(plr) == "Instance" and plr:GetAttribute(k) ~= v then plr:SetAttribute(k, v) end end
	local function partes(plr)
		local ch = plr.Character
		return ch, ch and ch:FindFirstChildOfClass("Humanoid"), ch and ch:FindFirstChild("HumanoidRootPart")
	end
	S.partes = partes
	local function tem(plr, item) return ctx.tem ~= nil and ctx.tem(plr, item) end
	--- baterias de reserva: as do bolso e as compradas, que ficam guardadas até o uso
	local function reservas(plr, d) return d.inv.baterias + (ctx.saldo and ctx.saldo(plr, "pilhas") or 0) end

	local function zero(d)
		d.folego, d.bateria, d.ar = CJ.FOLEGO_MAX, LT.BATERIA_MAX, 1
		d.lanterna, d.quer, d.correndo, d.agachado, d.esgotado, d.segurando, d.sufocou = false, false, false, false, false, false, false
		d.parou, d.pos, d.rapido, d.livreAte, d.voz, d.vozAte, d.vy, d.inv = 0, nil, 0, 0, 0, 0, 0, Inventario.novo()
		d.duto, d.baixo, d.levantar = nil, nil, nil
	end

	--- põe o corpo no grupo de colisão "Agachado" (cabe na ventilação) ou de volta no comum
	local function encolher(plr, d, sim)
		local ch = plr.Character
		if not ctx.dutos or not ch or (d.grupo == sim and d.corpo == ch) then return end
		d.grupo, d.corpo = sim, ch
		for _, p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") then p.CollisionGroup = sim and "Agachado" or "Default" end end
	end
	--- quer ficar de pé (ou correr): no duto e colado na boca dele não dá; levanta sozinho quando sair -> bool
	local function levantar(plr, d)
		if not d.baixo then
			d.agachado, d.levantar = false, nil
			return true
		end
		d.levantar = true
		S.dica(plr, d, "duto_baixo")
		return false
	end
	--- aviso que não se repete a toda hora
	function S.dica(plr, d, chave)
		d.dicas = d.dicas or {}
		if ctx.agora() < (d.dicas[chave] or 0) then return end
		d.dicas[chave] = ctx.agora() + CD.AVISO
		ctx.aviso(plr, chave)
	end
	function S.entrar(plr)
		S.dados[plr] = {}
		S.reiniciar(plr)
	end
	function S.sair(plr) S.dados[plr] = nil end
	function S.reiniciar(plr)
		local d = S.dados[plr]
		if not d then return end
		zero(d)
		if tem(plr, "vip") then for _ = 1, Config.LOJA.VIP.PILHAS do Inventario.porBateria(d.inv, Config.INVENTARIO) end end
		S.ligar(plr, false)
		S.publicar(plr, d)
	end
	--- o último chão firme desta pessoa (ou onde se nasce)
	function S.firme(plr) return (S.dados[plr] and S.dados[plr].firme or ctx.nascer or Vector3.new(0, 4, 0)) + Vector3.new(0, 0.5, 0) end
	--- comprou (ou perdeu) um item: a luz que os colegas veem muda na hora
	function S.refazer(plr) if plr.Character then J.feixe(plr.Character, true, tem(plr, "lanterna")) end end
	function S.publicar(plr, d)
		attr(plr, "Folego", math.floor(d.folego + 0.5))
		attr(plr, "Bateria", math.floor(d.bateria + 0.5))
		attr(plr, "Ar", math.floor(d.ar * 100 + 0.5))
		attr(plr, "Correndo", d.correndo)
		attr(plr, "Agachado", d.agachado)
		attr(plr, "Duto", d.duto and true or nil) -- de rastro na ventilação: câmera e corpo mais baixos
		attr(plr, "Baterias", d.inv.baterias)
	end

	--- personagem novo: luz da lanterna na cabeça (a que os colegas veem) e medidas
	function S.preparar(plr)
		local ch, hum = partes(plr)
		if not ch then return end
		J.feixe(ch, true, tem(plr, "lanterna"))
		if hum then
			hum.WalkSpeed, hum.UseJumpPower, hum.JumpHeight = CJ.ANDAR, false, CJ.PULO
			hum.BreakJointsOnDeath, hum.RequiresNeck = false, false
		end
		S.liberar(plr, 2)
		S.ligar(plr, false)
	end

	function S.ligar(plr, sim)
		local d = S.dados[plr]
		if not d then return false end
		if sim and d.bateria <= 0 then
			ctx.aviso(plr, reservas(plr, d) > 0 and "recarregue" or "sem_bateria")
			sim = false
		end
		d.lanterna = sim == true
		local l = plr.Character and plr.Character:FindFirstChild("Lanterna", true)
		if l then l.Enabled = d.lanterna end
		attr(plr, "Lanterna", d.lanterna)
		return d.lanterna
	end
	function S.alternar(plr) return S.dados[plr] ~= nil and S.ligar(plr, not S.dados[plr].lanterna) end
	function S.correr(plr, sim)
		local d = S.dados[plr]
		if not d then return end
		d.quer = sim == true
		if d.quer and d.agachado then levantar(plr, d) end
	end
	function S.agachar(plr, sim)
		local d = S.dados[plr]
		if not d then return end
		if sim == true then d.agachado, d.levantar = true, nil elseif d.agachado then levantar(plr, d) end
	end
	function S.segurarAr(plr, sim) if S.dados[plr] then S.dados[plr].segurando = sim == true end end
	--- prendendo a respiração de verdade agora?
	function S.prendendo(plr)
		local d = S.dados[plr]
		return d ~= nil and d.segurando and not d.sufocou
	end
	--- nível do microfone (0 a 3, medido no aparelho; nunca chega áudio)
	function S.falar(plr, nivel)
		local d = S.dados[plr]
		if not d or type(nivel) ~= "number" or nivel ~= math.floor(nivel) or nivel < 0 or nivel > #Config.VOZ.RAIO then return false end
		d.voz, d.vozAte = nivel, ctx.agora() + 0.5
		return true
	end
	--- troca a bateria por uma do bolso
	function S.recarregar(plr)
		local d = S.dados[plr]
		if not d or d.bateria >= LT.BATERIA_MAX - 5 then return false, "cheia" end
		if not Inventario.usarBateria(d.inv) and not (ctx.gastar and ctx.gastar(plr, "pilhas")) then return false, "sem_reserva" end
		d.bateria = math.min(LT.BATERIA_MAX, d.bateria + LT.RECARGA)
		S.publicar(plr, d)
		return true
	end
	function S.guardarBateria(plr)
		local d = S.dados[plr]
		local ok = d ~= nil and Inventario.porBateria(d.inv, Config.INVENTARIO)
		if ok then S.publicar(plr, d) end
		return ok
	end
	--- o servidor vai mover este jogador: não é trapaça por s segundos
	function S.liberar(plr, s)
		local d = S.dados[plr]
		if d then d.livreAte, d.pos, d.rapido = ctx.agora() + s, nil, 0 end
	end

	--- barulho no mundo (raio = até onde ele ouve)
	--- quem = de quem é a voz no megafone (ele ouviu: a pessoa fica sabendo)
	function S.ruido(pos, raio, tipo, dur, quem) if raio > 0 then table.insert(S.sons, { pos = pos, raio = raio, tipo = tipo, ate = ctx.agora() + (dur or 0.4), quem = quem }) end end
	function S.ruidos()
		local agora, t = ctx.agora(), {}
		for i = #S.sons, 1, -1 do if S.sons[i].ate < agora then table.remove(S.sons, i) else table.insert(t, S.sons[i]) end end
		return t
	end

	--- direção da câmera (remoto Olhar): só um vetor finito de tamanho 1
	function S.olhar(plr, v)
		local d = S.dados[plr]
		if not d or typeof(v) ~= "Vector3" or v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z or v.Magnitude < 0.5 or v.Magnitude > 2 then return false end
		d.olhar = v.Unit
		return true
	end
	--- o que a percepção dele precisa saber desta pessoa
	function S.info(plr)
		local d, _, _, hrp = S.dados[plr], partes(plr)
		if not d or not hrp then return nil end
		return { pos = hrp.Position, lanterna = d.lanterna, correndo = d.correndo, agachado = d.agachado, olhar = d.olhar or hrp.CFrame.LookVector, olho = hrp.Position + Vector3.new(0, d.agachado and 0.4 or 2, 0) }
	end

	--- 10 Hz
	function S.passo(dt)
		local agora = ctx.agora()
		for plr, d in pairs(S.dados) do
			local _, hum, hrp = partes(plr)
			local estado = ctx.estado(plr)
			local pode = estado == "vivo"
			local v = hrp and hrp.AssemblyLinearVelocity or Vector3.new()
			local vel = Vector3.new(v.X, 0, v.Z).Magnitude
			if hrp and not hrp.Anchored and dt > 0 then
				-- teleporte ou velocidade impossível por vários tiques: volta ao último ponto bom
				local p = hrp.Position
				if p.Y < CJ.FUNDO then -- atravessou um piso que ainda não tinha chegado ao aparelho: volta ao último chão firme
					S.resgates = S.resgates + 1
					p = S.firme(plr)
					plr.Character:PivotTo(CFrame.new(p))
					hrp.AssemblyLinearVelocity = Vector3.new()
					S.liberar(plr, 1)
				elseif math.abs(v.Y) < 1 then
					d.firme = p
				end
				if d.pos and agora >= d.livreAte then
					local dp = p - d.pos
					local real = Vector3.new(dp.X, 0, dp.Z).Magnitude / dt
					vel = math.max(vel, math.min(real, CJ.VEL_MAX))
					d.rapido = real > CJ.VEL_MAX and d.rapido + 1 or math.max(0, d.rapido - 0.2)
					if real <= CJ.VEL_MAX then d.bom = p end
					if d.rapido >= 3 and d.bom then
						S.bloqueados = S.bloqueados + 1
						plr.Character:PivotTo(CFrame.new(d.bom))
						hrp.AssemblyLinearVelocity = Vector3.new()
						p, d.rapido = d.bom, 0
					end
				else
					d.bom = p
				end
				d.pos = p
			end
			if ctx.dutos and hrp then
				local p = hrp.Position
				d.duto = estado ~= "escondido" and ctx.dutos.dentro(p) or nil
				d.baixo = d.duto or ctx.dutos.soleira(p)
				if d.duto then d.agachado = true elseif d.levantar and not d.baixo then levantar(plr, d) end
				if pode and not d.agachado and ctx.dutos.soleira(p, CD.DICA) then S.dica(plr, d, "duto_agache") end
				encolher(plr, d, d.agachado or estado == "caido")
			end
			local movendo = pode and vel > CJ.VEL_MOVENDO
			local gasta, volta, correr = LojaRegra.corrida(tem(plr, "corrida"), CJ, Config.LOJA)
			if d.esgotado and d.folego >= CJ.FOLEGO_MIN then d.esgotado = false end
			d.correndo = movendo and d.quer and not d.agachado and d.folego > 0 and not d.esgotado
			if d.correndo then
				d.folego, d.parou = math.max(0, d.folego - gasta * dt), 0
				d.esgotado = d.folego <= 0
			else
				d.parou = d.parou + dt
				if d.parou >= CJ.FOLEGO_ESPERA then d.folego = math.min(CJ.FOLEGO_MAX, d.folego + volta * dt) end
			end
			-- pulo: gasta fôlego e faz barulho
			if pode and v.Y > 14 and d.vy <= 14 then
				d.folego, d.parou = math.max(0, d.folego - CJ.FOLEGO_PULO), 0
				S.ruido(hrp.Position, AU.PULO, "pulo")
			end
			d.vy = v.Y
			if d.segurando and not d.sufocou then
				d.ar = d.ar - dt / CR.AR_S
				if d.ar <= 0 then d.ar, d.sufocou = 0, true end
			else
				d.ar = math.min(1, d.ar + dt / CR.VOLTA_S)
				if d.sufocou and d.ar >= CR.MIN then d.sufocou = false end
			end
			if hum then
				hum.WalkSpeed = pode and (d.correndo and correr or (d.agachado and CJ.AGACHADO or CJ.ANDAR)) or (estado == "caido" and CJ.CAIDO or 0)
				hum.JumpHeight = (pode and not d.agachado and d.folego >= CJ.FOLEGO_PULO) and CJ.PULO or 0
			end
			if d.lanterna then
				local _, vezes = LojaRegra.lanterna(tem(plr, "lanterna"), LT, Config.LOJA)
				d.bateria = math.max(0, d.bateria - LT.GASTO * vezes * S.gasto * dt)
				if d.bateria <= 0 or not (pode or estado == "escondido") then S.ligar(plr, false) end
			end
			if movendo then S.ruido(hrp.Position, d.duto and AU.DUTO or d.correndo and AU.CORRER or (d.agachado and AU.AGACHADO or AU.ANDAR), d.duto and "duto" or d.correndo and "correr" or "andar", 0.3) end
			if d.voz > 0 and agora <= d.vozAte and hrp and (pode or estado == "escondido") then
				local alto = ctx.megafone ~= nil and ctx.megafone(plr)
				S.ruido(hrp.Position, (alto and Config.MEGAFONE.VOZ or Config.VOZ.RAIO)[d.voz], alto and "megafone" or "voz", 0.3, alto and plr or nil)
			end
			if d.olhar and d.lanterna and agora >= (d.proxOlhar or 0) and (not d.olharDito or d.olhar:Dot(d.olharDito) < 0.9995) then -- os colegas veem o feixe virar
				d.proxOlhar, d.olharDito = agora + 0.2, d.olhar
				attr(plr, "Olhar", d.olhar)
			end
			S.publicar(plr, d)
		end
	end
	return S
end

return J

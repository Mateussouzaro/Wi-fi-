-- NOITE SEM NATAL: a presença do Sombra (Story: NOITE-SOMBRA-V3), PURA (testável sem o Roblox).
-- Espasmos "stop-motion", estátua (perfeitamente imóvel e volta de estalo), cabeça que inclina até ~90° ao te observar,
-- garras tamborilando, a máquina do rastejar na perseguição, o sussurro perto e sem ser visto, "ele está olhando" (o poste
-- atrás de quem correu), a lanterna que pisca nele e a montagem das luzes/sons no corpo. Números: Config.PRESENCA.
local P = {}

local function entre(rng, a, b) return a + (b - a) * rng() end

-- ------------------------------------------------------------------ espasmos ---------------------------------------------
--- intervalo até o próximo espasmo (sempre dentro de [MIN, MAX]; mais nervoso na perseguição)
function P.proximoTique(rng, cfg, caca)
	local T = cfg.TIQUE
	local a, b = caca and T.MIN_CACA or T.MIN, caca and T.MAX_CACA or T.MAX
	return math.clamp(entre(rng, a, b), math.min(a, b), math.max(a, b))
end

--- um espasmo novo: alvo = "cabeca" | "dedos" | "ombro", eixo e ângulo, duração (o osso PULA, segura e volta de uma vez)
function P.novoTique(rng, cfg, agora)
	local T = cfg.TIQUE
	local x = rng()
	local alvo = x < 0.55 and "cabeca" or (x < 0.85 and "dedos" or "ombro")
	local amp = alvo == "cabeca" and T.CABECA or (alvo == "dedos" and T.DEDOS or T.OMBRO)
	local sinal = rng() < 0.5 and -1 or 1
	return { alvo = alvo, eixo = math.floor(rng() * 3) + 1, ang = sinal * amp * entre(rng, 0.5, 1),
		inicio = agora, dur = entre(rng, T.DUR[1], T.DUR[2]), lado = rng() < 0.5 and "Right" or "Left" }
end

--- 0 ou 1: o espasmo é um degrau (sem suavizar), por isso parece quadro a quadro
function P.tiqueK(tq, agora)
	if not tq then return 0 end
	local d = agora - tq.inicio
	return (d >= 0 and d < tq.dur) and 1 or 0
end

-- ------------------------------------------------------------------ estátua ------------------------------------------------
--- agenda a próxima estátua -> { inicio, fim } (ou nil se não vai ficar parado desta vez)
function P.novaEstatua(rng, cfg, agora)
	local E = cfg.ESTATUA
	local ini = agora + entre(rng, E.INTERVALO[1], E.INTERVALO[2])
	if rng() >= E.CHANCE then return { inicio = ini, fim = ini, nada = true } end
	return { inicio = ini, fim = ini + entre(rng, E.DUR[1], E.DUR[2]) }
end
function P.imovel(est, agora) return est ~= nil and not est.nada and agora >= est.inicio and agora < est.fim end

-- ------------------------------------------------------------------ inclinar a cabeça -----------------------------------------
--- ângulo da cabeça (rad) depois de `tObs` s observando (0 = nada): sobe devagar (suave) até MAX, nunca passa
function P.inclinacao(tObs, cfg)
	local I = cfg.INCLINAR
	if not tObs or tObs <= 0 then return 0 end
	local k = math.clamp(tObs / I.TEMPO, 0, 1)
	return I.MAX * k * k * (3 - 2 * k)
end

--- ele está te observando? (perto, você dentro do cone da cabeça dele)
function P.observando(cabeca, frente, alvo, cfg)
	local d = alvo - cabeca
	local m = d.Magnitude
	if m > cfg.INCLINAR.DIST or m < 1e-3 then return false end
	return Vector3.new(d.X, 0, d.Z).Unit:Dot(Vector3.new(frente.X, 0, frente.Z).Unit) >= cfg.INCLINAR.COS
end

--- garras tamborilando: ângulo extra (rad) do dedo i (1..4) no tempo t (um dedo por vez, do mínimo ao indicador)
function P.tamborilar(t, i, cfg)
	local T = cfg.TAMBORILAR
	local fase = (t * T.VEL) % 4
	local qual = 4 - math.floor(fase)
	if qual ~= i then return 0 end
	local f = fase % 1
	return -T.AMP * math.sin(math.pi * f) -- levanta e bate
end

-- ------------------------------------------------------------------ rastejar ------------------------------------------------
function P.novoRastejo() return { ativo = false, decidido = false, inicio = 0, episodios = 0 } end

--- e = { estado, dist (studs até o alvo, ou nil), telegrafo, agachar (0..1), pegando, aparicao }
--- -> r, evento ("entrar" | "sair" | nil). Decide UMA vez por perseguição, depois do aviso da arrancada; só começa longe
--- (MIN_DIST) e levanta perto (LEVANTAR), numa porta, na pegada, numa aparição, ao sair da perseguição ou depois de MAX s.
function P.rastejar(r, e, cfg, agora, rng)
	local R = cfg.RASTEJAR
	if e.estado ~= "CHASE" then
		local saiu = r.ativo
		r.ativo, r.decidido = false, false
		return r, saiu and "sair" or nil
	end
	if not r.ativo and not r.decidido and not e.telegrafo then
		r.decidido = true
		if e.dist and e.dist >= R.MIN_DIST and not e.pegando and not e.aparicao and (e.agachar or 0) <= 0 and rng() < R.CHANCE then
			r.ativo, r.inicio = true, agora
			r.episodios += 1
			return r, "entrar"
		end
	end
	if r.ativo and ((e.dist and e.dist <= R.LEVANTAR) or agora - r.inicio >= R.MAX or (e.agachar or 0) > 0 or e.pegando or e.aparicao) then
		r.ativo = false
		return r, "sair"
	end
	return r, nil
end

-- ------------------------------------------------------------------ sussurro ------------------------------------------------
--- volume do sussurro: só perto (RAIO) e só quando ele NÃO está sendo visto; mais alto quanto mais perto
function P.sussurro(dist, visto, cfg)
	local S = cfg.SUSSURRO
	if visto or not dist or dist >= S.RAIO then return 0 end
	return S.VOL * math.clamp(1 - dist / S.RAIO, 0, 1) ^ 0.5
end

--- a câmera vê a posição? (cone COS_VISTO, sem checar parede: a parede o cliente testa)
function P.naVista(camPos, camLook, pos, cos)
	local d = pos - camPos
	if d.Magnitude < 1e-3 then return true end
	return d.Unit:Dot(camLook) >= cos
end

-- ------------------------------------------------------------------ lanterna ------------------------------------------------
--- o Sombra está no cone da lanterna? (ângulo total em graus, alcance em studs)
function P.naLanterna(origem, dir, alvo, anguloGraus, alcance)
	local d = alvo - origem
	local m = d.Magnitude
	if m > alcance or m < 1e-3 then return false end
	return d.Unit:Dot(dir.Unit) >= math.cos(math.rad(anguloGraus / 2))
end

--- multiplicador do brilho da lanterna piscando (1 = normal; cai até PISCAR em quedas curtas e irregulares)
function P.piscar(t, cfg)
	local a = math.sin(t * 37) + math.sin(t * 61 + 1.3) + math.sin(t * 13 + 0.4)
	if a > 1.2 then return cfg.LUZ.LANTERNA.PISCAR end
	if a > 0.6 then return 0.65 end
	return 1
end

-- ------------------------------------------------------------------ "ele está olhando" ------------------------------------------
--- st = { ultimo, n } (por partida); j = { escondido, reduzir, correuAte, correuDur, dist (até o Sombra) }
function P.podeObservar(j, st, agora, cfg, rng)
	local O = cfg.OLHAR
	if j.escondido or j.reduzir then return false end
	if (st.n or 0) >= O.MAX or agora - (st.ultimo or -math.huge) < O.RECARGA then return false end
	if not j.correuAte or agora - j.correuAte > O.JANELA or (j.correuDur or 0) < O.CORRIDA then return false end
	if (j.dist or 0) < O.DIST_SOMBRA then return false end
	return rng() < O.CHANCE
end

--- o poste ATRÁS do jogador (oposto ao olhar), entre DIST[1] e DIST[2] -> poste mais longe que serve, ou nil
function P.posteAtras(postes, pos, olhar, cfg)
	local O = cfg.OLHAR
	local frente = Vector3.new(olhar.X, 0, olhar.Z)
	if frente.Magnitude < 1e-3 then return nil end
	frente = frente.Unit
	local melhor, md = nil, -1
	for _, p in ipairs(postes) do
		local d = Vector3.new(p.pos.X - pos.X, 0, p.pos.Z - pos.Z)
		local m = d.Magnitude
		if m >= O.DIST[1] and m <= O.DIST[2] and d.Unit:Dot(frente) <= -O.ATRAS_COS and m > md then melhor, md = p, m end
	end
	return melhor
end

-- ------------------------------------------------------------------ luzes e sons no corpo ------------------------------------
--- especificação das luzes (o servidor monta; os testes conferem): olhos Neon + PointLight pequena, brilho das rachaduras
--- da máscara desligado (a lanterna acende no cliente), contorno frio (Highlight) e NENHUMA luz que ilumine o corpo
function P.luzes(cfg)
	local L = cfg.LUZ
	local function c3(t) return Color3.fromRGB(t[1], t[2], t[3]) end
	return {
		olhos = { Name = "LuzOlhos", Color = c3(L.OLHOS.COR), Range = L.OLHOS.ALCANCE, Brightness = L.OLHOS.BRILHO, Shadows = false },
		mascara = { Name = "LuzMascara", Color = c3(L.MASCARA.COR), Range = L.MASCARA.ALCANCE, Brightness = 0, Shadows = false },
		contorno = { Name = "Contorno", OutlineColor = c3(L.CONTORNO.COR), OutlineTransparency = L.CONTORNO.TRANSP, FillTransparency = 1 },
	}
end

--- sons 3D no corpo (nome -> id/volume/loop); o cliente cria e toca os dele (cada jogador ouve o seu)
function P.sons(cfg, ids)
	local S = cfg.SONS
	return {
		Respirar = { id = ids.respiracao_sombra, vol = S.RESPIRAR, loop = true },
		Correntes = { id = ids.correntes, vol = S.CORRENTES, loop = true },
		Sussurro = { id = ids.sussurro, vol = 0, loop = true },
		Estalo = { id = ids.estalo, vol = S.ESTALO, loop = false },
		Dedos = { id = ids.dedos, vol = S.DEDOS, loop = false },
	}
end

--- cria os sons em `parte` (ignora os sem id) -> { nome = Sound }
function P.montarSons(parte, cfg, ids)
	local out = {}
	for nome, s in pairs(P.sons(cfg, ids)) do
		if s.id and s.id ~= 0 and not parte:FindFirstChild("Som" .. nome) then
			local x = Instance.new("Sound")
			x.Name = "Som" .. nome
			x.SoundId = "rbxassetid://" .. s.id
			x.Looped, x.Volume = s.loop, s.vol
			x.RollOffMinDistance, x.RollOffMaxDistance = cfg.SONS.ROLL[1], cfg.SONS.ROLL[2]
			pcall(function() x.RollOffMode = Enum.RollOffMode.InverseTapered end)
			x.Parent = parte
			out[nome] = x
		elseif parte:FindFirstChild("Som" .. nome) then
			out[nome] = parte:FindFirstChild("Som" .. nome)
		end
	end
	return out
end

--- a cada quadro: sussurro só perto e sem ser visto (toca/para o loop e ajusta o volume) -> volume
function P.atualizarSussurro(som, dist, visto, cfg)
	if not som then return 0 end
	local v = P.sussurro(dist, visto, cfg)
	som.Volume = v
	if v > 0 and not som.IsPlaying then som:Play() elseif v <= 0 and som.IsPlaying then som:Stop() end
	return v
end

return P

-- Gente: os sobreviventes em cada aparelho (Story: LASTBUS-GENTE). O servidor manda só atributos em ReplicatedStorage.Gente.<id> (onde espera, por
-- onde anda, em que banco senta); aqui cada um ganha corpo, passo, olhar, boca e voz. Contas do corpo: Shared/GenteCorpo; do caminho:
-- Shared/GenteRegra. Nada é soldado no ônibus: a cada quadro, depois dele, as peças vão para onde o balanço da carroceria manda.
local G = { VER = { 150, 210, 260 }, MARCA = 160 }
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Corpo = require(Shared:WaitForChild("GenteCorpo"))
local Dados = require(Shared:WaitForChild("GenteDados"))
local Kit = require(Shared:WaitForChild("KitDados"))
local O = require(Shared:WaitForChild("OnibusDados"))
local Regra = require(Shared:WaitForChild("GenteRegra"))
local Sons = require(Shared:WaitForChild("Sons"))
local Textos = require(Shared:WaitForChild("Textos"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local Som = require(script.Parent:WaitForChild("Som"))
local CG = Config.GENTE
local V3, CF, sin, abs, min, max, clamp = Vector3.new, CFrame.new, math.sin, math.abs, math.min, math.max, math.clamp

-- só uma malha de olhos e uma de boca aparece por vez
local ROSTO = { Olho = true, Susto = true, Fecha = true, BocaCalma = true, BocaSorriso = true, BocaFala = true, BocaSusto = true }
local vivos = {} -- [id] = v
local partes, quadros = {}, {}
local falando = nil -- { id, ate }: quem está sentado olha para quem fala

-- quem existe e onde (o que o servidor publicou) ------------------------------------------------------------------------------------------
local function apagar(v)
	if v.m then v.m:Destroy() end
	v.m, v.partes = nil, nil
end

local function contrario(c)
	local r = {}
	for i = #c, 1, -1 do table.insert(r, { c[i][1], c[i][2], c[i][3] }) end
	return Regra.mede(r)
end

--- Copia os atributos para v. Só refaz os caminhos quando mudam.
local function copiar(v)
	local f = v.ficha
	local e = f:GetAttribute("Estado")
	if e ~= v.estado then
		v.estado, v.desde = e, os.clock()
		if e == "bordo" then v.feliz = os.clock() + 7 end
	end
	v.pos, v.giro, v.de, v.subiu = f:GetAttribute("Pos") or v.pos, math.rad(f:GetAttribute("Giro") or 0), f:GetAttribute("De") or 0, f:GetAttribute("Subiu") or 0
	v.fome, v.flagra = f:GetAttribute("Fome") == true, f:GetAttribute("Flagra") == true
	local texto = f:GetAttribute("Caminho")
	if texto ~= v.texto then v.texto, v.caminho = texto, Regra.le(texto) end
	local porta, assento = f:GetAttribute("Porta") or "T", f:GetAttribute("Assento")
	if (e == "bordo" or e == "sai") and (porta ~= v.porta or assento ~= v.assento or not v.dentro) then
		v.porta, v.assento = porta, assento
		v.dentro = Regra.porDentro(porta, assento)
		v.fora = contrario(v.dentro)
		local a = assento and O.ASSENTOS[assento]
		v.banco, v.giroBanco = a and a[2], math.rad(a and a[4] or not a and Regra.CHAO[3] or 0)
	end
end

local function ler()
	local pasta = RS:FindFirstChild("Gente")
	for _, f in ipairs(pasta and pasta:GetChildren() or {}) do
		local id = f.Name
		local v = vivos[id]
		if v and v.ficha ~= f then
			apagar(v)
			v = nil
		end
		if not v and Dados.GENTE[id] and f:GetAttribute("Estado") then
			v = { id = id, d = Dados.GENTE[id], ficha = f, fase = #id, pisca = 0, vira = CF() }
			vivos[id] = v
		end
		if v then copiar(v) end
	end
	for id, v in pairs(vivos) do
		if not v.ficha.Parent then
			apagar(v)
			vivos[id] = nil
		end
	end
end

-- corpo -----------------------------------------------------------------------------------------------------------------------------------
local function nascer(v)
	local ef = RS:FindFirstChild("Efeitos")
	local molde = ef and ef:FindFirstChild(v.d.peca)
	if not molde then return end
	local m = molde:Clone()
	m.Name = "Gente_" .. v.id
	local piv = m:GetPivot()
	v.pontos = Kit[v.d.peca].p
	v.corpo = not v.d.bicho and Corpo.novo(v.pontos, v.d.esc) or nil
	v.partes, v.rosto, v.tralha, v.rel, v.olhos, v.boca, v.escondeu, v.sombra = {}, {}, {}, {}, nil, nil, nil, nil
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			local nome = string.match(p.Name, "^(%w-)__") or p.Name
			local rosto = ROSTO[nome] == true
			if rosto then v.rosto[nome] = p end
			local leva = string.match(nome, "^Tralha(%w+)$")
			if leva then table.insert(v.tralha, p) end
			table.insert(v.partes, { p = p, peca = rosto and "Cabeca" or leva or nome, resto = piv:ToObjectSpace(p.CFrame), rosto = rosto })
		end
	end
	v.m = m
end

local function cara(v, olhos, boca)
	if v.olhos == olhos and v.boca == boca then return end
	v.olhos, v.boca = olhos, boca
	for nome, p in pairs(v.rosto) do p.Transparency = (nome == olhos or nome == boca) and 0 or 1 end
end

-- onde está agora: noÔnibus, x, y, z, giro, velocidade do passo, sentado, festa -------------------------------------------------------------------
local function onde(v, t)
	local e = v.estado
	if e == "segue" and v.caminho then
		local x, y, z, g, chegou = Regra.em(v.caminho, (t - v.de) * CG.ANDA)
		return false, x, y, z, g, chegou and 0 or CG.ANDA
	end
	if e == "bordo" and v.dentro then
		local d = (t - v.subiu) * CG.SOBE
		local x, y, z, g, chegou = Regra.em(v.dentro, d)
		if chegou or v.banco and d > v.dentro.comp - 1 then return true, x, y, z, v.giroBanco, chegou and 0 or CG.SOBE, true end
		return true, x, y, z, g, CG.SOBE, false
	end
	if e == "sai" and v.dentro then -- no abrigo: levanta, desce e vai até o lugar dele
		local d = (t - v.de) * CG.SOBE
		if d < 0 then
			local p = v.dentro[#v.dentro]
			return true, p[1], p[2], p[3], v.giroBanco, 0, true
		end
		if d < v.fora.comp or not v.caminho then
			local x, y, z, g = Regra.em(v.fora, d)
			return true, x, y, z, g, CG.SOBE, false
		end
		local x, y, z, g, chegou = Regra.em(v.caminho, (d - v.fora.comp) / CG.SOBE * CG.ANDA)
		return false, x, y, z, chegou and v.giro or g, chegou and 0 or CG.ANDA, false, chegou
	end
	return false, v.pos.X, v.pos.Y, v.pos.Z, v.giro, 0
end

--- Posição no mundo (os pés), sem depender do desenho.
function G.lugar(id)
	local v = vivos[id]
	if not v or not v.pos then return nil end
	local bus, x, y, z = onde(v, N.agora())
	if not bus then return V3(x, y, z) end
	local b = N.onibus()
	return b and (b.carroceria.CFrame * CF(x, y - O.CENTRO_Y, z)).Position or nil
end

-- olhar --------------------------------------------------------------------------------------------------------------------------------------
--- Para onde a pessoa olha (5 vezes por segundo): quem fala, quem chegou perto, o ônibus que vem vindo.
local function mirar(v, agora)
	v.alvo, v.perto = nil, nil
	local aqui = v.base and v.base.Position
	if not aqui or v.estado == "segue" then return end
	if v.comigo and N.painel == "conversa" then
		local _, h = N.corpo()
		v.alvo, v.perto = h and h.Position + V3(0, 1.5, 0), h and h.Position
		return
	end
	if falando and falando.id ~= v.id and falando.ate > agora then
		local q = vivos[falando.id]
		if q and q.estado == v.estado and q.base and (q.base.Position - aqui).Magnitude < 24 then
			v.alvo = q.base.Position + V3(0, 4, 0)
			return
		end
	end
	local melhor = v.estado == "espera" and 17 or 8
	for _, plr in ipairs(Players:GetPlayers()) do
		local _, h = N.corpo(plr)
		if h and not plr:GetAttribute("Perdido") then
			local d = (h.Position - aqui).Magnitude
			if d < melhor then melhor, v.alvo, v.perto = d, h.Position + V3(0, 1.5, 0), h.Position end
		end
	end
	if not v.alvo and v.estado == "espera" then
		local b = N.onibus()
		if b and (b.chassi.Position - aqui).Magnitude < 170 then v.alvo = b.chassi.Position end
	end
end

--- O braço levantado é para ser visto de longe: chama quem passa, descansa e chama de novo.
local function chamando(v, t, vento)
	if v.estado ~= "espera" or v.perto or v.d.bicho or vento > 0.5 or not v.alvo then return false end
	return (t + v.fase * 0.9) % 5.2 < 2.9
end

local function volta(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function camada(giros, sobre, k)
	for n, x in pairs(sobre) do giros[n] = (giros[n] or CF()):Lerp(x, k) end
end
local function chega(atual, alvo, passo) return atual < alvo and min(alvo, atual + passo) or max(alvo, atual - passo) end

--- Refaz a pose: v.rel = onde cada malha fica em relação aos pés.
local function posar(v, dt, t, agora, vel, senta, festa, y)
	local fala = agora < (v.falaAte or 0)
	local vento = N.T.ativa and N.T.vento or 0
	local medo = vento > (v.noOnibus and 0.8 or 0.5) and not festa
	local r, sobe
	if v.d.bicho then
		local jeito = vel > 0 and "anda" or senta and "deita" or "pe"
		local novo = Corpo.cachorro(v.pontos, jeito, { t = t, v = vel, fase = v.fase, feliz = festa or v.perto ~= nil or agora < (v.feliz or 0), late = fala })
		if jeito ~= v.jeito then v.jeito, v.antes, v.troca = jeito, v.ultimo, agora end
		v.ultimo = novo
		local k = v.antes and (agora - v.troca) / 0.35 or 1
		if k < 1 then
			local a = v.antes
			novo = {}
			for n, x in pairs(v.ultimo) do novo[n] = a[n] and a[n]:Lerp(x, k) or x end
		end
		r, sobe = novo, 0
	else
		local c = v.corpo
		v.wSenta = chega(v.wSenta or (senta and 1 or 0), senta and 1 or 0, dt / 0.32)
		v.wAnda = chega(v.wAnda or 0, vel > 0 and 1 or 0, dt / 0.22)
		v.wAcena = chega(v.wAcena or 0, (festa or chamando(v, t, vento)) and 1 or 0, dt / 0.25)
		v.wFala = chega(v.wFala or 0, fala and vel == 0 and not festa and 1 or 0, dt / 0.25)
		v.wMedo = chega(v.wMedo or 0, medo and vel == 0 and not senta and 1 or 0, dt / 0.4)
		if vel > 0 then v.velPasso = vel end
		local pulo = 0
		local giros = v.wSenta < 1 and Corpo.parado(v.id, t) or nil
		if giros and v.wAnda > 0 then
			local a, s = Corpo.anda(c, v.fase, v.velPasso or CG.ANDA)
			giros, pulo = Corpo.mistura(giros, a, v.wAnda), s * v.wAnda
		end
		if v.wSenta > 0 then
			local s = Corpo.sentado(t + v.fase)
			giros = giros and Corpo.mistura(giros, s, v.wSenta) or s
		end
		if v.wAcena > 0 then
			if festa then giros = Corpo.mistura(giros, Corpo.comemora(t + v.fase), v.wAcena) else camada(giros, Corpo.acena(t), v.wAcena) end
		end
		if v.wFala > 0 then camada(giros, Corpo.fala(t, v.id), v.wFala * (senta and 0.75 or 1)) end
		if v.wMedo > 0 then giros = Corpo.mistura(giros, Corpo.medo(t), v.wMedo) end
		local quer = CF()
		if v.alvo and v.base and vel == 0 and v.wMedo < 0.5 then quer = Corpo.olha(c, (v.base * CF(0, v.alto or 0, 0)):PointToObjectSpace(v.alvo)) or quer end
		v.vira = v.vira:Lerp(quer, min(1, dt * 7))
		giros.Neck = (giros.Neck or CF()) * v.vira
		r = Corpo.quadros(c, giros)
		sobe = pulo - Corpo.sola(c, r)
		if v.wSenta > 0 then sobe = sobe + (Corpo.noBanco(c, v.banco or O.PISO) - y - sobe) * v.wSenta end
		-- o rosto
		if agora > v.pisca + 0.12 then v.pisca = agora + 2.6 + 2.8 * abs(sin(agora * 7.3 + v.fase)) end
		local boca = medo and "BocaSusto" or (agora < (v.feliz or 0) or festa or v.perto and v.estado == "espera") and "BocaSorriso" or "BocaCalma"
		if fala and sin(agora * 23 + v.fase) + sin(agora * 14.3) > -0.25 then boca = "BocaFala" end
		cara(v, agora > v.pisca and "Fecha" or medo and "Susto" or "Olho", boca)
	end
	v.alto = sobe
	local alto = CF(0, sobe, 0)
	for i, q in ipairs(v.partes) do v.rel[i] = alto * r[q.peca] * q.resto end
end

-- desenho -------------------------------------------------------------------------------------------------------------------------------------
local function desenhar(v, dt, t, agora, cam, n)
	local bus, x, y, z, giro, vel, senta, festa = onde(v, t)
	local b = N.onibus()
	if bus and not b then return n end
	local raiz = bus and b.carroceria.CFrame * CF(0, -O.CENTRO_Y, 0) or nil
	if v.noOnibus ~= bus then -- subiu ou desceu: o giro passa a contar da frente do ônibus (ou do mapa)
		if v.g and b then
			local f = b.carroceria.CFrame.LookVector
			v.g = v.g + math.atan2(-f.X, -f.Z) * (bus and -1 or 1)
		end
		v.noOnibus = bus
	end
	-- parado na rua, vira o corpo para quem chegou perto
	local virando = 0
	if v.estado == "espera" and v.perto then
		local quer = math.atan2(x - v.perto.X, z - v.perto.Z)
		giro = giro + clamp(volta(quer - giro), -1.25, 1.25)
	end
	v.g = v.g or giro
	local falta = volta(giro - v.g)
	local passo = (vel > 0 and 9 or 2.6) * dt
	v.g = v.g + clamp(falta, -passo, passo)
	if vel == 0 and not senta and abs(falta) > 0.12 then virando = 1.6 end
	v.fase = v.fase + (vel > 0 and vel or virando) * dt * (v.corpo and Corpo.passada(v.corpo, vel > 0 and vel or virando) or 1.7)
	local base = (raiz or CF()) * CF(x, y, z) * CFrame.Angles(0, v.g, 0)
	v.base = base
	local d = (base.Position - cam.Position).Magnitude
	local q = N.qualidade()
	if d > G.VER[q] then
		if v.m.Parent then v.m.Parent = nil end
		return n
	end
	-- sombra só na rua e fora da qualidade leve; mala e mochila não sentam junto
	local sombra = q > 1 and not bus
	if v.sombra ~= sombra then
		v.sombra = sombra
		for _, k in ipairs(v.partes) do if not k.rosto then k.p.CastShadow = sombra end end
	end
	local esconde = senta == true
	if v.escondeu ~= esconde then
		v.escondeu = esconde
		for _, p in ipairs(v.tralha) do p.Transparency = esconde and 1 or 0 end
	end
	-- a pose é a parte cara: de longe, atrás da câmera ou no celular ela é refeita menos vezes; a posição acompanha sempre
	v.tempo = (v.tempo or 1) + dt
	local atras = (base.Position + V3(0, 3, 0) - cam.Position):Dot(cam.LookVector) < -4
	local espera = atras and 0.25 or d > 110 and 0.1 or d > 45 and 0.05 or q == 1 and 0.045 or q == 2 and 0.03 or 0
	local refez = v.tempo >= espera or #v.rel == 0
	if refez then
		posar(v, v.tempo, t, agora, vel > 0 and vel or virando, senta == true, festa == true, y)
		v.tempo = 0
	end
	if refez or bus or vel > 0 or virando > 0 then
		for i, k in ipairs(v.partes) do
			n = n + 1
			partes[n], quadros[n] = k.p, base * v.rel[i]
		end
	end
	if not v.m.Parent then v.m.Parent = workspace end
	return n
end

--- Quem se abrigou na parada some aos poucos.
local function sumindo(v, agora)
	local k = (agora - v.desde) / 0.6
	if k >= 1 then return apagar(v) end
	for _, q in ipairs(v.partes) do
		if q.p.Transparency < 1 then q.p.Transparency = max(q.p.Transparency, k) end
	end
end

-- voz ------------------------------------------------------------------------------------------------------------------------------------------
--- Uma frase inventada na voz da pessoa (o texto de verdade está no balão), ou o latido.
local function voz(v, agora)
	if agora < (v.proxVoz or 0) or agora > (v.vozAte or 0) then return end
	local cab, p = G.cabeca(v.id), G.lugar(v.id) -- preso na cabeça, o som viaja com o ônibus
	if not p then return end
	if v.d.bicho then
		v.proxVoz = 1e9
		Som.tocar(v.avisa and "latidos" or "latido", { pai = cab, pos = not cab and p or nil, vel = v.d.voz, sempre = v.avisa })
		return
	end
	local nome = v.d.voz > 1.05 and "conversa_b" or "conversa_a"
	local l = Sons[nome] and Sons[nome].trechos
	if not l then return end
	v.frase = ((v.frase or #v.id) + 1 + math.floor(agora * 10) % (#l - 1)) % #l + 1
	local vel = v.d.voz * (0.97 + 0.06 * abs(sin(agora * 3.1)))
	v.proxVoz = agora + (l[v.frase][2] - l[v.frase][1]) / vel + 0.1
	Som.tocar(nome, { pai = cab, pos = not cab and p or nil, vel = vel, trecho = v.frase, vol = v.noOnibus and 0.8 or 1 })
end

--- Alguém falou: mexe a boca e as mãos e solta a voz. alerta = aviso de perigo (o cachorro late mais). -> segundos que a frase fica no ar, ou nil
function G.falou(id, texto, alerta)
	local v = vivos[id]
	if not v then return nil end
	local agora = os.clock()
	local s = clamp(#texto * 0.06, 2.2, 7.5)
	v.falaAte, v.vozAte, v.proxVoz, v.conhecido, v.avisa = agora + s * 0.72, agora + s * 0.62, agora, true, alerta == true
	falando = { id = id, ate = v.falaAte }
	return s
end
--- Um sorriso (subiu, ganhou carinho, reencontrou alguém).
function G.sorri(id, s)
	local v = vivos[id]
	if v then v.feliz = os.clock() + (s or 5) end
end
--- Este jogador abriu (ou fechou) a conversa com alguém.
function G.converso(id)
	for k, v in pairs(vivos) do v.comigo = k == id end
end

-- para a tela ------------------------------------------------------------------------------------------------------------------------------------
function G.de(id) return vivos[id] end
--- Nome de agora (o cabo muda depois que confessa). -> ficha de GenteRegra
function G.ficha(id)
	local v = vivos[id]
	return Regra.ficha(id, v ~= nil and v.flagra)
end
--- Onde vai o balão: a peça da cabeça, ou nil se a pessoa não está desenhada.
function G.cabeca(id)
	local v = vivos[id]
	if not v or not v.m or not v.m.Parent then return nil end
	for _, q in ipairs(v.partes) do if q.peca == "Cabeca" and not q.rosto then return q.p end end
	return nil
end
--- Quem viaja no ônibus, na ordem fixa.
function G.aBordo()
	local r = {}
	for _, id in ipairs(Dados.ORDEM) do
		if vivos[id] and vivos[id].estado == "bordo" then table.insert(r, vivos[id]) end
	end
	return r
end
--- Quem espera carona e o esconderijo do Genival: { nome, pos, texto, icone, id }
function G.marcas()
	local r = {}
	for id, v in pairs(vivos) do
		if v.estado == "espera" and v.pos then
			local texto = v.conhecido and Textos.maiusculo(G.ficha(id).nome) or v.d.bicho and "UM CACHORRO" or "ALGUÉM ACENANDO"
			table.insert(r, { nome = "Gente_" .. id, id = id, pos = v.pos, texto = texto, icone = "pessoa" })
		end
	end
	local e = RS:FindFirstChild("Gente") and RS.Gente:GetAttribute("Escondido")
	if e then table.insert(r, { nome = "Escondido", pos = e, texto = "ESCONDERIJO", icone = "busca" }) end
	return r
end
--- Distância de quem está andando logo na frente do ônibus (o piloto automático freia). Quem só espera na calçada não conta.
function G.frente(cf, sinal, de, ate)
	local perto
	local t = N.agora()
	for _, v in pairs(vivos) do
		if v.estado == "segue" and v.caminho then
			local _, x, _, z = onde(v, t)
			local l = cf:PointToObjectSpace(V3(x, cf.Position.Y, z))
			local k = l.Z * sinal
			if abs(l.X) < 7.4 and k > de and k < min(ate, 60) and k < (perto or 1e9) then perto = k end
		end
	end
	return perto
end

-- ciclo ------------------------------------------------------------------------------------------------------------------------------------------
local lento = 1
--- Uma vez por quadro, depois do ônibus.
function G.passo(dt)
	local agora = os.clock()
	lento = lento + dt
	local vez = lento > 0.18
	if vez then
		lento = 0
		ler()
	end
	if next(vivos) == nil then return end
	local cam, t, n = workspace.CurrentCamera.CFrame, N.agora(), 0
	local nasceu = false
	for _, v in pairs(vivos) do
		if v.estado == "fora" then
			if v.m then sumindo(v, agora) end
		else
			if not v.m and not nasceu and v.pos then -- um por quadro
				local p = G.lugar(v.id)
				if p and (p - cam.Position).Magnitude < G.VER[N.qualidade()] + 30 then
					nasceu = true
					nascer(v)
				end
			end
			if v.m then
				if vez then mirar(v, agora) end
				n = desenhar(v, dt, t, agora, cam, n)
			end
		end
		voz(v, agora)
	end
	for i = n + 1, #partes do partes[i], quadros[i] = nil, nil end
	if n > 0 then workspace:BulkMoveTo(partes, quadros, Enum.BulkMoveMode.FireCFrameChanged) end
end

--- Partida nova: outra gente.
function G.zerar()
	for _, v in pairs(vivos) do apagar(v) end
	vivos, lento, falando = {}, 1, nil
end
G._vivos = function() return vivos end

return G

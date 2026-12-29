-- Lobby: o servidor público (Story: FACELESS-SISTEMAS). O hall dos elevadores (Shared/LobbyDados) já construído ganha vida: cada cabine é uma
-- sala de 1 a 4 (regras puras em Shared/Salas). Quem pisa dentro entra; quem sai andando ou pelo botão sai; no fim da contagem a grade
-- fecha e o grupo desce junto para um servidor reservado (Modules/Viagem). O que os clientes mostram está em atributos, então quem chega
-- depois vê certo: ReplicatedStorage.Elevadores.<i> (Salas.resumo) e Player.Elevador. O cliente só pede; tudo é conferido aqui.
local Lobby = {}
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Config = require(Shared.Config)
local Salas = require(Shared.Salas)
local Capitulos = require(Shared.Capitulos)
local Dados = require(Shared.LobbyDados)
local Acab = require(Shared.Acabamentos)
local LojaRegra = require(Shared.LojaRegra)
local Modelos = require(script.Parent.Modelos)
local Prompts = require(script.Parent.Prompts)
local CS, CL = Config.SALAS, Config.LOBBY

local function real(plr) return typeof(plr) == "Instance" end
local function hrp(plr) return plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") end

local function bloco(nome, tam, cf, pai)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Parent = nome, tam, cf, pai
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	return p
end
--- quadro luminoso em cima da porta: vidro preto com moldura de latão; o cliente escreve nele (tag Indicador, atributo Elevador)
local function indicador(i, cf, pai)
	local m = Instance.new("Model")
	m.Name = "Indicador" .. i
	local vidro = bloco("Vidro", Vector3.new(6.4, 2.3, 0.14), cf, m)
	vidro.Color, vidro.Material = Color3.fromRGB(16, 13, 11), Enum.Material.Glass
	vidro:SetAttribute("Elevador", i)
	CollectionService:AddTag(vidro, "Indicador")
	for _, d in ipairs({ { 0, 1.25, 6.8, 0.2 }, { 0, -1.25, 6.8, 0.2 }, { -3.3, 0, 0.2, 2.3 }, { 3.3, 0, 0.2, 2.3 } }) do
		Acab.vestir(bloco("Moldura", Vector3.new(d[3], d[4], 0.26), cf * CFrame.new(d[1], d[2], 0), m), "latao")
	end
	m.Parent = pai
	return m
end

--- ctx = o do Boot, com ctx.H (alça do Hotel), Portas, Luzes, Dados, viagem, remotos. ctx.amigos(plr, uid) é trocável nos testes
function Lobby.criar(ctx)
	local H = ctx.H
	local S = { salas = {}, salaDe = {}, diag = { viagens = 0, falhas = 0, pedidos = 0, recusados = 0 }, enviados = {} }
	local REGRAS = Salas.regras(Config, Capitulos)
	local limite, saiuEm, amizade = {}, {}, {}
	local perguntar = ctx.amigos or function(plr, uid) return plr:IsFriendsWithAsync(uid) end

	function S.enviar(plr, ev)
		S.enviados[plr] = ev -- testes e smoke leem daqui
		if real(plr) then ctx.remotos.Evento:FireClient(plr, ev) end
	end
	local function aviso(plr, chave) S.enviar(plr, { tipo = "aviso", chave = chave }) end
	local function todos(ev) for _, p in ipairs(ctx.jogadores()) do S.enviar(p, ev) end end

	-- elevadores ---------------------------------------------------------------------------------------------------------------
	local pasta = RS:FindFirstChild("Elevadores") or Instance.new("Folder")
	pasta.Name = "Elevadores"
	for i, c in ipairs(Dados.ELEVADORES) do
		local estado = pasta:FindFirstChild(tostring(i)) or Instance.new("Configuration")
		estado.Name, estado.Parent = tostring(i), pasta
		local vao = H.planta.vaoPorId["el" .. i]
		S.salas[i] = { s = Salas.nova(i, REGRAS), estado = estado, cabine = H.itens["cabine" .. i].modelo, moldura = H.molduras["el" .. i], grade = H.grades["el" .. i],
			centro = Vector3.new(c, 0, -5), saida = CFrame.new(c, 3.2, vao.pos + 5.5) * CFrame.Angles(0, math.pi, 0), aberta = nil }
		local placa = H.itens["placa_el" .. i]
		if placa then indicador(i, placa.modelo:GetPivot() * CFrame.new(0, 2.15, -0.1), H.salas.hall) end
	end
	pasta.Parent = RS
	ctx.Luzes.ligar("terreo", true)
	ctx.Luzes.ligar("elevador", true)
	if H.itens.tv then H.itens.tv.modelo:SetAttribute("Ligada", true) end

	local function gradeMexe(sala, aberta)
		if sala.aberta == aberta then return end
		local primeira = sala.aberta == nil
		sala.aberta = aberta
		Modelos.mover(sala.cabine, "GradeFrente", aberta and 1 or 0, CL.GRADE_S)
		sala.grade.CanCollide = not aberta
		if not primeira then todos({ tipo = "elevador", fase = aberta and "abriu" or "fecha", pos = sala.grade.Position }) end
	end
	--- atributos do elevador (só o que mudou) e o ponteiro em cima da porta, que anda junto com a contagem
	local function publicar(sala)
		local s, agora = sala.s, ctx.agora()
		for k, v in pairs(Salas.resumo(s, CS)) do if sala.estado:GetAttribute(k) ~= v then sala.estado:SetAttribute(k, v) end end
		local fim = s.fim or 0
		if sala.fim ~= fim or sala.fase ~= s.estado then
			sala.fim, sala.fase = fim, s.estado
			if s.estado == "CONTANDO" then Modelos.mover(sala.moldura, "Ponteiro", 1, math.max(0.3, fim - agora)) elseif s.estado == "ABERTA" then Modelos.mover(sala.moldura, "Ponteiro", 0, 0.9) end
		end
	end

	local function dentro(sala, pos, folga)
		local d = pos - sala.centro
		return math.abs(d.X) <= CL.CABINE[1] + folga * 0.3 and math.abs(d.Z) <= CL.CABINE[2] + folga and d.Y > -1 and d.Y < 11
	end
	local function porFora(plr, sala) if plr.Character then plr.Character:PivotTo(sala.saida) end end

	-- entrar e sair das salas --------------------------------------------------------------------------------------------------
	--- true | false | nil (ainda perguntando ao Roblox; a resposta vale AMIZADE_S segundos)
	local function saoAmigos(plr, lider, agora)
		local a, b = math.min(plr.UserId, lider), math.max(plr.UserId, lider)
		local k = string.format("%.0f:%.0f", a, b)
		local v = amizade[k]
		if not v or (v.ate and agora > v.ate) then
			v = {}
			amizade[k] = v
			ctx.spawn(function()
				local ok, r = pcall(perguntar, plr, lider)
				v.sim, v.ate = ok and r == true, ctx.agora() + (ok and CL.AMIZADE_S or 3)
			end)
		end
		return v.sim
	end
	function S.juntar(plr, sala)
		local s, agora = sala.s, ctx.agora()
		if S.salaDe[plr.UserId] then return false, "ja" end
		if (saiuEm[plr.UserId] or -1e9) + CS.REENTRAR > agora then return false, "espera" end
		local amigo = nil
		if s.amigos and s.estado == "CONTANDO" and not Salas.cheia(s, CS) then
			amigo = saoAmigos(plr, Salas.lider(s), agora)
			if amigo == nil then return false, "espera" end
		end
		local ok, motivo = Salas.entrar(s, plr.UserId, agora, CS, amigo)
		if ok then
			S.salaDe[plr.UserId] = sala
			sala.destino = nil -- gente nova: servidor novo
			if real(plr) then plr:SetAttribute("Elevador", s.id) end
			publicar(sala)
		end
		return ok, motivo
	end
	--- forcado = saiu do servidor; porBotao = põe o jogador do lado de fora
	function S.deixar(plr, forcado, porBotao)
		local sala = S.salaDe[plr.UserId]
		if not sala then return false, "fora" end
		local ok, motivo = Salas.sair(sala.s, plr.UserId, forcado)
		if not ok then return false, motivo end
		S.salaDe[plr.UserId] = nil
		saiuEm[plr.UserId] = ctx.agora()
		if real(plr) and not forcado then plr:SetAttribute("Elevador", nil) end
		if porBotao then porFora(plr, sala) end
		publicar(sala)
		return true
	end

	-- viagem -------------------------------------------------------------------------------------------------------------------
	local function falhou(sala, motivo)
		S.diag.falhas = S.diag.falhas + 1
		warn("[Lobby] a descida do elevador " .. sala.s.id .. " falhou: " .. tostring(motivo))
		if #sala.s.ids >= (sala.levou or 0) then sala.destino = nil end -- ninguém chegou lá: na próxima, servidor novo
		for _, uid in ipairs(sala.s.ids) do
			local p = ctx.porId(uid)
			if p then S.enviar(p, { tipo = "viagem_falhou" }) end
		end
		gradeMexe(sala, true)
		publicar(sala)
	end
	local function descer(sala, ids)
		local s, viagem = sala.s, sala.s.viagens
		S.diag.viagens = S.diag.viagens + 1
		sala.levou = #ids
		gradeMexe(sala, false)
		for _, uid in ipairs(ids) do
			local p = ctx.porId(uid)
			if p then S.enviar(p, { tipo = "viagem", elevador = s.id, dur = CL.GRADE_S }) end
		end
		ctx.agendar(CL.GRADE_S, function()
			if s.estado ~= "TELEPORTANDO" or s.viagens ~= viagem then return end
			local plrs = {}
			for _, uid in ipairs(s.ids) do table.insert(plrs, ctx.porId(uid)) end
			local ok, err, destino = ctx.viagem.paraPartida(plrs, Salas.dados(s, ids), sala.destino)
			sala.destino = destino
			if not ok and s.viagens == viagem and Salas.falhou(s, ctx.agora(), CS) then falhou(sala, err) end
		end)
	end
	--- o Roblox desistiu de levar este jogador (depois das tentativas de Viagem)
	function S.viagemFalhou(plr, motivo)
		local sala = S.salaDe[plr.UserId]
		if sala and Salas.falhou(sala.s, ctx.agora(), CS) then falhou(sala, motivo) end
	end

	-- jogadores ----------------------------------------------------------------------------------------------------------------
	function S.entrar(plr)
		if real(plr) then
			plr:SetAttribute("Estado", "lobby")
			local ok, jd = pcall(function() return plr:GetJoinData() end)
			local d = ok and jd and jd.TeleportData
			if type(d) == "table" and d.de == "partida" then plr:SetAttribute("Voltou", true) end -- volta da partida: sem o menu de entrada
		end
		ctx.spawn(function()
			ctx.Dados.carregar(plr)
			S.enviar(plr, { tipo = "config", config = ctx.Dados.de(plr).config })
		end)
		return true
	end
	function S.personagem(plr)
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed = CL.ANDAR end
	end
	function S.sair(plr)
		S.deixar(plr, true)
		limite[plr], saiuEm[plr.UserId], S.enviados[plr] = nil, nil, nil
		ctx.spawn(function() ctx.Dados.sair(plr) end)
	end

	-- pedidos dos clientes -----------------------------------------------------------------------------------------------------
	local AVISO = { cheia = "sala_cheia", travada = "sala_travada", so_amigos = "so_amigos", fechado = "capitulo_fechado", lider = "so_lider" }
	local function escolher(plr, campo, v)
		local sala = S.salaDe[plr.UserId]
		if not sala then return false end
		local ok, motivo = Salas.mudar(sala.s, plr.UserId, campo, v, ctx.agora(), CS)
		if ok then publicar(sala) elseif AVISO[motivo] then aviso(plr, AVISO[motivo]) end
		return ok
	end
	local ACOES = {
		sala_sair = function(plr)
			local ok, motivo = S.deixar(plr, false, true)
			if not ok and motivo == "travada" then aviso(plr, "sala_travada") end
			return ok
		end,
		sala_ja = function(plr)
			local sala = S.salaDe[plr.UserId]
			local ok = sala ~= nil and Salas.apressar(sala.s, plr.UserId, ctx.agora(), CS)
			if ok then publicar(sala) end
			return ok
		end,
		sala_cap = function(plr, v) return escolher(plr, "cap", v) end,
		sala_dif = function(plr, v) return escolher(plr, "dif", v) end,
		sala_amigos = function(plr, v) return escolher(plr, "amigos", v) end,
		config = function(plr, v) return ctx.Dados.configurar(plr, v) end,
		estado = function() return true end,
	}
	--- pedido do cliente (remoto Acao) -> aceito?
	function S.acao(plr, nome, v)
		S.diag.pedidos = S.diag.pedidos + 1
		local agora = ctx.agora()
		local l = limite[plr] or { t = agora, n = 0 }
		if agora - l.t > 1 then l.t, l.n = agora, 0 end
		l.n = l.n + 1
		limite[plr] = l
		if type(nome) ~= "string" or not ACOES[nome] or l.n > CS.LIMITE_ACOES or not ACOES[nome](plr, v) then
			S.diag.recusados = S.diag.recusados + 1
			return false
		end
		return true
	end

	--- 10 Hz: quem está em cada cabine, contagens e viagens
	function S.passo()
		local agora = ctx.agora()
		for _, plr in ipairs(ctx.jogadores()) do
			local h = hrp(plr)
			if h and h.Position.Y < Config.JOGADOR.FUNDO then -- atravessou um piso que ainda não tinha chegado ao aparelho
				plr.Character:PivotTo(CFrame.new(ctx.nascer(H.planta)))
				h.AssemblyLinearVelocity = Vector3.new()
			end
			local atual = S.salaDe[plr.UserId]
			if h and atual then
				if atual.s.estado ~= "TELEPORTANDO" and not dentro(atual, h.Position, CL.FOLGA) then S.deixar(plr) end -- saiu andando
			elseif h then
				for _, sala in ipairs(S.salas) do
					if dentro(sala, h.Position, 0) then
						local ok, motivo = S.juntar(plr, sala)
						if not ok and AVISO[motivo] then
							porFora(plr, sala)
							aviso(plr, AVISO[motivo])
						end
						break
					end
				end
			end
		end
		for _, sala in ipairs(S.salas) do
			for _, ev in ipairs(Salas.passo(sala.s, agora, CS)) do
				if ev.tipo == "teleportar" then
					descer(sala, ev.ids)
				elseif ev.tipo == "falhou" then
					falhou(sala, "a trava venceu")
				elseif ev.tipo == "liberou" then
					sala.destino, sala.levou = nil, nil
				end
			end
			gradeMexe(sala, sala.s.estado ~= "TELEPORTANDO")
			publicar(sala)
		end
	end

	-- o hall ---------------------------------------------------------------------------------------------------------------------
	local function em(id) local it = H.itens[id] return it and it.modelo:GetPivot() end
	if em("livro") then
		Prompts.criar(Prompts.ancora(em("livro") * CFrame.new(0, 0.3, 0), H.salas.hall, "LivroPrompt"), { acao = "ler", objeto = "livro_hospedes", dist = 7, fn = function(plr) S.enviar(plr, { tipo = "arquivo" }) end })
	end
	if em("achados") and LojaRegra.vende(ctx.produtos, Config.LOJA) then -- a loja, no balcão: sem nada à venda o balcão é só enfeite
		Prompts.criar(Prompts.ancora(em("achados") * CFrame.new(0, 0.7, 0), H.salas.hall, "AchadosPrompt"), { acao = "ver", objeto = "achados", dist = 8, fn = function(plr) S.enviar(plr, { tipo = "loja_abrir" }) end })
	end
	if em("sino") then
		local ultimo = -1e9
		Prompts.criar(Prompts.ancora(em("sino") * CFrame.new(0, 0.4, 0), H.salas.hall, "SinoPrompt"), { acao = "tocar", objeto = "sino", dist = 7, fn = function()
			if ctx.agora() - ultimo < 1.2 then return end
			ultimo = ctx.agora()
			todos({ tipo = "som3d", som = "sino_balcao", pos = em("sino").Position })
		end })
	end
	for _, e in ipairs(ctx.Portas.lista) do -- portas do hall: só a maçaneta que não gira
		e.prompt.Triggered:Connect(function(plr)
			aviso(plr, "tranca_" .. e.tranca)
			S.enviar(plr, { tipo = "som3d", som = "trancada", pos = e.centro + Vector3.new(0, 4, 0), alcance = 26 })
		end)
	end
	for _, sala in ipairs(S.salas) do
		gradeMexe(sala, true)
		publicar(sala)
	end
	return S
end

return Lobby

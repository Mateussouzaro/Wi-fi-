-- Terminal: o lobby (Story: LASTBUS-SALAS). Monta o terminal rodoviário; cada ônibus parado é uma sala: quem entra nele senta no fundão com a
-- turma, e a partida leva todos para um servidor só deles. Regras das salas: Shared/SalasRegra. O que todos veem fica em ReplicatedStorage.Salas.SalaN (atributos).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C = require(Shared.Config).SALAS
local Regra = require(Shared.SalasRegra)
local Textos = require(Shared.Textos)
local OnibusDados = require(Shared.OnibusDados)
local Pose = require(Shared.Pose)
local M = script.Parent
local Kit, Relogio, Interacoes, Salvamento = require(M.Kit), require(M.Relogio), require(M.Interacoes), require(M.Salvamento)
local Codigos, Teleporte = require(M.Codigos), require(M.Teleporte)

local T = { salas = {}, lista = {}, prontas = false }
T.evento = nil -- function(plr ou nil, tabela)
T.teleporte = nil -- Teleporte.criar()
T.aquiMesmo = nil -- function(trajeto): sem teleporte (Studio), este servidor vira a partida
T.amigo = function(plr, uid) return plr:IsFriendsWithAsync(uid) end
T.sorte = function() return math.random() end

local agora = Relogio.servidor
local chao, quadro, plataformas = nil, nil, {} -- quadro = onde fica o painel grande de partidas; plataformas[k] = { base, onibus, volta, painel (CFrames), ponto (Part), def }
local pasta, mostrador, conexoes = nil, nil, {}

-- cenário --------------------------------------------------------------------------------------------------------------
local FIXAS = { "onibus_casco", "onibus_dentro", "onibus_bancos", "onibus_cabine", "onibus_bancos_sala" }

--- Um ônibus parado na plataforma k: cada peça é filha direta do trecho, com atributo Sala (o cliente anima as que têm o mesmo número).
local function onibus(k, cf, pai)
	local function peca(chave, x, y, z, giro)
		local m = Kit.poe(chave, cf * CFrame.new(x, y, z) * CFrame.Angles(0, giro, 0), pai)
		if m then m:SetAttribute("Sala", k) end
	end
	for _, c in ipairs(FIXAS) do peca(c, 0, 0, 0, 0) end
	for _, r in pairs(OnibusDados.RODAS) do peca("onibus_roda", r[1], OnibusDados.RAIO_RODA, r[2], r[1] < 0 and math.pi or 0) end
	for porta, p in pairs(OnibusDados.PORTAS) do
		for i = 0, 1 do peca(porta == "F" and "onibus_porta_1" or "onibus_porta_2", 6.1, 0, p.z0 + 0.05 + p.folha * i, 0) end
	end
	local V = OnibusDados.VOLANTE
	peca("onibus_volante", V[1], V[2], V[3], 0)
end

local function monta()
	local Dados = require(M.Parent:WaitForChild("Mapas"):WaitForChild("Terminal"))
	pasta = Instance.new("Folder")
	pasta.Name = "Mapa"
	local f = Instance.new("Folder")
	f.Name = "Trecho0"
	for _, t in pairs(Dados.trechos) do
		for _, q in ipairs(t.p) do
			local chave = Dados.CHAVES[q[1]]
			local cf = CFrame.new(q[2], q[3], q[4]) * CFrame.Angles(0, math.rad(q[5]), 0)
			local m = Kit.poe(chave, cf, f)
			local k = m and tonumber(string.match(q[6] or "", "^baia(%d+)$"))
			if chave == "term_saguao" then chao = cf end
			if chave == "term_painel" then quadro = cf * Kit.pontos(chave, "Tela")[1] end
			if k then
				local P = { base = cf }
				P.volta = cf * Kit.pontos(chave, "Volta")[1]
				P.painel = cf * Kit.pontos(chave, "Painel")[1]
				P.onibus = cf * Kit.pontos(chave, "Onibus")[1]
				onibus(k, P.onibus, f)
				local p = Instance.new("Part")
				p.Name = "Plataforma" .. k
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Transparency = true, false, false, false, false, 1
				p.Size = Vector3.new(1, 1, 1)
				p.CFrame = cf * Kit.pontos(chave, "Aviso")[1]
				p.Parent = f
				P.ponto = p
				plataformas[k] = P
			end
		end
	end
	-- terra em volta e paredes invisíveis para ninguém sair andando
	local g = Instance.new("Folder")
	g.Name = "Chao"
	local function bloco(nome, x, y, z, sx, sy, sz)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CastShadow = nome, true, false
		p.Size, p.CFrame = Vector3.new(sx, sy, sz), CFrame.new(x, y, z)
		p.Parent = g
		return p
	end
	local mat = require(Shared.Materiais).terra
	for i = -1, 0 do
		for j = -1, 0 do
			local p = bloco("Terra", 900 + 1800 * i, -4, 900 + 1800 * j, 1800, 8, 1800)
			p.Material = Enum.Material[mat and mat[1] or "Ground"]
			if mat then p.MaterialVariant = mat[2] end
			p.TopSurface = Enum.SurfaceType.Smooth
		end
	end
	for _, q in ipairs({ { -135, 16, 2, 206 }, { 135, 16, 2, 206 }, { 0, 119, 272, 2 }, { 0, -88, 272, 2 } }) do -- nas medidas do modelo (x, y)
		local p = bloco("Limite", 0, 0, 0, q[3], 80, q[4])
		p.CFrame = chao * CFrame.new(q[1], 40, -q[2])
		p.Transparency, p.CanQuery = 1, false
	end
	g.Parent = pasta
	f.Parent = pasta
	pasta.Parent = workspace
end

-- pessoas --------------------------------------------------------------------------------------------------------------
local function de(plr) return T.lista[plr] end
function T.de(plr) return T.lista[plr] end
local function porId(uid)
	for plr, j in pairs(T.lista) do if plr.UserId == uid then return j end end
	return nil
end
local function aviso(j, chave) T.evento(j.plr, { t = "aviso", texto = Textos.SALAS[chave] or chave }) end

--- O corpo no lugar certo: sentado no ônibus da sala (preso) ou no saguão (solto) em `cf`.
local function poe(j, cf)
	local ch = j.plr.Character
	local hrp, hum = ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return false end
	local preso = j.sala ~= nil
	hrp.Anchored = preso
	pcall(function() hum.EvaluateStateMachine = not preso end)
	hum.AutoRotate = not preso
	if preso then
		hrp.CFrame = plataformas[j.sala].onibus * OnibusDados.noBanco(OnibusDados.TURMA[j.lugar], Pose.alturaSentado(ch, Pose.juntas(ch)))
	else
		hrp.CFrame = (cf or j.onde or chao) * CFrame.new(0, hum.HipHeight + hrp.Size.Y / 2 + 0.3, 0)
	end
	hrp.AssemblyLinearVelocity = Vector3.new()
	return true
end

local function nasce(j)
	if j.nascendo then return end
	j.nascendo = true
	local ok = pcall(function() j.plr:LoadCharacter() end)
	local ch = j.plr.Character
	if ok and ch and de(j.plr) == j then
		local hum = ch:WaitForChild("Humanoid", 10)
		if ch:WaitForChild("HumanoidRootPart", 10) and hum then
			hum.UseJumpPower = false
			hum.NameDisplayDistance, hum.HealthDisplayType = 70, Enum.HumanoidHealthDisplayType.AlwaysOff
			poe(j)
		end
	end
	j.nascendo = false
end

--- Sem corpo (caiu no vazio, usou o "Redefinir" do menu do Roblox): ganha outro depois de um instante.
local function confereCorpo(j, t)
	local ch = j.plr.Character
	local hrp, hum = ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid")
	if hrp and hum and hum.Health > 0 then
		j.semCorpo = nil
		if hrp.Position.Y < -25 then poe(j) end
	elseif not j.nascendo then
		j.semCorpo = j.semCorpo or t
		if t - j.semCorpo > 1.5 then
			j.semCorpo = nil
			Relogio.solta(nasce, j)
		end
	end
end

-- salas ----------------------------------------------------------------------------------------------------------------
local function att(o, nome, v)
	if o:GetAttribute(nome) ~= v then o:SetAttribute(nome, v) end
end

local function publica(s)
	local o = mostrador["Sala" .. s.id]
	for k, v in pairs(Regra.resumo(s)) do att(o, k, v) end
	local d = porId(Regra.dono(s) or -1)
	att(o, "Nome", d and d.plr.DisplayName or "")
	local def = plataformas[s.id].def
	Interacoes.texto(def, "ENTRAR NO ÔNIBUS " .. s.id, s.estado == "VAZIA" and "vazio · cabem " .. C.MAX or string.format("%s · %d/%d%s", d and d.plr.DisplayName or "?", #s.ids, s.tam, s.amigos and " · só amigos" or ""))
	Interacoes.ativa(def, s.estado ~= "VIAJANDO")
end

local function turma(s, fn, menos)
	for _, uid in ipairs(s.ids) do
		local j = porId(uid)
		if j and uid ~= menos then fn(j) end
	end
end
local function avisaTurma(s, texto, menos) turma(s, function(j) T.evento(j.plr, { t = "aviso", texto = texto }) end, menos) end

local function mandaCodigo(s, j) T.evento(j.plr, { t = "codigo", sala = s.id, codigo = s.codigo }) end

--- Código novo até achar um que nenhum terminal use (a lista dividida responde depois; a sala já vale desde o primeiro instante).
local function reserva(s)
	for _ = 1, 4 do
		local c = s.codigo
		if not c or Codigos.guarda(c, game.JobId, C.CODIGO_VALE) then return end
		if s.codigo ~= c then return end
		s.codigo = Regra.codigo(T.salas, T.sorte)
		turma(s, function(j) mandaCodigo(s, j) end)
	end
end

local function lugarLivre(s)
	local usados = {}
	for _, uid in ipairs(s.ids) do
		local j = porId(uid)
		if j and j.lugar then usados[j.lugar] = true end
	end
	for i = 1, C.MAX do if not usados[i] then return i end end
	return 1
end

local function instala(j, s)
	j.lugar = lugarLivre(s)
	j.sala = s.id
	att(j.plr, "Lugar", j.lugar)
	att(j.plr, "Assento", "Turma" .. j.lugar) -- cada aparelho dobra o corpo de quem está sentado
	att(j.plr, "Sala", s.id)
	Interacoes.solta(j.plr)
	poe(j)
	mandaCodigo(s, j)
	publica(s)
end

local DA_SALA = { "Sala", "Lugar", "Assento" } -- atributos de quem está em uma
local function tira(j, s)
	j.sala, j.lugar = nil, nil
	if j.plr.Parent then
		for _, a in ipairs(DA_SALA) do att(j.plr, a, nil) end
		poe(j, plataformas[s.id].volta * CFrame.new((T.sorte() - 0.5) * 9, 0, 0))
	end
end

local function acabou(s, codigo)
	if s.estado == "VAZIA" then
		s.destino = nil
		if codigo then Relogio.solta(Codigos.solta, codigo) end
	end
end

--- Tira a pessoa da sala. forcado = foi embora do servidor.
local function sai(j, forcado)
	local s = j.sala and T.salas[j.sala]
	if not s then return false, "nenhuma" end
	local codigo = s.codigo
	local ok, motivo, novo = Regra.sair(s, j.plr.UserId, forcado, agora())
	if not ok then return false, motivo end
	tira(j, s)
	acabou(s, codigo)
	if s.estado ~= "VIAJANDO" then avisaTurma(s, j.plr.DisplayName .. " desceu do ônibus") end
	local d = novo and porId(novo)
	if d then T.evento(d.plr, { t = "aviso", texto = "Agora a sala é sua" }) end
	publica(s)
	return true
end

--- Entra com passe = { amigo, codigo }. A resposta de "são amigos?" pode demorar: a sala é conferida depois dela.
function T.entraSala(j, id, codigo)
	local s = T.salas[id]
	if not s then return false, "vazia" end
	if j.sala then return false, j.sala == id and "ja" or "dentro" end
	local amigo = false
	local dono = Regra.dono(s)
	if s.amigos and dono and codigo ~= s.codigo then
		local g = j.amigos[dono]
		if not g or agora() > g.ate then
			local ok, r = pcall(T.amigo, j.plr, dono)
			g = { sim = ok and r == true, ate = agora() + C.AMIGO_VALE }
			j.amigos[dono] = g
			if de(j.plr) ~= j or j.sala then return false, "dentro" end
		end
		amigo = g.sim and Regra.dono(s) == dono
	end
	local ok, motivo = Regra.entrar(s, j.plr.UserId, { amigo = amigo, codigo = codigo }, agora(), C)
	if not ok then return false, motivo end
	avisaTurma(s, j.plr.DisplayName .. " entrou no ônibus", j.plr.UserId)
	instala(j, s)
	return true
end

function T.criaSala(j, tam, amigos, id)
	if j.sala then return false, "dentro" end
	local s = T.salas[id]
	if not s or s.estado ~= "VAZIA" then
		if s then return false, "ocupada" end
		for _, q in ipairs(T.salas) do
			if q.estado == "VAZIA" and not s then s = q end
		end
		if not s then return false, "lotado" end
	end
	local ok, motivo = Regra.criar(s, j.plr.UserId, tam, amigos, Regra.codigo(T.salas, T.sorte), agora(), C)
	if not ok then return false, motivo end
	Relogio.solta(reserva, s)
	instala(j, s)
	return true
end

--- Sala pública com vaga, a mais cheia primeiro; se não há nenhuma, abre uma para todos.
function T.qualquer(j)
	local melhor
	for _, s in ipairs(T.salas) do
		if (s.estado == "ABERTA" or s.estado == "SAINDO") and not s.amigos and not Regra.cheia(s) and not s.fora[j.plr.UserId] and (not melhor or #s.ids > #melhor.ids) then melhor = s end
	end
	if melhor then return T.entraSala(j, melhor.id) end
	return T.criaSala(j, C.MAX, false)
end

function T.porCodigo(j, v)
	local c = Regra.lerCodigo(v)
	if not c then return false, "codigo" end
	if j.sala then return false, "dentro" end
	if agora() < (j.codigoLivre or 0) then return false, "espere" end
	j.codigoLivre = agora() + C.CODIGO_ESPERA
	for _, s in ipairs(T.salas) do if s.codigo == c then return T.entraSala(j, s.id, c) end end
	local servidor = Codigos.acha(c)
	if not servidor or servidor == game.JobId then return false, "codigo" end
	T.evento(j.plr, { t = "viajando", texto = "Indo até a sala dos seus amigos…" })
	local ok = T.teleporte.paraServidor({ j.plr }, servidor, { v = 1, codigo = c })
	if not ok then
		T.evento(j.plr, { t = "naoFoi" })
		return false, "falhou"
	end
	return true
end

-- viagem ---------------------------------------------------------------------------------------------------------------
local function falhou(s)
	if not Regra.falhou(s, agora()) then return end
	turma(s, function(j)
		T.evento(j.plr, { t = "naoFoi" })
		aviso(j, "falhou")
	end)
	publica(s)
end

local function viaja(s, ids)
	local js = {}
	turma(s, function(j)
		table.insert(js, j.plr)
		T.evento(j.plr, { t = "viajando", sala = s.id })
	end)
	if T.aquiMesmo then return T.aquiMesmo(s.trajeto) end
	Relogio.solta(function()
		local ok, err, destino = T.teleporte.paraPartida(js, Regra.dados(s, ids), s.destino)
		if ok then
			if s.estado == "VIAJANDO" then s.destino = destino end -- alguém ficou para trás? a próxima tentativa vai para o mesmo servidor
		else
			warn("[Terminal] a sala " .. s.id .. " não viajou: " .. tostring(err))
			falhou(s)
		end
	end)
end

--- Viagem de uma pessoa: numa plataforma livre, ou direto quando não há nenhuma.
function T.sozinho(j)
	local ok, motivo = T.criaSala(j, 1, true)
	if ok or motivo ~= "lotado" then return ok, motivo end
	T.evento(j.plr, { t = "viajando" })
	if T.aquiMesmo then
		T.aquiMesmo(C.TRAJETO)
	elseif not T.teleporte.paraPartida({ j.plr }, { v = 1, trajeto = C.TRAJETO, jogadores = { j.plr.UserId } }) then
		T.evento(j.plr, { t = "naoFoi" })
		return false, "falhou"
	end
	return true
end

-- pedidos --------------------------------------------------------------------------------------------------------------
local function minha(j) return j.sala and T.salas[j.sala] end
local function daSala(fn)
	return function(j, a)
		local s = minha(j)
		if not s then return false, "nenhuma" end
		local ok, motivo = fn(s, j.plr.UserId, a)
		if ok then publica(s) end
		return ok, motivo
	end
end
local ACAO = {
	cria = function(j, a)
		if type(a) ~= "table" then return false, "invalido" end
		return T.criaSala(j, a.tam, a.amigos == true, a.sala)
	end,
	entra = function(j, a) return T.entraSala(j, a) end,
	qualquer = function(j) return T.qualquer(j) end,
	codigo = function(j, a) return T.porCodigo(j, a) end,
	sozinho = function(j) return T.sozinho(j) end,
	saiSala = function(j) return sai(j, false) end,
	tamanho = daSala(function(s, uid, n) return Regra.tamanho(s, uid, n, agora(), C) end),
	privada = daSala(function(s, uid, sim) return Regra.privada(s, uid, sim, agora()) end),
	trajeto = daSala(function(s, uid, id) return Regra.trajeto(s, uid, id, agora(), C) end),
	parte = daSala(function(s, uid) return Regra.partir(s, uid, agora(), C) end),
	cancela = daSala(function(s, uid) return Regra.cancelar(s, uid, agora()) end),
	tira = daSala(function(s, uid, alvo)
		local ok, motivo = Regra.tirar(s, uid, alvo, agora())
		local j = ok and porId(alvo)
		if j then
			tira(j, s)
			aviso(j, "fora")
		end
		return ok, motivo
	end),
	usar = function(j, id)
		if type(id) == "string" then Interacoes.usar(j.plr, id) end
		return true
	end,
	solta = function(j)
		Interacoes.solta(j.plr)
		return true
	end,
}

--- Pedido do cliente. Até 8 por segundo; um de cada vez (alguns esperam o Roblox responder).
function T.acao(plr, nome, a)
	local j = de(plr)
	local fn = type(nome) == "string" and ACAO[nome]
	if not j or not fn then return end
	local t = agora()
	if t - j.janela > 1 then j.janela, j.pedidos = t, 0 end
	j.pedidos = j.pedidos + 1
	if j.pedidos > 8 or j.ocupado then return end
	j.ocupado = true
	local ok, r, motivo = pcall(fn, j, a)
	j.ocupado = false
	if not ok then error(r, 0) end
	if not r and motivo and de(plr) == j then aviso(j, motivo) end
end

function T.entra(plr)
	if T.lista[plr] then return end
	local n = 0
	for _ in pairs(T.lista) do n = n + 1 end
	local j = { plr = plr, amigos = {}, janela = 0, pedidos = 0 }
	T.lista[plr] = j
	Salvamento.carrega(plr, function(d)
		plr:SetAttribute("XP", d.xp)
		plr:SetAttribute("Viagens", d.viagens)
		plr:SetAttribute("Chegadas", d.chegadas)
	end)
	local vagas = Kit.pontos("term_saguao", "Chegada" .. 1 + n % 12)
	j.onde = chao * (vagas[1] or CFrame.new())
	local ok, d = pcall(function() return plr:GetJoinData() end)
	d = ok and type(d) == "table" and d or {}
	local mala = type(d.TeleportData) == "table" and d.TeleportData or {}
	if mala.volta then plr:SetAttribute("Volta", true) end -- veio de uma viagem: já conhece a abertura
	local c = Regra.lerCodigo(mala.codigo) or Regra.lerCodigo(d.LaunchData)
	if c then plr:SetAttribute("Volta", true) end
	nasce(j)
	if c and de(plr) == j then T.acao(plr, "codigo", c) end
end

function T.sai(plr)
	local j = de(plr)
	if not j then return end
	Interacoes.solta(plr)
	sai(j, true)
	T.lista[plr] = nil
	if T.teleporte then T.teleporte.esquece(plr) end
	Salvamento.sai(plr)
end

--- 5 vezes por segundo.
function T.passo()
	local t = agora()
	for _, s in ipairs(T.salas) do
		local codigo = s.codigo
		for _, e in ipairs(Regra.passo(s, t, C)) do
			if e.tipo == "viajar" then
				publica(s)
				viaja(s, e.ids)
			elseif e.tipo == "falhou" then
				turma(s, function(j)
					T.evento(j.plr, { t = "naoFoi" })
					aviso(j, "falhou")
				end)
			elseif e.tipo == "dono" then
				local d = porId(e.uid)
				if d then avisaTurma(s, d.plr.DisplayName .. " agora cuida da sala") end
			end
			publica(s)
			acabou(s, codigo)
		end
		if s.codigo and t - (s.renovou or 0) > C.CODIGO_VALE / 3 then
			if s.renovou then Relogio.solta(Codigos.guarda, s.codigo, game.JobId, C.CODIGO_VALE) end
			s.renovou = t
		elseif not s.codigo then
			s.renovou = nil
		end
	end
	Interacoes.passo()
	for _, j in pairs(T.lista) do confereCorpo(j, t) end
end

--- opts = { teleporte, aquiMesmo }
function T.inicia(remotos, opts)
	T.evento = T.evento or function(plr, e)
		if plr then remotos.Evento:FireClient(plr, e) else remotos.Evento:FireAllClients(e) end
	end
	T.teleporte = opts.teleporte or Teleporte.criar()
	T.aquiMesmo = opts.aquiMesmo
	monta()
	Interacoes.posicao = function(plr)
		local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		return hrp and hrp.Position
	end
	Interacoes.contexto = function(plr)
		local j = de(plr)
		return { livre = j ~= nil and not j.sala, dentro = false, solo = false }
	end
	Interacoes.avisar = function(plr, texto) T.evento(plr, { t = "aviso", texto = texto }) end
	mostrador = Instance.new("Folder")
	mostrador.Name = "Salas"
	mostrador:SetAttribute("Quadro", quadro)
	for k = 1, C.QUANTAS do
		local s = Regra.nova(k)
		T.salas[k] = s
		local o = Instance.new("Configuration")
		o.Name = "Sala" .. k
		o:SetAttribute("Base", plataformas[k].base)
		o:SetAttribute("Painel", plataformas[k].painel)
		o:SetAttribute("Onibus", plataformas[k].onibus)
		o.Parent = mostrador
		plataformas[k].def = Interacoes.registra(plataformas[k].ponto, { texto = "ENTRAR", icone = "volante", raio = 11, faz = function(plr)
			local j = de(plr) -- ônibus vazio: a sala nasce na hora, para todos; quem criou muda o que quiser lá dentro
			local ok, motivo
			if s.estado == "VAZIA" then ok, motivo = T.criaSala(j, C.MAX, false, k) else ok, motivo = T.entraSala(j, k) end
			if not ok and de(plr) == j then aviso(j, motivo) end
		end })
		publica(s)
	end
	mostrador.Parent = RS
	table.insert(conexoes, T.teleporte.aoFalhar and T.teleporte.aoFalhar(function(plr)
		local j = de(plr)
		local s = j and minha(j)
		if s then
			falhou(s)
		elseif j then
			T.evento(plr, { t = "naoFoi" })
			aviso(j, "falhou")
		end
	end) or nil)
	T.prontas = true
end

--- Este servidor vai virar a partida: some tudo do terminal. -> quem estava aqui
function T.desmonta()
	local r = {}
	for plr, j in pairs(T.lista) do
		if j.sala then
			j.sala = nil
			poe(j)
		end
		for _, a in ipairs(DA_SALA) do plr:SetAttribute(a, nil) end
		table.insert(r, plr)
	end
	for _, c in pairs(conexoes) do c:Disconnect() end
	T.lista, T.prontas = {}, false
	Interacoes.limpa()
	mostrador:Destroy()
	pasta:Destroy()
	return r
end

return T

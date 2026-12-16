-- NOITE SEM NATAL: ritmo do medo (Story: NOITE-FATIA). Eventos aleatórios que escalam devagar com o tempo de rodada e
-- o progresso dos objetivos: luzes piscando perto de alguém, risada distante, porta rangendo e abrindo sozinha,
-- silhueta dele numa janela, sino ao longe. O servidor escolhe (justo para todos) e os clientes desenham (Medo.client).
local Medo = {}
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Mapa = require(RS.Shared.Mapa)

--- escolhe um evento pelos pesos (rng em [0,1))
function Medo.sortear(pesos, rng)
	local total = 0
	local nomes = {}
	for k, w in pairs(pesos) do
		total += w
		table.insert(nomes, k)
	end
	table.sort(nomes)
	local x = rng() * total
	for _, k in ipairs(nomes) do
		x -= pesos[k]
		if x < 0 then return k end
	end
	return nomes[#nomes]
end

--- intervalo até o próximo evento para tensão t (0..1)
function Medo.intervalo(t, rng)
	local M = Config.MEDO
	local a = M.INTERVALO[1] + (M.INTERVALO_FIM[1] - M.INTERVALO[1]) * t
	local b = M.INTERVALO[2] + (M.INTERVALO_FIM[2] - M.INTERVALO[2]) * t
	return a + (b - a) * rng()
end

--- ctx = { agora, rng, enviar(ev), posicoes() -> {Vector3}, Vila, Portas, progresso() -> 0..1, agendar(s, fn) }
function Medo.criar(ctx)
	local M = Config.MEDO
	local S = { ativo = false, inicio = 0, proximo = math.huge, contagem = {}, ultimo = nil }
	function S.tensao()
		local t = (ctx.agora() - S.inicio) / M.TENSAO_TEMPO
		return math.clamp(math.max(t, ctx.progresso and ctx.progresso() or 0), 0, 1)
	end
	function S.iniciar()
		S.ativo, S.inicio = true, ctx.agora()
		S.proximo = S.inicio + Medo.intervalo(0, ctx.rng) * 0.6
	end
	function S.parar() S.ativo, S.proximo = false, math.huge end

	local function longe(base)
		local a = ctx.rng() * math.pi * 2
		local d = M.DIST_MIN + (M.DIST_MAX - M.DIST_MIN) * ctx.rng()
		local p = base + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		return Vector3.new(math.clamp(p.X, -190, 190), 2, math.clamp(p.Z, -240, 185))
	end

	--- dispara um evento agora -> nome
	function S.disparar(nome)
		local pos = ctx.posicoes()
		if #pos == 0 then return nil end
		local alvo = pos[math.floor(ctx.rng() * #pos) + 1]
		local ev = { tipo = "medo", evento = nome }
		if nome == "piscar" then
			ev.pos = alvo
			ev.n = ctx.Vila and ctx.Vila.piscar(alvo, 70, 2.4, ctx.agendar) or 0
		elseif nome == "porta" then
			local escolha = nil
			for _, e in ipairs(ctx.Portas.lista) do
				local d = (e.centro - alvo).Magnitude
				if e.alvo == 0 and d > 25 and d < 100 then escolha = e break end
			end
			if not escolha then nome, ev.evento = "risada", "risada" else
				ctx.Portas.alternar(escolha, "medo")
				ev.pos = escolha.centro
			end
		elseif nome == "silhueta" then
			local melhor = nil
			for i = 1, #Mapa.CASAS do
				local b = Mapa.cfCasa(i)
				local d = (b.Position - alvo).Magnitude
				if d > 35 and d < 110 and (not melhor or d < melhor[2]) then melhor = { i, d } end
			end
			if melhor then
				local b = Mapa.construcoes()[melhor[1]]
				local frente = b.cf.LookVector
				local info = require(RS.Shared.VilaDados)[b.tipo]
				local meio = info.tamanho_studs_roblox[3] / 2
				ev.pos = b.cf * Vector3.new(0, info.comodos[#info.comodos].centro_roblox[2] + 3.4, -meio + 3.2)
				ev.olhar = frente
			else
				nome, ev.evento = "risada", "risada"
			end
		end
		if nome == "risada" or nome == "sino" then ev.pos = longe(alvo) end
		S.contagem[nome] = (S.contagem[nome] or 0) + 1
		S.ultimo = nome
		ctx.enviar(ev)
		return nome
	end

	function S.passo()
		if not S.ativo then return end
		local agora = ctx.agora()
		if agora >= S.proximo then
			local t = S.tensao()
			local nome = Medo.sortear(M.PESOS, ctx.rng)
			if nome == S.ultimo then nome = Medo.sortear(M.PESOS, ctx.rng) end
			S.disparar(nome)
			S.proximo = agora + Medo.intervalo(t, ctx.rng)
		end
	end
	return S
end

return Medo

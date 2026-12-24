-- Segredos: o que o hotel esconde (Story: FACELESS-SISTEMAS). A parede que corre entre o 106 e o 107, o fundo falso do guarda-roupa do porão e o
-- laboratório atrás dele, onde o tanque só muda quando ninguém está olhando. Roteiro cria, valida quem pede e avisa quando um papel é lido.
local Segredos = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Materiais = require(Shared.Materiais)
local Percepcao = require(Shared.Percepcao)
local Planta = require(Shared.Planta)
local Decalques = require(script.Parent.Decalques)
local Luzes = require(script.Parent.Luzes)
local Modelos = require(script.Parent.Modelos)
local Prompts = require(script.Parent.Prompts)
local V3 = Vector3.new

--- ctx = o do Roteiro; aux = { usar(plr, tipo, i), alcanca(plr, ponto), depois(s, fn) (só vale na partida atual) }
function Segredos.criar(ctx, aux)
	local C, AU, H, D = Config.SEGREDO, Config.MONSTRO.AUDICAO, ctx.H, ctx.H.planta.dados
	local S = { achado = false, quebrou = false, leuEm = nil, diag = { painel = 0, fundo = 0, tanque = 0 } }
	local parede, fundo = ctx.Portas.porId.q106_107, ctx.Portas.porId.lab_secreta
	local function som(nome, pos, alcance) ctx.evento({ tipo = "som3d", som = nome, pos = pos, alcance = alcance }) end

	-- 106 e 107: o mural mostra o jeito a quem o examina; do outro lado, com o papel rasgado, já se vê que a parede é solta
	local lados = {}
	local function rotulo(p, acao, objeto, segurar)
		p.HoldDuration, p.ActionText = segurar, acao
		p:SetAttribute("Objeto", objeto)
		p:SetAttribute("Acao", acao)
	end
	if parede then
		local pasta = Instance.new("Folder")
		pasta.Name = "Segredos"
		pasta.Parent = H.pasta
		for i, sala in ipairs(parede.salas) do
			local a = Prompts.ancora(parede.cf * CFrame.new(0, 4.2, i == 1 and -1.1 or 1.1), pasta, "Painel_" .. sala)
			lados[sala] = { pos = a.Position, ensina = i == 1, prompt = Prompts.criar(a, { acao = "examinar", objeto = "mural", dist = 7, fn = function(plr) aux.usar(plr, "mural", sala) end }) }
		end
	end
	--- jogador no mural (106) ou na parede rasgada (107)
	function S.mural(plr, sala)
		local l = lados[sala]
		if not l or not aux.alcanca(plr, l.pos) then return false, "longe" end
		if parede.aberta then return false, "etapa" end
		if l.ensina and not S.achado then
			S.achado = true
			rotulo(l.prompt, "empurrar", "painel", C.PAINEL_SEGURAR)
			ctx.enviar(plr, { tipo = "fala", chave = "mural", s = 6 })
			return true
		end
		if not ctx.Portas.revelar(parede, plr, C.PAINEL_S) then return false, "etapa" end
		S.diag.painel = S.diag.painel + 1
		for _, o in pairs(lados) do o.prompt.Enabled = false end
		som("painel_corre", parede.centro + V3(0, 4, 0), 45)
		ctx.Jogadores.ruido(parede.centro, AU.PAINEL, "painel", 1)
		ctx.aviso(plr, "passagem")
		return true
	end

	--- quem está escondido no guarda-roupa do porão empurra o fundo -> onde a pessoa sai (dentro do laboratório), ou nil. Daí em diante o móvel é passagem
	function S.abrirFundo(e, plr)
		if not fundo or e.fundo ~= fundo.id or not ctx.Portas.revelar(fundo, plr, C.FUNDO_S) then return nil end
		S.diag.fundo = S.diag.fundo + 1
		ctx.Esconderijos.desligar(e, true)
		ctx.Esconderijos.portas(e, 1, 0.8)
		som("porta_devagar", fundo.centro + V3(0, 4, 0), 40)
		ctx.Jogadores.ruido(fundo.centro, AU.ESCONDERIJO, "esconderijo")
		ctx.aviso(plr, "fundo")
		return fundo.cf * CFrame.new(0, 3, 2.8) * CFrame.Angles(0, math.pi, 0)
	end

	-- laboratório: lido o caderno, o tanque estoura quando ninguém o vê; o uniforme some e as pegadas molhadas vão até a porta
	local T, tanque = D.TANQUE, D.TANQUE and H.itens[D.TANQUE.item]
	local quebrado, rastro
	if tanque then
		quebrado = Modelos.criar(tanque.dado.chave, tanque.modelo:GetPivot(), nil, { e = "b", nome = "tanque_quebrado" })
		if quebrado then Luzes.registrar(quebrado, tanque.dado.chave, tanque.dado.amb, H.planta.porId[tanque.dado.amb].luz, true) end
	end
	local function trocar(sim)
		S.quebrou = sim
		if not quebrado then return end
		local pasta = H.salas[tanque.dado.amb]
		tanque.modelo.Parent, quebrado.Parent = (not sim) and pasta or nil, sim and pasta or nil
		if rastro then
			rastro:Destroy()
			rastro = nil
		end
	end
	local function pegadas()
		local d, y, l = Materiais.decalques.pegadas, H.planta.porId[tanque.dado.amb].y + 0.04, {}
		if not d then return end
		for i = 1, #T.PASSOS - 1 do
			local a, b = T.PASSOS[i], T.PASSOS[i + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local n = math.sqrt(dx * dx + dz * dz)
			local partes = math.max(1, math.floor(n / C.TANQUE.PEGADA + 0.5))
			local alt = math.min(n / partes, C.TANQUE.PEGADA)
			for k = 1, partes do
				local t = (k - 0.5) / partes
				table.insert(l, { chave = "pegadas", x = a[1] + dx * t, y = y, z = a[2] + dz * t, n = { 0, 1, 0 }, u = { dx / n, 0, dz / n }, larg = d.largura * alt / d.altura, alt = alt, nivel = 1 })
			end
		end
		rastro = Instance.new("Folder")
		rastro.Name = "Pegadas"
		rastro.Parent = H.marcas or H.pasta
		Decalques.aplicar(l, rastro)
	end
	--- alguém vê o tanque? (mira na frente do vidro, do lado de quem olha: o meio dele está dentro da própria caixa de colisão)
	local function visto(js, p)
		for _, j in ipairs(js) do
			local d = V3(p.X - j.olho.X, 0, p.Z - j.olho.Z)
			local frente = d.Magnitude > 0.1 and p - d.Unit * (tanque.dado.L / 2 + 1.3) or p
			for _, h in ipairs({ 2.5, 6, 9 }) do if Percepcao.olhando({ j }, frente + V3(0, h, 0), C.TANQUE.OLHAR, ctx.linha) then return true end end
		end
		return false
	end
	local ate = 0
	local function estourar(p)
		ate = ctx.agora() + C.TANQUE.SILENCIO + C.TANQUE.PASSOS_S + 3
		trocar(true)
		pegadas()
		S.diag.tanque = S.diag.tanque + 1
		som("vidro_estoura", p + V3(0, 5, 0), 120)
		ctx.Jogadores.ruido(p, AU.VIDRO, "vidro", 1)
		local a, b = T.PASSOS[1], T.PASSOS[#T.PASSOS]
		local porta = ctx.Portas.porId[T.PORTA]
		aux.depois(C.TANQUE.SILENCIO, function()
			ctx.evento({ tipo = "som3d", som = "passos_molhados", pos = V3(a[1], p.Y + 1, a[2]), ate = V3(b[1], p.Y + 1, b[2]), dur = C.TANQUE.PASSOS_S, alcance = 50 })
		end)
		aux.depois(C.TANQUE.SILENCIO + C.TANQUE.PASSOS_S, function() -- quem saiu do tanque não ficou: a porta que só abre por dentro está aberta
			if not porta or porta.aberta then return end
			ctx.Portas.soltar(porta)
			ctx.Portas.abrir(porta, "assombro", 2.6)
		end)
	end
	--- o susto do tanque está acontecendo?
	function S.ocupado() return ctx.agora() < ate end
	--- um papel foi lido
	function S.leu(id) if T and id == T.LIDO and not S.leuEm then S.leuEm = ctx.agora() end end
	local prox = 0
	--- 10 Hz
	function S.passo()
		local agora = ctx.agora()
		if S.quebrou or not S.leuEm or not quebrado or agora < S.leuEm + C.TANQUE.ESPERA or agora < prox or ctx.Monstro.ia.estado == "CHASE" then return end
		prox = agora + 0.3
		local p, js, dentro = tanque.modelo:GetPivot().Position, {}, false
		for _, plr in ipairs(ctx.jogadores()) do
			local i = ctx.emJogo(plr) and ctx.Jogadores.info(plr)
			if i then
				if (i.pos - p).Magnitude < C.TANQUE.LONGE then return end
				local s = Planta.sala(i.pos.X, i.pos.Y, i.pos.Z)
				dentro = dentro or (s ~= nil and s.id == tanque.dado.amb)
				table.insert(js, i)
			end
		end
		if dentro and not visto(js, p) then estourar(p) end
	end

	--- partida nova: tudo fechado, inteiro e por descobrir (as passagens fecham com as portas)
	function S.montar()
		S.achado, S.leuEm, ate = false, nil, 0
		for _, l in pairs(lados) do
			l.prompt.Enabled = true
			if l.ensina then rotulo(l.prompt, "examinar", "mural", 0) else rotulo(l.prompt, "empurrar", "painel", C.PAINEL_SEGURAR) end
		end
		trocar(false)
		for _, e in ipairs(ctx.Esconderijos and ctx.Esconderijos.lista or {}) do
			if e.fundo then
				ctx.Esconderijos.desligar(e, false)
				ctx.Esconderijos.portas(e, 0, 0.2)
			end
		end
	end
	return S
end

return Segredos

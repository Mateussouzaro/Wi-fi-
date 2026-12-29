-- Portas (copiado e adaptado do jogo anterior): estado das portas no servidor (Story: FACELESS-SISTEMAS). A folha que se vê é animada no
-- cliente (Shared/Articulacoes); aqui fica uma caixa invisível no vão que bloqueia corpo e visão enquanto fechada e some ao abrir.
-- PathfindingModifier: porta fechada destrancada deixa o caminho passar (ele abre ao chegar); trancada bloqueia o caminho.
-- Também são portas: a grade da ventilação (tipo "duto") e a peça que tapa uma passagem secreta (tipo "secreta"). As duas, abertas, ficam abertas até o
-- fim da partida, e ele não as abre como abre uma porta.
local Portas = {}
Portas.ABRIR_S, Portas.FECHAR_S = 0.55, 0.5
Portas.lista = {}
Portas.porId = {}
Portas.aoMudar = nil -- function(porta, quem, devagar)
Portas.ocupado = nil -- function(pos, raio) -> bool: alguém no vão? (injetado pelo Boot)
Portas.corpos = nil -- function() -> { { pos, quem, quieto } }: quem pode empurrar uma porta de vaivém (injetado pelo Boot)
Portas.VAIVEM = { PERTO = 2.7, LONGE = 3.6, LADO = 2.6 } -- a que distância do vão o corpo encosta na folha e a que distância ela volta

local function texto(e)
	local k = e.trancada and "trancada" or (e.aberta and "fechar" or "abrir")
	for _, pr in ipairs(e.prompts) do
		pr.ActionText = k
		pr:SetAttribute("Acao", k)
		if e.fica then pr.Enabled = not e.aberta end
	end
end
--- leva as partes que mexem até t em s segundos; Folha diz ao cliente se o vão está aberto, mesmo quando a parte tem outro nome
local function folha(e, t, s)
	for _, g in ipairs(e.grupos) do
		if s then e.modelo:SetAttribute(g .. "_s", s) end
		e.modelo:SetAttribute(g, t)
	end
	e.modelo:SetAttribute("Folha", t)
end

local function solidez(e, sim)
	e.colisao.CanCollide, e.colisao.CanQuery = sim, sim
	for _, p in ipairs(e.info.caixas or {}) do p.CanCollide, p.CanQuery = sim, sim end
	e.solida = sim
end

local function botao(e, pai, segurar)
	local info = e.info
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "PromptPorta"
	pr.ObjectText = info.nome or "Porta"
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = segurar or 0, 7, true
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr:SetAttribute("Tipo", "porta")
	pr:SetAttribute("Objeto", info.objeto or info.numero and "quarto" or "porta")
	if info.numero or info.nome then pr:SetAttribute("Nome", tostring(info.numero or info.nome)) end
	if info.dentro then pr:SetAttribute("Dentro", info.dentro) end -- quem está desta sala lê "Destrancar"
	pr.Parent = pai
	table.insert(e.prompts, pr)
	return pr
end

--- info = { id, cf (centro do vão no piso, frente = -Z), modelo, tranca, nome, fixa, dentro = sala que solta a tranca "dentro", vaivem, tipo = nil |
--- "duto" | "secreta", caixa = tamanho da colisão, grupos = partes que mexem, objeto = nome no botão, segurar = { de fora, de dentro }, fica = não
--- fecha mais, semBotao, caixas = outras colisões que somem com ela aberta }
function Portas.registrar(info, pasta)
	local c = Instance.new("Part")
	c.Name = "PortaColisao"
	c.Anchored, c.CanTouch, c.CastShadow, c.Transparency = true, false, false, 1
	c.Size = info.caixa or Vector3.new(4.9, 8.5, 0.7)
	c.CFrame = info.cf * CFrame.new(0, c.Size.Y / 2, 0)
	c:SetAttribute("Porta", info.id)
	local mod = Instance.new("PathfindingModifier")
	mod.Label = "Porta"
	mod.Parent = c
	c.Parent = pasta
	local e = { id = info.id, cf = info.cf, centro = info.cf.Position, modelo = info.modelo, tranca = info.tranca, trancada = info.tranca ~= nil, fixa = info.fixa, aberta = false,
		colisao = c, modificador = mod, info = info, dentro = info.dentro, vaivem = info.vaivem, tipo = info.tipo, grupos = info.grupos or { "Folha" }, fica = info.fica, prompts = {} }
	mod.PassThrough = not e.trancada
	table.insert(Portas.lista, e)
	Portas.porId[e.id] = e
	if e.vaivem then -- sem maçaneta: não segura ninguém, só tapa a visão enquanto está encostada
		c.CanCollide, c.CanQuery = false, true
		return e
	end
	if info.segurar then -- um botão de cada lado: a parte fechada tapa o do outro
		for i, s in ipairs(info.segurar) do
			local a = Instance.new("Attachment")
			a.Name, a.Position = i == 1 and "Fora" or "Dentro", Vector3.new(0, 0, i == 1 and -0.9 or 0.9)
			a.Parent = c
			botao(e, a, s)
		end
	elseif not info.semBotao then
		botao(e, c)
	end
	e.prompt = e.prompts[1]
	solidez(e, true)
	texto(e)
	return e
end

local function mudar(e, aberta, quem, s, devagar)
	e.aberta, e.fresta = aberta, nil
	e.fechando = not aberta and s or nil
	folha(e, aberta and 1 or 0, s)
	if aberta then
		if s <= 1 then solidez(e, false) else e.abrindo = s * 0.45 end -- devagar: só libera quando a fresta dá passagem
	end
	texto(e)
	if Portas.aoMudar then Portas.aoMudar(e, quem, devagar) end
end

--- abre (false se já aberta ou trancada)
function Portas.abrir(e, quem, s)
	if e.trancada or e.aberta or e.vaivem then return false end
	mudar(e, true, quem, s or Portas.ABRIR_S, s ~= nil and s > 1)
	return true
end

--- abre uma passagem secreta: a tranca dela não é do capítulo, é de quem descobre
function Portas.revelar(e, quem, s)
	if e.tipo ~= "secreta" or e.aberta then return false end
	e.trancada = false
	e.modificador.PassThrough = true
	mudar(e, true, quem, s, true)
	return true
end

function Portas.fechar(e, quem, s)
	if not e.aberta or e.fica then return false end
	e.abrindo = nil
	mudar(e, false, quem, s or Portas.FECHAR_S, s ~= nil and s > 1)
	return true
end

--- só o que se vê: entreabre uma porta fechada até a fração t (0 encosta de novo) em s segundos. O vão continua fechado para corpo e
--- visão: é o monstro que espia por ela ou sai de trás de uma porta trancada
function Portas.fresta(e, t, s)
	if e.aberta or e.vaivem then return false end
	e.fresta = t > 0 and t or nil
	e.modelo:SetAttribute("Folha_s", s)
	e.modelo:SetAttribute("Folha", t)
	return true
end

--- jogador usou a porta (s = duração; mais de 1 = devagar e sem barulho) -> "abriu" | "fechou" | "trancada"
function Portas.alternar(e, quem, s)
	if e.trancada then return "trancada" end
	if e.aberta then Portas.fechar(e, quem, s) return "fechou" end
	Portas.abrir(e, quem, s)
	return "abriu"
end

--- solta a tranca de uma porta
function Portas.soltar(e)
	if not e.trancada or e.fixa then return false end
	e.trancada = false
	e.modificador.PassThrough = true
	e.modelo:SetAttribute("Estado", 1)
	texto(e)
	return true
end
--- solta todas as portas de uma tranca do capítulo ("chave", "energia", "fusiveis", "final")
function Portas.destrancar(tranca)
	local n = 0
	for _, e in ipairs(Portas.lista) do
		if e.tranca == tranca and Portas.soltar(e) then n = n + 1 end
	end
	return n
end

--- porta de vaivém: a folha cede para o lado de quem passa e volta sozinha quando o vão fica livre (o balanço é do cliente)
local function empurrar(e, corpos)
	local V, quem, lado = Portas.VAIVEM, nil, nil
	for _, b in ipairs(corpos) do
		local p = e.cf:PointToObjectSpace(b.pos)
		if math.abs(p.X) < V.LADO and p.Y > -2 and p.Y < 8 and math.abs(p.Z) < (e.aberta and V.LONGE or V.PERTO) then
			quem, lado = b, p.Z < 0 and 1 or -1
			break
		end
	end
	if (quem ~= nil) == e.aberta then return end
	e.aberta = quem ~= nil
	e.colisao.CanQuery = not e.aberta
	e.modelo:SetAttribute("Folha", quem and lado * (quem.quieto and 0.8 or 1) or 0)
	if quem and Portas.aoEmpurrar then Portas.aoEmpurrar(e, quem) end
end
Portas.aoEmpurrar = nil -- function(porta, corpo)

--- fecha a colisão quando o vão está livre (chamado no laço do servidor)
function Portas.passo(dt)
	local corpos = Portas.corpos and Portas.corpos() or {}
	for _, e in ipairs(Portas.lista) do
		if e.vaivem then empurrar(e, corpos) elseif e.fechando then
			e.fechando = e.fechando - dt
			if e.fechando <= 0.15 and not (Portas.ocupado and Portas.ocupado(e.centro + Vector3.new(0, 3, 0), 2.6)) then
				e.fechando = nil
				solidez(e, true)
			end
		elseif e.abrindo then
			e.abrindo = e.abrindo - dt
			if e.abrindo <= 0 then
				e.abrindo = nil
				solidez(e, false)
			end
		end
	end
end

--- portas fechadas e destrancadas perto de pos, no mesmo andar, por distância
function Portas.fechadasPerto(pos, raio)
	local t = {}
	for _, e in ipairs(Portas.lista) do
		if not e.aberta and not e.trancada and not e.vaivem and not e.tipo and math.abs(e.centro.Y - pos.Y) < 5 then
			local d = (Vector3.new(e.centro.X, pos.Y, e.centro.Z) - pos).Magnitude
			if d <= raio then table.insert(t, { e, d }) end
		end
	end
	table.sort(t, function(a, b) return a[2] < b[2] end)
	local r = {}
	for i, x in ipairs(t) do r[i] = x[1] end
	return r
end

--- volta ao começo do capítulo: tudo fechado e trancado como na planta
function Portas.reiniciar()
	for _, e in ipairs(Portas.lista) do
		e.aberta, e.fechando, e.abrindo, e.fresta = false, nil, nil, nil
		e.trancada = e.tranca ~= nil
		e.modificador.PassThrough = not e.trancada
		folha(e, 0)
		e.modelo:SetAttribute("Estado", e.trancada and 0 or 1)
		if e.vaivem then e.colisao.CanQuery = true else solidez(e, true) end
		texto(e)
	end
end

function Portas._reiniciar() Portas.lista, Portas.porId, Portas.aoMudar, Portas.ocupado, Portas.corpos, Portas.aoEmpurrar = {}, {}, nil, nil, nil, nil end

return Portas

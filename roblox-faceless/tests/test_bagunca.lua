-- FACELESS-SISTEMAS: quatro jogadores fazendo coisas ao acaso (andar, mexer em tudo, esconder, apanhar, redefinir o personagem, sair e entrar, girar a
-- tela, abrir menus) em várias partidas seguidas, com o cliente de verdade ligado. Nada pode dar erro, e ninguém pode ficar preso num estado.
-- SEMENTE, SEGUNDOS e VERBOSO vêm do ambiente (para procurar à mão); a suíte roda uma semente curta.
dofile("tests/dupla.lua")
local Config = require(SHARED.Config)
local Planta = require(SHARED.Planta)
Config.ADMIN.IDS = { 501 }
local SEMENTE, SEGUNDOS, VERBOSO = tonumber(os.getenv("SEMENTE") or "") or 5, tonumber(os.getenv("SEGUNDOS") or "") or 150, os.getenv("VERBOSO") ~= nil
local sorte = RNG(SEMENTE)
local function ate(n) return math.floor(sorte() * n) + 1 end
local function um(l) return l[ate(#l)] end
DUPLA.subir({ outros = 3, semente = SEMENTE })
local P, E = ctx.partida, ctx.Esconderijos
local Hud, Camera, Estado, Menus, Paineis, Entrada = CLI("Hud"), CLI("CameraControle"), CLI("Estado"), CLI("Menus"), CLI("Paineis"), CLI("Entrada")
local diario = {}
local function anotar(quem, o, x) table.insert(diario, string.format("%.1f %s %s %s", MOCK_TIME - 1000, quem.Name, o, tostring(x or ""))) end
local function gente() return ctx.jogadores() end
local function raiz(p) return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end

-- o Roblox troca o corpo ("Redefinir personagem" e o recomeço da partida)
local function corpo(p)
	p.Character:Destroy();
	(p == EU and CORPO_R15 or CORPO)(p, Vector3.new(0, 3, 46))
	P.personagem(p)
end
local function pessoa(p) rawset(p, "LoadCharacter", corpo) return p end
for _, p in ipairs(gente()) do pessoa(p) end

local prompts = {}
for _, o in ipairs(workspace:GetDescendants()) do if o:IsA("ProximityPrompt") then table.insert(prompts, o) end end
check(#prompts > 60, "há o que mexer (" .. #prompts .. ")")
local function ligado(b) return b.Enabled ~= false and b:IsDescendantOf(workspace) end
local function vivos() -- os que nascem e somem (itens, levantar colega) entram na hora
	local t = {}
	for _, l in ipairs({ prompts, P.prompts }) do for _, p in pairs(l) do if p.Parent and ligado(p) then table.insert(t, p) end end end
	for _, s in pairs(ctx.roteiro.itens.soltos) do
		local a = s.modelo:FindFirstChild("Ponto")
		if a and a:FindFirstChild("Prompt") and ligado(a.Prompt) then table.insert(t, a.Prompt) end
	end
	return t
end
local function solto(p) local st = P.estado(p) return st == "vivo" and raiz(p) and not raiz(p).Anchored end
local function no(p)
	local n = um(H.hotel.planta.dados.NOS)
	local x, y, z = Planta.ponto(n)
	IR(p, Vector3.new(x, y + 3, z))
	return n.sala or n.id
end
local function pedir(p, nome, v) anotar(p, nome, type(v) == "table" and table.concat(v, "") or v) FIRE(ctx.remotos.Acao.OnServerEvent, p, nome, v) end

-- alguém faz o que a história pede agora, pelos mesmos botões: só o acaso nunca chegaria à garagem
local R = ctx.roteiro
local function aperta(p, b)
	if not b or not ligado(b) then return false end
	CHEGAR(p, b)
	USAR(b, p)
	return true
end
local function item(nome) local s = R.itens.soltos[nome] return s and s.modelo:FindFirstChild("Ponto") and s.modelo.Ponto:FindFirstChild("Prompt") end
local function fixo(nome) return R.itens.fixos[nome] and R.itens.fixos[nome].prompt end
local HISTORIA = {
	chave = function(p) return aperta(p, item("Chave")) end,
	energia = function(p) return aperta(p, fixo("gerador1")) or aperta(p, fixo("gerador2")) end,
	fusiveis = function(p)
		for i, f in ipairs(R.cap.fusiveis) do
			if f.onde == "mundo" then
				if MOVEL_DO(i) then aperta(p, fixo(MOVEL_DO(i))) end
				if aperta(p, item("Fusivel" .. i)) then return true end
			end
		end
		return aperta(p, fixo("caixa"))
	end,
	gravacoes = function(p) return aperta(p, fixo("gravador")) end,
	codigo = function(p)
		CHEGAR(p, fixo("teclado"))
		pedir(p, "codigo", R.cap.codigo)
	end,
	imitacao = function(p)
		if R.reflexos.fase() ~= "roda" then return end
		local f = um(R.reflexos.st.figuras)
		for _, x in ipairs(R.reflexos.st.figuras) do if x.falso and sorte() < 0.4 then f = x end end
		return aperta(p, f.prompt)
	end,
	elevador = function() for i, q in ipairs(gente()) do if solto(q) and sorte() < 0.8 then IR(q, Vector3.new(32 + i, 3, 39.5)) end end end,
	fuga = function(p)
		if raiz(p).Position.Y > -8 then return IR(p, Vector3.new(34, 3, 39.5)) end -- ficou lá em cima: volta à cabine
		if R.cap.portao < 1 then return aperta(p, fixo("alavanca")) end
		return IR(p, Vector3.new(143, -4, 20))
	end,
}

local proximo = 20
local ACAO = {
	{ 7, function(p)
		if P.r.fase ~= "JOGANDO" or not solto(p) or not R.cap or not HISTORIA[R.cap.etapa] then return end
		local antes = R.cap.etapa
		HISTORIA[antes](p)
		anotar(p, "história", antes)
	end },
	{ 6, function(p) if solto(p) then anotar(p, "anda", no(p)) end end },
	{ 14, function(p)
		if not solto(p) then return end
		local q = um(vivos())
		local s = q and Planta.sala(q.Parent.Position.X, q.Parent.Position.Y, q.Parent.Position.Z)
		if not s then return end
		CHEGAR(p, q)
		anotar(p, "mexe", q.Parent.Name)
		USAR(q, p)
	end },
	{ 2, function(p) pedir(p, "lanterna") end }, { 1, function(p) pedir(p, "recarregar") end }, { 2, function(p) pedir(p, "correr", sorte() < 0.6) end },
	{ 2, function(p) pedir(p, "agachar", sorte() < 0.5) end }, { 3, function(p) pedir(p, "sair") end }, { 1, function(p) pedir(p, "fundo") end }, { 1, function(p) pedir(p, "ar", sorte() < 0.7) end },
	{ 1, function(p) pedir(p, "soltar") end }, { 1, function(p) pedir(p, "voltar") end }, { 1, function(p) pedir(p, "espectar", um(gente()).UserId) end }, { 1, function(p) pedir(p, "voz", ate(3)) end },
	{ 2, function(p) pedir(p, "codigo", sorte() < 0.5 and P.roteiro and P.roteiro.cap and P.roteiro.cap.codigo or ctx.roteiro.cap and sorte() < 0.7 and ctx.roteiro.cap.codigo or { ate(10) - 1, ate(10) - 1, ate(10) - 1 }) end },
	{ 2, function(p) -- alguém levanta quem caiu
		for q, b in pairs(P.prompts) do if solto(p) and q ~= p and aperta(p, b) then return anotar(p, "levanta", q.Name) end end
	end },
	{ 0.6, function(p) -- ele acerta, ou revista o móvel onde a pessoa está
		if P.r.fase ~= "JOGANDO" then return end
		local e = E.de(p)
		if e and not e.revistando then
			anotar(p, "revistado", e.id)
			P.checar(e.id, sorte() < 0.5, function(r) anotar(p, "revista acabou", r) end)
		elseif not e or sorte() < 0.2 then anotar(p, "apanha", P.ferir(p, um({ 30, 30, 60, 999 }))) end
	end },
	{ 1, function(p) -- "Redefinir personagem"
		anotar(p, "redefine", P.estado(p))
		corpo(p)
	end },
	{ 0.4, function(p) -- caiu a internet: sai e outra pessoa chega
		if p == EU or P.r.fase == "INTRO" then return end
		anotar(p, "sai", P.estado(p))
		SAIR(p)
		p.Character:Destroy()
		proximo = proximo + 1
		local n = pessoa(NOVO_JOGADOR(proximo, "Novo" .. proximo))
		CORPO(n, Vector3.new(0, 3, 46))
		P.personagem(n)
	end },
	{ 0.5, function(p) if raiz(p) and not raiz(p).Anchored then anotar(p, "cai do mapa") p.Character:PivotTo(CFrame.new(20, -60, 20)) end end },
	-- só no aparelho da Bia
	{ 1, function() local t = um({ { 800, 360 }, { 568, 320 }, { 915, 412 } }) anotar(EU, "gira", t[1]) APARELHO("toque", t[1], t[2]) FIRE(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize")) end },
	{ 1, function() local q = um({ "pausa", "config", "ajuda", "arquivo" }) anotar(EU, "abre", q) Menus[q]() end },
	{ 1, function() if Paineis.qual() then anotar(EU, "fecha", Paineis.qual()) Paineis.fechar() end end },
	{ 2, function() local q = um({ "correr", "agachar", "lanterna", "bateria", "menu" }) anotar(EU, "botao", q) Hud.acoes[q]() end },
	{ 0.5, function() anotar(EU, "idioma") Estado.definir("idioma", Estado.idioma == "pt" and "en" or "pt") end },
	{ 0.3, function() anotar(EU, "susto") FIRE(ctx.remotos.Acao.OnServerEvent, EU, "admin_susto", { quem = "todos" }) end },
}
local total = 0
for _, a in ipairs(ACAO) do total = total + a[1] end

local OCUPA = { morto = "fora", fugiu = "fora", caido = "caido", escondido = "escondido" }
local ruins, estranhoDesde = {}, {}
local function reclama(chave, texto) -- só conta o que dura: um estado de passagem não é defeito
	estranhoDesde[chave] = estranhoDesde[chave] or MOCK_TIME
	if MOCK_TIME - estranhoDesde[chave] > 3 and not ruins[chave] then
		ruins[chave] = true
		check(false, "semente " .. SEMENTE .. ", " .. math.floor(MOCK_TIME - 1000) .. " s: " .. texto .. " || " .. table.concat(diario, " | ", math.max(1, #diario - 14)))
	end
end
local vistos, etapas = {}, {}
local function conferir()
	local agora = {}
	local function se(cond, chave, texto) if cond then agora[chave] = true reclama(chave, texto) end end
	local donos = {}
	for _, p in ipairs(gente()) do
		local st, e, r = P.estado(p), E.de(p), raiz(p)
		vistos[st] = true
		se((st == "escondido") ~= (e ~= nil), "esc" .. p.Name, p.Name .. " " .. st .. " e o esconderijo diz " .. tostring(e and e.id))
		se(r and r.Anchored and st == "vivo" and P.r.fase == "JOGANDO", "preso" .. p.Name, p.Name .. " vivo e preso no lugar")
		se(r and not r.Anchored and st == "escondido", "solto" .. p.Name, p.Name .. " escondido e solto")
		se(r and st ~= "morto" and st ~= "fugiu" and (r.Position.Y < -30 or r.Position.Y > 40), "alto" .. p.Name, p.Name .. " fora do mapa: " .. tostring(r and r.Position))
		se(P.r.fase == "JOGANDO" and st == "caido" and #P.r.ordem > 1 and not (P.prompts[p] and P.prompts[p]:IsDescendantOf(p.Character)), "lev" .. p.Name, p.Name .. " caído sem botão de levantar")
		se(st ~= "caido" and P.prompts[p] ~= nil, "lev2" .. p.Name, p.Name .. " " .. st .. " com botão de levantar")
		se(st == "vivo" and P.r.fase == "JOGANDO" and p.Character.Humanoid.WalkSpeed == 0, "anda" .. p.Name, p.Name .. " vivo e não anda")
		if e then
			se(donos[e], "dois", "dois no mesmo esconderijo")
			donos[e] = true
		end
	end
	if R.cap then etapas[R.cap.etapa] = true end
	for _, e in ipairs(E.lista) do se(e.ocupante and not table.find(gente(), e.ocupante), "fantasma" .. e.id, "esconderijo com quem já saiu: " .. e.id) end
	local st = P.estado(EU)
	se(EU:GetAttribute("Estado") ~= st, "attr", "o aparelho pensa que está " .. tostring(EU:GetAttribute("Estado")) .. " e está " .. st)
	local escuro = PG:FindFirstChild("Escuro", true)
	if P.r.fase == "JOGANDO" then
		se(Camera.emCena(), "cena", "a câmera ficou numa cena com o jogo andando")
		se(escuro and escuro.BackgroundTransparency < 0.5, "escuro", "a tela ficou escura com o jogo andando")
		se(Hud.qual() ~= OCUPA[st], "hud", "a tela mostra " .. tostring(Hud.qual()) .. " e o estado é " .. st)
	end
	se(#H.diagnostico.erros > 0, "erroS", "erro no servidor: " .. table.concat(H.diagnostico.erros, " | "):sub(1, 700))
	local f = {}
	for k, v in pairs(DIAG.falhas) do table.insert(f, k .. ": " .. tostring(v):sub(1, 500)) end
	se(#f > 0, "erroC", "erro no cliente: " .. table.concat(f, " | "))
	for k in pairs(estranhoDesde) do if not agora[k] then estranhoDesde[k] = nil end end
end

local feitas, fim, partidas, fase = 0, MOCK_TIME + SEGUNDOS, 0, nil
while MOCK_TIME < fim do
	if P.r.fase ~= fase then
		fase = P.r.fase
		if fase == "JOGANDO" then partidas = partidas + 1 end
		table.insert(diario, string.format("%.1f === %s", MOCK_TIME - 1000, fase))
	end
	if sorte() < 0.35 then
		local x, i = sorte() * total, 0
		repeat i = i + 1 x = x - ACAO[i][1] until x <= 0 or i == #ACAO
		local p = um(gente())
		local ok, err = pcall(ACAO[i][2], p)
		if not ok then check(false, "semente " .. SEMENTE .. ": a ação " .. i .. " quebrou: " .. tostring(err):sub(1, 500) .. " || " .. table.concat(diario, " | ", math.max(1, #diario - 6))) break end
		feitas = feitas + 1
	end
	ANDAR(0.1)
	QUADRO(1 / 20) QUADRO(1 / 20)
	conferir()
end
if VERBOSO then print(table.concat(diario, "\n")) end
local v = {}
for k in pairs(vistos) do table.insert(v, k) end
table.sort(v)
local ultima = 0
for k in pairs(etapas) do ultima = math.max(ultima, require(SHARED.Capitulo).INDICE[k]) end
print(string.format("semente %d: %d ações, %d partidas, estados: %s; chegou à etapa %d", SEMENTE, feitas, partidas, table.concat(v, " "), ultima))
check(feitas > SEGUNDOS, "fez bastante coisa (" .. feitas .. ")")
check(partidas > 0 and vistos.vivo and vistos.escondido, "jogou de verdade")
FIM()

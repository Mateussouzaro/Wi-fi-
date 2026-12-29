-- Mundo: o hotel visto deste aparelho (Story: FACELESS-SISTEMAS). (1) Esconde os ambientes que não dá para ver de onde a câmera está
-- (Shared/Visibilidade), que é o que segura o orçamento do celular. (2) Anima as partes móveis pelos atributos do servidor. (3) Brilho nos
-- itens de pegar, ponteiros do relógio, telas das câmeras de segurança e da televisão. Tudo funciona com StreamingEnabled (peças vão e vêm).
local M = { sala = nil, escondidas = 0 }
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Planta = require(Shared:WaitForChild("Planta"))
local Visibilidade = require(Shared:WaitForChild("Visibilidade"))
local Art = require(Shared:WaitForChild("Articulacoes"))
local Ids = require(Shared:WaitForChild("Ids"))
local Textos = require(Shared:WaitForChild("Textos"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local S = require(script.Parent:WaitForChild("Estilo"))
local V, novo = Config.VISTA, S.novo

local function aoMarcar(tag, entrou, saiu)
	CollectionService:GetInstanceAddedSignal(tag):Connect(entrou)
	if saiu then CollectionService:GetInstanceRemovedSignal(tag):Connect(saiu) end
	for _, o in ipairs(CollectionService:GetTagged(tag)) do entrou(o) end
end

------------------------------------------------------------------------------------------------------------------- ambientes à vista
local grupos, donos = {}, {} -- "sala" ou "salaA|salaB" -> grupo; objeto -> grupo
local fila = {}
local arts, movendo = {}, {} -- modelos com partes móveis; grupos em movimento
local marcas = 3 -- nível dos decalques desta qualidade
local function aplicar(o, some)
	if o:IsA("LayerCollector") then
		o.Enabled = not some
		return
	end
	local n = o:IsA("Decal") and o.Parent and o.Parent:GetAttribute("Nivel")
	o.LocalTransparencyModifier = (some or (n and n > marcas)) and 1 or 0
end
--- a qualidade mudou: mostra mais ou menos decalques
function M.qualidade()
	marcas = Estado.qualidade().marcas
	for _, g in pairs(grupos) do for o in pairs(g.objs) do if o:IsA("Decal") then aplicar(o, g.some) end end end
end
local function serve(o)
	if o:IsA("BasePart") then return o.Transparency < 1 end
	return o:IsA("Decal") or o:IsA("SurfaceGui")
end
local vistos, folhas = nil, nil -- ambientes que se veem de onde a câmera está (nil = todos); Hotel.Portas
--- esta porta deixa ver do outro lado agora? aberta, nem que seja uma fresta
local function deixaVer(id)
	local m = folhas and folhas:FindFirstChild("Porta_" .. id)
	if m == nil or m:GetAttribute("Folha") ~= 0 then return true end -- ainda não chegou: na dúvida, desenha
	local g = arts[m] and arts[m].grupos.Folha
	return g ~= nil and g.def.tipo == "mola" and math.abs(g.t) > 0.03 -- a de vaivém ainda balança depois de solta
end
--- o olhar chega até lá? caminhos = true (sempre) ou conjuntos de portas: basta um com todas abertas
local function chega(caminhos)
	if caminhos == true then return true end
	for _, portas in ipairs(caminhos) do
		local livre = true
		for _, id in ipairs(portas) do livre = livre and deixaVer(id) end
		if livre then return true end
	end
	return false
end
local function olhar()
	local v = M.sala and Visibilidade[M.sala]
	vistos = v and {} or nil
	for id, caminhos in pairs(v or {}) do vistos[id] = chega(caminhos) end
end
--- este ambiente pode ser visto de onde a câmera está?
function M.ve(id) return not vistos or not id or id == M.sala or vistos[id] == true end
local function grupoDe(salas)
	table.sort(salas)
	local k = table.concat(salas, "|")
	if not grupos[k] then
		grupos[k] = { salas = salas, objs = {}, some = false, desde = nil }
	end
	return grupos[k]
end
local function entrar(o, g)
	if donos[o] or not serve(o) then return end
	donos[o] = g
	g.objs[o] = true
	if g.some or o:IsA("Decal") then aplicar(o, g.some) end
end
local function sair(o)
	local g = donos[o]
	if g then
		donos[o] = nil
		g.objs[o] = nil
	end
end
--- vigia uma pasta: salasDe(objeto) -> grupo
local function vigiar(pasta, grupoDoObjeto)
	pasta.DescendantAdded:Connect(function(o)
		local g = grupoDoObjeto(o)
		if g then entrar(o, g) end
	end)
	pasta.DescendantRemoving:Connect(sair)
	for _, o in ipairs(pasta:GetDescendants()) do
		local g = grupoDoObjeto(o)
		if g then entrar(o, g) end
	end
end
local function salaEm(p)
	local a = Planta.sala(p.X, p.Y, p.Z)
	return a and a.id
end
local function mostrar(g, some)
	g.some = some
	for i = #fila, 1, -1 do if fila[i].g == g then table.remove(fila, i) end end
	local lista = {}
	for o in pairs(g.objs) do table.insert(lista, o) end
	if some then table.insert(fila, { g = g, lista = lista, i = 1 }) else for _, o in ipairs(lista) do aplicar(o, false) end end
end
local proximo = 0
local function ambientes(agora)
	if agora >= proximo then
		proximo = agora + 1 / V.HZ
		local id = salaEm(workspace.CurrentCamera.CFrame.Position)
		if id then M.sala = id end -- fora de qualquer ambiente (câmera na parede): vale o último
		olhar()
		for _, g in pairs(grupos) do
			local ve = false
			for _, s in ipairs(g.salas) do ve = ve or M.ve(s) end
			if ve then
				g.desde = nil
				if g.some then mostrar(g, false) end
			elseif not g.some then
				g.desde = g.desde or agora
				if agora - g.desde >= V.ESPERA then mostrar(g, true) end
			end
		end
	end
	local resta = V.POR_QUADRO
	while resta > 0 and fila[1] do
		local f = fila[1]
		local fim = math.min(#f.lista, f.i + resta - 1)
		for i = f.i, fim do if donos[f.lista[i]] == f.g then aplicar(f.lista[i], true) end end
		resta = resta - (fim - f.i + 1)
		f.i = fim + 1
		if f.i > #f.lista then table.remove(fila, 1) end
	end
end

------------------------------------------------------------------------------------------------------------------- partes móveis
--- origem da peça como o servidor a colocou (Modules/Modelos grava o atributo)
local function pivoDe(m) return m:GetAttribute("Pivo") or m:GetPivot() end
local function colocar(a, g, t)
	for _, x in ipairs(g.partes) do
		if g.def.tipo == "sanfona" then
			local k = 1 - (1 - g.def.min) * t
			x.p.Size = Vector3.new(x.tam.X * k, x.tam.Y, x.tam.Z)
			x.p.CFrame = a.pivo * CFrame.new(Art.sanfona(g.def, x.r.Position.X, t), x.r.Position.Y, x.r.Position.Z) * x.r.Rotation
		else
			x.p.CFrame = a.pivo * Art.cf(g.def, t) * x.r
		end
	end
end
--- dá um tranco numa mola (lençol, panelas): v = quanto, com sinal; ela balança até parar
function M.empurrar(m, nome, v)
	local a = arts[m]
	local g = a and a.grupos[nome]
	if not g or g.def.tipo ~= "mola" then return false end
	g.v = math.clamp(g.v + v, -4, 4)
	movendo[g] = a
	return true
end
local function mudou(a, nome)
	if nome == "Toque" then -- o servidor diz que alguma coisa mexeu nela
		for n in pairs(a.grupos) do M.empurrar(a.m, n, (a.m:GetAttribute("Toque") % 2 == 0 and -1 or 1) * 2.6) end
		return
	elseif nome == "Ligada" then
		for _, g in pairs(a.grupos) do
			g.treme = g.def.treme ~= nil and a.m:GetAttribute("Ligada") == true
			if g.def.treme then movendo[g] = a end
		end
		return
	end
	if nome == "Folha" then proximo = 0 end -- porta mexeu: o que está atrás aparece já neste quadro
	local g = a.grupos[nome]
	if not g then return end
	if g.def.tipo == "roda" then
		g.ligada = a.m:GetAttribute(nome) == true
	elseif g.def.tipo == "mola" then
		g.para = a.m:GetAttribute(nome) or 0
	elseif g.def.tipo ~= "pendulo" then
		g.de, g.para, g.ini, g.dur = g.t, a.m:GetAttribute(nome) or 0, os.clock(), math.max(0.05, a.m:GetAttribute(nome .. "_s") or 0.5)
		if g.de == g.para then return end
	end
	movendo[g] = a
end
local function parteNova(a, p)
	if not p:IsA("BasePart") then return end
	local g = a.grupos[Art.grupo(p.Name)]
	if not g then return end
	for _, x in ipairs(g.partes) do if x.p == p then return end end
	table.insert(g.partes, { p = p, r = a.pivo:ToObjectSpace(p.CFrame), tam = p.Size })
	if g.t and g.t ~= 0 and g.def.tipo ~= "roda" then colocar(a, g, g.t) end
end
local function artNova(m)
	local defs = Art.DEFS[m:GetAttribute("Peca") or ""]
	if not defs or arts[m] then return end
	local a = { m = m, pivo = pivoDe(m), grupos = {} }
	arts[m] = a
	for nome, def in pairs(defs) do
		local t = (def.tipo ~= "roda" and def.tipo ~= "pendulo") and (m:GetAttribute(nome) or 0) or 0
		a.grupos[nome] = { def = def, partes = {}, t = t, vel = 0, v = 0, para = t }
	end
	for _, p in ipairs(m:GetChildren()) do parteNova(a, p) end
	a.lig = { m.AttributeChanged:Connect(function(k) mudou(a, k) end), m.ChildAdded:Connect(function(p) parteNova(a, p) end) }
	for nome, g in pairs(a.grupos) do
		if g.def.tipo == "roda" then mudou(a, nome) elseif g.def.tipo == "pendulo" and m:GetAttribute("Hora") == nil then movendo[g] = a end
	end
	if m:GetAttribute("Ligada") then mudou(a, "Ligada") end
end
local function artSaiu(m)
	local a = arts[m]
	if not a then return end
	arts[m] = nil
	for _, c in ipairs(a.lig) do c:Disconnect() end
	for _, g in pairs(a.grupos) do movendo[g] = nil end
end
local function articular(dt, agora)
	for g, a in pairs(movendo) do
		local tipo = g.def.tipo
		if tipo == "roda" then -- pega embalo e para devagar
			g.vel = g.vel + ((g.ligada and 1 or 0) - g.vel) * math.min(1, dt * 0.8)
			g.t = g.t + dt * g.vel
			colocar(a, g, g.t)
			if not g.ligada and g.vel < 0.01 then movendo[g] = nil end
		elseif tipo == "pendulo" then
			if a.m:GetAttribute("Hora") ~= nil then movendo[g] = nil else colocar(a, g, agora) end
		elseif tipo == "mola" then
			g.t, g.v = Art.mola(g.def, g.t, g.v, g.para, dt)
			if math.abs(g.t - g.para) < 0.002 and math.abs(g.v) < 0.015 then
				g.t, g.v = g.para, 0
				movendo[g] = nil
			end
			colocar(a, g, g.t)
		else
			local k = g.ini and (agora - g.ini) / g.dur or 1
			g.t = g.ini and k < 1 and g.de + (g.para - g.de) * Art.suave(k) or g.para
			if k >= 1 and not g.treme then movendo[g] = nil end
			colocar(a, g, g.t + (g.treme and g.def.treme * math.abs(math.sin(agora * 37) * math.sin(agora * 5.3)) or 0))
		end
	end
end
--- quanto uma parte móvel já andou neste aparelho (testes e som)
function M.abertura(m, nome)
	local a = arts[m]
	return a and a.grupos[nome] and a.grupos[nome].t or nil
end
--- quanto a parte saiu do lugar de repouso, como CFrame do mundo (para prender alguma coisa nela)
function M.saida(m, nome)
	local a = arts[m]
	local g = a and a.grupos[nome]
	return g and a.pivo * Art.cf(g.def, g.t) * a.pivo:Inverse() or CFrame.new()
end

------------------------------------------------------------------------------------------------------------------- relógio, itens, telas
local function parteLocal(pai, props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	for k, v in pairs(props) do p[k] = v end
	p.Parent = pai
	return p
end
local function ponteiros(m)
	local h = m:GetAttribute("Hora")
	if not h or m:FindFirstChild("PonteirosLocais") then return end
	local fixo = m:FindFirstChild("Fixo__ferro")
	if fixo then fixo.Transparency = 1 end
	local g = Instance.new("Model")
	g.Name = "PonteirosLocais"
	local centro = pivoDe(m) * CFrame.new(0, 7.53, -0.62)
	for _, x in ipairs({ { h * 30, 0.4, 0.085 }, { 0, 0.6, 0.055 } }) do
		parteLocal(g, { Name = "Ponteiro", Size = Vector3.new(x[3], x[2], 0.03), Color = Color3.fromRGB(20, 18, 16), Material = Enum.Material.Metal, CFrame = centro * CFrame.Angles(0, 0, math.rad(x[1])) * CFrame.new(0, x[2] / 2 - 0.05, 0) })
	end
	parteLocal(g, { Name = "Eixo", Shape = Enum.PartType.Ball, Size = Vector3.new(0.12, 0.12, 0.12), Color = Color3.fromRGB(150, 116, 62), Material = Enum.Material.Metal, CFrame = centro })
	g.Parent = m
end

local brilhos = {}
local function item(a)
	if brilhos[a] then return end
	local b = novo("BillboardGui", a, { Name = "BrilhoLocal", Size = UDim2.fromScale(0.55, 0.55), StudsOffset = Vector3.new(0, 0.35, 0), MaxDistance = V.BRILHO_ITEM, LightInfluence = 0, AlwaysOnTop = false })
	local f = novo("Frame", b, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.3), Rotation = 45, BackgroundColor3 = S.C.lampada })
	local h = novo("Frame", b, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), Rotation = 45, BackgroundColor3 = S.C.lampada, BackgroundTransparency = 0.8 })
	brilhos[a] = { f, h, (a.Position.X * 7 + a.Position.Z * 3) % 6 }
end

local CAMERAS = { "saguao", "corredor", "quarto", "geradores", "garagem", "seguranca" }
local ONDE = { saguao = "saguao", corredor_a = "corredor", corredor_b = "corredor", q104 = "quarto", q104h = "quarto", geradores = "geradores", estacionamento = "garagem", seguranca = "seguranca" }
local telas = {}
local function imagem(id) return id and "rbxassetid://" .. string.format("%.0f", id) or "" end
local guardadas = false
--- a foto com ele dentro tem de estar pronta no instante em que ele entra em quadro: baixa todas na primeira vez que uma tela aparece
local function guardarCameras()
	if guardadas or not Ids.imagens then return end
	guardadas = true
	local l = {}
	for nome, id in pairs(Ids.imagens) do if string.sub(nome, 1, 4) == "cam_" then table.insert(l, novo("ImageLabel", nil, { Image = imagem(id) })) end end
	task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync(l) end) end)
end
local function tela(p)
	local peca = p:GetAttribute("Peca")
	if telas[p] or (peca ~= "monitores" and peca ~= "tv_antiga") then return end
	local g = novo("SurfaceGui", p, { Name = "TelaLocal", Face = Enum.NormalId.Front, LightInfluence = 0, Brightness = 1.4, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 80, Enabled = false, ClipsDescendants = true })
	local n = tonumber(Art.grupo(p.Name):match("%d+")) or 0
	local fundo = novo("Frame", g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(26, 34, 36) })
	local t = { gui = g, parte = p, cam = CAMERAS[n], fundo = fundo, faixas = {} }
	if t.cam then
		guardarCameras()
		t.img = novo("ImageLabel", fundo, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ImageColor3 = Color3.fromRGB(214, 232, 224) })
		t.nome = S.texto(fundo, "", { Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -16, 0, 16), Font = S.F.visor, TextSize = 14, TextColor3 = S.C.branco, TextXAlignment = Enum.TextXAlignment.Left })
		t.hora = S.texto(fundo, "", { Position = UDim2.new(0, 8, 1, -21), Size = UDim2.new(1, -16, 0, 16), Font = S.F.visor, TextSize = 13, TextColor3 = S.C.branco, TextXAlignment = Enum.TextXAlignment.Right })
	end
	for i = 1, 5 do t.faixas[i] = novo("Frame", fundo, { Size = UDim2.new(1, 0, 0, 3 + i * 3), BackgroundColor3 = Color3.fromRGB(196, 210, 210), BackgroundTransparency = 0.9 }) end
	telas[p] = t
end
local function monstroEm()
	local h = workspace:FindFirstChild("Hotel")
	local m = h and h:FindFirstChild("Monstro")
	if not m or not m.PrimaryPart or m:GetAttribute("Oculto") then return nil end
	return ONDE[salaEm(m.PrimaryPart.Position + Vector3.new(0, 2, 0)) or ""]
end
local proxTela = 0
local function atualizarTelas(agora)
	if agora < proxTela then return end
	proxTela = agora + 0.12
	local h = workspace:FindFirstChild("Hotel")
	local seg = h and h:GetAttribute("Luz_seguranca") == true
	local onde = nil
	for p, t in pairs(telas) do
		local liga = M.ve(p:GetAttribute("Sala"))
		if t.cam then liga = liga and seg else liga = liga and p.Parent ~= nil and p.Parent:GetAttribute("Ligada") == true end
		if t.gui.Enabled ~= liga then t.gui.Enabled = liga end
		if liga then
			local calmo = Estado.config.reduzir
			for i, f in ipairs(t.faixas) do
				f.Position = UDim2.fromScale(0, (agora * (0.11 + i * 0.05) + i * 0.23) % 1)
				f.BackgroundTransparency = t.cam and 0.93 or (calmo and 0.75 or 0.45 + 0.4 * math.abs(math.sin(agora * 17 + i * 2)))
			end
			if t.cam then
				onde = onde or monstroEm() or "ninguem"
				local id = Ids.imagens and (onde == t.cam and Ids.imagens["cam_" .. t.cam .. "_m"] or Ids.imagens["cam_" .. t.cam]) or nil
				local url = imagem(id)
				if t.img.Image ~= url then t.img.Image = url end
				t.nome.Text = Estado.L("cam_" .. t.cam) .. (id and "" or "  " .. Estado.L("cam_sinal"))
				local s = math.floor(Estado.agora()) % 3600
				t.hora.Text = string.format("03:%02d:%02d", math.floor(s / 60), s % 60)
			else
				t.fundo.BackgroundColor3 = Color3.fromRGB(96, 108, 116):Lerp(Color3.fromRGB(150, 164, 172), calmo and 0.3 or math.abs(math.sin(agora * 23)))
			end
		end
	end
end

local placas = {}
local function placa(p)
	placas[p] = true
	local t = p:FindFirstChildWhichIsA("TextLabel", true)
	local pt = p:GetAttribute("Placa")
	if t and pt then t.Text = Estado.idioma == "pt" and pt or Textos.PLACAS[pt] or pt end
end

local contagem = 0
--- cada quadro
function M.passo(dt)
	local agora = os.clock()
	ambientes(agora)
	articular(dt, agora)
	atualizarTelas(agora)
	contagem = contagem + dt
	if contagem > 0.05 then
		contagem = 0
		for a, b in pairs(brilhos) do
			if not a.Parent then brilhos[a] = nil else
				local k = 0.5 + 0.5 * math.sin(agora * 2.6 + b[3])
				b[1].BackgroundTransparency = 0.15 + 0.6 * k
				b[2].BackgroundTransparency = 0.78 + 0.2 * k
			end
		end
	end
end

--- liga tudo (uma vez). dados = planta a montar (nil = hotel)
function M.iniciar(dados)
	Planta.montar(dados)
	marcas = Estado.qualidade().marcas
	Estado.ouvir("config", M.qualidade)
	task.spawn(function()
		local h = workspace:WaitForChild("Hotel", 60)
		if not h then return end
		local salas, portas, marcas = h:WaitForChild("Salas", 30), h:WaitForChild("Portas", 30), h:WaitForChild("Marcas", 30)
		folhas = portas
		if salas then
			vigiar(salas, function(o)
				local p = o
				while p and p.Parent ~= salas do p = p.Parent end
				return p and Visibilidade[p.Name] and grupoDe({ p.Name }) or nil
			end)
		end
		if portas then
			vigiar(portas, function(o) -- a porta é vista dos dois lados
				local m = o
				while m and m.Parent ~= portas do m = m.Parent end
				if not m or not m:IsA("PVInstance") then return nil end
				local s = m:GetAttribute("Salas") -- passagem secreta: a peça não está no plano da parede
				if s then return grupoDe(s:split("|")) end
				local cf = pivoDe(m)
				local a, b = salaEm((cf * CFrame.new(0, 3, -2)).Position), salaEm((cf * CFrame.new(0, 3, 2)).Position)
				return a and b and grupoDe({ a, b }) or nil
			end)
		end
		if marcas then
			vigiar(marcas, function(o)
				if not o:IsA("Decal") or not o.Parent or not o.Parent:IsA("BasePart") then return nil end
				local a = salaEm(o.Parent.Position + o.Parent.CFrame.LookVector * 0.6)
				return a and grupoDe({ a }) or nil
			end)
		end
	end)
	aoMarcar("Placa", placa, function(p) placas[p] = nil end)
	Estado.ouvir("config", function() for p in pairs(placas) do placa(p) end end)
	aoMarcar("Articulado", artNova, artSaiu)
	aoMarcar("Coletavel", item, function(a) brilhos[a] = nil end)
	aoMarcar("Acende", tela, function(p) telas[p] = nil end)
	aoMarcar("Articulado", function(m)
		if m:GetAttribute("Peca") ~= "relogio_carrilhao" then return end
		ponteiros(m)
		m:GetAttributeChangedSignal("Hora"):Connect(function()
			local velho = m:FindFirstChild("PonteirosLocais")
			if velho then velho:Destroy() end
			ponteiros(m)
		end)
	end)
end
M.salaEm = salaEm
M._grupos = grupos

return M

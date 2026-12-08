-- Garagem do Roube um Carro (etapa B; design/plan.md §4-B, design/art-direction.md "Mapa" e "Lista de recursos-chave").
-- CONTRATO CONGELADO (etapa A): a assinatura e os campos do GarageHandle abaixo; GarageService (C) só usa isto.
--
-- GarageBuilder.build(indice: number, frame: CFrame, pai: Instance) -> GarageHandle
--   frame: centro do chão da garagem; LookVector aponta da garagem para a avenida (a entrada).
-- GarageHandle = {
--   model: Model                          -- atributos Remotes.ATRIBUTOS.Garagem (Indice já posto aqui)
--   indice: number                        -- 1..8
--   vagas: { [n] = { cf: CFrame, part: BasePart } }   -- 20 vagas; cf = onde o carro fica (centro, no chão)
--   portao: { model: Model, barreira: BasePart, setTrancado: (boolean) -> () }  -- barreira CanCollide só trancado
--   painel: BasePart                      -- SurfaceGui do painel (renda, upgrades) vai nele
--   placa: TextLabel                      -- nome do dono
--   tapetes: { coleta: BasePart, evento: BasePart }    -- Touched = coletar / prêmio do evento
--   vitrine: BasePart                     -- pedestal do carro mais raro
--   area: BasePart                        -- caixa invisível (CanCollide false) que define "dentro da garagem"
--   entrada: CFrame                       -- ponto na frente do portão (carro comprado dirige até aqui)
-- }
-- GarageBuilder.dentro(handle, pos: Vector3) -> boolean    -- pos dentro de handle.area (checagem do roubo)
--
-- EXTENSÃO ADITIVA (etapa B, aprovada; nenhum campo acima mudou):
--   portao.setAberto(boolean)   anima o portão de enrolar (TweenService); portao.aberto() -> boolean
--                               setTrancado(true) também fecha o portão; setTrancado(false) abre.
--   protecao = { part: BasePart, setAtiva(boolean), ativa() -> boolean }   campo visível (ForceField), desligado
--   dinheiroGui: TextLabel      placa de dinheiro sobre o portão (C escreve o cofre/renda)
--   botaoUpgrade: BasePart      tapete azul "MELHORIAS" com ProximityPrompt filho "Prompt"
--   expansao = { area: BasePart, setNivel(0..3), nivel() -> number }   fileiras 2..4 (reserva); o tapume fica na
--                               frente da 1ª fileira ainda não comprada (nível 0 = só a fileira 1, 6 vagas)
--   visual = { setIluminacao(0..4), iluminacao() -> number, setDecoracao({ id }), decoracao() -> { id } }
--                               (acabamento ROUBE-F1) desenha os upgrades visuais: nível de iluminação (índice em
--                               Config.UPGRADES.ILUMINACAO; mais luminárias e cor do neon por nível) e itens de
--                               Config.UPGRADES.DECORACAO (plantas, troféus, pôsteres...). Pastas "Iluminacao"/"Decoracao".
-- Vagas: fileira 1 (frente, 6 vagas) = base; fileira 2 (+4) = expansão P (10); 3 (+5) = M (15); 4 (+5) = G (20).
-- Cada vaga.part tem o atributo "Aberta" (n <= VAGAS_INICIAIS) e um TextLabel "Rotulo" (número / cadeado).
-- O painel tem um SurfaceGui "PainelGui" na face Front (virada para dentro da garagem) que C pode reaproveitar.
-- Pontos para malhas futuras: Attachments "Malha_Letreiro", "Malha_Telhado", "Malha_Portao", "Malha_Vitrine".
local TweenService = game:GetService("TweenService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local GarageBuilder = {}

GarageBuilder.LARGURA, GarageBuilder.FUNDO, GarageBuilder.ALTURA = 90, 84, 18 -- studs
GarageBuilder.PORTAO = { LARGURA = 32, ALTURA = 12, TEMPO = 0.9 } -- vão do portão e duração da animação (s)
GarageBuilder.CORES = { -- cor do time 1..8 (art-direction.md, Paleta)
	Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 160, 40), Color3.fromRGB(255, 220, 50), Color3.fromRGB(90, 210, 90),
	Color3.fromRGB(60, 180, 255), Color3.fromRGB(140, 100, 255), Color3.fromRGB(255, 110, 200), Color3.fromRGB(60, 220, 210),
}

local M = Enum.Material
local BRANCO, ESCURO = Color3.fromRGB(245, 245, 250), Color3.fromRGB(40, 42, 55)
-- Neon por item de iluminação (ids de Config.UPGRADES.ILUMINACAO; só cor, sem número de jogo)
GarageBuilder.COR_ILUMINACAO = {
	neon_azul = Color3.fromRGB(60, 180, 255), neon_rosa = Color3.fromRGB(255, 90, 200),
	neon_verde = Color3.fromRGB(80, 240, 120), neon_ouro = Color3.fromRGB(255, 200, 50),
}
local FILEIRAS = { { n = 6, z = -14 }, { n = 4, z = 1.5 }, { n = 5, z = 17 }, { n = 5, z = 32.5 } } -- frente -> fundo
local PASSO_X = 13

--- Utilitário público (também usado pelo MapBuilder): cria uma Part ancorada.
--- op = { col = bool (padrão false: decoração não colide), forma = "Cyl"|"Ball"|"Cunha", t = transparência,
---        rf = reflexo, sombra = bool }
function GarageBuilder.peca(pai: Instance, nome: string, tam: Vector3, cf: CFrame, cor: Color3, mat, op)
	op = op or {}
	local p = Instance.new(op.forma == "Cunha" and "WedgePart" or "Part")
	p.Name = nome
	if op.forma == "Cyl" then p.Shape = Enum.PartType.Cylinder elseif op.forma == "Ball" then p.Shape = Enum.PartType.Ball end
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or M.SmoothPlastic
	p.Anchored = true
	p.CanCollide = op.col == true
	if not op.col then p.CanTouch = false end
	if op.t then p.Transparency = op.t end
	if op.rf then p.Reflectance = op.rf end
	if op.sombra == false then p.CastShadow = false end
	p.Parent = pai
	return p
end
local peca = GarageBuilder.peca

--- Cilindro em pé com a base em `base` (CFrame no chão).
function GarageBuilder.poste(pai, nome, base: CFrame, altura: number, d: number, cor, mat, op)
	return peca(pai, nome, Vector3.new(altura, d, d), base * CFrame.new(0, altura / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), cor, mat, op)
end

--- Texto numa face da peça (SurfaceGui + TextLabel "Texto"); devolve o TextLabel.
function GarageBuilder.texto(part: BasePart, texto: string, cor: Color3?, face: string?, nomeGui: string?)
	local g = Instance.new("SurfaceGui")
	g.Name = nomeGui or "Gui"
	g.Face = Enum.NormalId[face or "Front"]
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 25
	g.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Name = "Texto"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texto
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = cor or BRANCO
	t.TextStrokeTransparency = 0.3
	t.Parent = g
	g.Parent = part
	return t
end
local texto = GarageBuilder.texto

local function ponto(part: BasePart, nome: string, cf: CFrame?)
	local a = Instance.new("Attachment")
	a.Name = nome
	if cf then a.CFrame = cf end
	a.Parent = part
	return a
end

--- Posição local (relativa ao frame) da vaga n: fileira 1 (frente, 6) .. fileira 4 (fundo).
function GarageBuilder.vagaLocal(n: number): CFrame
	local i = n
	for _, f in ipairs(FILEIRAS) do
		if i <= f.n then return CFrame.new((i - (f.n + 1) / 2) * PASSO_X, 0.5, f.z) end
		i -= f.n
	end
	error("vaga fora da garagem: " .. tostring(n))
end

--- Fileira (1..4) da vaga n.
function GarageBuilder.fileira(n: number): number
	local i = n
	for k, f in ipairs(FILEIRAS) do
		if i <= f.n then return k end
		i -= f.n
	end
	return #FILEIRAS
end

local function animar(inst: Instance, props, tempo: number)
	local ok, tw = pcall(function()
		return TweenService:Create(inst, TweenInfo.new(tempo, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), props)
	end)
	if ok and tw then
		tw:Play()
	else -- sem TweenService (testes offline): vai direto ao fim
		for k, v in pairs(props) do (inst :: any)[k] = v end
	end
end

local function montarVaga(m, frame, n, cor)
	local cf = frame * GarageBuilder.vagaLocal(n)
	local aberta = n <= Config.UPGRADES.VAGAS_INICIAIS
	local p = peca(m, "Vaga" .. n, Vector3.new(11, 0.2, 14), cf * CFrame.new(0, 0.1, 0), Color3.fromRGB(70, 74, 92), M.SmoothPlastic, { rf = 0.04 })
	p:SetAttribute("Aberta", aberta)
	local linha = aberta and cor or Color3.fromRGB(170, 170, 180)
	for _, sx in ipairs({ -1, 1 }) do
		peca(p, "Linha", Vector3.new(0.4, 0.06, 13), cf * CFrame.new(sx * 5.2, 0.23, 0), linha, aberta and M.Neon or M.SmoothPlastic, { sombra = false })
	end
	peca(p, "Batente", Vector3.new(6, 0.5, 0.8), cf * CFrame.new(0, 0.45, 6.2), Color3.fromRGB(255, 210, 60), M.SmoothPlastic, { sombra = false })
	local rot = texto(p, aberta and tostring(n) or ("🔒" .. n), aberta and BRANCO or Color3.fromRGB(200, 200, 210), "Top")
	rot.Name = "Rotulo"
	return { cf = cf, part = p }
end

--- Tapume de obra na frente da fileira `fila` (2..4).
local function montarTapume(m, frame, fila, nomeExp)
	local t = Instance.new("Model")
	t.Name = "Tapume" .. fila
	local z = (FILEIRAS[fila - 1].z + FILEIRAS[fila].z) / 2
	local base = frame * CFrame.new(0, 0.5, z)
	for _, sx in ipairs({ -1, 1 }) do
		peca(t, "Painel", Vector3.new(30, 7, 0.6), base * CFrame.new(sx * 28.5, 3.5, 0), Color3.fromRGB(235, 225, 200), M.SmoothPlastic, { col = true })
		peca(t, "Faixa", Vector3.new(30, 1, 0.7), base * CFrame.new(sx * 28.5, 6.5, 0), Color3.fromRGB(255, 210, 60), M.SmoothPlastic)
	end
	local placa = peca(t, "Placa", Vector3.new(27, 7, 0.6), base * CFrame.new(0, 3.5, 0), Color3.fromRGB(255, 190, 40), M.SmoothPlastic, { col = true })
	texto(placa, "🚧 EXPANSÃO " .. nomeExp .. " 🚧", ESCURO)
	for _, sx in ipairs({ -42, 42 }) do
		peca(t, "Cone", Vector3.new(1.6, 2.4, 1.6), base * CFrame.new(sx, 1.2, -2), Color3.fromRGB(255, 120, 30), M.SmoothPlastic)
	end
	t.Parent = m
	return t
end

--- Monta a garagem e devolve o GarageHandle.
function GarageBuilder.build(indice: number, frame: CFrame, pai: Instance)
	local L, F, A = GarageBuilder.LARGURA, GarageBuilder.FUNDO, GarageBuilder.ALTURA
	local G = GarageBuilder.PORTAO
	local cor = GarageBuilder.CORES[(indice - 1) % #GarageBuilder.CORES + 1]
	local corClara = cor:Lerp(Color3.new(1, 1, 1), 0.55)
	local m = Instance.new("Model")
	m.Name = "Garagem" .. indice
	m:SetAttribute("Indice", indice)
	m:SetAttribute("DonoId", 0)
	m:SetAttribute("DonoNome", "")
	m:SetAttribute("Trancada", false)
	pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end)
	local function L_(x, y, z) return frame * CFrame.new(x, y, z) end
	local fz = -F / 2 -- face da frente (portão)

	-- chão, piso interno e faixa de entrada
	local chao = peca(m, "Chao", Vector3.new(L, 1, F), frame, Color3.fromRGB(190, 195, 210), M.SmoothPlastic, { col = true })
	m.PrimaryPart = chao
	-- piso polido (escuro e com reflexo: os carros e o neon refletem)
	peca(m, "Piso", Vector3.new(L - 2, 0.06, F - 2), L_(0, 0.53, 0), Color3.fromRGB(58, 62, 80), M.SmoothPlastic, { rf = 0.22, sombra = false })
	peca(m, "Pista", Vector3.new(G.LARGURA - 2, 0.08, 20), L_(0, 0.56, fz + 10.5), corClara, M.SmoothPlastic, { sombra = false })

	-- paredes num tom claro da cor do time, rodapé brilhante na cor do time com friso neon, pilares redondos
	local alt, yP = A, 0.5 + A / 2
	local PAREDE = cor:Lerp(BRANCO, 0.6)
	local brilho = { rf = 0.3 }
	peca(m, "ParedeFundo", Vector3.new(L, alt, 1), L_(0, yP, F / 2 - 0.5), PAREDE, M.SmoothPlastic, { col = true })
	for _, sx in ipairs({ -1, 1 }) do
		peca(m, "ParedeLado", Vector3.new(1, alt, F), L_(sx * (L / 2 - 0.5), yP, 0), PAREDE, M.SmoothPlastic, { col = true })
		peca(m, "FaixaLado", Vector3.new(0.4, 4, F - 2), L_(sx * (L / 2 + 0.1), 2.5, 0), cor, M.SmoothPlastic, brilho)
		peca(m, "FrisoLado", Vector3.new(0.5, 0.4, F - 2), L_(sx * (L / 2 + 0.15), 4.7, 0), cor, M.Neon, { sombra = false })
		peca(m, "FrisoTopoLado", Vector3.new(0.5, 0.4, F - 2), L_(sx * (L / 2 + 0.15), A - 0.2, 0), cor, M.Neon, { sombra = false })
		peca(m, "CoveLado", Vector3.new(0.3, 0.4, F - 4), L_(sx * (L / 2 - 1.15), A - 0.5, 0), cor, M.Neon, { sombra = false })
		for k = -1, 1 do
			peca(m, "Janela", Vector3.new(0.3, 6, 16), L_(sx * (L / 2 + 0.1), 10, k * 24), Color3.fromRGB(150, 210, 255), M.Glass, { rf = 0.25 })
		end
	end
	peca(m, "FaixaFundo", Vector3.new(L - 2, 4, 0.4), L_(0, 2.5, F / 2 + 0.1), cor, M.SmoothPlastic, brilho)
	peca(m, "FrisoFundo", Vector3.new(L - 2, 0.4, 0.5), L_(0, 4.7, F / 2 + 0.15), cor, M.Neon, { sombra = false })
	peca(m, "CoveFundo", Vector3.new(L - 4, 0.4, 0.3), L_(0, A - 0.5, F / 2 - 1.15), cor, M.Neon, { sombra = false })
	peca(m, "RodapeDentro", Vector3.new(L - 4, 2, 0.3), L_(0, 1.5, F / 2 - 1.15), cor, M.SmoothPlastic, brilho)
	local numFundo = peca(m, "NumeroFundo", Vector3.new(14, 9, 0.3), L_(0, 11, F / 2 + 0.15) * CFrame.Angles(0, math.pi, 0), cor, M.SmoothPlastic)
	texto(numFundo, tostring(indice), BRANCO)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			GarageBuilder.poste(m, "Pilar", L_(sx * L / 2, 0, sz * F / 2), A + 1.5, 3.2, cor, M.SmoothPlastic, { col = true, rf = 0.3 })
		end
	end

	-- fachada: vitrine de vidro à esquerda, parede cheia à direita, cabeceira sobre o portão
	local gx = G.LARGURA / 2
	peca(m, "FachadaEsq1", Vector3.new(4, alt, 1), L_(-L / 2 + 2, yP, fz + 0.5), PAREDE, M.SmoothPlastic, { col = true })
	peca(m, "FachadaEsq2", Vector3.new(L / 2 - gx - 24, alt, 1), L_(-(gx + (L / 2 - gx - 24) / 2), yP, fz + 0.5), PAREDE, M.SmoothPlastic, { col = true })
	local vx0, vx1 = -L / 2 + 4, -gx - (L / 2 - gx - 24) -- vão da vitrine de vidro
	local vw, vxc = vx1 - vx0, (vx0 + vx1) / 2
	peca(m, "Peitoril", Vector3.new(vw, 1.5, 1), L_(vxc, 1.25, fz + 0.5), cor, M.SmoothPlastic, { col = true })
	peca(m, "Verga", Vector3.new(vw, A - 10.5, 1), L_(vxc, 11 + (A - 10.5) / 2, fz + 0.5), PAREDE, M.SmoothPlastic, { col = true })
	peca(m, "VidroVitrine", Vector3.new(vw, 9, 0.4), L_(vxc, 6.5, fz + 0.5), Color3.fromRGB(170, 220, 255), M.Glass, { col = true, t = 0.35, rf = 0.2 })
	peca(m, "FachadaDir", Vector3.new(L / 2 - gx, alt, 1), L_(gx + (L / 2 - gx) / 2, yP, fz + 0.5), PAREDE, M.SmoothPlastic, { col = true })
	peca(m, "FaixaFrente", Vector3.new(L / 2 - gx - 2, 4, 0.4), L_(gx + (L / 2 - gx) / 2, 2.5, fz - 0.1), cor, M.SmoothPlastic, brilho)
	peca(m, "FrisoFrente", Vector3.new(L - 2, 0.4, 0.5), L_(0, A - 0.2, fz - 0.15), cor, M.Neon, { sombra = false })
	-- moldura do portão: batentes brilhantes na cor do time com neon por dentro
	for _, sx in ipairs({ -1, 1 }) do
		peca(m, "Batente", Vector3.new(2, G.ALTURA + 2, 1.4), L_(sx * (gx + 1), 0.5 + (G.ALTURA + 2) / 2, fz - 0.1), cor, M.SmoothPlastic, { col = true, rf = 0.3 })
		peca(m, "BatenteNeon", Vector3.new(0.4, G.ALTURA + 2, 0.4), L_(sx * (gx + 0.1), 0.5 + (G.ALTURA + 2) / 2, fz - 0.7), cor, M.Neon, { sombra = false })
	end
	-- pilastras brilhantes na fachada (dividem vitrine, portão e painel) com filete neon
	for _, x in ipairs({ -L / 2 + 4, -(gx + 4) }) do
		peca(m, "Pilastra", Vector3.new(2.4, A, 1.6), L_(x, yP, fz - 0.2), cor, M.SmoothPlastic, { rf = 0.3 })
		peca(m, "PilastraNeon", Vector3.new(0.4, A - 2, 0.4), L_(x, yP, fz - 1.05), cor:Lerp(BRANCO, 0.35), M.Neon, { sombra = false })
	end
	peca(m, "VergaPortao", Vector3.new(G.LARGURA + 4, 1, 1.4), L_(0, G.ALTURA + 3, fz - 0.1), cor, M.SmoothPlastic, { rf = 0.3 })
	local yCab = 0.5 + G.ALTURA + 2
	peca(m, "Cabeceira", Vector3.new(G.LARGURA, A + 0.5 - yCab, 1), L_(0, yCab + (A + 0.5 - yCab) / 2, fz + 0.5), PAREDE, M.SmoothPlastic, { col = true })
	local dinheiroP = peca(m, "PlacaDinheiro", Vector3.new(22, 3.4, 0.4), L_(0, yCab + 2, fz - 0.2), Color3.fromRGB(30, 34, 50), M.SmoothPlastic)
	local dinheiroGui = texto(dinheiroP, "$0", Color3.fromRGB(90, 230, 110))
	dinheiroGui.Name = "Dinheiro"

	-- telhado: borda, pérgola na cor do time (céu aberto: dá para ver os carros de cima), neon no beiral
	local yT = A + 1
	peca(m, "TetoFrente", Vector3.new(L, 1, 8), L_(0, yT, fz + 4), PAREDE, M.SmoothPlastic, { col = true })
	peca(m, "TetoFundo", Vector3.new(L, 1, 8), L_(0, yT, F / 2 - 4), PAREDE, M.SmoothPlastic, { col = true })
	for _, sx in ipairs({ -1, 1 }) do
		peca(m, "TetoLado", Vector3.new(8, 1, F - 16), L_(sx * (L / 2 - 4), yT, 0), PAREDE, M.SmoothPlastic, { col = true })
		peca(m, "Beiral", Vector3.new(0.6, 0.6, F + 0.6), L_(sx * (L / 2 + 0.3), yT + 0.2, 0), cor, M.Neon, { sombra = false })
	end
	for _, sz in ipairs({ -1, 1 }) do
		peca(m, "Beiral", Vector3.new(L + 0.6, 0.6, 0.6), L_(0, yT + 0.2, sz * (F / 2 + 0.3)), cor, M.Neon, { sombra = false })
	end
	for k = 0, 6 do
		peca(m, "Pergola", Vector3.new(L - 16, 1.2, 1.6), L_(0, yT + 0.1, fz + 14 + k * 9.3), cor, M.SmoothPlastic)
	end
	local viga = peca(m, "VigaCentral", Vector3.new(2, 1.4, F - 16), L_(0, yT + 0.9, 0), BRANCO, M.SmoothPlastic)
	ponto(viga, "Malha_Telhado")
	local luz = Instance.new("PointLight")
	luz.Name = "LuzGaragem"
	luz.Range, luz.Brightness, luz.Color = 45, 1.2, Color3.fromRGB(255, 245, 225)
	luz.Parent = viga

	-- letreiro (placa do dono) em cima da fachada, com fundo neon
	-- letreiro aceso: caixa escura brilhante, moldura neon, texto na cor do time e luz de fachada
	local letreiro = peca(m, "Letreiro", Vector3.new(44, 6, 1), L_(0, yT + 3.5, fz - 0.3), Color3.fromRGB(24, 26, 40), M.SmoothPlastic, { rf = 0.2 })
	peca(m, "LetreiroNeon", Vector3.new(46, 7.4, 0.6), L_(0, yT + 3.5, fz + 0.4), cor, M.Neon, { sombra = false })
	local placa = texto(letreiro, "GARAGEM " .. indice, cor:Lerp(BRANCO, 0.25), "Front", "PlacaGui")
	placa.Name = "Placa"
	placa.TextStrokeColor3 = cor
	placa.TextStrokeTransparency = 0
	local luzPlaca = Instance.new("SurfaceLight")
	luzPlaca.Name = "LuzLetreiro"
	luzPlaca.Face, luzPlaca.Range, luzPlaca.Brightness, luzPlaca.Angle, luzPlaca.Color = Enum.NormalId.Front, 14, 3, 80, cor
	luzPlaca.Parent = letreiro
	ponto(letreiro, "Malha_Letreiro")

	-- portão de enrolar: folha (sobe para dentro do rolo), borda neon, rolo, luzes de trava, barreira invisível
	local portaoM = Instance.new("Model")
	portaoM.Name = "Portao"
	portaoM.Parent = m
	local yRolo = 0.5 + G.ALTURA + 1
	local rolo = peca(portaoM, "Rolo", Vector3.new(G.LARGURA + 2, 2.2, 2.6), L_(0, yRolo, fz), Color3.fromRGB(70, 75, 95), M.Metal)
	ponto(rolo, "Malha_Portao")
	local fechado = {
		folha = { Size = Vector3.new(G.LARGURA, G.ALTURA, 0.5), CFrame = L_(0, 0.5 + G.ALTURA / 2, fz - 0.2) },
		borda = { CFrame = L_(0, 0.8, fz - 0.2) },
	}
	local aberto_ = {
		folha = { Size = Vector3.new(G.LARGURA, 0.6, 0.5), CFrame = L_(0, yRolo, fz - 0.2) },
		borda = { CFrame = L_(0, yRolo - 1.3, fz - 0.2) },
	}
	local folha = peca(portaoM, "Folha", aberto_.folha.Size, aberto_.folha.CFrame, Color3.fromRGB(205, 212, 225), M.CorrugatedSteel)
	local borda = peca(portaoM, "Borda", Vector3.new(G.LARGURA, 0.5, 0.7), aberto_.borda.CFrame, cor, M.Neon, { sombra = false })
	local lampadas = {}
	for _, sx in ipairs({ -1, 1 }) do
		lampadas[#lampadas + 1] = peca(portaoM, "LuzTrava", Vector3.new(1.4, 1.4, 1.4), L_(sx * (gx + 1.6), G.ALTURA - 1, fz - 0.7), Color3.fromRGB(90, 230, 110), M.Neon, { forma = "Ball", sombra = false })
	end
	local barreira = peca(portaoM, "Barreira", Vector3.new(L, A, 1), L_(0, A / 2, fz), Color3.fromRGB(255, 60, 70), M.SmoothPlastic, { t = 1 })
	barreira.CanTouch = true
	local estaAberto = true
	local function setAberto(a: boolean)
		estaAberto = a
		local alvo = a and aberto_ or fechado
		animar(folha, alvo.folha, G.TEMPO)
		animar(borda, alvo.borda, G.TEMPO)
		m:SetAttribute("PortaoAberto", a)
	end
	m:SetAttribute("PortaoAberto", true)

	-- vagas (fileira 1 = base de 6; o resto fica atrás do tapume até expandir)
	local vagas = {}
	for n = 1, Config.GARAGEM.VAGAS do vagas[n] = montarVaga(m, frame, n, cor) end
	local nomes = {}
	for k, e in ipairs(Config.UPGRADES.EXPANSAO) do nomes[k] = e.nome end
	local tapumes = {}
	for fila = 2, #FILEIRAS do tapumes[fila - 1] = montarTapume(m, frame, fila, nomes[fila - 1] or "") end
	local zExp0 = (FILEIRAS[1].z + FILEIRAS[2].z) / 2
	local expArea = peca(m, "Expansao", Vector3.new(L - 2, A, F / 2 - 1 - zExp0), L_(0, 0.5 + A / 2, (zExp0 + F / 2 - 1) / 2), cor, M.SmoothPlastic, { t = 1 })
	local nivelExp = 0
	local function setNivel(n: number)
		nivelExp = math.max(0, math.min(#tapumes, math.floor(n)))
		for k, t in ipairs(tapumes) do t.Parent = (k == nivelExp + 1) and m or nil end
		m:SetAttribute("Expansao", nivelExp)
	end
	setNivel(0)

	-- vitrine (pedestal do carro mais raro) atrás do vidro, com spots
	local vit = peca(m, "Vitrine", Vector3.new(14, 1.2, 14), L_(-31, 1.1, fz + 11), Color3.fromRGB(250, 250, 255), M.SmoothPlastic, { col = true, rf = 0.08 })
	ponto(vit, "Malha_Vitrine", CFrame.new(0, 0.6, 0))
	for _, d in ipairs({ { 0, 7.1, 14.4, 0.5 }, { 0, -7.1, 14.4, 0.5 }, { 7.1, 0, 0.5, 14.4 }, { -7.1, 0, 0.5, 14.4 } }) do
		peca(vit, "Aro", Vector3.new(d[3], 0.4, d[4]), vit.CFrame * CFrame.new(d[1], 0.45, d[2]), cor, M.Neon, { sombra = false })
	end
	for _, sx in ipairs({ -1, 1 }) do
		local base = L_(-31 + sx * 8.5, 0.5, fz + 18)
		GarageBuilder.poste(vit, "PosteSpot", base, 9, 0.6, ESCURO, M.Metal)
		local cab = peca(vit, "Spot", Vector3.new(1.4, 1.4, 1.4), base * CFrame.new(0, 9.2, 0), Color3.fromRGB(255, 250, 220), M.Neon, { forma = "Ball", sombra = false })
		local s = Instance.new("SpotLight")
		s.Face, s.Angle, s.Range, s.Brightness = Enum.NormalId.Bottom, 60, 16, 2
		s.Parent = cab
	end

	-- painel do dono (face Front para dentro), tapetes e botão de melhorias, à direita do portão
	local painelMold = peca(m, "PainelMoldura", Vector3.new(26, 11, 0.6), L_(30.5, 7.5, fz + 1.4), cor, M.SmoothPlastic)
	local painel = peca(m, "Painel", Vector3.new(24, 9, 0.5), L_(30.5, 7.5, fz + 1.9) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(30, 34, 50), M.SmoothPlastic)
	local pg = texto(painel, "PAINEL DO DONO", BRANCO, "Front", "PainelGui")
	pg.Size = UDim2.fromScale(1, 0.35)
	local sub = Instance.new("TextLabel")
	sub.Name = "Info"
	sub.Size, sub.Position = UDim2.fromScale(1, 0.55), UDim2.fromScale(0, 0.4)
	sub.BackgroundTransparency, sub.TextScaled, sub.Font = 1, true, Enum.Font.GothamBold
	sub.Text, sub.TextColor3 = "Renda: $0/s", Color3.fromRGB(90, 230, 110)
	sub.Parent = pg.Parent
	ponto(painelMold, "Malha_Painel")
	local function tapete(nome, x, c, txt, w)
		w = w or 8
		local t = peca(m, nome, Vector3.new(w, 0.3, 7), L_(x, 0.65, fz + 14), c, M.SmoothPlastic, { col = false })
		t.CanTouch = true
		peca(t, "Moldura", Vector3.new(w + 0.6, 0.2, 7.6), L_(x, 0.6, fz + 14), ESCURO, M.SmoothPlastic, { sombra = false })
		texto(t, txt, BRANCO, "Top").Rotation = 180
		return t
	end
	local coleta = tapete("TapeteColeta", 23, Color3.fromRGB(80, 220, 100), "COLETAR")
	local evento = tapete("TapeteEvento", 32, Color3.fromRGB(255, 190, 40), "PRÊMIO")
	local botao = tapete("BotaoUpgrade", 40.5, Color3.fromRGB(60, 150, 255), "MELHORIAS", 6)
	local consol = GarageBuilder.poste(botao, "Console", L_(40.5, 0.6, fz + 16.5), 3, 2.2, ESCURO, M.Metal)
	peca(botao, "Botao", Vector3.new(0.6, 1.8, 1.8), consol.CFrame * CFrame.new(1.7, 0, 0), Color3.fromRGB(60, 150, 255), M.Neon, { forma = "Cyl", sombra = false })
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Prompt"
	prompt.ActionText, prompt.ObjectText = "Melhorias", "Garagem " .. indice
	prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0, 10, false
	prompt.Parent = botao

	-- campo de proteção (desligado: invisível e sem colisão; o servidor decide quem passa)
	local campo = peca(m, "CampoProtecao", Vector3.new(L + 6, A + 8, F + 6), L_(0, (A + 8) / 2, 0), cor, M.ForceField, { t = 1, sombra = false })
	campo.CanQuery = false
	local campoAtivo = false

	-- caixas invisíveis: área (dentro da garagem)
	local area = peca(m, "Area", Vector3.new(L, A, F), L_(0, A / 2, 0), cor, M.SmoothPlastic, { t = 1 })
	area.CanQuery = false

	-- pátio na frente (fora da área): entrada de carro, gramados, árvore, canteiro, postes e totem
	local pz0, pz1 = fz - 0.5, fz - 38 -- até a calçada da avenida
	local pzc, pzl = (pz0 + pz1) / 2, pz0 - pz1
	peca(m, "Entrada", Vector3.new(G.LARGURA + 2, 0.3, pzl), L_(0, 0.15, pzc), Color3.fromRGB(205, 205, 215), M.SmoothPlastic, { col = true, rf = 0.03 })
	for k = 0, 2 do
		peca(m, "Seta", Vector3.new(6, 0.06, 2), L_(0, 0.33, pz1 + 8 + k * 9) * CFrame.Angles(0, math.rad(35), 0) * CFrame.new(-2.4, 0, 0), corClara, M.SmoothPlastic, { sombra = false })
		peca(m, "Seta", Vector3.new(6, 0.06, 2), L_(0, 0.33, pz1 + 8 + k * 9) * CFrame.Angles(0, math.rad(-35), 0) * CFrame.new(2.4, 0, 0), corClara, M.SmoothPlastic, { sombra = false })
	end
	for _, sx in ipairs({ -1, 1 }) do
		local gxc = sx * (gx + 1 + (L / 2 - gx - 1) / 2)
		local gw = L / 2 - gx - 1
		peca(m, "Gramado", Vector3.new(gw, 0.5, pzl), L_(gxc, 0.25, pzc), Color3.fromRGB(110, 210, 90), M.SmoothPlastic)
		peca(m, "MeioFio", Vector3.new(0.8, 0.7, pzl), L_(sx * (gx + 1.4), 0.35, pzc), BRANCO, M.SmoothPlastic)
		local tb = L_(gxc + sx * 4, 0.5, pz1 + 10)
		GarageBuilder.poste(m, "Tronco", tb, 6, 1.4, Color3.fromRGB(130, 90, 60), M.SmoothPlastic)
		peca(m, "Copa", Vector3.new(9, 8, 9), tb * CFrame.new(0, 8.5, 0), Color3.fromRGB(60, 170, 80), M.SmoothPlastic, { forma = "Ball" })
		peca(m, "Copa", Vector3.new(6, 5.5, 6), tb * CFrame.new(1.5, 11.5, 1), Color3.fromRGB(90, 200, 90), M.SmoothPlastic, { forma = "Ball" })
		local cb = L_(gxc - sx * 3, 0.5, pz0 - 6)
		peca(m, "Canteiro", Vector3.new(18, 1, 4), cb, Color3.fromRGB(150, 110, 80), M.SmoothPlastic)
		for f = -2, 2 do
			local fc = ({ Color3.fromRGB(255, 110, 150), Color3.fromRGB(255, 220, 60), Color3.fromRGB(180, 120, 255) })[(f + indice) % 3 + 1]
			peca(m, "Flor", Vector3.new(2.2, 2.2, 2.2), cb * CFrame.new(f * 3.5, 1, 0), fc, M.SmoothPlastic, { forma = "Ball", sombra = false })
		end
		local pb = L_(sx * (gx + 3), 0.5, pz1 + 3)
		GarageBuilder.poste(m, "Poste", pb, 12, 0.7, ESCURO, M.Metal)
		local lamp = peca(m, "Lampada", Vector3.new(1.8, 1.8, 1.8), pb * CFrame.new(0, 12.4, 0), Color3.fromRGB(255, 240, 190), M.Neon, { forma = "Ball", sombra = false })
		if sx == 1 then
			local pl = Instance.new("PointLight")
			pl.Range, pl.Brightness, pl.Color = 22, 1, Color3.fromRGB(255, 230, 180)
			pl.Parent = lamp
		end
	end
	local tot = L_(gx + 14, 0.5, pz1 + 4)
	peca(m, "TotemBase", Vector3.new(7, 1, 3), tot * CFrame.new(0, 0.5, 0), ESCURO, M.SmoothPlastic)
	local totem = peca(m, "Totem", Vector3.new(5, 8, 1.4), tot * CFrame.new(0, 5, 0), cor, M.SmoothPlastic)
	texto(totem, tostring(indice), BRANCO)

	-- upgrades visuais (acabamento ROUBE-F1): iluminação por nível e itens de decoração, redesenhados em pastas próprias
	local pastaIlum = Instance.new("Folder")
	pastaIlum.Name = "Iluminacao"
	pastaIlum.Parent = m
	local pastaDeco = Instance.new("Folder")
	pastaDeco.Name = "Decoracao"
	pastaDeco.Parent = m
	local nivelIlum, decoAtual = 0, {}
	local function setIluminacao(n: number)
		local lista = Config.UPGRADES.ILUMINACAO
		nivelIlum = math.max(0, math.min(#lista, math.floor(tonumber(n) or 0)))
		pastaIlum:ClearAllChildren()
		m:SetAttribute("NivelLuz", nivelIlum)
		if nivelIlum == 0 then return end
		local c = GarageBuilder.COR_ILUMINACAO[lista[nivelIlum].id] or cor
		-- nível 1+: neon de chão no contorno; 2+: segunda faixa (sanca) na cor; luminárias = 2 × nível
		for _, sx in ipairs({ -1, 1 }) do
			peca(pastaIlum, "NeonChao", Vector3.new(0.5, 0.2, F - 6), L_(sx * (L / 2 - 2.2), 0.62, 0), c, M.Neon, { sombra = false })
		end
		peca(pastaIlum, "NeonChao", Vector3.new(L - 6, 0.2, 0.5), L_(0, 0.62, F / 2 - 2.2), c, M.Neon, { sombra = false })
		if nivelIlum >= 2 then
			for _, sx in ipairs({ -1, 1 }) do
				peca(pastaIlum, "Sanca", Vector3.new(0.3, 0.5, F - 4), L_(sx * (L / 2 - 1.15), A - 2, 0), c, M.Neon, { sombra = false })
			end
		end
		local zs = { -14, 17, 1.5, 32.5 }
		for k = 1, 2 * nivelIlum do
			local x = (k % 2 == 1) and -19.5 or 19.5
			local z = zs[math.floor((k - 1) / 2) + 1]
			peca(pastaIlum, "Cabo", Vector3.new(0.2, 4, 0.2), L_(x, yT - 2, z), ESCURO, M.Metal, { sombra = false })
			local b = peca(pastaIlum, "Luminaria", Vector3.new(2.2, 1.2, 2.2), L_(x, yT - 4.4, z), c, M.Neon, { forma = "Ball", sombra = false })
			local pl = Instance.new("PointLight")
			pl.Range, pl.Brightness, pl.Color = 18, 1.4, c
			pl.Parent = b
		end
		if nivelIlum >= #lista then -- topo: holofotes dourados na vitrine
			for _, sx in ipairs({ -1, 1 }) do
				local h = peca(pastaIlum, "Holofote", Vector3.new(1.6, 1.6, 1.6), L_(-31 + sx * 6, yT - 1.5, fz + 11), c, M.Neon, { forma = "Ball", sombra = false })
				local sl = Instance.new("SpotLight")
				sl.Face, sl.Angle, sl.Range, sl.Brightness, sl.Color = Enum.NormalId.Bottom, 50, 22, 3, c
				sl.Parent = h
			end
		end
	end

	-- cada item de Config.UPGRADES.DECORACAO tem lugar fixo (corredores das paredes e parede do fundo, fora das vagas)
	local ZD = { -18, 0, 16, 32 }
	local XE, XD, ZF = -(L / 2 - 3.2), L / 2 - 3.2, F / 2 - 1.3
	local DECOR = {
		vaso = function(f) -- duas plantas em vaso
			for _, z in ipairs({ ZD[1] - 2, ZD[1] + 2 }) do
				peca(f, "Vaso", Vector3.new(2.4, 2.2, 2.4), L_(XE, 1.6, z), Color3.fromRGB(200, 110, 70), M.SmoothPlastic)
				peca(f, "Planta", Vector3.new(3.4, 3.4, 3.4), L_(XE, 4, z), Color3.fromRGB(70, 180, 80), M.SmoothPlastic, { forma = "Ball" })
				peca(f, "Folha", Vector3.new(2.2, 2.2, 2.2), L_(XE + 0.4, 5.8, z + 0.3), Color3.fromRGB(110, 215, 100), M.SmoothPlastic, { forma = "Ball" })
			end
		end,
		placa_neon = function(f) -- pôster neon na parede do fundo
			local p = peca(f, "PlacaNeon", Vector3.new(12, 5, 0.3), L_(-22, 10, ZF), Color3.fromRGB(20, 20, 34), M.SmoothPlastic)
			peca(f, "Moldura", Vector3.new(12.6, 5.6, 0.2), L_(-22, 10, ZF + 0.2), Color3.fromRGB(255, 90, 200), M.Neon, { sombra = false })
			texto(p, "TURBO!", Color3.fromRGB(255, 120, 220), "Front")
		end,
		cone = function(f)
			for k = -1, 1 do
				peca(f, "Cone", Vector3.new(1.4, 2.4, 1.4), L_(XD, 1.7, ZD[1] + k * 2.2), Color3.fromRGB(255, 120, 30), M.SmoothPlastic)
				peca(f, "Faixa", Vector3.new(1.5, 0.4, 1.5), L_(XD, 1.9, ZD[1] + k * 2.2), BRANCO, M.SmoothPlastic, { sombra = false })
			end
		end,
		pneus = function(f) -- pilha de pneus
			for k = 0, 2 do
				peca(f, "Pneu", Vector3.new(1.1, 3.4, 3.4), L_(XE, 1.1 + k * 1.1, ZD[2]) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(35, 35, 40), M.SmoothPlastic, { forma = "Cyl" })
			end
			peca(f, "Calota", Vector3.new(0.2, 1.6, 1.6), L_(XE, 3.8, ZD[2]) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(210, 210, 220), M.Metal, { forma = "Cyl" })
		end,
		bandeira = function(f) -- bandeira quadriculada (pôster) na parede do fundo
			for i = 0, 5 do
				for j = 0, 2 do
					peca(f, "Xadrez", Vector3.new(1.4, 1.4, 0.2), L_(18 + i * 1.4, 8.6 + j * 1.4, ZF), ((i + j) % 2 == 0) and BRANCO or ESCURO, M.SmoothPlastic, { sombra = false })
				end
			end
			peca(f, "Mastro", Vector3.new(0.3, 6, 0.3), L_(17, 8.5, ZF), Color3.fromRGB(200, 200, 210), M.Metal)
		end,
		luminaria = function(f) -- luminária de chão
			GarageBuilder.poste(f, "Haste", L_(XD, 0.5, ZD[2]), 7, 0.4, ESCURO, M.Metal)
			local cup = peca(f, "Cupula", Vector3.new(2.6, 1.6, 2.6), L_(XD, 8, ZD[2]), Color3.fromRGB(255, 240, 200), M.Neon, { forma = "Ball", sombra = false })
			local pl = Instance.new("PointLight")
			pl.Range, pl.Brightness, pl.Color = 14, 1.2, Color3.fromRGB(255, 230, 180)
			pl.Parent = cup
		end,
		sofa = function(f)
			local c = Color3.fromRGB(150, 70, 200)
			peca(f, "Assento", Vector3.new(3, 1.4, 8), L_(XE, 1.4, ZD[3]), c, M.Fabric)
			peca(f, "Encosto", Vector3.new(1, 3, 8), L_(XE - 1.2, 2.6, ZD[3]), c, M.Fabric)
			for _, sz in ipairs({ -1, 1 }) do peca(f, "Braco", Vector3.new(3, 2.2, 0.8), L_(XE, 1.8, ZD[3] + sz * 4), c:Lerp(ESCURO, 0.3), M.Fabric) end
		end,
		maquina_refri = function(f) -- máquina de refrigerante iluminada
			peca(f, "Maquina", Vector3.new(3, 7, 4), L_(XD, 4, ZD[3]), Color3.fromRGB(230, 40, 50), M.SmoothPlastic, { col = true, rf = 0.2 })
			peca(f, "Vitrine", Vector3.new(0.2, 4, 2.6), L_(XD - 1.55, 4.8, ZD[3]), Color3.fromRGB(150, 230, 255), M.Neon, { sombra = false })
		end,
		estatua = function(f) -- estátua dourada de carro sobre pedestal
			peca(f, "Pedestal", Vector3.new(3.4, 3, 3.4), L_(XE, 2, ZD[4]), BRANCO, M.Marble)
			peca(f, "Corpo", Vector3.new(2.2, 1.2, 3.4), L_(XE, 4.1, ZD[4]), Color3.fromRGB(255, 200, 60), M.Metal, { rf = 0.3 })
			peca(f, "Cabine", Vector3.new(1.8, 0.9, 1.8), L_(XE, 5, ZD[4] - 0.2), Color3.fromRGB(255, 215, 90), M.Metal, { rf = 0.3 })
		end,
		fonte = function(f)
			peca(f, "Bacia", Vector3.new(1.4, 5, 5), L_(XD, 1.2, ZD[4]) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(200, 205, 220), M.Marble, { forma = "Cyl" })
			peca(f, "Agua", Vector3.new(0.2, 4.2, 4.2), L_(XD, 1.95, ZD[4]) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(90, 200, 255), M.Glass, { forma = "Cyl", t = 0.2, rf = 0.3 })
			peca(f, "Jato", Vector3.new(0.6, 3, 0.6), L_(XD, 3.5, ZD[4]), Color3.fromRGB(170, 230, 255), M.Neon, { sombra = false, t = 0.3 })
		end,
		trofeu_prata = function(f) GarageBuilder.trofeu(f, L_(-6, 0, ZF - 0.8), Color3.fromRGB(215, 220, 235)) end,
		trofeu_ouro = function(f) GarageBuilder.trofeu(f, L_(6, 0, ZF - 0.8), Color3.fromRGB(255, 200, 50)) end,
	}
	local CORES_POSTER = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(60, 180, 255), Color3.fromRGB(255, 200, 50), Color3.fromRGB(150, 100, 255) }
	local function setDecoracao(lista)
		pastaDeco:ClearAllChildren()
		decoAtual = {}
		local n = 0
		for _, id in ipairs(lista or {}) do
			if DECOR[id] and not table.find(decoAtual, id) then
				local f = Instance.new("Model")
				f.Name = "Deco_" .. id
				DECOR[id](f)
				f.Parent = pastaDeco
				table.insert(decoAtual, id)
				n += 1
			end
		end
		-- pôsteres de carro nas paredes laterais: 1 a cada 3 itens (até 4)
		for k = 1, math.min(4, math.floor(n / 3)) do
			local sx = (k % 2 == 1) and -1 or 1
			local z = (k <= 2) and 8 or 24
			peca(pastaDeco, "Poster", Vector3.new(0.2, 5, 7), L_(sx * (L / 2 - 1.1), 11, z), CORES_POSTER[k], M.SmoothPlastic)
			peca(pastaDeco, "PosterCarro", Vector3.new(0.25, 1.6, 4.6), L_(sx * (L / 2 - 1.2), 10.4, z), BRANCO, M.SmoothPlastic, { sombra = false })
			peca(pastaDeco, "PosterRoda", Vector3.new(0.3, 1.2, 1.2), L_(sx * (L / 2 - 1.25), 9.6, z - 1.4) * CFrame.Angles(0, math.pi / 2, 0), ESCURO, M.SmoothPlastic, { forma = "Cyl", sombra = false })
			peca(pastaDeco, "PosterRoda", Vector3.new(0.3, 1.2, 1.2), L_(sx * (L / 2 - 1.25), 9.6, z + 1.4) * CFrame.Angles(0, math.pi / 2, 0), ESCURO, M.SmoothPlastic, { forma = "Cyl", sombra = false })
		end
		table.sort(decoAtual)
		m:SetAttribute("NivelDeco", #decoAtual)
	end
	setIluminacao(0)
	setDecoracao({})

	m.Parent = pai
	local handle
	handle = {
		model = m, indice = indice, vagas = vagas, painel = painel, placa = placa, area = area,
		portao = {
			model = portaoM, barreira = barreira,
			setTrancado = function(t: boolean)
				barreira.CanCollide = t
				m:SetAttribute("Trancada", t)
				for _, l in ipairs(lampadas) do l.Color = t and Color3.fromRGB(255, 60, 70) or Color3.fromRGB(90, 230, 110) end
				setAberto(not t)
			end,
			setAberto = setAberto,
			aberto = function() return estaAberto end,
		},
		tapetes = { coleta = coleta, evento = evento },
		vitrine = vit,
		entrada = L_(0, 0.5, fz - 10),
		protecao = {
			part = campo,
			setAtiva = function(a: boolean)
				campoAtivo = a
				campo.Transparency = a and 0.15 or 1
				m:SetAttribute("Protegida", a)
			end,
			ativa = function() return campoAtivo end,
		},
		dinheiroGui = dinheiroGui,
		botaoUpgrade = botao,
		expansao = { area = expArea, setNivel = setNivel, nivel = function() return nivelExp end },
		visual = {
			setIluminacao = setIluminacao, iluminacao = function() return nivelIlum end,
			setDecoracao = setDecoracao, decoracao = function() return table.clone(decoAtual) end,
		},
	}
	return handle
end

--- Troféu (base, haste e taça) com o pé em `base`.
function GarageBuilder.trofeu(pai, base: CFrame, c: Color3)
	peca(pai, "Base", Vector3.new(2.4, 1, 2.4), base * CFrame.new(0, 1, 0), Color3.fromRGB(40, 42, 55), M.SmoothPlastic)
	peca(pai, "Haste", Vector3.new(0.6, 1.4, 0.6), base * CFrame.new(0, 2.2, 0), c, M.Metal, { rf = 0.4 })
	peca(pai, "Taca", Vector3.new(2.2, 2, 2.2), base * CFrame.new(0, 3.8, 0), c, M.Metal, { forma = "Ball", rf = 0.4 })
	for _, sx in ipairs({ -1, 1 }) do
		peca(pai, "Alca", Vector3.new(0.4, 1.2, 0.4), base * CFrame.new(sx * 1.4, 3.9, 0), c, M.Metal, { rf = 0.4, sombra = false })
	end
end

--- pos está dentro da área da garagem?
function GarageBuilder.dentro(handle, pos: Vector3): boolean
	local rel = handle.area.CFrame:PointToObjectSpace(pos)
	local s = handle.area.Size
	return math.abs(rel.X) <= s.X / 2 and math.abs(rel.Y) <= s.Y / 2 and math.abs(rel.Z) <= s.Z / 2
end

return GarageBuilder

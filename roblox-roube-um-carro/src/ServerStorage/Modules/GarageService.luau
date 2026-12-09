-- Dono das garagens (design/plan.md §2 e §4-C; brief.md §1 e §5). Story: ROUBE-C.
-- Usa só o GarageHandle da etapa B (GarageBuilder). Garagem livre ao entrar, solta ao sair; carros nas vagas com
-- uid; portão trancado e campo de proteção; vagas abertas e expansão conforme os upgrades do save.
-- Carro de cada vaga: Model do CarBuilder (contrato) com atributos Remotes.ATRIBUTOS.CarroNaVaga e o
-- ProximityPrompt "RoubarPrompt" (segurar; HoldDuration = Roubo.tempoRoubo). Reserva: caixa, se o CarBuilder falhar.
local RS = game:GetService("ReplicatedStorage")
local Modules = script.Parent

local Config = require(RS.Shared.Config)
local CarCatalog = require(RS.Shared.CarCatalog)
local Economia = require(RS.Shared.Economia)
local Roubo = require(RS.Shared.Roubo)
local GarageBuilder = require(Modules.GarageBuilder)
local CarBuilder = require(Modules.CarBuilder)

local GarageService = {}

--- Ajustes técnicos (não de economia).
GarageService.AJUSTES = { PROMPT_DISTANCIA = Config.ROUBO.DISTANCIA_MAX, NASCER_DENTRO = 20 }

local ctx
local handles = {} -- [indice] = GarageHandle
local donoDe = {} -- [indice] = Player
local garagemDe = {} -- [Player] = indice
local modelos = {} -- [uid] = { model, plr, vaga }

function GarageService.iniciar(c)
	ctx = c
	handles = c.mapa.garagens
	for _, h in ipairs(handles) do
		local pasta = Instance.new("Folder")
		pasta.Name = "Carros"
		pasta.Parent = h.model
		h.model:SetAttribute("TravaAte", 0)
		h.model:SetAttribute("EscudoAte", 0)
		h.placa.Text = "LIVRE"
		h.dinheiroGui.Text = ""
		h.tapetes.coleta.Touched:Connect(function(hit)
			local plr = GarageService.jogadorDe(hit)
			if plr and donoDe[h.indice] == plr and ctx.renda then ctx.renda.coletar(plr) end
		end)
		h.tapetes.evento.Touched:Connect(function(hit)
			local plr = GarageService.jogadorDe(hit)
			if plr and donoDe[h.indice] == plr and ctx.eventos then ctx.eventos.premio(plr) end
		end)
	end
end

--- O jogador dono de uma parte do personagem (ou nil).
function GarageService.jogadorDe(hit)
	local ch = hit and hit.Parent
	if not ch then return nil end
	return game:GetService("Players"):GetPlayerFromCharacter(ch)
end

--- Monta o Model do carro pelo contrato do CarBuilder; se ele falhar, uma caixa na cor do carro (mesmo contrato).
function GarageService.montarModelo(def, cf: CFrame, opts)
	local ok, m = pcall(CarBuilder.build, def, cf, opts)
	if ok and m and m.PrimaryPart then return m end
	opts = opts or {}
	local esc = opts.escala or 1
	m = Instance.new("Model")
	m.Name = def.id
	local corpo = Instance.new("Part")
	corpo.Name = "Corpo"
	corpo.Size = Vector3.new(6, 3, 12) * esc
	corpo.CFrame = cf * CFrame.new(0, 1.5 * esc, 0)
	corpo.Color = def.cores.principal
	corpo.Anchored = opts.ancorado ~= false
	corpo.Parent = m
	m.PrimaryPart = corpo
	m:SetAttribute("CarroId", def.id)
	m:SetAttribute("Raridade", def.raridade)
	if opts.uid then m:SetAttribute("Uid", opts.uid) end
	if opts.donoId then m:SetAttribute("DonoId", opts.donoId) end
	return m
end

-- ---------------------------------------------------------------- dono

--- Dá a primeira garagem livre ao jogador. Devolve o handle ou nil (servidor cheio).
function GarageService.atribuir(plr)
	if garagemDe[plr] then return handles[garagemDe[plr]] end
	for i, h in ipairs(handles) do
		if not donoDe[i] then
			donoDe[i], garagemDe[plr] = plr, i
			h.model:SetAttribute("DonoId", plr.UserId)
			h.model:SetAttribute("DonoNome", plr.DisplayName or plr.Name)
			h.placa.Text = plr.DisplayName or plr.Name
			return h
		end
	end
	return nil
end

--- Solta a garagem: tira os carros, destranca, apaga o campo e volta ao estado livre.
function GarageService.liberar(plr)
	local i = garagemDe[plr]
	if not i then return end
	local h = handles[i]
	for uid, reg in pairs(modelos) do
		if reg.plr == plr then reg.model:Destroy() modelos[uid] = nil end
	end
	h.portao.setTrancado(false)
	h.protecao.setAtiva(false)
	for k, v in pairs({ DonoId = 0, DonoNome = "", TravaAte = 0, EscudoAte = 0 }) do h.model:SetAttribute(k, v) end
	h.placa.Text = "LIVRE"
	h.dinheiroGui.Text = ""
	h.expansao.setNivel(0)
	if h.visual then h.visual.setIluminacao(0) h.visual.setDecoracao({}) end
	h.model:SetAttribute("Iluminacao", 0)
	h.model:SetAttribute("Decoracao", "")
	donoDe[i], garagemDe[plr] = nil, nil
end

function GarageService.de(plr) local i = garagemDe[plr] return i and handles[i] end
function GarageService.dono(indice: number) return donoDe[indice] end
function GarageService.handles() return handles end

--- Onde o jogador nasce: dentro da própria garagem.
function GarageService.nascimento(plr): CFrame?
	local h = GarageService.de(plr)
	return h and h.entrada * CFrame.new(0, 3, GarageService.AJUSTES.NASCER_DENTRO)
end

--- A garagem (handle) em que a posição está, ou nil.
function GarageService.garagemEm(pos: Vector3)
	for _, h in ipairs(handles) do
		if GarageBuilder.dentro(h, pos) then return h end
	end
	return nil
end

-- ---------------------------------------------------------------- vagas e carros

--- Primeira vaga aberta e vazia (1..upgrades.vagas), ou nil (garagem cheia).
function GarageService.vagaLivre(plr): number?
	local d = ctx.dados.get(plr)
	if not d then return nil end
	local usadas = {}
	for _, c in pairs(d.carros) do usadas[c.vaga] = true end
	for n = 1, d.upgrades.vagas do
		if not usadas[n] then return n end
	end
	return nil
end

--- Põe o Model do carro uid na vaga dele (dados do save).
function GarageService.colocar(plr, uid: string)
	local d, h = ctx.dados.get(plr), GarageService.de(plr)
	local c = d and d.carros[uid]
	if not c or not h then return nil end
	if modelos[uid] then modelos[uid].model:Destroy() end
	local def = CarCatalog.get(c.id)
	local vaga = h.vagas[c.vaga]
	local m = GarageService.montarModelo(def, vaga.cf, { uid = uid, donoId = plr.UserId })
	m:SetAttribute("Uid", uid)
	m:SetAttribute("CarroId", def.id)
	m:SetAttribute("DonoId", plr.UserId)
	m:SetAttribute("Vaga", c.vaga)
	m:SetAttribute("SendoRoubado", false)
	if Config.RECURSOS.rouboPvP then -- v2 (G2): sem roubo entre jogadores, sem o prompt "ROUBAR" nos carros da base
		local p = Instance.new("ProximityPrompt")
		p.Name = "RoubarPrompt"
		p.ActionText = "ROUBAR"
		p.ObjectText = def.nome
		p.HoldDuration = Roubo.tempoRoubo(def.raridade, d.upgrades.portao or 0)
		p.MaxActivationDistance = GarageService.AJUSTES.PROMPT_DISTANCIA
		p.RequiresLineOfSight = false
		p.Parent = m.PrimaryPart
		p.PromptButtonHoldBegan:Connect(function(ladrao) if ctx.roubo then ctx.roubo.comecar(ladrao, uid) end end)
		p.PromptButtonHoldEnded:Connect(function(ladrao) if ctx.roubo then ctx.roubo.soltar(ladrao) end end)
		p.Triggered:Connect(function(ladrao) if ctx.roubo then ctx.roubo.conferir(ladrao) end end)
	end
	m.Parent = h.model.Carros
	modelos[uid] = { model = m, plr = plr, vaga = c.vaga }
	return m
end

--- Põe todos os carros do save nas vagas e aplica os upgrades (entrada do jogador).
function GarageService.montarTudo(plr)
	local d = ctx.dados.get(plr)
	if not d then return end
	GarageService.aplicarUpgrades(plr)
	for uid in pairs(d.carros) do GarageService.colocar(plr, uid) end
end

--- Novo carro na primeira vaga livre: save + Model. Devolve uid, vaga ou nil, "garagem_cheia".
--- origem/tipo (opcionais, acabamento ROUBE-F1): de onde o carro vem ("esteira" com a posição da unidade; sem origem =
--- portão da garagem). O servidor põe o carro JÁ na vaga (CFrame final); os atributos ChegadaTipo/ChegadaDe/
--- ChegadaPortao/ChegadaEm só deixam o cliente (UI/Chegada) animar a chegada localmente.
function GarageService.adicionarCarro(plr, carroId: string, uid: string?, origem: Vector3?, tipo: string?)
	local vaga = GarageService.vagaLivre(plr)
	if not vaga then return nil, "garagem_cheia" end
	local novo = ctx.dados.addCarro(plr, carroId, vaga, uid)
	if not novo then return nil, "invalido" end
	local m = GarageService.colocar(plr, novo)
	local h = GarageService.de(plr)
	if m and h then
		m:SetAttribute("ChegadaTipo", tipo or "portao")
		m:SetAttribute("ChegadaPortao", h.entrada.Position)
		m:SetAttribute("ChegadaDe", origem or h.entrada.Position)
		m:SetAttribute("ChegadaEm", ctx.agora())
	end
	return novo, vaga
end

--- Tira o Model (o save é com PlayerData.tirarCarro).
function GarageService.removerModelo(uid: string)
	local reg = modelos[uid]
	if reg then reg.model:Destroy() modelos[uid] = nil end
end

--- { model, plr, vaga } do carro uid na garagem, ou nil.
function GarageService.carro(uid: string) return modelos[uid] end

--- Vagas abertas (atributo "Aberta" e rótulo) e nível da expansão conforme o save. HoldDuration dos prompts segue o portão.
function GarageService.aplicarUpgrades(plr)
	local d, h = ctx.dados.get(plr), GarageService.de(plr)
	if not d or not h then return end
	h.expansao.setNivel(d.upgrades.expansao)
	for n, v in pairs(h.vagas) do
		local aberta = n <= d.upgrades.vagas
		v.part:SetAttribute("Aberta", aberta)
		local rot = v.part:FindFirstChild("Rotulo", true)
		local lbl = rot and (rot:IsA("TextLabel") and rot or rot:FindFirstChildWhichIsA("TextLabel", true))
		if lbl then lbl.Text = aberta and tostring(n) or ("🔒" .. n) end
	end
	h.model:SetAttribute("NivelPortao", d.upgrades.portao)
	h.model:SetAttribute("Iluminacao", d.upgrades.iluminacao)
	local decs = {}
	for id in pairs(d.upgrades.decoracao) do table.insert(decs, id) end
	table.sort(decs)
	h.model:SetAttribute("Decoracao", table.concat(decs, ","))
	if h.visual then
		h.visual.setIluminacao(d.upgrades.iluminacao or 0)
		h.visual.setDecoracao(decs)
	end
	for uid, reg in pairs(modelos) do
		if reg.plr == plr then
			local p = reg.model.PrimaryPart and reg.model.PrimaryPart:FindFirstChild("RoubarPrompt")
			local def = CarCatalog.get(reg.model:GetAttribute("CarroId"))
			if p and def then p.HoldDuration = Roubo.tempoRoubo(def.raridade, d.upgrades.portao) end
		end
	end
	local cheia = GarageService.vagaLivre(plr) == nil and d.upgrades.vagas >= Config.UPGRADES.VAGAS_MAX
	if cheia and ctx.progresso then ctx.progresso.conquista(plr, "garagem_cheia") end
	return Economia.tetoVagas(d.upgrades.expansao)
end

-- ---------------------------------------------------------------- portão e proteção (visual + atributos)

--- Tranca até `ate` (relógio ctx.agora); o passo destranca quando vence.
function GarageService.trancar(plr, ate: number)
	local h = GarageService.de(plr)
	if not h then return end
	h.model:SetAttribute("TravaAte", ate)
	h.portao.setTrancado(true)
end

--- Liga/desliga o campo de proteção e publica EscudoAte (escudo, proteção pós-roubo ou de novato).
function GarageService.passo(agora: number)
	for i, h in ipairs(handles) do
		local plr = donoDe[i]
		if plr then
			if h.model:GetAttribute("Trancada") and agora >= (h.model:GetAttribute("TravaAte") or 0) then
				h.portao.setTrancado(false)
			end
			local ate = ctx.roubo and ctx.roubo.protegidoAte(plr, agora) or 0
			if ate ~= h.model:GetAttribute("EscudoAte") then h.model:SetAttribute("EscudoAte", ate) end
			local ativa = agora < ate
			if ativa ~= h.protecao.ativa() then h.protecao.setAtiva(ativa) end
		end
	end
end

return GarageService

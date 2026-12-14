-- Wild Waters: spawner e serviço dos barcos (servidor autoritativo). Story: WILD-FATIA.
-- - Prompt "Pegar barco" na doca -> um barco por jogador (pedir de novo troca o barco), espera entre pedidos, teto por
--   servidor, vaga livre ao lado da doca; senta o jogador no assento. Sai do jogo -> barco some.
-- - Dono de rede = piloto (o cliente roda Shared/ControleBarco); sem piloto = servidor roda a física (Heartbeat).
-- - Só o dono pilota (outro jogador é tirado do assento). Velocidade suspeita ou NaN -> servidor retoma/remove.
-- - WILD-EXPERIENCIA: o barco aparece na vaga ao lado do píer; prompt "Embarcar" (dono -> assento do piloto) e "Sentar"
--   (qualquer um -> Passageiro). Saiu do assento (botão Sair, pulo, intruso tirado, barco removido) -> o personagem vai
--   para o ponto seguro (Shared/Experiencia.saidaBarco: píer se perto, senão em pé no convés; nunca na água).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local ControleBarco = require(RS.Shared.ControleBarco)
local Experiencia = require(RS.Shared.Experiencia)
local Loja = require(RS.Shared.Loja)
local Terreno = require(RS.Shared.Terreno)
local S, B, D = Config.SPAWNER, Config.BARCO, Config.DOCA
local Barcos = {}

local ctx, pasta
local porJogador = {} -- plr -> Model
local ultimoPedido = {} -- plr -> tempo
local criar = nil -- function(cf) -> Model, origem
local function adiar(f) if ctx.adiar then ctx.adiar(f) else task.defer(f) end end

local function uid(plr) return (type(plr) == "table" or typeof(plr) == "Instance") and plr.UserId or nil end

--- Quantos barcos existem.
function Barcos.total()
	local n = 0
	for _ in pairs(porJogador) do n = n + 1 end
	return n
end
--- Barco do jogador (ou nil).
function Barcos.de(plr) return porJogador[plr] end

--- WILD-BARCOS: a vaga (CFrame do jon14) ajustada ao barco P: mesma borda esquerda, mesma popa, calado do barco.
local function vagaDoBarco(cf, P)
	local pg = P.PEGADA
	return cf * CFrame.new(pg.X - B.CASCO.X / 2, B.CALADO - P.CALADO_ALVO, B.CASCO.Z / 2 - pg.Z1)
end

--- Retângulo XZ (x0, x1, z0, z1) da pegada P de um barco em cf (origem no fundo), com folga f.
local function retangulo(cf, P, f)
	local pg = P.PEGADA
	local c = cf * Vector3.new(0, 0, (pg.Z0 + pg.Z1) / 2)
	local hx, hz = pg.X, (pg.Z1 - pg.Z0) / 2
	local r, l = cf.RightVector, cf.LookVector
	local ex = math.abs(r.X) * hx + math.abs(l.X) * hz + f
	local ez = math.abs(r.Z) * hx + math.abs(l.Z) * hz + f
	return c.X - ex, c.X + ex, c.Z - ez, c.Z + ez
end
local function cruza(a0, a1, a2, a3, b0, b1, b2, b3) return a0 < b1 and b0 < a1 and a2 < b3 and b2 < a3 end

--- A pegada do barco em cf está livre (píer, outros barcos) e com água embaixo do casco?
local function cabe(cf, P)
	local x0, x1, z0, z1 = retangulo(cf, P, D.VAGA_FOLGA)
	for _, a in ipairs(ctx.areasDoca or {}) do
		if cruza(x0, x1, z0, z1, a.x0, a.x1, a.z0, a.z1) then return false end
	end
	for _, b in pairs(porJogador) do
		local c = b.PrimaryPart
		if c then
			local Pb = Loja.paramsBarco(b:GetAttribute("Barco"))
			local cfb = c.CFrame * CFrame.new(0, -c.Size.Y / 2, 0)
			if cruza(x0, x1, z0, z1, retangulo(cfb, Pb, 0)) then return false end
		end
	end
	if P.DADOS then -- barco novo: o fundo não pode encostar no leito (os pontos de empuxo e os cantos da caixa)
		local fundo = cf.Position.Y - D.VAGA_FUNDO_LIVRE
		local h = P.CASCO / 2
		local pts = { Vector3.new(-h.X, 0, -h.Z), Vector3.new(h.X, 0, -h.Z), Vector3.new(-h.X, 0, h.Z), Vector3.new(h.X, 0, h.Z) }
		for _, p in ipairs(P.PONTOS) do table.insert(pts, p) end
		for _, p in ipairs(pts) do
			local w = cf * p
			local chao = Terreno.coluna(w.X, w.Z)
			if chao > fundo + p.Y then return false end
		end
	end
	return true
end

--- Primeira vaga onde o barco P cabe (barco novo: desliza para o rio até DESLIZAR_MAX). -> CFrame | nil
local function vagaLivre(P, vagas)
	for _, cf0 in ipairs(vagas or ctx.vagas or {}) do
		local cf = vagaDoBarco(cf0, P)
		local passos = P.DADOS and D.VAGA_DESLIZAR_MAX or 0
		for i = 0, passos do
			local c = cf * CFrame.new(0, 0, -i)
			if cabe(c, P) then return c end
		end
	end
	return nil
end

-- WILD-LOJAS: o barco do catálogo pode ter mais passageiros (Passageiro, Passageiro2, ...)
local function bancos(b)
	local t = { b:FindFirstChild("Assento") }
	for _, s in ipairs(b:GetChildren()) do
		if s:IsA("Seat") and s.Name:sub(1, 10) == "Passageiro" then table.insert(t, s) end
	end
	return t
end

--- Põe o personagem do humanoid no lugar seguro de saída do barco b. -> CFrame, "doca" | "convés" | nil
function Barcos.desembarcar(hum, b)
	local ch = hum and hum.Parent
	local casco = b and b.PrimaryPart
	if not (ch and casco) or (hum.Health or 100) <= 0 then return nil end
	local cf, onde = Experiencia.saidaBarco(casco.CFrame, ctx.areasDoca, b:GetAttribute("Conves"))
	ch:PivotTo(cf)
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	if hrp then hrp.AssemblyLinearVelocity = Vector3.new() end
	return cf, onde
end

--- Remove o barco do jogador (se houver); quem estava sentado vai para o lugar seguro antes.
function Barcos.remover(plr)
	local b = porJogador[plr]
	porJogador[plr] = nil
	if b then
		ControleBarco.esquecer(b)
		for _, s in pairs(bancos(b)) do
			local hum = s.Occupant
			if hum then
				local w = s:FindFirstChild("SeatWeld")
				if w then w:Destroy() end
				hum.Sit = false
				Barcos.desembarcar(hum, b)
			end
		end
		b:Destroy()
	end
end

--- Prompt Embarcar/Sentar. papel = "piloto" (só o dono) | "passageiro"; banco = o Seat do prompt (padrão: Passageiro).
--- -> true | false, motivo
function Barcos.embarcar(plr, b, papel, banco)
	local ch = plr and plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or (hum.Health or 100) <= 0 then return false, "invalido" end
	if papel == "piloto" and b:GetAttribute("Dono") ~= plr.UserId then return false, "barco_de_outro" end
	local seat = papel == "piloto" and b:FindFirstChild("Assento") or banco or b:FindFirstChild("Passageiro")
	if not seat then return false, "invalido" end
	if seat.Occupant then return false, "ocupado_banco" end
	seat:Sit(hum)
	return true
end

local function piloto(b)
	local seat = b:FindFirstChild("Assento")
	local hum = seat and seat.Occupant
	if not hum then return nil, nil end
	return Players:GetPlayerFromCharacter(hum.Parent), hum
end

local function ocupanteMudou(b, dono)
	local plr, hum = piloto(b)
	local casco = b.PrimaryPart
	ControleBarco.esquecer(b)
	if hum and plr ~= dono then
		local w = b:FindFirstChild("Assento"):FindFirstChild("SeatWeld")
		if w then w:Destroy() end
		hum.Sit = false
		plr = nil
	end
	b:SetAttribute("Piloto", plr and plr.UserId or 0)
	pcall(function() casco:SetNetworkOwner(plr) end)
end

--- Pedido de barco (prompt). agora = tempo do servidor. -> true, Model | false, motivo ("espera" | "limite" | "sem_vaga" | "invalido")
--- WILD-REGIAO2: vagas = CFrames de outra doca (doca da pousada do lago); nil = as da doca do rio.
function Barcos.pedir(plr, agora, vagas)
	if not uid(plr) then return false, "invalido" end
	agora = agora or ctx.agora()
	if ultimoPedido[plr] and agora - ultimoPedido[plr] < S.ESPERA then return false, "espera" end
	if not porJogador[plr] and Barcos.total() >= S.MAX_SERVIDOR then return false, "limite" end
	Barcos.remover(plr) -- um por jogador: o antigo some antes de achar vaga
	local escolhido = ctx.barcoEscolhido and ctx.barcoEscolhido(plr) or nil -- WILD-LOJAS: o barco escolhido na loja
	local cf = vagaLivre(Loja.paramsBarco(escolhido), vagas) -- WILD-BARCOS: vaga do tamanho do barco
	if not cf then return false, "sem_vaga" end
	ultimoPedido[plr] = agora
	local b = criar(cf, escolhido)
	b.Name = "Barco_" .. tostring(plr.UserId)
	b:SetAttribute("Dono", plr.UserId)
	b:SetAttribute("Piloto", 0)
	b.Parent = pasta
	porJogador[plr] = b
	local seat = b:FindFirstChild("Assento")
	seat:GetPropertyChangedSignal("Occupant"):Connect(function() ocupanteMudou(b, plr) end)
	-- quem sai de um banco vai para o lugar seguro (depois que o Roblox solta a solda do assento)
	for _, s in pairs(bancos(b)) do
		local ultimo = nil
		local pr = s:FindFirstChild(s.Name == "Assento" and "Embarcar" or "Sentar", true)
		s:GetPropertyChangedSignal("Occupant"):Connect(function()
			local hum = s.Occupant
			if pr then pr.Enabled = hum == nil end
			if hum == nil and ultimo then
				local h = ultimo
				adiar(function() if b.Parent and not h.SeatPart then Barcos.desembarcar(h, b) end end)
			end
			ultimo = hum
		end)
		if pr then
			local papel = s.Name == "Assento" and "piloto" or "passageiro"
			pr.Triggered:Connect(function(quem)
				local ok, mot = Barcos.embarcar(quem, b, papel, s)
				if not ok and ctx.aviso and mot ~= "invalido" then ctx.aviso(quem, mot) end
			end)
		end
	end
	pcall(function() b.PrimaryPart:SetNetworkOwner(nil) end)
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if S.SENTAR and hum and hum.Health > 0 then
		pcall(function() seat:Sit(hum) end)
	end
	return true, b
end

--- WILD-REGIAO2: outra doca com spawner (prompt dela): as áreas pisáveis entram na saída segura e o barco nasce nas
--- vagas dela. -> true, Model | false, motivo (avisa o jogador como o prompt do rio)
local areasExtra = {}
function Barcos.pedirNaDoca(plr, vagas, areas)
	if ctx and areas and not areasExtra[areas] then
		areasExtra[areas] = true
		ctx.areasDoca = ctx.areasDoca or {}
		for _, a in ipairs(areas) do table.insert(ctx.areasDoca, a) end
	end
	local ok, r = Barcos.pedir(plr, nil, vagas)
	if ctx and ctx.aviso and typeof(plr) == "Instance" then ctx.aviso(plr, ok and "barco_pronto" or r) end
	return ok, r
end

--- Jogador saiu: barco e estado somem.
function Barcos.sair(plr)
	Barcos.remover(plr)
	ultimoPedido[plr] = nil
end

local function invalido(v) return v ~= v or math.abs(v) > 1e6 end
--- Um passo do servidor: física dos barcos sem piloto; vigia os pilotados.
function Barcos.passo(dt, t)
	for plr, b in pairs(porJogador) do
		local casco = b.PrimaryPart
		if not (casco and b.Parent) then
			porJogador[plr] = nil
		else
			local p = casco.Position
			if invalido(p.X) or invalido(p.Y) or invalido(p.Z) or p.Y < Config.MUNDO.FUNDO_Y - 30 then
				warn("[Barcos] barco de " .. tostring(plr.Name) .. " saiu do mundo; removido")
				Barcos.remover(plr)
			elseif (b:GetAttribute("Piloto") or 0) == 0 then
				ControleBarco.passo(b, dt, 0, 0, t)
			else
				local v = casco.AssemblyLinearVelocity
				local vmax = b:GetAttribute("VMax") or B.VMAX
				if v.Magnitude > vmax * B.VELOCIDADE_SUSPEITA then
					casco.AssemblyLinearVelocity = v.Unit * vmax
				end
			end
		end
	end
end

--- iniciar(ctx): ctx.barcoEscolhido(plr)? -> id do catálogo (WILD-LOJAS), ctx.agora, ctx.vagas (CFrames), ctx.prompt (ProximityPrompt), ctx.aviso(plr, chave), ctx.criarBarco?,
--- ctx.areasDoca (Experiencia.areasDoca; saída no píer), ctx.adiar? (padrão task.defer)
function Barcos.iniciar(c)
	ctx = c
	criar = c.criarBarco or require(script.Parent.BarcoModelo).criar
	porJogador, ultimoPedido, areasExtra = {}, {}, {}
	pasta = workspace:FindFirstChild("Barcos") or Instance.new("Folder")
	pasta.Name = "Barcos"
	pasta.Parent = workspace
	if c.prompt then
		c.prompt.Triggered:Connect(function(plr)
			local ok, r = Barcos.pedir(plr)
			if c.aviso then c.aviso(plr, ok and "barco_pronto" or r) end
		end)
	end
	return Barcos
end

return Barcos

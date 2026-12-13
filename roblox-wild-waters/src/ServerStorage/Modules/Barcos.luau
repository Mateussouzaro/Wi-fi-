-- Wild Waters: spawner e serviço dos barcos (servidor autoritativo). Story: WILD-FATIA.
-- - Prompt "Pegar barco" na doca -> um barco por jogador (pedir de novo troca o barco), espera entre pedidos, teto por
--   servidor, vaga livre ao lado da doca; senta o jogador no assento. Sai do jogo -> barco some.
-- - Dono de rede = piloto (o cliente roda Shared/ControleBarco); sem piloto = servidor roda a física (Heartbeat).
-- - Só o dono pilota (outro jogador é tirado do assento). Velocidade suspeita ou NaN -> servidor retoma/remove.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local ControleBarco = require(RS.Shared.ControleBarco)
local S, B = Config.SPAWNER, Config.BARCO
local Barcos = {}

local ctx, pasta
local porJogador = {} -- plr -> Model
local ultimoPedido = {} -- plr -> tempo
local criar = nil -- function(cf) -> Model, origem

local function uid(plr) return (type(plr) == "table" or typeof(plr) == "Instance") and plr.UserId or nil end

--- Quantos barcos existem.
function Barcos.total()
	local n = 0
	for _ in pairs(porJogador) do n = n + 1 end
	return n
end
--- Barco do jogador (ou nil).
function Barcos.de(plr) return porJogador[plr] end

local function vagaLivre()
	for _, cf in ipairs(ctx.vagas or {}) do
		local ocupada = false
		for _, b in pairs(porJogador) do
			local c = b.PrimaryPart
			if c and (c.Position - cf.Position).Magnitude < B.CASCO.X + 0.5 then ocupada = true end
		end
		if not ocupada then return cf end
	end
	return nil
end

--- Remove o barco do jogador (se houver).
function Barcos.remover(plr)
	local b = porJogador[plr]
	porJogador[plr] = nil
	if b then
		ControleBarco.esquecer(b)
		b:Destroy()
	end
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
function Barcos.pedir(plr, agora)
	if not uid(plr) then return false, "invalido" end
	agora = agora or ctx.agora()
	if ultimoPedido[plr] and agora - ultimoPedido[plr] < S.ESPERA then return false, "espera" end
	if not porJogador[plr] and Barcos.total() >= S.MAX_SERVIDOR then return false, "limite" end
	Barcos.remover(plr) -- um por jogador: o antigo some antes de achar vaga
	local cf = vagaLivre()
	if not cf then return false, "sem_vaga" end
	ultimoPedido[plr] = agora
	local b = criar(cf)
	b.Name = "Barco_" .. tostring(plr.UserId)
	b:SetAttribute("Dono", plr.UserId)
	b:SetAttribute("Piloto", 0)
	b.Parent = pasta
	porJogador[plr] = b
	local seat = b:FindFirstChild("Assento")
	seat:GetPropertyChangedSignal("Occupant"):Connect(function() ocupanteMudou(b, plr) end)
	pcall(function() b.PrimaryPart:SetNetworkOwner(nil) end)
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if S.SENTAR and hum and hum.Health > 0 then
		pcall(function() seat:Sit(hum) end)
	end
	return true, b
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
				if v.Magnitude > B.VMAX * B.VELOCIDADE_SUSPEITA then
					casco.AssemblyLinearVelocity = v.Unit * B.VMAX
				end
			end
		end
	end
end

--- iniciar(ctx): ctx.agora, ctx.vagas (CFrames), ctx.prompt (ProximityPrompt), ctx.aviso(plr, chave), ctx.criarBarco?
function Barcos.iniciar(c)
	ctx = c
	criar = c.criarBarco or require(script.Parent.BarcoModelo).criar
	porJogador, ultimoPedido = {}, {}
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

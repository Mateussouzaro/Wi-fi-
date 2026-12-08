-- Sniper (v2, plan-v2 §2; design/brief-v2.md §1.6 e §2; Story: ROUBE-V2-G2): 3 policiais nos poleiros dos telhados
-- (Corredor: faixas 3, 6, 9; cada um cobre Config.SNIPER.POLEIROS[k].de..ate). Só mira em quem CARREGA um carro, está
-- numa faixa do alcance, não está atordoado nem imune e é visível (raycast). Mira LASER s (atributo MiraEm; o cliente
-- desenha o laser em UI/Ameacas), depois atira: raycast NA HORA (cobertura salva). Acerto = atordoar ATORDOA s +
-- empurrão IMPULSO (studs/s, para longe do sniper) + imune IMUNE s. Recarga RECARGA s depois de cada tiro.
-- Atributos do Model: Remotes.ATRIBUTOS.Sniper (+ TiroEm, Acertou para o clarão do tiro no cliente).
-- Raycast injetável: ctx.raycast(origem, direcao, params) (testes); padrão workspace:Raycast.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Faixas = require(RS.Shared.Faixas)

local S = Config.SNIPER
local Sniper = {}

local ctx = nil
local pasta = nil
local snipers = {} -- [k] = { k, de, ate, olho: Vector3, model, alvo, miraEm, recargaAte }
local imune = {} -- [plr] = tempo do servidor
local ultimo = -math.huge

local function posDe(plr)
	local ch = plr and plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	return hrp and hrp.Position, ch
end

--- Escolha pura do alvo. cands = { { plr, faixa, dist, visivel, imuneAte, atordoado } }; -> plr mais perto ou nil.
function Sniper.escolher(s, cands, agora: number)
	local melhor, md = nil, math.huge
	for _, c in ipairs(cands) do
		local ok = c.faixa and c.faixa >= s.de and c.faixa <= s.ate and c.visivel and not c.atordoado and (c.imuneAte or 0) <= agora
		if ok and c.dist < md then melhor, md = c.plr, c.dist end
	end
	return melhor
end

--- Empurrão do tiro: horizontal para longe do olho, com uma parte para cima (Config.LOOP.SNIPER_CIMA), módulo IMPULSO.
function Sniper.empurrao(olho: Vector3, alvo: Vector3): Vector3
	local h = Vector3.new(alvo.X - olho.X, 0, alvo.Z - olho.Z)
	if h.Magnitude < 1e-3 then h = Vector3.new(0, 0, 1) end
	local dir = h.Unit
	local cima = Config.LOOP.SNIPER_CIMA
	return (dir * (1 - cima) + Vector3.new(0, cima, 0)) * S.IMPULSO
end

local function corredorCf()
	local c = ctx.mapa and ctx.mapa.corredor
	return (c and c.cf) or CFrame.new()
end

--- Faixa da posição (pelo Z no corredor) ou nil.
function Sniper.faixaDe(pos: Vector3): number?
	return Faixas.faixaDoZ(corredorCf():PointToObjectSpace(pos).Z)
end

--- Linha de visão do olho até o personagem (nada além do próprio alvo no caminho).
function Sniper.visivel(s, pos: Vector3, ch): boolean
	local dir = pos - s.olho
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local fora = { s.model, pasta }
	for _, n in ipairs({ "Donos", "Lonas" }) do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(fora, f) end
	end
	params.FilterDescendantsInstances = fora
	local hit
	if ctx.raycast then hit = ctx.raycast(s.olho, dir, params) else hit = workspace:Raycast(s.olho, dir, params) end
	if not hit or not hit.Instance then return true end
	return ch ~= nil and hit.Instance:IsDescendantOf(ch)
end

-- ------------------------------------------------------------------ modelo do policial (peças ancoradas)
local function peca(m, nome, tam, cf, cor, mat)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

--- Policial deitado/agachado no poleiro, olhando corredor adentro (cf = pé, LookVector para o corredor).
function Sniper.modelo(k: number, cf: CFrame)
	local m = Instance.new("Model")
	m.Name = "Sniper" .. k
	local azul, pele, preto = Color3.fromRGB(30, 50, 120), Color3.fromRGB(240, 200, 160), Color3.fromRGB(25, 25, 30)
	local corpo = peca(m, "Corpo", Vector3.new(2, 2, 1.2), cf * CFrame.new(0, 2.2, 0), azul)
	m.PrimaryPart = corpo
	peca(m, "Pernas", Vector3.new(2, 1.2, 2.2), cf * CFrame.new(0, 0.6, 0.4), Color3.fromRGB(20, 30, 70))
	local cabeca = peca(m, "Cabeca", Vector3.new(1.2, 1.2, 1.2), cf * CFrame.new(0, 3.8, 0), pele)
	cabeca.Shape = Enum.PartType.Ball
	peca(m, "Quepe", Vector3.new(1.5, 0.45, 1.5), cf * CFrame.new(0, 4.45, 0), azul)
	peca(m, "Aba", Vector3.new(1.2, 0.12, 0.7), cf * CFrame.new(0, 4.25, -0.85), preto)
	peca(m, "Distintivo", Vector3.new(0.4, 0.4, 0.1), cf * CFrame.new(0.5, 2.6, -0.65), Color3.fromRGB(255, 210, 60), Enum.Material.Neon)
	peca(m, "Oculos", Vector3.new(1.1, 0.25, 0.1), cf * CFrame.new(0, 3.9, -0.6), preto, Enum.Material.Glass)
	peca(m, "Braco", Vector3.new(0.7, 0.7, 2), cf * CFrame.new(0.7, 2.8, -1), azul)
	local arma = peca(m, "Rifle", Vector3.new(0.35, 0.45, 4.2), cf * CFrame.new(0.4, 3.1, -2.4), preto, Enum.Material.Metal)
	peca(m, "Luneta", Vector3.new(0.3, 0.3, 1.1), cf * CFrame.new(0.4, 3.5, -2), preto, Enum.Material.Metal)
	local cano = Instance.new("Attachment")
	cano.Name = "Cano"
	cano.Position = Vector3.new(0, 0, -2.1)
	cano.Parent = arma
	local luz = Instance.new("PointLight")
	luz.Name = "Luz"
	luz.Color = Color3.fromRGB(255, 40, 40)
	luz.Range = 8
	luz.Brightness = 0
	luz.Parent = arma
	return m
end

local function publicar(s)
	s.model:SetAttribute("MiraEm", s.miraEm or 0)
	s.model:SetAttribute("AlvoId", s.alvo and s.alvo.UserId or 0)
	s.model:SetAttribute("RecargaAte", s.recargaAte or 0)
end

function Sniper.iniciar(c)
	ctx = c
	snipers, imune, ultimo = {}, {}, -math.huge
	local telhados = c.mapa and (c.mapa.telhados or (c.mapa.corredor and c.mapa.corredor.telhados)) or {}
	pasta = workspace:FindFirstChild("Snipers") or Instance.new("Folder")
	pasta.Name = "Snipers"
	pasta.Parent = workspace
	for k, t in ipairs(telhados) do
		local cf = t.cf or (corredorCf() * CFrame.new(t.pos))
		local m = Sniper.modelo(k, cf)
		m:SetAttribute("Poleiro", k)
		m.Parent = pasta
		local olho = t.olho or (cf.Position + Vector3.new(0, 3, 0))
		snipers[k] = { k = k, de = t.de, ate = t.ate, olho = olho, model = m, recargaAte = 0 }
		publicar(snipers[k])
	end
end

--- Estado interno do poleiro k (testes).
function Sniper.de(k: number) return snipers[k] end

--- Alvo atual do poleiro k (Player ou nil).
function Sniper.alvo(k: number)
	return snipers[k] and snipers[k].alvo
end

local function candidatos(s, agora)
	local t = {}
	if not ctx.carregar then return t end
	for plr in pairs(ctx.carregar.carregadores()) do
		local pos, ch = posDe(plr)
		if pos then
			local faixa = Sniper.faixaDe(pos)
			local dentro = faixa and faixa >= s.de and faixa <= s.ate
			table.insert(t, { plr = plr, faixa = faixa, dist = (pos - s.olho).Magnitude, imuneAte = imune[plr],
				atordoado = ctx.carregar.atordoado(plr, agora), visivel = dentro and Sniper.visivel(s, pos, ch) or false })
		end
	end
	return t
end

local function disparar(s, agora)
	local plr = s.alvo
	local pos, ch = posDe(plr)
	local acertou = pos ~= nil and ctx.carregar.carregando(plr) ~= nil and Sniper.visivel(s, pos, ch)
	if acertou then
		ctx.carregar.atordoar(plr, S.ATORDOA, Sniper.empurrao(s.olho, pos), agora, "sniper")
		imune[plr] = agora + S.ATORDOA + S.IMUNE
	end
	s.model:SetAttribute("TiroEm", agora)
	s.model:SetAttribute("Acertou", acertou)
	s.alvo, s.miraEm, s.recargaAte = nil, nil, agora + S.RECARGA
	publicar(s)
	return acertou
end

--- Passo (Heartbeat, limitado a Config.SNIPER.HZ).
function Sniper.passo(agora: number)
	if agora - ultimo < 1 / S.HZ then return end
	ultimo = agora
	for _, s in pairs(snipers) do
		if s.alvo then
			local pos = posDe(s.alvo)
			local faixa = pos and Sniper.faixaDe(pos)
			local valido = pos and ctx.carregar.carregando(s.alvo) and faixa and faixa >= s.de and faixa <= s.ate
			if not valido then
				s.alvo, s.miraEm = nil, nil
				publicar(s)
			elseif agora >= s.miraEm + S.LASER then
				disparar(s, agora)
			end
		elseif agora >= (s.recargaAte or 0) then
			local plr = Sniper.escolher(s, candidatos(s, agora), agora)
			if plr then
				s.alvo, s.miraEm = plr, agora
				publicar(s)
			end
		end
	end
	for plr, ate in pairs(imune) do if ate <= agora then imune[plr] = nil end end
end

--- O jogador saiu: os snipers que miravam nele largam a mira.
function Sniper.sair(plr)
	imune[plr] = nil
	for _, s in pairs(snipers) do
		if s.alvo == plr then s.alvo, s.miraEm = nil, nil publicar(s) end
	end
end

return Sniper

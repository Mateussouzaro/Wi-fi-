-- VooChave (v3; Story: ROUBE-V3-VOO): o jogador VOA até onde a chave pousou, em vez de andar. Servidor autoritativo:
-- Arremesso.soltar chama comecar() (estado "espera": controles travados enquanto a chave voa); quando a chave pousa
-- (Shared/Voo.duracaoChave), decola: o servidor vira dono da física da HumanoidRootPart (SetNetworkOwner(nil)), põe o
-- personagem num grupo de colisão que não colide com nada (não trava em prédio nem cobertura), PlatformStand, e
-- AlignPosition + AlignOrientation rígidos seguem o arco de Shared/Voo.cframe a cada Heartbeat (desvio > DESVIO_MAX =
-- recoloca). No fim pousa EXATO no destino (PivotTo + velocidade zero), devolve a física ao jogador, destrava e pega o
-- carro sozinho (Carregar.pegar: a lona é revelada ali mesmo). Personagem que some/morre no meio: cancela e destrava.
-- Atributos do jogador: Remotes.ATRIBUTOS.JogadorVoo (o cliente desenha pose, rastro, câmera e poeira: UI/Voo, UI/Poses).
-- Raycast injetável: ctx.raycast(origem, direcao, params) (testes); padrão workspace:Raycast.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Voo = require(RS.Shared.Voo)

local V = Config.VOO
local VooChave = {}
VooChave.TRANSICOES = Voo.TRANSICOES

local ctx = nil
local voos = {} -- [plr] = { estado, pontoId, ponto: Vector3, inicio, ch, salvo, de, ate, h, t0, dur, fim, anexo, ap, ao, grupos }
local grupoOk = false

local function setA(plr, k, v) if plr and plr.SetAttribute then plr:SetAttribute(k, v) end end
local function partes(plr)
	local ch = plr and plr.Character
	return ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid"), ch
end

local function mudar(v, novo)
	if not Voo.pode(v.estado, novo) then error("VooChave: transição inválida " .. v.estado .. " -> " .. novo) end
	v.estado = novo
end

function VooChave.iniciar(c)
	ctx = c
	voos = {}
	grupoOk = pcall(function()
		local PS = game:GetService("PhysicsService")
		if not PS:IsCollisionGroupRegistered(V.GRUPO) then PS:RegisterCollisionGroup(V.GRUPO) end
		for _, g in ipairs(PS:GetRegisteredCollisionGroups()) do PS:CollisionGroupSetCollidable(V.GRUPO, g.name, false) end
	end)
end

--- Estado do voo do jogador: "livre" | "espera" | "voando".
function VooChave.estado(plr): string
	local v = voos[plr]
	return v and v.estado or "livre"
end

--- O jogador está esperando a chave ou voando (controles travados)?
function VooChave.ocupado(plr): boolean
	return voos[plr] ~= nil
end

--- Dados do voo (testes): a tabela interna ou nil.
function VooChave.de(plr) return voos[plr] end

--- Altura da HumanoidRootPart acima do chão (HipHeight + metade da HRP; R6 usa QUADRIL_R6).
function VooChave.alturaRaiz(hrp, hum): number
	local hh = hum and hum.HipHeight or 0
	local r6 = hum and hum.RigType == Enum.HumanoidRigType.R6
	if r6 or type(hh) ~= "number" or hh <= 0 then hh = V.QUADRIL_R6 end
	local meio = (hrp and hrp.Size and hrp.Size.Y or 2) / 2
	return hh + meio
end

local function raycast(origem, dir, params)
	if ctx.raycast then return ctx.raycast(origem, dir, params) end
	return workspace:Raycast(origem, dir, params)
end

--- Y do chão no ponto (raio para baixo ignorando personagem, lonas, donos, snipers e efeitos); sem chão = ponto.Y.
function VooChave.chao(ponto: Vector3, ch): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local fora = {}
	if ch then table.insert(fora, ch) end
	for _, n in ipairs({ "Lonas", "Donos", "Snipers", "ChavesFX" }) do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(fora, f) end
	end
	params.FilterDescendantsInstances = fora
	local ok, hit = pcall(raycast, ponto + Vector3.new(0, V.SONDA, 0), Vector3.new(0, -2 * V.SONDA, 0), params)
	if ok and hit and hit.Position then return hit.Position.Y end
	return ponto.Y
end

-- ------------------------------------------------------------------ travar / destravar
local function travar(v, hum)
	if not hum then return end
	v.salvo = { ws = hum.WalkSpeed, jp = hum.JumpPower, jh = hum.JumpHeight, rot = hum.AutoRotate }
	hum.WalkSpeed, hum.JumpPower, hum.JumpHeight, hum.AutoRotate = 0, 0, 0, false
end

local function destravar(v, hum)
	local s = v.salvo
	if not (hum and s) then return end
	hum.WalkSpeed = s.ws or Config.CARREGAR.VELOCIDADE_NORMAL
	if s.jp ~= nil then hum.JumpPower = s.jp end
	if s.jh ~= nil then hum.JumpHeight = s.jh end
	hum.AutoRotate = s.rot ~= false
	v.salvo = nil
end

local function soltarFisica(plr, v, hrp, hum)
	for _, o in ipairs({ v.ap, v.ao, v.anexo }) do pcall(function() o:Destroy() end) end
	v.ap, v.ao, v.anexo = nil, nil, nil
	for p, g in pairs(v.grupos or {}) do pcall(function() p.CollisionGroup = g end) end
	v.grupos = nil
	if hum then hum.PlatformStand = false end
	if hrp then
		pcall(function() hrp.AssemblyLinearVelocity = Vector3.new() end)
		pcall(function() hrp.AssemblyAngularVelocity = Vector3.new() end)
		local ok = pcall(function() hrp:SetNetworkOwner(plr) end)
		if not ok then pcall(function() hrp:SetNetworkOwnershipAuto() end) end
	end
end

local function publicarFim(plr, agora, pousou)
	setA(plr, "Voando", false)
	setA(plr, "VooFim", 0)
	setA(plr, "VooInicio", 0)
	if pousou then setA(plr, "VooPousoEm", agora) end
end

--- Cancela o voo (personagem sumiu/morreu, saiu): solta a física e destrava. Não pega o carro.
function VooChave.cancelar(plr, motivo: string?)
	local v = voos[plr]
	if not v then return end
	voos[plr] = nil
	local hrp, hum, ch = partes(plr)
	if ch ~= v.ch then hrp, hum = nil, nil end
	if v.estado == "voando" then soltarFisica(plr, v, hrp, hum) end
	destravar(v, hum)
	mudar(v, "livre")
	publicarFim(plr, ctx and ctx.agora() or 0, false)
	v.motivo = motivo
end

-- ------------------------------------------------------------------ começar, decolar, pousar
--- A chave de plr foi aceita no ponto (Ponto do Arremesso): trava os controles e decola em `inicio` (a chave pousa).
--- -> ok, motivo
function VooChave.comecar(plr, ponto, agora: number, inicio: number?)
	if voos[plr] then return false, "voando" end
	local hrp, hum, ch = partes(plr)
	if not (hrp and ponto and ponto.mundo) then return false, "invalido" end
	local v = { estado = "livre", pontoId = ponto.id, ponto = ponto.mundo, inicio = inicio or agora, ch = ch }
	mudar(v, "espera")
	voos[plr] = v
	travar(v, hum)
	setA(plr, "Voando", true)
	setA(plr, "VooInicio", v.inicio)
	setA(plr, "VooFim", 0)
	return true
end

local function decolar(plr, v, agora)
	local hrp, hum, ch = partes(plr)
	v.de = hrp.Position
	local chao = VooChave.chao(v.ponto, ch)
	local pe = Voo.destino(Vector3.new(v.ponto.X, chao, v.ponto.Z), v.de)
	v.ate = pe + Vector3.new(0, VooChave.alturaRaiz(hrp, hum), 0)
	local dist = (v.ate - v.de).Magnitude
	v.dur, v.h, v.t0 = Voo.duracao(dist), Voo.altura(dist), agora
	v.fim = agora + v.dur
	mudar(v, "voando")
	-- física: servidor dono, sem colisão, sem controle do Humanoid, preso ao arco
	pcall(function() hrp:SetNetworkOwner(nil) end)
	if grupoOk then
		v.grupos = {}
		for _, p in ipairs(ch:GetDescendants()) do
			if p:IsA("BasePart") then v.grupos[p] = p.CollisionGroup p.CollisionGroup = V.GRUPO end
		end
	end
	if hum then hum.PlatformStand = true end
	local a = Instance.new("Attachment")
	a.Name = "VooAnexo"
	a.Parent = hrp
	local alvo = Voo.cframe(v.de, v.ate, v.h, 0)
	local ap = Instance.new("AlignPosition")
	ap.Name = "VooPosicao"
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = a
	ap.RigidityEnabled = true
	ap.MaxForce = V.FORCA
	ap.Responsiveness = V.RESPONSIVIDADE
	ap.Position = alvo.Position
	ap.Parent = hrp
	local ao = Instance.new("AlignOrientation")
	ao.Name = "VooGiro"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = a
	ao.RigidityEnabled = true
	ao.MaxTorque = V.FORCA
	ao.Responsiveness = V.RESPONSIVIDADE
	ao.CFrame = alvo.Rotation
	ao.Parent = hrp
	v.anexo, v.ap, v.ao = a, ap, ao
	setA(plr, "VooDe", v.de)
	setA(plr, "VooAte", v.ate)
	setA(plr, "VooInicio", v.t0)
	setA(plr, "VooFim", v.fim)
end

--- CFrame final do pouso: em pé no destino, olhando para o carro (ou na direção do voo, sem recuo).
function VooChave.cframePouso(v): CFrame
	local olhar = Vector3.new(v.ponto.X, v.ate.Y, v.ponto.Z)
	if (olhar - v.ate).Magnitude < 1e-3 then
		local f = Vector3.new(v.ate.X - v.de.X, 0, v.ate.Z - v.de.Z)
		olhar = v.ate + (f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, 1))
	end
	return CFrame.lookAt(v.ate, olhar)
end

local function pousar(plr, v, agora)
	local hrp, hum, ch = partes(plr)
	soltarFisica(plr, v, nil, hum) -- solta as restrições antes de recolocar
	ch:PivotTo(VooChave.cframePouso(v))
	soltarFisica(plr, v, hrp, hum) -- zera a velocidade e devolve a física ao jogador
	destravar(v, hum)
	voos[plr] = nil
	mudar(v, "livre")
	publicarFim(plr, agora, true)
	if ctx.carregar then
		local ok, motivo = ctx.carregar.pegar(plr, v.pontoId, agora)
		if not ok and motivo and ctx.aviso then ctx.aviso(plr, motivo, "erro") end
	end
end

--- Passo (Heartbeat): decola quando a chave pousa, segue o arco, pousa no fim; cancela se o personagem sumiu.
function VooChave.passo(agora: number)
	for plr, v in pairs(voos) do
		local hrp, hum, ch = partes(plr)
		local vivo = hrp ~= nil and ch == v.ch and ch.Parent ~= nil and not (hum and (hum.Health or 1) <= 0)
		if not vivo then
			VooChave.cancelar(plr, "personagem")
		elseif v.estado == "espera" then
			if agora >= v.inicio then decolar(plr, v, agora) end
		elseif v.estado == "voando" then
			local u = (agora - v.t0) / v.dur
			if u >= 1 then
				pousar(plr, v, agora)
			else
				local alvo = Voo.cframe(v.de, v.ate, v.h, u)
				if v.ap then v.ap.Position = alvo.Position end
				if v.ao then v.ao.CFrame = alvo.Rotation end
				if (hrp.Position - alvo.Position).Magnitude > V.DESVIO_MAX then -- travou em algo: recoloca no arco
					ch:PivotTo(alvo)
					pcall(function() hrp.AssemblyLinearVelocity = Vector3.new() end)
				end
			end
		end
	end
end

--- O jogador saiu: cancela o voo.
function VooChave.sair(plr)
	VooChave.cancelar(plr, "saiu")
end

return VooChave

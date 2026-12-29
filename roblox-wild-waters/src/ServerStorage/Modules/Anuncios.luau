-- Wild Waters: capturas especiais (Story: WILD-PEIXES; design/peixes-venda-raridade.md: "Captura de Lendário+ anuncia
-- no servidor"). Lendário+ (Config.PEIXES.ANUNCIO_MIN): remoto Anuncio para TODOS os clientes (cada um põe a mensagem
-- de sistema no chat do TextChatService e uma faixa no alto da tela). Mítico+ (VFX_MIN): explosão de partículas e luz
-- no pescador (no servidor: todos veem). Contadores para o smoke real (total, vfx, ultimo).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Anuncios = {}

--- Explosão de partículas + luz na posição pos (Vector3), cor da raridade; some sozinha em VFX.DURACAO s.
function Anuncios.explosao(pos, cor, pai)
	local V = Config.PEIXES.VFX
	local p = Instance.new("Part")
	p.Name = "CapturaEspecial"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = CFrame.new(pos)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Brilho"
	e.Color = ColorSequence.new(cor, Color3.new(1, 1, 1))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1, 1.8)
	e.Speed = NumberRange.new(8, 16)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -6, 0)
	e.Rate = 0
	e.Parent = p
	local l = Instance.new("PointLight")
	l.Color = cor
	l.Brightness = V.LUZ
	l.Range = V.ALCANCE
	l.Parent = p
	p.Parent = pai or workspace
	e:Emit(V.PARTICULAS)
	task.delay(V.DURACAO, function() p:Destroy() end)
	return p
end

--- ctx = { remoto = RemoteEvent? } -> serviço { captura(plr, peixe) -> anunciou (bool), total, vfx, ultimo }
function Anuncios.iniciar(ctx)
	local A = { total = 0, vfx = 0, ultimo = nil }
	local PV = Config.PEIXES
	function A.captura(plr, p)
		local r = type(p) == "table" and tonumber(p.raridade) or 0
		local rar = Config.RARIDADES[r]
		if not rar then return false end
		if r >= PV.VFX_MIN then
			A.vfx += 1
			local ch = typeof(plr) == "Instance" and plr.Character or (type(plr) == "table" and plr.Character)
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			if hrp then
				local ok, err = pcall(Anuncios.explosao, hrp.Position + Vector3.new(0, 2, 0), rar.cor)
				if not ok then warn("[Anuncios] VFX: " .. tostring(err)) end
			end
		end
		if r < PV.ANUNCIO_MIN then return false end
		local nome = (typeof(plr) == "Instance" and plr.DisplayName) or (type(plr) == "table" and (plr.DisplayName or plr.Name)) or "?"
		local msg = { nome = nome, especie = p.especie, raridade = r, peso = p.peso, comp = p.comp }
		A.total += 1
		A.ultimo = msg
		if ctx.remoto then ctx.remoto:FireAllClients(msg) end
		return true
	end
	return A
end

return Anuncios

-- Tornadinho: o tornado menor que nasce de um lado da estrada e atravessa na frente do ônibus (Story: LASTBUS-ROCA). O aviso do servidor traz a hora
-- e o lugar; o caminho dele sai de Shared/TornadinhoRegra, igual em todos os aparelhos. Os anéis são os do Devorador, em miniatura.
local W = { ESCALA = 0.17 }
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Regra = require(Shared:WaitForChild("TornadinhoRegra"))
local Rota = require(Shared:WaitForChild("Rota"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Som = require(script.Parent:WaitForChild("Som"))
local T = require(script.Parent:WaitForChild("TornadoVisual"))
local V3, sin, cos = Vector3.new, math.sin, math.cos

local w, pasta, aneis, chao, zunido, tempo, grossura

local function guardar()
	if zunido then Som.parar(zunido, 0.6) end
	if pasta then pasta:Destroy() end
	w, pasta, aneis, chao, zunido, grossura = nil, nil, nil, nil, nil, nil
end

local function montar()
	local ef = RS:FindFirstChild("Efeitos")
	local molde = ef and ef:FindFirstChild("tornado")
	if not molde then return false end
	pasta = Instance.new("Folder")
	pasta.Name = "Tornadinho"
	aneis, tempo = {}, 0
	for _, p in ipairs(molde:GetChildren()) do
		local nome = p:IsA("BasePart") and string.match(p.Name, "^(%a+)%d+")
		if nome == "Anel" or nome == "Saia" and N.qualidade() > 1 then
			local c = p:Clone()
			c.CastShadow = false
			local sa = c:FindFirstChildOfClass("SurfaceAppearance")
			if sa then sa.Color = T.tom:Lerp(Color3.fromRGB(214, 172, 132), 0.45) end -- terra da roça no funil
			table.insert(aneis, { p = c, y = p.Position.Y, tam = p.Size, w = 5.2 - 3.4 * p.Position.Y / 700, fase = #aneis * 1.4 })
			c.Parent = pasta
		end
	end
	chao = Instance.new("Part")
	chao.Name = "Pe"
	chao.Anchored, chao.CanCollide, chao.CanQuery, chao.CanTouch, chao.Transparency, chao.Size = true, false, false, false, 1, V3(16, 1, 16)
	local e = Instance.new("ParticleEmitter")
	e.Name = "E"
	e.Texture = S.imagem("p_fumaca")
	pcall(function()
		e.FlipbookLayout, e.FlipbookMode, e.FlipbookStartRandom = Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Random, true
	end)
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(1, 2.2), NumberRange.new(8, 20), Vector2.new(70, 70)
	e.Rotation, e.RotSpeed, e.Size = NumberRange.new(0, 360), NumberRange.new(-90, -30), NumberSequence.new(6, 20)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.Color, e.LightInfluence, e.Drag, e.Rate = ColorSequence.new(Color3.fromRGB(150, 108, 76)), 1, 0.8, N.qualidade() == 1 and 8 or 18
	e.Parent = chao
	chao.Parent = pasta
	pasta.Parent = workspace
	zunido = Som.tocar("tornado", { pai = chao, vel = 1.5, vol = 0.8, entra = 1.2, alcance = 520, sempre = true })
	return true
end

--- O servidor avisou: ele nasce em `ev.te` (hora do servidor) e cruza a estrada na altura ev.s.
function W.surge(ev)
	guardar()
	w = { te = ev.te, s = ev.ponto or ev.s, l = ev.l, lado = ev.braco or "A" }
end

--- Onde ele está agora. -> Vector3, força 0..1 | nil
function W.onde()
	if not w then return nil end
	local o, ds, forca = Regra.onde(w, N.agora())
	local x, z, rumo = Rota.ponto(w.s + ds, w.lado)
	local r = math.rad(rumo)
	return V3(x - sin(r) * o, 0, z + cos(r) * o), forca
end

local partes, quadros = {}, {}
--- Uma vez por quadro.
function W.passo(dt)
	if not w then return end
	local t = N.agora()
	if t > w.te + Regra.DURA then return guardar() end
	if t < w.te then return end
	if not pasta and not montar() then return end
	tempo = tempo + dt
	local base, forca = W.onde()
	local g = math.max(0.05, math.floor(forca * 24 + 0.5) / 24)
	if g ~= grossura then -- nasce fino, engrossa e se desmancha do outro lado
		grossura = g
		for _, a in ipairs(aneis) do a.p.Size = V3(a.tam.X * W.ESCALA * g, a.tam.Y * W.ESCALA * 1.03, a.tam.Z * W.ESCALA * g) end
	end
	for i, a in ipairs(aneis) do
		local h = a.y * W.ESCALA
		local f = a.y / 700
		partes[i] = a.p
		quadros[i] = CFrame.new(base + V3(sin(tempo * 1.7 + f * 5) * 7 * f, h, cos(tempo * 1.3 + f * 4) * 7 * f)) * CFrame.Angles(0, -(tempo * a.w + a.fase), 0)
	end
	for i = #aneis + 1, #partes do partes[i], quadros[i] = nil, nil end
	workspace:BulkMoveTo(partes, quadros, Enum.BulkMoveMode.FireCFrameChanged)
	chao.CFrame = CFrame.new(base + V3(0, 1, 0))
	chao.E.Enabled = forca > 0.2
end
W.zerar = guardar
W._estado = function() return { w = w, pasta = pasta, aneis = aneis } end

return W

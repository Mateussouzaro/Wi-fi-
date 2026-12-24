-- Gira no cliente (liso, sem rede) os carros expostos que têm o atributo "Girar" (rad/s): os da exposição do
-- Encontro e os da Vitrine VIP. No Heartbeat, e só os que estão perto da câmera (Graficos.PERFIS.*.exposicao.alcance)
-- e com o pivô na tela (com folga): os outros ficam parados até alguém olhar. No nível "baixo" (atributo
-- "Graficos" do LocalPlayer) atualiza a 15 Hz; o ângulo vem do tempo total, então a velocidade é a mesma.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Graficos = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Graficos"))

local FOLGA = 0.25 -- fração da tela além da borda que ainda conta como "na tela" (o carro é maior que o pivô)

local player = Players.LocalPlayer
local girando: { [Model]: { base: CFrame, speed: number, ultimo: number } } = {}
local nivel = Graficos.nivel(player:GetAttribute(Graficos.ATRIBUTO))
player:GetAttributeChangedSignal(Graficos.ATRIBUTO):Connect(function()
	nivel = Graficos.nivel(player:GetAttribute(Graficos.ATRIBUTO))
end)

local function add(m: Instance)
	if m:IsA("Model") and type(m:GetAttribute("Girar")) == "number" and not girando[m] then
		girando[m] = { base = m:GetPivot(), speed = m:GetAttribute("Girar"), ultimo = -math.huge }
	end
end

local function watch(folder: Instance)
	for _, m in folder:GetChildren() do
		add(m)
	end
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(function(m)
		girando[m :: Model] = nil
	end)
end

for _, nome in { "Exposicao", "VitrineVIP" } do
	local f = Workspace:FindFirstChild(nome)
	if f then
		watch(f)
	else
		task.spawn(function()
			watch(Workspace:WaitForChild(nome))
		end)
	end
end

local function naTela(cam: Camera, pos: Vector3): boolean
	local p = cam:WorldToViewportPoint(pos)
	if p.Z <= 0 then
		return false
	end
	local vs = cam.ViewportSize
	local fx, fy = vs.X * FOLGA, vs.Y * FOLGA
	return p.X >= -fx and p.X <= vs.X + fx and p.Y >= -fy and p.Y <= vs.Y + fy
end

local t = 0
RunService.Heartbeat:Connect(function(dt: number)
	t += math.min(dt, 0.1)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local alcance = Graficos.PERFIS[nivel].exposicao.alcance
	for m, e in girando do
		if m.Parent then
			local pos = e.base.Position
			local dist = (pos - camPos).Magnitude
			-- longe: nem projeta na tela
			if dist <= alcance and Graficos.girarAgora(nivel, dist, naTela(cam, pos), t - e.ultimo) then
				e.ultimo = t
				m:PivotTo(e.base * CFrame.Angles(0, t * e.speed, 0))
			end
		end
	end
end)

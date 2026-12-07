-- Gira no cliente (liso, sem rede) os carros expostos que têm o atributo "Girar" (rad/s): os da exposição do
-- Encontro e os da Vitrine VIP.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local girando: { [Model]: { base: CFrame, speed: number } } = {}

local function add(m: Instance)
	if m:IsA("Model") and type(m:GetAttribute("Girar")) == "number" and not girando[m] then
		girando[m] = { base = m:GetPivot(), speed = m:GetAttribute("Girar") }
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
	task.spawn(function()
		watch(Workspace:WaitForChild(nome))
	end)
end

local t = 0
RunService.RenderStepped:Connect(function(dt)
	t += math.min(dt, 0.1)
	for m, e in girando do
		if m.Parent then
			m:PivotTo(e.base * CFrame.Angles(0, t * e.speed, 0))
		end
	end
end)

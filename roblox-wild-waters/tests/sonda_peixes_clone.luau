-- WILD-PEIXES: sonda do molde da carpa e do clone dele (frente, pivô, ossos) num servidor real. --script ... --saida wild-peixes-sonda2.json
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local t0 = os.clock()
while os.clock() - t0 < 90 and workspace:GetAttribute("ServidorPronto") ~= true do task.wait(0.5) end
local R = {}
if not RS:FindFirstChild("Modelos") then require(game:GetService("ServerStorage").Modules.Boot).iniciar({ teste = true, semVegetacao = true }) end
local function v(x) return { math.floor(x.X * 1000) / 1000, math.floor(x.Y * 1000) / 1000, math.floor(x.Z * 1000) / 1000 } end
local molde = RS.Modelos.Peixes.carpa
local f = molde.PrimaryPart
R.moldeLook = v(f.CFrame.LookVector)
R.pivot = v(molde.WorldPivot.LookVector)
local head, tail = f:FindFirstChild("Head", true), f:FindFirstChild("Tail", true)
R.moldeHead, R.moldeTail = v(head.WorldPosition), v(tail.WorldPosition)
R.headCF, R.tailCF = v(head.CFrame.Position), v(tail.CFrame.Position)
local m = molde:Clone()
m.Parent = workspace
m:PivotTo(CFrame.new(0, 300, 0))
local h2, t2 = m:FindFirstChild("Head", true), m:FindFirstChild("Tail", true)
R.cloneLook = v(m.PrimaryPart.CFrame.LookVector)
R.cloneHead0, R.cloneTail0 = v(h2.WorldPosition), v(t2.WorldPosition)
task.wait()
R.cloneHead1, R.cloneTail1 = v(h2.WorldPosition), v(t2.WorldPosition)
R.tw = v(t2.TransformedWorldCFrame.Position)
print("PROBE_JSON " .. HttpService:JSONEncode(R))
return 0

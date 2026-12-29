-- dumps the parts around the temple (and the golden arrow) for render_templo.js
dofile("test_cliente.lua")
local c = workspace:GetAttribute("TemploPos")
local pl = game:GetService("Players").LocalPlayer
local Jogo = _G.MagicEraTeste.Jogo
local S = Jogo.S[pl]
local K = _G.MagicEraCliente
local hrp = workspace:FindFirstChild("Ana") and workspace.Ana.HumanoidRootPart
-- put the player 30 studs from the temple, with the arrow on
S.d.atributo = nil
Jogo.enviar(S)
hrp.CFrame = CFrame.new(c + Vector3.new(-28, 2, -22))
K.Guia.ligado = true
for _ = 1, 3 do FIRE(game:GetService("RunService").RenderStepped, 0.2) AVANCAR(0.2) end
local out = {}
for _, o in ipairs(workspace:GetDescendants()) do
	if o:IsA("BasePart") and o.Transparency < 1 and (o.Position - c).Magnitude < 70 and o.ClassName ~= "MeshPart" then
		local m = o.CFrame.m
		table.insert(out, string.format('{"n":"%s","sh":"%s","s":[%.2f,%.2f,%.2f],"p":[%.2f,%.2f,%.2f],"r":[%f,%f,%f,%f,%f,%f,%f,%f,%f],"c":[%.3f,%.3f,%.3f],"t":%.2f,"m":"%s"}',
			o.Name, tostring(o.Shape or ""), o.Size.X, o.Size.Y, o.Size.Z, o.Position.X, o.Position.Y, o.Position.Z,
			m[1][1], m[1][2], m[1][3], m[2][1], m[2][2], m[2][3], m[3][1], m[3][2], m[3][3], o.Color.R, o.Color.G, o.Color.B, o.Transparency, tostring(o.Material)))
	end
end
print("@@PARTS@@[" .. table.concat(out, ",") .. "]@@END@@")
print("@@CENTRO@@" .. c.X .. "," .. c.Y .. "," .. c.Z .. "@@END@@")

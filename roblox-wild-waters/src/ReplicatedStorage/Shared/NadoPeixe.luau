--!strict
-- NadoPeixe: procedural swim for skinned fish (Bone.Transform yaw wave along Head -> Spine1..4 -> Tail).
-- Same formula and numbers as the Blender preview (tools/modelagem/peixe_param.py, peixes.json "nado"):
--   angle_k(t) = amp_k * sin(2*pi*freq*t - fase*k), k = bone index in the chain.
-- EIXO: rotation axis in the bone's local frame. Blender yaw is the bone-local Z; after the FBX/glTF Y-up
-- conversion this is expected to be the bone-local Y in Roblox. NOT verified in Studio yet: check once and adjust.
local NadoPeixe = {}

NadoPeixe.CARPA = {
	freq = 1.0,
	fase = 0.85,
	ossos = { "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
	amp = { Head = -0.05, Spine1 = 0.04, Spine2 = 0.07, Spine3 = 0.11, Spine4 = 0.15, Tail = 0.22 },
	eixo = "Z", -- CONFERIDO num servidor Roblox (WILD-PESCA): a cadeia corre no Y local do osso; Z local = cima
}

--- Finds the chain bones under a model (MeshPart with Bones). Missing bones are skipped.
function NadoPeixe.ossos(modelo: Instance, cfg): { Bone }
	local lista = {}
	for _, nome in cfg.ossos do
		local b = modelo:FindFirstChild(nome, true)
		if b and b:IsA("Bone") then
			table.insert(lista, b)
		end
	end
	return lista
end

--- Pose for time t (seconds); intensidade scales the amplitude (0 = still, 1 = cruise, >1 = fighting the line).
function NadoPeixe.aplicar(ossos: { Bone }, cfg, t: number, intensidade: number?)
	local k = intensidade or 1
	for i, b in ossos do
		local a = (cfg.amp[b.Name] or 0) * k * math.sin(2 * math.pi * cfg.freq * t - cfg.fase * (i - 1))
		if cfg.eixo == "Z" then
			b.Transform = CFrame.Angles(0, 0, a)
		elseif cfg.eixo == "X" then
			b.Transform = CFrame.Angles(a, 0, 0)
		else
			b.Transform = CFrame.Angles(0, a, 0)
		end
	end
end

return NadoPeixe

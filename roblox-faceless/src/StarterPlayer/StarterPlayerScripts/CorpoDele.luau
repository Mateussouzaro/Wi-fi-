-- CorpoDele: veste a malha com ossos dele neste aparelho (Story: FACELESS-ADMIN): copia o molde que o servidor mandou, mede como os ossos reais
-- diferem do rig da arte e põe uma pose neles. Quem usa: o monstro da partida (MonstroVisual) e o susto dos admins (Fantasma).
local B = {}
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared:WaitForChild("RigMonstro"))
local Anim = require(Shared:WaitForChild("AnimMonstro"))

--- cópia pronta para posar, fora do mundo: { modelo, ossos = { [nome] = { Bone } }, casa (Anim.casar), carne (o rosto por dentro) }
--- nil = o molde ainda não chegou inteiro
function B.vestir(nome)
	if not Rig.existe then return nil end
	local moldes = RS:FindFirstChild("Moldes")
	local molde = moldes and moldes:FindFirstChild("Monstro")
	if not molde or #molde:GetDescendants() < (molde:GetAttribute("Pecas") or 1) then return nil end
	local modelo, ossos, reais = molde:Clone(), {}, {}
	modelo.Name = nome
	local base = modelo:GetPivot()
	for _, d in ipairs(modelo:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery = true, false, false, false
		elseif d:IsA("Bone") then
			ossos[d.Name] = ossos[d.Name] or {}
			table.insert(ossos[d.Name], d)
			reais[d.Name] = reais[d.Name] or base:ToObjectSpace(d.WorldCFrame)
		end
	end
	local casa = Anim.casar(Rig, reais)
	if not casa then
		warn("[CorpoDele] a malha veio sem os ossos esperados")
		modelo:Destroy()
		return nil
	end
	if casa.erro > 0.6 then warn(string.format("[CorpoDele] ossos fora do lugar: %.2f studs", casa.erro)) end
	local carne = modelo:FindFirstChild("Faceless_Flor", true)
	if carne then carne.Transparency = 1 end
	task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({ modelo }) end) end) -- a primeira aparição já vem com a pele
	return { modelo = modelo, ossos = ossos, casa = casa, carne = carne }
end

--- põe o corpo em cf (pés na origem, frente -Z) com esta pose; liso = o rosto está fechado e no lugar: não mexe nos ossos dele; troca = { [osso] = CFrame } no
--- lugar da pose (Shared/Encosto: braços e cabeça que pararam numa parede)
function B.posar(corpo, cf, pose, liso, troca)
	local casa = corpo.casa
	corpo.modelo:PivotTo(cf * casa.giro:Inverse() * CFrame.new(-casa.desvio))
	for nome, lista in pairs(corpo.ossos) do
		local K = casa.K[nome]
		if K and not (liso and Anim.ehRosto(nome)) then
			local tr = Anim.transform(K, troca and troca[nome] or Anim.cf(pose[nome]))
			for _, b in ipairs(lista) do b.Transform = tr end
		end
	end
end

--- cabeça posada, no espaço do corpo -> onde está a garganta, para onde o rosto olha
function B.boca(pose, troca)
	local cabeca = Anim.posar(Rig, pose, troca).Head
	return cabeca * Vector3.new(0, 0.62, 0.25), cabeca:VectorToWorldSpace(Vector3.new(0, 0, 1))
end

return B

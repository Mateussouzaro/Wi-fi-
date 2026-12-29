-- Uniformes: veste as roupas do hotel por cima do corpo de cada um (Story: FACELESS-LOJA). Cada roupa do kit ("uni_<nome>", tools/modelagem/kit_uniformes.py) é uma casca por
-- membro do R15. Aqui ela é medida para ESTE corpo, pelas juntas dele, e soldada no membro, que fica invisível; rosto, pele do rosto e cabelo continuam os da pessoa. O que não
-- cabe por baixo (roupa em camadas, mochila, chapéu sob outro chapéu) fica guardado e volta com "propria". Corpo R6 ou incompleto não veste nada e continua como é.
local U = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Regra = require(Shared.LojaRegra)
local V3 = Vector3.new

--- meio de cada membro no molde (x do lado direito, y com a sola em 0): os mesmos números de CENTRO em tools/modelagem/uniformes.py
U.CENTRO = { UpperTorso = { 0, 3.2 }, LowerTorso = { 0, 2.2 }, UpperArm = { 1.5, 3.369 }, LowerArm = { 1.5, 2.776 }, Hand = { 1.5, 2.15 }, UpperLeg = { 0.5, 1.579 }, LowerLeg = { 0.5, 0.799 }, Foot = { 0.5, 0.15 }, Head = { 0, 4.6 } }
U.PUNHO = V3(0, -0.175, 0) -- meio do que a luva fechada segura, a partir do meio da mão no molde; o que ela segura corre em z
local LADOS = { "Right", "Left" }
U.MEMBROS = { "UpperTorso", "LowerTorso" }
for _, l in ipairs(LADOS) do for _, m in ipairs({ "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" }) do table.insert(U.MEMBROS, l .. m) end end
--- junta -> membro de cima, membro de baixo (a posição vem do anexo <junta>RigAttachment de cada um)
local JUNTAS = { Waist = { "LowerTorso", "UpperTorso" }, Neck = { "UpperTorso", "Head" } }
for _, l in ipairs(LADOS) do
	for j, d in pairs({ Shoulder = { "UpperTorso", l .. "UpperArm" }, Elbow = { l .. "UpperArm", l .. "LowerArm" }, Wrist = { l .. "LowerArm", l .. "Hand" },
		Hip = { "LowerTorso", l .. "UpperLeg" }, Knee = { l .. "UpperLeg", l .. "LowerLeg" }, Ankle = { l .. "LowerLeg", l .. "Foot" } }) do JUNTAS[l .. j] = d end
end

--- tamanho de cada membro e lugar de cada junta -> { tam = { membro = Vector3 }, junta = { nome = { no de cima, no de baixo } } } | nil se faltar alguma coisa
function U.medir(ch)
	local m = { tam = {}, junta = {} }
	for _, nome in ipairs(U.MEMBROS) do
		local p = ch:FindFirstChild(nome)
		if not p or not p:IsA("BasePart") then return nil end
		m.tam[nome] = p.Size
	end
	local cab = ch:FindFirstChild("Head")
	if not cab or not cab:IsA("BasePart") then return nil end
	m.tam["Head"] = cab:FindFirstChildOfClass("SpecialMesh") and V3(1.2, 1.2, 1.2) * cab.Size.Y or cab.Size -- cabeça clássica: a peça tem 2 studs de largura, o desenho dela não
	for j, d in pairs(JUNTAS) do
		local a, b = ch[d[1]]:FindFirstChild(j .. "RigAttachment"), ch[d[2]]:FindFirstChild(j .. "RigAttachment")
		if not a or not b then return nil end
		m.junta[j] = { a.Position, b.Position }
	end
	return m
end

--- a conta da alfaiataria, PURA e igual à de ajuste() em tools/modelagem/uniformes.py: ponto p da casca (no membro) vai para T + R * (S * (p - A))
function U.ajuste(m)
	local tam, junta, q = m.tam, m.junta, {}
	local quadril = junta.RightHip[1].X
	local perna = math.min(0.3 + 0.7 * tam.RightUpperLeg.X, quadril / 0.44)
	local sq = (quadril + 0.428 * perna) / 0.928
	local sx = math.max(junta.RightShoulder[1].X, 0.95 * sq)
	local sz = math.clamp(tam.UpperTorso.Z, 0.8 * sx, 1.1 * math.max(sx, 0.8))
	local base, topo = junta.Waist[2].Y, junta.Neck[1].Y
	local function por(nome, a, s, t, r) q[nome] = { A = V3(0, a, 0), S = s, T = t, R = r or CFrame.new() } end
	por("UpperTorso", -0.8, V3(sx, (topo - base) / 1.6, sz), V3(0, base, 0))
	for _, l in ipairs(LADOS) do
		-- braço: do ombro (puxado para dentro) ao cotovelo, inclinado como o braço da pessoa
		local o, b = junta[l .. "Shoulder"][2], junta[l .. "Elbow"][1]
		local a = V3(o.X * 0.4, o.Y, o.Z)
		local comp = (a - b).Magnitude
		local sy = comp / 0.728
		local t = math.clamp(0.45 + 0.3 * (tam[l .. "UpperArm"].X + tam[l .. "LowerArm"].X), 0.7 * sy, 1.1 * sy)
		local eixo = (a - b) / comp
		local frente = V3(0, 0, 1)
		por(l .. "UpperArm", 0.394, V3(t, sy, t), a, CFrame.fromMatrix(V3(), eixo:Cross(frente).Unit, eixo))
		a, b = junta[l .. "Elbow"][2], junta[l .. "Wrist"][1]
		por(l .. "LowerArm", 0.259, V3(t, (a.Y - b.Y) / 0.76, t), a)
		por(l .. "Hand", 0.125, V3(t, t, t), junta[l .. "Wrist"][2])
		t = math.min(0.3 + 0.7 * tam[l .. "UpperLeg"].X, quadril / 0.44)
		a, b = junta[l .. "Hip"][2], junta[l .. "Knee"][1]
		por(l .. "UpperLeg", 0.421, V3(t, (a.Y - b.Y) / 0.822, t), a)
		a, b = junta[l .. "Knee"][2], junta[l .. "Ankle"][1]
		por(l .. "LowerLeg", 0.379, V3(t, (a.Y - b.Y) / 0.926, t), a)
		local p = tam[l .. "Foot"]
		por(l .. "Foot", -0.15, V3(t, math.clamp(p.Y / 0.3, 0.9 * t, 1.25 * t), math.clamp(p.Z, 0.85 * t, 1.25 * t)), V3(0, -p.Y / 2, 0))
	end
	local a, b = junta.Waist[1], junta.RightHip[1]
	por("LowerTorso", -0.2, V3(sq, math.max(q.RightUpperLeg.S.Y, (a.Y - b.Y) / 0.4), sz * 0.97), V3(0, b.Y, 0))
	local s = math.clamp(tam.Head.X / 1.18, 0.5, 1.7)
	por("Head", 0.59, V3(s, s, s), V3(0, tam.Head.Y / 2, 0))
	return q
end

function U.ponto(q, p) return q.T + q.R * (q.S * (p - q.A)) end
--- uma casca do molde (centro e tamanho no molde inteiro) na medida do membro -> CFrame em relação ao membro, tamanho
function U.casca(q, membro, pos, tam)
	local c = U.CENTRO[(membro:gsub("^Right", ""):gsub("^Left", ""))]
	local aqui = pos - V3(membro:sub(1, 4) == "Left" and -c[1] or c[1], c[2], 0)
	return CFrame.new(U.ponto(q, aqui)) * q.R, tam * q.S
end

local ROSTO = { Hair = true, Face = true, Eyebrow = true, Eyelash = true }
--- onde este acessório vai: "rosto" (cabelo, barba, óculos: ficam sempre), "chapeu" ou "corpo". O tipo vem do Roblox; nos antigos, sem tipo, vale onde ele se prende
function U.lugar(a)
	local tipo = a:IsA("Accessory") and a.AccessoryType.Name or "Unknown"
	if ROSTO[tipo] then return "rosto" end
	if tipo ~= "Unknown" then return tipo == "Hat" and "chapeu" or "corpo" end
	local h = a:FindFirstChild("Handle")
	local at = h and h:FindFirstChildOfClass("Attachment")
	local nome = at and at.Name or "HatAttachment"
	return nome == "HatAttachment" and "chapeu" or (nome == "HairAttachment" or nome:sub(1, 4) == "Face") and "rosto" or "corpo"
end
--- quanto o cabelo passa do alto da cabeça -> studs
function U.cabelo(ch)
	local cab, sobra = ch.Head, 0
	for _, a in ipairs(ch:GetChildren()) do
		local h = a:IsA("Accoutrement") and U.lugar(a) == "rosto" and a:FindFirstChild("Handle")
		local de = h and h:FindFirstChildOfClass("Attachment")
		local em = de and cab:FindFirstChild(de.Name)
		if em and de.Name:sub(1, 4) ~= "Face" then sobra = math.max(sobra, em.Position.Y - de.Position.Y + h.Size.Y / 2 - cab.Size.Y / 2) end
	end
	return sobra
end

local guardado = {} -- personagem -> { partes = { membro = transparência de antes }, acessorios, fios } enquanto está vestido
local function esquecer(ch, g)
	guardado[ch] = nil
	for _, f in ipairs(g.fios) do f:Disconnect() end
end
--- tira a roupa do hotel e devolve o que era da pessoa
function U.tirar(ch)
	local pasta, g = ch:FindFirstChild(Regra.PASTA), guardado[ch]
	if pasta then pasta:Destroy() end
	if not g then return end
	esquecer(ch, g)
	for p, v in pairs(g.partes) do p.Transparency = v end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	for _, a in ipairs(g.acessorios) do if hum then hum:AddAccessory(a) else a.Parent = ch end end
end
--- quantos personagens têm roupa guardada (testes)
function U._guardados()
	local n = 0
	for _ in pairs(guardado) do n = n + 1 end
	return n
end

--- veste: pele de LojaRegra.PELES ("propria" devolve a roupa da pessoa); molde = o Model do kit;
--- opts = { denovo = o corpo mudou, mede outra vez; figura = é uma cópia que nunca troca de roupa: nada fica guardado } -> vestiu?
function U.vestir(ch, pele, molde, opts)
	local pasta = ch:FindFirstChild(Regra.PASTA)
	if pasta and pasta:GetAttribute("Pele") == pele and not (opts and opts.denovo) then return true end
	U.tirar(ch)
	if pele == "propria" or not molde then return false end
	local m = U.medir(ch)
	if not m then return false end
	local q, g = U.ajuste(m), { partes = {}, acessorios = {} }
	pasta = Instance.new("Folder")
	pasta.Name = Regra.PASTA
	pasta:SetAttribute("Pele", pele)
	local temChapeu = false
	for _, de in ipairs(molde:GetChildren()) do
		local membro = de:IsA("MeshPart") and de.Name:match("^(%a+)")
		local corpo = membro and q[membro] and ch:FindFirstChild(membro)
		if corpo and (membro ~= "Head" or corpo.Size.X > 0.5) then -- cabeça sumida (avatares sem cabeça): sem chapéu no ar
			local cf, tam = U.casca(q[membro], membro, de.Position, de.Size)
			if membro == "Head" then
				temChapeu = true
				cf = cf + V3(0, math.clamp(U.cabelo(ch) - 0.14 * q.Head.S.Y, 0, 0.4), 0) -- por cima do penteado
			end
			local p, w = de:Clone(), Instance.new("Weld")
			p.Name, p.Size, p.CFrame = membro, tam, corpo.CFrame * cf
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, false, true
			p.CastShadow = not membro:find("Hand") and not membro:find("Foot")
			w.Name, w.Part0, w.Part1, w.C0 = "Costura", corpo, p, cf
			w.Parent = p
			if membro:find("Hand") then -- por onde a lanterna e o megafone passam (Corpos e PrimeiraPessoa)
				local a = Instance.new("Attachment")
				a.Name, a.CFrame = "Punho", cf:Inverse() * CFrame.new(U.ponto(q[membro], U.PUNHO))
				a.Parent = p
			end
			p.Parent = pasta
			if membro ~= "Head" then
				g.partes[corpo] = corpo.Transparency
				corpo.Transparency = 1
			end
		end
	end
	local figura = opts and opts.figura
	for _, a in ipairs(ch:GetChildren()) do
		if a:IsA("Accoutrement") then
			local onde = U.lugar(a)
			if onde == "corpo" or (onde == "chapeu" and temChapeu) then
				if figura then
					a:Destroy()
				else
					a.Parent = nil
					table.insert(g.acessorios, a)
				end
			end
		end
	end
	if not figura then
		local function acabou() -- o corpo foi embora (renasceu ou saiu): o que estava guardado vai junto
			if guardado[ch] ~= g then return end
			esquecer(ch, g)
			for _, a in ipairs(g.acessorios) do a:Destroy() end
		end
		g.fios = { ch.Destroying:Connect(acabou), ch.AncestryChanged:Connect(function(_, pai) if not pai then acabou() end end) }
		guardado[ch] = g
	end
	pasta.Parent = ch
	return true
end

return U

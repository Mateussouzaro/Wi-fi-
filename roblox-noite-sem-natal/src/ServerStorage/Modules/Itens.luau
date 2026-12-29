-- NOITE SEM NATAL: itens da rodada (Story: NOITE-FATIA): chaves de latão (malha vila_chave com brilho âmbar), páginas
-- do Diário do Prefeito (papel com texto) e pilhas da lanterna, nos pontos sorteados (Mapa.sortear). Cada um tem um
-- ProximityPrompt; quem decide é a Partida (Objetivos valida etapa e distância).
local Itens = {}

function Itens.criar(raiz, sorteio, Modelos, aoAcionar)
	local pasta = Instance.new("Folder")
	pasta.Name = "Itens"
	pasta.Parent = raiz
	local r = { pasta = pasta, chaves = {}, paginas = {}, pilhas = {} }
	local function prompt(pai, acao, obj, tipo, i, segurar)
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "PromptItem"
		pr.ActionText, pr.ObjectText = acao, obj
		pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = segurar or 0.4, 9, true -- primeira pessoa: mira com linha de visão
		pr.Style = Enum.ProximityPromptStyle.Custom
		pr:SetAttribute("Item", tipo)
		pr:SetAttribute("Indice", i)
		pr.Parent = pai
		pr.Triggered:Connect(function(plr) aoAcionar(tipo, i, plr) end)
		return pr
	end
	local function brilho(pai, cor, alcance)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = cor, alcance, 0.9, false
		l.Parent = pai
		local s = Instance.new("ParticleEmitter")
		s.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		s.Rate, s.Lifetime, s.Speed = 2, NumberRange.new(0.8, 1.4), NumberRange.new(0.3, 0.6)
		s.Size = NumberSequence.new(0.25, 0)
		s.Color = ColorSequence.new(cor)
		s.LightEmission = 1
		s.Parent = pai
	end
	local function base(pos, nome)
		local p = Instance.new("Part")
		p.Name = nome
		p.Anchored, p.CanCollide, p.CanTouch = true, false, false
		p.Size = Vector3.new(1, 1, 1)
		p.Transparency = 1
		p.CFrame = CFrame.new(pos)
		p.Parent = pasta
		return p
	end
	for i, c in ipairs(sorteio.chaves) do
		local b = base(c.pos, "Chave" .. i)
		local m = Modelos and Modelos.colocar("vila_chave", CFrame.new(c.pos - Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, i * 1.9, 0) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, -0.3, 0), b, "Malha")
		if m then
			for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CanCollide, d.CanQuery = false, false end end
		else
			local p = Instance.new("Part")
			p.Name = "ChaveReserva"
			p.Anchored, p.CanCollide = true, false
			p.Size, p.Color, p.Material = Vector3.new(2.4, 0.25, 0.7), Color3.fromRGB(200, 160, 70), Enum.Material.Metal
			p.CFrame = CFrame.new(c.pos - Vector3.new(0, 0.45, 0))
			p.Parent = b
		end
		brilho(b, Color3.fromRGB(255, 196, 100), 7)
		r.chaves[i] = { parte = b, prompt = prompt(b, "Pegar", "Chave de latão", "chave", i) }
	end
	for i, p in ipairs(sorteio.paginas) do
		local b = base(p.pos, "Pagina" .. i)
		local papel = Instance.new("Part")
		papel.Name = "Papel"
		papel.Anchored, papel.CanCollide = true, false
		papel.Size, papel.Color, papel.Material = Vector3.new(1.2, 0.05, 1.6), Color3.fromRGB(226, 214, 184), Enum.Material.SmoothPlastic
		if p.comodo == "porta" then
			papel.CFrame = CFrame.new(p.pos) * CFrame.Angles(math.pi / 2, 0, 0.08)
		else
			papel.CFrame = CFrame.new(p.pos - Vector3.new(0, 0.55, 0)) * CFrame.Angles(0, i * 2.3, 0)
		end
		papel.Parent = b
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Top
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 60
		local t = Instance.new("TextLabel")
		t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		t.Text = "Diário do Prefeito\n~~~~~~~~\n~~~~~~"
		t.TextScaled, t.Font, t.TextColor3 = true, Enum.Font.IndieFlower, Color3.fromRGB(70, 40, 30)
		t.Parent = g
		g.Parent = papel
		brilho(b, Color3.fromRGB(230, 220, 190), 6)
		r.paginas[i] = { parte = b, prompt = prompt(b, "Ler", "Página do diário", "pagina", i) }
	end
	for i, p in ipairs(sorteio.pilhas or {}) do
		local b = base(p.pos, "Pilha" .. i)
		local pi = Instance.new("Part")
		pi.Name = "PilhaCorpo"
		pi.Anchored, pi.CanCollide, pi.Shape = true, false, Enum.PartType.Cylinder
		pi.Size, pi.Color, pi.Material = Vector3.new(1.1, 0.5, 0.5), Color3.fromRGB(40, 120, 60), Enum.Material.SmoothPlastic
		pi.CFrame = CFrame.new(p.pos - Vector3.new(0, 0.55, 0)) * CFrame.Angles(0, i, 0)
		pi.Parent = b
		brilho(b, Color3.fromRGB(140, 255, 160), 5)
		r.pilhas[i] = { parte = b, prompt = prompt(b, "Pegar", "Pilhas", "pilha", i, 0.2) }
	end
	function r.remover(tipo, i)
		local lista = r[tipo == "chave" and "chaves" or (tipo == "pagina" and "paginas" or "pilhas")]
		local it = lista and lista[i]
		if it and it.parte then
			it.parte:Destroy()
			it.parte = nil
		end
	end
	function r.destruir() pasta:Destroy() end
	return r
end

return Itens

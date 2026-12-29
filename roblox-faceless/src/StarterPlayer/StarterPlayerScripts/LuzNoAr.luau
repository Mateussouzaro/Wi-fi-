-- LuzNoAr: o que a luz faz no ar deste aparelho (Story: FACELESS-SISTEMAS): halo em volta de lâmpada acesa, feixe de luar que entra pela janela
-- e o clarão do relâmpago. Vale em qualquer qualidade: em celular fraco não há Bloom nem névoa iluminada, e é isto que dá o clima.
-- Trabalha na lista de lâmpadas de LuzesCliente (e.halo = perto o bastante, e.k = força do vidro agora).
local A = { clarao = 0, aoTrovejar = nil }
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Ceu = require(Shared:WaitForChild("CeuRegra"))
local Ids = require(Shared:WaitForChild("Ids"))
local C = Config.AR

local function imagem(nome)
	local id = Ids.imagens and Ids.imagens[nome]
	return id and "rbxassetid://" .. string.format("%.0f", id)
end

--- halo: imagem macia sempre de frente para a câmera, um pouco à frente da lâmpada para a parede não cortar no meio. e.frente = para onde olha uma
--- lâmpada de parede: quem está atrás da parede dela não vê o halo vazar por ela
local function halo(e, cam, q)
	local d = e.d.halo
	local k = e.halo and (e.k or 0) * q or 0
	if e.frente then k = k * math.clamp((cam - e.pos):Dot(e.frente) + 1, 0, 1) end
	if not e.brilho then
		if k <= 0 or not imagem("halo") then return end
		local g = Instance.new("BillboardGui")
		g.Name, g.Size, g.StudsOffset = "Halo", UDim2.fromScale(d.tam, d.tam), Vector3.new(0, 0, C.HALO.FRENTE)
		g.LightInfluence, g.MaxDistance, g.AlwaysOnTop, g.Enabled = 0, C.HALO.DIST + 20, false, false
		local i = Instance.new("ImageLabel")
		i.Name, i.BackgroundTransparency, i.Size, i.Image, i.ImageColor3 = "Luz", 1, UDim2.fromScale(1, 1), imagem("halo"), d.cor or e.d.cor
		i.Parent = g
		g.Parent = e.parte
		e.brilho = { g = g, i = i, a = 0 }
	end
	local b = e.brilho
	local a = d.forca * k * math.clamp(((e.pos - cam).Magnitude - 2) / 6, 0.3, 1) -- de muito perto cobriria a tela
	if math.abs(a - b.a) < 0.004 and a > 0 then return end
	b.a = a
	b.i.ImageTransparency = 1 - a
	if b.g.Enabled ~= (a > 0.01) then b.g.Enabled = a > 0.01 end
end

--- feixe de luar: do meio do vidro até o piso, para dentro. O piso pode ainda não ter chegado ao aparelho: tenta de novo daqui a pouco
local function feixe(e, agora)
	if e.feixe or not e.ve or agora < (e.tenta or 0) or not imagem("feixe") then return end
	e.tenta = agora + 0.7
	local f, hotel = C.FEIXE, workspace:FindFirstChild("Hotel")
	local dentro = e.parte.CFrame.LookVector
	local filtro = RaycastParams.new()
	filtro.FilterType, filtro.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { hotel }
	local r = hotel and workspace:Raycast(e.pos + dentro * 3, Vector3.new(0, -40, 0), filtro)
	if not r then return end
	local ang = math.rad(f.ANGULO)
	local comp = math.clamp((e.pos.Y - r.Position.Y) / math.sin(ang), 6, f.MAX)
	local de, ate = Instance.new("Attachment"), Instance.new("Attachment")
	de.Name, ate.Name = "FeixeDe", "FeixeAte"
	de.Parent, ate.Parent = e.parte, e.parte
	de.WorldPosition = e.pos + dentro * 0.4
	ate.WorldPosition = e.pos + dentro * (math.cos(ang) * comp) + Vector3.new(0, -math.sin(ang) * comp, 0)
	local b = Instance.new("Beam")
	b.Name, b.Attachment0, b.Attachment1, b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = "Feixe", de, ate, imagem("feixe"), Enum.TextureMode.Stretch, 1, 0
	b.Width0, b.Width1, b.FaceCamera, b.Segments, b.LightEmission, b.LightInfluence, b.Color = f.LARG[1], f.LARG[2], true, 1, 1, 0, ColorSequence.new(e.d.cor)
	b.Parent = e.parte
	e.feixe, e.pontas = b, { de, ate }
end
local function forcaDoFeixe(e, c)
	local b = e.feixe
	if not b then return end
	local liga = e.ve == true
	if b.Enabled ~= liga then b.Enabled = liga end
	local v = math.floor(math.min(C.FEIXE.VISTO * (1 + 3 * c), 0.9) * 50 + 0.5) / 50
	if liga and e.feixeV ~= v then
		e.feixeV = v
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - v), NumberSequenceKeypoint.new(0.45, 1 - v * 0.55), NumberSequenceKeypoint.new(1, 1) })
	end
end

--- a peça saiu deste aparelho (longe demais): leva junto o que foi posto nela, para não somar quando ela voltar
function A.saiu(e)
	if e.brilho then e.brilho.g:Destroy() end
	if e.feixe then
		e.feixe:Destroy()
		for _, p in ipairs(e.pontas) do p:Destroy() end
	end
	e.brilho, e.feixe = nil, nil
end

local trovao = nil -- último raio cujo trovão já foi marcado
--- cada quadro, depois de LuzesCliente escolher as luzes. agora = hora do servidor; q = Config.QUALIDADE[...]
function A.passo(lista, agora, reduzir, q)
	local cam = workspace.CurrentCamera.CFrame.Position
	local inicio, forca, atraso = Ceu.raio(agora, C.RAIO)
	local c = inicio and Ceu.clarao(agora - inicio, reduzir) * forca or 0
	if inicio and agora >= inicio + atraso and trovao ~= inicio then
		if trovao and agora < inicio + atraso + 1 and A.aoTrovejar then A.aoTrovejar(forca) end -- quem acabou de entrar não ouve um trovão atrasado
		trovao = inicio
	elseif trovao == nil then trovao = 0 end
	local mudou = c ~= A.clarao
	A.clarao = c
	for _, e in ipairs(lista) do
		if e.d.halo and (e.halo or e.brilho) then halo(e, cam, q.halo) end
		if e.d.ceu then
			feixe(e, agora)
			forcaDoFeixe(e, c)
			if mudou then
				local g = e.parte:FindFirstChild("Noite")
				if g then g.Brightness = 1 + c * C.RAIO.VISTA end
			end
		end
	end
	return c
end

return A

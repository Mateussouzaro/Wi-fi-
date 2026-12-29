-- NOITE SEM NATAL: guarda-roupas e debaixo das camas (HidingSpot_* do kit) (Story: NOITE-FATIA). O servidor prende o
-- personagem dentro (HumanoidRootPart ancorado), marca o atributo Escondido no Player (o cliente põe a câmera lá dentro)
-- e o Sombra nunca vê quem está escondido; ele só acha se checar o esconderijo e o jogador falhar no "prenda a respiração".
local E = {}
E.lista = {}
E.porId = {}
E.NOMES = { guarda_roupa = "Guarda-roupa", debaixo_da_cama = "Cama" }

function E.registrar(spot, pasta)
	local e = { id = spot.id, casa = spot.casa, tipo = spot.tipo, centro = spot.centro, entrada = spot.entrada, frente = spot.frente, ocupante = nil }
	local a = Instance.new("Part")
	a.Name = "Esconderijo"
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.Transparency = true, false, false, false, 1
	a.Size = Vector3.new(1, 1, 1)
	a.CFrame = CFrame.new(spot.entrada + Vector3.new(0, 2.5, 0))
	a:SetAttribute("Esconderijo", spot.id)
	a.Parent = pasta
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "PromptEsconder"
	pr.ActionText = "Esconder"
	pr.ObjectText = E.NOMES[spot.tipo] or "Esconderijo"
	pr.HoldDuration = 0.25
	pr.MaxActivationDistance = 7
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.Parent = a
	e.prompt, e.ancora = pr, a
	table.insert(E.lista, e)
	E.porId[e.id] = e
	return e
end

--- CFrame do personagem escondido: em pé no guarda-roupa olhando para fora; deitado de bruços debaixo da cama
function E.cfDentro(e)
	local f = Vector3.new(e.frente.X, 0, e.frente.Z).Unit
	if e.tipo == "debaixo_da_cama" then
		local up = f -- cabeça para fora
		local tras = Vector3.new(0, 1, 0) -- de bruços: olha para baixo
		return CFrame.fromMatrix(e.centro, up:Cross(tras), up, tras)
	end
	return CFrame.lookAt(e.centro, e.centro + f)
end

function E.cfFora(e)
	local p = e.entrada + Vector3.new(0, 3, 0)
	local f = Vector3.new(e.frente.X, 0, e.frente.Z)
	return CFrame.lookAt(p, p + f)
end

local function hrp(plr)
	local ch = typeof(plr) == "Instance" and plr.Character or (type(plr) == "table" and plr.Character)
	return ch and ch:FindFirstChild("HumanoidRootPart"), ch
end

function E.entrar(e, plr)
	if e.ocupante then return false, "ocupado" end
	e.ocupante = plr
	if e.prompt then e.prompt.Enabled = false end
	local r, ch = hrp(plr)
	if r then
		r.Anchored = true
		ch:PivotTo(E.cfDentro(e))
	end
	if typeof(plr) == "Instance" then plr:SetAttribute("Escondido", e.id) end
	return true
end

function E.sair(e, plr)
	if e.ocupante ~= plr then return false end
	e.ocupante = nil
	if e.prompt then e.prompt.Enabled = true end
	local r, ch = hrp(plr)
	if r then
		ch:PivotTo(E.cfFora(e))
		r.Anchored = false
	end
	if typeof(plr) == "Instance" then plr:SetAttribute("Escondido", nil) end
	return true
end

function E.de(plr)
	for _, e in ipairs(E.lista) do if e.ocupante == plr then return e end end
	return nil
end

--- esconderijos perto de pos -> { {id, entrada} } por distância (para a busca do Sombra)
function E.perto(pos, raio)
	local t = {}
	for _, e in ipairs(E.lista) do
		local d = (e.entrada - pos).Magnitude
		if d <= raio then table.insert(t, { id = e.id, entrada = e.entrada, d = d }) end
	end
	table.sort(t, function(a, b) return a.d < b.d end)
	return t
end

function E.esvaziar()
	for _, e in ipairs(E.lista) do
		if e.ocupante then E.sair(e, e.ocupante) end
	end
end

function E._reiniciar() E.lista, E.porId = {}, {} end

return E

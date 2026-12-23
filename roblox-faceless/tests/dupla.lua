-- Dupla: servidor e cliente de verdade ligados um no outro (Story: FACELESS-SISTEMAS). dofile("tests/dupla.lua") sobe os dois com EU (id 501)
-- dentro da partida. JOGAR(s) passa o tempo dos dois lados; CORPO_R15 dá juntas e mãos ao personagem; TOCOU(nome) diz se um som saiu.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/cliente_mock.lua")
DUPLA = {}

--- personagem com as juntas R15 que as poses usam
function CORPO_R15(plr, pos)
	local ch = CORPO(plr, pos)
	local function p(nome, tam)
		local x = Instance.new("Part")
		x.Name, x.Size, x.CFrame = nome, tam, CFrame.new(pos)
		x.Parent = ch
		return x
	end
	for _, n in ipairs({ "LowerTorso", "UpperTorso", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand" }) do p(n, Vector3.new(1, 1, 1)) end
	for _, n in ipairs({ "Root", "Waist", "Neck", "LeftHip", "RightHip", "LeftKnee", "RightKnee", "LeftAnkle", "RightAnkle", "LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow" }) do
		local m = Instance.new("Motor6D")
		m.Name, m.Transform = n, CFrame.new()
		m.Parent = ch.UpperTorso
	end
	ch.Humanoid.HipHeight = 2
	ch.Humanoid.FloorMaterial = Enum.Material.Wood
	ch.Humanoid.MoveDirection = Vector3.new()
	return ch
end

SONS = {} -- nome -> quantas vezes tocou
rawset(_G, "TOCOU", function(nome) return (SONS[nome] or 0) end)
local novo = Instance.new
Instance.new = function(c, pai)
	local o = novo(c, pai)
	if c == "Sound" then rawset(o, "Play", function(s) SONS[s.Name] = (SONS[s.Name] or 0) + 1 end) end
	return o
end

--- sobe tudo. opts vai para PALCO.subir; opts.outros = quantos colegas; opts.aparelho = { "toque", W, H }
function DUPLA.subir(opts)
	opts = opts or {}
	PALCO.subir(opts)
	local a = opts.aparelho or { "toque", 800, 360 }
	APARELHO(a[1], a[2], a[3])
	local dono, z = ctx.partida or ctx.lobby, opts.z or 46
	CORPO_R15(EU, Vector3.new(-2, 3, z))
	dono.personagem(EU)
	COLEGAS = {}
	for i = 1, opts.outros or 0 do
		local p = NOVO_JOGADOR(10 + i, "Colega" .. i)
		CORPO_R15(p, Vector3.new(i * 2.5, 3, z))
		dono.personagem(p)
		table.insert(COLEGAS, p)
	end
	LIGAR_REMOTOS(ctx.remotos, function(plr, ev) table.insert(EVENTOS, { plr, ev, MOCK_TIME }) end)
	RODAR_CLIENTE()
	DIAG = CLI("Estado").diag
	return H
end
--- s segundos: servidor a 10 Hz, cliente a 30 quadros
function JOGAR(s, cada)
	for i = 1, math.max(1, math.floor(s * 10 + 0.5)) do
		ANDAR(0.1)
		for _ = 1, 3 do QUADRO(1 / 30) end
		if cada and cada(i) then return true end
	end
	return false
end
--- texto visível em algum lugar da interface?
function VEJO(texto)
	for _, g in ipairs(PG:GetDescendants()) do
		if (g:IsA("TextLabel") or g:IsA("TextButton")) and g.Text:find(texto, 1, true) then
			local o, some = g, (g.TextTransparency or 0) >= 1
			while o and o ~= PG do
				if o:IsA("GuiObject") and o.Visible == false or o:IsA("ScreenGui") and o.Enabled == false then some = true end
				o = o.Parent
			end
			if not some then return g end
		end
	end
	return nil
end

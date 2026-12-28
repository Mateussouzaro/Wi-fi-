-- Smoke real do LOBBY do FACELESS (Story: FACELESS-SISTEMAS), rodado por tools/testar_no_roblox.py logo depois do smoke da partida, na mesma
-- versão SAVED e noutra sessão (os dois modos usam as mesmas pastas do lugar). A viagem é de mentira: Luau Execution não teleporta; o que se
-- prova aqui é que o hall sobe inteiro, que as salas enchem, contam e descem e que as opções do teleporte são aceitas pelo Roblox.
local Config, Dados, Planta = require(Shared.Config), require(Shared.LobbyDados), require(Shared.Planta)
local Viagem = require(Mods.Viagem)
local H, L, EL
local viagens, falhar = {}, true

parte("teleporte", function()
	local o, id = Instance.new("TeleportOptions"), HttpService:GenerateGUID(false)
	o.ReservedServerId = id
	o:SetTeleportData({ jogadores = { 1, 2 }, dif = Config.DIFICULDADE_PADRAO, cap = 1 })
	local d = o:GetTeleportData()
	check("o Roblox aceita o servidor reservado por id e os dados da viagem", o.ReservedServerId == id and type(d) == "table" and d.dif == Config.DIFICULDADE_PADRAO)
end)

parte("hall", function()
	Config.SALAS.CONTAGEM, Config.SALAS.ENTROU, Config.SALAS.CHEIA, Config.SALAS.REPETIR = 4, 3, 2, 3 -- os tempos de verdade estão em tests/test_lobby.lua
	local v = Viagem.criar({ placeId = game.PlaceId, tentativas = 2, espera = 0.2, reservar = function() return "codigo" end, teleportar = function(lugar, js, o)
		table.insert(viagens, { lugar = lugar, n = #js, id = o.id, codigo = o.codigo, dados = o.dados })
		if falhar then error("teleporte recusado (de mentira)") end
		return true
	end })
	H = require(Mods.Boot).iniciar({ teste = true, modo = "LOBBY", viagem = v })
	L = H.lobby
	EL = RS:WaitForChild("Elevadores", 5)
	-- o gancho de teste é da partida: aqui o passo "teste" só não pode derrubar o resto
	local d = H.diagnosticar()
	for _, e in ipairs(d.erros) do table.insert(R.erros, e) end
	check("lobby sobe sem erro", #d.erros == 0, d.erros[1] or (#d.passos .. " passos"))
	check("partes dentro do limite", d.partes < d.limite, d.partes .. " de " .. d.limite)
	check("nenhum objeto sem peça", #H.hotel.semPeca == 0, table.concat(H.hotel.semPeca, ","))
	local p, faltam = 0, {}
	for k, n in pairs(d.pecas.provisoria) do p += n table.insert(faltam, k) end
	check("nenhuma peça provisória", p == 0, table.concat(faltam, ","))
	hotelNoLugar(H.hotel, H.hotel.planta)
	R.partes = d.partes
	do
		local n, vistas = 0, 0
		for _, m in ipairs(H.hotel.pasta:GetDescendants()) do
			if m:IsA("Model") and m:GetAttribute("Peca") == "janela" then
				n += 1
				for _, p in ipairs(m:GetChildren()) do
					local g = p:FindFirstChild("Noite")
					if g and g:IsA("SurfaceGui") and g.Face == Enum.NormalId.Front and g.Vista.Image ~= "" then vistas += 1 end
				end
			end
		end
		check("a noite aparece em cada janela", n >= 7 and vistas == n, vistas .. " de " .. n)
	end
	check("quatro elevadores abertos", EL ~= nil and #EL:GetChildren() == #Dados.ELEVADORES and EL["1"]:GetAttribute("Estado") == "ABERTA", EL and #EL:GetChildren())
	check("pontos de nascer de todos", #workspace:GetDescendants() > 0 and (function()
		local n = 0
		for _, x in ipairs(workspace:GetDescendants()) do if x:IsA("SpawnLocation") then n += 1 end end
		return n >= 1
	end)())
end)

local falsos = {}
local function novo(id, pos)
	local ch = Instance.new("Model")
	ch.Name = "Falso" .. id
	local raiz = Instance.new("Part")
	raiz.Name, raiz.Size, raiz.Anchored, raiz.CanCollide, raiz.CFrame = "HumanoidRootPart", Vector3.new(2, 2, 1), true, false, CFrame.new(pos)
	raiz.Parent = ch
	ch.PrimaryPart = raiz
	ch.Parent = workspace
	local f = { UserId = id, Name = "Falso" .. id, Character = ch }
	falsos[id] = f
	table.insert(H.ctx.falsos, f)
	L.entrar(f)
	L.personagem(f)
	return f
end
local function mover(id, pos) falsos[id].Character:PivotTo(CFrame.new(pos)) end

parte("salas", function()
	local c1, c2 = Vector3.new(Dados.ELEVADORES[1], 3, -5), Vector3.new(Dados.ELEVADORES[2], 3, -5)
	for i = 1, 5 do novo(i, Vector3.new(Dados.NASCER[i].x, 3, Dados.NASCER[i].z)) end
	task.wait(0.5)
	check("parado no hall ninguém entra em sala", EL["1"]:GetAttribute("Estado") == "ABERTA" and next(L.salaDe) == nil)
	mover(1, c1)
	check("pisar na cabine chama o elevador", ate(2, function() return EL["1"]:GetAttribute("Estado") == "CONTANDO" end), EL["1"]:GetAttribute("Estado"))
	check("quem lidera escolhe a dificuldade", L.acao(falsos[1], "sala_dif", "pesadelo") == true and L.salas[1].s.dif == "pesadelo")
	check("capítulo fechado é recusado", L.acao(falsos[1], "sala_cap", 2) == false)
	for i = 2, 4 do mover(i, c1 + Vector3.new(i - 3, 0, 1)) end
	check("cabem quatro", ate(2, function() return #L.salas[1].s.ids == 4 end), #L.salas[1].s.ids)
	mover(5, c1)
	check("o quinto volta para o hall", ate(2, function() return falsos[5].Character:GetPivot().Position.Z > 0 end) and #L.salas[1].s.ids == 4)
	check("a descida que falha abre a grade e conta de novo", ate(12, function() return L.diag.falhas >= 1 end) and EL["1"]:GetAttribute("Estado") == "CONTANDO", EL["1"]:GetAttribute("Estado"))
	falhar = false
	local antes = #viagens
	check("a segunda leva os quatro para um servidor só deles", ate(12, function() return #viagens > antes end) and viagens[#viagens].n == 4 and #viagens[#viagens].id == 36,
		viagens[#viagens] and viagens[#viagens].id and #viagens[#viagens].id)
	check("com a dificuldade escolhida", viagens[#viagens].dados and viagens[#viagens].dados.dif == "pesadelo")
	mover(5, c2)
	check("o outro elevador funciona ao mesmo tempo", ate(2, function() return EL["2"]:GetAttribute("Estado") == "CONTANDO" end))
	local d = H.diagnosticar()
	for _, e in ipairs(d.erros) do table.insert(R.erros, e) end
	check("nenhum erro nos laços", #d.erros == 0, d.erros[1])
	quieto("nenhum erro nem aviso além da descida que o teste recusa", "teleporte recusado (de mentira)")
end)

parte("megafone", function() -- de graça também no saguão
	local Mg, molde = H.ctx.megafone, RS.Moldes:FindFirstChild("Megafone")
	local malhas, led = 0, molde and molde:FindFirstChild("LuzLed", true)
	for _, x in ipairs(molde and molde:GetDescendants() or {}) do if x:IsA("MeshPart") and x.MeshId ~= "" then malhas += 1 end end
	check("o modelo do megafone vai para todo aparelho", malhas >= 6 and led ~= nil and led:IsA("BasePart"), malhas .. " malhas")
	check("qualquer um ergue e fala, sem comprar nada", Mg.acao(falsos[1], "megafone", true) == true and Mg.acao(falsos[1], "megafone_frase", "alo") == true)
	local ev = L.enviados[falsos[2]] or {}
	check("e os outros recebem a frase, com a voz escolhida", ev.tipo == "megafone" and ev.quem == 1 and ev.frase == "alo" and ev.voz == "grave", tostring(ev.tipo) .. " " .. tostring(ev.voz))
	Mg.acao(falsos[1], "megafone", false)
	quieto("megafone no saguão sem erro nem aviso")
end)

parte("loja", function() -- achados e perdidos: a bandeja com as peças de verdade no balcão, a placa e o toque
	local prompt, texto, visor, peso = nil, nil, nil, 0
	for _, o in ipairs(workspace:GetDescendants()) do
		if o:IsA("ProximityPrompt") and o.Parent.Name == "AchadosPrompt" then prompt = o end
		if o:IsA("TextLabel") and o.Text == "ACHADOS E PERDIDOS" then texto = o end
		if o:IsA("BasePart") and o:GetAttribute("Peca") == "radar" then visor = o end
	end
	local faltam = {}
	for _, k in ipairs({ "bandeja_achados", "radar", "relogio_bolso", "sais", "chave_honra", "lanterna_especial", "tenis" }) do
		if (H.diagnosticar().pecas.malha[k] or 0) < 1 then table.insert(faltam, k) else peso += 1 end
	end
	check("os itens da loja estão no balcão, com a malha de verdade", #faltam == 0 and peso == 7, table.concat(faltam, ", "))
	check("a placa e a tela do radar acesas", texto ~= nil and visor ~= nil and visor:HasTag("Acende"))
	local a = {}
	L.enviar = function(plr, ev) table.insert(a, { plr, ev }) end
	check("a bandeja responde ao toque", prompt ~= nil and prompt.Enabled and prompt.MaxActivationDistance == 8 and prompt:GetAttribute("Objeto") == "achados")
	check("e a loja está aberta neste servidor", H.ctx.loja.aberta == true and H.ctx.loja.vende("radar") and not H.ctx.loja.vende("megafone"))
	check("o megafone dourado vai para todo aparelho", RS.Moldes:FindFirstChild("MegafoneVip") ~= nil and #RS.Moldes.MegafoneVip:GetChildren() >= 6)
	-- os uniformes também vestem no saguão, num corpo do Roblox
	local corpo = game:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	corpo.HumanoidRootPart.Anchored = true
	corpo.Parent = workspace
	local semRoupa = {}
	for _, pele in ipairs({ "mensageiro", "governanta", "zelador", "gerente", "honra" }) do
		local molde = require(Mods.Modelos).molde("uni_" .. pele)
		if not (molde and require(Mods.Uniformes).vestir(corpo, pele, molde) and corpo:FindFirstChild("Uniforme") and #corpo.Uniforme:GetChildren() >= 14) then table.insert(semRoupa, pele) end
	end
	check("os uniformes vestem no saguão", #semRoupa == 0 and H.ctx.loja.vende("skins"), table.concat(semRoupa, ", "))
	corpo:Destroy()
	quieto("loja no saguão sem erro nem aviso")
end)

parte("admin", function() -- no saguão o corpo dele só vem quando entra um admin
	local A = H.ctx.admin
	check("sem admin, o corpo dele não é carregado", RS.Moldes:FindFirstChild("Monstro") == nil)
	Config.ADMIN.IDS = { 5 }
	check("o admin é reconhecido ao entrar", A.entrar(falsos[5]) == true and A.entrar(falsos[1]) == false)
	check("e o corpo dele chega para o susto", ate(30, function() return RS.Moldes:FindFirstChild("Monstro") ~= nil end) and #RS.Moldes.Monstro:GetDescendants() >= RS.Moldes.Monstro:GetAttribute("Pecas"))
	check("só o admin assusta", A.acao(falsos[1], "admin_susto", 5) == false and A.acao(falsos[5], "admin_susto", 1) == true and A.diag.sustos == 1)
	quieto("susto no saguão sem erro nem aviso")
end)

return concluir(39)

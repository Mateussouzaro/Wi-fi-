-- Começo comum dos smokes reais (Story: FACELESS-SISTEMAS): tools/testar_no_roblox.py junta este arquivo na frente de cada teste_*_no_roblox.luau.
-- check anota, parte isola a falha do próprio teste, ate espera, concluir imprime a linha SMOKE_JSON.
local HttpService, LogService = game:GetService("HttpService"), game:GetService("LogService")
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local R = { ok = false, checks = {}, erros = {}, harness = {}, log = {}, tempos = {} }
local t0 = os.clock()
local function check(nome, cond, detalhe)
	table.insert(R.checks, { nome = nome, ok = cond == true, detalhe = detalhe ~= nil and tostring(detalhe) or nil })
	print((cond and "ok     " or "FALHOU ") .. nome .. (detalhe ~= nil and (" (" .. tostring(detalhe) .. ")") or ""))
	return cond
end
local function parte(nome, f) -- falha do harness não esconde o resto
	local ok, e = xpcall(f, debug.traceback)
	R.tempos[nome] = math.floor((os.clock() - t0) * 10) / 10
	if not ok then
		table.insert(R.harness, nome .. ": " .. tostring(e))
		print("HARNESS " .. nome .. ": " .. tostring(e))
	end
end
LogService.MessageOut:Connect(function(m, t) if t == Enum.MessageType.MessageError and #R.log < 30 then table.insert(R.log, m) end end)
local function ate(s, fn)
	local fim = os.clock() + s
	repeat
		if fn() then return true end
		task.wait(0.1)
	until os.clock() > fim
	return fn() == true
end
--- minimo = quantas verificações tem de haver (um teste cortado no meio não passa)
local function concluir(minimo)
	local falhas = 0
	for _, c in ipairs(R.checks) do if not c.ok then falhas += 1 end end
	R.ok = falhas == 0 and #R.harness == 0 and #R.checks >= minimo
	R.falhas, R.total, R.segundos = falhas, #R.checks, math.floor(os.clock() - t0)
	print("SMOKE_JSON " .. HttpService:JSONEncode(R))
	return R.ok and 0 or 1
end
local Shared, Mods = RS:WaitForChild("Shared"), SS:WaitForChild("Modules")
--- O que o motor desenha está onde a planta pensa? Medido nas partes de verdade, porque o mock não erra como o motor (na versão 12 o hotel
--- inteiro subiu afundado e nenhum teste viu). hotel = o que Modules/Hotel devolve; planta = Planta.montar() dele.
local function hotelNoLugar(hotel, planta, livres)
	local Modelos = require(Mods.Modelos)
	local n, pior, onde, base, baixas, malhas = 0, 0, "", 0, {}, {}
	for _, m in ipairs(hotel.pasta:GetDescendants()) do
		local chave = m:IsA("Model") and m:GetAttribute("Peca")
		local molde = chave and Modelos.molde(chave, m:GetAttribute("Estrago"))
		if molde then
			local pivo, esc = m:GetPivot(), m:GetScale()
			for _, p in ipairs(m:GetChildren()) do
				local q = p:IsA("MeshPart") and molde:FindFirstChild(p.Name)
				if p:IsA("MeshPart") then table.insert(malhas, p) end
				if q then
					n += 1
					local d = (pivo:PointToObjectSpace(p.Position) - q.Position * esc).Magnitude
					if d > pior then pior, onde = d, chave .. "/" .. p.Name end
				end
			end
			local k = require(Shared.Kit)[chave]
			if k and (k.pivo == "chao" or k.pivo == "vao" or k.pivo == "modulo") and pivo.UpVector.Y > 0.99 then
				local cf, tam = m:GetBoundingBox()
				local pe = cf.Position.Y - tam.Y / 2 - pivo.Position.Y
				base += 1
				if math.abs(pe) > 0.45 then table.insert(baixas, string.format("%s %.2f", chave, pe)) end
			end
		end
	end
	check("cada malha no lugar certo da peça", n > 400 and pior < 0.02, string.format("%d malhas, pior erro %.3f %s", n, pior, onde))
	check("peças de chão e paredes começam no piso", base > 100 and #baixas == 0, base .. " peças, " .. #baixas .. " fora: " .. table.concat(baixas, ", ", 1, math.min(6, #baixas)))
	-- de dentro de cada ambiente, para todos os lados, todo raio tem de bater em alguma peça desenhada
	for _, p in ipairs(malhas) do p.CanQuery = true end
	local o, raios, fogem = RaycastParams.new(), 0, {}
	o.FilterType, o.FilterDescendantsInstances = Enum.RaycastFilterType.Include, malhas
	for _, a in ipairs(planta.ambientes) do
		if not (livres and livres[a.id]) then
			for y = a.y + 5, a.y + a.alt - 4, 12 do
				local c, fora = Vector3.new((a.x0 + a.x1) / 2, y, (a.z0 + a.z1) / 2), 0
				for i = 0, 119 do
					local h = 1 - 2 * (i + 0.5) / 120
					local r, t = math.sqrt(1 - h * h), i * 2.399963
					raios += 1
					if not workspace:Raycast(c, Vector3.new(r * math.cos(t), h, r * math.sin(t)) * 400, o) then fora += 1 end
				end
				if fora > 0 then table.insert(fogem, string.format("%s y%.0f: %d", a.id, y, fora)) end
			end
		end
	end
	for _, p in ipairs(malhas) do p.CanQuery = false end
	check("nenhuma fresta para fora nos ambientes", raios > 200 and #fogem == 0, raios .. " raios; " .. table.concat(fogem, ", ", 1, math.min(12, #fogem)))
end

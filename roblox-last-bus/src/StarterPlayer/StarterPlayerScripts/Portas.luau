-- Portas: folhas que abrem no mercado e na câmara fria, porta de aço da doca, portão do abrigo e a alavanca dele (Story: LASTBUS-CIDADE).
-- O servidor só tira a colisão e publica Aberta (e, nos portões dos túneis, Estado e Ini na pasta deles); o movimento e o barulho são de cada aparelho.
local P = {}
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Kit = require(Shared:WaitForChild("KitDados"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local Pecas = require(script.Parent:WaitForChild("Pecas"))
local rad, clamp = math.rad, math.clamp

-- como cada uma abre: giro em graus na dobradiça (origem da peça) ou "enrola" para cima; s = segundos; som
P.TIPOS = {
	mercado_porta_lateral = { giro = -104, s = 0.7, som = "porta_ferro" },
	camara_porta = { giro = -96, s = 1.1, som = "geladeira" },
	mercado_porta_doca = { enrola = 10.6, s = 2.4, som = "porta_aco" },
}
local estados = {} -- modelo -> { x (0..1), base, partes }
P._estados = estados
local function suave(x) return x * x * (3 - 2 * x) end

local function por(e, t, m)
	local k = suave(e.x)
	if t.giro then
		m:PivotTo(e.base * CFrame.Angles(0, rad(t.giro) * k, 0))
		return
	end
	-- porta de aço: encolhe para cima, com a borda de cima parada (é ela que enrola)
	if not e.partes then
		e.partes = {}
		for _, p in ipairs(m:GetChildren()) do
			if p:IsA("MeshPart") then table.insert(e.partes, { p = p, tam = p.Size, rel = e.base:ToObjectSpace(p.CFrame) }) end
		end
	end
	local topo = 0
	for _, q in ipairs(e.partes) do topo = math.max(topo, q.rel.Position.Y + q.tam.Y / 2) end
	local f = 1 - clamp(t.enrola / math.max(1, topo), 0, 0.92) * k
	for _, q in ipairs(e.partes) do
		q.p.Size = Vector3.new(q.tam.X, math.max(0.1, q.tam.Y * f), q.tam.Z)
		q.p.CFrame = e.base * (q.rel + Vector3.new(0, (topo - q.rel.Position.Y) * (1 - f), 0))
	end
end

local lista, versao = {}, -1
local function reler()
	if versao == Pecas.versao then return end
	versao, lista = Pecas.versao, {}
	for _, i in ipairs(Pecas.lista) do
		if P.TIPOS[i.chave] then table.insert(lista, i) end
	end
	for m in pairs(estados) do if not m.Parent then estados[m] = nil end end
end

-- portões dos túneis ------------------------------------------------------------------------------------------------------------
local portoes = {} -- [pasta] = { folhas = { { m, aberta, fechada } }, braco, eixo, giro, puxada }
local function lerPortao(pasta)
	local g = portoes[pasta]
	if g and g.pronto then return g end
	g = { folhas = {}, puxada = 0 }
	for i = 1, 2 do
		local m = pasta:FindFirstChild("Folha" .. i)
		local fecha = m and m:GetAttribute("Fechada")
		if fecha then table.insert(g.folhas, { m = m, aberta = fecha * CFrame.new(27.2, 0, 0), fechada = fecha }) end
	end
	local a = pasta:FindFirstChild("alavanca_portao")
	local d = Kit.alavanca_portao
	if a and d and d.p and d.p.Eixo then
		local q = d.p.Eixo[1]
		g.eixo = a:GetPivot() * CFrame.new(q[1], q[2], q[3])
		g.braco, g.giro = {}, {}
		for _, p in ipairs(a:GetChildren()) do
			if p:IsA("MeshPart") and string.sub(p.Name, 1, 10) == "Alavanca__" then table.insert(g.braco, { p = p, rel = g.eixo:ToObjectSpace(p.CFrame) }) end
			if p:IsA("MeshPart") and string.sub(p.Name, 1, 6) == "Giro__" then table.insert(g.giro, { p = p, cf = p.CFrame }) end
		end
	end
	g.pronto = #g.folhas == 2 and g.braco ~= nil and #g.braco > 0
	portoes[pasta] = g
	return g
end

local function moverPortao(pasta, dt)
	local g = lerPortao(pasta)
	local estado = pasta:GetAttribute("Estado")
	local fechando = estado == "fechando"
	if fechando then
		local t = clamp((N.agora() - (pasta:GetAttribute("Ini") or 0)) / Config.PARTIDA.PORTAO_SEGUNDOS, 0, 1)
		local k = suave(t)
		for _, f in ipairs(g.folhas) do
			if f.m.Parent then f.m:PivotTo(f.aberta:Lerp(f.fechada, k)) end
		end
	elseif g.estado ~= estado then -- encosta de vez (e quem chegou agora já o vê como está)
		if estado == "arrombado" and g.estado == "fechado" then g.rompe = 0 end
		g.estado = estado
		for _, f in ipairs(g.folhas) do if f.m.Parent then f.m:PivotTo((estado == "fechado" or g.rompe) and f.fechada or f.aberta) end end
	end
	if g.rompe then -- o vento venceu: as folhas batem para os lados e ficam tremendo no trilho
		g.rompe = g.rompe + dt
		local k = math.min(1, g.rompe / 0.32)
		local treme = g.rompe < 1.4 and math.sin(g.rompe * 46) * 0.03 * (1.4 - g.rompe) or 0
		for _, f in ipairs(g.folhas) do if f.m.Parent then f.m:PivotTo(f.fechada:Lerp(f.aberta, clamp(k * k + treme, 0, 1))) end end
		if g.rompe > 1.4 then g.rompe = nil end
	end
	-- alguém puxando: o braço desce junto com o tempo da tarefa
	local alvo = estado ~= "aberto" and 1 or 0
	if alvo == 0 and g.eixo and (g.eixo.Position - N.lugar()).Magnitude < 90 then
		for _, plr in ipairs(game:GetService("Players"):GetPlayers()) do if plr:GetAttribute("Fazendo") == "portao" then alvo = 0.55 end end
	end
	if math.abs(g.puxada - alvo) > 0.002 and g.braco then
		g.puxada = g.puxada + clamp(alvo - g.puxada, -dt * 1.2, dt * 1.2)
		for _, q in ipairs(g.braco) do q.p.CFrame = g.eixo * CFrame.Angles(rad(-74) * suave(g.puxada), 0, 0) * q.rel end
	end
	if fechando then
		for _, q in ipairs(g.giro or {}) do q.p.CFrame = q.cf * CFrame.Angles(0, os.clock() * 7, 0) end
	end
end

local function moverPortoes(dt)
	local mapa = workspace:FindFirstChild("Mapa")
	if not mapa then return end
	for _, pasta in ipairs(mapa:GetChildren()) do if pasta.Name == "Portao" then moverPortao(pasta, dt) end end
	for pasta in pairs(portoes) do if not pasta.Parent then portoes[pasta] = nil end end
end

--- Uma vez por quadro.
function P.passo(dt)
	reler()
	for _, i in ipairs(lista) do
		local t = P.TIPOS[i.chave]
		local aberta = i.m:GetAttribute("Aberta") == true
		local e = estados[i.m]
		if not e then
			e = { x = aberta and 1 or 0, base = i.base }
			estados[i.m] = e
			if aberta then por(e, t, i.m) end
		elseif aberta and e.x < 1 then
			if e.x == 0 then N.avisar("som3d", t.som, i.base.Position + Vector3.new(0, 5, 0)) end
			e.x = math.min(1, e.x + dt / t.s)
			por(e, t, i.m)
		end
	end
	moverPortoes(dt)
end

--- Partida nova.
function P.zerar()
	for m in pairs(estados) do estados[m] = nil end
	portoes = {}
end

return P

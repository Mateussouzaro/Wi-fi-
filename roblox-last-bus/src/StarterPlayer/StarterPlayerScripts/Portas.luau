-- Portas: folhas que abrem no mercado e na câmara fria, porta de aço da doca, portão do abrigo e a alavanca dele (Story: LASTBUS-CIDADE).
-- O servidor só tira a colisão e publica Aberta / Portao / PortaoIni; o movimento e o barulho são de cada aparelho.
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

-- portão do abrigo --------------------------------------------------------------------------------------------------------------
local portao -- { pasta, folhas = { { m, aberta, fechada } }, alavanca = { partes, eixo }, giro = { partes }, puxada }
local function acharPortao()
	local mapa = workspace:FindFirstChild("Mapa")
	local pasta = mapa and mapa:FindFirstChild("Portao")
	if portao and portao.pasta == pasta and portao.pronto then return portao end
	if not pasta then
		portao = nil
		return nil
	end
	portao = { pasta = pasta, folhas = {}, puxada = 0 }
	for i = 1, 2 do
		local m = pasta:FindFirstChild("Folha" .. i)
		if m then table.insert(portao.folhas, { m = m, aberta = m:GetPivot(), fechada = m:GetAttribute("Fechada") }) end
	end
	local a = pasta:FindFirstChild("alavanca_portao")
	local d = Kit.alavanca_portao
	if a and d and d.p and d.p.Eixo then
		local q = d.p.Eixo[1]
		portao.eixo = a:GetPivot() * CFrame.new(q[1], q[2], q[3])
		portao.braco, portao.giro = {}, {}
		for _, p in ipairs(a:GetChildren()) do
			if p:IsA("MeshPart") and string.sub(p.Name, 1, 10) == "Alavanca__" then table.insert(portao.braco, { p = p, rel = portao.eixo:ToObjectSpace(p.CFrame) }) end
			if p:IsA("MeshPart") and string.sub(p.Name, 1, 6) == "Giro__" then table.insert(portao.giro, { p = p, cf = p.CFrame }) end
		end
	end
	portao.pronto = #portao.folhas == 2 and portao.braco ~= nil and #portao.braco > 0
	return portao
end

local function fecharPortao(dt)
	local g = acharPortao()
	if not g then return end
	local estado = N.est("Portao", "aberto")
	local fechando = estado == "fechando"
	if fechando then
		local t = clamp((N.agora() - N.est("PortaoIni", 0)) / Config.PARTIDA.PORTAO_SEGUNDOS, 0, 1)
		local k = suave(t)
		for _, f in ipairs(g.folhas) do
			if f.fechada and f.m.Parent then f.m:PivotTo(f.aberta:Lerp(f.fechada, k)) end
		end
	end
	if estado == "fechado" and not g.fechou then -- encosta de vez (e quem chegou agora já o vê fechado)
		g.fechou = true
		for _, f in ipairs(g.folhas) do if f.fechada and f.m.Parent then f.m:PivotTo(f.fechada) end end
	end
	-- alguém puxando: o braço desce junto com o tempo da tarefa
	local alvo = estado ~= "aberto" and 1 or 0
	if alvo == 0 then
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
	fecharPortao(dt)
end

--- Partida nova.
function P.zerar()
	for m in pairs(estados) do estados[m] = nil end
	portao = nil
end

return P

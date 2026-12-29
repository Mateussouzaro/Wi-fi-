-- Radar: o mapa da estrada com o ônibus, a turma e a tempestade (Story: LASTBUS-INTERFACE). A frente da viagem fica para cima. O mesmo
-- desenho serve para o canto da tela, para a tela do meteorologista dentro do ônibus e para o painel do navegador.
local R = {}
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Icones = require(Shared:WaitForChild("Icones"))
local Config = require(Shared:WaitForChild("Config"))
local Rota = require(Shared:WaitForChild("Rota"))
local Viagem = require(Shared:WaitForChild("Viagem"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local C, novo = S.C, S.novo
local M = Icones._mapa -- { escala, x0, z0, largura, altura, n }: ladrilhos em fila, dois por imagem (coluna da esquerda e da direita)

--- Mundo (X, Z) -> ponto do mapa inteiro, em pixels; a estrada sobe, então y vai ficando negativo
function R.ponto(x, z) return (z - M.z0) * M.escala, (M.x0 - x) * M.escala end

--- x em que a estrada desta viagem acaba.
local ate, fim = nil, 0
local function fimX()
	if ate ~= Viagem.fim() then
		ate = Viagem.fim()
		fim = Rota.ponto(ate, "A") + 130
	end
	return fim
end

--- Cria um mapa dentro de `pai`. o = { larg, alt, studs (largura mostrada em studs), segue = false para mostrar um trecho fixo, tom (cor do
--- desenho), eu, ancora } -> { base, passo(), foco(x, z) }
function R.novo(pai, props, o)
	local base = novo("Frame", pai, { Name = "Radar", BackgroundColor3 = Color3.fromRGB(34, 44, 40), ClipsDescendants = true })
	for k, v in pairs(props) do base[k] = v end
	local W, H = o.larg, o.alt
	local k = W / (o.studs * M.escala) -- unidades de tela por pixel do mapa
	local alca = { base = base, k = k, marcas = {} }
	-- só os ladrilhos à vista existem: cada pedaço da estrada baixa a imagem dele quando se chega perto
	local ladrilhos = {}
	local function ladrilho(i)
		local f = ladrilhos[i]
		if not f then
			local par = math.floor(i / 2)
			f = novo("ImageLabel", base, { Name = "Mapa" .. i, Image = S.imagem("minimapa" .. (par > 0 and par + 1 or "")), ImageRectOffset = Vector2.new(i % 2 * M.largura, 0), ImageRectSize = Vector2.new(M.largura, M.altura), Size = UDim2.fromOffset(M.largura * k, M.altura * k), ImageColor3 = o.tom or C.branco })
			ladrilhos[i] = f
		end
		return f
	end
	-- o que já é da tempestade
	local frente = novo("Frame", base, { Name = "Tempestade", BackgroundColor3 = C.perigo, Size = UDim2.new(1, 0, 0, H * 3), ZIndex = 2 })
	novo("UIGradient", frente, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.07, 0.72), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(1, 0.35) }) })
	local marca
	local function icone(nome, cor, tam, z)
		local f = novo("Frame", base, { Name = nome, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(tam, tam), ZIndex = z or 4, Visible = false })
		S.icone(f, nome, C.preto, { Size = UDim2.fromScale(1.3, 1.3), ZIndex = z or 4, ImageTransparency = 0.25 })
		return f, S.icone(f, nome, cor, { Name = "Dentro", Size = UDim2.fromScale(1, 1), ZIndex = (z or 4) + 1 })
	end
	marca = icone
	local tor = marca("tornado", C.perigo, W * 0.2, 6)
	local alvo = marca("estrela", C.laranja, W * 0.13, 5)
	local bus = marca("seta", C.led, W * 0.17, 7)
	local euM = marca("pessoa", C.branco, W * 0.11, 7)
	local cx, cy = 0, 0 -- centro mostrado, em pixels do mapa
	local function ondeTela(x, z)
		local px, py = R.ponto(x, z)
		return (px - cx) * k + W / 2, (py - cy) * k + H * (o.ancora or 0.62)
	end
	alca.ondeTela = ondeTela
	local function por(f, x, z, borda)
		local a, b = ondeTela(x, z)
		local m = borda or 0
		local fora = a < m or a > W - m or b < m or b > H - m
		if fora and not borda then
			f.Visible = false
			return false
		end
		f.Visible = true
		f.Position = UDim2.fromOffset(math.clamp(a, m, W - m), math.clamp(b, m, H - m))
		return not fora
	end
	local pinos, carona = {}, {}
	--- Atualiza tudo (5 a 10 vezes por segundo).
	function alca.passo()
		local b = N.onibus()
		local bp = b and b.chassi.Position or Vector3.new()
		local foco = bp
		if o.eu and not N.dentro() and N.livre() then foco = N.lugar() end
		if o.segue == false then
			cx, cy = R.ponto(o.x, o.z)
		else
			cx, cy = R.ponto(foco.X, foco.Z)
		end
		local sobe = H * (o.ancora or 0.62)
		local _, topo = R.ponto(fimX(), 0)
		local de, ate = math.floor(-(cy + (H - sobe) / k) / M.altura), math.floor(-math.max(cy - sobe / k, topo) / M.altura)
		for i, f in pairs(ladrilhos) do f.Visible = i >= de and i <= ate end
		for i = math.max(0, de), math.min(ate, M.n - 1) do
			ladrilho(i).Position = UDim2.fromOffset((0 - cx) * k + W / 2, (-(i + 1) * M.altura - cy) * k + sobe)
			ladrilhos[i].Visible = true
		end
		local t = N.T
		local ativa = t.ativa
		local _, ty = ondeTela(t.x + Config.TORNADO.RAIO_NUCLEO, t.z)
		frente.Visible = ativa and ty < H
		if frente.Visible then frente.Position = UDim2.fromOffset(0, ty) end
		if ativa then
			por(tor, t.x, t.z, W * 0.09)
		else
			tor.Visible = false
		end
		if b then
			por(bus, bp.X, bp.Z, W * 0.08)
			local l = b.chassi.CFrame.LookVector
			bus.Rotation = math.deg(math.atan2(l.Z, l.X))
		end
		local mostraEu = o.eu and not N.dentro() and N.corpo() ~= nil
		if mostraEu then
			local p = N.lugar()
			por(euM, p.X, p.Z, W * 0.06)
		else
			euM.Visible = false
		end
		local a = N.est("Alvo")
		if a then por(alvo, a.X, a.Z, W * 0.07) else alvo.Visible = false end
		-- a turma do lado de fora
		local usados = 0
		for _, plr in ipairs(Players:GetPlayers()) do
			if (plr ~= N.eu or not mostraEu) and plr:GetAttribute("BP") == nil and not plr:GetAttribute("Perdido") then
				local _, h = N.corpo(plr)
				if h then
					usados = usados + 1
					local f = pinos[usados]
					if not f then
						f = novo("Frame", base, { Name = "Pino", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(W * 0.06, W * 0.06), ZIndex = 5 })
						S.canto(f, 0, 0.5)
						S.contorno(f, C.preto, 1)
						pinos[usados] = f
					end
					f.BackgroundColor3 = plr:GetAttribute("Caido") and C.perigo or plr:GetAttribute("Resgate") and C.laranja or (plr:GetAttribute("Sinal") or 0) > N.agora() and C.amarelo or C.bom
					por(f, h.Position.X, h.Position.Z, W * 0.04)
				end
			end
		end
		for i = usados + 1, #pinos do pinos[i].Visible = false end
		-- quem espera carona (e o esconderijo que alguém contou)
		local l = R.gente and R.gente() or {}
		for i, q in ipairs(l) do
			local f = carona[i]
			if not f then
				f = novo("Frame", base, { Name = "Carona", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(W * 0.085, W * 0.085), ZIndex = 5 })
				S.canto(f, 0, 0.5)
				S.contorno(f, C.preto, 1)
				carona[i] = f
				S.icone(f, "pessoa", C.tinta, { Size = UDim2.fromScale(0.8, 0.8) })
			end
			if f.Icone:GetAttribute("Qual") ~= q.icone then
				f.Icone:SetAttribute("Qual", q.icone)
				S.trocarIcone(f.Icone, q.icone)
			end
			f.BackgroundColor3 = q.id and C.agua or C.amarelo
			por(f, q.pos.X, q.pos.Z)
		end
		for i = #l + 1, #carona do carona[i].Visible = false end
	end
	--- Muda o trecho mostrado por um mapa parado.
	function alca.foco(x, z) o.x, o.z = x, z end
	return alca
end

return R

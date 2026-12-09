-- Chegada do carro comprado ou roubado (acabamento ROUBE-F1, item 3). Story: ROUBE-F1.
-- O SERVIDOR já pôs o carro na vaga (CFrame final, GarageService.adicionarCarro) e marcou os atributos ChegadaTipo,
-- ChegadaDe (esteira ou portão), ChegadaPortao e ChegadaEm. Aqui, só no cliente, o carro rola da origem até o portão e
-- do portão até a vaga (PivotTo local, nunca replicado) e solta faísca + confete na cor da raridade. Sem dado de jogo.
-- ROUBE-BONITO-FX: na ENTREGA (ChegadaTipo "entrega") o carro cai do alto na vaga e quica (UI/Efeitos.queda), com
-- poeira no impacto, confete + moedas, "+$X/s" em 3D (renda do carro) e o dono comemora (UI/Poses.comemorar).
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Chegada = {}

--- Ajustes visuais (s, studs, partículas).
Chegada.AJUSTES = { TEMPO = 1.6, JANELA = 3, DIST_MAX = 60, ALTURA_ORIGEM = 0.5, FAISCAS = 36, CONFETES = 50, VIDA_FX = 2.5 }

local ativos = {} -- { model, pontos, total, t }
local ctxRef

local function suave(t) return t * t * (3 - 2 * t) end

--- Pontos do caminho (CFrames) da origem `de` ao `final`, passando pelo portão. A origem fica a no máximo
--- DIST_MAX do portão (a esteira é longe: o carro surge na rua e rola, curto). O último ponto é exatamente `final`.
function Chegada.trajeto(de: Vector3, portao: Vector3, final: CFrame)
	local A = Chegada.AJUSTES
	local y = final.Position.Y
	local p = Vector3.new(portao.X, y, portao.Z)
	local o = Vector3.new(de.X, y, de.Z)
	local d = o - p
	if d.Magnitude > A.DIST_MAX then o = p + d.Unit * A.DIST_MAX end
	local pontos = {}
	local function olhando(a, b) if (b - a).Magnitude < 0.05 then return final.Rotation + a end return CFrame.lookAt(a, b) end
	if (o - p).Magnitude > 1 then table.insert(pontos, olhando(o, p)) end
	table.insert(pontos, olhando(p, final.Position))
	table.insert(pontos, final)
	return pontos
end

--- CFrame no instante t (0..1) ao longo dos pontos, proporcional à distância.
function Chegada.amostrar(pontos, t: number): CFrame
	if #pontos == 1 or t >= 1 then return pontos[#pontos] end
	local total, seg = 0, {}
	for i = 1, #pontos - 1 do
		seg[i] = (pontos[i + 1].Position - pontos[i].Position).Magnitude
		total += seg[i]
	end
	if total <= 0 then return pontos[#pontos] end
	local alvo = math.max(0, t) * total
	for i = 1, #pontos - 1 do
		if alvo <= seg[i] or i == #pontos - 1 then
			local k = seg[i] > 0 and math.min(1, alvo / seg[i]) or 1
			return pontos[i]:Lerp(pontos[i + 1], k)
		end
		alvo -= seg[i]
	end
	return pontos[#pontos]
end

--- Faísca + confete na cor da raridade, no ponto `cf`. Devolve a Part (invisível) que segura os emissores.
function Chegada.explosao(cf: CFrame, raridade: number)
	local A = Chegada.AJUSTES
	local Config = require(RS.Shared.Config)
	local r = Config.RARIDADES[raridade] or Config.RARIDADES[1]
	local c1 = r.cor2 or r.cor
	local c2 = r.cor:Lerp(Color3.new(1, 1, 1), 0.5)
	local p = Instance.new("Part")
	p.Name = "FxChegada"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
	p.Size = Vector3.new(6, 1, 10)
	p.CFrame = cf * CFrame.new(0, 2, 0)
	local cor = r.arcoIris and ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 220, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 220, 60)) })
		or ColorSequence.new(c1, c2)
	local fa = Instance.new("ParticleEmitter")
	fa.Name = "Faiscas"
	fa.Color, fa.LightEmission, fa.Rate, fa.Enabled = cor, 1, 0, false
	fa.Size = NumberSequence.new(0.6, 0)
	fa.Speed, fa.SpreadAngle, fa.Lifetime = NumberRange.new(14, 24), Vector2.new(60, 60), NumberRange.new(0.5, 0.9)
	fa.Parent = p
	local co = Instance.new("ParticleEmitter")
	co.Name = "Confete"
	co.Color, co.Rate, co.Enabled = cor, 0, false
	co.Size = NumberSequence.new(0.35)
	co.Speed, co.SpreadAngle, co.Lifetime = NumberRange.new(18, 28), Vector2.new(35, 35), NumberRange.new(1.4, 2)
	co.Acceleration = Vector3.new(0, -30, 0)
	co.RotSpeed, co.Drag = NumberRange.new(-300, 300), 1.5
	co.Parent = p
	p.Parent = workspace
	fa:Emit(A.FAISCAS)
	co:Emit(A.CONFETES)
	task.delay(A.VIDA_FX, function() p:Destroy() end)
	return p
end

--- Começa a animação de um carro recém-chegado (se os atributos forem recentes). true se animou.
function Chegada.observar(model)
	if not model:IsA("Model") then return false end
	local em, de, portao = model:GetAttribute("ChegadaEm"), model:GetAttribute("ChegadaDe"), model:GetAttribute("ChegadaPortao")
	if type(em) ~= "number" or typeof(de) ~= "Vector3" or typeof(portao) ~= "Vector3" then return false end
	if ctxRef and ctxRef.agora() - em > Chegada.AJUSTES.JANELA then return false end -- entrou depois (streaming, novo jogador)
	local final = model:GetPivot()
	local FX = ctxRef and ctxRef.modulos and ctxRef.modulos.Efeitos
	if FX and model:GetAttribute("ChegadaTipo") == "entrega" then
		model:PivotTo(final + Vector3.new(0, ctxRef.Config.FX.QUEDA_ALT, 0))
		table.insert(ativos, { model = model, queda = true, t = 0, final = final, raridade = model:GetAttribute("Raridade") or 1 })
		return true
	end
	local pontos = Chegada.trajeto(de, portao, final)
	model:PivotTo(pontos[1])
	table.insert(ativos, { model = model, pontos = pontos, t = 0, final = final, raridade = model:GetAttribute("Raridade") or 1 })
	return true
end

--- Fim da entrega: moedas, "+$/s" em 3D e o dono comemora.
function Chegada.entregue(a)
	local FX = ctxRef and ctxRef.modulos and ctxRef.modulos.Efeitos
	if not FX then return end
	local pos = a.final.Position
	FX.moedas(pos + Vector3.new(0, 3, 0))
	FX.confete(pos + Vector3.new(0, 4, 0))
	local def = ctxRef.CarCatalog.get(a.model:GetAttribute("CarroId") or "")
	if def then
		local ok, renda = pcall(ctxRef.Economia.renda, def)
		if ok and type(renda) == "number" then
			FX.texto3D(pos + Vector3.new(0, 7, 0), ctxRef.t("fx_renda", ctxRef.Formato.dinheiro(math.floor(renda + 0.5))), ctxRef.Tema.COR.dinheiro)
		end
	end
	local dono = a.model:GetAttribute("DonoId")
	if type(dono) == "number" and ctxRef.modulos.Poses and ctxRef.modulos.Poses.comemorar then ctxRef.modulos.Poses.comemorar(dono) end
	ctxRef.som("moedas")
end

--- Avança as animações (RenderStepped). No fim volta ao CFrame exato do servidor e solta a explosão.
function Chegada.passo(dt: number)
	for i = #ativos, 1, -1 do
		local a = ativos[i]
		if a.queda then
			local F = ctxRef.Config.FX
			a.t += dt / F.QUEDA_T
			local FX = ctxRef.modulos.Efeitos
			if not a.model.Parent then
				table.remove(ativos, i)
			elseif a.t >= 1 then
				a.model:PivotTo(a.final)
				table.remove(ativos, i)
				Chegada.explosao(a.final, a.raridade)
				Chegada.entregue(a)
			else
				a.model:PivotTo(a.final + Vector3.new(0, FX.queda(a.t) * F.QUEDA_ALT, 0))
				if not a.bateu and a.t >= 0.55 then
					a.bateu = true
					FX.anel(a.final.Position, Color3.new(1, 1, 1), 12, 0.45)
					FX.nuvem(a.final.Position + Vector3.new(0, 1, 0), 6, 0.5, Color3.fromRGB(235, 222, 196))
				end
			end
		else
		a.t += dt / Chegada.AJUSTES.TEMPO
		if not a.model.Parent then
			table.remove(ativos, i)
		elseif a.t >= 1 then
			a.model:PivotTo(a.final)
			table.remove(ativos, i)
			Chegada.explosao(a.final, a.raridade)
			if ctxRef then ctxRef.som("compra") end
		else
			a.model:PivotTo(Chegada.amostrar(a.pontos, suave(a.t)))
		end
		end
	end
end

function Chegada.ativos() return #ativos end

function Chegada.criar(ctx)
	ctxRef = ctx
	ativos = {}
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Model") and d:GetAttribute("ChegadaEm") then
			task.defer(Chegada.observar, d) -- espera os atributos e as peças chegarem
		end
	end)
	RunService.RenderStepped:Connect(Chegada.passo)
end

return Chegada

-- Modelos: devolve qualquer peça do kit pronta para usar (Story: FACELESS-SISTEMAS). Primeiro o molde enviado, que já vem no arquivo do
-- lugar em ServerStorage/Kit (build.py, sem InsertService); sem molde, a peça provisória de blocos do mesmo tamanho (Provisorio).
-- As malhas não têm colisão: quem segura o jogador são as caixas de Shared/Planta. O monstro (malha com ossos) vem por Ids.modelos.
local Modelos = {}
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = RS:WaitForChild("Shared")
local Kit = require(Shared.Kit)
local Acab = require(Shared.Acabamentos)
local Art = require(Shared.Articulacoes)
local Provisorio = require(script.Parent.Provisorio)
local Telas = require(script.Parent.Telas)

Modelos.estado = { malha = {}, provisoria = {} } -- chave -> quantas peças de cada tipo foram colocadas

--- molde enviado da chave (com o estrago pedido ou a base; revest = mesmo molde com outro material, build.py REVESTIR) ou nil.
--- O pivô do molde é a origem dele (design/kit.md) e é escrito aqui de novo: na versão 12 o motor o trocou pelo meio da caixa ao abrir o
--- arquivo, e todas as peças desceram metade da própria altura.
local certos = setmetatable({}, { __mode = "k" })
function Modelos.molde(chave, e, revest)
	local kit = SS:FindFirstChild("Kit")
	if not kit then return nil end
	local r = revest and ("__" .. revest) or ""
	local m = (e and kit:FindFirstChild(chave .. "_" .. e .. r)) or kit:FindFirstChild(chave .. r)
	if m and not certos[m] then
		m.WorldPivot = CFrame.new()
		certos[m] = true
	end
	return m
end

local function parte(p, esc, cf, m, sombra)
	local x = Instance.new("Part")
	x.Name = p.nome .. "__" .. p.material
	x.Anchored, x.CanCollide, x.CanTouch, x.CanQuery = true, false, false, false
	x.CastShadow = sombra
	if p.forma ~= "Block" then x.Shape = Enum.PartType[p.forma] end
	x.Size = p.tam * esc
	x.CFrame = cf * CFrame.new(p.cf.Position * esc) * p.cf.Rotation
	x.TopSurface, x.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	Acab.vestir(x, p.material, p.cor)
	x.Parent = m
	return x
end

--- monta uma lista de blocos (Provisorio.resolver) num Model com o pivô em cf
function Modelos.blocos(lista, cf, nome, esc)
	local m = Instance.new("Model")
	m.Name = nome
	esc = esc or 1
	for _, p in ipairs(lista) do
		local vol = p.tam.X * p.tam.Y * p.tam.Z * esc ^ 3
		parte(p, esc, cf, m, vol > 0.4 and p.nome:sub(1, 3) ~= "Luz")
	end
	m.WorldPivot = cf
	return m
end

--- coloca uma peça do kit: opts = { e = estrago, esc = escala, nome =, revest =, tingir = { [material] = Color3 } } -> Model
function Modelos.criar(chave, cf, pai, opts)
	opts = opts or {}
	local molde = Modelos.molde(chave, opts.e, opts.revest)
	local m
	if molde then
		m = molde:Clone()
		if opts.esc and opts.esc ~= 1 then m:ScaleTo(opts.esc) end
		m:PivotTo(cf)
		Modelos.estado.malha[chave] = (Modelos.estado.malha[chave] or 0) + 1
	else
		local l = Provisorio.pecas(chave, opts.e)
		if not l then return nil end
		m = Modelos.blocos(l, cf, chave, opts.esc)
		Modelos.estado.provisoria[chave] = (Modelos.estado.provisoria[chave] or 0) + 1
	end
	m.Name = opts.nome or chave
	m:SetAttribute("Peca", chave)
	if opts.e then m:SetAttribute("Estrago", opts.e) end
	if opts.tingir then
		for _, p in ipairs(m:GetChildren()) do
			local mat = Art.material(p.Name)
			if mat and opts.tingir[mat] then Acab.tingirMalha(p, mat, opts.tingir[mat]) end
		end
	end
	Telas.vestir(m, chave, cf)
	if Art.DEFS[chave] then
		m:SetAttribute("Pivo", cf) -- o cliente gira e desliza as partes em volta deste ponto, sem depender do pivô que o motor dele calcular
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		CollectionService:AddTag(m, "Articulado")
	end
	if chave == "telefone" or chave == "prateleira_louca" or chave == "aparador" or chave == "tanque_vidro" then CollectionService:AddTag(m, "Soa") end -- Som (cliente) vigia o atributo Tocando
	m.Parent = pai
	return m
end

--- a peça existe no kit (enviada ou provisória)?
function Modelos.existe(chave) return Kit[chave] ~= nil and (Modelos.molde(chave) ~= nil or Provisorio.tem(chave)) end

--- partes de um grupo ("Folha", "LuzCupula", ...)
function Modelos.grupo(m, nome)
	local t = {}
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and Art.grupo(p.Name) == nome then table.insert(t, p) end
	end
	return t
end

--- pede ao cliente que leve um grupo para t (0 a 1) em s segundos
function Modelos.mover(m, grupo, t, s)
	m:SetAttribute(grupo .. "_s", s or 0.5)
	m:SetAttribute(grupo, t)
end

--- malha avulsa por id (monstro); trocável nos testes
local TENTAR = 4
--- o corpo dele (malhas com ossos, enviado pela arte): uma cópia limpa para os clientes, parada e sem colisão. Tenta de novo se a rede falhar
function Modelos.corpo(id, esperar)
	local ok, caixa
	for i = 1, TENTAR do
		ok, caixa = pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
		if ok then break end
		if i < TENTAR then (esperar or task.wait)(i) end
	end
	if not ok then error("o corpo dele não carregou: " .. tostring(caixa)) end
	local m = caixa:FindFirstChildWhichIsA("Model", true) or caixa
	m.Parent = nil
	m.Name = "Monstro"
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery = true, false, false, false
			d.CastShadow = d.Transparency < 1
		elseif d:IsA("CFrameValue") or d:IsA("AnimationController") or d:IsA("LuaSourceContainer") then
			d:Destroy() -- sobras da importação
		end
	end
	if caixa ~= m then caixa:Destroy() end
	return m
end

function Modelos._reiniciar() Modelos.estado = { malha = {}, provisoria = {} } end

return Modelos

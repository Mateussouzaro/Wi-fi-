-- Esteira da avenida (design/brief.md §2 e §6; plan.md §3: spawnIdol/runwayPos do Chute e Rouba). Story: ROUBE-C.
-- Um carro a cada INTERVALO s (máx. MAX_UNIDADES), de esteira.inicio (z=+150) a -z a VELOCIDADE studs/s por
-- COMPRIMENTO studs. Raridade: Economia.sortearRaridade (chances do evento + garantia PITY). Cada unidade: Model
-- Atomic com atributos Remotes.ATRIBUTOS.Unidade, BillboardGui "Etiqueta" (nome, raridade na cor, preço, renda/s) e
-- ProximityPrompt "Comprar". Compra: trava da unidade ANTES de cobrar (um comprador só); falhou = destrava.
-- Ganchos de FX: atributo "Fx" do Model (Config.RARIDADES[r].fx), remoto Revelacao, e Esteira.aoSurgir (lista de fn).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economia = require(RS.Shared.Economia)
local Formato = require(RS.Shared.Formato)

local ES = Config.ESTEIRA
local Esteira = {}

--- Ajustes técnicos: distância do prompt de compra, altura da etiqueta, raridade mínima que manda Revelacao.
Esteira.AJUSTES = { DIST_COMPRA = 14, ALTURA_ETIQUETA = 6, REVELAR_DE = 4 }
Esteira.aoSurgir = {} -- fn(unidade) chamada a cada spawn (FX extras)

local ctx
local unidades = {} -- [id] = { id, def, model, t0, preco, renda, off, vendida }
local proxId, proxSpawn, semPremio = 0, 0, 0
local pasta

function Esteira.iniciar(c)
	ctx = c
	pasta = Instance.new("Folder")
	pasta.Name = "Unidades"
	pasta.Parent = c.mapa.model:FindFirstChild("Esteira") or c.mapa.model
	proxSpawn = c.agora()
end

function Esteira.unidades() return unidades end
function Esteira.semPremio() return semPremio end

local function rotulo(pai, nome, y, h, texto, cor)
	local t = Instance.new("TextLabel")
	t.Name = nome
	t.Size = UDim2.new(1, 0, h, 0)
	t.Position = UDim2.new(0, 0, y, 0)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = cor or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.Text = texto
	t.Parent = pai
	return t
end

--- Cria uma unidade agora. def opcional (testes/eventos); senão sorteia com evento e garantia.
function Esteira.spawnar(agora: number, def)
	local n = 0
	for _ in pairs(unidades) do n = n + 1 end
	if n >= ES.MAX_UNIDADES then return nil end
	local ev = ctx.eventos and ctx.eventos.atual()
	if not def then
		local r = Economia.sortearRaridade(ev, semPremio, ctx.rng:NextNumber())
		def = Economia.sortearCarro(r, ev, ctx.rng:NextNumber())
	end
	if def.raridade >= Config.PITY.RARIDADE then semPremio = 0 else semPremio = semPremio + 1 end
	proxId += 1
	local rar = Config.RARIDADES[def.raridade]
	local cf = ctx.mapa.esteira.inicio
	local m = ctx.garagens.montarModelo(def, cf, {})
	m.Name = "Unidade" .. proxId
	pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end)
	local preco = Economia.preco(def)
	local renda = math.floor(Economia.renda(def) * 10 + 0.5) / 10
	local dur = ES.COMPRIMENTO / ES.VELOCIDADE
	for k, v in pairs({ UnidadeId = proxId, CarroId = def.id, Raridade = def.raridade, Preco = preco, Renda = renda,
		ExpiraEm = agora + dur, Vendida = false, Fx = rar.fx }) do m:SetAttribute(k, v) end
	local b = Instance.new("BillboardGui")
	b.Name = "Etiqueta"
	b.Size = UDim2.fromOffset(220, 110)
	b.StudsOffset = Vector3.new(0, Esteira.AJUSTES.ALTURA_ETIQUETA, 0)
	b.MaxDistance = 120
	b.LightInfluence = 0
	b.Adornee = m.PrimaryPart
	local cor = rar.cor2 or rar.cor
	local secreto = def.raridade == Config.R.secreto
	rotulo(b, "Nome", 0, 0.3, secreto and "???" or def.nome)
	rotulo(b, "Raridade", 0.3, 0.22, rar.nome, cor)
	rotulo(b, "Preco", 0.52, 0.26, Formato.dinheiro(preco), Color3.fromRGB(120, 255, 120))
	rotulo(b, "Renda", 0.78, 0.22, "+" .. Formato.dinheiro(renda) .. "/s", Color3.fromRGB(255, 230, 120))
	b.Parent = m.PrimaryPart
	local p = Instance.new("ProximityPrompt")
	p.Name = "Comprar"
	p.ActionText = "COMPRAR"
	p.ObjectText = def.nome .. " " .. Formato.dinheiro(preco)
	p.HoldDuration = 0
	p.MaxActivationDistance = Esteira.AJUSTES.DIST_COMPRA
	p.RequiresLineOfSight = false
	p.Parent = m.PrimaryPart
	local id = proxId
	p.Triggered:Connect(function(plr)
		local ok, mot = Esteira.comprar(plr, id)
		if not ok then ctx.aviso(plr, mot, "erro") end
	end)
	m.Parent = pasta
	local u = { id = id, def = def, model = m, t0 = agora, preco = preco, renda = renda, off = cf:ToObjectSpace(m:GetPivot()), vendida = false }
	unidades[id] = u
	if def.raridade >= Esteira.AJUSTES.REVELAR_DE or rar.avisoServidor then
		ctx.todos("Revelacao", { carroId = def.id, raridade = def.raridade, unidadeId = id })
	end
	for _, f in ipairs(Esteira.aoSurgir) do pcall(f, u) end
	return u
end

local function remover(id)
	local u = unidades[id]
	if u then u.model:Destroy() unidades[id] = nil end
end

function Esteira.passo(agora: number)
	if agora >= proxSpawn then
		Esteira.spawnar(agora)
		proxSpawn = agora + ES.INTERVALO
		pasta:SetAttribute("ProximoEm", proxSpawn) -- contagem regressiva até o próximo carro
	end
	local ini = ctx.mapa.esteira.inicio
	for id, u in pairs(unidades) do
		local dist = ES.VELOCIDADE * (agora - u.t0)
		if dist >= ES.COMPRIMENTO then
			remover(id)
		else
			u.model:PivotTo(ini * CFrame.new(0, 0, -dist) * u.off)
		end
	end
end

--- Compra da unidade (prompt ou remoto Comprar). Devolve true, uid ou false, motivo (Textos.MOTIVOS).
function Esteira.comprar(plr, id)
	if type(id) ~= "number" then return false, "invalido" end
	local u = unidades[id]
	if not u or u.vendida then return false, "vendido" end
	local d = ctx.dados.get(plr)
	if not d then return false, "invalido" end
	if not ctx.anti.perto(plr, u.model:GetPivot().Position, Esteira.AJUSTES.DIST_COMPRA) then return false, "longe" end
	u.vendida = true -- trava ANTES de cobrar: ninguém mais compra esta unidade
	if d.dinheiro < u.preco then u.vendida = false return false, "sem_dinheiro" end
	if not ctx.garagens.vagaLivre(plr) then u.vendida = false return false, "garagem_cheia" end
	ctx.dados.gastar(plr, u.preco)
	local uid, mot = ctx.garagens.adicionarCarro(plr, u.def.id, nil, u.model:GetPivot().Position, "esteira")
	if not uid then
		ctx.dados.addDinheiro(plr, u.preco)
		u.vendida = false
		return false, mot
	end
	u.model:SetAttribute("Vendida", true)
	remover(id)
	ctx.todos("Venda", { unidadeId = id, compradorId = plr.UserId, carroId = u.def.id })
	ctx.progresso.aposCompra(plr, u.def, u.preco, "esteira")
	ctx.aviso(plr, "compra_ok", "sucesso", { u.def.nome })
	return true, uid
end

return Esteira

-- Barracas da praça (v2; design/brief-v2.md §4, design/plan-v2.md §2 e §4 "G3"). Story: ROUBE-V2-G3.
-- Tapetes de pisar (e ProximityPrompt no balcão) abrem a barraca no cliente (evento BarracaAbrir); remoto
-- Barraca(barracaId, itemId, extra?) compra/vende; remoto Colecao() devolve o álbum. Tudo validado aqui:
-- jogador com save, perto do tapete da barraca, dinheiro, ids das listas do Config. Números só em Config
-- (BARRACAS, BOOSTS, LANCHES, COLECAO, LOJA, LOJA_ROBUX); contas em Shared/Economia.
--
-- Buffs (ctx.buffs = Barracas): bônus (velocidade/ima/renda2x) ficam no save em boostsAte[id] (os.time; continuam
-- correndo fora do jogo); lanche é um por vez, 60 s, só na sessão (o novo substitui o atual). Quem lê:
--   Barracas.ativo(plr, id, agora), bonusVelocidade, multPulo, multMedidor, janelaPerfeita, multAtordoamento,
--   multRenda (renda ×2), bonusColecao (+5% por raridade completa, teto Config.COLECAO.TETO).
-- A renda recebe renda×2 e coleção por Robux.multRenda (Renda.porSeg já passa multRobux; NÃO somar bonusColecao de
-- novo no Renda). WalkSpeed/pulo: aplicados aqui só quando o jogador NÃO carrega nem está atordoado (o Carregar do G2
-- é o dono nesses estados e lê BonusVelocidade); Config.LOJA.APLICAR_VELOCIDADE = false desliga.
-- Coleção: todo carro que aparece no save (entregue pelo G2, fundido, presente) entra no álbum no passo seguinte.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local Economia = require(RS.Shared.Economia)
local CarCatalog = require(RS.Shared.CarCatalog)
local Textos = require(RS.Shared.Textos)
local Ids = require(RS.Shared.Ids)

local L = Config.LOJA
local B = Config.BARRACAS
local Barracas = {}

--- Relógio de parede do save (boostsAte). Os testes trocam por um relógio falso.
Barracas.relogio = function() return os.time() end

local ctx = nil
local sobre, lanche, aplicado, proxIma, ligadas = {}, {}, {}, {}, {}
local proxPasso = 0

local function achar(lista, id)
	for i, x in ipairs(lista) do
		if x.id == id or x.chave == id then return x, i end
	end
	return nil
end

--- Barracas do mapa (MapBuilder.decor preenche handle.barracas; pode chegar depois do iniciar).
function Barracas.tapetes()
	return (ctx and ctx.mapa and ctx.mapa.barracas) or {}
end

local function horizontal(a: Vector3, b: Vector3): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

--- O jogador está perto (≤ max + folga) do tapete da barraca id?
function Barracas.perto(plr, id: string, max: number?): boolean
	local b = Barracas.tapetes()[id]
	if not (b and b.tapete and ctx.anti) then return false end
	return (ctx.anti.perto(plr, b.tapete.Position, max or L.DISTANCIA_COMPRA))
end

-- ---------------------------------------------------------------- buffs

--- O bônus (Config.BOOSTS) ou lanche (Config.LANCHES.LISTA) `id` está ativo para plr agora?
function Barracas.ativo(plr, id: string, agora: number?): boolean
	local d = ctx and ctx.dados.get(plr)
	if not d then return false end
	if Config.BOOSTS[id] then
		if id == "ima" and ctx.robux and ctx.robux.temPasse and ctx.robux.temPasse(plr, "ima_eterno") then return true end
		return (d.boostsAte[id] or 0) > Barracas.relogio()
	end
	local l = lanche[plr]
	return l ~= nil and l.id == id and l.ate > (agora or ctx.agora())
end

local function lancheDef(plr, agora)
	local l = lanche[plr]
	if l and l.ate > (agora or ctx.agora()) then return Config.LANCHES.LISTA[l.id], l end
	return nil
end

--- Bônus de velocidade somado (fração; o teto +45% é de Economia.velocidade).
function Barracas.bonusVelocidade(plr, agora: number?): number
	local b = 0
	if Barracas.ativo(plr, "velocidade", agora) then b = b + Config.BOOSTS.velocidade.mult end
	local ld = lancheDef(plr, agora)
	if ld and ld.velocidade then b = b + ld.velocidade end
	return b
end
function Barracas.bonusPulo(plr, agora: number?): number
	local ld = lancheDef(plr, agora)
	return ld and ld.pulo or 0
end
--- Fator do ciclo do medidor (cachorro-quente: 25% mais lento = ciclo × 1,25).
function Barracas.multMedidor(plr, agora: number?): number
	local ld = lancheDef(plr, agora)
	return 1 + (ld and ld.medidorLento or 0)
end
--- Pontos de p a mais na janela perfeita (cachorro-quente: p ≥ 94 − 10... usar PERFEITA_P − isto).
function Barracas.janelaPerfeita(plr, agora: number?): number
	local ld = lancheDef(plr, agora)
	return ld and ld.janelaPerfeita or 0
end
--- Fator do tempo de atordoamento (sorvete: × 0,6).
function Barracas.multAtordoamento(plr, agora: number?): number
	local ld = lancheDef(plr, agora)
	return 1 + (ld and ld.atordoamento or 0)
end
--- Multiplicador de renda do bônus "Renda ×2".
function Barracas.multRenda(plr): number
	return Barracas.ativo(plr, "renda2x") and Config.BOOSTS.renda2x.mult or 1
end

-- ---------------------------------------------------------------- coleção

--- Raridades completas (insignias) do save.
local function nCompletas(d)
	local n = 0
	for _ in pairs(d.insignias or {}) do n = n + 1 end
	return n
end

--- Bônus permanente de renda da coleção (fração: 0,05 por raridade completa, teto Config.COLECAO.TETO).
function Barracas.bonusColecao(plr): number
	local d = ctx and ctx.dados.get(plr)
	return d and Economia.bonusColecao(nCompletas(d)) or 0
end

--- Põe o modelo no álbum. Devolve novo: boolean, raridadeCompleta: number?
function Barracas.colecionar(plr, carroId: string)
	local d = ctx.dados.get(plr)
	local def = CarCatalog.porId[carroId]
	if not d or not def or d.colecao[carroId] then return false, nil end
	d.colecao[carroId] = true
	local r, completa = def.raridade, nil
	if not d.insignias[r] then
		local todos = true
		for _, c in ipairs(CarCatalog.daRaridade[r]) do
			if not d.colecao[c.id] then todos = false break end
		end
		if todos then
			d.insignias[r] = true
			completa = r
			if ctx.progresso then ctx.progresso.insignia(plr, "colecao_" .. Config.RARIDADES[r].id) end
		end
	end
	if ctx.progresso then ctx.progresso.xp(plr, Config.COLECAO.XP_PRIMEIRO_MODELO) end
	ctx.enviar(plr, "ColecaoNova", { carroId = carroId, raridadeCompleta = completa, bonus = Barracas.bonusColecao(plr) })
	ctx.sujo(plr)
	return true, completa
end

--- Álbum: { modelos = {[carroId]=true}, completas = {[r]=true}, bonus } (formato do remoto Colecao).
function Barracas.colecao(plr)
	local d = ctx.dados.get(plr)
	if not d then return nil end
	return { modelos = table.clone(d.colecao), completas = table.clone(d.insignias), bonus = Barracas.bonusColecao(plr) }
end

-- ---------------------------------------------------------------- estado para o cliente

function Barracas.estado(plr)
	local d = ctx.dados.get(plr)
	if not d then return nil end
	local agora, relogio = ctx.agora(), Barracas.relogio()
	local R = ctx.renda and ctx.renda.porSeg(plr) or 0
	local boosts, precos = {}, {}
	for id in pairs(Config.BOOSTS) do
		local ate = d.boostsAte[id] or 0
		boosts[id] = ate > relogio and (agora + ate - relogio) or 0
		if id == "ima" and ctx.robux and ctx.robux.temPasse and ctx.robux.temPasse(plr, "ima_eterno") then boosts[id] = -1 end
		precos[id] = Economia.precoBoost(id, R)
	end
	local _, l = lancheDef(plr, agora)
	local passes = {}
	for _, it in ipairs(Config.LOJA_ROBUX) do
		if it.tipo == "passe" and ctx.robux and ctx.robux.temPasse and ctx.robux.temPasse(plr, it.chave) then passes[it.chave] = true end
	end
	return {
		rastros = table.clone(d.rastros), rastroAtivo = d.rastroAtivo, pinturas = table.clone(d.pinturas), boosts = boosts,
		lanche = l and l.id or "", lancheAte = l and l.ate or 0, precos = precos, passes = passes, renda = R,
		colecao = Barracas.colecao(plr),
	}
end

local function avisarEstado(plr) ctx.enviar(plr, "Loja", Barracas.estado(plr)) end

-- ---------------------------------------------------------------- abrir

--- Abre a barraca id para plr (tapete ou prompt). Exige estar perto. Devolve true se abriu.
function Barracas.abrir(plr, id: string): boolean
	local b = Barracas.tapetes()[id]
	if not b or not ctx.dados.get(plr) or not Barracas.perto(plr, id) then return false end
	sobre[plr] = id
	ctx.enviar(plr, "BarracaAbrir", { id = id, pos = b.tapete.Position, loja = Barracas.estado(plr) })
	return true
end

--- Pisou no tapete: abre só na entrada (ficar em cima não reabre depois do X).
function Barracas.tocou(plr, id: string): boolean
	if sobre[plr] == id then return false end
	return Barracas.abrir(plr, id)
end

local function jogadorDe(hit)
	local ch = hit and hit.Parent
	return ch and Players:GetPlayerFromCharacter(ch)
end

--- Liga Touched e o ProximityPrompt de cada barraca do mapa (idempotente; o decor do mapa chega depois do iniciar).
function Barracas.ligarMapa(): number
	local n = 0
	for id, b in pairs(Barracas.tapetes()) do
		if b.tapete and not ligadas[b.tapete] then
			ligadas[b.tapete] = true
			n = n + 1
			b.tapete.Touched:Connect(function(hit)
				local plr = jogadorDe(hit)
				if plr then Barracas.tocou(plr, id) end
			end)
			local alvo = (b.model and b.model:FindFirstChild("Balcao")) or b.tapete
			local p = Instance.new("ProximityPrompt")
			p.Name = "AbrirBarraca"
			p.ActionText = Textos.f("lj_abrir")
			p.ObjectText = Textos.f("lj_nome_" .. id)
			p.HoldDuration = 0
			p.MaxActivationDistance = L.PROMPT_DISTANCIA
			p.RequiresLineOfSight = false
			p.Parent = alvo
			p.Triggered:Connect(function(plr) Barracas.abrir(plr, id) end)
		end
	end
	return n
end

-- ---------------------------------------------------------------- compras

--- Vende um carro: uid da base ou "carregado" (o carro nas costas). Preço = Economia.venda. -> ok, motivo|valor
function Barracas.vender(plr, uid: string)
	local d = ctx.dados.get(plr)
	if not d or type(uid) ~= "string" then return false, "invalido" end
	if not Barracas.perto(plr, "vender") then return false, "longe_barraca" end
	local def
	if uid == "carregado" then
		local c = ctx.carregar and ctx.carregar.carregando(plr)
		def = c and CarCatalog.porId[c.carroId]
		if not def then return false, "nada_carregado" end
		-- quem solta o carro das costas é o Carregar (dono desse estado)
		if ctx.carregar.vender then
			if ctx.carregar.vender(plr) == false then return false, "invalido" end
		else
			ctx.carregar.devolver(plr, "vendido")
		end
	else
		local c = d.carros[uid]
		if not c then return false, "nao_e_seu" end
		local reg = ctx.garagens and ctx.garagens.carro(uid)
		if reg and reg.model:GetAttribute("SendoRoubado") then return false, "carro_ocupado" end
		def = CarCatalog.porId[c.id]
		if not def or not ctx.dados.tirarCarro(plr, uid) then return false, "invalido" end
		if ctx.garagens then ctx.garagens.removerModelo(uid) end
	end
	local valor = Economia.venda(def)
	ctx.dados.addDinheiro(plr, valor)
	d.stats.vendas = (d.stats.vendas or 0) + 1
	return true, valor
end

local function comprarRastro(plr, d, id)
	if id == "nenhum" then
		d.rastroAtivo = ""
		return true, 0
	end
	local x = achar(B.RASTROS, id)
	if not x then return false, "invalido" end
	if d.rastros[id] then
		d.rastroAtivo = id
		return true, 0
	end
	if not ctx.dados.gastar(plr, x.custo) then return false, "sem_dinheiro" end
	d.rastros[id] = true
	d.rastroAtivo = id
	return true, x.custo
end

local function comprarBoost(plr, d, id)
	local b = Config.BOOSTS[id]
	if not b then return false, "invalido" end
	if id == "ima" and ctx.robux and ctx.robux.temPasse and ctx.robux.temPasse(plr, "ima_eterno") then return false, "maximo" end
	local agora = Barracas.relogio()
	local resta = math.max(0, (d.boostsAte[id] or 0) - agora)
	if resta + b.duracao > L.BOOST_ACUMULO_MAX * b.duracao then return false, "maximo" end
	local preco = Economia.precoBoost(id, ctx.renda and ctx.renda.porSeg(plr) or 0)
	if not ctx.dados.gastar(plr, preco) then return false, "sem_dinheiro" end
	d.boostsAte[id] = agora + resta + b.duracao
	return true, preco
end

local function comprarLanche(plr, _d, id)
	local x = Config.LANCHES.LISTA[id]
	if not x then return false, "invalido" end
	if not ctx.dados.gastar(plr, x.custo) then return false, "sem_dinheiro" end
	lanche[plr] = { id = id, ate = ctx.agora() + Config.LANCHES.DURACAO } -- substitui o atual
	return true, x.custo
end

local function comprarPintura(plr, d, item, extra)
	if item == "decoracao" or item == "iluminacao" then -- decoração da base: o Upgrades continua dono
		if not ctx.upgrades or type(extra) ~= "string" then return false, "invalido" end
		return ctx.upgrades.comprar(plr, item, extra)
	end
	local x = achar(B.PINTURAS, item)
	if not x or not table.find(B.PINTURA_ALVOS, extra) then return false, "invalido" end
	if d.pinturas[extra] == item then return false, "maximo" end
	if not ctx.dados.gastar(plr, x.custo) then return false, "sem_dinheiro" end
	d.pinturas[extra] = item
	if aplicado[plr] then aplicado[plr].tPint = 0 end
	return true, x.custo
end

--- Barraca Robux: devolve o id para o cliente abrir o prompt do Roblox. id 0 = ainda não existe ("em_breve").
function Barracas.robux(_plr, chave: string)
	local it = achar(Config.LOJA_ROBUX, chave)
	if not it then return false, "invalido" end
	local id = ((it.tipo == "passe" and Ids.passes or Ids.produtos) or {})[chave] or 0
	if type(id) ~= "number" or id <= 0 then return false, "em_breve" end
	return true, { tipo = it.tipo, id = id }
end

--- Remoto Barraca(barracaId, itemId, extra?). -> ok, motivo|valor. Toda compra exige estar perto da barraca.
function Barracas.comprar(plr, barracaId: string, itemId: string, extra: string?)
	local d = ctx.dados.get(plr)
	if not d or type(barracaId) ~= "string" or type(itemId) ~= "string" then return false, "invalido" end
	if not table.find(B.LISTA, barracaId) then return false, "invalido" end
	if barracaId == "robux" then return Barracas.robux(plr, itemId) end
	if barracaId == "fusao" then return false, "invalido" end -- usa o remoto Fusao
	if not Barracas.perto(plr, barracaId) then return false, "longe_barraca" end
	local ok, v
	if barracaId == "vender" then ok, v = Barracas.vender(plr, itemId)
	elseif barracaId == "rastros" then ok, v = comprarRastro(plr, d, itemId)
	elseif barracaId == "bonus" then ok, v = comprarBoost(plr, d, itemId)
	elseif barracaId == "lanches" then ok, v = comprarLanche(plr, d, itemId)
	elseif barracaId == "pinturas" then ok, v = comprarPintura(plr, d, itemId, extra)
	else return false, "invalido" end
	if ok then
		ctx.sujo(plr)
		Barracas.aplicar(plr, ctx.agora())
		avisarEstado(plr)
	end
	return ok, v
end

-- ---------------------------------------------------------------- efeitos no mundo

local function pintarBase(plr, d)
	local h = ctx.garagens and ctx.garagens.de(plr)
	if not h then return end
	local cerca = d.pinturas.cerca and achar(B.PINTURAS, d.pinturas.cerca)
	if cerca and h.cerca then
		for _, p in ipairs(h.cerca:GetChildren()) do
			if p:IsA("BasePart") and (p.Name == "Travessa" or p.Name == "Poste") then p.Color = cerca.cor end
		end
	end
	local vagas = d.pinturas.vagas and achar(B.PINTURAS, d.pinturas.vagas)
	if vagas and h.vagas then
		for _, v in pairs(h.vagas) do
			if v.part and v.part:GetAttribute("Aberta") then v.part.Color = vagas.cor end
		end
	end
end

local function rastro(plr, id: string)
	local ch = plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local velho = hrp:FindFirstChild("RastroLoja")
	local cores = L.RASTRO_CORES[id]
	if not cores then
		if velho then velho:Destroy() end
		return
	end
	if velho and velho:GetAttribute("Rastro") == id then return end
	if velho then velho:Destroy() end
	local function anexo(nome, y)
		local a = hrp:FindFirstChild(nome) or Instance.new("Attachment")
		a.Name = nome
		a.Position = Vector3.new(0, y, 0)
		a.Parent = hrp
		return a
	end
	local tr = Instance.new("Trail")
	tr.Name = "RastroLoja"
	tr.Attachment0 = anexo("RastroA", L.RASTRO.ALTURA)
	tr.Attachment1 = anexo("RastroB", -L.RASTRO.ALTURA)
	tr.Color = ColorSequence.new(cores[1], cores[2])
	tr.Lifetime = L.RASTRO.VIDA
	tr.LightEmission = 0.6
	tr.WidthScale = NumberSequence.new(L.RASTRO.LARGURA, 0)
	tr.Transparency = NumberSequence.new(0.1, 1)
	tr:SetAttribute("Rastro", id)
	tr.Parent = hrp
end

--- Atributos do jogador, velocidade/pulo (fora do carregar/atordoado), rastro e pintura. Chamado no passo e na compra.
function Barracas.aplicar(plr, agora: number)
	local d = ctx.dados.get(plr)
	if not d then return end
	local a = aplicado[plr] or { tPint = 0 }
	aplicado[plr] = a
	local bv, bp = Barracas.bonusVelocidade(plr, agora), Barracas.bonusPulo(plr, agora)
	local _, l = lancheDef(plr, agora)
	plr:SetAttribute("BonusVelocidade", bv)
	plr:SetAttribute("BonusPulo", bp)
	plr:SetAttribute("MedidorLento", Barracas.multMedidor(plr, agora) - 1)
	plr:SetAttribute("JanelaPerfeita", Barracas.janelaPerfeita(plr, agora))
	plr:SetAttribute("Atordoamento", Barracas.multAtordoamento(plr, agora))
	plr:SetAttribute("Lanche", l and l.id or "")
	plr:SetAttribute("LancheAte", l and l.ate or 0)
	plr:SetAttribute("Rastro", d.rastroAtivo or "")
	plr:SetAttribute("ImaAte", Barracas.ativo(plr, "ima", agora) and agora + math.max(0, (d.boostsAte.ima or 0) - Barracas.relogio()) or 0)
	if ctx.robux and ctx.robux.temPasse then plr:SetAttribute("ChaveOuro", ctx.robux.temPasse(plr, "chave_de_ouro") or nil) end
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if L.APLICAR_VELOCIDADE and hum then
		local carregando = plr:GetAttribute("Carregando")
		local livre = (carregando == nil or carregando == "") and (plr:GetAttribute("AtordoadoAte") or 0) <= agora
			and plr:GetAttribute("Voando") ~= true -- v3: VooChave trava o WalkSpeed durante o voo
		if livre then
			local ws = Economia.velocidade(Config.CARREGAR.VELOCIDADE_NORMAL, bv)
			if a.ws ~= ws or hum.WalkSpeed ~= ws then hum.WalkSpeed = ws a.ws = ws end
		end
		if a.pulo ~= bp then
			hum.JumpHeight = L.PULO_ALTURA * (1 + bp)
			hum.JumpPower = L.PULO_POTENCIA * math.sqrt(1 + bp)
			a.pulo = bp
		end
	end
	rastro(plr, d.rastroAtivo or "")
	if next(d.pinturas) ~= nil and agora >= a.tPint then
		a.tPint = agora + L.PINTURA_REAPLICA
		pintarBase(plr, d)
	end
end

--- Passo (Heartbeat, ~4 Hz): liga o mapa, tapetes por distância, coleção automática, lanche que venceu, ímã, efeitos.
function Barracas.passo(agora: number)
	if not ctx or agora < proxPasso then return end
	proxPasso = agora + L.PASSO
	Barracas.ligarMapa()
	local tapetes = Barracas.tapetes()
	for _, plr in ipairs(Players:GetPlayers()) do
		local d = ctx.dados.get(plr)
		if d then
			if not aplicado[plr] and ctx.robux and ctx.robux.conferirPasses then ctx.rodar(ctx.robux.conferirPasses, plr) end
			local pos = ctx.anti and ctx.anti.posicao(plr)
			if pos then
				local s = sobre[plr] and tapetes[sobre[plr]]
				if sobre[plr] and (not s or horizontal(pos, s.tapete.Position) > L.RAIO_SAIR) then sobre[plr] = nil end
				if not sobre[plr] then
					for id, b in pairs(tapetes) do
						local tp = b.tapete.Position
						if horizontal(pos, tp) <= L.RAIO_TAPETE and math.abs(pos.Y - tp.Y) < 8 then Barracas.abrir(plr, id) break end
					end
				end
			end
			for _, c in pairs(d.carros) do
				if not d.colecao[c.id] then Barracas.colecionar(plr, c.id) end
			end
			if lanche[plr] and lanche[plr].ate <= agora then
				lanche[plr] = nil
				avisarEstado(plr)
			end
			if ctx.renda and Barracas.ativo(plr, "ima", agora) and agora >= (proxIma[plr] or 0) then
				proxIma[plr] = agora + L.IMA_INTERVALO
				if ctx.renda.cofre(plr) >= 1 then ctx.renda.coletar(plr) end
			end
			Barracas.aplicar(plr, agora)
		end
	end
end

--- O jogador saiu: limpa o estado dele (o save guarda rastros, pinturas e boostsAte).
function Barracas.sair(plr)
	sobre[plr], lanche[plr], aplicado[plr], proxIma[plr] = nil, nil, nil, nil
end

--- Handlers dos remotos (o Boot do G2 pode ligá-los na tabela F; iniciar já liga direto na pasta).
Barracas.REMOTOS = {
	Barraca = function(plr, a, b, c) return Barracas.comprar(plr, a, b, c) end,
	Colecao = function(plr)
		local e = Barracas.colecao(plr)
		if not e then return false, "invalido" end
		return true, e
	end,
}

--- Guarda o ctx, publica ctx.buffs e liga os remotos Barraca/Colecao (por AntiAbuso), o Heartbeat e a saída.
function Barracas.iniciar(c)
	ctx = c
	c.buffs = Barracas
	proxPasso = 0
	local pasta = c.remotos
	if pasta and c.anti then
		for nome, fn in pairs(Barracas.REMOTOS) do
			local r = pasta:FindFirstChild(nome)
			if c.ligarRemoto then c.ligarRemoto(nome, fn) -- Boot (G5): o Diagnostico vê o handler real
			elseif r then r.OnServerInvoke = c.anti.envolverFuncao(nome, fn) end
		end
	end
	game:GetService("RunService").Heartbeat:Connect(function()
		local ok, err = pcall(Barracas.passo, ctx.agora())
		if not ok then warn("[Barracas] passo: " .. tostring(err)) end
	end)
	Players.PlayerRemoving:Connect(Barracas.sair)
end

return Barracas

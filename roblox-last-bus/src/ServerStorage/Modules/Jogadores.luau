-- Jogadores: cada pessoa na viagem (Story: LASTBUS-PARTIDA): sobrevivência, mãos e mochila, embarque, assentos, cair, levantar,
-- carregar amigo, ser levado pelo vento e voltar num ponto de resgate. O cliente recebe tudo por atributos do Player:
-- Vida Fome Sede Energia Sangra | Prof | Mao Moch | ABordo BP(x, giro, z) Assento | Caido Resgate Perdido | Levando LevadoPor | Fazendo
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Relogio = require(script.Parent.Relogio)
local Dados = require(Shared.OnibusDados)
local Itens = require(Shared.ItensDados)
local Profissoes = require(Shared.Profissoes)
local Regra = require(Shared.SobrevivenciaRegra)
local Kit = require(script.Parent.Kit)
local Onibus = require(script.Parent.Onibus)
local Interacoes = require(script.Parent.Interacoes)
local V, A = Config.VIDA, Config.ANDAR
local J = {}

J.lista = {} -- [Player] = estado
J.evento = nil -- function(plr ou nil, tabela)
J.soltarItem = nil -- function(item, posição) (Lugares)
J.reservado = nil -- function(assento) -> tem sobrevivente nele? (Sobreviventes)
J.aoCair, J.aoLevar, J.aoEmbarcar, J.aoLevantar = nil, nil, nil, nil
J.solo = false

local function arred(v) return math.floor(v + 0.5) end

function J.novo(plr)
	local j = { plr = plr, e = Regra.novo(V), prof = nil, mao = nil, mochila = {}, bp = nil, assento = nil, stats = {}, visto = {}, segundoFolego = true }
	J.lista[plr] = j
	J.zera(j)
	return j
end

--- Limpa tudo da viagem (a profissão escolhida fica).
function J.zera(j)
	j.e = Regra.novo(V)
	j.mao, j.mochila, j.bp, j.assento = nil, {}, nil, nil
	j.caido, j.resgate, j.perdido, j.levando, j.levadoPor, j.segundoFolego, j.correndo = false, false, false, nil, nil, true, false
	j.stats = { andou = 0, itens = 0, litros = 0, consertos = 0, curas = 0, pratos = 0, buzinas = 0, batidas = 0, pesados = 0, resgates = 0, resgatado = 0, dirigiu = 0, ultimo = 0, frases = 0, tarefas = 0 }
	J.publica(j) -- `visto` fica: é ele que sabe o que ainda está publicado e precisa sair (já deixou a câmera presa no ônibus antigo)
end

function J.sai(plr)
	local j = J.lista[plr]
	if not j then return end
	J.larga(j)
	for _, k in ipairs(j.mochila) do
		if J.soltarItem and j.pos then J.soltarItem(k, j.pos) end
	end
	if j.levando then J.poeNoChao(j) end
	if j.levadoPor then J.poeNoChao(j.levadoPor) end
	if Onibus.motorista == plr then Onibus.setMotorista(nil) end
	J.lista[plr] = nil
end

local function att(j, nome, v)
	if j.visto[nome] ~= v then
		j.visto[nome] = v
		j.plr:SetAttribute(nome, v)
	end
end
J.att = att

function J.publica(j)
	local e = j.e
	att(j, "Vida", arred(e.vida))
	att(j, "Fome", arred(e.fome))
	att(j, "Sede", arred(e.sede))
	att(j, "Energia", arred(e.energia))
	att(j, "Sangra", e.sangra)
	att(j, "Prof", j.prof)
	att(j, "Mao", j.mao)
	att(j, "Moch", table.concat(j.mochila, ","))
	att(j, "Vagas", J.vagas(j))
	att(j, "ABordo", j.bp ~= nil)
	if not j.bp then att(j, "BP", nil) end
	att(j, "Assento", j.assento)
	att(j, "Caido", j.caido)
	att(j, "Resgate", j.resgate)
	att(j, "Perdido", j.perdido)
	att(j, "Levando", j.levando and j.levando.plr.UserId or nil)
	att(j, "LevadoPor", j.levadoPor and j.levadoPor.plr.UserId or nil)
	att(j, "Corre", j.correndo)
end

function J.vagas(j) return j.prof == "explorador" and Config.MOCHILA_EXPLORADOR or Config.MOCHILA end
function J.de(plr) return J.lista[plr] end
function J.porId(uid)
	for plr, j in pairs(J.lista) do if plr.UserId == uid then return j end end
	return nil
end
function J.todos()
	local r = {}
	for _, j in pairs(J.lista) do table.insert(r, j) end
	table.sort(r, function(a, b) return a.plr.UserId < b.plr.UserId end)
	return r
end
function J.quantos()
	local n = 0
	for _ in pairs(J.lista) do n = n + 1 end
	return n
end
function J.marca(j, campo, q) j.stats[campo] = (j.stats[campo] or 0) + (q or 1) end

-- corpo ----------------------------------------------------------------------------------------------------------------
local function corpo(j)
	local ch = j.plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if ch and hum and hrp then return ch, hum, hrp end
	return nil
end
J.corpo = corpo

--- Posição no mundo (de verdade também para quem anda dentro do ônibus).
function J.posicao(plr)
	local j = J.lista[plr]
	if not j then return nil end
	if j.bp then return Onibus.paraMundo(j.bp.x, Dados.altura(j.bp.x, j.bp.z) + 3, j.bp.z) end
	local _, _, hrp = corpo(j)
	return hrp and hrp.Position or nil
end

--- Pode usar as mãos agora?
function J.livre(j) return not (j.caido or j.perdido or j.levadoPor) end

local function altura(hum, hrp) return hum.HipHeight + hrp.Size.Y / 2 end

local function pesoZero(ch, sim)
	for _, p in ipairs(ch:GetDescendants()) do
		if p:IsA("BasePart") then p.Massless = sim end
	end
end

local function semMaquina(hum, sim)
	pcall(function() hum.EvaluateStateMachine = not sim end)
	hum.AutoRotate = not sim
end

local function juntaDoBus(j) return j.junta end

--- Prende o corpo na carroceria no ponto local (x, z) olhando para `giro` (rad).
local function prende(j, x, z, giro)
	local ch, hum, hrp = corpo(j)
	if not ch then return false end
	if j.junta then j.junta:Destroy() end
	hrp.Anchored = false
	semMaquina(hum, true)
	pesoZero(ch, true)
	local y = Dados.altura(x, z) + altura(hum, hrp) - Dados.CENTRO_Y
	local base = Onibus.modelo.Carroceria
	hrp.CFrame = base.CFrame * CFrame.new(x, y, z) * CFrame.Angles(0, giro, 0)
	local m = Instance.new("Motor6D")
	m.Name = "JuntaPassageiro"
	m.Part0, m.Part1 = base, hrp
	m.C0 = CFrame.new(x, y, z) * CFrame.Angles(0, giro, 0)
	m:SetAttribute("Dono", j.plr.UserId)
	m.Parent = Onibus.modelo.Passageiros
	j.junta = m
	return true
end

local function despe(j)
	if j.junta then
		j.junta:Destroy()
		j.junta = nil
	end
	local ch, hum = corpo(j)
	if ch then
		pesoZero(ch, false)
		semMaquina(hum, false)
	end
end

local function passo(j, x, z, giro)
	j.bp = { x = x, z = z, giro = giro }
	att(j, "BP", Vector3.new(arred(x * 100) / 100, arred(giro * 100) / 100, arred(z * 100) / 100))
end

-- embarque -------------------------------------------------------------------------------------------------------------
--- Entra pela porta (ou direto num ponto, quando `onde` é dado: { x, z }).
function J.embarca(j, porta, onde)
	if j.bp or j.levadoPor then return false end
	local ch = corpo(j)
	if not ch then return false end
	local x, z, giro = Dados.PORTA_X_DENTRO, 0, math.pi / 2
	if onde then x, z, giro = onde[1], onde[2], onde[3] or 0 else
		local p = Dados.PORTAS[porta]
		local l = Onibus.paraLocal(J.posicao(j.plr))
		z = math.max(p.z0 + 1.1, math.min(p.z1 - 1.1, l.Z))
	end
	if not Dados.dentro(x, z) then x, z = Dados.maisPerto(x, z) end
	if not prende(j, x, z, giro) then return false end
	passo(j, x, z, giro)
	local eraResgate = j.resgate
	j.resgate, j.correndo = false, false
	if j.levando then -- o amigo carregado vai para a maca
		local amigo = j.levando
		J.poeNoChao(j)
		J.embarca(amigo, nil, { 2.4, 10.6, 0 })
	end
	J.velocidade(j)
	J.publica(j)
	if J.aoEmbarcar then J.aoEmbarcar(j, eraResgate) end
	return true
end

--- Sai pela porta onde está (ou pela da frente/qualquer aberta quando `forca`).
function J.desce(j, forca)
	if not j.bp then return false end
	local porta = Dados.portaEm(j.bp.z, 0.6)
	if not forca then
		if not porta or j.bp.x < 3 or not Onibus.portaAberta(porta) then return false end
		if math.abs(Onibus.velocidade()) > Config.ONIBUS.EMBARQUE_VMAX then return false, "ESPERE O ÔNIBUS PARAR" end
	end
	local p = Dados.PORTAS[porta or "T"]
	local z = porta and j.bp.z or (p.z0 + p.z1) / 2
	J.levantaDoBanco(j)
	despe(j)
	j.bp = nil
	att(j, "BP", nil)
	local _, hum, hrp = corpo(j)
	if hrp then
		local lugar = Onibus.cf() * CFrame.new(Dados.PORTA_X_FORA, altura(hum, hrp) + 0.3, z) * CFrame.Angles(0, -math.pi / 2, 0)
		hrp.CFrame = lugar
		hrp.AssemblyLinearVelocity = Vector3.new()
	end
	J.velocidade(j)
	J.publica(j)
	return true
end

function J.ocupado(nome)
	for _, j in pairs(J.lista) do
		if j.assento == nome then return j end
	end
	return nil
end

--- Dá para sentar ali? Nem jogador nem sobrevivente no banco.
function J.vago(nome) return J.ocupado(nome) == nil and not (J.reservado and J.reservado(nome)) end

function J.senta(j, nome)
	local a = Dados.ASSENTOS[nome]
	if not a or not j.bp or j.caido or not J.vago(nome) then return false end
	if nome == "Motorista" and j.mao then return false, "SOLTE O QUE ESTÁ NAS MÃOS" end
	J.levantaDoBanco(j)
	j.assento = nome
	passo(j, a[1], a[3], math.rad(a[4]))
	if nome == "Motorista" then Onibus.setMotorista(j.plr, j.prof == "motorista") end
	J.publica(j)
	return true
end

function J.levantaDoBanco(j)
	local nome = j.assento
	if not nome then return false end
	j.assento = nil
	if nome == "Motorista" and Onibus.motorista == j.plr then Onibus.setMotorista(nil) end
	if j.bp then
		local x, z = Dados.maisPerto(j.bp.x, j.bp.z)
		passo(j, x, z, j.bp.giro)
	end
	J.publica(j)
	return true
end

--- O cliente de quem está dentro diz onde está. Confere o chão livre e a velocidade.
local PASSO_V, PASSO_MAX = 24, 26 -- studs por segundo que se pode andar dentro e o máximo acumulado depois de uma falha de rede
function J.passoDentro(j, x, z, giro, agora)
	if not j.bp or j.assento or not J.livre(j) then return end
	if type(x) ~= "number" or type(z) ~= "number" or type(giro) ~= "number" or x ~= x or z ~= z or not (math.abs(giro) < 1e4) then return end
	-- fôlego: enche com o tempo e cada passo gasta o que andou (uma rajada de passos no mesmo instante não soma distância)
	j.folga = math.min(PASSO_MAX, (j.folga or PASSO_MAX) + PASSO_V * math.min(1, agora - (j.ultimoPasso or 0)))
	j.ultimoPasso = agora
	local d = math.sqrt((x - j.bp.x) ^ 2 + (z - j.bp.z) ^ 2)
	if d > j.folga + 0.5 or not Dados.dentro(x, z) then return end
	j.folga = math.max(0, j.folga - d)
	passo(j, x, z, giro % (2 * math.pi))
end

-- mãos e mochila -------------------------------------------------------------------------------------------------------
local function maoVisual(j)
	if j.modeloMao then
		j.modeloMao:Destroy()
		j.modeloMao = nil
	end
	local ch, _, hrp = corpo(j)
	if not (j.mao and ch) then return end
	local m = Kit.molde(Itens.ITENS[j.mao].peca)
	if not m then return end
	m = m:Clone()
	m.Name = "NaMao"
	local cf = hrp.CFrame * CFrame.new(0, j.mao == "pneu" and -1.6 or -1.0, -1.75) * CFrame.Angles(0, math.pi / 2, 0)
	m:PivotTo(cf)
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("MeshPart") then
			d.Anchored, d.CanCollide, d.Massless = false, false, true
			local w = Instance.new("Weld")
			w.Part0, w.Part1 = hrp, d
			w.C0 = hrp.CFrame:ToObjectSpace(d.CFrame)
			w.Parent = d
		elseif d:IsA("BasePart") then
			d:Destroy()
		end
	end
	m.Parent = ch
	j.modeloMao = m
end

--- Entrega um item (mãos ou mochila). -> true, ou false + motivo
function J.da(j, item)
	local it = Itens.ITENS[item]
	if not it then return false end
	if it.maos then
		if j.mao then return false, "MÃOS OCUPADAS" end
		if j.levando then return false, "VOCÊ ESTÁ CARREGANDO UM AMIGO" end
		if j.assento == "Motorista" then return false, "SOLTE O VOLANTE PRIMEIRO" end
		j.mao = item
		J.marca(j, "pesados")
		maoVisual(j)
	else
		if #j.mochila >= J.vagas(j) then return false, "MOCHILA CHEIA" end
		table.insert(j.mochila, item)
	end
	J.velocidade(j)
	J.publica(j)
	return true
end

function J.tem(j, item)
	if j.mao == item then return true end
	for i, k in ipairs(j.mochila) do
		if k == item then return true, i end
	end
	return false
end

function J.gasta(j, item)
	if j.mao == item then
		j.mao = nil
		maoVisual(j)
		J.velocidade(j)
		J.publica(j)
		return true
	end
	local tem, i = J.tem(j, item)
	if not tem then return false end
	table.remove(j.mochila, i)
	J.publica(j)
	return true
end

--- Item na mochila de alguém ou no estoque do ônibus (quem está a bordo alcança os dois). Gasta de verdade.
function J.gastaOuEstoque(j, item)
	if J.gasta(j, item) then return true end
	if j.bp or J.pertoDoOnibus(j, 12) then return Onibus.retira(item) end
	return false
end
function J.temOuEstoque(j, item) return J.tem(j, item) or ((j.bp ~= nil or J.pertoDoOnibus(j, 12)) and Onibus.tem(item)) end

--- Larga o que está nas mãos (ou `item` da mochila): a pé cai no chão, a bordo vai para o estoque ou o bagageiro.
function J.larga(j, item)
	if item == nil then item = j.mao end
	if type(item) ~= "string" or not J.tem(j, item) then return false end
	local pos = J.posicao(j.plr) or j.pos
	if j.bp then
		if not Onibus.guarda(item) then return false, "BAGAGEIRO CHEIO" end
	elseif pos and J.soltarItem then
		J.soltarItem(item, pos)
	end
	return J.gasta(j, item)
end

--- Passa o que está nas mãos (ou o item da mochila) para outra pessoa.
function J.passa(de, para, item)
	if de == para or not (J.livre(de) and J.livre(para)) then return false end
	local a, b = J.posicao(de.plr), J.posicao(para.plr)
	if not a or not b or (a - b).Magnitude > Config.ALCANCE + Config.FOLGA then return false, "LONGE DEMAIS" end
	item = item or de.mao
	if not item or not J.tem(de, item) then return false end
	local it = Itens.ITENS[item]
	if it.maos then
		if para.mao or para.levando or para.assento == "Motorista" then return false, "ELE ESTÁ COM AS MÃOS OCUPADAS" end
	elseif #para.mochila >= J.vagas(para) then
		return false, "A MOCHILA DELE ESTÁ CHEIA"
	end
	J.gasta(de, item)
	J.da(para, item)
	return true
end

--- Usa um item da mochila em si (ou em `alvo`).
function J.usa(j, item, alvo)
	alvo = alvo or j
	local it = Itens.ITENS[item]
	if not it or not J.livre(j) or not J.tem(j, item) then return false end
	if not (it.vida or it.fome or it.sede or it.energia) then return false end
	local fator = 1
	if it.vida and j.prof == "medico" then fator = 2 elseif it.fome and not it.vida and j.prof == "cozinheiro" then fator = 1.6 end
	if not Regra.usa(alvo.e, it, fator) then return false, "NÃO PRECISA AGORA" end
	J.gasta(j, item)
	if it.vida and alvo ~= j then J.marca(j, "curas") end
	J.publica(alvo)
	return true
end

-- andar ----------------------------------------------------------------------------------------------------------------
function J.velocidade(j)
	local _, hum = corpo(j)
	if not hum then return end
	local w = Regra.velocidade(j.e, { caido = j.caido or j.bp ~= nil, amigo = j.levando ~= nil, carga = j.mao ~= nil, correndo = j.correndo, explorador = j.prof == "explorador" }, A, V)
	if hum.WalkSpeed ~= w then hum.WalkSpeed = w end
	local pulo = (j.caido or j.levando or j.mao == "pneu") and 0 or 7.2
	if hum.JumpHeight ~= pulo then hum.JumpHeight = pulo end
end
function J.corre(j, sim)
	sim = sim and j.e.energia > 6 and J.livre(j) and not j.bp and not j.levando or false
	if j.correndo ~= sim then
		j.correndo = sim
		J.velocidade(j)
		J.publica(j)
	end
end

function J.pertoDoOnibus(j, d)
	local p = J.posicao(j.plr)
	if not p or not Onibus.modelo then return false end
	local l = Onibus.paraLocal(p)
	return Dados.distanciaCasco(l.X, l.Z) <= (d or 10)
end

-- cair, levantar, carregar ---------------------------------------------------------------------------------------------
function J.machuca(j, q, sangra)
	if q <= 0 or j.caido or j.perdido or j.imune and Relogio.agora() < j.imune then return end
	j.e.vida = math.max(0, j.e.vida - q)
	if sangra then j.e.sangra = true end
	if j.e.vida <= 0 then J.cai(j) else J.publica(j) end
end

function J.cai(j)
	if j.caido or j.perdido then return end
	j.caido, j.caidoEm, j.correndo = true, Relogio.agora(), false
	j.e.vida = 0
	if j.levando then J.poeNoChao(j) end
	if j.mao then J.larga(j) end
	if j.assento then J.levantaDoBanco(j) end
	Interacoes.solta(j.plr)
	local _, hum = corpo(j)
	if hum and not j.bp then
		hum.PlatformStand = false
		hum.AutoRotate = false
	end
	J.velocidade(j)
	J.publica(j)
	if J.aoCair then J.aoCair(j) end
end

function J.levanta(j, vida)
	if not j.caido then return false end
	if j.levadoPor then J.poeNoChao(j.levadoPor) end
	j.caido = false
	j.e.vida = vida or V.LEVANTA_VIDA
	j.e.sangra = false
	j.e.fome, j.e.sede = math.max(j.e.fome, 20), math.max(j.e.sede, 20)
	j.imune = Relogio.agora() + 3
	local _, hum = corpo(j)
	if hum and not j.bp then hum.AutoRotate = true end
	J.velocidade(j)
	J.publica(j)
	if J.aoLevantar then J.aoLevantar(j) end
	return true
end

--- Põe o amigo caído nas costas.
function J.carrega(j, amigo)
	if j == amigo or not amigo.caido or amigo.levadoPor or amigo.bp or j.bp or not J.livre(j) then return false end
	if j.mao then return false, "SOLTE O QUE ESTÁ NAS MÃOS" end
	local a, b = J.posicao(j.plr), J.posicao(amigo.plr)
	if not a or not b or (a - b).Magnitude > Config.ALCANCE + Config.FOLGA then return false end
	local _, _, hrpJ = corpo(j)
	local chA, humA, hrpA = corpo(amigo)
	if not (hrpJ and chA) then return false end
	semMaquina(humA, true)
	pesoZero(chA, true)
	hrpA.CFrame = hrpJ.CFrame * CFrame.new(0.4, 1.5, 0.9) * CFrame.Angles(0, math.pi / 2, math.rad(-80))
	local w = Instance.new("Weld")
	w.Name = "Carregado"
	w.Part0, w.Part1 = hrpJ, hrpA
	w.C0 = hrpJ.CFrame:ToObjectSpace(hrpA.CFrame)
	w.Parent = hrpA
	j.levando, amigo.levadoPor, amigo.soldaAmigo = amigo, j, w
	j.correndo = false
	J.velocidade(j)
	J.publica(j)
	J.publica(amigo)
	return true
end

function J.poeNoChao(j)
	local amigo = j.levando
	if not amigo then return false end
	j.levando, amigo.levadoPor = nil, nil
	if amigo.soldaAmigo then
		amigo.soldaAmigo:Destroy()
		amigo.soldaAmigo = nil
	end
	local chA, humA, hrpA = corpo(amigo)
	local _, _, hrpJ = corpo(j)
	if chA then
		pesoZero(chA, false)
		semMaquina(humA, false)
		if hrpJ then hrpA.CFrame = hrpJ.CFrame * CFrame.new(0, 0, -3) end
		if amigo.caido then humA.AutoRotate = false end
	end
	J.velocidade(j)
	J.publica(j)
	J.publica(amigo)
	return true
end

--- O vento levou: some daqui e espera ser posto num ponto de resgate.
function J.leva(j)
	if j.perdido then return end
	if j.levando then J.poeNoChao(j) end
	if j.levadoPor then J.poeNoChao(j.levadoPor) end
	if j.mao then
		j.mao = nil
		maoVisual(j)
	end
	if j.bp then J.desce(j, true) end
	Interacoes.solta(j.plr)
	j.perdido, j.caido, j.perdidoEm = true, false, Relogio.agora()
	J.marca(j, "resgatado")
	local _, hum, hrp = corpo(j)
	if hrp then
		hrp.Anchored = true
		hum.WalkSpeed = 0
	end
	J.publica(j)
	if J.aoLevar then J.aoLevar(j) end
end

--- Reaparece num ponto de resgate (CFrame no chão).
function J.poeResgate(j, cf)
	local _, hum, hrp = corpo(j)
	if not hrp then return false end
	hrp.CFrame = cf * CFrame.new(0, altura(hum, hrp) + 0.4, 0)
	hrp.Anchored = false
	hrp.AssemblyLinearVelocity = Vector3.new()
	j.perdido, j.resgate = false, true
	j.e.vida = math.max(j.e.vida, 60)
	j.e.fome, j.e.sede, j.e.sangra = math.max(j.e.fome, 30), math.max(j.e.sede, 30), false
	j.imune = Relogio.agora() + 4
	J.velocidade(j)
	J.publica(j)
	return true
end

--- Põe a pessoa de pé em cf (mundo), livre de tudo.
function J.poe(j, cf)
	if j.bp then J.desce(j, true) end
	despe(j)
	local _, hum, hrp = corpo(j)
	if not hrp then return false end
	hrp.Anchored = false
	hrp.CFrame = cf * CFrame.new(0, altura(hum, hrp) + 0.4, 0)
	hrp.AssemblyLinearVelocity = Vector3.new()
	hum.AutoRotate = true
	J.velocidade(j)
	return true
end

--- Corpo novo (entrou, ou o corpo antigo morreu). `aBordo` = acordar no banco de trás.
function J.nasce(j, cf, aBordo)
	j.junta, j.modeloMao, j.bp, j.assento = nil, nil, nil, nil
	if j.levando then J.poeNoChao(j) end
	local ok = pcall(function() j.plr:LoadCharacter() end)
	if not ok or not j.plr.Parent then return false end
	local ch = j.plr.Character
	if not ch then return false end
	ch:WaitForChild("HumanoidRootPart", 10)
	local hum = ch:WaitForChild("Humanoid", 10)
	if not hum then return false end
	hum.UseJumpPower = false
	hum.BreakJointsOnDeath = false
	hum.MaxHealth, hum.Health = 100, 100
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.NameDisplayDistance = 0
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
	if aBordo then
		J.embarca(j, nil, { 0, 17.4, 0 })
	elseif cf then
		J.poe(j, cf)
	end
	if j.mao then maoVisual(j) end
	J.publica(j)
	return true
end

-- laço -----------------------------------------------------------------------------------------------------------------
--- 5 vezes por segundo.
function J.passo(dt, gastando)
	for plr, j in pairs(J.lista) do
		local _, hum, hrp = corpo(j)
		if hrp then
			local p = J.posicao(plr)
			if p then
				if j.pos and not j.bp then
					local d = (p - j.pos).Magnitude
					if d < 12 then J.marca(j, "andou", d) end
				end
				j.pos = p
			end
			if gastando and not j.perdido and not j.caido then
				local mexe = hum.MoveDirection.Magnitude > 0.2
				local avisos = Regra.passo(j.e, dt, { correndo = j.correndo and mexe, carga = j.mao ~= nil, sentado = j.assento ~= nil, solo = J.solo, folego = (j.cafe or 0) > Relogio.agora() and Config.GENTE.CAFE.GASTA or nil }, V)
				if j.correndo and j.e.energia <= 0.5 then J.corre(j, false) end
				if #avisos > 0 and J.evento then
					for _, a in ipairs(avisos) do J.evento(plr, { t = "corpo", campo = a[1], nivel = a[2] }) end
				end
				if j.e.vida <= 0 then J.cai(j) end
			end
			if p and p.Y < -30 and not j.bp then -- caiu para fora do mundo
				J.poe(j, CFrame.new(p.X, 1, math.max(-60, math.min(60, p.Z))))
			end
			J.velocidade(j)
			J.publica(j)
		end
	end
end

return J

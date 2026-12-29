-- Lugares: o que dá para fazer na rodoviária, no posto, no mercado e na oficina: itens, buscas, gerador, bomba, tambor de manivela,
-- portas e o poste que cai na entrada (Story: LASTBUS-CIDADE). Tudo nasce quando o trecho é montado e some com ele.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Itens = require(Shared.ItensDados)
local Regioes = require(Shared.Regioes)
local Rota = require(Shared.Rota)
local Viagem = require(Shared.Viagem)
local Kit = require(script.Parent.Kit)
local Relogio = require(script.Parent.Relogio)
local Mapa = require(script.Parent.Mapa)
local Onibus = require(script.Parent.Onibus)
local J = require(script.Parent.Jogadores)
local Interacoes = require(script.Parent.Interacoes)
local Dados = require(Shared.OnibusDados)
local Regra = require(Shared.SobrevivenciaRegra)
local L = {}

L.evento = nil -- function(plr ou nil, tabela)
L.sorte = math.random
L.BLOQUEIO = { largura = 16, fundo = 3, z = 3.4 } -- parede invisível no vão da entrada quando o poste cai (z a partir de mercado.Entrada1)

local vagas, buscas, prontos, soltos, estado
local estadoRS

local function att(nome, v)
	if estadoRS then estadoRS:SetAttribute(nome, v) end
end

function L.comeca()
	estadoRS = RS:FindFirstChild("Estado")
	vagas, buscas, prontos, soltos = {}, {}, {}, {}
	estado = { energia = {}, bomba = {}, tambor = {}, bebedouro = 6, usos = {} }
	L.estado = estado
	for n, q in pairs(Regioes.LUGARES) do
		estado.energia[n], estado.bomba[n] = q.luz or false, q.bomba
		att("Luz_" .. n, q.luz or false)
	end
	att("Bomba", estado.bomba.posto)
	att("EntradaBloqueada", false)
	if L.pasta then L.pasta:Destroy() end
	L.pasta = Instance.new("Folder")
	L.pasta.Name = "Itens"
	L.pasta.Parent = workspace
end

local function luz(lugar, sim)
	estado.energia[lugar] = sim
	att("Luz_" .. lugar, sim)
	if L.evento then L.evento(nil, { t = sim and "energia" or "apagao", lugar = lugar }) end
end
L.luz = luz

--- Ponto de uso preso numa peça do mapa.
local function pontoEm(modelo, cf, nome)
	local base = modelo:FindFirstChildWhichIsA("BasePart")
	local a = Instance.new("Attachment")
	a.Name = nome or "Uso"
	a.Parent = base
	a.WorldCFrame = cf
	return a
end

local function quemMais(j, xp, campo, q)
	if campo then J.marca(j, campo, q) end
	if L.ganha then L.ganha(j, xp) end
end

-- itens no chão --------------------------------------------------------------------------------------------------------
--- Item no mundo. pos = onde encosta no chão/balcão.
function L.item(item, pos, giro)
	local it = Itens.ITENS[item]
	local m = Kit.poe(it.peca, CFrame.new(pos) * CFrame.Angles(0, giro or 0, 0), nil)
	if not m then m = Instance.new("Model") end
	m.Name = "Item"
	m:SetAttribute("Item", item)
	for _, d in ipairs(m:GetChildren()) do
		if d.Name == "Col" then d:Destroy() end
	end
	local pega = Instance.new("Part")
	pega.Name = "Pega"
	pega.Anchored, pega.CanCollide, pega.CanTouch, pega.CanQuery, pega.Transparency = true, false, false, false, 1
	pega.Size = Vector3.new(1.4, 1.4, 1.4)
	pega.CFrame = CFrame.new(pos + Vector3.new(0, 0.9, 0))
	pega.Parent = m
	m.PrimaryPart = pega
	local def
	def = Interacoes.registra(pega, {
		texto = "PEGAR " .. it.curto, sub = it.uso, tempo = 0, icone = item, raio = 8.5, lugar = "fora", prioridade = it.maos and 1 or 2,
		pode = function(plr)
			local j = J.de(plr)
			if it.maos and j.mao then return false, "MÃOS OCUPADAS" end
			if not it.maos and #j.mochila >= J.vagas(j) then return false, "MOCHILA CHEIA" end
			return true
		end,
		faz = function(plr)
			local j = J.de(plr)
			if m.Parent == nil then return end -- outro pegou primeiro
			local ok, motivo = J.da(j, item)
			if not ok then
				if L.evento and motivo then L.evento(plr, { t = "aviso", texto = motivo }) end
				return
			end
			Interacoes.remove(def)
			soltos[m] = nil
			m:Destroy()
			quemMais(j, Config.XP.ITEM, "itens")
			if L.evento then L.evento(plr, { t = "pegou", item = item }) end
			if L.aoPegar then L.aoPegar(j, item) end
		end,
	})
	soltos[m] = { item = item, def = def }
	m.Parent = L.pasta
	return m
end

--- Item largado por alguém: no chão, um pouco à frente.
function L.solta(item, pos)
	local r = RaycastParams.new()
	r.RespectCanCollide = true
	local filtro = { L.pasta }
	for _, j in ipairs(J.todos()) do
		if j.plr.Character then table.insert(filtro, j.plr.Character) end
	end
	r.FilterDescendantsInstances = filtro
	r.FilterType = Enum.RaycastFilterType.Exclude
	local bate = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0), r)
	return L.item(item, bate and bate.Position or Vector3.new(pos.X, 0.1, pos.Z), L.sorte() * 6.28)
end

local function lugarDe(marca)
	local l = string.match(marca, "^(%a+)%.")
	return l and Itens.LUGARES[l] and l or nil
end

-- montagem -------------------------------------------------------------------------------------------------------------
local ESPECIAL = {}

--- Mapa.aoMontar
function L.aoMontar(chave, modelo, marca, cf, n)
	local lugar = lugarDe(marca)
	if lugar then
		for _, v in ipairs(Itens.VAGAS[chave] or {}) do
			vagas[lugar] = vagas[lugar] or {}
			table.insert(vagas[lugar], cf * Vector3.new(v[1], v[2], v[3]))
		end
		local b = Itens.BUSCA[chave]
		if b then
			buscas[lugar] = buscas[lugar] or {}
			table.insert(buscas[lugar], { modelo = modelo, texto = b[1], cf = cf * CFrame.new(b[2][1], b[2][2], b[2][3]), chave = chave })
		end
	end
	if ESPECIAL[chave] then ESPECIAL[chave](modelo, marca, cf, lugar) end
end

local function usos(modelo, chave, nome, cf, def)
	local r
	for _, p in ipairs(Kit.pontos(chave, nome)) do
		local onde = cf * p
		if p.Position.Y < 1 then onde = onde + Vector3.new(0, 3, 0) end -- ponto marcado no chão: o botão fica na altura da mão
		r = Interacoes.registra(pontoEm(modelo, onde), def)
	end
	return r
end
local function maosLivres(plr) return J.de(plr).mao == nil, "MÃOS OCUPADAS" end

--- Coisa que acaba depois de `q` usos na partida inteira (some e volta com o trecho sem recarregar). -> função que gasta um uso e diz quantos sobram
local function restam(nome, q)
	estado.usos[nome] = estado.usos[nome] or q
	return function(n)
		estado.usos[nome] = math.max(0, estado.usos[nome] - (n or 0))
		return estado.usos[nome]
	end
end

ESPECIAL.radio_emergencia = function(m, _, cf)
	usos(m, "radio_emergencia", "Radio", cf, { texto = "OUVIR O RÁDIO", sub = "Defesa Civil", tempo = 1.2, icone = "radio", lugar = "fora", faz = function(plr)
		if L.evento then L.evento(plr, { t = "radio" }) end
	end })
end
ESPECIAL.quadro_profissoes = function(m, _, cf)
	Interacoes.registra(pontoEm(m, cf * CFrame.new(0, 4, -2.6)), { texto = "ESCOLHER PROFISSÃO", sub = "Oito funções", tempo = 0, icone = "prof", lugar = "fora", raio = 12, prioridade = 2, faz = function(plr)
		if L.evento then L.evento(plr, { t = "abre", painel = "profissoes" }) end
	end })
end
ESPECIAL.bebedouro = function(m, _, cf)
	local def
	def = usos(m, "bebedouro", "Agua", cf, { texto = "BEBER ÁGUA", sub = "Ainda sai um pouco", tempo = 1.4, icone = "agua", lugar = "fora", faz = function(plr)
		local j = J.de(plr)
		estado.bebedouro = estado.bebedouro - 1
		j.e.sede = math.min(100, j.e.sede + 25)
		J.publica(j)
		if estado.bebedouro <= 0 then Interacoes.ativa(def, false) end
	end })
end
ESPECIAL.gerador = function(m, marca, cf, lugar)
	if not lugar or not Regioes.LUGARES[lugar].gerador then return end
	local boca = cf.Position + Vector3.new(0, 3, 0) -- de onde sai o ronco dele nos aparelhos
	local def
	def = usos(m, "gerador", "Uso", cf, { texto = "LIGAR O GERADOR", sub = "Devolve a luz e a bomba", tempo = 6, tarefa = "gerador", icone = "raio", lugar = "fora", faz = function(plr)
		att("GeradorPos", boca)
		luz(lugar, true)
		Interacoes.ativa(def, false)
		quemMais(J.de(plr), Config.XP.CONSERTA, "tarefas")
	end })
end
ESPECIAL.bomba_diesel = function(m, _, cf, lugar)
	local pBomba = cf.Position
	if not lugar or not estado.bomba[lugar] then return end
	usos(m, "bomba_diesel", "Uso", cf, { texto = "SEGURAR O BICO", sub = "Diesel direto no tanque", tempo = 12, tarefa = "abastece", icone = "galao", lugar = "fora", raio = 9, prioridade = 1,
		pode = function(plr)
			if not estado.energia[lugar] then return false, "SEM ENERGIA: LIGUE O GERADOR" end
			if estado.bomba[lugar] <= 0 then return false, "A BOMBA SECOU" end
			if not Onibus.estacionado() then return false, "ESTACIONE E PUXE O FREIO DE MÃO" end
			if (Onibus.paraMundo(7.6, 3, -9.1) - pBomba).Magnitude > 34 then return false, "ENCOSTE O ÔNIBUS NA BOMBA" end
			if Onibus.e.diesel >= Config.ONIBUS.TANQUE - 0.1 then return false, "TANQUE CHEIO" end
			return J.de(plr).mao == nil, "SOLTE O QUE ESTÁ NAS MÃOS"
		end,
		passo = function(plr, dt)
			local q = math.min(estado.bomba[lugar], 5 * dt)
			local pos = Onibus.abastece(q)
			estado.bomba[lugar] = estado.bomba[lugar] - q
			att("Bomba", math.floor(estado.bomba[lugar]))
			local j = J.de(plr)
			J.marca(j, "litros", pos)
			if L.aoAbastecer then L.aoAbastecer(j, pos) end
			return estado.bomba[lugar] > 0 and pos > 0
		end, faz = function() end })
end
-- fazenda e cooperativa -------------------------------------------------------------------------------------------------
local function daBalde(plr)
	local j = J.de(plr)
	if J.da(j, "balde") then quemMais(j, Config.XP.ITEM * 2, "tarefas") end
end
ESPECIAL.poco = function(m, _, cf)
	usos(m, "poco", "Uso", cf, { texto = "TIRAR ÁGUA DO POÇO", sub = "Um balde cheio: " .. Config.RADIADOR.BALDE .. " L", tempo = 4.2, tarefa = "manivela", icone = "balde", lugar = "fora", raio = 10, prioridade = 1, pode = maosLivres, faz = daBalde })
end
ESPECIAL.bebedouro_gado = function(m, marca, cf)
	local sobra = restam(marca, 3 + math.ceil(J.quantos() / 2))
	local def
	def = Interacoes.registra(pontoEm(m, cf * CFrame.new(0, 3, -2.8)), { texto = "ENCHER UM BALDE", sub = "No cocho dos bois", tempo = 2, tarefa = "despeja", icone = "balde", lugar = "fora", raio = 10, prioridade = 1, ativo = sobra() > 0,
		pode = maosLivres,
		faz = function(plr)
			daBalde(plr)
			local n = sobra(1)
			Interacoes.texto(def, "ENCHER UM BALDE", n > 0 and "O cocho ainda dá para " .. n or "Secou")
			if n <= 0 then Interacoes.ativa(def, false) end
		end })
end
--- Manivela que enche galões: tambor do posto e tanque da fazenda.
local function manivela(chave, quantos)
	return function(m, _, cf, lugar)
		lugar = lugar or "?"
		estado.tambor[lugar] = estado.tambor[lugar] or quantos()
		local def
		def = usos(m, chave, "Uso", cf, { texto = "GIRAR A MANIVELA", sub = "Enche um galão de 20 L", tempo = 5.5, tarefa = "manivela", icone = "galao", lugar = "fora",
			pode = function(plr)
				if estado.tambor[lugar] <= 0 then return false, "O TAMBOR SECOU" end
				return maosLivres(plr)
			end,
			faz = function(plr)
				local j = J.de(plr)
				if J.da(j, "galao") then
					estado.tambor[lugar] = estado.tambor[lugar] - 1
					quemMais(j, Config.XP.ITEM * 2, "tarefas")
					Interacoes.texto(def, "GIRAR A MANIVELA", estado.tambor[lugar] > 0 and "Ainda tem " .. estado.tambor[lugar] * 20 .. " L" or "Secou")
					if L.aoPegar then L.aoPegar(j, "galao") end
				end
			end })
	end
end
ESPECIAL.tambor_manual = manivela("tambor_manual", function() return 2 + math.ceil(J.quantos() / 4) end)
ESPECIAL.tanque_diesel = manivela("tanque_diesel", function() return 3 + math.ceil(J.quantos() / 4) end)

--- Torre de água: o registro solta a água; com ela, balde na torneira ou mangueira até a traseira do ônibus.
ESPECIAL.torre_agua = function(m, _, cf)
	local def
	local function aberta()
		Interacoes.muda(def, { texto = "ENCHER UM BALDE", sub = "Ou use a mangueira atrás do ônibus", tempo = 1.6, tarefa = "despeja", icone = "balde" })
	end
	estado.torre = { modelo = m, boca = cf * CFrame.new(1.8, 3.4, -3.6) }
	def = usos(m, "torre_agua", "Uso", cf, { texto = "ABRIR O REGISTRO", sub = "Solta a água da torre", tempo = 5, tarefa = "registro", icone = "balde", lugar = "fora", raio = 10, prioridade = 1,
		pode = maosLivres,
		faz = function(plr)
			if estado.registro then return daBalde(plr) end
			estado.registro = true
			m:SetAttribute("Aberta", true)
			quemMais(J.de(plr), Config.XP.CONSERTA, "tarefas")
			aberta()
			if L.evento then L.evento(nil, { t = "registro" }) end
		end })
	if estado.registro then
		m:SetAttribute("Aberta", true)
		aberta()
	end
end
function L.registroAberto() return estado ~= nil and estado.registro == true end

--- A mangueira da torre chega na traseira do ônibus? -> sim, motivo
function L.mangueira()
	local t = estado and estado.torre
	if not estado or not estado.registro or not t or not t.modelo.Parent then return false, "ABRA O REGISTRO DA TORRE" end
	if not Onibus.estacionado() then return false, "ESTACIONE E PUXE O FREIO DE MÃO" end
	local c = Dados.FORA.Radiador
	if (Onibus.paraMundo(c[1], c[2], c[3]) - t.boca.Position).Magnitude > Config.RADIADOR.MANGUEIRA_ALCANCE then return false, "A MANGUEIRA NÃO CHEGA: ENCOSTE MAIS" end
	return true
end

--- Estica (ou recolhe) a mangueira: uma fita entre a torneira e o radiador, que todos enxergam.
function L.jato(sim)
	local t = estado and estado.torre
	if not t or (t.fita ~= nil and t.fita.Enabled == sim) or (t.fita == nil and not sim) then return end
	if not t.fita then
		if not t.modelo.Parent then return end
		local a, b = pontoEm(t.modelo, t.boca * CFrame.Angles(0, 0, math.rad(-90)), "Torneira"), Instance.new("Attachment")
		b.Name = "MangueiraBoca"
		b.Parent = Onibus.chassi
		b.CFrame = CFrame.new(Dados.FORA.Radiador[1], Dados.FORA.Radiador[2] + 0.2 - Dados.CENTRO_Y, Dados.FORA.Radiador[3] - 0.4) * CFrame.Angles(0, 0, math.rad(90))
		local f = Instance.new("Beam")
		f.Name = "Mangueira"
		f.Attachment0, f.Attachment1 = a, b
		f.Width0, f.Width1, f.Segments, f.FaceCamera, f.LightInfluence = 0.42, 0.42, 28, true, 1
		f.CurveSize0, f.CurveSize1 = 7, -7 -- as duas pontas saem para baixo: a barriga da mangueira encosta no chão
		f.Color = ColorSequence.new(Color3.fromRGB(38, 74, 52))
		f.Transparency = NumberSequence.new(0)
		f.Parent = t.modelo
		t.fita = f
	end
	t.fita.Enabled = sim
end

ESPECIAL.fogao_lenha = function(m, marca, cf)
	local sobra = restam(marca, 2 + math.ceil(J.quantos() / 2))
	local def
	def = usos(m, "fogao_lenha", "Uso", cf, { texto = "COMER DO FOGÃO", sub = "Feijão quente, ainda na panela", tempo = 2.6, tarefa = "comer", icone = "comida", lugar = "fora", ativo = sobra() > 0,
		pode = function(plr) return J.de(plr).e.fome < 97, "VOCÊ ESTÁ SEM FOME" end,
		faz = function(plr)
			local j = J.de(plr)
			Regra.usa(j.e, { fome = 60, energia = 40 }, 1)
			J.publica(j)
			quemMais(j, Config.XP.ITEM, "tarefas")
			if sobra(1) <= 0 then Interacoes.ativa(def, false) end
		end })
end
ESPECIAL.filtro_barro = function(m, marca, cf)
	local sobra = restam(marca, 5)
	local def
	def = usos(m, "filtro_barro", "Uso", cf, { texto = "BEBER ÁGUA", sub = "Filtro de barro: fresquinha", tempo = 1.2, tarefa = "beber", icone = "agua", lugar = "fora", ativo = sobra() > 0,
		pode = function(plr) return J.de(plr).e.sede < 97, "VOCÊ ESTÁ SEM SEDE" end,
		faz = function(plr)
			local j = J.de(plr)
			Regra.usa(j.e, { sede = 45 }, 1)
			J.publica(j)
			if sobra(1) <= 0 then Interacoes.ativa(def, false) end
		end })
end
--- Descansar: segura o botão e a energia volta depressa.
local function descanso(texto, x, y, z)
	return function(m, _, cf)
		Interacoes.registra(pontoEm(m, cf * CFrame.new(x, y, z)), { texto = texto, sub = "Recupera o fôlego", tempo = 8, tarefa = "descansa", icone = "banco", lugar = "fora", prioridade = -1,
			pode = function(plr) return J.de(plr).e.energia < 97, "VOCÊ ESTÁ DESCANSADO" end,
			passo = function(plr, dt)
				local j = J.de(plr)
				j.e.energia = math.min(100, j.e.energia + Config.VIDA.DESCANSA_SENTADO * dt)
				return j.e.energia < 100
			end, faz = function(plr) J.publica(J.de(plr)) end })
	end
end
ESPECIAL.cama_simples = descanso("DEITAR UM POUCO", 0, 3, 0)
ESPECIAL.rede_varanda = descanso("DEITAR NA REDE", 0, 3.4, 0)
--- Caminhão da cooperativa: dá para tirar diesel do tanque dele quando a bomba fica sem luz.
ESPECIAL.caminhao = function(m, marca, cf, lugar)
	if lugar ~= "cooperativa" then return end
	local sobra = restam(marca, 2 + math.ceil(J.quantos() / 6))
	for _, x in ipairs({ -5.6, 5.6 }) do
		local def
		def = Interacoes.registra(pontoEm(m, cf * CFrame.new(x, 3, -1)), { texto = "TIRAR DIESEL DO CAMINHÃO", sub = "Pela torneira do tanque: 1 galão", tempo = 7, tarefa = "manivela", icone = "galao", lugar = "fora", ativo = sobra() > 0,
			pode = function(plr)
				if sobra() <= 0 then return false, "O TANQUE SECOU" end
				return maosLivres(plr)
			end,
			faz = function(plr)
				local j = J.de(plr)
				if not J.da(j, "galao") then return end
				quemMais(j, Config.XP.ITEM * 2, "tarefas")
				if sobra(1) <= 0 then Interacoes.ativa(def, false) end
				if L.aoPegar then L.aoPegar(j, "galao") end
			end })
	end
end

--- Portas: o servidor tira a colisão e marca Aberta; cada cliente anima a folha.
local function porta(texto, sub, tempo, tarefa, dx)
	return function(m, _, cf)
		local def
		m:SetAttribute("Aberta", false)
		def = Interacoes.registra(pontoEm(m, cf * CFrame.new(dx, 4, 0)), { texto = texto, sub = sub, tempo = tempo, tarefa = tarefa, icone = "porta", lugar = "fora", raio = 10, faz = function(plr)
			if m:GetAttribute("Aberta") then return end
			m:SetAttribute("Aberta", true)
			for _, d in ipairs(m:GetChildren()) do
				if d:IsA("BasePart") and d.CanCollide then d.CanCollide = false end
			end
			Interacoes.ativa(def, false)
			quemMais(J.de(plr), 3, "tarefas")
		end })
	end
end
ESPECIAL.mercado_porta_lateral = porta("ABRIR A SAÍDA LATERAL", "Dá no beco", 1.6, "busca", 3)
ESPECIAL.mercado_porta_doca = porta("LEVANTAR A PORTA DA DOCA", "Caminho da oficina", 3.5, "bancada", 0)
ESPECIAL.camara_porta = porta("ABRIR A CÂMARA FRIA", "Ainda está gelada", 1.2, "busca", 2.8)

-- repartir os itens ----------------------------------------------------------------------------------------------------
local function embaralha(t)
	for i = #t, 2, -1 do
		local k = 1 + math.floor(L.sorte() * i) % i
		t[i], t[k] = t[k], t[i]
	end
	return t
end

function L.reparte(lugar)
	local v, b = embaralha(vagas[lugar] or {}), embaralha(buscas[lugar] or {})
	local lista = Itens.sorteia(lugar, J.quantos(), L.sorte)
	table.sort(lista, function(x, y) -- pesados primeiro: só cabem nas vagas abertas
		local a1, b1 = Itens.ITENS[x].maos and 0 or 1, Itens.ITENS[y].maos and 0 or 1
		if a1 ~= b1 then return a1 < b1 end
		return x < y
	end)
	local iv, ib, dentro = 1, 1, {}
	for i, item in ipairs(lista) do
		local pesado = Itens.ITENS[item].maos
		if (pesado or i % 2 == 0 or ib > #b) and v[iv] then
			L.item(item, v[iv], L.sorte() * 6.28)
			iv = iv + 1
		elseif b[ib] and not pesado then
			dentro[ib] = item
			ib = ib + 1
		elseif b[1] and not pesado then
			dentro[1 + (i % #b)] = dentro[1 + (i % #b)] or item
		elseif v[1] then
			L.item(item, v[1 + (i % #v)] + Vector3.new(1.6, 0, 0.8), L.sorte() * 6.28)
		end
	end
	for i, q in ipairs(b) do
		local item = dentro[i]
		local def
		def = Interacoes.registra(pontoEm(q.modelo, q.cf), { texto = q.texto, tempo = q.chave == "maquina_lanche" and 3.5 or 2.4, tarefa = "busca", icone = "busca", lugar = "fora", faz = function(plr)
			local j = J.de(plr)
			Interacoes.ativa(def, false)
			if not item then
				if L.evento then L.evento(plr, { t = "aviso", texto = "NADA AQUI..." }) end
				return
			end
			local ok = J.da(j, item)
			if not ok then L.item(item, (q.cf * CFrame.new(L.sorte() - 0.5, 0, -1.2)).Position - Vector3.new(0, q.cf.Position.Y - 0.4, 0), 0) end
			quemMais(j, Config.XP.ITEM, "itens")
			if L.evento then L.evento(plr, { t = ok and "pegou" or "aviso", item = item, texto = "MOCHILA CHEIA: FICOU NO CHÃO" }) end
			if ok and L.aoPegar then L.aoPegar(j, item) end
		end })
	end
	prontos[lugar] = true
end

--- 2 vezes por segundo: reparte quando o lugar inteiro existe.
function L.passo()
	for lugar in pairs(Itens.LUGARES) do
		local q = not prontos[lugar] and (vagas[lugar] or buscas[lugar]) and Mapa.lugar(lugar)
		if q then
			local ok = true
			for n = q[1], q[2] do ok = ok and Mapa.montado(n) end
			if ok then L.reparte(lugar) end
		end
	end
end

--- Onde está o diesel desta parada: o gerador enquanto a bomba está sem luz, depois a bomba, a oficina, o tambor... -> Vector3 | nil
function L.diesel(parada, lado)
	local lugar = Viagem.lugar(parada, lado)
	local T, a = Regioes.LUGARES[lugar], Rota.pontos(lugar .. ".Onibus1")[1]
	local melhor, d
	for _, q in ipairs(Rota.pontos(T.gerador and not estado.energia[lugar] and "gerador.Uso1" or T.diesel)) do
		local x = (q[1] - a[1]) ^ 2 + (q[3] - a[3]) ^ 2
		if not d or x < d then melhor, d = q, x end
	end
	return melhor and Vector3.new(melhor[1], 5, melhor[3])
end

--- A água mais perto da vaga do ônibus nesta parada. -> Vector3 | nil
function L.agua(parada, lado)
	local lugar = Viagem.lugar(parada, lado)
	local nome, a = Regioes.LUGARES[lugar].agua, Rota.pontos(lugar .. ".Onibus1")[1]
	local melhor, d
	for _, q in ipairs(nome and Rota.pontos(nome) or {}) do
		local x = (q[1] - a[1]) ^ 2 + (q[3] - a[3]) ^ 2
		if not d or x < d then melhor, d = q, x end
	end
	return melhor and Vector3.new(melhor[1], 5, melhor[3])
end

--- O Devorador está a meio minuto e o ônibus ainda está aqui: a saída fica pior (e sempre sobra outra).
function L.aperta(lugar)
	if lugar == "mercado" then return L.derrubaPoste() end
	if estado.energia[lugar] then luz(lugar, false) end
	return true
end

--- O poste cai na entrada do mercado e fecha a passagem (a saída lateral e a doca continuam livres).
function L.derrubaPoste()
	if estado.poste then return false end
	local m
	for _, d in ipairs(workspace.Mapa:GetDescendants()) do
		if d:IsA("Model") and d:GetAttribute("Marca") == "mercado.PosteCai1" then m = d end
	end
	local entrada = Rota.pontos("mercado.Entrada1")[1]
	if not m or not entrada then return false end
	estado.poste = true
	local base = m:GetPivot()
	local alvo = Vector3.new(entrada[1] + 3, 0, entrada[3] - 2)
	local rumo = CFrame.lookAt(base.Position, Vector3.new(alvo.X, base.Position.Y, alvo.Z))
	local rel = rumo:ToObjectSpace(base)
	if L.evento then L.evento(nil, { t = "poste", x = alvo.X, z = alvo.Z }) end
	Relogio.solta(function()
		for i = 1, 24 do
			if not m.Parent then return end
			m:PivotTo(rumo * CFrame.Angles(-math.rad(83) * (i / 24) ^ 2.2, 0, 0) * rel)
			Relogio.espera(0.045)
		end
		local pai = m.Parent
		if not pai then return end
		local e1 = Kit.poe("entulho_b", CFrame.new(entrada[1], 0.1, entrada[3] + 0.6) * CFrame.Angles(0, 0.5, 0), pai)
		if e1 then e1.Name = "EntulhoEntrada" end
		local w = Instance.new("Part")
		w.Name = "Bloqueio"
		w.Anchored, w.Transparency, w.CanTouch, w.CanQuery = true, 1, false, false
		w.Size = Vector3.new(L.BLOQUEIO.largura, 14, L.BLOQUEIO.fundo)
		w.CFrame = CFrame.new(entrada[1], 7, entrada[3] + L.BLOQUEIO.z) -- no vão da porta: mais à frente sobrava um corredor até a calçada
		w.Parent = pai
		att("EntradaBloqueada", true)
	end)
	return true
end

function L.solto() return soltos end

return L

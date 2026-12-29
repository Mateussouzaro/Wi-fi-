-- Itens: o que se pega e o que se usa no Capítulo 1 (Story: FACELESS-SISTEMAS): chave, fusíveis, baterias, documentos, geradores, caixa de
-- fusíveis, gravador, teclado, alavanca, telefones, móveis de procurar dentro. Só cria peças e botões; quem decide se vale é Modules/Roteiro, por aoUsar(plr, tipo, i).
local Itens = {}
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Planta = require(Shared.Planta)
local Modelos = require(script.Parent.Modelos)
local Prompts = require(script.Parent.Prompts)

--- lugar de um ponto dos dados -> Vector3 (base do objeto)
function Itens.lugar(p)
	local x, y, z = Planta.ponto(p)
	return Vector3.new(x, y, z)
end

--- H = alça de Hotel.construir
function Itens.criar(H, aoUsar, depois)
	local CI, D = Config.INTERAGIR, H.planta.dados
	local pasta = Instance.new("Folder")
	pasta.Name = "Itens"
	pasta.Parent = H.pasta
	local I = { pasta = pasta, soltos = {}, fixos = {}, encaixes = {} }

	local function pegavel(id, peca, pos, giro, objeto, tipo, i, segurar)
		local m = Modelos.criar(peca, CFrame.new(pos) * CFrame.Angles(0, giro, 0), pasta, { nome = id })
		local a = Prompts.ancora(CFrame.new(pos + Vector3.new(0, 0.4, 0)), m, "Ponto")
		a:SetAttribute("Coletavel", tipo)
		CollectionService:AddTag(a, "Coletavel") -- brilho discreto no cliente
		Prompts.criar(a, { acao = "pegar", objeto = objeto, segurar = segurar, dist = 7, fn = function(plr) aoUsar(plr, tipo, i) end })
		if I.soltos[id] then I.soltos[id].modelo:Destroy() end
		I.soltos[id] = { modelo = m, pos = pos }
		return m
	end
	--- id do móvel ainda fechado (D.ABRIR) em que o ponto está, ou nil
	function I.fechado(p) return p.dentro and I.fixos[p.dentro] and not I.fixos[p.dentro].aberto and p.dentro or nil end
	--- cria já, ou só quando abrirem o móvel
	local function guardar(p, fn)
		local a = I.fechado(p)
		if a then table.insert(I.fixos[a].guarda, fn) else fn() end
	end
	--- a chave de serviço no ponto sorteado
	function I.chave(ponto) pegavel("Chave", "chave", Itens.lugar(D.CHAVE[ponto]), 0.6, "chave", "chave", 1, CI.CHAVE) end
	--- fusível i em pos (ou no ponto do cômodo)
	function I.fusivel(i, f)
		local p = f.pos and {} or D.FUSIVEIS[f.quarto][f.ponto]
		guardar(p, function() pegavel("Fusivel" .. i, "fusivel", f.pos or Itens.lugar(p), i * 1.7, "fusivel", "fusivel", i, CI.FUSIVEL) end)
	end
	--- n baterias em lugares sorteados, mais as que estão sempre no mesmo lugar (D.FIXAS)
	function I.baterias(n, rng)
		local l = table.clone(D.BATERIAS)
		n = math.min(n, #l)
		for i = 1, n + #(D.FIXAS or {}) do
			local p = i > n and D.FIXAS[i - n] or table.remove(l, math.floor(rng() * #l) + 1)
			guardar(p, function() pegavel("Bateria" .. i, "bateria", Itens.lugar(p), i * 2.3, "bateria", "bateria", i, CI.FUSIVEL) end)
		end
	end
	function I.onde(id) return I.soltos[id] and I.soltos[id].pos end
	function I.remover(id)
		if not I.soltos[id] then return false end
		I.soltos[id].modelo:Destroy()
		I.soltos[id] = nil
		return true
	end

	-- coisas fixas do hotel: desloc = posição do botão no referencial da peça
	local function fixo(nome, id, desloc, o)
		local it = H.itens[id]
		if not it then return nil end
		local a = Prompts.ancora(it.modelo:GetPivot() * CFrame.new(desloc), pasta, "Uso_" .. nome)
		local p = Prompts.criar(a, o)
		p.Enabled = o.ligado == true
		I.fixos[nome] = { modelo = it.modelo, ancora = a, prompt = p, pos = a.Position, dado = it.dado, sempre = o.ligado == true }
		return I.fixos[nome]
	end
	for i = 1, Config.CAPITULO.GERADORES do
		fixo("gerador" .. i, "gerador" .. i, Vector3.new(3.4, 3.4, -2.6), { acao = "ligar", objeto = "gerador", segurar = CI.GERADOR, dist = 8, fn = function(plr) aoUsar(plr, "gerador", i) end })
	end
	fixo("caixa", "caixa_fusiveis", Vector3.new(0, 0, -1), { acao = "colocar", objeto = "caixa_fusiveis", segurar = CI.COLOCAR, dist = 8, fn = function(plr) aoUsar(plr, "caixa", 1) end })
	fixo("gravador", "gravador", Vector3.new(0, 0.6, -0.9), { acao = "assistir", objeto = "fita", segurar = CI.GRAVACAO, dist = 8, fn = function(plr) aoUsar(plr, "gravador", 1) end })
	fixo("teclado", "teclado", Vector3.new(0, 0.2, -0.5), { acao = "digitar", objeto = "teclado", segurar = 0, dist = 7.5, fn = function(plr) aoUsar(plr, "teclado", 1) end })
	fixo("alavanca", "alavanca", Vector3.new(0, 3.4, -0.9), { acao = "segurar", objeto = "alavanca", segurar = CI.ALAVANCA, dist = 7.5, fn = function(plr) aoUsar(plr, "alavanca", 1) end })
	fixo("telefone", "telefone_corredor", Vector3.new(0, 1, -0.5), { acao = "atender", objeto = "telefone", segurar = 0, dist = 7, ligado = true, fn = function(plr) aoUsar(plr, "telefone", 1) end })
	fixo("relogio", "relogio", Vector3.new(0, 6, -1.4), { acao = "examinar", objeto = "relogio", segurar = 0, dist = 7, ligado = true, fn = function(plr) aoUsar(plr, "relogio", 1) end })
	fixo("tampa", "banquete", Vector3.new(6.75, 4.3, 0), { acao = "levantar", objeto = "tampa", segurar = CI.MOVEL, dist = 7, ligado = true, fn = function(plr) aoUsar(plr, "tampa", 1) end })
	if H.itens.banquete then -- o 13º prato: um rosto de gesso deitado debaixo da tampa
		Modelos.criar("mascara_gesso", H.itens.banquete.modelo:GetPivot() * CFrame.new(6.75, 3.38, -0.47) * CFrame.Angles(math.rad(90), 0, 0), pasta, { nome = "RostoServido", esc = 0.55 })
	end
	for _, a in ipairs(D.ABRIR or {}) do
		local f = fixo(a.id, a.em, Vector3.new(a.botao[1], a.botao[2], a.botao[3]), { acao = a.grupos and "abrir" or "procurar", objeto = a.objeto, segurar = CI.MOVEL, dist = 7, ligado = true, fn = function(plr) aoUsar(plr, "movel", a.id) end })
		if f then f.abre, f.guarda, f.aberto = a, {}, false end
	end
	--- abre um móvel de procurar: aparece o que estava dentro -> quantas coisas
	function I.abrir(id)
		local f = I.fixos[id]
		f.aberto, f.prompt.Enabled = true, false
		for _, g in ipairs(f.abre.grupos or {}) do Modelos.mover(f.modelo, g, 1, 1.1) end
		local l = f.guarda
		f.guarda = {}
		if f.abre.atraso and depois then depois(f.abre.atraso, function() for _, fn in ipairs(l) do fn() end end) else for _, fn in ipairs(l) do fn() end end
		return #l
	end
	I.docs = {}
	for id in pairs(H.itens) do
		if id:sub(1, 4) == "doc_" then
			table.insert(I.docs, id)
			fixo(id, id, Vector3.new(0, 0.4, 0), { acao = "ler", objeto = "documento", segurar = CI.DOC, dist = 7, ligado = true, fn = function(plr) aoUsar(plr, "documento", id) end })
		end
	end
	table.sort(I.docs)

	function I.ligar(nome, sim) if I.fixos[nome] then I.fixos[nome].prompt.Enabled = sim == true end end
	--- quantos fusíveis aparecem na caixa
	function I.encaixar(n)
		local c = I.fixos.caixa
		for i = 1, 3 do
			if i <= n and not I.encaixes[i] and c then
				I.encaixes[i] = Modelos.criar("fusivel", c.modelo:GetPivot() * CFrame.new(-1.6 + 0.8 * i, -0.75, -0.5), pasta, { nome = "Encaixe" .. i })
			elseif i > n and I.encaixes[i] then
				I.encaixes[i]:Destroy()
				I.encaixes[i] = nil
			end
		end
	end
	--- recolhe tudo que é da partida; as coisas fixas ficam, com o botão e as portas como no começo
	function I.limpar()
		for id in pairs(table.clone(I.soltos)) do I.remover(id) end
		I.encaixar(0)
		for _, f in pairs(I.fixos) do
			f.prompt.Enabled = f.sempre
			if f.abre then
				f.aberto, f.guarda = false, {}
				for _, g in ipairs(f.abre.grupos or {}) do Modelos.mover(f.modelo, g, 0, 0.2) end
			end
		end
	end
	return I
end

return Itens

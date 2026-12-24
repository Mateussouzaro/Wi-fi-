-- Esconderijos: guarda-roupas, armários de metal e debaixo das camas (Story: FACELESS-SISTEMAS). O servidor prende o personagem lá
-- dentro (raiz ancorada) e publica no Player o que o cliente precisa para a câmera; ele nunca vê quem está escondido, só acha revistando.
local E = { lista = {}, porId = {} }
local Shared = game:GetService("ReplicatedStorage").Shared
local Planta = require(Shared.Planta)
local Modelos = require(script.Parent.Modelos)
local Prompts = require(script.Parent.Prompts)
local PORTAS = { guarda_roupa = { "PortaE", "PortaD" }, guarda_roupa_fundo = { "PortaE", "PortaD" }, armario_metal = { "Porta" }, geladeira_industrial = { "Porta" } }

local OBJETO = { geladeira_industrial = "geladeira", mesa_banquete = "mesa", mesa_exame = "mesa" } -- nome no botão quando não é armário nem cama

--- registra um móvel da planta como esconderijo (item = { modelo, dado } de Hotel.esconde)
function E.registrar(item, pasta, aoUsar)
	local o = item.dado
	local g = Planta.esconderijo(o)
	if not g then return nil end
	local e = { id = o.amb .. "/" .. (o.id or o.chave .. #E.lista), sala = o.amb, tipo = g.tipo, modelo = item.modelo, portas = PORTAS[o.chave] or {}, ocupante = nil,
		fundo = o.vao, -- passagem secreta tapada pelo fundo deste móvel (Modules/Segredos)
		som = o.chave == "geladeira_industrial" and "geladeira_fecha" or g.tipo == "cama" and "pano" or "armario", somAbre = o.chave == "geladeira_industrial" and "geladeira_abre" or "armario",
		corpo = Vector3.new(g.x, g.y, g.z), entrada = Vector3.new(g.ex, g.ey, g.ez), frente = Vector3.new(g.fx, 0, g.fz).Unit, deita = Vector3.new(g.dx, 0, g.dz).Unit, olho = Vector3.new(g.ox, g.oy, g.oz) }
	e.ancora = Prompts.ancora(CFrame.new(e.entrada + Vector3.new(0, g.tipo == "cama" and 1.2 or 3, 0) - e.frente * 1.4), pasta, "Esconderijo")
	e.prompt = Prompts.criar(e.ancora, { acao = "esconder", objeto = OBJETO[o.chave] or g.tipo, segurar = 0.2, dist = 6.5, fn = function(plr) if aoUsar then aoUsar(plr, e.id) end end })
	table.insert(E.lista, e)
	E.porId[e.id] = e
	return e
end

--- corpo escondido: em pé olhando para fora, ou de bruços ao longo da cama (atravessado, os pés ficavam para fora do outro lado)
function E.cfDentro(e)
	if e.tipo == "cama" then return CFrame.fromMatrix(e.corpo, e.deita:Cross(Vector3.new(0, 1, 0)), e.deita, Vector3.new(0, 1, 0)) end
	return CFrame.lookAt(e.corpo, e.corpo + e.frente)
end
function E.cfFora(e)
	local p = e.entrada + Vector3.new(0, 3, 0)
	return CFrame.lookAt(p, p + e.frente)
end

local function raiz(plr) return plr.Character and plr.Character:FindFirstChild("HumanoidRootPart"), plr.Character end
local function publicar(plr, e)
	if typeof(plr) ~= "Instance" then return end
	plr:SetAttribute("EscObjeto", e and e.prompt:GetAttribute("Objeto") or nil)
	plr:SetAttribute("EscTipo", e and e.tipo or nil)
	plr:SetAttribute("EscFrente", e and e.frente or nil)
	plr:SetAttribute("EscOlho", e and e.olho or nil)
	plr:SetAttribute("EscFundo", e and e.fundo ~= nil or nil)
	plr:SetAttribute("Escondido", e and e.id or nil)
end
--- abre e fecha as portas do móvel (cliente anima); o que virou passagem não fecha mais
function E.portas(e, t, s)
	if e.desligado and t < 1 then return end
	for _, g in ipairs(e.portas) do Modelos.mover(e.modelo, g, t, s) end
end
--- deixa de ser esconderijo (sim) ou volta a ser: o guarda-roupa do porão com o fundo aberto é uma passagem
function E.desligar(e, sim)
	e.desligado = sim or nil
	e.prompt.Enabled = not sim and e.ocupante == nil
end

function E.entrar(e, plr)
	if e.ocupante or e.desligado then return false, "ocupado" end
	e.ocupante, e.prompt.Enabled = plr, false
	local r, ch = raiz(plr)
	if r then
		r.Anchored = true
		ch:PivotTo(E.cfDentro(e))
	end
	publicar(plr, e)
	return true
end

--- cf = onde a pessoa aparece (nil = na frente do móvel)
function E.sair(e, plr, cf)
	if e.ocupante ~= plr then return false end
	e.ocupante, e.prompt.Enabled = nil, not e.desligado
	local r, ch = raiz(plr)
	if r then
		ch:PivotTo(cf or E.cfFora(e))
		r.Anchored = false
	end
	publicar(plr, nil)
	return true
end

function E.de(plr)
	for _, e in ipairs(E.lista) do if e.ocupante == plr then return e end end
	return nil
end

--- esconderijos perto de pos no mesmo andar -> { { id, entrada } } por distância (para as buscas dele)
function E.perto(pos, raio)
	local t = {}
	for _, e in ipairs(E.lista) do
		local d = (e.entrada - pos).Magnitude
		if d <= raio and not e.desligado and math.abs(e.entrada.Y - pos.Y) < 6 then table.insert(t, { id = e.id, entrada = e.entrada, d = d }) end
	end
	table.sort(t, function(a, b) return a.d < b.d end)
	return t
end

function E._reiniciar() E.lista, E.porId = {}, {} end

return E

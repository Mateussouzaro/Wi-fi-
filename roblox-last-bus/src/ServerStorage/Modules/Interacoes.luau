-- Interacoes: tudo o que se usa com o botão de contexto (Story: LASTBUS-PARTIDA). O servidor guarda o que cada ponto faz; o cliente só
-- enxerga os atributos do ponto (etiqueta "Interagir") e pede "usar" / "solta". Tempo, distância e condição valem aqui.
local CS = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Relogio = require(script.Parent.Relogio)
local Profissoes = require(Shared.Profissoes)
local I = {}

local defs, proximo = {}, 0
local usando = {} -- [Player] = { def, desde, tempo, ultimo }
I.posicao = nil -- function(plr) -> Vector3 (Jogadores)
I.contexto = nil -- function(plr) -> { prof, solo, ferramenta, livre = bool, dentro = bool }
I.avisar = nil -- function(plr, texto)
I.relogio = Relogio.agora

--- Registra um ponto. onde = Attachment ou BasePart. def:
---   texto, sub, tempo (s), tarefa, raio, lugar = "dentro" | "fora" | nil, icone, tecla = 1 | 2 (segundo botão), prioridade
---   pode(plr) -> true | false, motivo     faz(plr)     passo(plr, dt) (enquanto segura; tempo = duração máxima)
function I.registra(onde, def)
	proximo = proximo + 1
	local id = tostring(proximo)
	def.id, def.onde = id, onde
	defs[id] = def
	onde:SetAttribute("Id", id)
	onde:SetAttribute("Texto", def.texto)
	onde:SetAttribute("Sub", def.sub)
	onde:SetAttribute("Tempo", def.tempo or 0)
	onde:SetAttribute("Tarefa", def.tarefa)
	onde:SetAttribute("Raio", def.raio or Config.ALCANCE)
	onde:SetAttribute("Lugar", def.lugar)
	onde:SetAttribute("Icone", def.icone)
	onde:SetAttribute("Prioridade", def.prioridade or 0)
	onde:SetAttribute("Tecla", def.tecla or 1)
	onde:SetAttribute("Ativo", def.ativo ~= false)
	CS:AddTag(onde, "Interagir")
	return def
end

--- Troca o que o ponto diz ou exige. m = { texto, sub, tempo, tarefa, icone }
function I.muda(def, m)
	for campo, nome in pairs({ texto = "Texto", sub = "Sub", tempo = "Tempo", tarefa = "Tarefa", icone = "Icone" }) do
		if m[campo] ~= nil and def[campo] ~= m[campo] then
			def[campo] = m[campo]
			if def.onde then def.onde:SetAttribute(nome, m[campo]) end
		end
	end
end
function I.texto(def, texto, sub) I.muda(def, { texto = texto, sub = sub }) end

function I.ativa(def, sim)
	if def.ativo == sim then return end
	def.ativo = sim
	if def.onde then def.onde:SetAttribute("Ativo", sim) end
end

function I.remove(def)
	if not def or defs[def.id] ~= def then return end
	defs[def.id] = nil
	if def.onde then CS:RemoveTag(def.onde, "Interagir") end
	for plr, u in pairs(usando) do
		if u.def == def then I.solta(plr) end
	end
end

function I.limpa()
	for _, d in pairs(defs) do d.removido = true end
	defs = {}
	for plr in pairs(usando) do I.solta(plr) end
end

function I.def(id) return defs[id] end

local function ponto(o)
	if o:IsA("Attachment") then return o.WorldPosition end
	return o.Position
end

--- Confere distância, lugar e condição. -> ok, motivo
local function confere(plr, def)
	if not def or def.ativo == false or not (def.onde and def.onde.Parent) then return false end
	local c = I.contexto(plr)
	if not c.livre then return false end
	if def.lugar == "dentro" and not c.dentro then return false end
	if def.lugar == "fora" and c.dentro then return false end
	local p = I.posicao(plr)
	if not p or (p - ponto(def.onde)).Magnitude > (def.raio or Config.ALCANCE) + Config.FOLGA then return false, "longe" end
	if def.pode then return def.pode(plr) end
	return true
end
I.confere = confere

--- Tempo de verdade para esta pessoa.
function I.tempo(plr, def)
	if (def.tempo or 0) <= 0 then return 0 end
	if def.passo then return def.tempo end
	local c = I.contexto(plr)
	return Profissoes.tempo(def.tempo, def.tarefa, c.prof, c.solo, c.ferramenta)
end

local function cumpre(plr, def)
	local ok, motivo = confere(plr, def)
	if ok then
		def.faz(plr)
	elseif motivo and motivo ~= "longe" and I.avisar then
		I.avisar(plr, motivo)
	end
	return ok
end

--- Pedido do cliente: começar a usar. Quem conta o tempo é o servidor (atributos Fazendo e FazTempo dizem ao cliente o que mostrar).
function I.usar(plr, id)
	local def = defs[id]
	local ok, motivo = confere(plr, def)
	if not ok then
		if motivo and motivo ~= "longe" and I.avisar then I.avisar(plr, motivo) end
		return false
	end
	if usando[plr] then I.solta(plr) end
	local t = I.tempo(plr, def)
	if t <= 0 then
		def.faz(plr)
		return true
	end
	local agora = I.relogio()
	usando[plr] = { def = def, desde = agora, tempo = t, ultimo = agora }
	plr:SetAttribute("FazTempo", math.floor(t * 100 + 0.5) / 100)
	plr:SetAttribute("Fazendo", def.tarefa or "usar")
	return true
end

function I.solta(plr)
	local u = usando[plr]
	if not u then return end
	usando[plr] = nil
	if plr.Parent then plr:SetAttribute("Fazendo", nil) end
end

--- 10 vezes por segundo: termina o que completou o tempo, roda as ações contínuas e solta quem se afastou.
function I.passo()
	local agora = I.relogio()
	for plr, u in pairs(usando) do
		if not plr.Parent then
			usando[plr] = nil
		elseif not confere(plr, u.def) then
			I.solta(plr)
		elseif u.def.passo then
			local dt = agora - u.ultimo
			u.ultimo = agora
			if u.def.passo(plr, dt) == false or agora - u.desde > u.tempo then I.solta(plr) end
		elseif agora - u.desde >= u.tempo then
			I.solta(plr)
			cumpre(plr, u.def)
		end
	end
end

function I.usandoAgora(plr) return usando[plr] and usando[plr].def or nil end

return I

-- Salas: os elevadores do lobby, máquina de estados PURA (Story: FACELESS-SISTEMAS). Modules/Lobby executa os eventos que ela devolve
-- (teleportar) e conta o resultado (falhou / saiu do servidor).
--   ABERTA (vazia) -> CONTANDO (>= 1 jogador; Config.SALAS.CONTAGEM s; quem entra ou muda uma escolha garante pelo menos ENTROU s;
--   cheia = no máximo CHEIA s; "descer já" = JA s) -> TELEPORTANDO (travada: ninguém entra nem sai pelo botão) -> ABERTA quando todos
--   saíram do servidor, ou CONTANDO de novo (REPETIR s) se a viagem falhou ou a trava venceu (TRAVA s) com gente ainda aqui.
-- Quem chegou primeiro é o líder: escolhe capítulo, dificuldade e "só amigos". Saiu, o próximo da fila lidera. Vazia, volta ao padrão.
local Salas = {}

--- o que pode ser escolhido: { padrao (dificuldade), dificuldades = { nome = ... }, aberto = fn(capítulo) }
function Salas.regras(Config, Capitulos) return { padrao = Config.DIFICULDADE_PADRAO, dificuldades = Config.DIFICULDADES, aberto = Capitulos.aberto } end

local function padrao(s)
	s.cap, s.dif, s.amigos = 1, s.regras.padrao, false
end
function Salas.nova(id, regras)
	local s = { id = id, regras = regras, ids = {}, estado = "ABERTA", fim = nil, trava = nil, falhas = 0, viagens = 0 }
	padrao(s)
	return s
end

function Salas.n(s) return #s.ids end
function Salas.tem(s, uid) return table.find(s.ids, uid) ~= nil end
function Salas.cheia(s, cfg) return #s.ids >= cfg.MAX end
--- UserId de quem escolhe, ou nil
function Salas.lider(s) return s.ids[1] end

--- entra na sala -> ok, motivo ("ja" | "cheia" | "travada" | "so_amigos"). amigo = é amigo do líder (só importa em sala só de amigos)
function Salas.entrar(s, uid, agora, cfg, amigo)
	if Salas.tem(s, uid) then return false, "ja" end
	if s.estado == "TELEPORTANDO" then return false, "travada" end
	if #s.ids >= cfg.MAX then return false, "cheia" end
	if s.amigos and #s.ids > 0 and amigo ~= true then return false, "so_amigos" end
	table.insert(s.ids, uid)
	if s.estado == "ABERTA" then
		s.estado, s.fim = "CONTANDO", agora + cfg.CONTAGEM
	else
		s.fim = math.max(s.fim, agora + cfg.ENTROU)
	end
	if #s.ids >= cfg.MAX then s.fim = math.min(s.fim, agora + cfg.CHEIA) end
	return true
end

--- sai da sala. forcado = o servidor tira (saiu do jogo / foi teleportado); o botão Sair não tira de sala travada
function Salas.sair(s, uid, forcado)
	local i = table.find(s.ids, uid)
	if not i then return false, "fora" end
	if s.estado == "TELEPORTANDO" and not forcado then return false, "travada" end
	table.remove(s.ids, i)
	if #s.ids == 0 then
		if s.estado == "CONTANDO" then s.estado, s.fim = "ABERTA", nil end
		padrao(s)
	end
	return true
end

--- escolha do líder: campo = "cap" | "dif" | "amigos" -> ok, motivo ("lider" | "travada" | "fechado" | "invalido")
function Salas.mudar(s, uid, campo, v, agora, cfg)
	if Salas.lider(s) ~= uid then return false, "lider" end
	if s.estado ~= "CONTANDO" then return false, "travada" end
	if campo == "cap" then
		if not s.regras.aberto(v) then return false, "fechado" end
	elseif campo == "dif" then
		if type(v) ~= "string" or not s.regras.dificuldades[v] then return false, "invalido" end
	elseif campo == "amigos" then
		if type(v) ~= "boolean" then return false, "invalido" end
	else
		return false, "invalido"
	end
	if s[campo] ~= v then
		s[campo] = v
		if #s.ids < cfg.MAX then s.fim = math.max(s.fim, agora + cfg.ENTROU) end
	end
	return true
end

--- o líder manda descer já
function Salas.apressar(s, uid, agora, cfg)
	if Salas.lider(s) ~= uid then return false, "lider" end
	if s.estado ~= "CONTANDO" then return false, "travada" end
	s.fim = math.min(s.fim, agora + cfg.JA)
	return true
end

--- a viagem falhou: os que ainda estão no servidor voltam à sala e a contagem recomeça curta
function Salas.falhou(s, agora, cfg)
	if s.estado ~= "TELEPORTANDO" then return false end
	s.falhas = s.falhas + 1
	s.trava = nil
	if #s.ids == 0 then
		s.estado, s.fim = "ABERTA", nil
	else
		s.estado, s.fim = "CONTANDO", agora + cfg.REPETIR
	end
	return true
end

--- avança o relógio -> eventos { tipo = "teleportar", ids, sala } | { tipo = "liberou" } | { tipo = "falhou", ids }
function Salas.passo(s, agora, cfg)
	local ev = {}
	if s.estado == "CONTANDO" then
		if #s.ids == 0 then
			s.estado, s.fim = "ABERTA", nil
		elseif #s.ids >= cfg.MIN and agora >= s.fim then
			s.estado, s.trava, s.fim = "TELEPORTANDO", agora + cfg.TRAVA, nil
			s.viagens = s.viagens + 1
			table.insert(ev, { tipo = "teleportar", ids = table.clone(s.ids), sala = s.id })
		end
	elseif s.estado == "TELEPORTANDO" then
		if #s.ids == 0 then
			s.estado, s.trava = "ABERTA", nil
			table.insert(ev, { tipo = "liberou" })
		elseif agora >= s.trava then
			local ids = table.clone(s.ids)
			Salas.falhou(s, agora, cfg)
			table.insert(ev, { tipo = "falhou", ids = ids })
		end
	end
	return ev
end

--- o que todos podem ver (vira atributos em ReplicatedStorage.Elevadores): placa em cima da porta e painel de quem está dentro
function Salas.resumo(s, cfg)
	local ids = {}
	for i, uid in ipairs(s.ids) do ids[i] = string.format("%.0f", uid) end
	return { Estado = s.estado, N = #s.ids, Max = cfg.MAX, Fim = s.fim or 0, Cap = s.cap, Dif = s.dif, Amigos = s.amigos, Lider = s.ids[1] or 0, Ids = table.concat(ids, ",") }
end

--- dados da viagem (vão no TeleportOptions:SetTeleportData e o servidor da partida lê em GetJoinData)
function Salas.dados(s, ids) return { v = 1, sala = s.id, jogadores = table.clone(ids or s.ids), cap = s.cap, dif = s.dif } end

--- valida o que chegou na partida (GetJoinData().TeleportData): até max UserIds inteiros, capítulo aberto e dificuldade que existe; ou nil
function Salas.lerDados(d, max, regras)
	if type(d) ~= "table" or type(d.jogadores) ~= "table" then return nil end
	local ids = {}
	for i, v in ipairs(d.jogadores) do
		if i > max or type(v) ~= "number" or v ~= math.floor(v) then return nil end
		table.insert(ids, v)
	end
	if #ids == 0 then return nil end
	return { sala = type(d.sala) == "number" and d.sala or 0, jogadores = ids, cap = regras.aberto(d.cap) and d.cap or 1,
		dif = type(d.dif) == "string" and regras.dificuldades[d.dif] and d.dif or regras.padrao }
end

return Salas

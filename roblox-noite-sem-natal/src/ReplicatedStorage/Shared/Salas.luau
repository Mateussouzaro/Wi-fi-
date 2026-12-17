-- NOITE SEM NATAL: salas do lobby (os ônibus), máquina de estados PURA (Story: NOITE-LOBBY). Modules/Lobby executa os
-- eventos que ela devolve (teleportar) e devolve o resultado (falhou / saiu do servidor).
--   ABERTA (vazia) -> CONTANDO (>= 1 jogador; Config.SALAS.CONTAGEM s; quem entra estende para pelo menos ENTROU s;
--   cheia = no máximo CHEIA s) -> TELEPORTANDO (travada: ninguém entra nem sai pelo botão) -> ABERTA quando todos saíram
--   do servidor, ou CONTANDO de novo (REPETIR s) se a viagem falhou ou a trava venceu (TRAVA s) com gente ainda aqui.
local Salas = {}

function Salas.nova(id) return { id = id, ids = {}, estado = "ABERTA", fim = nil, trava = nil, falhas = 0, viagens = 0 } end

function Salas.n(s) return #s.ids end
function Salas.tem(s, uid) return table.find(s.ids, uid) ~= nil end
function Salas.cheia(s, cfg) return #s.ids >= cfg.MAX end

--- entra na sala -> ok, motivo ("ja" | "cheia" | "travada")
function Salas.entrar(s, uid, agora, cfg)
	if Salas.tem(s, uid) then return false, "ja" end
	if s.estado == "TELEPORTANDO" then return false, "travada" end
	if #s.ids >= cfg.MAX then return false, "cheia" end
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
	if #s.ids == 0 and s.estado == "CONTANDO" then s.estado, s.fim = "ABERTA", nil end
	return true
end

--- a viagem falhou: os que ainda estão no servidor voltam à sala e a contagem recomeça curta
function Salas.falhou(s, agora, cfg)
	if s.estado ~= "TELEPORTANDO" then return false end
	s.falhas += 1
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
			s.viagens += 1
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

--- resumo para a placa e para o HUD dos membros
function Salas.resumo(s, cfg)
	return { sala = s.id, estado = s.estado, ids = table.clone(s.ids), n = #s.ids, max = cfg.MAX, fim = s.fim }
end

--- dados da viagem (vão no TeleportOptions:SetTeleportData e o servidor da partida lê em GetJoinData)
function Salas.dados(s, ids) return { sala = s.id, jogadores = table.clone(ids or s.ids), v = 1 } end

--- valida o que chegou na partida (GetJoinData().TeleportData): lista de até max UserIds inteiros, ou nil
function Salas.lerDados(d, max)
	if type(d) ~= "table" or type(d.jogadores) ~= "table" then return nil end
	local ids = {}
	for i, v in ipairs(d.jogadores) do
		if i > max or type(v) ~= "number" or v ~= math.floor(v) then return nil end
		table.insert(ids, v)
	end
	if #ids == 0 then return nil end
	return { sala = type(d.sala) == "number" and d.sala or 0, jogadores = ids }
end

return Salas

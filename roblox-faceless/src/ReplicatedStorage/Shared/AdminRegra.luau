-- AdminRegra: quem é admin e quem pode levar um susto agora, PURO (Story: FACELESS-ADMIN). O servidor decide com isto (Modules/Admin); a tela do
-- admin só usa para mostrar quanto falta.
local A = {}

--- este UserId está na lista de admins?
function A.eh(id, ids)
	for _, x in ipairs(ids or {}) do if x == id then return true end end
	return false
end

--- memória das esperas: hora do último susto de cada pessoa e de cada admin
function A.nova() return { alvo = {}, admin = {} } end

--- segundos até esta pessoa poder levar outro susto (0 = já pode)
function A.falta(m, id, agora, C) return math.max(0, (m.alvo[id] or -math.huge) + C.ALVO - agora) end

--- pedido = UserId | "todos" (todos menos quem pediu); presentes = UserIds deste servidor
--- -> lista de quem leva | nil, "admin" (não é) | "espera" | "ninguem"
function A.pedir(m, quem, pedido, presentes, agora, C)
	if not A.eh(quem, C.IDS) then return nil, "admin" end
	if agora - (m.admin[quem] or -math.huge) < C.ESPERA then return nil, "espera" end
	local levam, espera = {}, false
	for _, id in ipairs(presentes) do
		if pedido == id or (pedido == "todos" and id ~= quem) then
			if A.falta(m, id, agora, C) > 0 then espera = true else table.insert(levam, id) end
		end
	end
	if #levam == 0 then return nil, espera and "espera" or "ninguem" end
	m.admin[quem] = agora
	for _, id in ipairs(levam) do m.alvo[id] = agora end
	return levam
end

--- não chegou a levar: pode ser já de novo
function A.desfazer(m, id) m.alvo[id] = nil end
--- saiu do servidor
function A.sair(m, id) m.alvo[id], m.admin[id] = nil, nil end

return A

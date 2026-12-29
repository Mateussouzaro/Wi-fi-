-- MegafoneRegra: o megafone de graça, PURO (Story: FACELESS-MEGAFONE). Quem pode erguer, as esperas de cada frase, quando ELE responde imitando e
-- por que o microfone não está funcionando. O servidor decide com isto (Modules/Megafone); o aparelho usa para mostrar o motivo e quanto falta.
local R = {}

R.VOZ_MAX = 100 -- o Roblox só liga a voz em lugares de até 100 pessoas por servidor

--- memória das esperas deste servidor
function R.nova() return { fala = {}, sirene = {}, ouviu = {}, imita = -math.huge } end
--- saiu do servidor
function R.sair(m, id) m.fala[id], m.sirene[id], m.ouviu[id] = nil, nil, nil end

--- dá para ficar com ele erguido agora? s = { modo, fase, estado, duto }: no saguão sempre; na partida, só de pé, fora de esconderijo e de duto
function R.pode(s)
	if s.modo == "LOBBY" then return true end
	return s.fase == "JOGANDO" and s.estado == "vivo" and not s.duto
end

--- segundos até esta pessoa poder soltar esta frase (0 = já)
function R.falta(m, id, frase, agora, C)
	local f = (m.fala[id] or -math.huge) + C.ESPERA.FRASE - agora
	if frase == "sirene" then f = math.max(f, (m.sirene[id] or -math.huge) + C.ESPERA.SIRENE - agora) end
	return math.max(0, f)
end
--- pedido de frase -> true (e a espera começa) | false, "desconhecida" | "espera", segundos que faltam
function R.pedir(m, id, frase, agora, C)
	if type(frase) ~= "string" or C.RAIO[frase] == nil then return false, "desconhecida", 0 end
	local falta = R.falta(m, id, frase, agora, C)
	if falta > 0 then return false, "espera", falta end
	m.fala[id] = agora
	if frase == "sirene" then m.fala[id], m.sirene[id] = agora + C.ESPERA.DEPOIS, agora end
	return true
end

--- ELE repete esta frase de onde está? d = distância até quem falou, sorte = 0 a 1; nunca a sirene, nem duas vezes seguidas
function R.imita(m, frase, d, agora, sorte, C)
	local I = C.IMITA
	if frase == "sirene" or agora - m.imita < I.ESPERA or d < I.DIST[1] or d > I.DIST[2] or sorte >= I.CHANCE then return false end
	m.imita = agora
	return true
end
--- vale avisar "ele ouviu você"? no máximo um aviso a cada C.OUVIU segundos por pessoa
function R.ouviu(m, id, agora, C)
	if agora - (m.ouviu[id] or -math.huge) < C.OUVIU then return false end
	m.ouviu[id] = agora
	return true
end

--- como está o meu microfone: e = { maximo (pessoas por servidor), entrada (o Roblox criou o microfone), ativo, mudo, conta (true | false | nil = ainda não sei) }
--- -> "ligado" | "mudo" (desligado no botão do jogo) | "fechado" (desligado no botão do Roblox, no topo da tela) | "servidor" | "conta" | "espera"
function R.microfone(e)
	if e.entrada then return not e.ativo and "fechado" or e.mudo and "mudo" or "ligado" end
	if e.maximo > R.VOZ_MAX then return "servidor" end
	return e.conta == false and "conta" or "espera"
end

return R

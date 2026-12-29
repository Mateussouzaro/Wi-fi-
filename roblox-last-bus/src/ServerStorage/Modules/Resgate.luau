-- Resgate: ninguém fica para trás (Story: LASTBUS-RESGATE). Caiu: os amigos levantam ali mesmo ou carregam até o ônibus. O vento levou:
-- alguns segundos no rádio e a pessoa reaparece num ponto sinalizado à frente; o ônibus para ali e ela embarca. Sem ponto à frente,
-- quem espera é a equipe do abrigo, no portão. O jogo nunca para por causa de uma pessoa parada.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Relogio = require(script.Parent.Relogio)
local Rota = require(Shared.Rota)
local Viagem = require(Shared.Viagem)
local maiusculo = require(Shared.Textos).maiusculo
local Onibus = require(script.Parent.Onibus)
local J = require(script.Parent.Jogadores)
local Interacoes = require(script.Parent.Interacoes)
local X, V, XP = {}, Config.VIDA, Config.XP

X.evento = nil -- function(plr ou nil, tabela)
X.ganha = nil -- function(j, xp)
X.sTornado = function() return -1e9 end
X.aberto = function() return true end -- a partida está valendo?

--- Pontos de resgate da rota: { s, lado, CFrame }
local function pontos()
	if X.lista then return X.lista end
	X.lista = {}
	for _, p in ipairs(Rota.pontosCom("sinal_resgate.Espera")) do
		local s, lado = Rota.onde(p[2], p[4])
		table.insert(X.lista, { s = s, lado = lado, f = select(2, Rota.forquilha(s)), cf = CFrame.new(p[2], p[3], p[4]) * CFrame.Angles(0, math.rad(p[5]), 0) })
	end
	table.sort(X.lista, function(a, b) return a.s < b.s end)
	return X.lista
end
X.pontos = pontos

--- Próximo ponto à frente do ônibus e longe do Devorador. lado = braço em que ele já está ("T" = ainda não escolheu: só servem os da pista
--- única). nil = nenhum (espera no portão do abrigo)
function X.proximo(sOnibus, lado, sTornado)
	local _, f = Rota.forquilha(sOnibus)
	for _, p in ipairs(pontos()) do
		if p.s > sOnibus + 220 and p.s > sTornado + 450 and p.s < Viagem.fim() and (p.lado == "T" or p.f == f and p.lado == lado) then return p end
	end
	return nil
end

--- Botões "levantar" e "carregar" em cima de quem caiu.
function X.caiu(j)
	local _, _, hrp = J.corpo(j)
	if not hrp then return end
	X.limpa(j)
	local nome = j.plr.DisplayName
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Name, b.Name = "Levantar", "Carregar"
	a.Parent, b.Parent = hrp, hrp
	local d1 = Interacoes.registra(a, { texto = "LEVANTAR " .. maiusculo(nome), sub = "Segure até o fim", tempo = 4.5, tarefa = "levantar", icone = "ajuda", prioridade = 8,
		pode = function(plr) return j.caido and plr ~= j.plr and j.levadoPor == nil end,
		faz = function(plr)
			local q = J.de(plr)
			local vida = V.LEVANTA_VIDA + (q.prof == "medico" and 40 or 0)
			if J.tem(q, "atadura") and J.gasta(q, "atadura") then vida = vida + 25 end
			if J.levanta(j, vida) then
				J.marca(q, "resgates")
				if X.ganha then X.ganha(q, XP.RESGATE) end
			end
		end })
	local d2 = Interacoes.registra(b, { texto = "CARREGAR " .. maiusculo(nome), sub = "Leve até o ônibus", tempo = 0.8, tarefa = "levantar", icone = "forca", tecla = 2, prioridade = 8, lugar = "fora",
		pode = function(plr) return j.caido and plr ~= j.plr and not j.bp and j.levadoPor == nil and J.de(plr).mao == nil, "SOLTE O QUE ESTÁ NAS MÃOS" end,
		faz = function(plr)
			local q = J.de(plr)
			if J.carrega(q, j) then q.carregou = j end
		end })
	j.socorro = { a, b, d1, d2 }
end

function X.limpa(j)
	if not j.socorro then return end
	Interacoes.remove(j.socorro[3])
	Interacoes.remove(j.socorro[4])
	j.socorro[1]:Destroy()
	j.socorro[2]:Destroy()
	j.socorro = nil
end

--- Entrou no ônibus: se era alguém num ponto de resgate, todo mundo a bordo ganha.
function X.embarcou(j, eraResgate)
	if not eraResgate then return end
	for _, q in ipairs(J.todos()) do
		if q ~= j and q.bp then
			J.marca(q, "resgates")
			if X.ganha then X.ganha(q, XP.RESGATE) end
		end
	end
	if X.evento then X.evento(nil, { t = "resgatado", quem = j.plr.DisplayName }) end
end

--- 5 vezes por segundo. agora = Relogio.agora()
function X.passo(agora)
	if not X.aberto() then return end
	local e = Onibus.e
	local sT = X.sTornado()
	for _, j in ipairs(J.todos()) do
		if j.caido then
			local passou = agora - (j.caidoEm or agora)
			if J.solo and j.segundoFolego and passou >= V.CAIDO_SOLO then
				j.segundoFolego = false
				J.levanta(j, V.LEVANTA_VIDA)
				if X.evento then X.evento(j.plr, { t = "aviso", texto = "VOCÊ LEVANTOU NO GRITO. NÃO TEM OUTRA!" }) end
			elseif not j.bp and not j.levadoPor and passou >= V.CAIDO_SEGUNDOS then
				J.leva(j)
			end
		elseif j.perdido then
			if agora - (j.perdidoEm or agora) >= Config.RESGATE.ESPERA then
				local p = X.proximo(e.s, Onibus.braco(), sT)
				if p then
					if J.poeResgate(j, p.cf) then
						j.pontoResgate = p
						if X.evento then X.evento(nil, { t = "resgate", quem = j.plr.DisplayName, uid = j.plr.UserId, s = math.floor(p.s) }) end
					end
				elseif not j.noAbrigo then
					j.noAbrigo = true
					if X.evento then X.evento(nil, { t = "resgateAbrigo", quem = j.plr.DisplayName }) end
				end
			end
		elseif j.resgate and not j.bp and j.pontoResgate then
			-- o ônibus passou direto ou a tempestade chegou: volta para o rádio
			local p = j.pontoResgate
			if p.lado ~= "T" and p.lado ~= Onibus.braco() and e.s < p.s - 260 then -- o grupo pegou o outro braço da estrada: o sinal é do lado de lá
				local q = X.proximo(e.s, Onibus.braco(), sT)
				if q and J.poeResgate(j, q.cf) then
					j.pontoResgate = q
					p = q
				end
			end
			if p.s < sT + Config.TORNADO.RAIO_NUCLEO + 40 or e.s > p.s + 420 then
				j.resgate = false
				j.pontoResgate = nil
				J.leva(j)
			end
		end
		if j.caido == false and j.socorro then X.limpa(j) end
	end
end

--- Alguém consegue continuar? (de pé dentro ou fora do ônibus, ou esperando num ponto sinalizado com gente de pé a bordo)
function X.sobrou()
	local dePe, total = 0, 0
	for _, j in ipairs(J.todos()) do
		total = total + 1
		if not j.caido and not j.perdido and not j.resgate then dePe = dePe + 1 end
		if J.solo and j.caido and j.segundoFolego then dePe = dePe + 1 end
	end
	return dePe > 0 or total == 0, dePe, total
end

return X

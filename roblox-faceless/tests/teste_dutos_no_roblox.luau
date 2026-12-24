-- Smoke real da ventilação (Story: FACELESS-SISTEMAS), rodado por tools/testar_no_roblox.py numa sessão própria: ele pela boca, de uma sala a outra
-- e atrás de alguém, com PathfindingService, grades e raios do motor. Quem foge usa a conta do próprio servidor (Shared/Dutos.saida).
local Config = require(Shared.Config)
local Planta, Dutos = require(Shared.Planta), require(Shared.Dutos)
local C, Du = Config.MONSTRO, Planta.montar().dutos
local H, T, M, J, P, Po, Ra, A
local LONGE = Vector3.new(-45, 3, 28) -- escritório do térreo: ninguém vê ninguém
local function at(k) return M.modelo:GetAttribute(k) end
local function dist(a, b) return (a - b).Magnitude end
local function esta(s, ...) return string.format(s, ...) .. " | " .. tostring(M.ia.estado) .. " " .. string.format("%.0f,%.0f,%.0f", M.pos.X, M.pos.Y, M.pos.Z) end
--- ele em pos, olhando para alvo, acordado e calmo; a pessoa 1 pode ser ferida
local function por(pos, alvo)
	M.reiniciar()
	M.dificuldade(Config.DIFICULDADES.insone)
	M.pos = pos
	M.yaw = math.atan2(pos.X - alvo.X, pos.Z - alvo.Z)
	M.acordar()
	J.sons = {}
	T:Invoke("protegido", 1, -1)
	P.r.jogadores[1].vida = 100
end
local function pessoa(pos) T:Invoke("mover", 1, pos) end
--- meio do corpo de quem está no duto; s negativo é a sala, diante da boca
local function noDuto(id, s)
	local x, y, z, dx, dz = Dutos.ponto(Du.porId[id], math.max(s, 0))
	return Vector3.new(x + dx * math.min(s, 0), y + 3, z + dz * math.min(s, 0))
end
local function sala(p) return Planta.sala(p.X, p.Y + 0.5, p.Z) end

parte("servidor", function()
	Config.RODADA.INTRO = 2
	H = require(Mods.Boot).iniciar({ teste = true, modo = "DEV" })
	T = SS:WaitForChild("TesteFaceless", 5)
	T:Invoke("falso", 1, Vector3.new(0, 3, 44))
	T:Invoke("falso", 2, Vector3.new(3, 3, 44))
	M, J, P, Po, A = H.ctx.monstro, H.ctx.Jogadores, H.ctx.partida, H.ctx.Portas, H.ctx.falsos[1]
	Ra = M.rastro
	check("a partida começa", #H.diagnosticar().erros == 0 and ate(14, function() return T:Invoke("resumo").rodada.fase == "JOGANDO" end), T:Invoke("resumo").rodada.fase)
	H.ctx.assombro.inicio = math.huge
	corpoR15(A)
	T:Invoke("protegido", 2, 900)
	T:Invoke("mover", 2, Vector3.new(-45, 3, 25))
	for _, t in ipairs({ "chave", "energia", "fusiveis" }) do T:Invoke("destrancar", t) end
	for _, c in ipairs({ "andar", "terreo", "subsolo" }) do H.ctx.Luzes.ligar(c, true) end
end)

parte("boca", function() -- o duto não é lugar seguro nem beco: o braço pela boca, e ele de rastro de uma sala a outra
	pessoa(LONGE)
	por(Vector3.new(-45, 0, -40), Vector3.new(-60, 0, -40))
	local longe = {}
	for id, b in pairs(Ra.bocas) do
		local pts, lado = H.ctx.caminho(M.pos, b.frente)
		if not pts or lado then table.insert(longe, id) end
	end
	check("ele chega diante de cada boca", #longe == 0, table.concat(longe, ", "))
	-- alguém se arrasta perto da boca: ele ouve a chapa, arranca a grade, ajoelha-se e enfia o braço
	pessoa(noDuto("duto_cozinha", 4))
	T:Invoke("acao", 1, "agachar", true)
	por(Vector3.new(-45, 0, -30), Vector3.new(-60, 0, -30))
	local bracos = M.diag.bracos
	check("ouve a chapa e enfia o braço pela boca", ate(16, function()
		if not (M.ia.duto and M.ia.duto.fase == "boca") then J.ruido(noDuto("duto_cozinha", 4), 60, "duto", 0.3) end
		return at("Rastro") == true and at("Acao") == "boca"
	end) and Po.porId.duto_cozinha.aberta and dist(M.pos, noDuto("duto_cozinha", 0)) < 5, esta(""))
	check("pega quem ficou ao alcance dele", ate(5, function() return P.r.jogadores[1].vida < 100 end) and M.diag.bracos > bracos, P.r.jogadores[1].vida)
	-- a ronda atravessa a ventilação
	T:Invoke("acao", 1, "agachar", false)
	pessoa(LONGE)
	por(Vector3.new(-45, 0, -40), Vector3.new(-60, 0, -40))
	T:Invoke("protegido", 1, 200)
	M.rondar("duto_cozinha_atravessa")
	check("na ronda, entra de rastro pela cozinha", ate(25, function() return Ra.em ~= nil and Ra.em.s > 3 end) and at("Rastro") == true and at("Acao") == "duto", esta(""))
	local torto, empina = 0, 0
	local saiu = ate(50, function()
		if Ra.em and Ra.em.s > 1 then
			torto = math.max(torto, (select(3, Dutos.onde(Du, M.pos.X, M.pos.Y, M.pos.Z))))
			empina = math.max(empina, math.abs(at("Inclina")))
		end
		return M.ia.estado ~= "DUTO"
	end)
	local s = Planta.sala(M.pos.X, M.pos.Y + 0.5, M.pos.Z)
	check("segue a chapa até outra boca e se levanta noutra sala", saiu and torto < 0.3 and s ~= nil and not s.duto and s.id ~= "cozinha" and at("Rastro") == false, esta("%s, %.2f fora do eixo, %d graus", s and s.id or "?", torto, empina))
end)

parte("perseguicao", function() -- ele entra pela outra ponta e vem de rastro; quem foge para onde a conta diz sai ilesa, e a vista dele nunca passa pela chapa
	local V = { foge = Config.JOGADOR.AGACHADO, segue = C.VEL.DUTO, pega = C.DUTO.PEGA, abre = Config.DUTO.GRADE_DENTRO + Config.DUTO.GRADE_S }
	for _, caso in ipairs({ { "duto_cozinha", 30, Vector3.new(-45, 0, -40) }, { "duto_seguranca", 25, Vector3.new(-20, -14, -40) } }) do
		for _, id in ipairs({ "duto_cozinha", "duto_lavanderia", "duto_seguranca", "duto_no" }) do if Po.porId[id].aberta then Po.fechar(Po.porId[id], nil, 0.1) end end
		local r, s = Du.porId[caso[1]], caso[2]
		T:Invoke("acao", 1, "agachar", true)
		pessoa(noDuto(r.id, s))
		por(caso[3], caso[3] + Vector3.new(1, 0, 0))
		J.ruido(noDuto(r.id, s), 500, "duto", 0.6)
		local menor, entrou, de, saiu, puxa, som = math.huge, nil, nil, nil, 0, 0
		local antes = os.clock()
		local fim = ate(110, function()
			local agora = os.clock()
			local dt = agora - antes
			antes = agora
			if saiu then return M.ia.estado ~= "DUTO" end
			if Ra.em and M.ia.duto and M.ia.duto.fase == "dentro" and Ra.em.s > -1 then
				if not entrou then
					entrou = Ra.em.r.id
					de = Dutos.saida(Du, r, s, Ra.em.r, Ra.em.s, V, H.ctx.dutos.passa)
				end
				if de then -- foge: engatinha até a boca, tira a grade e sai
					local boca = Po.porId[de]
					if r.id == de and s < 1.2 and not boca.aberta then
						puxa += dt
						if puxa >= Config.DUTO.GRADE_DENTRO then Po.abrir(boca, A, Config.DUTO.GRADE_S) puxa = -Config.DUTO.GRADE_S end
					elseif puxa < 0 then
						puxa = math.min(0, puxa + dt)
					elseif r.id == de and s <= 0.05 then
						saiu = de
						T:Invoke("protegido", 1, 200)
						pessoa(LONGE)
						return false
					else
						r, s = Dutos.andar(r, s, Du.porId[de], 0, V.foge * dt)
					end
				end
				menor = math.min(menor, Dutos.distancia(r, s, Ra.em.r, math.max(Ra.em.s, 0)))
			end
			pessoa(noDuto(r.id, s))
			som -= dt
			if som <= 0 then
				som = 0.4
				J.ruido(noDuto(r.id, s), C.AUDICAO.DUTO, "duto", 0.4)
			end
			return false
		end)
		check("de " .. caso[1] .. " " .. caso[2] .. ": ele entra por outra ponta e quem foge sai ilesa", entrou ~= nil and saiu ~= nil and entrou ~= saiu and menor > C.DUTO.PEGA and P.r.jogadores[1].vida == 100,
			esta("entrou por %s, saiu por %s, a %.1f studs no mais perto, vida %s", tostring(entrou), tostring(saiu), menor, tostring(P.r.jogadores[1].vida)))
		local onde = sala(M.pos)
		check("e ele se levanta do lado de fora", fim and at("Rastro") == false and onde ~= nil and not onde.duto, esta("%s", onde and onde.id or "?"))
	end
	-- com uma boca só que se abre, ele nunca entra: enfia o braço e desiste
	Po.porId.duto_no.trancada, Po.porId.duto_lavanderia.trancada = true, true
	T:Invoke("acao", 1, "agachar", true)
	pessoa(noDuto("duto_seguranca", 40))
	por(Vector3.new(42, 0, 8), Vector3.new(50, 0, 5))
	local dutos, bracos = M.diag.dutos, M.diag.bracos
	local entrou = ate(16, function()
		J.ruido(noDuto("duto_seguranca", 40), 500, "duto", 0.3)
		return Ra.em ~= nil and Ra.em.s > 1
	end)
	check("sem outra saída para a pessoa, ele não entra: só o braço", not entrou and M.diag.dutos == dutos and M.diag.bracos > bracos and P.r.jogadores[1].vida == 100, esta("%d braços", M.diag.bracos - bracos))
	Po.porId.duto_no.trancada, Po.porId.duto_lavanderia.trancada = false, false
end)

parte("fim", function()
	R.diagMonstro = {} -- cópia: o laço dele continua a escrever em M.diag
	for k, v in pairs(M.diag) do if k ~= "estados" then R.diagMonstro[k] = v end end
	local d = H.diagnosticar()
	for _, e in ipairs(d.erros) do table.insert(R.erros, e) end
	check("nenhum erro nos laços", #d.erros == 0 and (M.diag.erros or 0) == 0, d.erros[1])
	local u = M.ultimaFalha
	check("toda rota que ele pediu existe", M.diag.falhas == 0 and M.diag.caminhos >= 4, M.diag.caminhos .. " rotas" .. (u and " falhou de " .. tostring(u.de) .. " para " .. tostring(u.para) or ""))
	quieto("nenhum erro nem aviso do motor")
end)

return concluir(14)

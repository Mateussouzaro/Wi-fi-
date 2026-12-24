-- Smoke real dos truques dele (Story: FACELESS-SISTEMAS), rodado por tools/testar_no_roblox.py numa sessão própria: cada item da lista de IA
-- acontece no hotel montado pelo Roblox, com PathfindingService e raios de verdade, e deixa o seu contador em Monstro.diag.
local Config = require(Shared.Config)
local IA, Fresta = require(Shared.MonstroIA), require(Shared.Fresta)
local C = Config.MONSTRO
local H, T, M, J, P, L, A, arm
local LONGE = Vector3.new(-45, 3, 28) -- escritório do térreo: ninguém vê ninguém
local function agora() return H.ctx.agora() end
local function at(k) return M.modelo:GetAttribute(k) end
local function estado(s, e) return ate(s, function() return M.ia.estado == e end) end
local function folha(id) return H.ctx.Portas.porId[id].modelo:GetAttribute("Folha") end
local function dist(a, b) return (a - b).Magnitude end
local function esta(s, ...) return string.format(s, ...) .. " | " .. tostring(M.ia.estado) .. " " .. string.format("%.0f,%.0f,%.0f", M.pos.X, M.pos.Y, M.pos.Z) end
--- ele em pos, olhando para alvo, acordado e calmo; a pessoa 1 pode ser ferida
local function por(pos, alvo)
	M.reiniciar()
	M.dificuldade(Config.DIFICULDADES.insone)
	M.pos = pos
	local d = alvo - pos
	M.yaw = math.atan2(-d.X, -d.Z)
	M.acordar()
	J.sons = {}
	T:Invoke("protegido", 1, -1)
	P.r.jogadores[1].vida = 100
end
local function pessoa(pos, olhar)
	T:Invoke("mover", 1, pos)
	if olhar then J.olhar(A, olhar) end
end

parte("servidor", function()
	-- tempos curtos só aqui; as chances viram certeza para cada truque acontecer quando é pedido
	Config.RODADA.INTRO, C.FINGIR.CHANCE, C.FINGIR.DURACAO, C.BUSCA.DURACAO = 2, 1, { 6, 8 }, 8
	H = require(Mods.Boot).iniciar({ teste = true, modo = "DEV" })
	T = SS:WaitForChild("TesteFaceless", 5)
	T:Invoke("falso", 1, Vector3.new(0, 3, 44))
	T:Invoke("falso", 2, Vector3.new(3, 3, 44))
	M, J, P, L, A = H.ctx.monstro, H.ctx.Jogadores, H.ctx.partida, H.ctx.Luzes, H.ctx.falsos[1]
	check("a partida começa", #H.diagnosticar().erros == 0 and ate(14, function() return T:Invoke("resumo").rodada.fase == "JOGANDO" end), T:Invoke("resumo").rodada.fase)
	H.ctx.assombro.inicio = math.huge -- o diretor não pede aparições por conta própria no meio do teste
	corpoR15(A) -- corpo de verdade: a altura do avatar conta na visão e na perseguição
	T:Invoke("protegido", 2, 900)
	T:Invoke("mover", 2, Vector3.new(-45, 3, 25))
	for _, t in ipairs({ "chave", "energia", "fusiveis" }) do T:Invoke("destrancar", t) end
	for _, c in ipairs({ "andar", "terreo", "subsolo" }) do L.ligar(c, true) end
	for _, e in ipairs(H.ctx.Esconderijos.lista) do if e.tipo == "armario" and e.entrada.Y > 13 then arm = arm or e end end
	check("há um armário no 1º andar", arm ~= nil, arm and arm.id)
end)

parte("lembrar", function()
	pessoa(LONGE)
	por(Vector3.new(40, 14, -5), Vector3.new(0, 14, -5))
	IA.usou(M.ia, arm.id)
	IA.usou(M.ia, arm.id)
	local n, vai = 0, 0
	for _ = 1, 300 do
		M.recentes = {}
		local _, id = M.proximoNo()
		n += 1
		if id == arm.id then vai += 1 end
	end
	check("lembra dos esconderijos usados: entram na ronda", vai > 10, vai .. " de " .. n .. " sorteios")
	M.rondar(arm.id)
	check("vai até o esconderijo lembrado e revista", estado(45, "SEARCH") and dist(M.pos, arm.entrada) < 5, esta("a %.1f studs", dist(M.pos, arm.entrada)))
	check("contador: lembrou", ate(5, function() return M.diag.lembrou == 1 end), M.diag.lembrou)
end)

parte("fingir", function()
	por(arm.entrada, arm.corpo)
	IA.perseguir(M.ia, 1, arm.entrada, agora(), M.cfg, "teste")
	M.ia.ultimaVez = agora() - 3
	check("perdeu de vista: procura e depois finge que foi embora", estado(45, "FINGIR"), esta(""))
	local longe, calado, volta, passos = 0, true, false, 0
	local ok = ate(45, function()
		longe = math.max(longe, dist(M.pos, arm.entrada))
		if M.ia.estado == "FINGIR" then
			if M.ia.volta and not volta then volta = true elseif volta and at("Silencio") ~= true then calado = false end
			if not M.ia.volta and at("Silencio") ~= true then passos += 1 end
		end
		return M.ia.estado ~= "FINGIR"
	end)
	check("afasta-se fazendo barulho, volta calado e procura de novo", ok and M.ia.estado == "SEARCH" and longe > 10 and calado and passos > 0, esta("%.0f studs", longe))
	check("contadores: fingiu e voltou", M.diag.fingiu == 1 and M.diag.voltou == 1, M.diag.fingiu .. " e " .. M.diag.voltou)
end)

parte("luzes", function()
	por(Vector3.new(20, 14, -5), Vector3.new(80, 14, -5))
	local ja, t = M.diag.apagou, agora()
	local n, apagadas, fora = M.apagar(), 0, 0
	for _, e in ipairs(L.lista) do
		local fim = e.parte:GetAttribute("ApagadaAte")
		if fim and fim > t then
			apagadas += 1
			if e.sala ~= "corredor_a" then fora += 1 end
		end
	end
	check("apaga as luzes do trecho onde está", n >= 3 and apagadas == n and fora == 0, n .. " lâmpadas do corredor")
	check("contador: apagou", M.diag.apagou == ja + 1, M.diag.apagou)
end)

parte("fundo", function()
	pessoa(Vector3.new(12, 17, -5), Vector3.new(0, 0, -1))
	por(Vector3.new(20, 14, -28), Vector3.new(20, 14, -30))
	local antes = M.diag.aparicoes
	check("o diretor pede a aparição", M.pedirFundo(1, 20) == true)
	local foi = estado(8, "FUNDO")
	local olho = P.alvos()[1].olho
	check("fica parado no fim do corredor, à vista", foi and H.ctx.linha(olho, M.pos + Vector3.new(0, 7, 0)) and dist(M.pos, olho) > C.FUNDO.MIN, esta("a %.0f studs", dist(M.pos, olho)))
	local onde = M.pos
	task.wait(0.6)
	check("parado de verdade", dist(M.pos, onde) < 0.05 and M.ia.estado == "FUNDO", esta(""))
	J.olhar(A, (M.pos + Vector3.new(0, 7, 0) - olho).Unit)
	check("encarado, some", ate(C.FUNDO.VISTO + 1.5, function() return dist(M.pos, onde) > 10 end), esta("a %.0f studs de onde estava", dist(M.pos, onde)))
	check("contador: aparições", M.diag.aparicoes == antes + 1, M.diag.aparicoes)
end)

parte("espiar", function()
	pessoa(Vector3.new(20, 17, -26), Vector3.new(0, 0, -1)) -- dentro do 103, de costas para a porta
	por(Vector3.new(75, 14, -50), Vector3.new(75, 14, -60))
	local ja = M.diag.espiou
	check("o diretor pede para espiar", M.pedirEspreita("espiar", 1, 20) == true)
	local foi = estado(8, "ESPIAR")
	local e = H.ctx.Portas.porId.q103
	check("espia pela porta entreaberta do quarto", foi and at("Acao") == "espiar" and at("Espia") == "q103" and math.abs(folha("q103") - C.ESPIAR.FRENTE.ABRE) < 0.01 and not e.aberta and e.solida, esta("folha %.2f", folha("q103") or -1))
	local cab = M.raiz.CFrame * Vector3.new(at("Espelho") and -Fresta.CABECA.X or Fresta.CABECA.X, Fresta.CABECA.Y, Fresta.CABECA.Z)
	local olho = P.alvos()[1].olho
	check("do corredor, com a cabeça no vão que a pessoa enxerga", M.pos.Z > -10 and Fresta.ve(e.cf, olho, cab, C.ESPIAR.FRENTE.ABRE, 1.7453292519943295), string.format("cabeça em %.1f,%.1f,%.1f", cab.X, cab.Y, cab.Z))
	check("contador: espiou", M.diag.espiou == ja + 1, M.diag.espiou)
	task.wait(1.5)
	check("de costas, a pessoa não o espanta", M.ia.estado == "ESPIAR", M.ia.estado)
	J.olhar(A, (M.espreita.lugar.fresta - olho).Unit)
	check("encarado, encosta a porta e vai embora", estado(C.ESPIAR.VISTO + 2, "RETURN") and ate(2, function() return folha("q103") == 0 and at("Espia") == "" end), esta("folha %.2f", folha("q103") or -1))
end)

parte("rastejar", function()
	pessoa(LONGE)
	por(Vector3.new(75, 14, -26), Vector3.new(75, 14, -60))
	local ja, t = M.diag.rastejou, os.clock()
	M.rondar("boca_manutencao")
	check("na ronda, chega à porta de manutenção e se abaixa", estado(30, "RASTEJAR") and at("Acao") == "rastejar", esta(""))
	check("a porta trancada se abre só para ele", ate(2, function() return folha("manutencao") == 1 end) and H.ctx.Portas.porId.manutencao.trancada, folha("manutencao"))
	check("some dentro da parede", ate(12, function() return at("Dentro") == true end) and M.pos.Y < 0 and at("Silencio") == true, esta(""))
	check("e sai de quatro no corredor técnico, dois andares abaixo", ate(C.RASTEJAR.DENTRO[2] + C.RASTEJAR.ESPERA + 12, function() return M.ia.estado ~= "RASTEJAR" end) and dist(M.pos, Vector3.new(65, -14, -40)) < 4, esta("em %.0f s", os.clock() - t))
	check("contador: rastejou", M.diag.rastejou == ja + 1, M.diag.rastejou)
	check("as duas portas se encostam", ate(4, function() return folha("manutencao") == 0 and folha("manutencao_s") == 0 end), folha("manutencao") .. " e " .. folha("manutencao_s"))
end)

parte("imitar", function() -- ele com a cara de um colega, para quem se afastou do grupo
	local Im = H.ctx.imitacao
	local desc = Instance.new("HumanoidDescription")
	desc.HeightScale, desc.HeadColor = 1.05, Color3.fromRGB(120, 80, 60)
	corpoR15(H.ctx.falsos[2], desc)
	pessoa(Vector3.new(-25, 17, -5), Vector3.new(1, 0, 0))
	T:Invoke("mover", 2, Vector3.new(130, -4, 20))
	M.ocultar()
	local recados = {}
	A.recebe = function(ev) if type(ev) == "table" and ev.tipo == "imitacao" then table.insert(recados, ev) end end
	Im.proxima = 0
	local foi = ate(12, function() return Im.ativa ~= nil end)
	local a = Im.ativa
	check("quem ficou sozinho vê o colega parado ao longe", foi and a.vitima == 1 and a.copia == 2 and Im.diag.falhas == 0, a and string.format("em %.0f,%.0f,%.0f", a.ponto.X, a.ponto.Y, a.ponto.Z))
	if not a then return end
	local m = a.modelo
	check("com a aparência do Roblox, de pé no piso, sem nome e sem lanterna", m.Head.Color == Color3.fromRGB(120, 80, 60) and math.abs(sola(m) - a.ponto.Y) < 0.2 and m:GetAttribute("Lanterna") ~= true
		and m:FindFirstChildOfClass("Humanoid").DisplayDistanceType == Enum.HumanoidDisplayDistanceType.None, string.format("sola a %.2f do piso", sola(m) - a.ponto.Y))
	check("a fala chega só como recado do jogo", ate(2, function() return #recados > 0 end) and recados[1].id == 2 and type(recados[1].i) == "number", #recados)
	T:Invoke("mover", 1, a.ponto + Vector3.new(0, 3, Config.IMITACAO.PERTO * 0.6))
	check("de perto se desfaz e chama a criatura", ate(3, function() return Im.ativa == nil end) and Im.diag.descobertas == 1 and m.Parent == nil, Im.diag.descobertas)
end)

parte("ventilacao", function() -- o duto não é lugar seguro nem beco: o braço pela boca, e ele de rastro de uma sala a outra
	local Planta, Dutos, Po, Ra = require(Shared.Planta), require(Shared.Dutos), H.ctx.Portas, M.rastro
	local Du = Planta.montar().dutos
	local function noDuto(id, s)
		local x, y, z = Dutos.ponto(Du.porId[id], s)
		return Vector3.new(x, y + 3, z)
	end
	pessoa(LONGE)
	por(Vector3.new(-45, 0, -40), Vector3.new(-60, 0, -40))
	local longe = {}
	for id, b in pairs(Ra.bocas) do if H.ctx.caminho(M.pos, b.frente) == nil then table.insert(longe, id) end end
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

parte("cantos", function() -- ninguém tem lugar seguro: linha reta na altura do avatar, alarme dentro do carro, canto apertado, tampo de móvel
	local Planta = require(Shared.Planta)
	local PL = Planta.montar()
	local function chao(x, y, z) return H.ctx.chao(Vector3.new(x, y, z)) end
	local function vigia(s) -- parado, olhando para lá, até ver (solto, a ronda às vezes o leva embora antes)
		local yaw = M.yaw
		return ate(s, function()
			if M.ia.estado == "CHASE" then return true end
			M.yaw, M.pausaAte = yaw, agora() + 0.4
			return false
		end)
	end
	pessoa(Vector3.new(0, 17, -5))
	local alto = A.Character.PrimaryPart.Position.Y - 14
	por(Vector3.new(19, 14, -5), Vector3.new(0, 14, -5))
	local viu = vigia(5)
	task.wait(0.8)
	local rotas, x = M.diag.caminhos, 0
	for _ = 1, 12 do
		x -= 1.2
		T:Invoke("mover", 1, Vector3.new(x, 17, -5))
		task.wait(0.1)
	end
	check("persegue em linha reta quem tem a altura de um avatar", viu and alto > 3.1 and M.ia.estado == "CHASE" and M.diag.caminhos == rotas, esta("altura %.2f, rotas %d -> %d", alto, rotas, M.diag.caminhos))
	pessoa(LONGE)
	for _, o in ipairs(PL.itens) do
		if o.chave == "carro_b" then
			local de
			for _, n in ipairs(M.nos) do if n.sala == "estacionamento" and (not de or dist(n.pos, Vector3.new(o.x, o.y, o.z)) > dist(de, Vector3.new(o.x, o.y, o.z))) then de = n.pos end end
			por(de, Vector3.new(o.x, o.y, o.z))
			J.ruido(Vector3.new(o.x, o.y + 2.5, o.z), C.AUDICAO.ALARME, "alarme", 3)
			local function d() return dist(Vector3.new(M.pos.X, 0, M.pos.Z), Vector3.new(o.x, 0, o.z)) end
			check("o alarme toca dentro do carro: ele vai até o lado", ate(14, function() return d() < 8 end) and M.lado, esta("a %.1f studs", d()))
			break
		end
	end
	-- todo canto em que uma pessoa cabe e ele não, e todo tampo a que se sobe: rota até lá, ou até um lugar vizinho de onde o braço alcança
	local n, semRota, ruins, piores, t0 = { 0, 0 }, 0, {}, 0, os.clock()
	local function conferir(tipo, a, de, p, y)
		n[tipo] += 1
		local pts = H.ctx.caminho(de, p)
		if pts and #pts > 0 then return end
		semRota += 1
		for _, q in ipairs(Planta.aoLado(p.X, y, p.Z, C.PATH.RAIO, C.PATH.ALTURA, C.PATH.LADOS, chao)) do
			local v = Vector3.new(q[1], q[2], q[3])
			local r = dist(v, de) < 0.5 and { v } or H.ctx.caminho(de, v)
			if r and #r > 0 then
				local d = dist(Vector3.new(v.X, 0, v.Z), Vector3.new(p.X, 0, p.Z))
				piores = math.max(piores, d)
				if d <= C.PEGAR_LADO then return end
			end
		end
		table.insert(ruins, string.format("%s %.1f,%.1f,%.1f", a.id, p.X, p.Y, p.Z))
	end
	local feitos = {}
	for _, a in ipairs(PL.ambientes) do
		if a.id ~= "exterior" and not a.id:find("elevador") and a.id ~= "rampa" then
			local de
			for x = a.x0 + 2, a.x1 - 2, 1 do for z = a.z0 + 2, a.z1 - 2, 1 do
				if not de and Planta.sala(x, a.y + 1, z) == a and Planta.livre(x, a.y, z, 2, 9) and math.abs((chao(x, a.y + 1, z) or -99) - a.y) < 0.3 then de = Vector3.new(x, a.y, z) end
			end end
			if de then
				for x = a.x0 + 1.5, a.x1 - 1.5, 2.2 do for z = a.z0 + 1.5, a.z1 - 1.5, 2.2 do -- com 1,5 são 885 cantos em 106 s: feito uma vez, 0 ruins
					if Planta.sala(x, a.y + 1, z) == a and Planta.livre(x, a.y, z, 0.9, 5) and not Planta.livre(x, a.y, z, 1.5, 5) and math.abs((chao(x, a.y + 3, z) or -99) - a.y) < 0.4 then
						conferir(1, a, de, Vector3.new(x, a.y + 3, z), a.y)
					end
				end end
				for _, o in ipairs(PL.itens) do
					local topo = o.y + (o.A or 0)
					if (o.A or 0) > 0.8 and o.A <= 5.4 and o.pivo ~= "parede" and Planta.sala(o.x, o.y + 1, o.z) == a and not feitos[o.chave .. a.id] and Planta.livre(o.x, topo, o.z, 0.9, 5) and math.abs((chao(o.x, topo + 2, o.z) or -99) - topo) < 1 then
						feitos[o.chave .. a.id] = true
						conferir(2, a, de, Vector3.new(o.x, topo + 3, o.z), topo)
					end
				end
			end
		end
	end
	check("nenhum canto nem tampo de móvel é lugar seguro", n[1] > 250 and n[2] > 50 and #ruins == 0, string.format("%d cantos, %d tampos, %d sem rota direta, o mais longe a %.1f, em %.0f s %s", n[1], n[2], semRota, piores, os.clock() - t0, table.concat(ruins, "; ")))
	-- e pega de verdade quem corre para um deles à vista dele
	for _, c in ipairs({ { "q104", 48, -32, 14 }, { "q106", 52.5, 20.5, 14 } }) do
		local canto, s, de = Vector3.new(c[2], c[4] + 3, c[3]), PL.porId[c[1]], nil
		local q = Planta.aoLado(c[2], c[4], c[3], 1.5, 5, 6, chao)[1]
		local boca = Vector3.new(q[1], c[4] + 3, q[3])
		for x = s.x0 + 2, s.x1 - 2 do for z = s.z0 + 2, s.z1 - 2 do
			local p = Vector3.new(x, c[4], z)
			if not de and dist(p, boca) > 8 and dist(p, boca) < 14 and Planta.livre(x, c[4], z, 1.5, 5) and H.ctx.linha(p + Vector3.new(0, 7.4, 0), boca) then de = p end
		end end
		pessoa(boca)
		por(de, boca)
		local viu = vigia(4)
		for k = 1, 4 do
			T:Invoke("mover", 1, boca:Lerp(canto, k / 4))
			task.wait(0.1)
		end
		local pegou = M.diag.pegou
		check("pega quem se espreme no canto do " .. c[1], viu and ate(6, function() return M.diag.pegou > pegou end), esta("vida %d", P.r.jogadores[1].vida))
	end
	pessoa(LONGE)
	T:Invoke("protegido", 1, 60)
end)

parte("fim", function()
	R.diagMonstro = M and M.diag
	if R.diagMonstro then R.diagMonstro.estados = nil end
	local d = H.diagnosticar()
	for _, e in ipairs(d.erros) do table.insert(R.erros, e) end
	check("nenhum erro nos laços", #d.erros == 0 and (M.diag.erros or 0) == 0, d.erros[1])
	local u = M.ultimaFalha
	check("toda rota que ele pediu existe", M.diag.falhas == 0 and M.diag.caminhos >= 4, M.diag.caminhos .. " rotas" .. (u and " falhou de " .. tostring(u.de) .. " para " .. tostring(u.para) or ""))
	quieto("nenhum erro nem aviso do motor")
end)

return concluir(44)

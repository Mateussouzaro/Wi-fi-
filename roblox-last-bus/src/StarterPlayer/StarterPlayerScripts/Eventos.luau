-- Eventos: o que o servidor conta vira tela, som, câmera e fala do rádio (Story: LASTBUS-INTERFACE). Também observa os atributos do jogador e
-- da viagem para falar na hora certa: o rádio nunca repete uma fala na mesma viagem e não atropela a anterior.
local E = {}
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textos = require(Shared:WaitForChild("Textos"))
local Rota = require(Shared:WaitForChild("Rota"))
local Viagem = require(Shared:WaitForChild("Viagem"))
local Itens = require(Shared:WaitForChild("ItensDados"))
local Profissoes = require(Shared:WaitForChild("Profissoes"))
local Regioes = require(Shared:WaitForChild("Regioes"))
local pasta = script.Parent
local N = require(pasta:WaitForChild("Nucleo"))
local H = require(pasta:WaitForChild("Hud"))
local P = require(pasta:WaitForChild("Paineis"))
local Som = require(pasta:WaitForChild("Som"))
local Piloto = require(pasta:WaitForChild("Piloto"))
local Cam = require(pasta:WaitForChild("Camera"))
local T = require(pasta:WaitForChild("TornadoVisual"))
local C = require(pasta:WaitForChild("ClimaVisual"))
local K = require(pasta:WaitForChild("Corpos"))
local Cenas = require(pasta:WaitForChild("Cenas"))
local W = require(pasta:WaitForChild("Tornadinho"))
local Gente = require(pasta:WaitForChild("Gente"))
local Viajando = require(pasta:WaitForChild("Viajando"))
local eu, V3, clamp = N.eu, Vector3.new, math.clamp

-- rádio e legendas --------------------------------------------------------------------------------------------------------------
local ditas, falaAte, falaPeso, legendaAte, papo = {}, 0, 0, 0, 0
local espera = nil -- { chave, peso, ate }
E._ditas = ditas

local function legendar(quem, texto, s)
	s = s or clamp(#texto * 0.062, 2.4, 7)
	if N.config.legendas or quem ~= Textos.RADIO_NOME then H.legenda(quem, texto, s) end
	legendaAte = os.clock() + s
end

--- Dá para falar agora? Ninguém no ar e já respirou; ou é urgente (4+) e pesa mais que a fala que está no ar.
local function pode(peso)
	local agora = os.clock()
	if agora >= falaAte + Config.SOM.RADIO_FOLGA then return true end
	return peso >= 4 and (agora >= falaAte or peso > falaPeso)
end
--- O rádio diz uma fala. peso 1 (conversa) .. 5 (vida ou morte). O que não pode sair agora espera a vez uns segundos. -> true se falou
function E.radio(chave, peso, repete)
	local texto = Textos.RADIO[chave]
	if not texto or ditas[chave] and not repete then return false end
	peso = peso or 2
	local agora = os.clock()
	if not pode(peso) then
		if not espera or peso >= espera.peso then espera = { chave = chave, peso = peso, ate = agora + 14, repete = repete } end
		return false
	end
	ditas[chave] = true
	espera = nil
	local _, s = Som.radio(chave)
	if s <= 0 then s = clamp(#texto * 0.058, 2.4, 7) end
	falaAte, falaPeso = agora + s, peso
	legendar(Textos.RADIO_NOME, texto, s + 0.5)
	return true
end

local function conversa()
	papo = papo % #Textos.PAPO + 1
	E.radio(Textos.PAPO[papo], 3, true)
end

-- dicas: cada uma aparece uma vez, quando ninguém está falando
local dadas, fila = {}, {}
function E.dica(chave)
	if dadas[chave] then return end
	dadas[chave] = true
	table.insert(fila, chave)
end
E._dadas = dadas

-- ajudas ---------------------------------------------------------------------------------------------------------------------------
local maiusculo = Textos.maiusculo
local function quem(ev) return maiusculo(Textos.curto(ev.quem)) end
local LUGAR = { posto = "NO POSTO", mercado = "NO MERCADO", oficina = "NA OFICINA", rodoviaria = "NA RODOVIÁRIA", fazenda = "NA FAZENDA", cooperativa = "NA COOPERATIVA" }
local function longe(p) return (workspace.CurrentCamera.CFrame.Position - p).Magnitude end
local function abalo(p, forca, alcance)
	local d = longe(p)
	if d < alcance then Cam.tremer(forca * (1 - d / alcance)) end
end
local function chassi()
	local b = N.onibus()
	return b and b.chassi
end

-- eventos do servidor ----------------------------------------------------------------------------------------------------------------
local TRATA = {}
E.TRATA = TRATA
function TRATA.aviso(ev)
	H.aviso(ev.texto, "aviso")
	Som.tocar("erro", { vol = 0.8 })
end
function TRATA.viajando(ev) Viajando.mostra(ev.texto) end -- de volta ao terminal
function TRATA.naoFoi() Viajando.some() end
function TRATA.legenda(ev) legendar(ev.quem, ev.texto) end
function TRATA.radio()
	Som.tocar("radio_liga")
	local f = N.T.faixa
	if N.T.ativa and f == "chegando" and not ditas.chegando then E.radio("chegando", 3) elseif N.fase() == "viagem" and N.bus("Diesel", 99) < 8 then E.radio("reserva", 3, true) else conversa() end
end
function TRATA.abre(ev) if N.painel ~= ev.painel then P.abrir(ev.painel) end end
function TRATA.pegou(ev)
	H.pegou(ev.item)
	local d = Itens.ITENS[ev.item]
	Som.tocar(d and d.maos and "galao" or "pega")
	if ev.item == "galao" then E.dica("galao") elseif d and not d.maos then E.dica("mochila") end
end
function TRATA.recebeu(ev)
	H.pegou(ev.item, ev.quem)
	Som.tocar(Itens.ITENS[ev.item] and Itens.ITENS[ev.item].maos and "galao" or "pega")
end
function TRATA.achou(ev) if ev.quem ~= eu.DisplayName then H.aviso(quem(ev) .. " ACHOU DIESEL!", "bom") end end
function TRATA.energia(ev)
	Som.tocar("energia")
	H.aviso("A LUZ VOLTOU " .. (LUGAR[ev.lugar] or ""), "bom")
end
function TRATA.apagao(ev)
	Som.tocar("apagao")
	H.aviso("ACABOU A LUZ " .. (LUGAR[ev.lugar] or ""), "ruim")
	E.radio("apagao", 2)
end
function TRATA.poste(ev)
	abalo(V3(ev.x, 5, ev.z), 1.6, 260)
	Som.tocar("faisca", { pos = V3(ev.x, 8, ev.z) })
	H.aviso("CAIU UM POSTE NA ENTRADA!", "ruim", 4)
	E.radio("poste", 4)
end
local AVISO_RADIO = { granizo = 2, poeirao = 2, tornadinho = 4, boiada = 4 } -- perigos que o rádio comenta, e com que peso
function TRATA.perigo(ev)
	Piloto.perigo(ev)
	if ev.tipo == "rajada" and ev.lado and not (N.dirigindo() and N.config.automatica) then -- quem vira na mão segura o volante; quem vai de carona se segura
		local de = ev.lado > 0 and "esquerda" or "direita"
		ev.dica = "Vem da " .. de .. (N.dirigindo() and ": segure para a " .. string.upper(de) or ": segurem firme")
	end
	H.perigo(ev)
	Som.tocar("perigo")
	if ev.tipo == "tornadinho" then W.surge(ev) end
	if AVISO_RADIO[ev.tipo] then E.radio(ev.tipo, AVISO_RADIO[ev.tipo]) end
end
--- A mangueira do radiador soltou: a próxima parada também pede água.
function TRATA.tarefa(ev)
	if ev.id ~= "radiador" then return end
	H.aviso("O RADIADOR ESTÁ VAZANDO!", "ruim", 4)
	if N.dentro() then Som.tocar("alarme") end
	E.radio("radiador", 4)
end
function TRATA.tarefaFeita(ev)
	H.aviso(ev.id == "radiador" and "RADIADOR CHEIO!" or "TAREFA FEITA!", "bom", 4)
	Som.tocar("certo")
end
function TRATA.registro()
	H.aviso("A TORRE ESTÁ SOLTANDO ÁGUA", "bom", 4)
	E.dica("mangueira")
end
--- O ônibus encostou num boi: ele corre para fora da pista e o ônibus perde velocidade.
function TRATA.boi(ev)
	Som.tocar("vaca", { pos = V3(ev.x, 4, ev.z), vel = 1.1, sempre = true })
	Som.tocar("batida", { pai = chassi(), vol = 0.45 })
	if N.dentro() then Cam.tremer(1.1) end
	local c = chassi()
	if c and N.dirigindo() and not c.Anchored then c.AssemblyLinearVelocity = c.AssemblyLinearVelocity * Config.BOIADA.FREIA end
	H.aviso("CUIDADO COM OS BOIS!", "ruim", 3)
end
function TRATA.raio(ev)
	C.raioPerto(ev.x, ev.y, ev.z)
	Som.tocar("raio", { pos = V3(ev.x, 12, ev.z), sempre = true })
	abalo(V3(ev.x, 8, ev.z), 1.4, 420)
	task.delay(0.95, function() Som.tocar("poste", { pos = V3(ev.x, 3, ev.z) }) end)
end
function TRATA.impacto(ev)
	Som.tocar("impacto", { pos = V3(ev.x, 2, ev.z), sempre = true })
	abalo(V3(ev.x, 2, ev.z), 1.8, 320)
end
function TRATA.vaca(ev)
	T.vaca(ev.lado)
	local c = chassi()
	Som.tocar("vaca", { pos = c and c.Position + c.CFrame.LookVector * 60 + V3(0, 25, 0), sempre = true })
	E.radio("vaca", 2)
end
local CORPO = { fome = { "VOCÊ ESTÁ COM FOME", "FRACO DE FOME: COMA ALGUMA COISA", "SEM COMER, A VIDA CAI" }, sede = { "VOCÊ ESTÁ COM SEDE", "GARGANTA SECA: BEBA ÁGUA", "SEM ÁGUA, A VIDA CAI" }, energia = { "CANSADO: SENTE UM POUCO", "EXAUSTO: NÃO DÁ PARA CORRER", "EXAUSTO: NÃO DÁ PARA CORRER" } }
function TRATA.corpo(ev)
	local t = CORPO[ev.campo]
	if not t then return end
	H.aviso(t[ev.nivel == "zerou" and 3 or ev.nivel == "critico" and 2 or 1], ev.nivel == "aviso" and "aviso" or "ruim", 3.2)
	E.dica(ev.campo == "energia" and "banco" or ev.campo)
end
function TRATA.caiu(ev)
	local plr = Players:GetPlayerByUserId(ev.uid)
	local _, hrp = N.corpo(plr or eu)
	if hrp then Som.tocar("cai", { pai = hrp }) end
	if ev.uid == eu.UserId then E.dica("caido") else H.aviso(quem(ev) .. " CAIU! AJUDE!", "ruim", 4) end
end
function TRATA.levantou(ev) H.aviso(quem(ev) .. " LEVANTOU", "bom") end
function TRATA.levado(ev)
	if ev.uid ~= eu.UserId then H.aviso("O VENTO LEVOU " .. quem(ev) .. "!", "ruim", 4) end
end
function TRATA.resgate(ev)
	if ev.uid == eu.UserId then legendar("Você", "Caí de pé! Mais ou menos. Vou acender o sinalizador e esperar o ônibus.", 6)
	else H.aviso(quem(ev) .. " ESPERA RESGATE À FRENTE", "aviso", 5) end
end
function TRATA.resgateAbrigo(ev) H.aviso(quem(ev) .. " PEGOU CARONA ATÉ O ABRIGO", "bom", 4) end
function TRATA.resgatado(ev)
	H.aviso(quem(ev) .. " VOLTOU PARA O ÔNIBUS!", "bom", 4)
	Som.tocar("certo")
end
function TRATA.buzina(ev)
	local c = chassi()
	Som.tocar(ev.dupla and "buzina_dupla" or "buzina", { pai = c and (c:FindFirstChild("Buzina") or c), sempre = true })
	if ev.dupla then H.chamou() end
end
function TRATA.sirene()
	Som.tocar("sirene", { pos = V3(60, 40, 60), dur = 9, alcance = 2600, minimo = 160, vel = 1, sempre = true })
	H.aviso("A SIRENE TOCOU: ELE ESTÁ VINDO!", "ruim", 4)
end
function TRATA.ficou(ev)
	H.aviso(quem(ev) .. " FICOU PARA TRÁS!", "ruim", 4)
	E.radio("ficou", 4)
end
function TRATA.tunel() E.radio("tunel", 5) end
function TRATA.portao(ev)
	local q = Rota.pontos((ev.lugar or Viagem.abrigo()) .. ".Portao1")[1]
	Som.tocar("alavanca", { pos = V3(q[1], 5, q[3]) })
	Som.tocar("portao", { pos = V3(q[1], 10, q[3]), dur = Config.PARTIDA.PORTAO_SEGUNDOS + 0.4, sempre = true, minimo = 40 })
	Cam.tremer(0.5)
	E.radio("portao", 5)
end
--- Portão do túnel do km 10: segurou, vai ceder, arrebentou.
local function noPortao(lugar)
	local q = Rota.pontos(lugar .. ".Portao1")[1]
	return V3(q[1], 12, q[3])
end
function TRATA.segurou(ev)
	H.aviso("O PORTÃO SEGUROU! " .. ev.s .. " SEGUNDOS", "bom", 5)
	Som.tocar("batida", { pos = noPortao(ev.lugar), alcance = 420, minimo = 60 })
	Cam.tremer(0.9)
	E.radio("segurou", 5)
end
function TRATA.cede(ev)
	H.perigo({ titulo = "O PORTÃO VAI CEDER", dica = "Todos no ônibus: a saída é do outro lado", em = ev.em, tipo = "portao" })
	Som.tocar("perigo")
	Som.tocar("range", { pos = noPortao(ev.lugar), alcance = 420, minimo = 60, sempre = true })
	Cam.tremer(0.6)
	E.radio("cede", 6)
end
function TRATA.arrombou(ev)
	Som.tocar("desaba", { pos = noPortao(ev.lugar), alcance = 700, minimo = 80, sempre = true })
	Cam.tremer(1.3)
end
function TRATA.chamada() E.radio("chamada", 4) end
function TRATA.todos()
	H.aviso("TODO MUNDO A BORDO!", "bom", 3.2)
	Som.tocar("certo")
	E.radio("todos", 4)
end
function TRATA.abastecido(ev)
	H.aviso("ABASTECIDO: DIESEL PARA " .. ev.km .. " KM", "bom", 4)
	Som.tocar("sino", { pai = chassi() })
	E.radio("abastecido", 3)
end
function TRATA.previsao(ev)
	H.previsao(ev.lista)
	if ev.calado then return end -- a Íris já disse com as palavras dela
	Som.tocar("certo", { vol = 0.6 })
	local p = ev.lista and ev.lista[1]
	if p then legendar(ev.quem, "Radar: " .. string.lower(p.titulo) .. " a " .. H.longe(math.max(0, p.s - N.bus("S", 0))) .. " daqui.") end
end

-- sobreviventes: conversa, falas e o que cada um faz pela turma
local function nomeDe(id) return maiusculo(Gente.ficha(id).nome) end
--- Quem vê a pessoa lê no balão; quem está perto e não vê (o motorista, por exemplo) lê na legenda. Quem conversa com ela já leu na ficha.
function TRATA.fala(ev)
	local s = Gente.falou(ev.id, ev.texto, ev.alerta)
	local p = s and Gente.lugar(ev.id)
	if not p or ev.menos == eu.UserId then return end
	local cab, d = Gente.cabeca(ev.id), longe(p)
	if cab and d < 60 then
		local v, na = workspace.CurrentCamera:WorldToViewportPoint(cab.Position)
		if na and v.Z > 0 then return H.falaDe(ev.id, cab, Gente.ficha(ev.id).nome, ev.texto, s) end
	end
	local junto = N.dentro() and Gente.de(ev.id).estado == "bordo"
	if (junto or d < 90) and os.clock() >= falaAte then legendar(Gente.ficha(ev.id).nome, ev.texto, s) end
end
function TRATA.conversa(ev) P.conversa(ev) end
function TRATA.gente()
	E.radio("gente", 2)
	E.dica("gente")
end
function TRATA.subiu(ev)
	Gente.sorri(ev.id, 8)
	Som.tocar("certo", { vol = 0.7 })
	H.aviso(string.format(Textos.GENTE.subiu, nomeDe(ev.id)), "bom", 3.4)
end
function TRATA.flagra(ev)
	Som.tocar("sino", { pai = chassi() })
	H.aviso(string.format(Textos.GENTE.flagra[ev.id] or "%s DESCOBRIU A VERDADE", ev.quem == eu.DisplayName and "VOCÊ" or quem(ev)), "aviso", 4.5)
end
function TRATA.reencontro()
	Gente.sorri("zefa", 20)
	Gente.sorri("bento", 20)
	Som.tocar("certo")
	H.aviso(Textos.GENTE.reencontro, "bom", 5)
end
function TRATA.cafe(ev) H.aviso(string.format(Textos.GENTE.cafe, nomeDe(ev.id)), "bom", 4) end
function TRATA.curou(ev) H.aviso(string.format(Textos.GENTE.curou, nomeDe(ev.id)), "bom", 3) end
function TRATA.carinho(ev) Gente.sorri(ev.id, 7) end
function TRATA.achados(ev)
	local l = {}
	for _, item in ipairs(ev.itens or {}) do if Itens.ITENS[item] then table.insert(l, maiusculo(Itens.ITENS[item].nome)) end end
	H.aviso(string.format(Textos.GENTE.achados, nomeDe(ev.id), table.concat(l, " E ")), "bom", 4)
end

function TRATA.batida(ev)
	local f = clamp((ev.forca or 16) / 40, 0.35, 1)
	Som.tocar("batida", { pai = chassi(), vol = f, sempre = true })
	if N.dentro() then
		Cam.tremer(2.2 * f)
		H.golpe = 0.35 * f
	end
end
local FALHA = { motor = "O MOTOR MORREU: CORREIA OU CONSERTO", diesel = "ACABOU O DIESEL!", pneu = "PNEU FURADO!", bateria = "BATERIA DESCARREGADA", casco = "A LATARIA NÃO AGUENTA MUITO MAIS", reserva = "DIESEL NA RESERVA" }
function TRATA.falha(ev)
	H.aviso(FALHA[ev.qual] or "ALGO QUEBROU", "ruim", 4)
	if N.dentro() then Som.tocar("alarme") end
	if ev.qual == "reserva" or ev.qual == "diesel" then E.radio("reserva", 3) end
	if ev.qual == "pneu" then Som.tocar("galho", { pai = chassi(), vel = 1.5 }) end
end
function TRATA.tombou()
	Som.tocar("tombo", { pai = chassi(), sempre = true })
	Cam.tremer(3)
	if N.dentro() then H.golpe = 0.7 end
	H.aviso("O ÔNIBUS TOMBOU! DESÇAM E EMPURREM", "ruim", 5)
	E.radio("tombou", 4)
end
function TRATA.onibusLevado()
	Som.tocar("tombo", { pai = chassi(), sempre = true })
	Cam.tremer(3)
end
function TRATA.entrou(ev) if ev.quem ~= eu.DisplayName then H.aviso(quem(ev) .. " ENTROU NA VIAGEM", "bom") end end
function TRATA.prof(ev)
	local d = Profissoes.POR_ID[ev.prof]
	if not d then return end
	if ev.quem == eu.DisplayName then
		H.aviso("VOCÊ É " .. maiusculo(d.nome), "bom", 3)
		Som.tocar("certo")
	else H.aviso(quem(ev) .. ": " .. maiusculo(d.nome), "aviso") end
end
function TRATA.frase(ev)
	local plr, texto = Players:GetPlayerByUserId(ev.uid), Config.FRASES[ev.n]
	if not texto then return end
	if type(texto) == "table" then texto = texto.texto or texto[1] end
	if plr then H.balao(plr, texto) end
	if ev.uid ~= eu.UserId then
		Som.tocar("placa")
		if not ev.pos or longe(ev.pos) > 70 then legendar(ev.quem, texto, 3) end
	end
end
--- O lugar para onde se vota na bifurcação que vem.
local function destino(lado)
	local q = Viagem.forquilha(N.bus("S", 0), true)
	return Regioes.lugar(q or Rota.paradas[1], lado)
end
--- Alguém trocou o destino na rodoviária.
function TRATA.destino(ev) H.aviso(quem(ev) .. " MARCOU: " .. Textos.TRAJETO[ev.id] .. ", KM " .. ev.km, "bom", 4) end
function TRATA.sugere(ev) H.aviso(quem(ev) .. " SUGERE " .. destino(ev.lado).o, "aviso", 4) end
function TRATA.rumo(ev)
	H.aviso("VAMOS " .. destino(ev.lado).pelo .. "!", "bom", 4)
	Som.tocar("voto")
end
function TRATA.sinal(ev)
	if ev.uid ~= eu.UserId then H.aviso(quem(ev) .. " ACENDEU UM SINALIZADOR!", "ruim", 5) end
	Som.tocar("placa")
end
function TRATA.fim(ev)
	N.escondido = true
	K.festa = ev.venceu == true
	Som.tocar(ev.venceu and "vitoria" or "derrota", { sempre = true })
	E.radio(ev.venceu and "vitoria" or "derrota", 5)
	Cam.cena = Cenas.fim(ev.venceu == true)
	task.delay(ev.venceu and 1.2 or 2.6, function()
		if N.fase() == "fim" then P.mostrarFim(ev) end
	end)
end

--- Um evento do servidor.
function E.tratar(ev)
	local fn = type(ev) == "table" and TRATA[ev.t]
	if fn then fn(ev) end
end

-- o que se percebe olhando os atributos -------------------------------------------------------------------------------------------------
local vidaAntes, caidoAntes, perdidoAntes, sangraAntes, levado = nil, false, false, false, 0
local function corpo()
	local vida = N.meu("Vida", 100)
	if vidaAntes and vida < vidaAntes - 2.5 then H.golpe = clamp((vidaAntes - vida) / 22, 0.25, 1) end
	vidaAntes = vida
	local sangra = (N.meu("Sangra", 0) or 0) ~= 0 and N.meu("Sangra") ~= false
	if sangra and not sangraAntes then
		H.aviso("VOCÊ ESTÁ SANGRANDO", "ruim", 3.2)
		E.dica("sangra")
	end
	sangraAntes = sangra
	local caido, perdido = N.meu("Caido") == true, N.meu("Perdido") == true
	if caido and not caidoAntes then
		Cam.tremer(1)
		E.dica("caido")
	end
	caidoAntes = caido
	if perdido and not perdidoAntes then levado = os.clock() end
	perdidoAntes = perdido
	H.escuro = perdido and os.clock() - levado < 1.6 and 1 or 0
end

local estavaPreso, paradoDesde = false, nil
local function viagem(agora)
	if N.fase() ~= "viagem" then return end
	local s, faixa = N.bus("S", 0), N.T.faixa
	if s > 150 and s < 700 then E.radio("partiu", 3) end
	local q, n = Viagem.parada(s)
	local fala = q and (n == 1 and "bifurcacao" or "bifurcacao" .. n)
	if fala and Textos.RADIO[fala] and s > q.separa - 330 and s < q.separa then E.radio(fala, 3) end
	local r = Rota.regiao(s)
	if r > 1 and Textos.RADIO["regiao" .. r] and s > Rota.regioes[r].ini + 60 then E.radio("regiao" .. r, 2) end
	-- o primeiro túnel, para quem segue além dele
	if Viagem.abrigo() ~= "abrigo" and s > Rota.regioes[2].ini - 520 and s < Rota.regioes[2].ini - 180 then E.radio("tunel10", 3) end
	if N.bus("Ferve", 0) > 5 then E.radio("fervendo", 3) end
	-- parado na parada: o rádio cutuca depois de um tempo
	local parado = math.abs(N.bus("Vel", 0) or 0) < 1 and q ~= nil and s > q.ini and s < q.fim
	if parado then
		paradoDesde = paradoDesde or agora
		if agora - paradoDesde > 14 then E.radio("parou", 2) end
	else
		paradoDesde = nil
	end
	if N.T.ativa then
		if faixa == "chegando" then E.radio("chegando", 3) elseif faixa == "perto" then E.radio("perto", 4) elseif faixa == "aqui" then E.radio("aqui", 5) end
	end
	local preso = N.bus("Preso") == true
	if preso and not estavaPreso then H.aviso("O ÔNIBUS ATOLOU: USE O REBOQUE", "ruim", 4) end
	estavaPreso = preso
end

--- Dez vezes por segundo.
function E.passo()
	if N.escondido and N.fase() ~= "fim" then return end
	local agora = os.clock()
	corpo()
	viagem(agora)
	if espera then
		local q = espera
		if agora > q.ate then espera = nil elseif pode(q.peso) then E.radio(q.chave, q.peso, q.repete) end
	end
	if #fila > 0 and agora > legendaAte + 0.8 and not N.painel and N.fase() ~= "fim" then
		local chave = table.remove(fila, 1)
		local texto = Textos.dica(chave, N.aparelho)
		if texto then
			H.legenda("Dica", texto, 6.5)
			legendaAte = agora + 6.5
		end
	end
end

--- Entrou no jogo (tocou em EMBARCAR).
function E.entrar()
	P.fechar(true)
	Cam.cena = nil
	N.escondido = false
	if not N.dentro() then E.dica("embarcar") end
end

--- Veio de uma sala do terminal, já sentado no ônibus: enquanto a turma se junta, quem ainda não tem profissão escolhe a sua.
function E.daSala()
	E.entrar()
	task.delay(1.5, function()
		if not N.meu("Prof") and not N.painel and N.fase() == "rodoviaria" then P.abrir("profissoes") end
	end)
end

--- Partida nova: o rádio pode falar tudo de novo e a tela volta para a viagem.
function E.zerar()
	for k in pairs(ditas) do ditas[k] = nil end
	espera, falaAte, falaPeso, paradoDesde, vidaAntes = nil, 0, 0, nil, nil
	K.festa = false
	H.golpe, H.escuro = nil, 0
	if N.painel ~= "abertura" and N.painel ~= "ajuda" then
		Cam.cena = nil
		N.escondido = false
	end
end

function E.iniciar()
	N.ouvir("jogar", E.entrar)
	N.ouvir("bordo", function(dentro)
		if dentro then E.dica("dentro") elseif N.fase() == "viagem" then E.dica("fora") end
	end)
	N.ouvir("volante", function(sim) if sim then E.dica("dirigir") end end)
	N.ouvir("onibus", function(b)
		b.modelo:GetAttributeChangedSignal("Manual"):Connect(function() if N.dirigindo() and b.modelo:GetAttribute("Manual") then E.dica("manual") end end)
	end)
end

return E

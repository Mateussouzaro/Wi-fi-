-- FACELESS-SISTEMAS: o Capítulo 1 do começo ao fim, com dois jogadores, pelo mesmo caminho do jogo (botões do mundo e pedidos remotos).
dofile("tests/comum.lua")
dofile("tests/palco.lua")
local loja = DATASTORE_MEMORIA()
PALCO.subir({ loja = loja })
local Config = require(SHARED.Config)
local Textos = require(SHARED.Textos)
check(#H.diagnostico.erros == 0, "servidor sobe sem erro: " .. table.concat(H.diagnostico.erros, " | "))
check(workspace:GetAttribute("ServidorPronto") == true and workspace:GetAttribute("Modo") == "DEV", "servidor avisa que está pronto")
local R, M, P = ctx.roteiro, ctx.monstro, ctx.partida
local function botao(id)
	local s = R.itens.soltos[id]
	return s and s.modelo:FindFirstChild("Ponto").Prompt or R.itens.fixos[id].prompt
end
local function usar(id, plr)
	local movel = id:sub(1, 7) == "Fusivel" and MOVEL_DO(tonumber(id:sub(8)))
	if movel then usar(movel, plr) end
	CHEGAR(plr, botao(id))
	USAR(botao(id), plr)
end
local function porta(id) return ctx.Portas.porId[id] end
local function luz(c) return H.hotel.pasta:GetAttribute("Luz_" .. c) end

-- espera -> abertura -> jogo
local A = JOGADOR(1, Vector3.new(-2, 3, 46))
local B = JOGADOR(2, Vector3.new(2, 3, 46))
ANDAR(1)
check(P.r.fase == "ESPERA", "espera a sala chegar")
ANDAR(3)
check(P.r.fase == "INTRO" and ACHAR("intro").n == 2, "abertura com dois jogadores")
check(A.Character.Humanoid.WalkSpeed == 0, "ninguém anda durante a fala de abertura")
ANDAR(Config.RODADA.INTRO)
check(P.r.fase == "JOGANDO" and P.estado(A) == "vivo", "o jogo começa depois da fala")
ANDAR(0.2)
check(A.Character.Humanoid.WalkSpeed == Config.JOGADOR.ANDAR, "agora anda")
check(luz("terreo") and not luz("andar") and M.ia.estado == "OCULTO", "só o térreo aceso e ele escondido")
check(ESTADO.capitulo.texto == "obj_chave" and ESTADO.capitulo.n == 2, "objetivo 1: achar a chave")

-- 1. chave
IR(A, Vector3.new(0, 3, 46))
IR(B, Vector3.new(2, 3, 30))
local longe = R.itens.onde("Chave")
check(not R.usar(A, "chave") or (longe - A.Character.PrimaryPart.Position).Magnitude < 11, "de longe não pega a chave")
check(ctx.usarPorta(A, porta("servico")) == false and ACHAR("aviso", A).chave == "tranca_chave", "porta de serviço trancada avisa do que precisa")
if R.itens.onde("Chave") then usar("Chave", A) end
check(R.cap.etapa == "energia" and porta("servico").trancada == false, "com a chave a porta de serviço destranca")
ANDAR(Config.CAPITULO.APAGA_DEPOIS + 0.3)
check(not luz("terreo") and ACHAR("apagao") and M.ia.estado ~= "OCULTO", "a luz cai e ele acorda")
M.ocultar() -- daqui em diante o capítulo sozinho; o monstro tem o teste dele (test_monstro)
M.acordar = function() end

-- 2. geradores
check(not R.usar(A, "gerador", 1), "gerador de longe não liga")
usar("gerador1", A)
check(ESTADO and R.cap.etapa == "energia", "um gerador não basta")
usar("gerador1", B)
usar("gerador2", B)
ANDAR(1.6)
check(R.cap.etapa == "fusiveis" and luz("terreo") and luz("andar") and luz("subsolo"), "dois geradores: a energia volta")
check(not porta("emergencia").trancada and porta("seguranca").trancada, "energia solta a emergência; segurança ainda travada")

-- 3. fusíveis (um cai com quem morre: aqui, largado e recolhido)
usar("Fusivel1", A)
usar("Fusivel2", A)
check(R.itens.onde("Fusivel1") == nil and ACHAR("objetivo").chave == "achou_fusivel", "fusível some do mundo ao pegar")
usar("caixa", B)
check(ACHAR("aviso", B).chave == "sem_fusivel", "quem não tem fusível é avisado")
IR(A, Vector3.new(10, 17, -5))
R.largar(A, A.Character.PrimaryPart.Position)
check(R.itens.onde("Fusivel1") ~= nil and math.abs(R.itens.onde("Fusivel1").Y - 14) < 0.3, "fusíveis largados ficam no chão do andar certo")
usar("Fusivel1", B)
usar("Fusivel2", B)
usar("Fusivel3", A)
ANDAR(0.3)
check(ESTADO.capitulo.texto == "obj_caixa", "com os três, o objetivo vira a caixa")
usar("caixa", A)
check(R.cap.etapa == "fusiveis", "falta o que está com o colega")
usar("caixa", B)
check(R.cap.etapa == "gravacoes" and not porta("seguranca").trancada and luz("seguranca"), "três fusíveis: a sala de segurança abre")

-- 4. fitas
usar("gravador", A)
check(ACHAR("fita", A) and ACHAR("fita", A).i == 1 and ACHAR("fita", A).valor == R.cap.codigo[1], "fita 1 para quem está na sala")
ANDAR(2)
IR(A, Vector3.new(0, 3, 30))
ANDAR(2)
check(ACHAR("fita_fim").visto == false and R.cap.fitas[1] ~= true, "fita sem ninguém olhando não conta")
IR(B, Vector3.new(50, 3, 10))
for i = 1, 3 do
	usar("gravador", A)
	ANDAR(Config.CAPITULO.GRAVACAO_S + 0.2)
	check(ACHAR("fita_fim").i == i and ACHAR("fita_fim").visto, "fita " .. i .. " vista até o fim")
end
check(R.cap.etapa == "codigo" and R.cap.codigo[3] == 3, "terceira fita: N + 1 pessoas")
check(ESTADO.capitulo.codigo[1] == R.cap.codigo[1], "números vistos aparecem para todos")

-- 5. código
usar("teclado", A)
check(ACHAR("teclado", A) ~= nil, "o teclado abre")
local c = R.cap.codigo
check(P.acao(A, "codigo", { (c[1] + 1) % 10, c[2], c[3] }) == false and ACHAR("teclado_erro", A).motivo == "errado", "código errado não abre")
check(P.acao(A, "codigo", { 1, 2 }) == false and P.acao(A, "codigo", "123") == false and P.acao(A, "codigo", { 1.5, 2, 3 }) == false, "pedido malformado é recusado")
check(P.acao(A, "codigo", { c[1], c[2], c[3] }) == true and R.cap.etapa == "imitacao", "código certo: antes do elevador, a imitação")
check(H.hotel.grades.elev2.CanCollide == true, "a grade do elevador continua fechada")
local RC = Config.IMITACAO.RODA
ANDAR(RC.APAGA + RC.ESPERA + 0.3)
for _, f in ipairs(R.reflexos.st.figuras) do
	if f.falso then
		IR(B, f.pos + Vector3.new(0, 3, 4))
		USAR(f.prompt, B)
	end
end
ANDAR(RC.REVELA + 0.2)
check(R.cap.etapa == "elevador" and R.cap.descobriu, "acharam a imitação: o elevador abre")
check(H.hotel.grades.elev2.CanCollide == false, "a grade do elevador abre")

-- 6. elevador
IR(A, Vector3.new(35, 3, 40))
ANDAR(2)
check(R.elev.fase == "aberto", "espera quem falta")
IR(B, Vector3.new(36, 3, 39))
ANDAR(1.6)
check(R.elev.fase == "fechando" and H.hotel.grades.elev2.CanCollide == true, "todos dentro: a grade fecha")
ANDAR(Config.CAPITULO.ELEVADOR_FECHA + Config.CAPITULO.ELEVADOR_DESCE + 0.4)
check(A.Character.PrimaryPart.Position.Y < -9 and B.Character.PrimaryPart.Position.Y < -9 and R.cap.etapa == "fuga", "os dois chegam à garagem")
check(H.hotel.grades.elev2s.CanCollide == false and not porta("corta_fogo").trancada and luz("garagem"), "garagem acesa e aberta")

-- 7. portão e fuga
usar("alavanca", A)
ANDAR(2)
local meio = R.cap.portao
check(R.alav == A and meio > 0.05 and ESTADO.capitulo.alavanca == 1, "segurar a alavanca levanta o portão")
usar("alavanca", B)
check(ACHAR("aviso", B) and R.alav == A, "um de cada vez")
check(P.acao(A, "soltar") == true, "soltar")
ANDAR(1)
check(R.cap.portao < meio, "solto, o portão desce")
usar("alavanca", B)
local provocou = false
ANDAR(Config.CAPITULO.PORTAO_S + 2, function() if ACHAR("final") then provocou = true end return R.cap.portao >= 1 end)
check(provocou and R.cap.portao >= 1 and ACHAR("portao_aberto") ~= nil, "no meio ele vem; no fim o portão fica aberto")
check(H.hotel.portao.colisao.Position.Y > 0, "a passagem fica livre")
IR(B, Vector3.new(143, -4, 20))
ANDAR(0.3)
check(P.estado(B) == "fugiu" and ACHAR("alguem_fugiu").primeiro == true, "o primeiro a sair dispara a contagem")
IR(A, Vector3.new(143, -4, 18))
ANDAR(0.4)
check(P.r.fase == "FIM" and P.r.resultado == "vitoria", "todos fora: vitória")
local f = ACHAR("fim", A)
check(f and f.fugiu and f.total > 40 and #f.linhas >= 3, "recompensa com as parcelas (" .. tostring(f and f.total) .. ")")
for _, l in ipairs(f.linhas) do check(Textos.TEXTOS[l.chave] ~= nil, "parcela com texto: " .. l.chave) end
check(loja.dados.j_1 and loja.dados.j_1.fichas == f.total and loja.dados.j_1.fugas == 1 and A:GetAttribute("Fichas") == f.total, "progresso gravado")
check(M.ia.estado == "OCULTO", "ele some no fim")

-- todo texto que o servidor pediu existe nos dois idiomas
for _, e in ipairs(EVENTOS) do
	local ev = e[2]
	if ev.tipo == "aviso" then check(Textos.TEXTOS["av_" .. ev.chave] ~= nil, "aviso com texto: " .. ev.chave) end
	if ev.tipo == "objetivo" then check(Textos.TEXTOS[ev.chave] ~= nil, "objetivo com texto: " .. ev.chave) end
end
check(Textos.alto("Capítulo 1: fusível, ação, você") == "CAPÍTULO 1: FUSÍVEL, AÇÃO, VOCÊ", "maiúsculas com acento")
for k, l in pairs(Textos.TEXTOS) do
	check(#l == 2 and #l[1] > 0 and #l[2] > 0, "texto nos dois idiomas: " .. k)
	local function vars(s) local t = {} for v in s:gmatch("{(%w+)}") do t[#t + 1] = v end table.sort(t) return table.concat(t, ",") end
	check(vars(l[1]) == vars(l[2]), "mesmas variáveis nos dois idiomas: " .. k)
end
check(#H.diagnostico.erros == 0, "nenhum erro nos laços: " .. table.concat(H.diagnostico.erros, " | "))
FIM()

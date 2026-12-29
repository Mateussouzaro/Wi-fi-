-- Telas do LAST BUS para tests/gui_render.js (Story: LASTBUS-TESTES): joga um pedaço da viagem no simulador e fotografa a interface de verdade.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
dofile("tests/ui_layout.lua")
QUADROS_POR_S = 15
local QUAL = os.getenv("APARELHO") or "toque"
local T = ({ toque = { 800, 360, topo = 58 }, pequeno = { 667, 375, topo = 58 }, teclado = { 1366, 768, topo = 58 }, controle = { 1920, 1080, topo = 58 } })[QUAL]
local ap = QUAL == "pequeno" and "toque" or QUAL
PALCO.subir({ semente = 7 })
local bia, leo, duda = JOGADOR(501, "Bia"), JOGADOR(502, "Leonardo_BR"), JOGADOR(503, "Duda")
LIGAR_APARELHO(bia, ap, T[1], T[2], T.topo)
local d = RODAR_CLIENTE()
local n = 0
local function foto(nome)
	n = n + 1
	ANDAR(0.15)
	FOTO(string.format("%s-%02d-%s", QUAL, n, nome), T)
end
local N = CLI("Nucleo")
ANDAR(1)
foto("abertura")
CLICAR(GUI("Jogar"))
PEDE(leo, "prof", "mecanico")
PEDE(duda, "prof", "navegador")
ANDAR(2)
foto("rodoviaria")
USAR(bia, "ESCOLHER PROFISSÃO") ANDAR(0.4)
foto("profissoes")
CLI("Paineis").fechar(true)
PEDE(bia, "prof", "motorista")
IR(bia, Onibus.paraMundo(8.4, 0, -18.4)) ANDAR(0.4)
foto("porta")
PEDE(bia, "porta", "F") EMBARCAR(bia, "F") ANDAR(8)
foto("passageiro")
USAR(bia, "DIRIGIR") ANDAR(1)
foto("volante")
for _, q in ipairs({ leo, duda }) do EMBARCAR(q, "F") end
PEDE(bia, "porta", "F")
PARTE(bia)
ANDAR(0.6)
-- só o acelerador: quem vira é a direção automática
local Pil = CLI("Piloto")
local function pisa(cond)
	PILOTO = nil
	N.config.automatica = true
	if ap == "teclado" then TECLA("W", true) elseif ap == "controle" then FIRE(UIS.InputChanged, { KeyCode = Enum.KeyCode.ButtonR2, UserInputType = Enum.UserInputType.Gamepad1, Position = Vector3.new(0, 0, 1) }, false) end
	ATE(70, function() CLI("Entrada").toque.acel = ap == "toque" return cond() end, 1 / 60)
end
pisa(function() return Onibus.e.s > 560 end)
foto("dirigindo")
if QUAL == "toque" then -- as telas do ônibus são iguais em qualquer aparelho
	CAM.CFrame = CFrame.new(Onibus.paraMundo(0, 8, -14))
	CLI("OnibusTelas").passo(0.1)
	for nome, t in pairs(CLI("OnibusTelas")._telas()) do FOTO_PLACA("onibus-" .. nome, t.g, t.w, t.h) end
end
CLI("Paineis").abrir("mapa") ANDAR(0.4) PEDE(leo, "vota", "B") ANDAR(0.3)
foto("mapa")
CLI("Paineis").fechar(true)
Pil.escolher("a") -- a turma votou no mercado, mas quem dirige decide: posto
FIRE(H.remotos.Evento.OnClientEvent, { t = "perigo", tipo = "rajada", titulo = "RAJADA DE VENTO", dica = "Vem da esquerda: tire o pé", em = 3, livre = "ESQUERDA" })
ANDAR(0.4)
foto("perigo")
CLI("Paineis").abrir("equipe") ANDAR(0.3) foto("equipe") CLI("Paineis").fechar(true)
CLI("Paineis").abrir("opcoes") ANDAR(0.3) foto("opcoes") CLI("Paineis").fechar(true)
CLI("Paineis").abrir("ajuda") ANDAR(0.3) foto("ajuda") CLI("Paineis").fechar(true)
for i = -4, 24 do Mapa.monta(i) end
local _, sp, alvo = DESVIO_PARADA("A")
pisa(function() return Pil.escolha ~= nil and Pil.escolha.tipo == "parada" and Onibus.e.s > 1500 end)
foto("parada")
pisa(function() return Pil.chegou ~= nil end)
CLI("Entrada").toque.acel = false
ESTACIONA(bia) ANDAR(0.6)
PEDE(bia, "levanta") ANDAR(0.4)
USAR(bia, "ESTOQUE") ANDAR(0.4)
if not N.painel then CLI("Paineis").abrir("estoque") ANDAR(0.3) end
foto("estoque")
CLI("Paineis").fechar(true)
DESCER(bia, "F") ANDAR(1)
foto("posto")
assert(USAR(bia, "GIRAR A MANIVELA") and DE(bia).mao == "galao", "a foto do galão precisa do galão na mão") ANDAR(0.5)
foto("galao")
CLI("Hud").frases(true) ANDAR(0.2)
foto("frases")
CLI("Hud").frases(false)
for _, k in ipairs({ "agua", "comida", "atadura" }) do J.da(DE(bia), k) end
IR(leo, HRP(bia).Position + Vector3.new(4, -3, 0)) ANDAR(0.3)
CLI("Hud").mochila() ANDAR(0.15)
foto("mochila")
DE(bia).e.vida, DE(bia).e.fome, DE(bia).e.sede = 24, 12, 30
ANDAR(1.2)
foto("ferida")
DE(bia).e.vida = 0
ANDAR(1.2)
foto("caida")
ESTADO:SetAttribute("Chamada", true) ESTADO:SetAttribute("ChamadaAte", MOCK_TIME + 24) ESTADO:SetAttribute("Faltam", "501,503")
for _ = 1, 4 do CLI("Hud").passo() CLI("Hud").quadro() end
FOTO(QUAL .. "-20-chamada", T)
local function lista(venceu)
	return { t = "fim", venceu = venceu, motivo = venceu and "vitoria" or "onibus", km = venceu and 10 or 6.4, tempo = 341, juntos = 3, total = 3, jogadores = {
		{ uid = 501, nome = "Bia", titulo = "Quem deu a CNH?", frase = "Bateu em tudo que não saiu da frente", prof = "motorista", xp = 185, total = 420, chegou = venceu },
		{ uid = 502, nome = "Leonardo_BR", titulo = "Mecânico do milagre", frase = "Consertou o motor com barbante", prof = "mecanico", xp = 140, total = 140, chegou = venceu },
		{ uid = 503, nome = "Duda", titulo = "Último a embarcar", frase = "Só entra quando a porta está fechando", prof = "navegador", xp = 95, total = 310, chegou = venceu } } }
end
ESTADO:SetAttribute("Fase", "fim") ESTADO:SetAttribute("FimAte", MOCK_TIME + 25)
DE(bia).e.vida = 80
CLI("Paineis").mostrarFim(lista(true))
N.escondido = true
ANDAR(0.05) CLI("Hud").passo() CLI("Paineis").passo()
FOTO(QUAL .. "-21-vitoria", T)
CLI("Paineis").mostrarFim(lista(false)) CLI("Paineis").passo()
FOTO(QUAL .. "-22-derrota", T)
for k, v in pairs(d.falhas) do print("FALHA", k, (tostring(v):sub(1, 600))) end
FOTOS_IMPRIMIR()

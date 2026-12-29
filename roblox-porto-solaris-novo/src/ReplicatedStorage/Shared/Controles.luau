-- Controles na tela (celular) e DRIFT: os números e as contas, sem Instances, para o DriveController (botões,
-- motores, esterço, freio de mão), o DriveHUD (HUD compacta enquanto os botões aparecem) e os testes
-- (tests/test_controles.lua). Tudo o que dá para ajustar está nas tabelas em MAIÚSCULAS abaixo.
--
--   botões       ACELERAR, FREIO/RÉ e DRIFT à direita; ◀ e ▶ à esquerda. Só para quem dirige o próprio carro num
--                aparelho de toque, com a opção "Botões" (Configurações do Diário); o joystick do Roblox some.
--   DRIFT        segurado acima de DRIFT.VEL_MIN, as rodas de trás perdem aderência (a traseira escorrega na curva);
--                soltando, ela volta aos poucos. Teclado: Espaço; controle: B.
--
-- Unidades: tamanhos em pontos da tela (o Roblox escala para o celular), velocidades em studs/s (a HUD mostra como
-- km/h), tempos em segundos, ângulos em graus. Direção: -1 = esquerda, +1 = direita (como VehicleSeat.SteerFloat).
local Controles = {}

-- ===================================================================================== ajustes

--- Opção do save (PlayerData.PREFS, ação "Prefs"): true = botões na tela, false = o joystick do Roblox.
Controles.PREF = "botoes"
--- Quem nunca mexeu na opção (ou ainda não carregou): botões.
Controles.PADRAO = true
--- Nome do ScreenGui dos botões (o Livro.client esconde ele com o livro aberto).
Controles.GUI = "ControlesToque"
--- Atributo do jogador (só neste cliente): true enquanto os botões estão na tela (o DriveHUD fica compacto).
Controles.ATRIBUTO = "ControlesNaTela"
--- Atributo do assento (só neste cliente): quanto o DRIFT está pegando (0..1), para a fumaça do EfeitosCarro.
Controles.ATRIBUTO_DRIFT = "Drift"

--- Os botões de dirigir (pontos). Cada um preso num canto de baixo da área segura da tela.
Controles.BOTOES = {
	MARGEM = 14, -- distância das bordas (de baixo e do lado)
	ESPACO = 10, -- entre dois botões vizinhos
	ACELERAR = Vector2.new(104, 136), -- o pedal maior, no canto de baixo à direita
	FREIO = Vector2.new(96, 80), -- à esquerda do ACELERAR
	DRIFT = Vector2.new(96, 72), -- em cima do FREIO, perto do polegar que acelera
	SETA = Vector2.new(96, 96), -- ◀ e ▶, lado a lado no canto de baixo à esquerda
	TEXTO = 16, -- tamanho do texto dos pedais
	TEXTO_DRIFT = 20,
	TRANSPARENCIA = 0.5, -- fundo solto (0 = opaco, 1 = invisível)
	TRANSPARENCIA_APERTADO = 0.12, -- fundo apertado (aceso, na cor do botão)
	BORDA = 2, -- espessura da borda solta
	BORDA_APERTADO = 3.5,
	--- Um dedo que escorrega para fora do botão só solta depois de passar isto da borda (o polegar mexe um pouco).
	FOLGA = 24,
	--- Pedais (ACELERAR, FREIO/RÉ, DRIFT): o polegar que escorrega segura o mesmo pedal até isto fora da borda e
	--- depois solta; nunca passa para outro pedal (BUG-DIRECAO-2: o polegar do ACELERAR caía no FREIO ou no DRIFT).
	FOLGA_PEDAL = 16,
	--- Só estes rolam de um para o outro com o dedo na tela (◀ e ▶).
	ROLA = { Esquerda = true, Direita = true },
	SETA_TAMANHO = 34, -- comprimento de cada traço da seta desenhada (pontos)
	SETA_GROSSURA = 9,
}

--- O DriveHUD (CHAMAR CARRO, VIRAR CARRO e GUARDAR; o SAIR pequeno fica escondido: o ENTRAR/SAIR grande faz o mesmo) numa fileira em cima, à direita, enquanto os botões de
--- dirigir estão na tela (o painel de sempre ficaria por cima dos pedais).
Controles.HUD = {
	MARGEM = 12, -- da borda direita
	TOPO = 64, -- do topo: abaixo do dinheiro da loja e do recado do servidor
	LARGURA = 80, -- cada botão
	ALTURA = 48,
	ESPACO = 6,
	TEXTO = 14,
	--- O velocímetro, o painel e as dicas do controle são atualizados no máximo a cada INTERVALO segundos (~10 Hz),
	--- não a cada quadro.
	INTERVALO = 0.1,
}

--- ENTRAR / SAIR (Story: BOTAO-ENTRAR): um botão grande do DriveHUD, preso no canto de baixo à direita da área
--- segura, à esquerda do DRIFT e na altura dele (Controles.botaoEntrar): não cobre os pedais, a fileira de cima nem
--- o velocímetro. A pé, a até DISTANCIA studs do próprio carro com o banco livre: ENTRAR (pede "Enter" ao servidor,
--- que confere tudo de novo: Controles.podeEntrar). Sentado no próprio carro: SAIR (o mesmo do SAIR de antes: pula).
--- No resto some. A pé, perto do carro, TECLAS também entram (E no teclado, X no controle: X só chama o carro
--- dirigindo); com um botão do Roblox (ProximityPrompt, a Vitrine) na tela, E e X ficam com ele.
Controles.ENTRAR = {
	LARGURA = 112, -- pontos (alvo de toque bem acima de 44)
	ALTURA = 72,
	TEXTO = 20,
	DISTANCIA = 20, -- studs do personagem ao banco do carro para o ENTRAR aparecer
	FOLGA_SERVIDOR = 6, -- o servidor aceita até DISTANCIA + isto (o personagem andou enquanto o pedido viajava)
	TECLAS = { Enum.KeyCode.E, Enum.KeyCode.ButtonX },
	ACAO = "EntrarCarro", -- nome da ação no ContextActionService
	DICA = "X", -- letra da dica no botão quando a última entrada é um controle (a cor é a do X em DICAS)
	DICA_TAMANHO = 22, -- círculo da dica (pontos), à esquerda do texto
}

--- Controle (gamepad), só enquanto dirige: X = CHAMAR, Y = VIRAR, ↓ (D-pad) = GUARDAR, as mesmas funções dos botões
--- do DriveHUD. B é o DRIFT (DriveController) e A é o pulo do Roblox (sai do carro).
Controles.ACAO_CONTROLE = "CarroControle" -- nome da ação no ContextActionService
Controles.CONTROLE = {
	{ tecla = Enum.KeyCode.ButtonX, acao = "Chamar" },
	{ tecla = Enum.KeyCode.ButtonY, acao = "Virar" },
	{ tecla = Enum.KeyCode.DPadDown, acao = "Guardar" },
}
--- Dicas no HUD quando a última entrada é um controle: a letra do botão (glifo desenhado, sem imagem de fora), a cor
--- dele e o que faz. seta = true: o ↓ do D-pad, desenhado com dois traços (não depende da fonte).
Controles.DICAS = {
	TAMANHO = 24, -- círculo da letra (pontos)
	LETRA = 15, -- tamanho da letra no círculo
	TEXTO = 15, -- tamanho do texto ao lado
	LARGURA_LETRA = 9.5, -- largura estimada de cada letra do texto (para o espaço de cada dica)
	ESPACO = 12, -- entre duas dicas
	MARGEM = 8, -- dentro da faixa
	ACIMA = 8, -- distância acima do velocímetro
	itens = {
		{ letra = "A", texto = "Sair", cor = Color3.fromRGB(96, 200, 90) },
		{ letra = "B", texto = "Drift", cor = Color3.fromRGB(230, 80, 70) },
		{ letra = "X", texto = "Chamar", cor = Color3.fromRGB(60, 140, 240) },
		{ letra = "Y", texto = "Virar", cor = Color3.fromRGB(240, 200, 50) },
		{ letra = "", texto = "Guardar", cor = Color3.fromRGB(150, 156, 170), seta = true },
	},
}

--- TV (GuiService:IsTenFootInterface()): o HUD e a loja ficam maiores, lidos do sofá. As margens da área segura
--- (ScreenInsets) continuam as mesmas.
Controles.TV = { ESCALA = 1.35 }

--- Loja (Shop.client): tamanho de cada amostra de cor da pintura. Alvo de toque de pelo menos 44 x 44 pontos.
Controles.LOJA = { AMOSTRA = Vector2.new(48, 44) }

--- Toque preso (BUG-DIRECAO-2): o celular pode perder o fim de um toque. Um botão segurado por um toque que não diz
--- mais Begin/Change e não deu notícia (começo ou movimento) há PRESO segundos é solto. Dedo parado não é solto.
Controles.TOQUE = { PRESO = 1.5 }

--- Esterço das rodas da frente.
Controles.DIRECAO = {
	ANGULO_DEVAGAR = 32, -- graus parado/devagar (o de sempre)
	ANGULO_RAPIDO = 8, -- graus na velocidade máxima (o de sempre)
	ANGULO_DRIFT = 22, -- graus na velocidade máxima com o DRIFT todo (para a traseira sair na curva)
	RAMPA = 3.5, -- botão ◀/▶: quanto a direção anda por segundo (1 = toda virada): ~0,29 s até o fim
	VOLTA = 7, -- soltou (ou trocou de lado): quanto volta ao centro por segundo
}

--- DRIFT (freio de mão): a traseira solta.
Controles.DRIFT = {
	VEL_MIN = 25, -- studs/s no chão: abaixo disto o DRIFT não faz nada (e o Espaço sai do carro, como antes)
	ADERENCIA_TRASEIRA = 0.3, -- multiplicador do atrito das rodas de trás com o DRIFT segurado (1 = normal)
	ENTRA = 0.12, -- segundos para a traseira soltar toda
	RECUPERA = 0.6, -- segundos para a traseira voltar ao normal depois de soltar o DRIFT
	ATRITO_PADRAO = 2.2, -- atrito de fábrica das rodas (CarBuilder), se a roda não disser o dela
	PASSO_ATRITO = 0.02, -- só troca o atrito da roda quando o multiplicador muda mais que isto (menos trabalho)
	--- Contra-esterço: com a traseira saindo, a direção vira um pouco para onde o carro está indo (no celular é
	--- difícil corrigir rápido com dois botões). Vale com o DRIFT pegando (e enquanto a traseira volta).
	CONTRA_GANHO = 0.8, -- direção por "seno do ângulo de escorregamento"
	CONTRA_LIMITE = 0.45, -- no máximo isto da direção (0..1)
	CONTRA_ZONA = 4, -- graus de escorregamento sem ajuda nenhuma
}

-- ===================================================================================== contas

export type Botao = { nome: string, canto: string, x: number, y: number, w: number, h: number, texto: string, seta: number? }

--- Os 5 botões: nome (chave no estado), canto ("direita"/"esquerda", embaixo), x/y = distância do lado e de baixo
--- até o botão, w/h = tamanho, texto, seta (-1 = ◀, +1 = ▶).
function Controles.botoes(): { Botao }
	local B = Controles.BOTOES
	local m, e = B.MARGEM, B.ESPACO
	local a, f, d, s = B.ACELERAR, B.FREIO, B.DRIFT, B.SETA
	return {
		{ nome = "Acelerar", canto = "direita", x = m, y = m, w = a.X, h = a.Y, texto = "ACELERAR" },
		{ nome = "Freio", canto = "direita", x = m + a.X + e, y = m, w = f.X, h = f.Y, texto = "FREIO\nRÉ" },
		{ nome = "Drift", canto = "direita", x = m + a.X + e, y = m + f.Y + e, w = d.X, h = d.Y, texto = "DRIFT" },
		{ nome = "Esquerda", canto = "esquerda", x = m, y = m, w = s.X, h = s.Y, texto = "", seta = -1 },
		{ nome = "Direita", canto = "esquerda", x = m + s.X + e, y = m, w = s.X, h = s.Y, texto = "", seta = 1 },
	}
end

--- Onde um botão fica numa área de w x h pontos: x, y (canto de cima à esquerda), largura, altura.
function Controles.retangulo(b: Botao, w: number, h: number): (number, number, number, number)
	local x = b.canto == "direita" and (w - b.x - b.w) or b.x
	return x, h - b.y - b.h, b.w, b.h
end

--- O botão ENTRAR/SAIR no formato dos de dirigir (para Controles.retangulo): à esquerda do DRIFT, na altura dele.
function Controles.botaoEntrar(): Botao
	local B, En = Controles.BOTOES, Controles.ENTRAR
	local x = B.MARGEM + B.ACELERAR.X + B.ESPACO + B.FREIO.X + B.ESPACO
	return { nome = "EntrarSair", canto = "direita", x = x, y = B.MARGEM + B.FREIO.Y + B.ESPACO, w = En.LARGURA, h = En.ALTURA, texto = "ENTRAR" }
end

--- O que o botão mostra: "Sair" sentado no próprio carro; "Entrar" a pé (vivo, sem banco) com o próprio carro a até
--- DISTANCIA studs e o banco dele livre; nil (escondido) no resto.
function Controles.estadoEntrar(noMeuCarro: boolean, aPe: boolean, distancia: number?, bancoLivre: boolean): string?
	if noMeuCarro then
		return "Sair"
	end
	if aPe and bancoLivre and distancia ~= nil and distancia <= Controles.ENTRAR.DISTANCIA then
		return "Entrar"
	end
	return nil
end

--- O servidor confere o pedido "Enter": true, ou false e o porquê ("dono", "personagem", "distancia", "ocupado").
function Controles.podeEntrar(dono: any, userId: number, distancia: number, ocupado: boolean, aPe: boolean): (boolean, string?)
	local En = Controles.ENTRAR
	if dono ~= userId then
		return false, "dono"
	elseif not aPe then
		return false, "personagem"
	elseif distancia > En.DISTANCIA + En.FOLGA_SERVIDOR then
		return false, "distancia"
	elseif ocupado then
		return false, "ocupado"
	end
	return true, nil
end

--- Botões apertados ({ Acelerar = true, ... }) -> acelerador (-1..1), direção pedida (-1, 0, 1) e DRIFT.
--- Os dois pedais juntos se anulam (como W + S no teclado), assim como ◀ e ▶.
function Controles.eixos(estado: { [string]: boolean }): (number, number, boolean)
	local t = (estado.Acelerar and 1 or 0) - (estado.Freio and 1 or 0)
	local s = (estado.Direita and 1 or 0) - (estado.Esquerda and 1 or 0)
	return t, s, estado.Drift == true
end

--- Direção dos botões com rampa: anda de atual para alvo, RAMPA por segundo saindo do centro e VOLTA por segundo
--- voltando a ele (soltou ou trocou de lado). Nunca passa de -1..1.
function Controles.rampaDirecao(atual: number, alvo: number, dt: number): number
	local D = Controles.DIRECAO
	local dif = alvo - atual
	if dif == 0 then
		return atual
	end
	local saindo = alvo ~= 0 and atual * alvo >= 0
	local passo = (saindo and D.RAMPA or D.VOLTA) * dt
	if math.abs(dif) <= passo then
		return math.clamp(alvo, -1, 1)
	end
	return math.clamp(atual + math.sign(dif) * passo, -1, 1)
end

--- Esterço máximo (graus) para a fração da velocidade máxima (0..1) e a perda de aderência da traseira (0..1).
--- Sem DRIFT (perda 0) é a conta de sempre: 32° parado, 8° na máxima.
function Controles.anguloMaximo(frac: number, perda: number): number
	local D = Controles.DIRECAO
	local f = math.clamp(frac, 0, 1)
	local normal = D.ANGULO_DEVAGAR + (D.ANGULO_RAPIDO - D.ANGULO_DEVAGAR) * f
	local drift = D.ANGULO_DEVAGAR + (D.ANGULO_DRIFT - D.ANGULO_DEVAGAR) * f
	return normal + (drift - normal) * math.clamp(perda, 0, 1)
end

--- Multiplicador do atrito das rodas de trás no próximo quadro. Com o DRIFT segurado e o carro a pelo menos VEL_MIN
--- (rapidez no chão) vai até ADERENCIA_TRASEIRA em ENTRA s; senão volta a 1 em RECUPERA s. Preso em
--- ADERENCIA_TRASEIRA..1.
function Controles.aderenciaTraseira(atual: number, drift: boolean, rapidez: number, dt: number): number
	local R = Controles.DRIFT
	local A = R.ADERENCIA_TRASEIRA
	local m = math.clamp(atual, A, 1)
	if drift and rapidez >= R.VEL_MIN then
		return math.max(A, m - (1 - A) / R.ENTRA * dt)
	end
	return math.min(1, m + (1 - A) / R.RECUPERA * dt)
end

--- Quanto o DRIFT está pegando: 0 (atrito normal) .. 1 (ADERENCIA_TRASEIRA).
function Controles.perda(mult: number): number
	local A = Controles.DRIFT.ADERENCIA_TRASEIRA
	return math.clamp((1 - mult) / (1 - A), 0, 1)
end

--- Contra-esterço (somado à direção): lateral = velocidade para a direita do carro, frente = velocidade para a
--- frente (studs/s), perda = Controles.perda. Escorregando para a esquerda do carro (traseira saindo para a
--- direita) vira para a esquerda, para onde ele vai. Só andando para a frente acima de VEL_MIN.
function Controles.contraEsterco(lateral: number, frente: number, perda: number): number
	local R = Controles.DRIFT
	if perda <= 0 or frente <= 0 then
		return 0
	end
	local rapidez = math.sqrt(lateral * lateral + frente * frente)
	if rapidez < R.VEL_MIN then
		return 0
	end
	local seno = lateral / rapidez
	if math.deg(math.asin(math.abs(seno))) < R.CONTRA_ZONA then
		return 0
	end
	return math.clamp(R.CONTRA_GANHO * seno, -R.CONTRA_LIMITE, R.CONTRA_LIMITE) * math.clamp(perda, 0, 1)
end

--- Espaço no teclado: freio de mão a partir de VEL_MIN; abaixo, o Roblox recebe (pula, sai do carro, como antes).
function Controles.espacoFreia(rapidez: number): boolean
	return rapidez >= Controles.DRIFT.VEL_MIN
end

--- Diagnóstico do dono (BUG-DIRECAO-3): texto no canto de cima à esquerda (dentro da área segura), só para o dono do
--- jogo e só dirigindo, com o que a física do carro recebe. ATIVO = false desliga.
Controles.DIAG = { ATIVO = true, HZ = 5, TEXTO = 12, X = 8, Y = 8, LARGURA = 260, ALTURA = 132 }

--- É o dono do jogo? criadorId = game.CreatorId; ehGrupo = jogo de grupo; donoGrupo = UserId do dono do grupo (ou nil).
function Controles.ehDono(userId: any, criadorId: any, ehGrupo: boolean, donoGrupo: any): boolean
	if type(userId) ~= "number" or userId <= 0 then
		return false
	end
	if ehGrupo then
		return donoGrupo == userId
	end
	return criadorId == userId
end

--- As linhas do diagnóstico. d: steer, alvo/atual = { FL, FR } (graus), atrito = { RL, RR }, drift (bool), perda,
--- motores = { FL, FR, RL, RR } (AngularVelocity), vel (studs/s), guinada (graus/s), toques = { nomes }.
function Controles.textoDiag(d: any): string
	local function n(v)
		return tonumber(v) or 0
	end
	local a, c, f, m = d.alvo or {}, d.atual or {}, d.atrito or {}, d.motores or {}
	return table.concat({
		string.format("steer %+.2f", n(d.steer)),
		string.format("servo alvo FL %+.1f FR %+.1f", n(a[1]), n(a[2])),
		string.format("servo atual FL %+.1f FR %+.1f", n(c[1]), n(c[2])),
		string.format("atrito RL %.2f RR %.2f", n(f[1]), n(f[2])),
		string.format("drift %s perda %.2f", d.drift and "SIM" or "nao", n(d.perda)),
		string.format("motor E %.1f/%.1f D %.1f/%.1f", n(m[1]), n(m[3]), n(m[2]), n(m[4])),
		string.format("vel %.1f guinada %+.1f/s", n(d.vel), n(d.guinada)),
		"toques " .. (d.toques and #d.toques > 0 and table.concat(d.toques, ",") or "-"),
	}, "\n")
end

-- as entradas que fazem o Roblox trocar para os controles de computador (as mesmas do ControlModule)
local COMPUTADOR = {
	[Enum.UserInputType.Keyboard] = true,
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.MouseButton2] = true,
	[Enum.UserInputType.MouseButton3] = true,
	[Enum.UserInputType.MouseWheel] = true,
	[Enum.UserInputType.MouseMovement] = true,
	[Enum.UserInputType.Gamepad1] = true,
	[Enum.UserInputType.Gamepad2] = true,
	[Enum.UserInputType.Gamepad3] = true,
	[Enum.UserInputType.Gamepad4] = true,
	[Enum.UserInputType.Gamepad5] = true,
	[Enum.UserInputType.Gamepad6] = true,
	[Enum.UserInputType.Gamepad7] = true,
	[Enum.UserInputType.Gamepad8] = true,
}

--- Modo de entrada depois da última entrada do jogador: "toque" (tocou na tela) ou "computador" (teclado, mouse ou
--- controle; um celular com controle ligado também). Outras entradas não trocam o modo.
function Controles.modoEntrada(atual: string, tipo: any): string
	if tipo == Enum.UserInputType.Touch then
		return "toque"
	elseif COMPUTADOR[tipo] then
		return "computador"
	end
	return atual
end

--- Controle (gamepad) conectado como última entrada.
function Controles.ehControle(tipo: any): boolean
	return tipo ~= nil and string.find(tostring(tipo), "Gamepad%d") ~= nil
end

-- as entradas que escondem as dicas do controle (toque, teclado, mouse)
local SEM_DICAS = {
	[Enum.UserInputType.Touch] = true,
	[Enum.UserInputType.Keyboard] = true,
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.MouseButton2] = true,
	[Enum.UserInputType.MouseButton3] = true,
	[Enum.UserInputType.MouseWheel] = true,
	[Enum.UserInputType.MouseMovement] = true,
}

--- Dicas do controle no HUD depois da última entrada: controle mostra; toque, teclado e mouse escondem; outras
--- entradas não mudam (atual).
function Controles.dicasControle(atual: boolean, tipo: any): boolean
	if Controles.ehControle(tipo) then
		return true
	elseif SEM_DICAS[tipo] then
		return false
	end
	return atual
end

--- Atualização em intervalos (o HUD a ~10 Hz): soma dt ao acumulado; devolve se é hora de atualizar e o novo
--- acumulado. Um quadro longo (engasgo) dá uma atualização só, sem rajada depois.
function Controles.passo(acumulado: number, dt: number, intervalo: number): (boolean, number)
	local a = acumulado + dt
	if a < intervalo then
		return false, a
	end
	return true, math.min(a - intervalo, intervalo * 0.5)
end

--- Escala da tela: Controles.TV.ESCALA numa TV (ten-foot), 1 no resto.
function Controles.escalaTela(tv: boolean): number
	return tv and Controles.TV.ESCALA or 1
end

--- Se os botões aparecem: dirigindo o próprio carro, no modo toque, com a opção Botões (nil = ainda não carregou:
--- Botões).
function Controles.visivel(dirigindo: boolean, modo: string, prefBotoes: boolean?): boolean
	return dirigindo and modo == "toque" and prefBotoes ~= false
end

--- A opção dos controles nas prefs do save (snapshot do servidor).
function Controles.preferencia(prefs: any): boolean
	if type(prefs) == "table" and type(prefs[Controles.PREF]) == "boolean" then
		return prefs[Controles.PREF]
	end
	return Controles.PADRAO
end

--- Se o ponto (x, y) está no retângulo, com folga (pontos) para fora.
function Controles.dentro(x: number, y: number, rx: number, ry: number, rw: number, rh: number, folga: number?): boolean
	local f = folga or 0
	return x >= rx - f and x <= rx + rw + f and y >= ry - f and y <= ry + rh + f
end

--- No começo de um toque que o Roblox deu num botão: quanto o ponto está fora do retângulo do botão (0, 0 se
--- dentro). Se as contas de coordenada discordarem (inset do topo diferente), a diferença é tirada dos movimentos.
function Controles.ajuste(x: number, y: number, rx: number, ry: number, rw: number, rh: number): (number, number)
	return x - math.clamp(x, rx, rx + rw), y - math.clamp(y, ry, ry + rh)
end

--- Um dedo que segura o botão `atual` se mexeu para (x, y) (já corrigido). rets = { [nome] = { x, y, w, h, canto } }.
--- Devolve o botão que ele segura agora: o mesmo (ainda dentro, com folga; nos pedais, BOTOES.FOLGA_PEDAL), a outra
--- seta em que ele entrou (o polegar rolando de ◀ para ▶; só BOTOES.ROLA rola) ou nil (escorregou para fora: solta).
function Controles.aoMover(atual: string, x: number, y: number, rets: { [string]: { any } }, folga: number): string?
	local r = rets[atual]
	if not r then
		return nil
	end
	local B = Controles.BOTOES
	local rola = B.ROLA[atual] == true
	-- a outra seta, sem folga: ganha de ficar no atual só pela folga
	for nome, o in rets do
		if rola and nome ~= atual and B.ROLA[nome] and o[5] == r[5] and Controles.dentro(x, y, o[1], o[2], o[3], o[4], 0) then
			return nome
		end
	end
	if Controles.dentro(x, y, r[1], r[2], r[3], r[4], rola and folga or math.min(folga, B.FOLGA_PEDAL)) then
		return atual
	end
	return nil
end

--- Se um toque que segura um botão está preso: o estado dele (UserInputState) não é Begin nem Change e ele não dá
--- notícia há `semNoticias` segundos, pelo menos TOQUE.PRESO.
function Controles.toquePreso(estado: any, semNoticias: number): boolean
	return estado ~= Enum.UserInputState.Begin and estado ~= Enum.UserInputState.Change and semNoticias >= Controles.TOQUE.PRESO
end

--- Os dedos na tela: cada toque (chave: o InputObject, o mesmo do começo ao fim do toque) segura no máximo um
--- botão; um botão fica apertado enquanto algum toque o segura. Soltar um toque nunca solta os outros.
function Controles.novosToques()
	local porToque: { [any]: string } = {}
	local t = {}
	function t.aperta(chave: any, botao: string)
		porToque[chave] = botao
	end
	function t.solta(chave: any)
		porToque[chave] = nil
	end
	function t.soltaTudo()
		porToque = {}
	end
	function t.botaoDe(chave: any): string?
		return porToque[chave]
	end
	function t.apertado(botao: string): boolean
		for _, b in porToque do
			if b == botao then
				return true
			end
		end
		return false
	end
	function t.estado(): { [string]: boolean }
		local e = {}
		for _, b in porToque do
			e[b] = true
		end
		return e
	end
	function t.chaves(): { any }
		local l = {}
		for k in porToque do
			table.insert(l, k)
		end
		return l
	end
	function t.quantos(): number
		local n = 0
		for _ in porToque do
			n += 1
		end
		return n
	end
	return t
end

return Controles

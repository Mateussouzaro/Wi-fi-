-- NOITE SEM NATAL: a sequência "pegou" do Sombra, máquina de estados PURA (Story: NOITE-PEGOU). O servidor
-- (Modules/Pegada) chama passo a cada quadro e executa a fase em que entrou; o cliente anima pelos atributos.
-- Fases: INICIO -> AGARRAR -> MORDER -> SOLTAR -> FIM, com tabela de transições explícita. Qualquer fase pode ir direto
-- a FIM (vítima saiu/rodada acabou = "abortou"; passou de cfg.TIMEOUT = "timeout"): nunca fica presa.
-- Estilo "mordida com corte": sem sangue nem gore (pedido do dono; mantém a classificação moderada).
local A = {}

A.FASES = { "INICIO", "AGARRAR", "MORDER", "SOLTAR", "FIM" }
A.TRANSICOES = {
	INICIO = { AGARRAR = true, FIM = true },
	AGARRAR = { MORDER = true, FIM = true },
	MORDER = { SOLTAR = true, FIM = true },
	SOLTAR = { FIM = true },
	FIM = {},
}
local PROXIMA = { INICIO = "AGARRAR", AGARRAR = "MORDER", MORDER = "SOLTAR", SOLTAR = "FIM" }

--- duração normal (s) de uma fase
function A.duracaoFase(fase, cfg)
	if fase == "INICIO" then return 0 end
	return cfg[fase] or 0
end
--- duração total (s) da sequência
function A.duracao(cfg) return cfg.AGARRAR + cfg.MORDER + cfg.SOLTAR end

function A.nova(id, agora)
	return { id = id, fase = "INICIO", inicio = agora, desde = agora, log = {}, motivo = nil }
end

function A.mudar(s, nova, agora, motivo)
	if not (A.TRANSICOES[s.fase] and A.TRANSICOES[s.fase][nova]) then
		error("Abocanhar: transição inválida " .. tostring(s.fase) .. " -> " .. tostring(nova), 2)
	end
	table.insert(s.log, s.fase .. "->" .. nova)
	s.fase, s.desde = nova, agora
	if nova == "FIM" then s.motivo = motivo or "ok" end
end

--- avança a sequência; valido = false aborta. -> lista das fases em que entrou neste passo (em ordem)
function A.passo(s, agora, cfg, valido)
	local ev = {}
	if s.fase == "FIM" then return ev end
	if valido == false then
		A.mudar(s, "FIM", agora, "abortou")
		return { "FIM" }
	end
	if agora - s.inicio >= cfg.TIMEOUT then
		A.mudar(s, "FIM", agora, "timeout")
		return { "FIM" }
	end
	-- recupera fases inteiras num passo longo (desde = horário agendado, sem deriva)
	while s.fase ~= "FIM" and agora - s.desde >= A.duracaoFase(s.fase, cfg) do
		local fim = s.desde + A.duracaoFase(s.fase, cfg)
		A.mudar(s, PROXIMA[s.fase], fim, "ok")
		table.insert(ev, s.fase)
	end
	return ev
end

--- 0..1 dentro da fase atual
function A.progresso(s, agora, cfg)
	local d = A.duracaoFase(s.fase, cfg)
	if d <= 0 then return 1 end
	return math.clamp((agora - s.desde) / d, 0, 1)
end

local function v3(t, k) return Vector3.new(t[1] * k, t[2] * k, t[3] * k) end

--- CFrame da vítima presa: raiz = CFrame dos pés do Sombra (olha para -Z), ini = CFrame inicial do HumanoidRootPart
--- da vítima, k = 0..1 do levantar. Vai da posição inicial até a mão (peito), sempre de frente para a máscara.
function A.segurar(raiz, ini, k, cfg, escala)
	local e = 1 - (1 - math.clamp(k, 0, 1)) ^ 3 -- sai rápido (o bote) e assenta na mão
	local mao = raiz * v3(cfg.MAO, escala)
	local pos = ini.Position:Lerp(mao, e)
	local mascara = raiz * v3(cfg.MASCARA, escala)
	local alvo = Vector3.new(mascara.X, pos.Y + (mascara.Y - pos.Y) * e, mascara.Z)
	if (alvo - pos).Magnitude < 0.05 then return CFrame.new(pos) end
	return CFrame.lookAt(pos, alvo)
end

--- onde o corpo cai: no chão, SOLTAR_DIST à frente dos pés do Sombra
function A.pontoQueda(raiz, cfg, escala)
	return raiz * Vector3.new(0, 0, -cfg.SOLTAR_DIST * escala)
end

--- câmera da vítima: CFrame a cfg.ZOOM.DIST na frente da máscara, olhando para ela (enche a tela)
function A.camera(raiz, cfg, escala)
	local m = raiz * v3(cfg.MASCARA, escala)
	local frente = raiz:VectorToWorldSpace(Vector3.new(0, 0, -1))
	return CFrame.lookAt(m + frente * cfg.ZOOM.DIST, m)
end

--- tremor da câmera (rad) para quem está a `dist` studs; a vítima (dist = 0, vitima = true) treme mais
function A.tremor(dist, cfg, vitima)
	local T = cfg.TREMOR
	if vitima then return T.VITIMA end
	if not dist or dist >= T.RAIO then return 0 end
	return T.PERTO * (1 - dist / T.RAIO)
end

return A

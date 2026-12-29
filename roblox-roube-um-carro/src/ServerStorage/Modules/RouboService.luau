-- Roubo de carros (design/brief.md §5; plan.md §3: stealPrompt/returnCarried/deliver/hit do Chute e Rouba).
-- Story: ROUBE-C. Regras puras em Shared/Roubo; aqui o estado e a ordem segura.
-- Fases: "segurando" (prompt segurado ou remoto IniciarRoubo; o servidor conta Roubo.tempoRoubo) -> "carregando"
-- (miniatura soldada acima do personagem, 70% da velocidade, PRAZO_ENTREGA s) -> "entregando" (só uma vez) -> fim.
-- Volta para o dono se: golpes / toque do dono, morreu, saiu, prazo, área proibida, entrega rápida demais (teleporte).
-- Anti-dupe: tira o uid da vítima -> SALVA a vítima -> só então o uid entra no ladrão (falhou o save = volta à
-- vítima). Dados temporários (sem save) de qualquer lado = recusa. transferido = true impede repetir.
-- Proteções (só nesta sessão do servidor): vítima 45 s, par ladrão/vítima 120 s, recarga do ladrão 20/10 s, escudo,
-- trava do portão, novato 10 min (Roubo.novatoProtegido).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local Roubo = require(RS.Shared.Roubo)
local CarCatalog = require(RS.Shared.CarCatalog)
local GarageBuilder = require(script.Parent.GarageBuilder)

local R = Config.ROUBO
local RouboService = {}
--- Ajustes técnicos: escala/altura da miniatura, distância do toque do dono, golpe, folgas.
RouboService.AJUSTES = { ESCALA_MINI = 0.35, ALTURA_MINI = 3.5, TOQUE = 6, GOLPE_DIST = 8, GOLPE_RECARGA = 0.5,
	FOLGA_SEGURAR = 0.3, FOLGA_DIST = 4 }

local ctx
local roubos = {} -- [ladrao] = estado
local recargaAte, protecaoAte, escudoAte, travaAte, recargaTravaAte, golpeAte = {}, {}, {}, {}, {}, {}
local pares = {} -- ["ladraoId:vitimaId"] = instante do último roubo

function RouboService.iniciar(c) ctx = c end
function RouboService.de(plr) return roubos[plr] end

local function hum(plr)
	local ch = plr.Character
	return ch and ch:FindFirstChildOfClass("Humanoid")
end

--- Até quando a garagem está protegida (escudo, pós-roubo, novato); 0 = não.
function RouboService.protegidoAte(plr, agora: number): number
	local d = ctx.dados.get(plr)
	local t = math.max(protecaoAte[plr] or 0, escudoAte[plr] or 0)
	if d and Roubo.novatoProtegido(d) then t = math.max(t, agora + R.PROTECAO_NOVATO - d.tempoJogo) end
	return t
end

function RouboService.darEscudo(plr, ate: number)
	escudoAte[plr] = math.max(escudoAte[plr] or 0, ate)
	ctx.sujo(plr)
end

--- Campos de proteção para o Estado.
function RouboService.estado(plr, agora: number)
	local d = ctx.dados.get(plr)
	local nov = nil
	if d and Roubo.novatoProtegido(d) then nov = agora + R.PROTECAO_NOVATO - d.tempoJogo end
	return { novatoAte = nov, escudoAte = escudoAte[plr], travaAte = travaAte[plr] }
end

--- Tranca o portão (remoto TrancarPortao). true, duração | false, motivo.
function RouboService.trancar(plr)
	local d = ctx.dados.get(plr)
	if not d then return false, "invalido" end
	local agora = ctx.agora()
	local ok, mot, dur = Roubo.podeTrancar({ agora = agora, nivelPortao = d.upgrades.portao, recargaTravaAte = recargaTravaAte[plr] })
	if not ok then return false, mot end
	travaAte[plr] = agora + dur
	recargaTravaAte[plr] = agora + dur + Config.UPGRADES.PORTAO_RECARGA
	ctx.garagens.trancar(plr, travaAte[plr])
	ctx.aviso(plr, "portao_trancado", "sucesso", { tostring(dur) .. " s" })
	ctx.sujo(plr)
	return true, dur
end

local function progresso(r, fase, agora, resultado)
	ctx.enviar(r.ladrao, "RouboProgresso", { fase = fase, uid = r.uid, carroId = r.def.id, t = agora, total = r.total,
		prazoAte = r.prazoAte, resultado = resultado })
end

--- Começa a segurar (prompt ou remoto). true, tempoRoubo | false, motivo.
function RouboService.comecar(ladrao, uid)
	if type(uid) ~= "string" then return false, "invalido" end
	local reg = ctx.garagens.carro(uid)
	if not reg then return false, "invalido" end
	local vit = reg.plr
	local dl, dv = ctx.dados.get(ladrao), ctx.dados.get(vit)
	if not dl or not dv or not dv.carros[uid] then return false, "invalido" end
	local atual = roubos[ladrao]
	if atual and atual.uid == uid and atual.fase == "segurando" then return true, atual.total end
	if reg.model:GetAttribute("SendoRoubado") and vit ~= ladrao then return false, "invalido" end
	local agora = ctx.agora()
	local pos = ctx.anti.posicao(ladrao)
	local hv = ctx.garagens.de(vit)
	local ok, mot = Roubo.podeRoubar({
		agora = agora, ladraoId = ladrao.UserId, vitimaId = vit.UserId,
		ladrao = { tempoJogo = dl.tempoJogo, carregando = atual ~= nil, recargaAte = recargaAte[ladrao],
			garagemCheia = ctx.garagens.vagaLivre(ladrao) == nil },
		vitima = { tempoJogo = dv.tempoJogo, perdeuNovato = dv.perdeuNovato, protecaoAte = protecaoAte[vit],
			escudoAte = escudoAte[vit], portaoTrancadoAte = travaAte[vit] },
		ultimoRouboPar = pares[ladrao.UserId .. ":" .. vit.UserId],
		dentroGaragem = pos ~= nil and hv ~= nil and GarageBuilder.dentro(hv, pos),
		distancia = pos and (pos - reg.model:GetPivot().Position).Magnitude,
	})
	if not ok then return false, mot end
	local def = CarCatalog.get(dv.carros[uid].id)
	local total = Roubo.tempoRoubo(def.raridade, dv.upgrades.portao)
	dl.perdeuNovato = true -- quem rouba perde a proteção de novato
	local r = { fase = "segurando", ladrao = ladrao, vitima = vit, uid = uid, def = def, inicio = agora,
		fimSegurar = agora + total, total = total, golpesDono = 0, golpesOutros = 0, original = reg.model }
	roubos[ladrao] = r
	reg.model:SetAttribute("SendoRoubado", true)
	ctx.enviar(vit, "RouboAlerta", { ladraoId = ladrao.UserId, ladraoNome = ladrao.DisplayName or ladrao.Name, uid = uid,
		carroId = def.id, garagem = hv and hv.indice })
	progresso(r, "segurando", agora)
	return true, total
end

local function limparCarregar(r)
	if r.mini then r.mini:Destroy() r.mini = nil end
	local h = hum(r.ladrao)
	if h and r.velOriginal then h.WalkSpeed = r.velOriginal end
	if r.morteCon then r.morteCon:Disconnect() end
	r.ladrao:SetAttribute("Carregando", nil)
end

--- Fim do roubo. sucesso = o carro já foi transferido.
local function fim(r, motivo: string, sucesso: boolean?)
	if roubos[r.ladrao] == r then roubos[r.ladrao] = nil end
	local agora = ctx.agora()
	local carregava = r.inicioCarregar ~= nil
	limparCarregar(r)
	if not sucesso then
		local reg = ctx.garagens.carro(r.uid)
		if reg and reg.model == r.original then
			local h = ctx.garagens.de(reg.plr)
			reg.model.Parent = h and h.model:FindFirstChild("Carros") or nil
			reg.model:SetAttribute("SendoRoubado", false)
		end
		if carregava and ctx.dados.get(r.vitima) then
			ctx.aviso(r.vitima, "carro_voltou", "sucesso", { r.def.nome })
			if motivo == "golpe" and r.defensor and ctx.dados.get(r.defensor) then ctx.progresso.aposDefesa(r.defensor) end
		end
	end
	recargaAte[r.ladrao] = agora + Roubo.recarga(sucesso == true)
	progresso(r, "fim", agora, sucesso and "ok" or motivo)
end

local function carregar(r, agora)
	local ch = r.ladrao.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return fim(r, "morreu") end
	local A = RouboService.AJUSTES
	r.original.Parent = nil -- some da vaga (o save ainda é da vítima)
	local mini = ctx.garagens.montarModelo(r.def, hrp.CFrame * CFrame.new(0, A.ALTURA_MINI, 0), { escala = A.ESCALA_MINI, ancorado = false })
	for _, p in ipairs(mini:GetDescendants()) do
		if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false p.Massless = true end
	end
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = hrp, mini.PrimaryPart
	w.Parent = mini.PrimaryPart
	mini.Name = "CarroRoubado"
	mini.Parent = ch
	r.mini = mini
	local h = hum(r.ladrao)
	if h then
		r.velOriginal = h.WalkSpeed
		h.WalkSpeed = Roubo.velocidadeCarregando(h.WalkSpeed)
		r.morteCon = h.Died:Connect(function() r.morreu = true end)
	end
	r.ladrao:SetAttribute("Carregando", r.uid)
	r.fase, r.inicioCarregar, r.prazoAte, r.posInicio = "carregando", agora, agora + R.PRAZO_ENTREGA, hrp.Position
	progresso(r, "carregando", agora)
end

--- Soltou o botão (remoto SoltarRoubo / prompt): cancela a barra.
function RouboService.soltar(ladrao)
	local r = roubos[ladrao]
	if r and r.fase == "segurando" then fim(r, "solto") end
end

--- Prompt disparou: se o tempo do servidor já passou, carrega agora.
function RouboService.conferir(ladrao)
	local r = roubos[ladrao]
	local agora = ctx.agora()
	if r and r.fase == "segurando" and agora >= r.fimSegurar - RouboService.AJUSTES.FOLGA_SEGURAR then carregar(r, agora) end
end

--- Golpe (remoto Golpear). O dono impede com GOLPES_DONO, outros com GOLPES_OUTRO.
function RouboService.golpear(atacante, alvoId)
	local alvo = Players:GetPlayerByUserId(alvoId)
	local r = alvo and roubos[alvo]
	if not r or r.fase ~= "carregando" or atacante == alvo then return false end
	local agora = ctx.agora()
	if agora < (golpeAte[atacante] or 0) then return false end
	local pa = ctx.anti.posicao(alvo)
	if not pa or not ctx.anti.perto(atacante, pa, RouboService.AJUSTES.GOLPE_DIST) then return false end
	golpeAte[atacante] = agora + RouboService.AJUSTES.GOLPE_RECARGA
	if atacante == r.vitima then r.golpesDono = r.golpesDono + 1 else r.golpesOutros = r.golpesOutros + 1 end
	r.defensor = atacante
	RouboService.passo(agora)
	return true
end

local function transferir(r, agora)
	local vit, lad, uid = r.vitima, r.ladrao, r.uid
	if r.transferido then return end
	local dv = ctx.dados.get(vit)
	if not dv or not dv.carros[uid] then return fim(r, "saiu") end
	if not ctx.garagens.vagaLivre(lad) then return fim(r, "garagem_cheia") end
	if not ctx.dados.podeSalvar(vit) or not ctx.dados.podeSalvar(lad) then return fim(r, "invalido") end
	local rec = ctx.dados.tirarCarro(vit, uid)
	if not ctx.dados.salvar(vit) then -- vítima não salvou: o carro continua dela (nunca cópia)
		ctx.dados.addCarro(vit, rec.id, rec.vaga, uid)
		return fim(r, "invalido")
	end
	r.transferido = true
	ctx.garagens.removerModelo(uid)
	if not ctx.dados.get(lad) or not ctx.garagens.adicionarCarro(lad, rec.id, uid, nil, "roubo") then
		-- o ladrão saiu durante o save: devolve à vítima (salva de novo)
		if ctx.dados.get(vit) and ctx.dados.addCarro(vit, rec.id, rec.vaga, uid) then
			ctx.garagens.colocar(vit, uid)
			ctx.dados.salvar(vit)
		end
		return fim(r, "saiu", true)
	end
	pares[lad.UserId .. ":" .. vit.UserId] = agora
	protecaoAte[vit] = agora + R.PROTECAO_VITIMA
	fim(r, "ok", true)
	ctx.progresso.aposRoubo(lad, r.def)
	ctx.aviso(lad, "roubo_ok", "sucesso", { r.def.nome })
	ctx.sujo(vit)
	ctx.dados.salvar(lad)
end

local function proibida(pos)
	for _, a in ipairs(ctx.mapa.proibidas or {}) do
		if ctx.anti.dentro(a, pos) then return true end
	end
	return false
end

function RouboService.passo(agora: number)
	local A = RouboService.AJUSTES
	for ladrao, r in pairs(roubos) do
		local pos = ctx.anti.posicao(ladrao)
		if r.fase == "segurando" then
			local reg = ctx.garagens.carro(r.uid)
			local hv = ctx.garagens.de(r.vitima)
			if not pos or not reg or not hv or not GarageBuilder.dentro(hv, pos)
				or (pos - reg.model:GetPivot().Position).Magnitude > R.DISTANCIA_MAX + A.FOLGA_DIST then
				fim(r, "longe")
			elseif agora >= r.fimSegurar then
				carregar(r, agora)
			end
		elseif r.fase == "carregando" then
			local h = hum(ladrao)
			local pv = ctx.anti.posicao(r.vitima)
			if pos and pv and (pos - pv).Magnitude <= A.TOQUE then -- o dono encostou
				r.golpesDono = R.GOLPES_DONO
				r.defensor = r.vitima
			end
			local imp, mot = Roubo.impedido({ golpesDono = r.golpesDono, golpesOutros = r.golpesOutros,
				morreu = r.morreu or not pos or (h ~= nil and h.Health <= 0), inicioCarregar = r.inicioCarregar, agora = agora,
				areaProibida = pos ~= nil and proibida(pos) })
			if imp then
				fim(r, mot)
			else
				local hl = ctx.garagens.de(ladrao)
				if hl and GarageBuilder.dentro(hl, pos) then
					if not Roubo.entregaValida((pos - r.posInicio).Magnitude, agora - r.inicioCarregar) then
						fim(r, "invalido") -- rápido demais: teleporte
					else
						r.fase = "entregando"
						ctx.rodar(transferir, r, agora)
					end
				end
			end
		end
	end
end

--- Jogador saindo: cancela o roubo dele e os roubos dos carros dele.
function RouboService.sair(plr)
	if roubos[plr] then fim(roubos[plr], "saiu") end
	for _, r in pairs(roubos) do
		if r.vitima == plr and r.fase ~= "entregando" then fim(r, "saiu") end
	end
	recargaAte[plr], protecaoAte[plr], escudoAte[plr], travaAte[plr], recargaTravaAte[plr], golpeAte[plr] = nil, nil, nil, nil, nil, nil
end

return RouboService

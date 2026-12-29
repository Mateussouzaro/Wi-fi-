-- Megafone: grátis e de todos, no saguão e na partida (Story: FACELESS-MEGAFONE): erguer e baixar, as frases gravadas e a sirene. O som sai em cada
-- aparelho (cliente Megafone); aqui ficam as regras: quem pode, as esperas, o barulho que ELE ouve de longe e a resposta dele, que às vezes repete a
-- frase do outro lado do hotel. A voz do microfone nunca passa por aqui: só o nível de 0 a 3 (pedido "voz"), que com ele erguido alcança bem mais.
local M = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local C = require(Shared.Config).MEGAFONE
local Regra = require(Shared.MegafoneRegra)

--- ctx = o do Boot
function M.criar(ctx)
	local S = { memoria = Regra.nova(), erguido = {}, diag = { frases = 0, recusados = 0, imitou = 0, ouviu = 0 } }
	local limite = {}

	local function enviar(plr, ev) (ctx.partida or ctx.lobby).enviar(plr, ev) end
	local function todos(ev) for _, p in ipairs(ctx.jogadores()) do enviar(p, ev) end end
	local function recusar()
		S.diag.recusados = S.diag.recusados + 1
		return false
	end
	local function pode(plr)
		local P = ctx.partida
		local d = P and ctx.Jogadores.dados[plr]
		return Regra.pode({ modo = ctx.modo, fase = P and P.r.fase, estado = P and P.estado(plr), duto = d ~= nil and d.duto ~= nil })
	end
	local function marcar(plr, sim)
		S.erguido[plr] = sim or nil
		if typeof(plr) == "Instance" and (plr:GetAttribute("Megafone") == true) ~= sim then plr:SetAttribute("Megafone", sim or nil) end
	end

	--- está com ele erguido?
	function S.de(plr) return S.erguido[plr] == true end
	function S.erguer(plr, sim)
		if sim and not pode(plr) then return recusar() end
		marcar(plr, sim)
		return true
	end

	-- a voz gravada que a pessoa escolheu nas configurações
	local function vozDe(plr) return ctx.Dados.de(plr).config.megafone end
	local function imitar(frase, voz, pos)
		local m = ctx.monstro
		if not m or m.ia.estado == "OCULTO" or m.ia.estado == "CHASE" or not Regra.imita(S.memoria, frase, (m.pos - pos).Magnitude, ctx.agora(), ctx.rng(), C) then return end
		local A = C.IMITA.ATRASO
		ctx.agendar(A[1] + ctx.rng() * (A[2] - A[1]), function()
			if ctx.partida.r.fase ~= "JOGANDO" or m.ia.estado == "OCULTO" then return end
			S.diag.imitou = S.diag.imitou + 1
			todos({ tipo = "megafone", imita = true, frase = frase, voz = voz, pos = m.pos + Vector3.new(0, 7, 0) })
		end)
	end
	--- solta uma das frases (ou a sirene) -> saiu?
	function S.dizer(plr, frase)
		local h = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if not S.erguido[plr] or not h or not pode(plr) then return recusar() end
		local ok, por, falta = Regra.pedir(S.memoria, plr.UserId, frase, ctx.agora(), C)
		if not ok then
			if por == "espera" then enviar(plr, { tipo = "megafone_nao", frase = frase, falta = falta }) end
			return recusar()
		end
		S.diag.frases = S.diag.frases + 1
		local pos, voz = h.Position + Vector3.new(0, 2, 0), vozDe(plr)
		todos({ tipo = "megafone", quem = plr.UserId, nome = plr.DisplayName, frase = frase, voz = voz, pos = pos })
		if ctx.Jogadores then
			ctx.Jogadores.ruido(h.Position, C.RAIO[frase], "megafone", C.BARULHO, plr)
			imitar(frase, voz, pos)
		end
		return true
	end
	--- ELE largou o que fazia e vem ver o barulho (Monstro): quem falou fica sabendo
	function S.ouviu(plr)
		if not Regra.ouviu(S.memoria, plr.UserId, ctx.agora(), C) then return end
		S.diag.ouviu = S.diag.ouviu + 1
		enviar(plr, { tipo = "megafone_ouviu", pos = ctx.monstro.pos + Vector3.new(0, 7, 0) })
	end

	--- pedidos que são daqui
	function S.cuida(nome) return nome == "megafone" or nome == "megafone_frase" end
	function S.acao(plr, nome, v)
		local agora = ctx.agora()
		local l = limite[plr]
		if not l or agora - l.t > 1 then
			l = { t = agora, n = 0 }
			limite[plr] = l
		end
		l.n = l.n + 1
		if l.n > C.PEDIDOS then return recusar() end
		if nome == "megafone" then return S.erguer(plr, v == true) end
		return S.dizer(plr, v)
	end
	--- 10 Hz: escondeu-se, caiu, entrou no duto ou a partida acabou: baixa sozinho
	function S.passo()
		for plr in pairs(S.erguido) do if not pode(plr) then marcar(plr, false) end end
	end
	function S.sair(plr)
		S.erguido[plr], limite[plr] = nil, nil
		Regra.sair(S.memoria, plr.UserId)
	end
	return S
end

return M

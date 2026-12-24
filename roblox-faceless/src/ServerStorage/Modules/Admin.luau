-- Admin: o botão de susto dos admins (Story: FACELESS-ADMIN). Quem está em Config.ADMIN.IDS recebe o atributo Admin (é ele que faz o botão aparecer) e
-- pode mandar o FACELESS pular na tela de alguém do mesmo servidor, no saguão ou na partida. O susto é só imagem e som no aparelho de quem leva
-- (Fantasma): não fere, o monstro de verdade não ouve e, por PROTEGE segundos, também não vê quem está com a tela tomada. O aparelho só pede;
-- quem é admin, quem está aqui e as esperas são conferidos aqui.
local Admin = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local C = require(Shared.Config).ADMIN
local Regra = require(Shared.AdminRegra)

local COMO = { ok = true, reduzido = true, ocupado = true, carregando = true } -- o que o aparelho de quem levou responde

--- ctx = o do Boot; ctx.corpoDele() (só no saguão) manda carregar o corpo dele, que na partida já está lá
function Admin.criar(ctx)
	local S = { memoria = Regra.nova(), espera = {}, diag = { sustos = 0, vistos = 0, recusados = 0 } }

	local function enviar(plr, ev) (ctx.partida or ctx.lobby).enviar(plr, ev) end
	local function recusar(plr, motivo)
		S.diag.recusados = S.diag.recusados + 1
		if motivo then enviar(plr, { tipo = "admin_nao", motivo = motivo }) end
		return false
	end
	--- antes de começar e no fim da partida a câmera é do filme
	local function filme() return ctx.partida ~= nil and ctx.partida.r.fase ~= "JOGANDO" end

	--- entrou no servidor -> é admin?
	function S.entrar(plr)
		if not Regra.eh(plr.UserId, C.IDS) then return false end
		if typeof(plr) == "Instance" then plr:SetAttribute("Admin", true) end
		if ctx.corpoDele then ctx.corpoDele() end
		return true
	end
	function S.sair(plr)
		Regra.sair(S.memoria, plr.UserId)
		S.espera[plr.UserId] = nil
	end

	local ACOES = {
		--- v = UserId de quem leva | "todos"
		admin_susto = function(plr, v)
			if not Regra.eh(plr.UserId, C.IDS) or (v ~= "todos" and type(v) ~= "number") then return recusar(plr) end
			if filme() then return recusar(plr, "filme") end
			local agora, presentes = ctx.agora(), {}
			for _, p in ipairs(ctx.jogadores()) do table.insert(presentes, p.UserId) end
			local levam, motivo = Regra.pedir(S.memoria, plr.UserId, v, presentes, agora, C)
			if not levam then return recusar(plr, motivo) end
			for _, uid in ipairs(levam) do
				local alvo = ctx.porId(uid)
				local j = ctx.partida and ctx.partida.r.jogadores[uid]
				if j then j.protegidoAte = math.max(j.protegidoAte or 0, agora + C.PROTEGE) end
				S.espera[uid] = { admin = plr.UserId, ate = agora + C.ALVO }
				enviar(alvo, { tipo = "fantasma" })
			end
			S.diag.sustos = S.diag.sustos + #levam
			enviar(plr, { tipo = "admin_foi", ids = levam })
			return true
		end,
		--- o aparelho de quem levou conta como foi: o admin fica sabendo
		susto_visto = function(plr, v)
			local e = S.espera[plr.UserId]
			S.espera[plr.UserId] = nil
			if not e or not COMO[v] or ctx.agora() > e.ate then return false end
			if v == "ocupado" then Regra.desfazer(S.memoria, plr.UserId) end
			S.diag.vistos = S.diag.vistos + 1
			local a = ctx.porId(e.admin)
			if a then enviar(a, { tipo = "admin_visto", id = plr.UserId, como = v }) end
			return a ~= nil
		end,
	}
	--- este pedido é daqui?
	function S.cuida(nome) return nome ~= nil and ACOES[nome] ~= nil end
	--- pedido do cliente (remoto Acao) -> aceito?
	function S.acao(plr, nome, v) return ACOES[nome](plr, v) == true end
	return S
end

return Admin

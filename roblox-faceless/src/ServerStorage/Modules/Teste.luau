-- Teste: gancho do smoke real (Story: FACELESS-SISTEMAS). Só existe quando o Boot sobe com { teste = true }: uma BindableFunction no
-- ServerStorage (clientes não alcançam) que cria jogadores FALSOS, move, usa botões do mundo e lê o estado. O jogo publicado não a tem.
local Teste = {}
local D = require(game:GetService("ReplicatedStorage").Shared.HotelDados)
local Itens = require(script.Parent.Itens)

function Teste.instalar(SS, H)
	local ctx = H.ctx
	local falsos, C = {}, {}

	--- jogador falso com corpo simples (raiz ancorada: quem move é o teste)
	function C.falso(id, pos)
		local ch = Instance.new("Model")
		ch.Name = "Falso" .. id
		for _, p in ipairs({ { "HumanoidRootPart", Vector3.new(2, 2, 1), 0 }, { "Head", Vector3.new(1.2, 1.2, 1.2), 1.6 } }) do
			local x = Instance.new("Part")
			x.Name, x.Size, x.Anchored, x.CanCollide, x.CFrame = p[1], p[2], true, false, CFrame.new(pos + Vector3.new(0, p[3], 0))
			x.Parent = ch
		end
		ch.PrimaryPart = ch.HumanoidRootPart
		ch.Parent = workspace
		local f = { UserId = id, Name = "Falso" .. id, Character = ch, eventos = {} }
		f.recebe = function(ev) table.insert(f.eventos, ev) end
		falsos[id] = f
		table.insert(ctx.falsos, f)
		ctx.partida.entrar(f)
		ctx.partida.personagem(f)
		return true
	end
	--- pos fica 3 acima do piso; um corpo R15 de verdade fica na altura dele (quadril + meia raiz: 2,8 a 4,1)
	function C.mover(id, pos)
		local ch = falsos[id].Character
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if hum and hum.HipHeight > 1 then pos = pos + Vector3.new(0, hum.HipHeight + ch.PrimaryPart.Size.Y / 2 - 3, 0) end
		ctx.Jogadores.liberar(falsos[id], 1)
		ch:PivotTo(CFrame.new(pos))
		return true
	end
	function C.pos(id) return falsos[id].Character:GetPivot().Position end
	--- eventos recebidos por ele desde a última pergunta
	function C.eventos(id)
		local t = falsos[id].eventos
		falsos[id].eventos = {}
		return t
	end
	function C.estado(id) return ctx.partida.estado(falsos[id]) end
	function C.resumo() return ctx.partida.resumo() end
	function C.usar(id, tipo, i) return ctx.roteiro.usar(falsos[id], tipo, i) end
	function C.acao(id, nome, v) return ctx.partida.acao(falsos[id], nome, v) end
	--- onde está cada coisa da partida: { chave, fusiveis, fixos }
	function C.lugares()
		local cap, it = ctx.roteiro.cap, ctx.roteiro.itens
		local r = { chave = it.onde("Chave"), fusiveis = {}, fixos = {}, codigo = cap.codigo, etapa = cap.etapa }
		r.moveis = {} -- [i] = móvel fechado que é preciso abrir para o fusível i aparecer
		for i, f in ipairs(cap.fusiveis) do
			local p = D.FUSIVEIS[f.quarto][f.ponto]
			r.fusiveis[i], r.moveis[tostring(i)] = it.onde("Fusivel" .. i) or Itens.lugar(p), not f.pos and it.fechado(p) or nil
		end
		for k, f in pairs(it.fixos) do r.fixos[k] = { pos = f.pos, ligado = f.prompt.Enabled } end
		return r
	end
	function C.caminho(a, b) return ctx.caminho(a, b) end
	function C.porta(id) local e = ctx.Portas.porId[id] return e and { trancada = e.trancada, aberta = e.aberta, centro = e.centro } end
	function C.portaUsar(plr, id) return ctx.usarPorta(falsos[plr], ctx.Portas.porId[id]) end
	function C.portasReiniciar() ctx.Portas.reiniciar() return true end
	function C.destrancar(t) return ctx.Portas.destrancar(t) end
	--- monstro: ler e colocar
	function C.monstro()
		local m = ctx.monstro
		return { estado = m.ia.estado, alvo = m.ia.alvo, pos = m.pos, diag = m.diag, oculto = m.modelo:GetAttribute("Oculto"), acao = m.modelo:GetAttribute("Acao") }
	end
	function C.monstroEm(pos, yaw)
		local m = ctx.monstro
		m.reiniciar()
		m.pos, m.yaw = pos, yaw or 0
		m.acordar()
		return true
	end
	function C.monstroOcultar() ctx.monstro.ocultar() return true end
	function C.monstroMarchar(pos, vel, s) ctx.monstro.marchar(pos, vel, s) return true end
	function C.monstroRondar(id) ctx.monstro.rondar(id) return true end
	function C.monstroApagar() return ctx.monstro.apagar() end
	function C.monstroEspreita(tipo, id, s) return ctx.monstro.pedirEspreita(tipo, id, s) end
	--- a etapa do saguão: { fase, diag, figuras = { { dono, falso, pos, modelo, lanterna, agachado } } } e apontar uma delas
	function C.reflexos()
		local x, t = ctx.roteiro.reflexos, {}
		for i, f in ipairs(x.st and x.st.figuras or {}) do t[i] = { dono = f.dono, falso = f.falso, pos = f.pos, modelo = f.modelo, lanterna = f.lanterna, agachado = f.agachado } end
		return { fase = x.fase(), diag = x.diag, erros = x.st and x.st.erros, figuras = t }
	end
	function C.reflexoApontar(id, i) return ctx.roteiro.usar(falsos[id], "reflexo", i) end
	function C.recomecar() ctx.partida.recomecar() return true end
	function C.assombro(nome, id)
		for _, a in ipairs(ctx.partida.alvos()) do if a.id == id then
			a.sala = require(game:GetService("ReplicatedStorage").Shared.Planta).sala(a.pos.X, a.pos.Y, a.pos.Z)
			return ctx.assombro.fazer(nome, a)
		end end
		return nil
	end
	function C.esconderijos()
		local t = {}
		for i, e in ipairs(ctx.Esconderijos.lista) do t[i] = { id = e.id, entrada = e.entrada, corpo = e.corpo, tipo = e.tipo } end
		return t
	end
	function C.esconder(id, spot) return ctx.partida.esconder(falsos[id], spot) end
	function C.protegido(id, s) -- o teste do capítulo não pode acabar por azar
		local j = ctx.partida.r.jogadores[id]
		j.protegidoAte = ctx.agora() + s
		return true
	end
	function C.limpar()
		for id, f in pairs(falsos) do
			ctx.partida.sair(f)
			f.Character:Destroy()
			falsos[id] = nil
		end
		table.clear(ctx.falsos)
		return true
	end

	local bf = SS:FindFirstChild("TesteFaceless") or Instance.new("BindableFunction")
	bf.Name = "TesteFaceless"
	bf.OnInvoke = function(cmd, ...)
		assert(C[cmd], "comando desconhecido: " .. tostring(cmd))
		return C[cmd](...)
	end
	bf.Parent = SS
	return C
end

return Teste

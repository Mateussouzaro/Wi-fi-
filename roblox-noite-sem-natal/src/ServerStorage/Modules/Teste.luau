-- NOITE SEM NATAL: gancho do smoke real (Story: NOITE-FATIA). A sessão de Luau Execution roda o script do teste em
-- outra VM: um require(Boot) lá criaria um SEGUNDO servidor. Então o smoke conversa com o servidor que subiu sozinho
-- por esta BindableFunction (ServerStorage: clientes não alcançam). Comandos só criam/movem jogadores FALSOS e leem estado.
local Teste = {}

function Teste.instalar(SS, H, Config)
	local ctx = H.ctx
	local P = ctx.partida
	local Mapa = require(game:GetService("ReplicatedStorage").Shared.Mapa)
	local VD = require(game:GetService("ReplicatedStorage").Shared.VilaDados)
	local falsos = {}
	local checado = nil
	local function falso(id) return falsos[id] end
	local C = {}
	function C.falso(id, pos)
		local ch = Instance.new("Model")
		ch.Name = "Falso" .. id
		local hrp = Instance.new("Part")
		hrp.Name, hrp.Anchored, hrp.CanCollide, hrp.Size, hrp.CFrame = "HumanoidRootPart", true, false, Vector3.new(2, 2, 1), CFrame.new(pos)
		hrp.Parent = ch
		local head = Instance.new("Part")
		head.Name, head.Anchored, head.CanCollide, head.Size, head.CFrame = "Head", true, false, Vector3.new(1, 1, 1), CFrame.new(pos + Vector3.new(0, 1.5, 0))
		head.Parent = ch
		ch.PrimaryPart = hrp
		ch.Parent = workspace
		local f = { UserId = id, Name = "Falso" .. id, DisplayName = "Falso" .. id, Character = ch }
		falsos[id] = f
		table.insert(ctx.falsos, f)
		P.entrar(f)
		P.personagem(f)
		return true
	end
	function C.mover(id, pos) falso(id).Character:PivotTo(CFrame.new(pos)) return true end
	function C.votar(id) return P.acao(falso(id), "votar", true) end
	function C.estado(id) return P.estado(falso(id)) end
	function C.fase()
		local n = 0
		if P.itens then
			for _, k in ipairs({ "chaves", "paginas", "pilhas" }) do for _, it in pairs(P.itens[k]) do if it.parte then n = n + 1 end end end
		end
		return { fase = P.r.fase, resultado = P.r.resultado, etapa = P.o and P.o.etapa, itens = n, portao = ctx.cons.portao.aberto }
	end
	function C.objetivo()
		local r = { chaves = {}, paginas = {} }
		for i, c in ipairs(P.o.chaves) do r.chaves[i] = c.pos end
		for i, c in ipairs(P.o.paginas) do r.paginas[i] = c.pos end
		return r
	end
	function C.item(id, tipo, i) return P.item(tipo, i, falso(id)) end
	function C.portao(id) return P.portao(falso(id)) end
	function C.esconderijo(i)
		local e = ctx.Esconderijos.lista[i]
		return { id = e.id, entrada = e.entrada, frente = e.frente, centro = e.centro }
	end
	function C.esconder(id, i) return P.esconder(falso(id), ctx.Esconderijos.lista[i].id) end
	function C.sairEsc(id) return P.sairEsconderijo(falso(id)) end
	function C.checar(id, i, resp)
		falso(id).respirar = resp
		checado = nil
		P.checar(ctx.Esconderijos.lista[i].id, false, function(r) checado = r end)
		return true
	end
	function C.checado() return checado end
	function C.sombraReiniciar(pos, yaw)
		ctx.sombra.reiniciar(pos)
		ctx.sombra.yaw = yaw or 0
		return true
	end
	function C.sombra()
		local s = ctx.sombra
		return { estado = s.ia.estado, alvo = s.ia.alvo, pos = s.pos, ticks = s.diag.ticks, caminhos = s.diag.caminhos, falhas = s.diag.falhas,
			log = table.clone(s.ia.log), mascara = s.modelo:GetAttribute("Mascara"), congelado = s.congelado, portas = s.diag.portas, presos = s.diag.presos }
	end
	function C.caminho(a, b)
		local pts = ctx.caminho(a, b)
		return pts and #pts or 0
	end
	function C.portaCasa1()
		local b1 = Mapa.construcoes()[1]
		local porta = workspace.Mapa.Vila.casa1.Malha:FindFirstChild("Door", true)
		local esperado = b1.cf * Mapa.v3(VD.casa_vila.partes.Door.centro_caixa_roblox)
		return porta and (porta.Position - esperado).Magnitude or -1
	end
	function C.luzesAcesas()
		local n = 0
		for _, r in ipairs(ctx.Vila.luzes) do if r.luz and r.luz.Enabled then n = n + 1 end end
		return n
	end
	-- NOITE-PEGOU: sequência "pegou" com jogador falso
	function C.pegar(id) return ctx.pegada.iniciar(falso(id)) end
	function C.pegada()
		local g, n, particulas = ctx.pegada, 0, 0
		local r = workspace:FindFirstChild("Restos")
		for _, m in ipairs(r and r:GetChildren() or {}) do
			n = n + 1
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("JointInstance") then particulas = particulas + 1 end
			end
		end
		return { ativa = g.ativa ~= nil, fase = g.ativa and g.ativa.seq.fase, ultima = g.diag.ultima, iniciadas = g.diag.iniciadas,
			restos = n, ruins = particulas, pegando = ctx.sombra.pegando ~= nil, acao = ctx.sombra.modelo:GetAttribute("Acao") }
	end
	function C.reanimar(id, por)
		local a, b = falso(id), falso(por)
		b.Character:PivotTo(a.Character:GetPivot() * CFrame.new(2, 0, 0))
		return P.reanimar(a, b)
	end
	-- NOITE-MEDO: diretor, espreita, assombrações
	function C.olhar(id, v) falso(id).olhar = v return true end
	function C.medo()
		local M, s = ctx.Medo, ctx.sombra
		return { ativo = M.ativo, ticks = M.diag.ticks, eventos = M.diag.eventos, espreitas = M.diag.espreitas, olhado = M.diag.olhado,
			sustos = M.diag.sustos, decoys = M.diag.decoys, fase = M.st and M.st.fase, valor = M.st and M.st.valor, contagem = table.clone(M.contagem),
			tensaoAttr = workspace:GetAttribute("Tensao"), faseAttr = workspace:GetAttribute("TensaoFase"), estado = s.ia.estado, vel = s.cmd.vel,
			acao = s.modelo:GetAttribute("Acao"), aparicao = s.aparicao ~= nil, ultimo = M.diag.ultimoEvento and M.diag.ultimoEvento.evento,
			decoy = M.ultimoDecoy, pos = s.pos, espreitando = M.espreitaAlvo ~= nil }
	end
	function C.espreitar(id, dur) return ctx.Medo.espreitar(id, dur) end
	function C.pararEspreita()
		ctx.Medo.espreitaAlvo = nil
		ctx.sombra.espreita = nil
		return true
	end
	function C.assombrar(nome, id)
		for _, j in ipairs(ctx.Medo.medir()) do if j.id == id then return ctx.Medo.disparar(nome, j) end end
		return nil
	end
	function C.susto(modo, id)
		for _, j in ipairs(ctx.Medo.medir()) do if j.id == id then return ctx.Medo.susto(modo, j) end end
		return false
	end
	function C.sumir() return ctx.sombra.sumir() end
	function C.pausarDiretor(sim) ctx.Medo.pausado = sim == true return true end
	function C.camera(id)
		local f = falso(id)
		return { modo = f.CameraMode, max = f.CameraMaxZoomDistance, inicial = tostring(game:GetService("StarterPlayer").CameraMode) }
	end
	function C.limpar()
		for id, f in pairs(falsos) do
			P.sair(f)
			f.Character:Destroy()
			falsos[id] = nil
		end
		table.clear(ctx.falsos)
		return true
	end
	local bf = SS:FindFirstChild("TesteNoite") or Instance.new("BindableFunction")
	bf.Name = "TesteNoite"
	bf.OnInvoke = function(cmd, ...)
		local f = C[cmd]
		if not f then error("comando desconhecido: " .. tostring(cmd)) end
		return f(...)
	end
	bf.Parent = SS
end

return Teste

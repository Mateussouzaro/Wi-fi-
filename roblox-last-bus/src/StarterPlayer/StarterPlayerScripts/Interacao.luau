-- Interacao: qual ponto o botão de contexto usa agora (Story: LASTBUS-CLIENTE). O servidor registra os pontos (etiqueta "Interagir") e confere
-- tudo de novo; aqui só se escolhe o melhor perto do jogador, para dois botões, e se pede "usar" ao apertar e "solta" ao largar.
local I = { atual = { nil, nil }, segurando = nil }
local CS = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Itens = require(Shared:WaitForChild("ItensDados"))
local Dados = require(Shared:WaitForChild("OnibusDados"))
local Textos = require(Shared:WaitForChild("Textos"))
local maiusculo = Textos.maiusculo
local N = require(script.Parent:WaitForChild("Nucleo"))
local eu = N.eu

I.PASSAR = 7 -- studs para entregar algo na mão de alguém
local pontos, n = {}, 0
local function entra(o) if not pontos[o] then pontos[o], n = true, n + 1 end end
local function sai(o) if pontos[o] then pontos[o], n = nil, n - 1 end end

local function lugarDe(o) return o:IsA("Attachment") and o.WorldPosition or o.Position end
I.lugarDe = lugarDe

--- Amigo a quem dá para entregar o que está na mão (ou carregar): o mais perto, na minha frente de preferência.
function I.amigo(raio)
	local _, h = N.corpo()
	if not h then return nil end
	local melhor, d = nil, raio or I.PASSAR
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= eu and not plr:GetAttribute("Caido") and not plr:GetAttribute("Perdido") then
			local _, o = N.corpo(plr)
			if o then
				local v = o.Position - h.Position
				local x = v.Magnitude * (v.Magnitude > 0.1 and h.CFrame.LookVector:Dot(v.Unit) < -0.2 and 1.6 or 1)
				if x < d then melhor, d = plr, x end
			end
		end
	end
	return melhor
end

--- Nota de um ponto: ganha o que está perto, na frente (dos olhos e do corpo) e é importante. A direção pesa mais que a importância pequena:
--- num lugar cheio de coisas, como a frente do ônibus, vale aquilo para onde a pessoa olha ou anda.
local function nota(o, v, d, olha, corpo)
	local plano = Vector3.new(v.X, 0, v.Z)
	local reto = plano.Magnitude > 0.8 and olha:Dot(plano.Unit) * 0.6 + corpo:Dot(plano.Unit) * 0.4 or 1
	return (o:GetAttribute("Prioridade") or 0) * 1.5 - d * 0.7 + reto * 4
end
local perto, notas = {}, {}

--- Dez vezes por segundo: escolhe o ponto do botão 1 e o do botão 2. O botão 2 é dos pontos dele (porta, carregar alguém); quando não há nada
--- dele para fazer, oferece a segunda melhor ação daqui.
function I.passo()
	local a, b, c, na, nb, nc = nil, nil, nil, -1e9, -1e9, -1e9
	local quantos = 0
	local _, h = N.corpo()
	local dentro, assento = N.dentro(), N.meu("Assento")
	local bp = dentro and N.meu("BP")
	if h and N.livre() and not N.dirigindo() and not N.meu("LevadoPor") and not N.escondido then
		local p, olha, corpo = h.Position, workspace.CurrentCamera.CFrame.LookVector, h.CFrame.LookVector
		for o in pairs(pontos) do
			if o.Parent and o:GetAttribute("Ativo") and not o:IsDescendantOf(eu.Character) then
				local v = lugarDe(o) - p
				local d = v.Magnitude
				local lugar = o:GetAttribute("Lugar")
				local icone = o:GetAttribute("Icone")
				if d <= (o:GetAttribute("Raio") or 9) and (lugar == nil or (lugar == "dentro") == dentro) and not (assento and (icone == "banco" or icone == "volante"))
					and not (bp and lugar == "dentro" and o:IsA("Attachment") and not Dados.mesmoLado(bp.Z, o.Position.Z)) then
					local q = nota(o, v, d, olha, corpo) + (I.fixo == o and 1 or I.fixo2 == o and 0.5 or 0) -- não fica trocando entre dois vizinhos
					if o:GetAttribute("Tecla") == 2 then
						if q > nb then b, nb = o, q end
					else
						quantos = quantos + 1
						perto[quantos], notas[quantos] = o, q
						if q > na then a, na = o, q end
					end
				end
			end
		end
		local ta = a and a:GetAttribute("Texto")
		for i = 1, quantos do
			if notas[i] > nc and perto[i] ~= a and perto[i]:GetAttribute("Texto") ~= ta then c, nc = perto[i], notas[i] end
			perto[i] = nil
		end
	end
	I.fixo, I.fixo2 = a, c
	local function ficha(o)
		if not o then return nil end
		return { onde = o, id = o:GetAttribute("Id"), texto = o:GetAttribute("Texto") or "", sub = o:GetAttribute("Sub"), icone = o:GetAttribute("Icone") or "mao", tempo = o:GetAttribute("Tempo") or 0, tarefa = o:GetAttribute("Tarefa") }
	end
	local f1, f2 = ficha(a), ficha(b)
	-- entregar na mão de alguém
	local mao = N.meu("Mao")
	if mao and h and N.livre() and not N.dirigindo() and (not f2 or (b:GetAttribute("Prioridade") or 0) < 5) then
		local q = I.amigo()
		if q then f2 = { passa = q, texto = "PASSAR PARA " .. maiusculo(Textos.curto(q.DisplayName, 12)), sub = Itens.ITENS[mao] and Itens.ITENS[mao].nome, icone = "mao", tempo = 0 } end
	end
	if assento and not N.dirigindo() and not f2 then f2 = { levanta = true, texto = "LEVANTAR", icone = "banco", tempo = 0 } end
	if not f2 then f2 = ficha(c) end
	I.atual[1], I.atual[2] = f1, f2
	if I.segurando then -- o ponto sumiu ou me afastei
		local f = I.segurando
		if f.onde and (not f.onde.Parent or f.onde:GetAttribute("Id") ~= f.id) then I.soltar() end
	end
end

--- Apertou (true) ou largou (false) o botão k.
function I.apertar(k, comecou)
	if not comecou then
		if I.segurando and I.segurando.k == k then I.soltar() end
		return
	end
	local f = I.atual[k]
	if not f or N.painel then return end
	if f.passa then
		N.pedir("passa", f.passa.UserId)
	elseif f.levanta then
		N.pedir("levanta")
	else
		N.pedir("usar", f.id)
		if f.tempo > 0 then
			I.segurando = { k = k, onde = f.onde, id = f.id, desde = os.clock(), tempo = f.tempo }
		end
	end
	N.avisar("usou", f)
end
function I.soltar()
	if not I.segurando then return end
	I.segurando = nil
	N.pedir("solta")
end

--- Quanto da tarefa já foi (0..1), 0 quando não há nada em andamento. O tempo é do servidor.
local desde
function I.progresso()
	if not N.meu("Fazendo") then
		desde = nil
		return 0
	end
	desde = desde or os.clock()
	return math.clamp((os.clock() - desde) / math.max(0.05, N.meu("FazTempo", 1)), 0, 1)
end

function I.iniciar()
	for _, o in ipairs(CS:GetTagged("Interagir")) do entra(o) end
	CS:GetInstanceAddedSignal("Interagir"):Connect(entra)
	CS:GetInstanceRemovedSignal("Interagir"):Connect(sai)
	N.ouvir("acao", function(nome, comecou)
		if nome == "usar1" then I.apertar(1, comecou) elseif nome == "usar2" then I.apertar(2, comecou) elseif nome == "larga" and comecou then N.pedir("larga") end
	end)
	eu:GetAttributeChangedSignal("Fazendo"):Connect(function()
		if not N.meu("Fazendo") then
			desde = nil
			if I.segurando and os.clock() - I.segurando.desde > 0.3 then I.segurando = nil end -- terminou ou foi interrompido pelo servidor
		end
	end)
end
I._pontos = function() return pontos, n end

return I

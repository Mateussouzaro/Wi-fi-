-- Luzes: põe a fonte de luz em cada peça que acende e guarda o estado dos circuitos (Story: FACELESS-SISTEMAS).
-- O servidor só marca (atributos na pasta do hotel e nas luzes); ligar, piscar e escolher quem faz sombra é do cliente, porque depende
-- da qualidade gráfica e de onde a câmera está. Uma luz sem sombra atravessa parede: por isso cada uma leva o nome da sua sala.
local Luzes = {}
local CollectionService = game:GetService("CollectionService")
local Dados = require(game:GetService("ReplicatedStorage").Shared.LuzDados)
local Art = require(game:GetService("ReplicatedStorage").Shared.Articulacoes)

Luzes.CIRCUITOS = { "terreo", "andar", "subsolo", "seguranca", "garagem", "elevador" }
Luzes.lista = {}
Luzes.ligados = {}
local raiz = nil

--- registra as luzes de uma peça já colocada; sala = id do ambiente, circuito = o do ambiente
function Luzes.registrar(m, chave, sala, circuito, estragada)
	local d = Dados[chave]
	if not d then return 0 end
	local n, primeira = 0, true
	for _, p in ipairs(m:GetChildren()) do
		local g = p:IsA("BasePart") and Art.grupo(p.Name) or ""
		if g == d.parte or (d.parte == "Tela" and g:sub(1, 4) == "Tela") then
			local s = p:FindFirstChildOfClass("SurfaceAppearance")
			if s then s:Destroy() end -- textura esconderia o brilho
			p:SetAttribute("Circuito", d.circuito or circuito)
			p:SetAttribute("Sala", sala)
			p:SetAttribute("Peca", chave)
			if estragada then p:SetAttribute("Falha", true) end
			p.CastShadow = false
			CollectionService:AddTag(p, "Acende")
			if not d.semLuz and (primeira or not d.unica) then
				local l = Instance.new(d.tipo or "PointLight")
				l.Name = "Luz"
				l.Color, l.Brightness, l.Range, l.Shadows, l.Enabled = d.cor, d.brilho, d.alcance, false, false
				if d.tipo == "SpotLight" then
					l.Angle = d.angulo
					l.Face = Enum.NormalId.Front
				end
				local onde = p
				if d.unica and (d.dy or d.dz) then -- luz no centro da peça, não numa das velas
					onde = Instance.new("Attachment")
					onde.Parent = p
					onde.WorldCFrame = m:GetPivot() * CFrame.new(0, d.dy or 0, d.dz or 0)
				end
				l.Parent = onde
				for i, a in ipairs(d.aneis or {}) do -- luzes menores no mesmo lugar: a claridade cai aos poucos (LuzDados)
					local x = l:Clone()
					x.Name, x.Brightness, x.Range = "Anel" .. i, a.brilho, a.alcance
					x.Color = a.cor or d.cor
					x.Parent = onde
				end
				table.insert(Luzes.lista, { luz = l, parte = p, circuito = d.circuito or circuito, sala = sala })
				n = n + 1
			end
			primeira = false
		end
	end
	return n
end

--- pasta que carrega o estado dos circuitos (atributos Luz_<nome>)
function Luzes.iniciar(pasta)
	raiz = pasta
	for _, c in ipairs(Luzes.CIRCUITOS) do Luzes.ligar(c, false) end
end

function Luzes.ligar(circuito, sim)
	Luzes.ligados[circuito] = sim == true
	if raiz then raiz:SetAttribute("Luz_" .. circuito, sim == true) end
end

--- apaga por s segundos as luzes de verdade num raio (o monstro passando); até = hora do servidor
function Luzes.apagarPerto(pos, raio, ate)
	local n = 0
	for _, e in ipairs(Luzes.lista) do
		if Luzes.ligados[e.circuito] and (e.parte.Position - pos).Magnitude <= raio then
			e.parte:SetAttribute("ApagadaDe", nil)
			e.parte:SetAttribute("ApagadaAte", ate)
			n = n + 1
		end
	end
	return n
end

--- apaga as luzes do trecho: as lâmpadas do ambiente até `alcance` studs de pos, uma depois da outra (a cada `passo` s) a partir da mais
--- perto; cada uma volta `s` segundos depois de apagar -> quantas
function Luzes.apagarTrecho(sala, pos, alcance, agora, s, passo)
	local t = {}
	for _, e in ipairs(Luzes.lista) do
		local d = (e.parte.Position - pos).Magnitude
		if e.sala == sala and Luzes.ligados[e.circuito] and d <= alcance then table.insert(t, { e.parte, d }) end
	end
	table.sort(t, function(a, b) return a[2] < b[2] end)
	for i, x in ipairs(t) do
		local de = agora + (i - 1) * passo
		x[1]:SetAttribute("ApagadaDe", de)
		x[1]:SetAttribute("ApagadaAte", de + s)
	end
	return #t
end

function Luzes._reiniciar() Luzes.lista, Luzes.ligados, raiz = {}, {}, nil end

return Luzes

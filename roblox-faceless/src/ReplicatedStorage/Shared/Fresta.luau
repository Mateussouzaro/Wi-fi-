-- Fresta: ele espiando por uma porta entreaberta, geometria PURA (Story: FACELESS-SISTEMAS). A porta do kit tem a frente em -Z, a
-- dobradiça em +X e a folha abre para +Z (Shared/Articulacoes). O corpo fica escondido atrás da folha ou da parede e só a cabeça, tombada
-- pela pose `espiar`, cai no meio do que a pessoa consegue ver pelo vão. Quem está do lado da dobradiça não vê nada: aí ele não espia.
local F = {}
F.DOBRADICA, F.FOLHA, F.BATENTE, F.FOLGA = 2.35, 4.7, 2.2, 0.6 -- x da dobradiça, largura da folha, meia largura livre do vão, distância do ponto `fresta` ao plano da porta
F.CABECA = Vector3.new(2.38, 7.7, -1.2) -- centro da cabeça na pose `espiar` (tests/test_fresta confere com o rig da arte)

--- ponta solta da folha aberta na fração t (0 a 1) -> x, z no referencial da porta
function F.ponta(t, giro)
	local a = t * giro
	return F.DOBRADICA - F.FOLHA * math.cos(a), F.FOLHA * math.sin(a)
end

-- o que se vê pelo vão a partir de p (referencial da porta): inclinações entre o batente e a ponta da folha -> de, até, distância | nil
local function janela(p, t, giro)
	local d = math.abs(p.Z)
	local x, z = F.ponta(t, giro)
	local dp = d + (p.Z > 0 and -z or z)
	if d < 0.5 or dp < 0.5 then return nil end
	return (-F.BATENTE - p.X) / d, math.min((x - p.X) / dp, (F.BATENTE - p.X) / d), d
end

--- onde ele fica para o olho desta pessoa. cf = porta; C = Config.MONSTRO.ESPIAR; giro = abertura total da folha (rad)
--- -> { cf (pés, de frente para o vão), abre (0 a 1), espelho (tomba para a esquerda), cabeca, fresta (ponto do vão, do lado da pessoa) } | nil
function F.lugar(cf, olho, C, giro)
	local p = cf:PointToObjectSpace(olho)
	local lado = p.Z > 0 and -1 or 1 -- -1 = ele na frente da porta (a folha abre para a pessoa); 1 = atrás dela
	local L = lado < 0 and C.FRENTE or C.ATRAS
	local de, ate, d = janela(p, L.ABRE, giro)
	if not de or (ate - de) * d < C.VAO then return nil end
	local meio = (de + ate) / 2
	local zPe = lado * L.LONGE
	local zCab = zPe + lado * F.CABECA.Z -- a cabeça vai para a frente, na direção do vão
	local xCab = p.X + meio * math.abs(zCab - p.Z)
	local xPe = xCab + F.CABECA.X -- a dobradiça fica em +X dos dois lados: o corpo se esconde para lá
	local pe = cf * CFrame.new(xPe, 0, zPe) * CFrame.Angles(0, lado < 0 and math.pi or 0, 0)
	return { cf = pe, abre = L.ABRE, espelho = lado > 0, cabeca = cf * Vector3.new(xCab, F.CABECA.Y, zCab), fresta = cf * Vector3.new(p.X + meio * (d - F.FOLGA), F.CABECA.Y - 1.2, -lado * F.FOLGA) }
end

--- esta pessoa vê a cabeça dele pela porta aberta na fração t?
function F.ve(cf, olho, cabeca, t, giro)
	local p, q = cf:PointToObjectSpace(olho), cf:PointToObjectSpace(cabeca)
	if p.Z * q.Z > 0 then return true end -- do mesmo lado que ele: a porta não tapa nada
	local de, ate = janela(p, t, giro)
	if not de then return false end
	local k = (q.X - p.X) / math.max(math.abs(q.Z - p.Z), 1e-3)
	return k > de and k < ate
end

return F

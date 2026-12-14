-- Wild Waters: regras puras da experiência do jogador (Story: WILD-EXPERIENCIA). Sem Instances: testável no mock.
--   areasDoca/pontoNaDoca: retângulos pisáveis do píer e o ponto seguro mais perto;
--   saidaBarco: onde o personagem fica ao sair do barco (píer se perto, senão em pé no convés; nunca na água);
--   guardaCamera/cameraBarco: a câmera não entra no casco nem desce abaixo da água (nada de câmera debaixo do píer);
--   entradaBarco: acelerador/leme do VehicleSeat ou, se zerados, do analógico do celular (PlayerModule);
--   aplicarCamera: zoom mínimo/máximo e oclusão Zoom num Player ou no StarterPlayer;
--   zonasToque: retângulos do pulo e do analógico do Roblox no celular (a UI do jogo fica fora deles).
-- Números: Config.EXPERIENCIA.
local Config = require(script.Parent.Config)
local E = Config.EXPERIENCIA
local Experiencia = {}

local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end

--- Retângulos pisáveis do píer a partir de Doca.geometria(). -> { { x0, x1, z0, z1, y, nome } }
function Experiencia.areasDoca(g)
	local D = Config.DOCA
	return {
		{ x0 = g.x0 - D.LARGURA / 2, x1 = g.x0 + D.LARGURA / 2, z0 = g.zAgua, z1 = g.zTerra, y = g.topo, nome = "pier" },
		{ x0 = g.x0 - D.CABECA.LARGURA / 2, x1 = g.x0 + D.CABECA.LARGURA / 2, z0 = g.zCabeca, z1 = g.zAgua, y = g.topo, nome = "cabeca" },
	}
end

--- Ponto do píer mais perto de p (no plano XZ), a borda studs das bordas. -> Vector3 (no deck), distância | nil
function Experiencia.pontoNaDoca(areas, p, borda)
	borda = borda or 0
	local melhor, dm = nil, math.huge
	for _, a in ipairs(areas or {}) do
		local x = clamp(p.X, a.x0 + borda, a.x1 - borda)
		local z = clamp(p.Z, a.z0 + borda, a.z1 - borda)
		local d = math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2)
		if d < dm then melhor, dm = Vector3.new(x, a.y, z), d end
	end
	return melhor, melhor and dm or nil
end

local function plano(v, padrao)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or padrao
end

--- Onde o HumanoidRootPart fica ao sair do barco (casco = CFrame do centro do Casco). deck = ponto em pé no convés
--- (local ao Casco; nil = SAIDA.DECK do jon14; WILD-BARCOS: atributo "Conves" do barco).
--- -> CFrame (em pé, olhando para o barco ou para a proa), "doca" | "convés"
function Experiencia.saidaBarco(casco, areas, deck)
	local S = E.SAIDA
	local p = casco.Position
	local q, d = Experiencia.pontoNaDoca(areas, p, S.BORDA)
	if q and d <= S.DIST_DOCA then
		local pos = Vector3.new(q.X, q.Y + S.ALTURA, q.Z)
		return CFrame.lookAt(pos, pos + plano(p - q, Vector3.new(0, 0, -1))), "doca"
	end
	local pos = casco:PointToWorldSpace(deck or S.DECK)
	return CFrame.lookAt(pos, pos + plano(casco.LookVector, Vector3.new(0, 0, -1))), "convés"
end

--- Corrige a posição da câmera: fora das caixas (cascos; { cf, size }) e acima da água quando o foco está acima dela.
--- -> Vector3, mudou (bool)
function Experiencia.guardaCamera(pos, foco, caixas, nivel)
	local C = E.CAMERA
	local novo = pos
	for _, cx in ipairs(caixas or {}) do
		local l = cx.cf:PointToObjectSpace(novo)
		local h = cx.size / 2
		local f = C.FOLGA_CASCO
		if math.abs(l.X) < h.X + f and math.abs(l.Y) < h.Y + f and math.abs(l.Z) < h.Z + f then
			novo = cx.cf:PointToWorldSpace(Vector3.new(l.X, h.Y + f, l.Z))
		end
	end
	if nivel and foco and foco.Y > nivel and novo.Y < nivel + C.ACIMA_AGUA then
		novo = Vector3.new(novo.X, nivel + C.ACIMA_AGUA, novo.Z)
	end
	return novo, (novo - pos).Magnitude > 1e-4
end

--- Caixa da câmera de um casco (a caixa de colisão + a borda da malha acima dela). tam = Casco.Size (nil = jon14).
function Experiencia.caixaCasco(cfCasco, tam)
	local B = Config.BARCO
	local extra = 1.6 -- a amurada da malha passa ~0,7 do topo da caixa de colisão
	return { cf = cfCasco * CFrame.new(0, extra / 2, 0), size = (tam or B.CASCO) + Vector3.new(0, extra, 0) }
end

--- Câmera de perseguição do barco: atrás e acima, olhando à frente; nunca no casco nem na água. -> CFrame
--- WILD-BARCOS: tam = Casco.Size; barco mais comprido que o jon14 afasta a câmera na mesma proporção.
function Experiencia.cameraBarco(cfCasco, nivel, tam)
	local C = Config.CAMERA
	local k = tam and math.max(1, tam.Z / Config.BARCO.CASCO.Z) or 1
	local look = plano(cfCasco.LookVector, Vector3.new(0, 0, -1))
	local pos = cfCasco.Position
	local alvo = pos + look * C.OLHAR_FRENTE * k + Vector3.new(0, 1.5, 0)
	local olho = pos - look * C.ATRAS * k + Vector3.new(0, C.ALTURA * k, 0)
	olho = Experiencia.guardaCamera(olho, alvo, { Experiencia.caixaCasco(cfCasco, tam) }, nivel)
	return CFrame.lookAt(olho, alvo)
end

--- Entrada do piloto: VehicleSeat (teclado/gamepad) ou, se zerado, o vetor do analógico (x = direita, z = -frente).
--- -> acelerador, leme (-1..1)
function Experiencia.entradaBarco(acel, leme, mv)
	acel, leme = acel or 0, leme or 0
	if math.abs(acel) > 0.01 or math.abs(leme) > 0.01 then return clamp(acel, -1, 1), clamp(leme, -1, 1) end
	if mv and mv.Magnitude > E.ENTRADA_MORTA then return clamp(-mv.Z, -1, 1), clamp(mv.X, -1, 1) end
	return 0, 0
end

--- Zoom e oclusão da câmera num Player (servidor) ou no StarterPlayer.
function Experiencia.aplicarCamera(alvo)
	local C = E.CAMERA
	alvo.CameraMinZoomDistance = C.MIN_ZOOM
	alvo.CameraMaxZoomDistance = C.MAX_ZOOM
	alvo.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode[C.OCLUSAO]
end

--- Retângulos (px, na tela W x H) do botão de pulo e da área do analógico do Roblox no celular.
--- -> { pulo = { x, y, w, h }, analogico = { x, y, w, h } }
function Experiencia.zonasToque(W, H)
	local P = E.PULO
	local j = math.min(W, H) <= P.MENOR and P.PEQUENO or P.GRANDE
	local A = E.ANALOGICO
	return {
		pulo = { W - j.DIREITA, H - j.ALTURA, j.TAM, j.TAM },
		analogico = { 0, H * A.TOPO, W * A.LARGURA, H * (1 - A.TOPO) },
	}
end

return Experiencia

-- Acabamentos: chave de material (design/materiais.md) -> aparência no Roblox (Story: FACELESS-SISTEMAS).
-- Com a biblioteca PBR no lugar (Shared/Materiais, gerada pelo build.py) usa MaterialVariant e a cor da peça só tinge (branco =
-- textura pura); sem ela, usa o material nativo e a cor daqui. É o único lugar que conhece as duas formas.
local A = {}
local Materiais = require(script.Parent.Materiais)
local C = Color3.fromRGB
local BRANCO = C(255, 255, 255)

-- chave = { material nativo, cor, transparência?, refletância? }
A.NATIVOS = {
	papel_vinho = { "Plaster", C(88, 34, 42) }, papel_saguao = { "Plaster", C(116, 74, 56) }, papel_quarto = { "Plaster", C(176, 160, 138) }, papel_escritorio = { "Plaster", C(74, 84, 58) },
	reboco = { "Plaster", C(168, 156, 134) }, reboco_podre = { "Plaster", C(118, 108, 84) }, rosto_gesso = { "Plaster", C(206, 200, 184) }, azulejo_branco = { "CeramicTiles", C(196, 192, 176) }, azulejo_verde = { "CeramicTiles", C(94, 122, 108) },
	bloco_pintado = { "Concrete", C(118, 122, 110) }, tijolo = { "Brick", C(96, 60, 48) }, concreto = { "Concrete", C(112, 109, 103) },
	linho = { "Fabric", C(196, 186, 162) }, inox = { "Metal", C(146, 146, 140) },
	carpete_vinho = { "Carpet", C(88, 28, 38) }, carpete_quarto = { "Carpet", C(108, 88, 72) }, taco = { "WoodPlanks", C(94, 62, 40) }, ladrilho_saguao = { "Marble", C(132, 122, 106) },
	ladrilho_banheiro = { "CeramicTiles", C(164, 166, 154) }, lajota = { "CeramicTiles", C(118, 98, 80) }, cimento = { "Concrete", C(94, 92, 88) }, chapa_xadrez = { "DiamondPlate", C(98, 98, 102) },
	passadeira = { "Carpet", C(108, 24, 36) }, tapete_saguao = { "Carpet", C(112, 32, 42) },
	teto_gesso = { "Plaster", C(166, 158, 142) }, teto_madeira = { "Wood", C(62, 38, 26) }, teto_ondulado = { "CorrodedMetal", C(92, 78, 68) },
	mogno = { "Wood", C(66, 34, 22) }, madeira_velha = { "WoodPlanks", C(92, 72, 54) }, madeira_pintada = { "Wood", C(172, 162, 138) }, latao = { "Metal", C(178, 142, 64), 0, 0.12 }, ferro = { "Metal", C(58, 58, 62) },
	metal_pintado = { "Metal", C(92, 104, 98) }, ferrugem = { "CorrodedMetal", C(116, 70, 48) }, cromado = { "Metal", C(190, 192, 196), 0, 0.2 }, tecido_cortina = { "Fabric", C(88, 28, 38) }, tecido_cama = { "Fabric", C(174, 162, 140) },
	couro = { "Leather", C(82, 42, 30) }, marmore = { "Marble", C(176, 168, 152) }, porcelana = { "SmoothPlastic", C(212, 208, 194) }, vidro_sujo = { "Glass", C(150, 160, 156), 0.45 }, papel_velho = { "Cardboard", C(210, 194, 156) },
	borracha = { "Rubber", C(34, 34, 36) }, plastico_bege = { "Plastic", C(174, 158, 126) }, lona = { "Fabric", C(134, 122, 98) }, folha_seca = { "Fabric", C(104, 82, 46) },
	-- só das peças provisórias
	luz = { "Neon", C(255, 196, 120) }, tela = { "Glass", C(20, 26, 28) }, agua = { "Glass", C(46, 56, 58), 0.35, 0.25 }, papelao = { "Cardboard", C(150, 112, 74) }, fumaca = { "SmoothPlastic", C(24, 24, 26) },
}

-- acabamento de cada tipo de ambiente: alto = parede de cima, baixo = lambri, ate = altura do lambri, guarnicao = rodapé e molduras
A.PAREDES = {
	saguao = { alto = "papel_saguao", baixo = "mogno", ate = 6, guarnicao = "mogno", ripas = true },
	corredor = { alto = "papel_vinho", baixo = "mogno", ate = 4.2, guarnicao = "mogno", ripas = true },
	quarto = { alto = "papel_quarto", baixo = "madeira_pintada", ate = 1.3, guarnicao = "madeira_pintada" },
	banheiro = { alto = "reboco", baixo = "azulejo_branco", ate = 7, guarnicao = "azulejo_branco" },
	escritorio = { alto = "papel_escritorio", baixo = "mogno", ate = 4.2, guarnicao = "mogno", ripas = true },
	tecnico = { alto = "reboco_podre", baixo = "azulejo_verde", ate = 8, guarnicao = "azulejo_verde" },
	concreto = { alto = "bloco_pintado", baixo = "bloco_pintado", ate = 4, guarnicao = "cimento", faixa = C(86, 92, 84) },
}

-- piso/teto -> módulos do kit (malha enviada) quando existirem
A.MODULO_PISO = { ladrilho_saguao = "piso_saguao", taco = "piso_madeira", carpete_vinho = "piso_carpete", carpete_quarto = "piso_carpete", ladrilho_banheiro = "piso_banheiro", lajota = "piso_tecnico", cimento = "piso_concreto" }
A.REVESTIR_PISO = { carpete_quarto = "quarto" } -- mesma malha, outro material (build.py REVESTIR)
A.MODULO_TETO = { teto_madeira = "teto_saguao", teto_gesso = "teto_gesso", concreto = "teto_concreto", teto_ondulado = "teto_concreto" }

--- a biblioteca de texturas tem esta chave?
function A.temTextura(chave)
	return Materiais.materiais[chave] ~= nil
end

--- cor que tinge a textura para chegar perto da cor pedida (nunca clareia: textura x cor <= textura)
local function tinta(cor, base)
	local r, g, b = cor.R / math.max(base.R, 0.02), cor.G / math.max(base.G, 0.02), cor.B / math.max(base.B, 0.02)
	local m = math.max(r, g, b, 1)
	return Color3.new(r / m, g / m, b / m)
end

--- { material, variante, cor, transparencia, reflexo } de uma chave; cor = cor final desejada (Color3) ou nil
function A.info(chave, cor)
	local n = A.NATIVOS[chave]
	assert(n, "material sem acabamento: " .. tostring(chave))
	local m = Materiais.materiais[chave]
	if m then
		local base = C(m.tom[1], m.tom[2], m.tom[3])
		return { material = Enum.Material[m.base], variante = m.nome, cor = cor and tinta(cor, base) or BRANCO, transparencia = n[3] or 0, reflexo = 0 }
	end
	return { material = Enum.Material[n[1]], variante = "", cor = cor or n[2], transparencia = n[3] or 0, reflexo = n[4] or 0 }
end

--- veste uma Part comum (peças provisórias, pisos, tetos)
function A.vestir(p, chave, cor)
	local i = A.info(chave, cor)
	p.Material = i.material
	if i.variante ~= "" then p.MaterialVariant = i.variante end
	p.Color = i.cor
	p.Transparency = i.transparencia
	p.Reflectance = i.reflexo
	return i
end

--- tinge uma malha do kit: a cor do SurfaceAppearance que já veio dentro dela (ou a da peça, sem textura)
function A.tingirMalha(p, chave, cor)
	local s = p:FindFirstChildOfClass("SurfaceAppearance")
	if s then s.Color = A.info(chave, cor).cor else p.Color = cor end
end

return A

-- "Seu Personagem": o que o jogador pode escolher para o próprio boneco (página do Diário de Bordo).
-- Fonte única: o servidor valida e salva (PlayerData.visual) e veste o personagem (Personagem + Shared/Vestir);
-- o cliente mostra (Livro.client). Tudo de graça.
--
-- Cada categoria tem opções com um id (texto: é o que fica no save, então não renomeie um id já publicado) e um
-- nome. Rostos e roupas são arte própria (tools/arte_personagem.py, imagens em Shared/ImagensLivro); os cabelos
-- são acessórios feitos pelo próprio Roblox (criador Roblox), vestidos pelo HumanoidDescription; os sapatos são
-- peças 3D montadas em Shared/Vestir.
local Imagens = require(script.Parent.ImagensLivro)

local Aparencia = {}

-- Atlas dos ícones (roupa_icones.png, células de 128 px, 8 por linha): camisas, calças, sapatos.
Aparencia.ICONES = Imagens.roupa_icones or ""
Aparencia.ICONE_PX = 128

local function pele(id: string, nome: string, r: number, g: number, b: number)
	return { id = id, nome = nome, cor = Color3.fromRGB(r, g, b) }
end
local function rosto(id: string, nome: string)
	return { id = id, nome = nome, imagem = Imagens["rosto_" .. id] or "" }
end
local function cabelo(id: string, nome: string, asset: number?)
	return { id = id, nome = nome, asset = asset }
end
local icone = 0
local function roupa(tipo: string, id: string, nome: string)
	local o = { id = id, nome = nome, imagem = Imagens[tipo .. "_" .. id] or "", icone = icone }
	icone += 1
	return o
end
-- cabedal (a parte de cima), sola, detalhe (listras/cadarço), estilo: "tenis" | "bota" | "chinelo"
local function sapato(id: string, nome: string, cab: Color3, sola: Color3, det: Color3, estilo: string)
	local o = { id = id, nome = nome, cabedal = cab, sola = sola, detalhe = det, estilo = estilo, icone = icone }
	icone += 1
	return o
end
local rgb = Color3.fromRGB

Aparencia.categorias = {
	{
		id = "pele",
		nome = "Pele",
		opcoes = {
			pele("porcelana", "Porcelana", 255, 229, 206),
			pele("clara", "Clara", 243, 205, 170),
			pele("pessego", "Pêssego", 234, 184, 146),
			pele("dourada", "Dourada", 214, 160, 118),
			pele("morena", "Morena", 186, 128, 90),
			pele("canela", "Canela", 150, 98, 66),
			pele("castanha", "Castanha", 112, 70, 46),
			pele("ebano", "Ébano", 76, 48, 32),
			pele("amarela", "Amarelo clássico", 245, 205, 48),
			pele("robo", "Cinza robô", 160, 165, 172),
		},
	},
	{
		id = "rosto",
		nome = "Rosto",
		opcoes = {
			rosto("sorriso", "Sorriso"),
			rosto("alegre", "Sorrisão"),
			rosto("piscada", "Piscadinha"),
			rosto("focado", "Focado"),
			rosto("oculos", "Óculos de sol"),
			rosto("tranquilo", "Tranquilo"),
			rosto("sardas", "Sardas"),
			rosto("surpreso", "Surpreso"),
			rosto("bigode", "Bigodão"),
		},
	},
	{
		id = "cabelo",
		nome = "Cabelo",
		-- ids de acessórios de cabelo do catálogo, todos com criador Roblox (conferidos pela Open Cloud)
		opcoes = {
			cabelo("nenhum", "Careca", nil),
			cabelo("pal", "Curto dourado", 63690008),
			cabelo("castanho", "Castanho clássico", 62234425),
			cabelo("topete", "Topete castanho", 376548738),
			cabelo("espetado", "Loiro espetado", 376524487),
			cabelo("arrepiado", "Loiro arrepiado", 4637254498),
			cabelo("repartido", "Repartido", 62743701),
			cabelo("franja", "Franja escura", 32278814),
			cabelo("baguncado", "Bagunçado", 26658141),
			cabelo("liso", "Liso escuro", 20573078),
			cabelo("radical", "Espetado preto", 16630147),
			cabelo("azul", "Azul radical", 451221329),
			cabelo("coque", "Coque lilás", 451220849),
			cabelo("coque_ruivo", "Coque ruivo", 62724852),
			cabelo("tiara", "Comprido com tiara", 13745548),
			cabelo("tiara_vermelha", "Preto com tiara", 14815761),
		},
	},
	{
		id = "camisa",
		nome = "Camisa",
		opcoes = {
			roupa("camisa", "porto", "Camiseta Porto Solaris"),
			roupa("camisa", "mecanico", "Macacão de mecânico"),
			roupa("camisa", "corrida", "Jaqueta de corrida"),
			roupa("camisa", "praia", "Camisa de praia"),
			roupa("camisa", "moletom", "Moletom com capuz"),
			roupa("camisa", "regata", "Regata listrada"),
			roupa("camisa", "xadrez", "Camisa xadrez"),
			roupa("camisa", "polo", "Polo da concessionária"),
		},
	},
	{
		id = "calca",
		nome = "Calça",
		opcoes = {
			roupa("calca", "jeans", "Jeans"),
			roupa("calca", "mecanico", "Macacão de mecânico"),
			roupa("calca", "corrida", "Calça de corrida"),
			roupa("calca", "bermuda", "Bermuda cargo"),
			roupa("calca", "cargo", "Calça cargo"),
			roupa("calca", "moletom", "Calça de moletom"),
			roupa("calca", "saia", "Saia jeans"),
		},
	},
	{
		id = "sapato",
		nome = "Sapato",
		opcoes = {
			sapato("tenis_branco", "Tênis branco", rgb(240, 240, 236), rgb(206, 170, 118), rgb(70, 120, 200), "tenis"),
			sapato("tenis_vermelho", "Tênis de corrida", rgb(200, 40, 44), rgb(244, 244, 240), rgb(244, 244, 240), "tenis"),
			sapato("tenis_preto", "Tênis preto", rgb(40, 40, 44), rgb(244, 244, 240), rgb(220, 220, 220), "tenis"),
			sapato("skate", "Tênis de skate", rgb(44, 70, 140), rgb(244, 244, 240), rgb(250, 200, 60), "tenis"),
			sapato("bota", "Bota de oficina", rgb(112, 72, 42), rgb(44, 34, 28), rgb(210, 180, 120), "bota"),
			sapato("chinelo", "Chinelo", rgb(240, 240, 236), rgb(40, 120, 200), rgb(240, 240, 236), "chinelo"),
		},
	},
}

-- Aparencia.porId[categoria] = categoria; Aparencia.opcoes[categoria][opção] = opção
Aparencia.porId = {}
Aparencia.opcoes = {}
for _, cat in Aparencia.categorias do
	Aparencia.porId[cat.id] = cat
	local m = {}
	for _, o in cat.opcoes do
		m[o.id] = o
	end
	Aparencia.opcoes[cat.id] = m
end

-- O visual de quem abre a página pela primeira vez.
Aparencia.PADRAO = { pele = "dourada", rosto = "sorriso", cabelo = "pal", camisa = "porto", calca = "jeans", sapato = "tenis_branco" }

export type Visual = { pele: string, rosto: string, cabelo: string, camisa: string, calca: string, sapato: string }

-- Um visual completo e válido (cópia), ou nil se faltar ou sobrar algo: o servidor só aceita assim.
function Aparencia.validar(v: any): Visual?
	if type(v) ~= "table" then
		return nil
	end
	local out = {}
	for _, cat in Aparencia.categorias do
		local id = v[cat.id]
		if type(id) ~= "string" or not Aparencia.opcoes[cat.id][id] then
			return nil
		end
		out[cat.id] = id
	end
	for k in v do
		if not Aparencia.porId[k] then
			return nil
		end
	end
	return out :: any
end

-- Um visual salvo, consertado: o que não existe mais (id renomeado, save antigo) volta para o padrão.
function Aparencia.consertar(v: any): Visual
	local out = table.clone(Aparencia.PADRAO)
	if type(v) == "table" then
		for _, cat in Aparencia.categorias do
			local id = v[cat.id]
			if type(id) == "string" and Aparencia.opcoes[cat.id][id] then
				out[cat.id] = id
			end
		end
	end
	return out :: any
end

-- Um visual sorteado (rng: um Random). Pele e rosto também.
function Aparencia.sortear(rng: Random): Visual
	local out = {}
	for _, cat in Aparencia.categorias do
		out[cat.id] = cat.opcoes[rng:NextInteger(1, #cat.opcoes)].id
	end
	return out :: any
end

function Aparencia.opcao(categoria: string, id: string?)
	local m = Aparencia.opcoes[categoria]
	return m and id and m[id] or nil
end

-- Miniatura de um cabelo do catálogo (o Roblox desenha).
function Aparencia.miniaturaCabelo(asset: number): string
	return "rbxthumb://type=Asset&id=" .. asset .. "&w=150&h=150"
end

return Aparencia

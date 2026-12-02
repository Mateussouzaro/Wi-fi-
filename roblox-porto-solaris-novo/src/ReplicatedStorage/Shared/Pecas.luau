-- Oficina: as peças que o jogador compra e instala em cada carro dele (página "Oficina" do Diário de Bordo).
-- Fonte única de dados: o servidor valida e cobra (ShopService.peca), monta (CarBuilder -> PecasCarro) e dá a
-- velocidade/força ao carro (Pecas.desempenho); o cliente mostra (Livro.client).
--
-- Cada categoria tem opções com um id (texto: é o que fica no save, então não renomeie um id já publicado), nome,
-- preço em Solaris$ e, quando muda o desempenho, vel (multiplica a velocidade máxima) e forca (multiplica a força,
-- isto é, a aceleração). A peça de fábrica é Pecas.ORIGINAL e é grátis. Uma peça comprada fica do jogador naquele
-- carro: tirar e pôr de novo não cobra outra vez.
local CarCatalog = require(script.Parent.CarCatalog)

local Pecas = {}

Pecas.ORIGINAL = "original"

-- Rodas de outro carro do porto: o preço sobe com o preço do carro de onde elas vêm (o mais barato 1.500,
-- o Mistral W16 6.500), arredondado para centenas.
Pecas.RODA_BASE, Pecas.RODA_FRACAO = 1500, 0.02
local function precoRoda(def): number
	return Pecas.RODA_BASE + math.floor(def.price * Pecas.RODA_FRACAO / 100 + 0.5) * 100
end

local rodas = {}
for _, def in CarCatalog.list do
	table.insert(rodas, { id = def.id, nome = "Rodas do " .. def.name, preco = precoRoda(def) })
end

-- Cores do neon (luz embaixo do carro).
local function neon(id: string, nome: string, cor: Color3)
	return { id = id, nome = nome, preco = 3000, cor = cor }
end

Pecas.categorias = {
	{
		id = "rodas",
		nome = "Rodas",
		dica = "Rodas de outro carro do porto.",
		opcoes = rodas,
	},
	{
		id = "aerofolio",
		nome = "Aerofólio",
		dica = "Asa atrás; nos carros altos, no teto.",
		opcoes = {
			{ id = "esportiva", nome = "Asa esportiva", preco = 2500, desc = "baixa, na cor do carro" },
			{ id = "corrida", nome = "Asa de corrida", preco = 5000, desc = "fibra de carbono" },
			{ id = "pista", nome = "Asa de pista", preco = 9000, desc = "alta, com placas laterais" },
		},
	},
	{
		id = "suspensao",
		nome = "Suspensão",
		dica = "Carroceria mais perto do chão.",
		-- desce: fração da altura livre do carro (do chão até o ponto mais baixo da carroceria)
		opcoes = {
			{ id = "rebaixada", nome = "Rebaixada", preco = 2000, desce = 0.45, desc = "desce um pouco" },
			{ id = "regua", nome = "Na régua", preco = 4500, desce = 0.8, desc = "quase raspando" },
		},
	},
	{
		id = "neon",
		nome = "Neon",
		dica = "Luz colorida embaixo do carro.",
		opcoes = {
			neon("azul", "Azul gelo", Color3.fromRGB(0, 190, 255)),
			neon("roxo", "Roxo", Color3.fromRGB(150, 70, 255)),
			neon("rosa", "Rosa", Color3.fromRGB(255, 60, 190)),
			neon("verde", "Verde", Color3.fromRGB(40, 255, 130)),
			neon("vermelho", "Vermelho", Color3.fromRGB(255, 45, 45)),
			neon("laranja", "Laranja", Color3.fromRGB(255, 140, 20)),
			neon("branco", "Branco", Color3.fromRGB(235, 245, 255)),
		},
	},
	{
		id = "escape",
		nome = "Escapamento",
		dica = "Ponteiras novas na traseira.",
		-- saidas: quantas ponteiras; central: as duas juntas no meio
		opcoes = {
			{ id = "duplo", nome = "Duplo esportivo", preco = 1500, saidas = 2, desc = "uma de cada lado" },
			{ id = "quadruplo", nome = "Quádruplo", preco = 3000, saidas = 4, desc = "duas de cada lado" },
			{ id = "central", nome = "Central de corrida", preco = 6000, saidas = 2, central = true, desc = "titânio, no meio" },
		},
	},
	{
		id = "motor",
		nome = "Motor",
		dica = "Mais velocidade máxima e mais força.",
		opcoes = {
			{ id = "estagio1", nome = "Estágio 1", preco = 4000, vel = 1.04, forca = 1.10 },
			{ id = "estagio2", nome = "Estágio 2", preco = 10000, vel = 1.08, forca = 1.18 },
			{ id = "estagio3", nome = "Estágio 3", preco = 22000, vel = 1.12, forca = 1.25 },
		},
	},
	{
		id = "turbo",
		nome = "Turbo",
		dica = "Arranca mais forte.",
		opcoes = {
			{ id = "turbo", nome = "Turbo", preco = 8000, vel = 1.03, forca = 1.12 },
			{ id = "biturbo", nome = "Biturbo", preco = 18000, vel = 1.06, forca = 1.25 },
		},
	},
}

-- Pecas.porId[categoria] = categoria; Pecas.opcoes[categoria][opção] = opção
Pecas.porId = {}
Pecas.opcoes = {}
for _, cat in Pecas.categorias do
	Pecas.porId[cat.id] = cat
	local m = {}
	for _, o in cat.opcoes do
		m[o.id] = o
	end
	Pecas.opcoes[cat.id] = m
end

-- A opção (tabela) se ela existe para este carro; nil para a original ou para algo que não existe.
-- (As rodas do próprio carro são a original.)
function Pecas.opcao(def, categoria: any, id: any)
	if type(categoria) ~= "string" or type(id) ~= "string" then
		return nil
	end
	local m = Pecas.opcoes[categoria]
	local o = m and m[id]
	if not o or (categoria == "rodas" and def and id == def.id) then
		return nil
	end
	return o
end

-- Cópia limpa do que está instalado: só categorias e opções que existem para este carro.
function Pecas.limpar(def, usando: any): { [string]: string }
	local out = {}
	if type(usando) == "table" then
		for cat, id in usando do
			if Pecas.opcao(def, cat, id) then
				out[cat] = id
			end
		end
	end
	return out
end

-- Velocidade máxima e força do carro com as peças instaladas (multiplicadores de motor e turbo).
function Pecas.desempenho(def, usando: any): (number, number)
	local vel, forca = def.topSpeed, def.torque
	if type(usando) == "table" then
		for _, cat in { "motor", "turbo" } do
			local o = Pecas.opcao(def, cat, usando[cat])
			if o then
				vel *= o.vel or 1
				forca *= o.forca or 1
			end
		end
	end
	return math.floor(vel + 0.5), math.floor(forca + 0.5)
end

-- Nome da peça numa frase ("Neon roxo", "Rodas do Mistral W16", "Estágio 2"): a cor sozinha não diz que é neon.
function Pecas.nomeCompleto(categoria: string, o): string
	if categoria == "neon" then
		return "Neon " .. string.lower(o.nome)
	end
	return o.nome
end

-- Chave de uma peça comprada (no save: pecas[carro].compradas[chave] = true).
function Pecas.chave(categoria: string, id: string): string
	return categoria .. ":" .. id
end

return Pecas

-- Loja com Robux de Porto Solaris: os passes (compra única, para sempre) e os produtos (repetíveis). Fonte única de
-- dados: o servidor concede (ServerStorage/Modules/Robux), a Vitrine VIP e o Diário mostram, e
-- tools/criar_robux.py cria os itens no Roblox (lê as linhas passe(...)/produto(...) abaixo: mantenha uma por linha).
--
--   chave  texto permanente: fica no save (robux.passes). Nunca renomeie nem apague uma chave publicada; para tirar
--          um item da loja, venda = false.
--   venda  à venda nesta versão do jogo (o criar_robux.py liga e desliga o "à venda" do Roblox com isto).
--   robux  preço em Robux; icone = nome do .png do ícone feito pelo dono (sem a extensão; o criar_robux.py usa a
--          versão mais nova: nome_v2.png antes de nome.png).
--   carro (passe de uma Edição VIP, CarCatalog.vip), efeito ("dobro" | "vip"), peca ("categoria:opção" da Oficina),
--   solaris (Solaris$ de um pacote).
-- Os ids do Roblox ficam em IdsRobux (gerado). Sem id o item aparece "em breve" e nunca abre a janela de compra.
-- Nada aqui é aleatório nem trocável entre jogadores: o jogo não precisa do PolicyService.
local IdsRobux = require(script.Parent.IdsRobux)

local LojaRobux = {}

-- O ícone do Robux nas fontes do Roblox (Gotham, BuilderSans). No livro (letra de mão) vai a palavra "Robux".
-- Nunca "R$": no Brasil é o real.
LojaRobux.GLIFO = utf8.char(0xE002)

export type Item = {
	chave: string,
	tipo: string, -- "passe" | "produto"
	robux: number,
	venda: boolean,
	nome: string,
	desc: string,
	icone: string,
	carro: string?,
	efeito: string?,
	peca: string?,
	solaris: number?,
}

local function item(tipo: string, chave: string, robux: number, venda: boolean, nome: string, desc: string, icone: string, extra: { [string]: any }?): Item
	local it: any = { chave = chave, tipo = tipo, robux = robux, venda = venda, nome = nome, desc = desc, icone = icone }
	if extra then
		for k, v in extra do
			it[k] = v
		end
	end
	return it
end
local function passe(...)
	return item("passe", ...)
end
local function produto(...)
	return item("produto", ...)
end

LojaRobux.itens = {
	passe("carro_sora_vip", 299, true, "Sora GT VIP", "Edição VIP do Sora GT: pintura cromada, neon turquesa e mais velocidade. Fica na sua garagem para sempre.", "vip_sora_gt", { carro = "marlin_rs_vip" }),
	passe("carro_charger_vip", 299, true, "Brava Charger VIP", "Edição VIP do Brava Charger Wide: cromo negro, neon lima e mais força. Fica na sua garagem para sempre.", "vip_brava_charger", { carro = "brava_charger_vip" }),
	passe("carro_vulpes_vip", 299, true, "Vulpes GT-S VIP", "Edição VIP do Vulpes GT-S: pintura de ouro, neon dourado e mais velocidade. Fica na sua garagem para sempre.", "vip_vulpes_gts", { carro = "corvo_gtr_vip" }),
	passe("dinheiro_dobro", 199, false, "Dinheiro em dobro", "Ganhe o dobro de Solaris$ dirigindo pelas ruas de Porto Solaris, para sempre.", "dinheiro_dobro", { efeito = "dobro" }),
	passe("passe_vip", 249, false, "Passe VIP", "Etiqueta VIP em cima do seu personagem, pinturas cromadas e douradas e cores de neon exclusivas na Oficina.", "passe_vip", { efeito = "vip" }),
	passe("rodas_ouro", 99, false, "Rodas de ouro", "Aros dourados para todos os seus carros, na Oficina do Diário de Bordo.", "rodas_douradas", { peca = "rodas:ouro" }),
	passe("asa_cromo", 99, false, "Asa cromada", "Aerofólio de pista cromado para todos os seus carros, na Oficina do Diário de Bordo.", "aerofolio_cromado", { peca = "aerofolio:cromo" }),
	passe("neon_arcoiris", 149, false, "Neon arco-íris", "Neon que troca de cor sem parar, para todos os seus carros, na Oficina do Diário de Bordo.", "neon_arcoiris", { peca = "neon:arcoiris" }),
	produto("solaris_15k", 49, false, "15.000 Solaris$", "15.000 Solaris$ na sua carteira para comprar carros, pinturas e peças.", "solaris_pequeno", { solaris = 15000 }),
	produto("solaris_50k", 149, false, "50.000 Solaris$", "50.000 Solaris$ na sua carteira para comprar carros, pinturas e peças.", "solaris_medio", { solaris = 50000 }),
	produto("solaris_150k", 399, false, "150.000 Solaris$", "150.000 Solaris$ na sua carteira para comprar carros, pinturas e peças.", "solaris_grande", { solaris = 150000 }),
}

-- LojaRobux.porChave[chave] = item
LojaRobux.porChave = {} :: { [string]: Item }
for _, it in LojaRobux.itens do
	LojaRobux.porChave[it.chave] = it
end

-- Emoji do item na Loja VIP do Diário enquanto o ícone do dono (icone) não está em ImagensLivro.
LojaRobux.EMOJI = { carro = "🏎️", dobro = "💰", vip = "⭐", rodas = "🛞", aerofolio = "🏁", neon = "🌈", solaris = "💵" }
function LojaRobux.emoji(it: Item): string
	local E = LojaRobux.EMOJI
	if it.carro then
		return E.carro
	elseif it.efeito then
		return E[it.efeito] or "⭐"
	elseif it.peca then
		return E[string.match(it.peca, "^[^:]+")] or "⭐"
	end
	return E.solaris
end

-- O id do Roblox de um item, ou nil quando ele ainda não foi criado (IdsRobux sem a chave, ou 0).
function LojaRobux.id(chave: any): number?
	local id = type(chave) == "string" and IdsRobux[chave]
	if type(id) == "number" and id > 0 then
		return id
	end
	return nil
end

-- O item de um id do Roblox ("passe" ou "produto"), ou nil se o id não é de nenhum item deste tipo.
function LojaRobux.porId(tipo: string, id: any): Item?
	if type(id) ~= "number" then
		return nil
	end
	for _, it in LojaRobux.itens do
		if it.tipo == tipo and LojaRobux.id(it.chave) == id then
			return it
		end
	end
	return nil
end

-- Pode abrir a janela de compra: está à venda nesta versão e já tem id no Roblox.
function LojaRobux.disponivel(chave: any): boolean
	if type(chave) ~= "string" then
		return false
	end
	local it = LojaRobux.porChave[chave]
	return it ~= nil and it.venda == true and LojaRobux.id(chave) ~= nil
end

-- Preço para a tela: "299 Robux" (letra de mão do livro) ou, com glifo = true, o ícone do Robux e o número
-- (fontes do Roblox: botões, placas, a janela do ProximityPrompt).
function LojaRobux.preco(robux: number, glifo: boolean?): string
	if glifo then
		return LojaRobux.GLIFO .. " " .. tostring(robux)
	end
	return tostring(robux) .. " Robux"
end

return LojaRobux

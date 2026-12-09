-- Upgrades da garagem (design/brief.md §4 "Upgrades"). Story: ROUBE-C. Custos em Shared/Economia, números em
-- Config.UPGRADES. Remoto ComprarUpgrade(tipo, itemId): vaga, expansao, portao, bonusRenda, escudo, iluminacao,
-- decoracao. Iluminação e decoração são só visuais (atributos Iluminacao/Decoracao da garagem; a UI e F desenham).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Economia = require(RS.Shared.Economia)

local U = Config.UPGRADES
local Upgrades = {}
local ctx

function Upgrades.iniciar(c) ctx = c end

local function indiceDe(lista, id)
	for i, x in ipairs(lista) do
		if x.id == id then return i, x end
	end
	return nil
end

--- Custo do próximo nível do tipo (nil = máximo/inválido). Para iluminacao/decoracao, o custo do item.
function Upgrades.custo(plr, tipo: string, itemId: string?): number?
	local d = ctx.dados.get(plr)
	if not d then return nil end
	local up = d.upgrades
	if tipo == "vaga" then
		local n = up.vagas + 1
		if n > Economia.tetoVagas(up.expansao) then return nil end
		return Economia.custoVaga(n)
	elseif tipo == "expansao" then return Economia.custoExpansao(up.expansao)
	elseif tipo == "portao" then return Economia.custoPortao(up.portao)
	elseif tipo == "bonusRenda" then return Economia.custoBonusRenda(up.bonusRenda)
	elseif tipo == "escudo" then return Economia.custoEscudo(ctx.renda.porSeg(plr))
	elseif tipo == "iluminacao" then
		local i, x = indiceDe(U.ILUMINACAO, itemId)
		return (i and i ~= up.iluminacao) and x.custo or nil
	elseif tipo == "decoracao" then
		local i, x = indiceDe(U.DECORACAO, itemId)
		return (i and not up.decoracao[itemId]) and x.custo or nil
	end
	return nil
end

--- Compra. true, novoValor | false, motivo.
function Upgrades.comprar(plr, tipo, itemId)
	local d = ctx.dados.get(plr)
	if not d or type(tipo) ~= "string" then return false, "invalido" end
	local custo = Upgrades.custo(plr, tipo, itemId)
	if not custo then
		local valido = ({ vaga = 1, expansao = 1, portao = 1, bonusRenda = 1, escudo = 1, iluminacao = 1, decoracao = 1 })[tipo]
		return false, valido and "maximo" or "invalido"
	end
	local agora = ctx.agora()
	if tipo == "escudo" and os.time() < (d.escudoRecargaAte or 0) then return false, "recarga" end
	if not ctx.dados.gastar(plr, custo) then return false, "sem_dinheiro" end
	local up = d.upgrades
	if tipo == "vaga" then up.vagas = up.vagas + 1
	elseif tipo == "expansao" then up.expansao = up.expansao + 1
	elseif tipo == "portao" then up.portao = up.portao + 1
	elseif tipo == "bonusRenda" then up.bonusRenda = up.bonusRenda + 1
	elseif tipo == "escudo" then
		ctx.roubo.darEscudo(plr, agora + U.ESCUDO_DURACAO)
		d.escudoRecargaAte = os.time() + U.ESCUDO_RECARGA
	elseif tipo == "iluminacao" then up.iluminacao = indiceDe(U.ILUMINACAO, itemId)
	elseif tipo == "decoracao" then up.decoracao[itemId] = true
	end
	ctx.garagens.aplicarUpgrades(plr)
	ctx.sujo(plr)
	return true, up[tipo] or custo
end

return Upgrades

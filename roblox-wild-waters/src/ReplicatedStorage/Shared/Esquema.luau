-- Wild Waters: esquema VERSIONADO do save do jogador (PlayerData guarda exatamente isto). Story: WILD-PESCA.
-- Mudança de campo: subir VERSAO e escrever a migração em Esquema.migrar (nunca apagar dado do jogador).
--   peixes[uid] = { e = especieId, p = peso kg, c = comprimento cm, r = raridade (índice), t = os.time(), f = favorito }
--   recordes[especieId] = maior peso; stats = contadores; prefs.protegerRaros = "Vender tudo" pula favoritos e raros.
-- v2 (WILD-LOJAS): loja = Shared/Loja.padrao() (barcos/varas/molinetes possuídos, iscas = estoque, equip) e
--   recibos[PurchaseId] = os.time() (Robux já entregues: ProcessReceipt idempotente). Migração v1 -> v2: dinheiro, peixes
--   e o resto ficam; ganha os itens iniciais equipados (Loja.sanear).
-- Save de versão MAIOR que a deste servidor (servidor velho depois de um update): carrega só para jogar e NÃO salva
-- (Esquema.migrar devolve "futuro"), para não perder campos novos.
local Config = require(script.Parent.Config)
local Loja = require(script.Parent.Loja)
local Esquema = {}

Esquema.VERSAO = 2

local PADRAO = {
	versao = 2,
	dinheiro = 0,
	xp = 0,
	peixes = {},
	recordes = {},
	stats = { capturas = 0, vendidos = 0, ganhos = 0, arrebentou = 0, escapou = 0, lances = 0, lojaGastos = 0 },
	prefs = { protegerRaros = true },
	loja = Loja.padrao(),
	recibos = {},
}

local function copia(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = copia(x) end
	return t
end

local function completar(d, p)
	for k, v in pairs(p) do
		if d[k] == nil or type(d[k]) ~= type(v) then
			d[k] = copia(v)
		elseif type(v) == "table" and next(v) ~= nil then
			completar(d[k], v)
		end
	end
end

local function numero(x) return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge end

--- Save novo (cópia profunda do padrão).
function Esquema.novo() return copia(PADRAO) end

--- Peixe do save é válido? (espécie e raridade existem, peso e comprimento positivos)
function Esquema.peixeValido(x)
	if type(x) ~= "table" or type(x.e) ~= "string" or not numero(x.p) or x.p <= 0 or not numero(x.c) then return false end
	if type(x.r) ~= "number" or not Config.RARIDADES[x.r] then return false end
	for _, e in ipairs(Config.ESPECIES) do if e.id == x.e then return true end end
	return false
end

--- Completa/conserta um save antigo, parcial ou corrompido e aplica as migrações de versão.
--- -> dados, estado ("ok" | "novo" | "futuro")
function Esquema.migrar(d)
	if type(d) ~= "table" then return Esquema.novo(), "novo" end
	local de = tonumber(d.versao) or 0
	if de > Esquema.VERSAO then return d, "futuro" end
	-- v0 (sem campo versao: saves de teste da fatia vertical) -> v1: só completar os campos.
	completar(d, PADRAO)
	if not numero(d.dinheiro) or d.dinheiro < 0 then d.dinheiro = 0 end
	d.dinheiro = math.floor(d.dinheiro)
	if not numero(d.xp) or d.xp < 0 then d.xp = 0 end
	d.xp = math.floor(d.xp)
	for uid, x in pairs(d.peixes) do
		if type(uid) ~= "string" or not Esquema.peixeValido(x) then d.peixes[uid] = nil else x.f = x.f == true end
	end
	for k, v in pairs(d.recordes) do if type(k) ~= "string" or not numero(v) then d.recordes[k] = nil end end
	-- v1 -> v2 (WILD-LOJAS): completar já pôs a loja padrão; sanear conserta qualquer versão
	d.loja = Loja.sanear(d.loja)
	local recibos = {}
	for k, t in pairs(d.recibos) do if type(k) == "string" and numero(t) then recibos[k] = t end end
	d.recibos = recibos
	d.versao = Esquema.VERSAO
	return d, "ok"
end

--- Quantos peixes no save.
function Esquema.contar(d)
	local n = 0
	for _ in pairs(d.peixes) do
		n += 1
	end
	return n
end

return Esquema

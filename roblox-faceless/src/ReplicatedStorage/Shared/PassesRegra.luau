-- PassesRegra: quais gamepasses existem de verdade (Story: FACELESS-SISTEMAS). Os ids vêm de config/ids.json ("passes": { "<chave>": id });
-- sem id não há botão, pedido nem vantagem.
local R = {}

--- ids = { [chave] = número } -> lista { chave, id } só dos que têm id, sempre na mesma ordem
function R.ativos(ids)
	local t = {}
	for chave, id in pairs(ids or {}) do if type(id) == "number" and id > 0 then table.insert(t, { chave = chave, id = id }) end end
	table.sort(t, function(a, b) return a.chave < b.chave end)
	return t
end

return R

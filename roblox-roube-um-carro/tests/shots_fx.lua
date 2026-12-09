-- Fotos dos efeitos (Story: ROUBE-BONITO-FX): SHOTS=tests/shots_fx.lua PREFIXO=roube-bonito- node tests/gui_render.js fx-
-- Roda tests/shots.lua trocando o test_ui_mobile pelo tests/test_fx_ui.lua (fotos fx-perfeito, fx-voo, fx-sniper).
local dofile0 = dofile
dofile = function(p)
	if p == "tests/test_ui_mobile.lua" then
		dofile = dofile0
		return dofile0("tests/test_fx_ui.lua")
	end
	return dofile0(p)
end
dofile0("tests/shots.lua")

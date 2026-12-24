-- Fotos da v3 (Story: ROUBE-V3-VOO): SHOTS=tests/shots_v3.lua PREFIXO=roube- node tests/gui_render.js v3-
-- Roda tests/shots.lua trocando o test_ui_mobile pelo tests/test_v3_ui.lua (fotos v3-voo e v3-escondido).
local dofile0 = dofile
dofile = function(p)
	if p == "tests/test_ui_mobile.lua" then
		dofile = dofile0
		return dofile0("tests/test_v3_ui.lua")
	end
	return dofile0(p)
end
dofile0("tests/shots.lua")

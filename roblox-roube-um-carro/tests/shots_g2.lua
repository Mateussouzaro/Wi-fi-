-- Fotos do loop da v2 (G2/G4a, Story: ROUBE-V2-G2): SHOTS=tests/shots_g2.lua node tests/gui_render.js v2-g2
-- Roda tests/shots.lua (FOTO/FIM_FOTOS da etapa E) trocando o test_ui_mobile pelo tests/test_g2_ui.lua, que tira as
-- fotos v2-g2-medidor, v2-g2-revelacao e v2-g2-carga antes das da etapa E.
local dofile0 = dofile
dofile = function(p)
	if p == "tests/test_ui_mobile.lua" then
		dofile = dofile0
		return dofile0("tests/test_g2_ui.lua")
	end
	return dofile0(p)
end
dofile0("tests/shots.lua")

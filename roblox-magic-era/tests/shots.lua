-- runs the client test and prints the layout of each screen for gui_render.js
dofile("dump_gui.lua")
dofile("test_cliente.lua")
for _, k in ipairs({ "DUMP_MENU", "DUMP_CER1", "DUMP_CER2", "DUMP_HUD", "DUMP_GRIM", "DUMP_MAPA", "DUMP_LOJA", "DUMP_INV", "DUMP_MAPAVALE", "DUMP_TEMPLO", "DUMP_TEMPLO2", "DUMP_PROLOGO", "DUMP_CAPITULO", "DUMP_FINALIZAR", "DUMP_FINAL" }) do
	if _G[k] then print("@@" .. k .. "@@" .. _G[k] .. "@@END@@") end
end

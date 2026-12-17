-- runs the client test and prints the layout of each screen for gui_render.js
dofile("dump_gui.lua")
dofile("test_client.lua")
for _, k in ipairs({ "DUMP_HUD", "DUMP_MELHORIAS", "DUMP_BARRA", "DUMP_NOTA", "DUMP_ACHOU", "DUMP_MISSOES", "DUMP_ALARME" }) do
	if _G[k] then print("@@" .. k .. "@@" .. _G[k] .. "@@END@@") end
end

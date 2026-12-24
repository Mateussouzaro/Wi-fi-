const fengari = require('/tmp/luacheck/node_modules/fengari');
const fs = require('fs');
const {lua, lauxlib, lualib, to_luastring} = fengari;
const L = lauxlib.luaL_newstate(); lualib.luaL_openlibs(L);
lauxlib.luaL_dostring(L, to_luastring('local ok, e = xpcall(function() dofile("test_cinema_land.lua") end, debug.traceback) if not ok then print("ERROR", e) end _PARTS = DUMP()'));
for (const [g, f] of [["_CAMS", "cinema_cams.json"], ["_PARTS", "cinema_parts.json"]]) { lua.lua_getglobal(L, to_luastring(g)); fs.writeFileSync(f, lua.lua_tojsstring(L,-1) || "[]"); lua.lua_pop(L,1); }

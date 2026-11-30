// compiles every Lua source with fengari (Lua 5.3 grammar + the 200-locals limit, like Luau)
const fengari = require('/tmp/luacheck/node_modules/fengari');
const {lua, lauxlib, lualib, to_luastring, to_jsstring} = fengari;
const fs = require('fs');
let bad = 0;
for (const f of process.argv.slice(2)) {
  const L = lauxlib.luaL_newstate();
  const src = fs.readFileSync(f);
  const r = lauxlib.luaL_loadbuffer(L, src, null, to_luastring('@' + f));
  if (r !== 0) { bad++; console.log('FAIL', to_jsstring(lua.lua_tostring(L, -1))); } else console.log('ok  ', f);
}
process.exit(bad ? 1 : 0);

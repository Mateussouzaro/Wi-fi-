"""Roda um teste em Lua 5.3 de verdade (pacote lupa), dezenas de vezes mais rápido que o fengari.
uso, da pasta do jogo: python tests/run_t.py tests/test_x.lua [palavras...]      preparar uma vez: python3 -m venv V && V/bin/pip install lupa
Story: LASTBUS-BASE"""
import sys

from lupa import lua53

L = lua53.LuaRuntime(unpack_returned_tuples=True)
L.globals().ARGS = L.table_from(sys.argv[2:])
L.execute('io.stdout:setvbuf("line")')
ok = L.execute('local ok, e = xpcall(function() dofile("' + sys.argv[1] + '") end, debug.traceback) if not ok then print("ERROR", e) end io.stdout:flush() return ok')
sys.exit(0 if ok else 1)

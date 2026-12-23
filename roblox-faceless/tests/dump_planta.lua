-- Despeja a planta em linhas para tools/render_planta.py (vista de cima). Story: FACELESS-SISTEMAS
dofile("tests/comum.lua")
local D = require(SHARED.HotelDados)
local Planta = require(SHARED.Planta)
local P = Planta.montar()
local function L(...) print(table.concat({ "@@", ... }, "|")) end
for _, a in ipairs(P.ambientes) do L("sala", a.id, a.nome, a.x0, a.z0, a.x1, a.z1, a.y, a.alt, a.parede, a.piso) end
for _, v in ipairs(P.vaos) do L("vao", v.id, v.eixo, v.pos, v.c, v.y, v.tipo, v.larg or 10, v.tranca or "-", v.fora and "fora" or "-", v.numero or v.placa or "-", v.porta or "-", v.frente or "-") end
for _, c in ipairs(P.caixas) do if c.tipo ~= "piso" and c.tipo ~= "teto" then L("caixa", c.tipo, c.x, c.y, c.z, c.sx, c.sy, c.sz, c.rot or 0, c.chave or "-") end end
for _, r in ipairs(P.rampas) do L("rampa", r.x0, r.z0, r.x1, r.z1, r.y0, r.y1, r.sobe) end
for _, o in ipairs(P.itens) do
	local cx, cy, cz, hx, hy, hz, rot = Planta.caixaDoItem(o)
	L("item", o.chave, cx, cy, cz, hx * 2, hy * 2, hz * 2, rot, o.pivo, o.esconde and "esconde" or "-", P.porId[o.amb].y, o.id or "-")
end
local function pt(nome, p) local x, y, z = Planta.ponto(p) L("ponto", nome, x, y, z) end
for _, p in ipairs(D.NASCER) do pt("nascer", p) end
for _, p in ipairs(D.CHAVE) do pt("chave", p) end
for _, l in pairs(D.FUSIVEIS) do for _, p in ipairs(l) do pt("fusivel", p) end end
for _, p in ipairs(D.BATERIAS) do pt("bateria", p) end
for _, p in ipairs(D.NOS) do pt("no", p) end
for _, p in ipairs(D.REFLEXOS) do pt("reflexo", p) end
for _, a in ipairs(D.RESERVAS.AMBIENTES) do L("reserva", a.nome, a.x0, a.z0, a.x1, a.z1, a.y) end
for _, v in ipairs(D.RESERVAS.VAOS) do L("rvao", v.id, v.eixo, v.pos, v.c, v.y, v.secreta and "secreta" or "porta") end
for _, t in ipairs(D.RESERVAS.DUTOS.TRECHOS) do for i = 1, #t - 1 do L("rduto", t[i][1], t[i][2], t[i][3], t[i + 1][1], t[i + 1][2], t[i + 1][3]) end end

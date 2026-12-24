-- Despeja a planta em linhas para tools/render_planta.py (vista de cima). Story: FACELESS-SISTEMAS
dofile("tests/comum.lua")
local D = require(SHARED.HotelDados)
local Planta = require(SHARED.Planta)
local P = Planta.montar()
local function L(...) print(table.concat({ "@@", ... }, "|")) end
for _, a in ipairs(P.ambientes) do L("sala", a.id, a.nome, a.x0, a.z0, a.x1, a.z1, a.y, a.alt, a.parede, a.piso) end
for _, v in ipairs(P.vaos) do L("vao", v.id, v.eixo, v.pos, v.c, v.y, v.tipo, v.larg or 10, v.tranca or v.secreta and "secreta" or "-", v.fora and "fora" or "-", v.numero or v.placa or "-", v.porta or "-", v.frente or "-") end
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
for _, p in ipairs(D.FIXAS) do pt("bateria", p) end
for _, c in ipairs(P.dutos.celulas) do L("duto", c.ramo, c.x0, c.z0, c.x1, c.z1, c.y0, c.y1) end
for _, g in ipairs(D.DUTOS.GRADES) do local x, y, z = require(SHARED.Dutos).ponto(P.dutos.porId[g.ramo], g.s) L("grade", g.id, x, y, z, g.frente) end

-- Palco com o corpo sólido e a rota de verdade, para test_colisao.lua e test_colisao_caca.lua: a cada passo confere se o corpo dele entrou em alguma coisa.
-- dofile depois de comum.lua e palco.lua. SOLIDO = { M, R, K, por(pos, olhar), correr(s, fim, antes) -> parou?, medida, zerar() }. Story: FACELESS-COLISAO
local Colisao, Config = require(SHARED.Colisao), require(SHARED.Config)
PALCO.subir({ semente = 7, rotas = true })
for _, t in ipairs({ "chave", "energia", "fusiveis" }) do ctx.Portas.destrancar(t) end
ctx.Portas.corpos, ctx.Portas.aoMudar, ctx.Portas.aoEmpurrar = nil, nil, nil
local M, R, K = ctx.monstro, ctx.rotas, Config.MONSTRO.CORPO
SOLIDO = { M = M, R = R, K = K }
function SOLIDO.zerar() SOLIDO.medida = { passos = 0, dentro = 0, onde = {}, saltos = 0, mole = 0, moles = {} } end
SOLIDO.zerar()
--- põe o monstro num lugar, acordado, olhando para outro
function SOLIDO.por(pos, olhar)
	M.reiniciar()
	M.dificuldade(Config.DIFICULDADES.insone)
	M.pos = pos
	M.yaw = math.atan2(-(olhar.X - pos.X), -(olhar.Z - pos.Z))
	M.acordar()
end
--- anda s segundos em quadros de 1/15, com a IA a cada dois; para quando fim() devolve true
function SOLIDO.correr(s, fim, antes)
	local m, ate, k = SOLIDO.medida, MOCK_TIME + s, 0
	while MOCK_TIME < ate do
		local dt = 1 / 15
		MOCK_TIME, k = MOCK_TIME + dt, k + 1
		if antes then antes(ate - MOCK_TIME) end
		if k % 2 == 0 then M.tique() end
		ctx.Portas.passo(dt)
		local a = M.pos
		M.passo(dt)
		local p = M.pos
		m.passos = m.passos + 1
		if not Colisao.passa(R.ix, p.X, p.Z, p.X, p.Z, p.Y, K, ctx.solidos.perto(p), K.RAIO - 0.06) then
			m.dentro = m.dentro + 1
			if #m.onde < 6 then table.insert(m.onde, tostring(p)) end
		end
		if not Colisao.passa(R.moles, p.X, p.Z, p.X, p.Z, p.Y, K, nil, 0.2) then
			m.mole = m.mole + 1
			local perto, dist = nil, 1e9
			for _, o in ipairs(R.listaMoles) do
				local d = (o.x - p.X) ^ 2 + (o.z - p.Z) ^ 2
				if d < dist and math.abs(o.y - p.Y) < 6 then perto, dist = o, d end
			end
			local q = perto and string.format("%s %.0f %.0f", perto.tipo, perto.x, perto.z) or "?"
			m.moles[q] = (m.moles[q] or 0) + 1
		end
		if (p - a).Magnitude > 20 * dt + 1.1 then m.saltos = m.saltos + 1 end
		if fim() then return true end
	end
	return false
end

-- poses do monstro para cada cena do trailer, com as mesmas regras do jogo (AnimMonstro). saida: @S cena quadro x y z yaw flor | @P cena quadro osso rx ry rz tx ty tz
dofile("tests/comum.lua")
local Anim, Rig, C = require(SHARED.AnimMonstro), require(SHARED.RigMonstro), require(SHARED.Config).CORPO_MONSTRO
local FPS = 24
local function n(v) return string.format("%.3f", v) end
--- fn(t) -> { estado, acao, vel, agachar, cabeca, tique, espelho, abre (0..1 | nil), segue }, x, z, yaw (graus; 0 = olha para -Z)
local function cena(nome, dur, fn, o)
	o = o or {}
	local atual, alvo, flor = Anim.nova(Rig), Anim.nova(Rig), Anim.flor()
	local fase, dt = o.fase or 0, 1 / FPS
	local pre = o.pre or 1.5 -- assenta na pose antes do primeiro quadro
	local t, q = -pre, 0
	while t < dur - 1e-6 do
		local e, x, z, yaw = fn(math.max(t, 0))
		e.estado, e.acao, e.vel, e.t = e.estado or "", e.acao or "", e.vel or 0, t + 40
		local corre = Anim.corrida(e, C)
		fase = (fase + Anim.avanco(e.vel * dt, corre, C, e.acao == "rastejar")) % (2 * math.pi)
		e.fase = o.travada or fase
		Anim.alvo(alvo, Rig.poses, e, C)
		Anim.seguir(atual, alvo, e.segue or 14, dt)
		Anim.florir(flor, e.abre or 0, dt, C)
		Anim.rosto(atual, Rig.poses.rosto_aberto, flor, e.t, C)
		if t >= -1e-6 then
			local solto = Anim.assentar(Rig, atual)
			print("@S", nome, q, n(x), n(-math.min(solto, C.VOO + 3 * (1 - corre))), n(z), n(yaw), n(flor.maior))
			for osso, v in pairs(atual) do
				local z0 = true
				for k = 1, 6 do if math.abs(v[k]) > 1e-3 then z0 = false end end
				if not z0 then print("@P", nome, q, osso, n(v[1]), n(v[2]), n(v[3]), n(v[4]), n(v[5]), n(v[6])) end
			end
			q = q + 1
		end
		t = t + dt
	end
end
local function lisa(a, b, x) x = math.clamp((x - a) / (b - a), 0, 1) return x * x * (3 - 2 * x) end
-- parado no fundo do corredor, cabeça tombada; três distâncias
cena("parado", 0.05, function() return { tique = 0, cabeca = 0 }, 0, 0, 0 end)
cena("torto", 0.05, function() return { tique = 34, cabeca = 4 }, 0, 0, 0 end)
cena("estica", 0.05, function() return { acao = "grito", tique = 20, segue = 5 }, 0, 0, 0 end, { pre = 0.5 })
-- passa na frente do armário, para e tomba a cabeça para quem está dentro
cena("armario", 4.2, function(t)
	local v = t < 1.45 and 4.2 or 4.2 * (1 - lisa(1.45, 1.8, t))
	local x = t < 1.45 and 4.2 * t or 4.2 * 1.45 + 4.2 * 0.17 * lisa(1.45, 1.8, t)
	local k = lisa(2.25, 3.05, t)
	return { vel = v, cabeca = 58 * lisa(1.9, 2.3, t) * (1 - k), tique = 38 * lisa(3.4, 3.5, t), agachar = 1.3 * k, segue = 12 }, x, 0, 90 * k
end)
cena("espia", 2.2, function(t) return { acao = "espiar", tique = 20 * lisa(1.3, 1.45, t), cabeca = 0 }, 0, 0, 0 end)
-- rosto: de liso para a flor
cena("rosto", 2.4, function(t) return { tique = 26 * lisa(0.2, 0.5, t) * (1 - lisa(1.0, 1.1, t)), acao = t > 1.0 and "grito" or "", abre = t > 1.05 and 1 or 0, segue = t > 1.0 and 9 or 6 }, 0, 0, 0 end)
-- corre para a câmera
cena("corre", 1.6, function(t) return { estado = "CHASE", vel = 17, abre = 0.94, segue = 20 }, 17 * t, 0, 0 end, { fase = 0.4 })
cena("corre_liso", 1.4, function(t) return { estado = "CHASE", vel = 15, abre = t > 0.35 and 0.94 or 0, segue = 20 }, 15 * t, 0, 0 end, { fase = 2.4 })
cena("rasteja", 1.8, function(t) return { acao = "rastejar", vel = 5.2, segue = 20, tique = 12 * math.sin(t * 9) }, 5.2 * t, 0, 0 end)
cena("bote", 0.9, function(t) return { estado = "CHASE", acao = "grito", abre = 1, segue = 22, tique = 10 * math.sin(t * 31) }, 0, 0, 0 end, { pre = 0.10 })
cena("vulto", 2.4, function(t) return { vel = t < 1.0 and 2.4 or 0, cabeca = 60 * lisa(1.2, 1.6, t), tique = 30 * lisa(1.7, 1.85, t), segue = 10 }, 2.4 * math.min(t, 1.0), 0, 0 end)

cena("curvo", 0.05, function() return { agachar = 1.25, tique = 34, cabeca = -8, vel = 0 }, 0, 0, 0 end)
cena("sobre", 0.05, function() return { agachar = 1.05, tique = 30, cabeca = 0, vel = 0 }, 0, 0, 0 end)
cena("mesa", 3.0, function(t) return { tique = 36 * lisa(1.0, 1.12, t), cabeca = 0 }, 0, 0, 0 end)
cena("bate", 1.0, function(t) return { estado = "CHASE", acao = (t * 3.4) % 1 < 0.5 and "grito" or "pegar", abre = 1, segue = 24, agachar = 0.15 }, 0, 0, 0 end, { pre = 0.4 })

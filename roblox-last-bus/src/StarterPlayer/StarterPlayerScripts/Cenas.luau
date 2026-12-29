-- Cenas: a câmera da abertura e do fim (Story: LASTBUS-INTERFACE). Cada função devolve o que Camera.cena espera: (dt, câmera) -> CFrame[, campo de visão].
local C = {}
local N = require(script.Parent:WaitForChild("Nucleo"))
local V3 = Vector3.new

local function suave(x) return x * x * (3 - 2 * x) end

--- Abertura: o ônibus na plataforma, a estrada vazia e ele lá no fundo. Três planos lentos que se repetem.
C.PLANOS = {
	{ de = V3(20, 4.2, -15), ate = V3(24, 5.4, -9), olha = V3(-20, 8.5, 1), olha2 = V3(-26, 10, 1), s = 13 }, -- de frente, com o funil atrás
	{ de = V3(-46, 7, 17), ate = V3(-36, 6, 20), olha = V3(4, 7, 4), olha2 = V3(10, 6.5, 2), s = 11 }, -- a lateral inteira, da calçada
	{ de = V3(8, 17, -24), ate = V3(2, 21, -28), olha = V3(-60, 14, 0), olha2 = V3(-90, 26, 0), s = 12 }, -- do alto, subindo até ele aparecer
}
function C.abertura()
	local i, t = 1, 0
	return function(dt)
		t = t + dt
		local p = C.PLANOS[i]
		if t > p.s then
			t, i = 0, i % #C.PLANOS + 1
			p = C.PLANOS[i]
		end
		local b = N.onibus()
		local base = b and CFrame.new(b.chassi.Position.X, 0, b.chassi.Position.Z) or CFrame.new(-19, 0, 53.6)
		local k = suave(t / p.s)
		return CFrame.lookAt((base * CFrame.new(p.de:Lerp(p.ate, k))).Position, (base * CFrame.new(p.olha:Lerp(p.olha2, k))).Position)
	end
end

--- Fim: venceu = o ônibus dentro do túnel com o portão fechando; perdeu = ele indo embora com o que sobrou.
function C.fim(venceu)
	local t = 0
	return function(dt, cam)
		t = t + dt
		local b = N.onibus()
		local p = b and b.chassi.Position or cam.CFrame.Position
		if venceu then
			local f = b and b.chassi.CFrame.LookVector or V3(1, 0, 0)
			local lado = V3(-f.Z, 0, f.X)
			local de = p + f * (34 + t * 0.5) + lado * (15 - math.min(t, 20) * 0.3) + V3(0, 3 + t * 0.12, 0)
			return CFrame.lookAt(de, p + V3(0, 3.5, 0))
		end
		local o = N.T
		local a = math.rad(200 + t * 3)
		local olho = p + V3(math.cos(a) * 46, 12 + math.min(t, 20) * 0.8, math.sin(a) * 46)
		return CFrame.lookAt(olho, V3(o.x, 40, o.z):Lerp(p, 0.45))
	end
end

return C

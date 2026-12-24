-- Inventario: o que cada pessoa leva no bolso, PURO (Story: FACELESS-SISTEMAS). Baterias de reserva, chave de serviço, notas lidas; os
-- fusíveis ficam em Shared/Capitulo (são do capítulo) e entram aqui só como número para o HUD.
local I = {}

function I.novo() return { baterias = 0, chave = false } end

--- guarda uma bateria -> cabe?
function I.porBateria(inv, cfg)
	if inv.baterias >= cfg.BATERIAS then return false end
	inv.baterias = inv.baterias + 1
	return true
end

--- usa uma bateria -> tinha?
function I.usarBateria(inv)
	if inv.baterias <= 0 then return false end
	inv.baterias = inv.baterias - 1
	return true
end

return I

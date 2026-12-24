-- Ventilacao: quem está nos dutos e o que as grades deixam fazer (Story: FACELESS-SISTEMAS). O desenho é de Shared/Dutos; as grades são portas
-- (Modules/Portas, tipo "duto"). Jogadores usa isto para manter quem entrou de rastro; Rastro, para saber por onde ele pode ir atrás.
local Ventilacao = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Dutos = require(Shared.Dutos)
local PES = 2.5 -- do meio do corpo até perto dos pés

--- ctx = { planta (com dutos), Portas }
function Ventilacao.criar(ctx)
	local T, P = ctx.planta.dutos, ctx.Portas.porId
	local S = { T = T }
	--- a grade desta boca (ou do meio do caminho) já saiu?
	function S.aberta(id) return P[id] ~= nil and P[id].aberta end
	--- ramo em que está um corpo com o meio em p, ou nil
	function S.dentro(p)
		local c = Dutos.celula(T, p.X, p.Y - PES, p.Z)
		return c and T.porId[c.ramo]
	end
	--- ramo e s de um corpo com o meio em p, ou nil fora dos dutos
	function S.lugar(p)
		if not S.dentro(p) then return nil end
		local r, s = Dutos.onde(T, p.X, p.Y - PES, p.Z)
		return r, s
	end
	--- a grade desta boca (ou do meio do caminho) sai se alguém puxar?
	function S.passa(id) return P[id] ~= nil and not P[id].trancada end
	--- ramo cuja boca aberta está colada em p (perto demais para ficar de pé), ou nil
	function S.soleira(p, dist) return Dutos.soleira(T, p.X, p.Y - PES, p.Z, dist or Config.DUTO.SOLEIRA, S.aberta) end
	return S
end

return Ventilacao

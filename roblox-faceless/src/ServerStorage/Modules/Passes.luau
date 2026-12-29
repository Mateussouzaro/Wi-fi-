-- Passes: gamepasses (Story: FACELESS-SISTEMAS). DESLIGADOS enquanto config/ids.json não tiver ids: nada é perguntado ao Roblox. Quem decide é o
-- servidor: pergunta ao Roblox na entrada (UserOwnsGamePassAsync) e, numa compra durante o jogo, vale o aviso que o Roblox manda AO SERVIDOR.
-- O atributo Passe_<chave> só informa o aparelho; pedido de cliente nunca concede nada.
local Passes = {}
local Regra = require(game:GetService("ReplicatedStorage").Shared.PassesRegra)
local TENTAR, ESPERA = 3, 2

--- ctx = { ids, mercado (MarketplaceService, trocável nos testes), spawn, esperar(s), aoMudar(plr) }
function Passes.criar(ctx)
	local S = { ativos = Regra.ativos(ctx.ids), diag = { perguntas = 0, falhas = 0 } }
	local donos = {}
	if #S.ativos == 0 then
		function S.tem() return false end
		function S.entrar() end
		function S.sair() end
		return S
	end
	local mercado = ctx.mercado or game:GetService("MarketplaceService")
	local function dar(plr, p)
		if not donos[plr] then return end -- já saiu
		donos[plr][p.chave] = true
		plr:SetAttribute("Passe_" .. p.chave, true)
		if ctx.aoMudar then ctx.aoMudar(plr) end
	end
	--- esta pessoa tem o passe? (resposta do Roblox, guardada)
	function S.tem(plr, chave) return donos[plr] ~= nil and donos[plr][chave] == true end
	function S.entrar(plr)
		donos[plr] = {}
		for _, p in ipairs(S.ativos) do
			ctx.spawn(function()
				for i = 1, TENTAR do
					S.diag.perguntas = S.diag.perguntas + 1
					local ok, r = pcall(function() return mercado:UserOwnsGamePassAsync(plr.UserId, p.id) end)
					if ok then
						if r == true then dar(plr, p) end
						return
					end
					S.diag.falhas = S.diag.falhas + 1
					if i < TENTAR then ctx.esperar(ESPERA * i) end
				end
			end)
		end
	end
	function S.sair(plr) donos[plr] = nil end
	mercado.PromptGamePassPurchaseFinished:Connect(function(plr, id, comprou)
		if comprou ~= true then return end
		for _, p in ipairs(S.ativos) do if p.id == id then dar(plr, p) end end
	end)
	return S
end

return Passes

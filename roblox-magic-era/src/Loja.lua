-- Loja (ModuleScript under the server Script): purchases with Robux.
--   Game passes (vip, moedas2x, mochila, asas) are checked when the player joins and when a purchase
--   finishes. Developer products (coins, XP potion) go through ProcessReceipt: each PurchaseId is granted
--   once, recorded in the profile and saved BEFORE Roblox is told it was granted (no lost purchases,
--   no double grants). If the profile cannot be saved, Roblox retries later.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("Config"))
local IDS = require(RS:WaitForChild("RobuxIds"))
local Dados = require(script.Parent:WaitForChild("Dados"))

local M = {}
local J = nil -- the Jogo module

local function passePorId(id)
	for k, v in pairs(C.ROBUX.passes) do if IDS[k] == id and id ~= 0 then return k, v end end
end
local function produtoPorId(id)
	for k, v in pairs(C.ROBUX.produtos) do if IDS[k] == id and id ~= 0 then return k, v end end
end

-- which passes this player owns (called when the profile is loaded)
function M.carregarPasses(S)
	S.passes = S.passes or {}
	for k in pairs(C.ROBUX.passes) do
		local id = IDS[k]
		if id and id ~= 0 then
			local ok, tem = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(S.plr.UserId, id) end)
			if ok and tem then S.passes[k] = true end
		end
	end
end

-- what a developer product gives
local DAR = {}
function DAR.saco(S) S.d.moedas = S.d.moedas + C.ROBUX.produtos.saco.moedas end
function DAR.bau(S) S.d.moedas = S.d.moedas + C.ROBUX.produtos.bau.moedas end
function DAR.pocaoxp(S)
	local agora = os.time()
	S.d.boostXp = math.max(S.d.boostXp or 0, agora) + C.ROBUX.produtos.pocaoxp.minutos * 60
end

function M.processar(recibo)
	local plr = Players:GetPlayerByUserId(recibo.PlayerId)
	local S = plr and J.S[plr]
	if not S or S.semSalvar then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local id = tostring(recibo.PurchaseId)
	S.d.compras = S.d.compras or {}
	for _, c in ipairs(S.d.compras) do
		if c == id then return Enum.ProductPurchaseDecision.PurchaseGranted end -- already given
	end
	local k, def = produtoPorId(recibo.ProductId)
	if not k then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local antes = { moedas = S.d.moedas, boostXp = S.d.boostXp, n = #S.d.compras, inv = #S.d.inv, prox = S.d.prox, trocas = S.d.trocas or 0 }
	if DAR[k] then
		DAR[k](S)
	else
		-- an exclusive item goes to the bag even when it is full (it was paid for); a "troca" is kept
		if def.item then
			table.insert(S.d.inv, { u = S.d.prox, id = def.item })
			S.d.prox = S.d.prox + 1
		end
		if def.troca then S.d.trocas = (S.d.trocas or 0) + def.troca end
	end
	table.insert(S.d.compras, id)
	while #S.d.compras > 50 do table.remove(S.d.compras, 1) end
	if not Dados.salvar(plr, S.d, false) then
		-- could not record it: undo, Roblox will try again later
		S.d.moedas, S.d.boostXp = antes.moedas, antes.boostXp
		while #S.d.compras > antes.n do table.remove(S.d.compras) end
		while #S.d.inv > antes.inv do table.remove(S.d.inv) end
		S.d.prox, S.d.trocas = antes.prox, antes.trocas
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	J.aviso(plr, "💎 Obrigado! " .. def.nome .. " recebido.", Color3.fromRGB(255, 215, 120))
	J.enviar(S)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function M.passeComprado(plr, passeId, comprou)
	if not comprou then return end
	local S = J.S[plr]
	local k, def = passePorId(passeId)
	if not S or not k then return end
	S.passes = S.passes or {}
	S.passes[k] = true
	J.recalcular(S)
	pcall(J.visual, S)
	J.enviar(S)
	J.aviso(plr, "💎 " .. def.nome .. " ativado! Obrigado pelo apoio.", Color3.fromRGB(255, 215, 120))
end

function M.iniciar(jogo)
	J = jogo
	MarketplaceService.ProcessReceipt = M.processar
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(M.passeComprado)
end

return M

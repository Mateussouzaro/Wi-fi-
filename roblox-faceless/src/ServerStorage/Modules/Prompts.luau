-- Prompts: todo botão de interação do mundo nasce aqui (Story: FACELESS-SISTEMAS). O visual é do cliente (Style Custom); o texto que o
-- jogador lê sai de Shared/Textos pelas chaves nos atributos Acao e Objeto, no idioma dele. O servidor confere tudo de novo ao receber.
local Prompts = {}

--- criar(pai, { acao, objeto, segurar, dist, linha, prioridade, nome = texto extra, fn = function(plr) }) -> ProximityPrompt
function Prompts.criar(pai, o)
	local p = Instance.new("ProximityPrompt")
	p.Name = "Prompt"
	p.ActionText, p.ObjectText = o.acao, o.nome or o.objeto or ""
	p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight = o.segurar or 0, o.dist or 8, o.linha == true
	p.KeyboardKeyCode, p.GamepadKeyCode = Enum.KeyCode.E, Enum.KeyCode.ButtonX
	p.Style, p.Exclusivity = Enum.ProximityPromptStyle.Custom, Enum.ProximityPromptExclusivity.OnePerButton
	p:SetAttribute("Acao", o.acao)
	p:SetAttribute("Objeto", o.objeto or "")
	if o.nome then p:SetAttribute("Nome", o.nome) end
	p.Parent = pai
	if o.fn then
		p.Triggered:Connect(function(plr)
			local ok, err = pcall(o.fn, plr)
			if not ok then warn("[Prompt " .. o.acao .. "] " .. tostring(err)) end
		end)
	end
	return p
end

--- ponto invisível para pendurar um prompt no mundo
function Prompts.ancora(cf, pai, nome)
	local a = Instance.new("Part")
	a.Name = nome or "Ancora"
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.CastShadow, a.Transparency = true, false, false, false, false, 1
	a.Size, a.CFrame = Vector3.new(0.4, 0.4, 0.4), cf
	a.Parent = pai
	return a
end

return Prompts

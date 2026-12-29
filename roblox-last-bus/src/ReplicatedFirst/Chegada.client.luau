-- Chegada: quem vem de outro servidor do LAST BUS continua vendo a tela da viagem até este lado ficar pronto (Story: LASTBUS-SALAS).
local ok, tela = pcall(function() return game:GetService("TeleportService"):GetArrivingTeleportGui() end)
if ok and tela then
	local eu = game:GetService("Players").LocalPlayer
	pcall(function() game:GetService("ReplicatedFirst"):RemoveDefaultLoadingScreen() end)
	tela.Parent = eu:WaitForChild("PlayerGui")
	local limite = os.clock() + 40
	while not eu:GetAttribute("ClientePronto") and os.clock() < limite do task.wait(0.1) end
	task.wait(0.4)
	tela:Destroy()
end

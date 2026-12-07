-- Pedido "Enter" do botão ENTRAR (DriveHUD -> CarAction, Story: BOTAO-ENTRAR): senta o jogador no VehicleSeat do
-- próprio carro, se o carro é dele, ele está vivo e a pé, perto (Controles.ENTRAR.DISTANCIA + FOLGA_SERVIDOR) e o
-- banco está livre (Controles.podeEntrar). O limite de pedidos é o throttled do CarAction, no Bootstrap.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Controles = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Controles"))

local EntrarCarro = {}

--- car: o carro que o servidor pôs na rua para este jogador (nil = nenhum). Devolve ok e, se não, o porquê.
function EntrarCarro.entrar(player: Player, car: Model?): (boolean, string?)
	local seat = car and (car.PrimaryPart or car:FindFirstChild("DriveSeat"))
	if not seat or not seat:IsA("VehicleSeat") then
		return false, "carro"
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root or hum.Health <= 0 then
		return false, "personagem"
	end
	local distancia = (root.Position - seat.Position).Magnitude
	local ok, motivo = Controles.podeEntrar(seat:GetAttribute("OwnerUserId"), player.UserId, distancia, seat.Occupant ~= nil, hum.SeatPart == nil)
	if ok then
		seat:Sit(hum)
	end
	return ok, motivo
end

return EntrarCarro

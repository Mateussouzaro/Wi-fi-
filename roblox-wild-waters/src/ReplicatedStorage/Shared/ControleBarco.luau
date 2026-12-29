-- Wild Waters: aplica a FisicaBarco a um barco montado (Model com PrimaryPart "Casco", VectorForce "Forca" e
-- AlignOrientation "Alinhar"). Roda onde a física do barco roda: servidor quando não há piloto (dono de rede = servidor)
-- e no cliente do piloto (dono de rede = piloto). Story: WILD-FATIA.
local Config = require(script.Parent.Config)
local Terreno = require(script.Parent.Terreno)
local F = require(script.Parent.FisicaBarco)
local Loja = require(script.Parent.Loja)
local ControleBarco = {}

local estados = setmetatable({}, { __mode = "k" })

local function sup(p, t, nivelPadrao)
	return Terreno.superficie(p.X, p.Z, t) or nivelPadrao
end

--- Um passo: lê o casco, calcula empuxo, motor, arrasto e giro, escreve Forca.Force e Alinhar.CFrame.
--- acel/leme em [-1, 1]; t = tempo do servidor (ondas iguais nos dois lados). -> resumo { empuxo, frac, vFrente }
function ControleBarco.passo(barco, dt, acel, leme, t, gravidade)
	local casco = barco.PrimaryPart
	local forca = casco and casco:FindFirstChild("Forca")
	local alinhar = casco and casco:FindFirstChild("Alinhar")
	if not (forca and alinhar) then return nil end
	local e = estados[barco]
	if not e then
		e = { params = Loja.paramsBarco(barco:GetAttribute("Barco")) } -- WILD-LOJAS: status do barco do catálogo
		estados[barco] = e
	end
	local B = e.params
	local cf = casco.CFrame
	local base = cf * CFrame.new(0, -B.CASCO.Y / 2, 0) -- fundo do casco
	local massa = casco.AssemblyMass or 0
	local g = gravidade or workspace.Gravity or 196.2
	local v = casco.AssemblyLinearVelocity
	local fundos, sups = {}, {}
	for i, o in ipairs(B.PONTOS) do
		local p = base * o
		fundos[i] = p.Y
		sups[i] = Terreno.superficie(p.X, p.Z, t)
	end
	local fy, frac = F.empuxo(fundos, sups, v.Y, massa, g, B)
	local look = cf.LookVector
	local fw = Vector3.new(look.X, 0, look.Z)
	if fw.Magnitude < 1e-3 then fw = Vector3.new(0, 0, -1) else fw = fw.Unit end
	local dir = Vector3.new(-fw.Z, 0, fw.X)
	local vF, vL = v:Dot(fw), v:Dot(dir)
	local naAgua = frac > 0
	local aF = naAgua and F.acelFrente(acel, vF, B) * math.min(1, frac * 2) or 0
	local aL = naAgua and F.acelLateral(vL, B) * math.min(1, frac * 2) or 0
	forca.Force = Vector3.new(0, fy, 0) + fw * (massa * aF) + dir * (massa * aL)
	-- rumo
	local real = F.yawDe(cf)
	e.yaw = e.yaw or real
	if math.abs(F.difAngulo(e.yaw, real)) > B.RESSINCRONIZAR then e.yaw = real end
	if naAgua then e.yaw = e.yaw + F.giro(leme, vF, acel, B) * dt end
	local nivel = Terreno.aguaEm(cf.Position.X, cf.Position.Z) or Config.AGUA.NIVEL
	local L, W = B.CASCO.Z * 0.85, B.CASCO.X
	local hProa = sup(base * Vector3.new(0, 0, -L / 2), t, nivel)
	local hPopa = sup(base * Vector3.new(0, 0, L / 2), t, nivel)
	local hBomb = sup(base * Vector3.new(-W / 2, 0, 0), t, nivel)
	local hBor = sup(base * Vector3.new(W / 2, 0, 0), t, nivel)
	local pitch, roll = F.inclinacao(hProa, hPopa, hBomb, hBor, L, W, vF / B.VMAX, leme, B)
	alinhar.CFrame = F.orientacao(e.yaw, pitch, roll)
	return { empuxo = fy, frac = frac, vFrente = vF }
end

--- Esquece o rumo guardado (barco removido ou trocou de dono).
function ControleBarco.esquecer(barco) estados[barco] = nil end

return ControleBarco

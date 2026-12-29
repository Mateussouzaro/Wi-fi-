-- FACELESS-COLISAO: o corpo desenhado no aparelho encosta e não atravessa, mesmo quando a mola o empurra para dentro de uma parede; de quatro, na
-- ventilação e espiando ele está dentro dela de propósito e a conta fica desligada.
dofile("tests/dupla.lua")
local Rig, Anim, Config = require(SHARED.RigMonstro), require(SHARED.AnimMonstro), require(SHARED.Config)
local Colisao, Encosto, Planta = require(SHARED.Colisao), require(SHARED.Encosto), require(SHARED.Planta)
DUPLA.subir({})
local MV = CLI("MonstroVisual")
JOGAR(12)
local m, raiz = ctx.monstro.modelo, ctx.monstro.raiz
ctx.monstro.passo, ctx.monstro.tique = function() end, function() end
local function por(estado, acao, agachar)
	m:SetAttribute("Estado", estado)
	m:SetAttribute("Acao", acao or "")
	m:SetAttribute("Agachar", agachar or 0)
	m:SetAttribute("Oculto", false)
end
local mundo, K = Encosto.mundo(Planta.montar()), Config.MONSTRO.CORPO
local LIGAS = { { "Spine1", "Neck1" }, { "Neck1", "Head" } }
for _, l in ipairs({ "Left", "Right" }) do for _, q in ipairs({ { "UpperArm", "LowerArm" }, { "LowerArm", "Hand" }, { "Hand", "Middle4" }, { "UpperLeg", "LowerLeg" }, { "LowerLeg", "Foot" } }) do table.insert(LIGAS, { l .. q[1], l .. q[2] }) end end
local function atravessa() -- ossos do outro lado de alguma coisa
	local w, ruim = Anim.posar(Rig, MV.pose, MV.troca), {}
	for _, l in ipairs(LIGAS) do if Colisao.freio(mundo.ix, MV.cf * w[l[1]].Position, MV.cf * w[l[2]].Position, 0) then table.insert(ruim, l[1]) end end
	return table.concat(ruim, ", ")
end
local function solto() return Colisao.passa(mundo.ix, MV.pos.X, MV.pos.Z, MV.pos.X, MV.pos.Z, MV.pos.Y, K, nil, K.RAIO - 0.02) end

-- de frente, de lado e de costas para o que houver a oeste do meio do saguão
local ONDE = Vector3.new(0.5, 0, 25)
local x = ONDE.X
while Colisao.passa(mundo.ix, x, ONDE.Z, x - 0.1, ONDE.Z, ONDE.Y, K) and x > -60 do x = x - 0.1 end
check(x < -4 and x > -60, "há uma parede ou um móvel a oeste (" .. x .. ")")
for _, q in ipairs({ { "correndo de frente", "CHASE", "", 90 }, { "gritando de lado", "CHASE", "grito", 0 }, { "pegando na diagonal", "CHASE", "pegar", 60 }, { "andando de costas", "PATROL", "", -90 } }) do
	raiz.CFrame = CFrame.new(x + 2, ONDE.Y, ONDE.Z) * CFrame.Angles(0, math.rad(q[4]), 0)
	por(q[2], q[3])
	JOGAR(0.4)
	raiz.CFrame = CFrame.new(x - 0.8, ONDE.Y, ONDE.Z) * CFrame.Angles(0, math.rad(q[4]), 0) -- a mola puxa o corpo para dentro
	local ruim, fora = "", true
	JOGAR(0.6, function()
		ruim = ruim .. atravessa()
		fora = fora and solto()
	end)
	check(fora and MV.pos.X > x - 0.25, q[1] .. ": o tronco encosta e fica (" .. MV.pos.X .. " contra " .. x .. ")")
	check(ruim == "", q[1] .. ": nenhum osso do outro lado (" .. ruim .. ")")
	if q[1] == "correndo de frente" then check(MV.troca ~= nil and MV.troca.LeftUpperArm ~= nil and MV.troca.RightUpperArm ~= nil, "os braços estendidos param na superfície") end
end
-- longe de tudo, a pose da arte volta inteira
raiz.CFrame = CFrame.new(ONDE)
m:SetAttribute("Salto", 77)
por("IDLE")
JOGAR(1.5)
check(MV.troca == nil, "longe de tudo a animação volta como a arte fez")
-- dentro da parede de propósito
raiz.CFrame = CFrame.new(x - 1.5, 0, ONDE.Z)
m:SetAttribute("Salto", 78)
por("RASTEJAR", "rastejar")
JOGAR(0.3)
check(MV.troca == nil and math.abs(MV.pos.X - (x - 1.5)) < 0.05, "de quatro na passagem não é empurrado para fora")
check(#DIAG.falhas == 0, "nenhuma falha nos quadros: " .. tostring(DIAG.falhas[1]))
FIM()

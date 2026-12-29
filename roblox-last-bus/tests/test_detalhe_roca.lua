-- Orçamento de malhas da roça (Story: LASTBUS-ROCA): do km 10 ao 25 o celular desenha bem menos que na cidade; se uma peça nova pesar, aparece aqui.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
PALCO.subir({ semente = 7, destino = "longa", tudo = true, semPerigos = true })
LIGAR_APARELHO(JOGADOR(1, "Ana"), "toque")
local diag = RODAR_CLIENTE()
ANDAR(0.5)
for n = 30, 102 do Mapa.monta(n) end
local Pecas, Detalhe, N = CLI("Pecas"), CLI("Detalhe"), CLI("Nucleo")
Pecas.passo()
local LIMITE = { 1200, 1400, 1800 }
local LUGARES = { { "trecho reto", 4700, "A", 0 }, { "ponte", 5440, "A", 0 }, { "fazenda", 6808, "A", 40 }, { "cooperativa", 6808, "B", 40 }, { "volta", 8478, "A", 0 }, { "abrigo", 9850, "A", 0 } }
for _, l in ipairs(LUGARES) do
	local x, z, r = Rota.ponto(l[2], l[3])
	r = math.rad(r)
	x, z = x - math.sin(r) * l[4], z + math.cos(r) * l[4]
	for q = 1, 3 do
		N.opcao("qualidade", q)
		CAM.CFrame = CFrame.new(x, 12, z)
		for _ = 1, 4 do Detalhe.passo() end
		local n, o = 0, Vector3.new(x, 12, z)
		for _, f in ipairs(workspace.Mapa:GetChildren()) do
			for _, m in ipairs(f:GetChildren()) do
				for _, p in ipairs(m:GetChildren()) do
					if p:IsA("MeshPart") and p.LocalTransparencyModifier < 1 and (p.Position - o).Magnitude < 720 then n = n + 1 end
				end
			end
		end
		check(n > 60 and n <= LIMITE[q], string.format("%s, qualidade %d: %d malhas desenhadas até 720 studs (limite %d)", l[1], q, n, LIMITE[q]))
	end
end
check(#diag.falhas == 0, "cliente sem falhas: " .. tostring(diag.falhas[1]))
FIM()

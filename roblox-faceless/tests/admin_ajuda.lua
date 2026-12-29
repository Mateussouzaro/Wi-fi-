-- Ajuda dos testes do susto dos admins (Story: FACELESS-ADMIN), depois de dupla.lua: LIMPO(quando), PEDIR(plr, nome, v), CONTOU(tipo [, plr]),
-- ULTIMO(tipo, plr) e LEVAR(quando): passa o susto inteiro olhando cada quadro.
local Config = require(SHARED.Config)
local T = Config.FANTASMA
Config.ADMIN.IDS = { 501 } -- a Bia manda
function LIMPO(quando)
	local l = {}
	for k, v in pairs(DIAG.falhas) do table.insert(l, k .. ": " .. tostring(v):sub(1, 500)) end
	check(#l == 0, "cliente sem erro " .. quando .. ": " .. table.concat(l, " | "))
	check(#H.diagnostico.erros == 0, "servidor sem erro " .. quando .. ": " .. table.concat(H.diagnostico.erros, " | "):sub(1, 400))
	DIAG.falhas = {}
end
function PEDIR(plr, nome, v) FIRE(ctx.remotos.Acao.OnServerEvent, plr, nome, v) end
function CONTOU(tipo, plr) local n = 0 for _, e in ipairs(EVENTOS) do if e[2].tipo == tipo and (plr == nil or e[1] == plr) then n = n + 1 end end return n end
function ULTIMO(tipo, plr) for i = #EVENTOS, 1, -1 do local e = EVENTOS[i] if e[2].tipo == tipo and e[1] == plr then return e[2] end end end
local function telasLigadas()
	local t = {}
	for _, g in ipairs(PG:GetChildren()) do if g:IsA("ScreenGui") and g.Name ~= "Fantasma" then t[g.Name] = g.Enabled end end
	return t
end
local function iguais(a, b)
	for k, v in pairs(a) do if b[k] ~= nil and b[k] ~= v then return false, k end end
	return true
end
--- leva o susto inteiro olhando cada quadro: o preto cobre as trocas de câmera, o rosto fica no meio da tela, tudo volta
function LEVAR(quando)
	local Fa, Camera, Estado = CLI("Fantasma"), CLI("CameraControle"), CLI("Estado")
	local preto = PG.Fantasma and PG.Fantasma.Preto
	local antes, onde, qual = telasLigadas(), CAM.CFrame, Camera.qual
	local no, corpo = Fa._no()
	check(no and no.com, quando .. ": o susto está no ar, com o corpo dele")
	local M, D = no.marcas, T.DIST
	local visto = { liso = 0, bote = 0, torto = 0, coberto = true, longe = 0, perto = math.huge, dentro = math.huge }
	local acabou
	for _ = 1, 260 do
		QUADRO(1 / 60)
		no, corpo = Fa._no()
		if not no then acabou = true break end
		local s = RELOGIO - no.ini
		local claro = PG.Fantasma.Preto.BackgroundTransparency
		local la = CAM.CFrame.Position.Y < -40
		if Estado.tapado and s >= M.liso and s < M.corta then
			if claro > 0.99 and la then visto[s < M.bote and "liso" or "bote"] = visto[s < M.bote and "liso" or "bote"] + 1 end
			-- a garganta no eixo da câmera, à distância combinada
			local cab
			for _, b in ipairs(corpo.modelo:GetDescendants()) do if b:IsA("Bone") and b.Name == "Head" then cab = b end end
			local function mundo(b) return (b.Parent:IsA("Bone") and mundo(b.Parent) or corpo.modelo.RootPart.CFrame) * b.CFrame * b.Transform end
			local boca = mundo(cab) * Vector3.new(0, 0.62, 0.25)
			local p = CAM.CFrame:PointToObjectSpace(boca)
			visto.torto = math.max(visto.torto, math.deg(math.atan2(math.sqrt(p.X * p.X + p.Y * p.Y), -p.Z)))
			visto.longe, visto.perto = math.max(visto.longe, -p.Z), math.min(visto.perto, -p.Z)
			local r = corpo.modelo.RootPart.Position
			if r.Y > -40 or (Vector3.new(r.X, 0, r.Z) - Vector3.new(CAM.CFrame.X, 0, CAM.CFrame.Z)).Magnitude > T.CAIXA / 2 then visto.fora = true end
		elseif claro > 0.02 and la then visto.coberto = false end -- fora da hora, ninguém vê a caixa
		if claro > 0.02 and not la and s > M.escuro and s < M.clareia then visto.coberto = false end -- nem a câmera viajando até lá
		if s > M.escuro + 0.05 and s < M.corta and not la then visto.tarde = true end -- vai no corte: a luz de lá tem o breu inteiro para assentar
	end
	check(acabou, quando .. ": acaba sozinho")
	check(visto.liso >= 20 and visto.bote >= 55, quando .. ": ele aparece parado (" .. visto.liso .. " quadros) e depois na sua cara (" .. visto.bote .. ")")
	check(visto.coberto and not visto.tarde, quando .. ": a câmera vai no corte, com a tela preta")
	check(visto.torto < 7 and not visto.fora, string.format("%s: a garganta no meio da tela (até %.1f graus) e o corpo dentro da caixa", quando, visto.torto))
	check(math.abs(visto.longe - D[1]) < 0.25 and visto.perto > 0.55 and visto.perto < D[3], string.format("%s: vem de %.1f a %.2f studs", quando, visto.longe, visto.perto))
	check(not Estado.tapado and not PG.Fantasma.Preto.Visible and not CAM:FindFirstChild("Vazio") and corpo.modelo.Parent == nil, quando .. ": a caixa some")
	local ok, dif = iguais(antes, telasLigadas())
	check(ok, quando .. ": as telas voltam como estavam " .. tostring(dif))
	JOGAR(0.3)
	check(Camera.qual == qual and (CAM.CFrame.Position - onde.Position).Magnitude < (qual == "cena" and 9 or 1.5), quando .. ": a câmera volta para onde estava (" .. tostring(Camera.qual) .. ")")
	LIMPO(quando)
end

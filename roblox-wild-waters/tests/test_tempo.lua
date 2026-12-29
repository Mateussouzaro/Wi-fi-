-- WILD-TEMPO-ECONOMIA: ciclo dia/noite (Shared/Tempo, Modules/Tempo, Tempo.client): matemática do ciclo, noite pela hora do
-- servidor, Aurora só à noite/na chuva, luzes noturnas, cliente segue o servidor e nunca toca em Technology.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Tempo = require(SHARED.Tempo)
local Pesca = require(SHARED.Pesca)
local Amb = require(SHARED.Ambiente)
local T = Config.TEMPO

-- 1. ciclo: durações somam CICLO, hora contínua e crescente, dia longo / noite curta
local soma = 0
for _, f in ipairs(T.FASES) do soma = soma + f.s end
check(soma == T.CICLO and T.CICLO == 1200, "fases somam 20 min")
check(near(Tempo.horaDe(0), T.FASES[1].de) and near(Tempo.horaDe(T.CICLO), T.FASES[1].de), "começa e volta no nascer")
local ant, saltos = Tempo.horaDe(0), 0
for s = 1, T.CICLO do
	local h = Tempo.horaDe(s)
	local d = (h - ant) % 24
	if d <= 0 or d > 0.2 then saltos = saltos + 1 end
	ant = h
end
check(saltos == 0, "hora sempre avança, sem saltos (" .. saltos .. ")")
local function dur(id) for _, f in ipairs(T.FASES) do if f.id == id then return f.s end end end
check(dur("dia") > dur("noite") and dur("noite") > dur("nascer") and dur("nascer") > 0 and dur("por") > 0, "dia > noite > nascer/pôr")
check(Tempo.fase(10) == "dia" and Tempo.fase(6) == "nascer" and Tempo.fase(18) == "por" and Tempo.fase(23) == "noite" and Tempo.fase(2) == "noite", "fases pela hora")
check(near(Tempo.hora(1000 - T.DESLOCAMENTO), Tempo.horaDe(1000)), "hora do tempo do servidor")
check(Tempo.relogio(13.5) == "13:30" and Tempo.relogio(0) == "00:00" and Tempo.relogio(23.999) == "23:59", "relógio HH:MM")

-- 2. noite pela hora do servidor e a Aurora
local noiteS, auroraDia = 0, 0
for s = 0, T.CICLO - 1 do if Pesca.noite(Tempo.horaDe(s)) then noiteS = noiteS + 1 end end
check(noiteS >= 300 and noiteS <= 480, "janela da Aurora à noite: " .. noiteS .. " s por ciclo (5-8 min)")
local tNoite, tDia
for t = 0, T.CICLO * 3 do
	if not tNoite and Pesca.noite(Tempo.hora(t)) and Amb.chuva(t) == 0 then tNoite = t end
	if not tDia and Tempo.fase(Tempo.hora(t)) == "dia" and Amb.chuva(t) == 0 then tDia = t end
end
local aurora = Pesca.especie("peixe_aurora")
local function temAurora(t) return Pesca.especiesDe("rio_esmeralda", 7, Pesca.ambiente(Tempo.hora(t), Amb.chuva(t)))[1] == aurora end
check(tNoite and temAurora(tNoite), "Aurora à noite (seco)")
check(tDia and not temAurora(tDia), "sem Aurora de dia seco")
local tChuva
for t = 0, Amb.CLIMA.CICLO * 4 do if Amb.chuva(t) >= 0.9 and Tempo.fase(Tempo.hora(t)) == "dia" then tChuva = t break end end
check(tChuva and temAurora(tChuva), "Aurora de dia na chuva")

-- 3. luz: dia = luz do build.py; noite jogável (ambientes altos), nascer/pôr quentes; chuva escurece
local dia, noite, por = Tempo.luz(12, 0), Tempo.luz(0, 0), Tempo.luz(17.9, 0)
check(near(dia.Brightness, 2.4) and near(dia.ExposureCompensation, 0), "dia = luz do arquivo")
check(noite.OutdoorAmbient.B * 255 >= 120 and noite.OutdoorAmbient.B > noite.OutdoorAmbient.R and noite.ExposureCompensation > 0.3, "noite de lua: azulada e clara")
check(por.OutdoorAmbient.R > por.OutdoorAmbient.B and Tempo.luz(6, 0).OutdoorAmbient.R > Tempo.luz(6, 0).OutdoorAmbient.B, "nascer e pôr quentes")
check(Tempo.luz(12, 1).Brightness < dia.Brightness, "chuva escurece")
local maxD = 0
for i = 1, 2400 do
	local a, b = Tempo.luz((i - 1) / 100, 0), Tempo.luz(i / 100, 0)
	maxD = math.max(maxD, math.abs(a.Brightness - b.Brightness))
end
check(maxD < 0.05, "luz contínua (sem degrau)")
check(Tempo.luzesAcesas(22, 0) and not Tempo.luzesAcesas(12, 0) and Tempo.luzesAcesas(12, 1), "luzes: noite ou chuva forte")
check(Tempo.vagalumes(23, 0) == 1 and Tempo.vagalumes(12, 0) == 0 and Tempo.vagalumes(23, 1) == 0, "vaga-lumes só à noite seca")

-- 4. cliente segue o servidor: suave, volta no fim do ciclo, pula erro grande
local s = Tempo.seguir(nil, 100, 0.016)
check(near(s, 100), "primeiro quadro pula para o servidor")
s = Tempo.seguir(100, 101, 0.5)
check(s > 100.5 and s <= 101, "anda e corrige aos poucos")
check(near(Tempo.seguir(T.CICLO - 0.2, 0.3, 0.1), (T.CICLO - 0.1 + 0.4 * math.min(1, T.CLIENTE.CORRECAO * 0.1)) % T.CICLO, 1e-6), "volta no fim do ciclo")
check(near(Tempo.seguir(10, 500, 0.1), 500), "erro grande: pula")

-- 5. servidor: atributos e luzes noturnas
local MT = { t = tNoite }
local raiz = Instance.new("Folder")
raiz.Parent = workspace
local lamp = Instance.new("Part")
lamp:SetAttribute("LuzNoturna", true)
lamp.Parent = raiz
local pl = Instance.new("PointLight")
pl:SetAttribute("LuzNoturna", true)
pl.Parent = lamp
local srv = require(MODS.Tempo).iniciar({ agora = function() return MT.t end, raiz = raiz })
check(near(raiz:GetAttribute("TempoDia"), Tempo.cicloS(tNoite)) and near(raiz:GetAttribute("Hora"), Tempo.hora(tNoite)), "atributos TempoDia/Hora")
check(pl.Enabled == true and lamp.Material == Enum.Material.Neon, "à noite: lampião aceso")
MT.t = tDia
srv.passo(T.ENVIO)
check(pl.Enabled == false and lamp.Material == Enum.Material.Glass and raiz:GetAttribute("Noite") == false, "de dia: apagado")
local antes = raiz:GetAttribute("TempoDia")
MT.t = tDia + 3
srv.passo(T.ENVIO)
check(near(raiz:GetAttribute("TempoDia") - antes, 3), "TempoDia avança com o tempo do servidor")

-- 6. cliente: aplica a hora e a luz (Technology: o mock recusa a gravação, como o servidor ao vivo)
for t = 0, T.CICLO * 3 do
	if Tempo.vagalumes(Tempo.hora(t), Amb.chuva(t)) == 1 then tNoite = t break end
end
MOCK_TIME = tNoite
workspace:SetAttribute("TempoDia", Tempo.cicloS(tNoite))
RUNSCRIPT("tests/_lua/StarterPlayer/StarterPlayerScripts/Tempo.lua")
local RunService = game:GetService("RunService")
FIRE(RunService.RenderStepped, 0.3)
local L = game:GetService("Lighting")
check(near(L.ClockTime, Tempo.hora(tNoite), 0.01), "cliente: ClockTime = hora do servidor")
check(near(L.Brightness, Tempo.luz(L.ClockTime, Amb.chuva(tNoite)).Brightness, 0.05), "cliente: brilho da noite")
check(workspace.TempoLocal:GetAttribute("Vagalumes") > 0, "cliente: vaga-lumes à noite")
FIM()

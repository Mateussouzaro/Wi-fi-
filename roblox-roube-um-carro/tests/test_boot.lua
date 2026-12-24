-- G1b (ROUBE-V2-G1b): Boot.iniciar robusto (design/plan-v2.md §1.2-§1.3). Um MapBuilder falso que lança erro e um
-- serviço que quebra no iniciar NÃO param o boot: remotos criados e ligados antes do mapa, jogador que entra durante
-- o mapa vai para a fila e depois é teleportado para a reserva, Diagnostico preenchido com traceback.
dofile("tests/comum.lua")
STORE = DATASTORE_MEMORIA()
MOCK_DATASTORE = function() return STORE end
MOCK_TIME = 1000
task.defer = function(f, ...) f(...) end -- o teleporte do CharacterAdded roda na hora no teste
local Boot = require(MODS.Boot)
local Remotes = require(SHARED.Remotes)
local SS = game:GetService("ServerStorage")

-- Arrange: MapBuilder que, durante o build, vê remotos/handlers e recebe um jogador; depois lança erro
local visto = {}
local MapaQuebrado = {
	build = function()
		local pasta = RS:FindFirstChild(Remotes.PASTA)
		visto.remotos = pasta ~= nil
		visto.ligado = pasta ~= nil and pasta.PedirEstado.OnServerInvoke ~= nil
		visto.jogador = NOVO_JOGADOR(101, "Ana") -- entra no meio do mapa: vai para a fila
		error("seção de teste quebrou")
	end,
}
local Eventos = require(MODS.Eventos)
local iniciarEventos = Eventos.iniciar
Eventos.iniciar = function() error("Eventos quebrou de propósito") end

-- Act
Boot._reiniciar()
local ok, H = pcall(Boot.iniciar, { teste = true, MapBuilder = MapaQuebrado })
Eventos.iniciar = iniciarEventos

-- Assert: o boot terminou e registrou os dois erros com traceback
check(ok and type(H) == "table", "Boot.iniciar não propaga o erro do mapa: " .. tostring(H))
local D = H.diagnostico
check(visto.remotos and visto.ligado, "remotos criados e ligados ANTES do mapa")
local achouMapa, achouEventos = false, false
for _, e in ipairs(D.erros) do
	if e:find("^mapa:") and e:find("seção de teste quebrou") and e:find("traceback") then achouMapa = true end
	if e:find("iniciar/Eventos") and e:find("Eventos quebrou") then achouEventos = true end
end
check(achouMapa, "erro do mapa no Diagnostico com traceback")
check(achouEventos, "erro de um serviço no Diagnostico")
check(H.ctx.eventos == nil and H.ctx.upgrades ~= nil and H.ctx.fusao ~= nil, "serviço quebrado fica nil; os seguintes sobem")
check(D.autoRun == false, "autoRun = false quando o smoke chama (teste = true)")
check(D.remotos > 0 and D.ligados > 0, "Diagnostico conta remotos (" .. D.remotos .. ") e ligados (" .. D.ligados .. ")")

-- reserva: chão + SpawnLocation, e o jogador da fila não foi expulso
local reserva = workspace:FindFirstChild("Reserva")
check(H.mapa and H.mapa.reserva and reserva and reserva:FindFirstChild("Baseplate") and reserva:FindFirstChild("SpawnLocation"), "mapa de reserva montado")
check(reserva.Baseplate.Anchored and reserva.Baseplate.Size.X >= 600, "Baseplate 600 ancorado")
local ana = visto.jogador
check(not rawget(ana, "_kicked") and H.ctx.dados.get(ana) ~= nil, "jogador da fila entrou depois do mapa e não foi expulso")

-- teleporte para a reserva quando o personagem nasce
local ch = Instance.new("Model")
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.CFrame = CFrame.new(0, -500, 0)
hrp.Parent = ch
ch.PrimaryPart = hrp
ch.Parent = workspace
ana.Character = ch
FIRE(ana.CharacterAdded, ch)
local y = hrp.CFrame.Position.Y
check(y > 0 and y < 20, "personagem teleportado para a reserva (y=" .. tostring(y) .. ")")

-- rede do vazio: caiu abaixo de VAZIO_Y -> volta
hrp.CFrame = CFrame.new(0, -100, 0)
check(pcall(H.passo, 1.1), "passo roda com serviço faltando")
check(hrp.CFrame.Position.Y > 0, "rede do vazio devolve o jogador")

-- Diagnostico (BindableFunction só no servidor) e ida e volta de um remoto
local bf = SS:FindFirstChild("Diagnostico")
check(bf and bf.ClassName == "BindableFunction", "ServerStorage.Diagnostico criado")
local d2 = bf.OnInvoke()
check(d2.spawn == true and d2.partes >= 2 and d2.bases == 0, "Diagnostico: spawn, partes, bases")
local rt = bf.OnInvoke("remoto", "PedirEstado")
check(rt.ok == true and rt.a == false, "ida e volta do PedirEstado pelo AntiAbuso (jogador falso sem dados)")
check(bf.OnInvoke("remoto", "NaoExiste").ok == false, "remoto sem handler é recusado")
check(workspace:GetAttribute("ServidorPronto") == true, "ServidorPronto marcado")
check(Boot.iniciar({}) == H, "iniciar é idempotente")
-- G5: um serviço religa um remoto pelo ctx.ligarRemoto e o Diagnostico passa a chamar o handler novo (não o stub)
check(H.ctx.ligarRemoto("Colecao", function() return true, "real" end) == true, "ligarRemoto liga um remoto existente")
local rc = bf.OnInvoke("remoto", "Colecao")
check(rc.ok == true and rc.a == true and rc.b == "real", "Diagnostico chama o handler religado (" .. tostring(rc.b) .. ")")
check(H.ctx.ligarRemoto("NaoExiste", function() end) == false, "ligarRemoto recusa remoto inexistente")
FIM()

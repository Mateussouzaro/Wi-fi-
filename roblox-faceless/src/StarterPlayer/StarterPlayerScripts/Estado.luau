-- Estado: o que este aparelho sabe agora (Story: FACELESS-SISTEMAS): configurações, idioma, resumo da partida vindo do servidor, painel
-- aberto. Os outros módulos leem daqui e pedem ações por aqui; ninguém mais fala com os remotos.
local E = {}
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Textos = require(Shared:WaitForChild("Textos"))
local Progresso = require(Shared:WaitForChild("Progresso"))
local Config = require(Shared:WaitForChild("Config"))
local LojaRegra = require(Shared:WaitForChild("LojaRegra"))

E.eu = Players.LocalPlayer
E.modo = "DEV"
E.config = Progresso.config(nil)
E.idioma = Textos.idioma("auto", E.eu and E.eu.LocaleId)
E.resumo = nil -- último Estado do servidor
E.painel = nil -- nome do painel aberto (solta o mouse e desliga os comandos do jogo)
E.toque = false
E.controle = false
E.tapado = false -- o susto de um admin tomou a tela e a câmera (Fantasma): o hotel não se redesenha em volta dela

local ouvintes = {}
--- ouvir("config" | "resumo" | "painel" | "entrada" | "vida", fn)
function E.ouvir(nome, fn)
	ouvintes[nome] = ouvintes[nome] or {}
	table.insert(ouvintes[nome], fn)
end
function E.avisar(nome, ...)
	for _, fn in ipairs(ouvintes[nome] or {}) do
		local ok, err = pcall(fn, ...)
		if not ok then warn("[Cliente] " .. nome .. ": " .. tostring(err)) end
	end
end

--- texto no idioma do jogador
function E.L(chave, v) return Textos.t(E.idioma, chave, v) end
--- atributo do próprio Player que o servidor publica
function E.meu(nome, padrao)
	local v = E.eu:GetAttribute(nome)
	if v == nil then return padrao end
	return v
end
--- tenho este item da loja?
function E.tenho(chave) return LojaRegra.tem(E.eu:GetAttribute("Itens"), chave) end
--- eu na lista da partida (Shared/Rodada.resumo): { id, estado, vida, ate, volta }
function E.naRodada()
	local r = E.resumo and E.resumo.rodada
	for _, j in ipairs(r and r.jogadores or {}) do if j.id == E.eu.UserId then return j, r end end
	return nil, r
end
function E.agora() return workspace:GetServerTimeNow() end
--- acrescenta à lista de um raio de visão as caixas que seguram o corpo mas não tapam a vista (guarda-corpos, grades) -> a mesma lista
function E.semVazadas(lista)
	local h = workspace:FindFirstChild("Hotel")
	local c = h and h:FindFirstChild("Colisoes")
	local v = c and c:FindFirstChild("Vazadas")
	if v then table.insert(lista, v) end
	return lista
end

--- pedido ao servidor (ele confere tudo)
function E.pedir(nome, v)
	local r = RS:FindFirstChild("Remotos")
	if r then r.Acao:FireServer(nome, v) end
end

local function aplicar(c)
	E.config = Progresso.config(c)
	E.idioma = Textos.idioma(E.config.idioma, E.eu and E.eu.LocaleId)
	E.avisar("config")
end
E.aplicarConfig = aplicar
local salvarEm = nil
--- muda uma configuração: vale na hora e é gravada logo depois
function E.definir(chave, valor)
	local c = table.clone(E.config)
	c[chave] = valor
	aplicar(c)
	salvarEm = os.clock() + 0.8
end
function E.passo()
	if salvarEm and os.clock() >= salvarEm then
		salvarEm = nil
		E.pedir("config", E.config)
	end
end

local NIVEIS = { "baixa", "media", "alta", "ultra" }
local rebaixo, lento, folga, solto, espera, voltas = 0, 0, 0, 0, 0, 0 -- o automático desce um nível quando o aparelho engasga
--- números da qualidade gráfica em uso -> Config.QUALIDADE[nome], nome
function E.qualidade()
	local n = E.config.qualidade
	if not Config.QUALIDADE[n] then
		local i = table.find(NIVEIS, Config.QUALIDADE_PADRAO[E.toque and "toque" or "mesa"])
		n = NIVEIS[math.max(1, i - rebaixo)]
	end
	return Config.QUALIDADE[n], n
end
--- mede a fluidez (só no automático): 6 s seguidos abaixo de QUADROS_MIN baixam um nível. O começo, com o hotel ainda baixando, não conta;
--- se depois o aparelho sobra por um bom tempo, volta um nível (Config.QUADROS)
function E.medir(dt)
	if E.config.qualidade ~= "auto" or dt > 0.5 or not game:IsLoaded() then return end
	espera = espera + dt
	if espera < Config.QUADROS.ESPERA then return end
	folga = folga + (dt - folga) * math.min(1, dt)
	lento = folga > 1 / Config.QUADROS_MIN and lento + dt or 0
	if lento > 6 and rebaixo < 2 then
		rebaixo, lento, folga, solto = rebaixo + 1, 0, 0, 0
		E.avisar("config")
	end
	solto = rebaixo > 0 and voltas < Config.QUADROS.VOLTAS and folga > 0 and folga < 1 / Config.QUADROS.BOM and solto + dt or 0
	if solto > Config.QUADROS.SUBIR then
		rebaixo, voltas, lento, folga, solto = rebaixo - 1, voltas + 1, 0, 0, 0
		E.avisar("config")
	end
end
--- zera a medida de fluidez (testes)
function E._reiniciarMedida() rebaixo, lento, folga, solto, espera, voltas = 0, 0, 0, 0, 0, 0 end

function E.receberResumo(r)
	E.resumo = r
	E.avisar("resumo", r)
end
--- meu estado na partida: espera | vivo | escondido | caido | morto | fugiu
function E.vida() return E.meu("Estado", "espera") end
function E.fase() return E.resumo and E.resumo.rodada and E.resumo.rodada.fase or nil end

function E.abrir(nome)
	E.painel = nome
	E.avisar("painel", nome)
end
function E.fechar(nome)
	if nome == nil or E.painel == nome then
		E.painel = nil
		E.avisar("painel", nil)
	end
end

return E

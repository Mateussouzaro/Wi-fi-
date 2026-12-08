-- Boot da v2 (plan-v2 §0 e §1.2). ESQUELETO do G1.0: a lista de serviços, as flags e o formato do Diagnostico estão
-- congelados; o G1b move o miolo do Main.server para Boot.iniciar e o Main.server vira 3 linhas.
-- Ordem (G1b): Remotes.criar -> handlers + PlayerAdded (fila até o mapa essencial) -> MapBuilder.essencial ->
-- serviços (Boot.servicos) -> task.spawn(MapBuilder.decor) -> workspace:SetAttribute("ServidorPronto", true) ->
-- ServerStorage.Diagnostico (BindableFunction) devolvendo Boot.diagnosticoVazio() preenchido.
local Boot = {}

--- Serviços na ordem de `iniciar(ctx)`. chave = campo em ctx; recurso = flag de Config.RECURSOS que liga o serviço
--- (nil = sempre ligado). Os módulos v2 começam como stubs (G2/G3 trocam o miolo, a chave fica).
Boot.SERVICOS = {
	{ chave = "dados", modulo = "PlayerData" },
	{ chave = "anti", modulo = "AntiAbuso" },
	{ chave = "robux", modulo = "Robux" },
	{ chave = "garagens", modulo = "GarageService" },
	{ chave = "progresso", modulo = "Progresso" },
	{ chave = "renda", modulo = "Renda" },
	{ chave = "eventos", modulo = "Eventos" },
	{ chave = "esteira", modulo = "Esteira", recurso = "esteira" },
	{ chave = "conc", modulo = "Concessionaria", recurso = "compra" },
	{ chave = "roubo", modulo = "RouboService", recurso = "rouboPvP" },
	{ chave = "upgrades", modulo = "Upgrades" },
	-- v2
	{ chave = "carregar", modulo = "Carregar" },
	{ chave = "lona", modulo = "Lona" },
	{ chave = "arremesso", modulo = "Arremesso" },
	{ chave = "donos", modulo = "DonoNPC" },
	{ chave = "sniper", modulo = "Sniper" },
	{ chave = "barracas", modulo = "Barracas" },
	{ chave = "fusao", modulo = "Fusao" },
}

--- Os serviços ligados com estas flags (Config.RECURSOS), na ordem de Boot.SERVICOS.
function Boot.servicos(recursos)
	local t = {}
	for _, s in ipairs(Boot.SERVICOS) do
		if s.recurso == nil or (recursos and recursos[s.recurso] == true) then table.insert(t, s) end
	end
	return t
end

--- Formato do Diagnostico (contrato com tests/teste_no_roblox.luau): valores iniciais.
function Boot.diagnosticoVazio()
	return { partes = 0, bases = 0, spawn = false, remotos = 0, ligados = 0, erros = {}, autoRun = false }
end

--- Sobe o servidor. opts = { teste: boolean? } (o smoke chama com teste = true quando o Script do lugar não rodou).
--- Devolve BootHandle { mapa, ctx, remotos, passo, entrar, sair, diagnostico }. G1.0: ainda não implementado
--- (o Main.server da v1 continua subindo o jogo, já respeitando Config.RECURSOS via Boot.servicos).
function Boot.iniciar(opts)
	local _ = opts
	return nil, "nao_implementado"
end

return Boot

-- Profissoes: as oito funções (PURO). Qualquer um faz tudo; o especialista faz melhor. Story: LASTBUS-PROFISSOES
-- fator = quanto do tempo normal o especialista leva em cada tipo de tarefa; bonus = efeito extra. Sozinho, todas valem um pouco.
local P = {}

P.LISTA = {
	{ id = "motorista", nome = "MOTORISTA", cor = 0xF2B632, frase = "Conduz, estaciona e buzina", faz = "Curva mais firme e gasta 12% menos diesel", tarefas = { "dirigir", "abrir as portas", "farol de busca" } },
	{ id = "mecanico", nome = "MECÂNICO", cor = 0xE5702A, frase = "Motor, pneus e lataria", faz = "Conserta em metade do tempo e mexe no motor andando", tarefas = { "motor", "pneu", "lataria" } },
	{ id = "medico", nome = "MÉDICO", cor = 0xD8433A, frase = "Cura e levanta quem caiu", faz = "Cura o dobro e levanta um amigo em 2 segundos", tarefas = { "enfermaria", "levantar", "maca" } },
	{ id = "meteorologista", nome = "METEOROLOGISTA", cor = 0x4DA3D9, frase = "Lê o radar da tempestade", faz = "Prevê rajadas e raios antes de todos", tarefas = { "radar", "aviso de rajada" } },
	{ id = "cozinheiro", nome = "COZINHEIRO", cor = 0xC98A3A, frase = "Transforma pouco em muito", faz = "A comida rende o dobro", tarefas = { "cozinha", "água" } },
	{ id = "eletricista", nome = "ELETRICISTA", cor = 0xF2E14C, frase = "Baterias, luzes e geradores", faz = "Liga geradores na primeira puxada", tarefas = { "gerador", "quadro elétrico" } },
	{ id = "explorador", nome = "EXPLORADOR", cor = 0x5FA85A, frase = "Acha o que ninguém vê", faz = "Mochila maior, corre mais e enxerga itens de longe", tarefas = { "itens", "atalhos" } },
	{ id = "navegador", nome = "NAVEGADOR", cor = 0x9B6BD1, frase = "Escolhe o caminho e a parada", faz = "Vê os obstáculos da estrada antes", tarefas = { "mapa", "marcar" } },
}
P.POR_ID = {}
for i, p in ipairs(P.LISTA) do
	p.ordem = i
	P.POR_ID[p.id] = p
end

-- especialidade de cada tipo de tarefa -> { profissão, fator de tempo }
P.TAREFA = {
	motor = { "mecanico", 0.5 }, pneu = { "mecanico", 0.5 }, lataria = { "mecanico", 0.5 }, bancada = { "mecanico", 0.6 },
	cura = { "medico", 0.5 }, levantar = { "medico", 0.4 },
	radar = { "meteorologista", 0.5 }, cozinha = { "cozinheiro", 0.6 },
	gerador = { "eletricista", 0.34 }, eletrica = { "eletricista", 0.5 },
	busca = { "explorador", 0.6 }, mapa = { "navegador", 0.5 },
	abastece = { "motorista", 0.8 }, manivela = { "explorador", 0.8 },
	registro = { "mecanico", 0.5 }, despeja = { "mecanico", 0.6 },
}
P.SOLO = 0.72 -- sozinho, qualquer tarefa leva este tanto do tempo

--- Tempo de uma tarefa para a profissão. ferramenta = tem caixa de ferramentas por perto.
function P.tempo(base, tarefa, prof, solo, ferramenta)
	local t = base
	local e = P.TAREFA[tarefa]
	if e and e[1] == prof then t = t * e[2] elseif solo then t = t * P.SOLO end
	if ferramenta and (tarefa == "motor" or tarefa == "pneu" or tarefa == "lataria" or tarefa == "eletrica" or tarefa == "bancada") then t = t * 0.75 end
	return math.max(0.35, t)
end

function P.valida(id) return type(id) == "string" and P.POR_ID[id] ~= nil end

return P

-- Regras do roubo (design/brief.md §5). Funções PURAS: o RouboService (etapa C) monta o ctx com os dados do servidor
-- e pergunta aqui. Números em Config.ROUBO. Testes: tests/test_roubo_regras.lua.
local Config = require(script.Parent.Config)

local R = Config.ROUBO
local Roubo = {}

--- Motivos de recusa (chaves de Textos.MOTIVOS). A ordem de checagem é a desta lista.
Roubo.MOTIVOS = {
	"propria_garagem", "conta_nova", "ja_carregando", "recarga", "garagem_cheia", "fora_da_garagem", "longe",
	"portao_trancado", "escudo", "protegido", "novato", "mesma_vitima",
}

--- Tempo segurando (s): 3 + 0,5 × r + 0,5 × nivelPortao.
function Roubo.tempoRoubo(r: number, nivelPortao: number): number
	return R.TEMPO_BASE + R.TEMPO_POR_RARIDADE * r + R.TEMPO_POR_PORTAO * (nivelPortao or 0)
end

--- Pode começar o roubo? ctx (tempos em s, `agora` no mesmo relógio):
---   agora, ladraoId, vitimaId,
---   ladrao = { tempoJogo, carregando: bool, recargaAte, garagemCheia: bool },
---   vitima = { tempoJogo, perdeuNovato: bool, protecaoAte, escudoAte, portaoTrancadoAte },
---   ultimoRouboPar = instante do último roubo deste ladrão nesta vítima (ou nil),
---   dentroGaragem: bool (posição do ladrão dentro da garagem da vítima), distancia (studs até o carro).
--- Devolve true, nil ou false, motivo (um de Roubo.MOTIVOS).
function Roubo.podeRoubar(ctx): (boolean, string?)
	local l, v, agora = ctx.ladrao, ctx.vitima, ctx.agora
	if ctx.ladraoId == ctx.vitimaId then return false, "propria_garagem" end
	if (l.tempoJogo or 0) < R.TEMPO_MIN_PARA_ROUBAR then return false, "conta_nova" end
	if l.carregando then return false, "ja_carregando" end
	if agora < (l.recargaAte or 0) then return false, "recarga" end
	if l.garagemCheia then return false, "garagem_cheia" end
	if not ctx.dentroGaragem then return false, "fora_da_garagem" end
	if (ctx.distancia or math.huge) > R.DISTANCIA_MAX then return false, "longe" end
	if agora < (v.portaoTrancadoAte or 0) then return false, "portao_trancado" end
	if agora < (v.escudoAte or 0) then return false, "escudo" end
	if agora < (v.protecaoAte or 0) then return false, "protegido" end
	if Roubo.novatoProtegido(v) then return false, "novato" end
	if ctx.ultimoRouboPar and agora - ctx.ultimoRouboPar < R.MESMA_VITIMA then return false, "mesma_vitima" end
	return true, nil
end

--- O jogador ainda tem a proteção de novato? (tempo total < 10 min e nunca roubou)
function Roubo.novatoProtegido(j): boolean
	return (j.tempoJogo or 0) < R.PROTECAO_NOVATO and not j.perdeuNovato
end

--- Recarga do ladrão depois do roubo (s).
function Roubo.recarga(sucesso: boolean): number
	return sucesso and R.RECARGA_SUCESSO or R.RECARGA_FALHA
end

--- Golpes que impedem o roubo: 2 se quem bate é o dono, 3 se outro jogador.
function Roubo.golpesParaImpedir(ehDono: boolean): number
	return ehDono and R.GOLPES_DONO or R.GOLPES_OUTRO
end

--- Impedido? estado = { golpesDono, golpesOutros, morreu, saiu, inicioCarregar, agora, areaProibida }.
--- Devolve true, motivo ("golpe" | "morreu" | "saiu" | "prazo" | "area") ou false.
function Roubo.impedido(e): (boolean, string?)
	if (e.golpesDono or 0) >= R.GOLPES_DONO or (e.golpesOutros or 0) + (e.golpesDono or 0) >= R.GOLPES_OUTRO then return true, "golpe" end
	if e.morreu then return true, "morreu" end
	if e.saiu then return true, "saiu" end
	if e.inicioCarregar and e.agora - e.inicioCarregar > R.PRAZO_ENTREGA then return true, "prazo" end
	if e.areaProibida then return true, "area" end
	return false, nil
end

--- Entrega plausível? distância/tempo ≤ velocidadeMax × 1,3 (tempo ≤ 0 = recusa).
function Roubo.entregaValida(distancia: number, tempo: number, velocidadeMax: number?): boolean
	if tempo <= 0 then return false end
	return distancia / tempo <= (velocidadeMax or R.VELOCIDADE_MAX) * R.FOLGA_VELOCIDADE
end

--- Velocidade de quem carrega um carro.
function Roubo.velocidadeCarregando(velocidadeNormal: number): number
	return velocidadeNormal * R.VELOCIDADE_CARREGANDO
end

--- Pode trancar o portão? ctx = { agora, nivelPortao, recargaTravaAte }. Devolve ok, motivo, duracao.
function Roubo.podeTrancar(ctx): (boolean, string?, number?)
	local dur = Config.UPGRADES.PORTAO[ctx.nivelPortao or 0]
	if not dur then return false, "sem_portao", nil end
	if ctx.agora < (ctx.recargaTravaAte or 0) then return false, "recarga", nil end
	return true, nil, dur.trava
end

return Roubo

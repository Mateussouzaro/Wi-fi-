-- Relogio: as horas do servidor num lugar só (Story: LASTBUS-TESTES). agora = segundos que só crescem, para contar esperas; servidor = a hora que
-- os aparelhos também conhecem (a posição do tornado e os prazos da tela saem dela). espera, depois e solta = task.wait, delay e spawn.
-- Os testes trocam tudo isto e uma viagem cabe em segundos, no simulador e no servidor de verdade.
local R = {}
R.fonte = os.clock
R.fonteServidor = function() return workspace:GetServerTimeNow() end

R.espera, R.depois, R.solta = task.wait, task.delay, task.spawn

function R.agora() return R.fonte() end
function R.servidor() return R.fonteServidor() end

return R

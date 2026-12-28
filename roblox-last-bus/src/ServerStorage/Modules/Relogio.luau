-- Relogio: as horas do servidor num lugar só (Story: LASTBUS-TESTES). agora = segundos que só crescem, para contar esperas; servidor = a hora que
-- os aparelhos também conhecem (a posição do tornado e os prazos da tela saem dela). Os testes trocam as duas e uma viagem cabe em segundos.
local R = {}
R.fonte = os.clock
R.fonteServidor = function() return workspace:GetServerTimeNow() end

function R.agora() return R.fonte() end
function R.servidor() return R.fonteServidor() end

return R

-- PlayerModule de mentira: o direcional do Roblox (celular, teclado ou controle) devolve o que o teste empurrar em MOVER
return { GetControls = function() return { GetMoveVector = function() return MOVER end } end }

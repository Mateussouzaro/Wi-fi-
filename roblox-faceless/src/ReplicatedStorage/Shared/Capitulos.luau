-- Capitulos: a lista de capítulos do jogo (Story: FACELESS-SISTEMAS). Só os abertos podem ser escolhidos no elevador; os outros aparecem
-- como EM BREVE e o servidor recusa. Para abrir um: planta e roteiro prontos, aberto = true. Nomes em Shared/Textos (cap_<n>).
local C = {}
C.LISTA = { { n = 1, aberto = true }, { n = 2, aberto = false }, { n = 3, aberto = false }, { n = 4, aberto = false }, { n = 5, aberto = false } }

--- o capítulo existe e está aberto?
function C.aberto(n) return type(n) == "number" and C.LISTA[n] ~= nil and C.LISTA[n].aberto == true end

--- vizinho na lista (dir = 1 ou -1), dando a volta -> número
function C.vizinho(n, dir) return (n - 1 + dir) % #C.LISTA + 1 end

return C

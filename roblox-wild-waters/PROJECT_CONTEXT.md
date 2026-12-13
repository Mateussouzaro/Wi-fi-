# Wild Waters: contexto do projeto

Simulador de pesca realista para Roblox (PC + Android). Prioridades do dono: (1) barco (modelagem + navegação),
(2) peixes (modelagem + nado), (3) ambiente (água + vegetação). Layout Rojo copiado de `roblox-roube-um-carro`.

## Estado (2026-12-13): PILOTO DE ARTE, aguardando aprovação do dono antes da produção em massa
- Experiência ainda não existe no Roblox (`config/ids.json` com 0). Nada foi enviado.
- **Barco jon14** (`tools/modelagem/barco_param.py` + `barcos.json`): jon boat de alumínio de 14 studs, com motor de popa de cana do leme;
  6.6k tris, 8 malhas (uma por material). Motor = empty no eixo de direção, Propeller = empty no cubo (gira em Y no Blender, Z no Roblox).
  Texturas assadas: casco pintado 1024, alumínio 1024, madeira 512, plástico do convés 512, plástico e metal do motor 512, metal do convés 256, hélice 128.
- **Carpa** (`tools/modelagem/peixe_param.py` + `peixes.json`): 2.4k tris, uma malha skinned, cor RGBA 1024 (alpha = membrana das nadadeiras),
  normal 1024 (OpenGL). Rig: Root (sem peso) -> Head -> Spine1..4 -> Tail, no máximo 2 influências por vértice.
  Nado procedural: `src/ReplicatedStorage/Shared/NadoPeixe.luau` (mesma fórmula do preview).
- Evidência: `production/qa/evidence/wild-piloto-{barco,peixe}*.png`, `wild-piloto-peixe-nado.mp4` (v1/v2 = passes anteriores).

## Decisões
- 1 unidade Blender = 1 stud; frente = +Y Blender = -Z Roblox; FBX com FBX Unit Scale, sem leaf bones, Z forward/Y up (`docs/pesquisa-tecnica.md` §4).
- Texturas: shader procedural (DSL de nós em `wild_comum.py`) assado no Cycles com AO; sem texturas de terceiros por enquanto.
- Cores provisórias tiradas das referências; o art-director decide as finais.

## Pendente
- Importar FBX/GLB no Studio: conferir escala, eixo do nado (`NadoPeixe.CARPA.eixo`), pivôs do motor e da hélice, e alpha das nadadeiras (SurfaceAppearance AlphaMode).
- Carpa abaixo da referência: cabeça lisa demais, escamas parecem grade, nadadeiras escuras. Próximo passe: detalhe da cabeça e escamas mais redondas.
- Barco: pintura limpa demais em relação à referência, porta-varas finos. Depois: navegação, mais barcos (bass boat, traineira), espécies, ambiente.

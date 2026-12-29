# Licenças e origem dos assets — FACELESS

## Materiais e decalques do hotel (`tools/materiais/`)

Tudo que tem desenho é **original**, gerado por `padroes.py` e `decalques.py`: papéis de parede, carpetes,
passadeira, tapete, colcha, ladrilhos do saguão e do banheiro, emblema árvore-chave, papel rasgado, rachaduras,
mofo, marcas de mão, pegadas e arranhões.

Superfícies fotográficas de base (fibras, reboco, madeira, metal), todas **CC0 1.0** (uso livre, inclusive comercial):

- ambientCG (https://ambientcg.com, licença em https://docs.ambientcg.com/license/): Bricks097, Carpet012, Fabric030, Fabric066, LeafSet030, Leather033A, Leaking001, Leaking003, Marble014, Marble016, Metal007, Metal038, Metal046B, PaintedMetal012, PaintedPlaster015, PaintedPlaster016, PaintedPlaster017, Paper005, Rust009, SurfaceImperfections003, Tiles133A, Tiles133D, Wallpaper001C, Wallpaper002C, Wood067, WoodFloor014.
- Poly Haven (https://polyhaven.com, licença em https://polyhaven.com/license): ceiling_interior, concrete_floor_worn_001, cracked_concrete_wall, dark_paneled_wood, decrepit_wallpaper, dirty_concrete, metal_plate, old_planks_02, quatrefoil_jacquard_fabric, rusty_metal_04, wood_peeling_paint_weathered, wood_table_worn, worn_corrugated_iron, worn_tile_floor.

As imagens de `design/referencias/` são só para clima e nunca entram no jogo nem no git.

## Monstro FACELESS
Malha, esqueleto, roupa e pintura: originais (`tools/modelagem/faceless_*.py`).

## Pinturas e imagens das câmeras
Originais, renderizadas do próprio kit (`tools/modelagem/quadros.py`, `cameras.py`). Nenhuma foto de terceiros.

## Som
- **Gravações profissionais** (`assets/audio/profissionais.json`, conferidas por `tools/modelagem/sons_pro.py`): efeitos da
  Pro Sound Effects (criador 7462895450) e músicas da APM Music (criador 7462718749), do acervo oficial da Creator Store,
  "free-to-use audio assets ... for creators to use within their games" (https://create.roblox.com/docs/audio/assets).
  O jogo só referencia os ids; nenhum arquivo é baixado, editado ou reenviado, e eles não podem sair da Roblox.
  Em 22/12/2026, 226 de 226 carregaram num servidor real desta experiência.
- **Sons sintetizados** (`tools/gerar_sons.py`): originais, inclusive a valsa.
- **Megafone** (`tools/megafone_som.py`, falas em `assets/audio/fontes/`): frases escritas para o jogo e ditas por vozes sintéticas do Piper
  (https://github.com/OHF-Voice/piper1-gpl; o programa roda fora do jogo e não vai junto). Vozes de https://huggingface.co/rhasspy/piper-voices:
  `pt_BR-cadu` (CC0), `en_US-joe` (CC0) e `en_US-john` (domínio público). Sirene, cliques, corneta e eco são sintetizados no próprio script.

## Trailer (redes sociais)
- Imagens e som originais (`marketing/trailer/`). Nenhum som do catálogo da Roblox: a licença deles só vale dentro dela.
- Letra dos letreiros: Bodoni Moda (SIL Open Font License 1.1, pacote npm `@fontsource/bodoni-moda`). A licença permite usar em vídeo.
- Personagens principais: avatares dos dois donos, esculpidos a partir da foto pública do perfil. As roupas e os acessórios deles
  são de seus criadores na Roblox e aparecem só no vídeo: não entram no jogo nem neste repositório.

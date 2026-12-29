# De onde vem cada recurso do LAST BUS

Nada aqui é copiado de outro jogo, e nenhum id de asset foi inventado. Nenhuma marca real aparece no jogo.

| Recurso | Origem | Licença |
|---|---|---|
| Modelos 3D (168 peças: ônibus, prédios, ruas, objetos, tornado) | Feitos para este jogo em Blender, por script: `tools/modelagem/lb_*.py` | próprios |
| Texturas de chão, metal, madeira, tecido, folhas | Montadas por `tools/materiais/gerar.py` a partir de fotos do ambientCG e do Poly Haven | CC0 (domínio público) |
| Pintura do ônibus, letreiros, placas, cartazes, ícones, minimapa, logotipo | Desenhados por script: `tools/materiais/letreiros.py`, `pintura_onibus.py`, `tools/interface/*.py`. Nomes de lojas inventados | próprios |
| Letras usadas nos desenhos | Overpass, Bebas Neue e outras do pacote Fontsource | SIL Open Font License |
| Letras da interface | Fontes que já vêm no Roblox (Overpass, Oswald, Arcade) | do Roblox |
| Efeitos sonoros e músicas (77 usos) | Biblioteca oficial da Creator Store: Pro Sound Effects (conta 7462895450) e APM Music (conta 7462718749). O jogo só aponta para o id; nada foi baixado para o projeto | liberados pela Roblox para uso dentro da plataforma |
| Falas do rádio, passos e avisos curtos | `tools/audio/proprio.py`: voz sintética Piper, modelo pt_BR "cadu" | modelo CC0; o áudio gerado é do projeto (asset 128275587078019) |
| Animações e física do ônibus | Escritas para este jogo | próprias |

Fotos CC0 usadas: ambientCG (17): Asphalt031, Asphalt026C, LeafSet024, LeafSet029, LeafSet022, LeafSet019, LeafSet017, Foliage001, Foliage006, Bark012, Grass004, Rust001, PaintedMetal012, PavingStones136, PavingStones142, CorrugatedSteel007B, Fabric030. Poly Haven (16): worn_asphalt, asphalt_02, clay_roof_tiles_02, clay_roof_tiles_03, painted_metal_shutter, worn_corrugated_iron, corrugated_iron_02, red_dirt_mud_01, withered_grass, square_cobblestone, concrete_pavement_02, rusty_metal_05, bark_brown_02, rock_face_04, forest_leaves_03, brown_mud_leaves_01.
As fotos originais ficam fora do git (`tools/materiais/baixar_fontes.py` baixa de novo).

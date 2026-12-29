# Pesquisa técnica: simulador de pesca realista no Roblox

Revisão 2: páginas lidas via `curl` (o WebFetch ainda falhava por DNS). Cada afirmação traz a URL de origem. Quando algo não foi confirmado, está escrito explicitamente.

Legenda: **[doc]** = documentação oficial lida; **[fórum]** = DevForum; **[busca]** = só trecho de busca; **[não verificado]** = não encontrado nas fontes lidas.

---

## 1. Modelagem do casco (Blender Studio, "Gold: modelling the boat")

Fonte: https://studio.blender.org/blog/gold-modelling-the-boat/ [doc]

- **Blockout com formas simples**: começar com formas básicas para mastros e elementos principais, ajustando proporção e forma do casco. Isso dá flexibilidade para iterar.
- **Referência**: diagramas e fotos de construtores de maquetes para curvatura do casco.
- **Simplificar onde a câmera não vê**: reduzir densidade de tábuas do deck e detalhes do lado da proa quando a câmera fica mais no tombadilho. Omitir parafusos e pregos muito pequenos.
- **Modificadores não destrutivos** sobre um plano: Solidify, EdgeSplit, Bevel e Subdivision Surface. Um Shrinkwrap evita deformações.
- **Instâncias de coleção** para elementos repetidos (blocos, manilhas, calços). Alterações no original se propagam e economizam memória.
- **Detalhe de desgaste**: bevels pontuais para aspecto "usado".
- **UV por grupos lógicos**: objetos semelhantes (ex.: velas) em um mesmo mapa UV. Marcar com annotation o que já foi desembrulhado.
- **Apresentação de iterações**: renderizar ângulos fixos e montar uma folha no VSE. Não se aplica ao pipeline headless, mas é útil para revisão.

Aplicação ao projeto: usar modificadores no Blender em script (`bpy`) ou gerar a malha direto em código. Criar um `collection` de peças repetidas (cordas, cleats) e instanciar.

## 2. Peixe: modelagem, rig e animação (Blender Studio, "Anglerfish")

Fonte: https://studio.blender.org/training/anglerfish/ [doc]

- **Conteúdo real da página**: workshop de escultura e render com Eevee (cerca de 7 h de time-lapse). Mostra blockout e sculpt (multires). **Não descreve rig nem animação de peixe.** A seção de rigging da página é só navegação de curso.
- Técnicas úteis: blockout com formas primitivas, depois sculpt multires. Para o jogo, usar essa ordem e converter a malha final em baixa contagem (retopologia), porque o limite do Roblox é 20.000 triângulos por malha (seção 4).
- Rig e animação de peixe: **não verificados** nesta fonte. Usar o add-on FishSim (seção 3) como referência de rig.

## 3. Add-on FishSim (Blender Extensions)

Fontes: https://extensions.blender.org/add-ons/fishsim/ [doc]; https://github.com/nerk987/FishSim (apenas citado na página, não lido)

- **O que faz**: simula o movimento de natação de um peixe perseguindo um alvo. Inclui três peixes pré-rigados: **Shark, Goldfish e Archer Fish**. Fluxo: aba FishSim, "Insert a Fish", selecionar o rig e clicar em **Simulate**.
- **Licença**: **GNU General Public License v3.0 or later** (GPL-3.0-or-later). Implicação: se o código ou o addon for distribuído, GPL. Usar apenas como ferramenta de geração de animação não exige que o jogo seja GPL, mas as malhas/animações geradas devem ser revisadas juridicamente se o addon for embutido.
- **Versão**: 4.2.0. A página indica `blender_version_min=4.2.0` no link de download.
- **Compatibilidade com Blender 4.0.2**: **não compatível pela declaração da página** (mínimo 4.2.0). Não testado.
- **Headless**: **não documentado**. A página não menciona linha de comando. Testar localmente antes de depender.
- Problemas comuns: se for usar fora do Blender 4.2, o caminho mais seguro é baixar o código-fonte do GitHub e avaliar a adaptação, sem instalar nada agora.

## 4. Requisitos do Roblox para malhas, bones, texturas e exportação

### 4.1 Geometria e rig (especificações gerais) [doc]

Fonte: https://create.roblox.com/docs/en-us/art/modeling/specifications.md

- **Triângulos**: cada malha individual até **20.000** triângulos.
- **Malha estanque (watertight)**, sem buracos expostos nem backfaces; **sem n-gons** (preferir quads); espessura não nula.
- **Bones/rig**: todas as juntas devem ter escala `1,1,1` e rotação `0,0,0` (congelar transformações); o root deve estar em `0,0,0`; **máximo de 4 influências por vértice**; **não aplicar influência no root**; manter simetria.
- **Animação**: apenas **uma trilha de animação** por exportação FBX.

### 4.2 Export do Blender [doc]

Fonte: https://create.roblox.com/docs/en-us/art/modeling/export-requirements.md

- Exportar como **`.fbx`** (para rig e skin).
- Path Mode: **Copy**; **Embed Textures**: ligado.
- **Apply Scalings: FBX Unit Scale**.
- **Armature > Add Leaf Bones: desligado**.
- **Bake Animation: desligado**, exceto se houver keyframes para importar.
- Conversão: **Forward = Z Forward**, **Up = Y Up**.

### 4.3 Unidades e escala [doc]

Fonte: https://create.roblox.com/docs/en-us/art/blender.md

- Blender: **Unit System = None**, **Rotation = Degrees**. O Roblox usa **studs**.
- Escala FBX: há três caminhos — (a) `Apply Scalings = FBX Unit Scale`; (b) `Transform > Scale = 0.01`; (c) `Scene Units > Unit Scale = 0.01`. Usar apenas um.
- Eixos: Blender é Z-up; Studio é Y-up. No import do Studio para o Blender: Forward Z, Up Y.
- GLTF não precisa das correções de escala do FBX (página Blender).

### 4.4 Importer (Studio) [doc]

Fonte: https://create.roblox.com/docs/en-us/studio/importer.md

- Formatos de malha: **`.fbx`, `.obj`, `.gltf`** (inclui `.glb` no gltf). Texturas: `.png`, `.jpg`, `.gif`, `.tga`, `.bmp`.
- **Importa rigs e skinning de `.fbx` e `.gltf`**. Esta é a confirmação de que o Importer mantém bones (ver seção 7).
- Opções úteis: *Keep Zero Influence Bones* (padrão desligado), *Scale Unit* (padrão Studs), *Rig Type* (R15, Custom, No Rig), *Anchored*.
- Hierarquia: `.fbx` gera um `Model` com `MeshPart` diretos; `.gltf` gera `Model` > `Model` > `MeshPart` por primitiva.

### 4.5 Texturas e PBR [doc]

Fontes: https://create.roblox.com/docs/en-us/art/modeling/texture-specifications.md ; https://create.roblox.com/docs/en-us/art/modeling/surface-appearance.md

- Formatos para texturas separadas: `.png`, `.jpg`, `.tga`, `.bmp`.
- **Resolução**: a página de especificações diz "até 4096×4096"; a página de texture-specifications também diz "máximo 1024×1024" para mapas de textura do modelo. **Há contradição entre as duas páginas. Usar 1024×1024 como teto seguro até confirmar.**
- Tamanho recomendado: **256×256 por cubo de 2×2×2 studs**; até 1024×1024 para cubos de 8×8×8 studs.
- **Normal map**: somente **OpenGL, tangent space** (corresponde ao arquivo `nor_gl` do Poly Haven, não `nor_dx`).
- **SurfaceAppearance**: mapas **Color (ColorMap), Normal, Roughness, Metalness, EmissiveMask**. A página de especificações fala em "quatro" mapas; a de SurfaceAppearance lista cinco. Usar os cinco.
- `ResampleMode = Pixelated` para pixel art; todos os mapas devem ter o mesmo tamanho do ColorMap.
- Propriedades de SurfaceAppearance não podem ser alteradas por script durante o jogo (página SurfaceAppearance).
- `TextureID` simples **não sobrescreve** PBR se o mesh já tiver `SurfaceAppearance`.

### 4.6 Limite de upload pela Open Cloud [doc]

Fontes: https://create.roblox.com/docs/en-us/cloud/guides/usage-assets.md ; https://create.roblox.com/docs/en-us/reference/cloud/assets/v1.md

- Por chamada: **um asset**, arquivo de até **20 MB**.
- **Model**: `.fbx`, `.gltf`, `.glb`, `.rbxm`, `.rbxmx`. Content-type `model/fbx`, `model/gltf+json`, `model/gltf-binary`.
- **Imagens (Decal/Image)**: `.png`, `.jpeg`, `.bmp`, `.tga`; até **8000×8000**. Não é possível atualizar.
- **Mesh (Roblox only)**: aceita somente conteúdo baixado do Asset Delivery; não usar para mesh próprio.
- Atualização de Model: documentação indica que **só `.fbx` pode ser atualizado** ("update creates a new version").
- Rate limit da referência Assets v1: **100 requisições por minuto por dono da chave de API** (seção "Rate Limits" da referência). Um snippet de busca citou 60/60 s por IP: não confirmado nas páginas lidas.

## 5. Água, espuma e efeitos no Roblox

### 5.1 Propriedades de Terrain water [doc]

Fonte: https://create.roblox.com/docs/en-us/reference/engine/classes/Terrain.md

| Propriedade | Tipo / padrão | Faixa e significado |
|---|---|---|
| `WaterColor` | Color3, padrão `(0.05, 0.33, 0.36)` (teal escuro) | Tinta da água e cor do fog subaquático |
| `WaterTransparency` | float, padrão **0.3** | 0 = opaca, 1 = totalmente transparente |
| `WaterReflectance` | float, padrão **1** | 0 = sem reflexo, 1 = reflexo opaco |
| `WaterWaveSize` | float | Altura máxima das ondas em studs; **limitado a 0–1** |
| `WaterWaveSpeed` | float | Quantas vezes as ondas sobem e descem por minuto; **limitado a 0–100** |

- Essas propriedades valem para terreno **Smooth**. Fonte do caveat: https://devforum.roblox.com/t/new-water-properties/20309 [fórum]
- Terrain water não gera ripples nem wake. Um pedido de feature para ripples ao cair objeto é citado em fórum [busca].

### 5.2 Wake, espuma e ondulações [busca/fórum]

- Não existe recurso oficial de wake ou espuma no Terrain. Fonte: busca no DevForum, sem página oficial.
- **Espuma em Terrain**: fórum pede espuma na borda com a terra; o usuário relatou resultado ruim com Terrain; sugestão de usar uma parte com o efeito ao lado. Fonte: https://devforum.roblox.com/t/terrain-water-foam/1866198 [busca] e https://devforum.roblox.com/t/water-foam-question/1138309 [busca]
- **Wake**: há tutorial de wake com textura de wake: https://devforum.roblox.com/t/boat-wake-creation-and-tutorial/2842617 [busca, não lido]
- **Ripples**: o caminho descrito em fórum é detectar o toque com a água e mover os bones mais próximos ao ponto de impacto, em malha com skinning. Fonte: https://devforum.roblox.com/t/how-does-this-water-ripple-work/829261 [busca, não lido]
- **Recomendação para o projeto**: água própria (malha com ondas) para ter controle de flutuação e espuma; Terrain só para visual de fundo.

### 5.3 Água própria vs Terrain (consenso do fórum) [fórum]

- Fórum "Roblox physics or custom forces for Roblox Terrain Water?": um desenvolvedor mantém terrain water pelo visual e desliga física própria. Resposta: desligar a física do Terrain e script própria. Fonte: https://devforum.roblox.com/t/roblox-physics-or-custom-forces-for-roblox-terrain-water/675999 [fórum, lido]

## 6. Física de barco e flutuação

### 6.1 Classes [doc]

- **VectorForce**: força constante em um assembly; direção relativa a attachment, outro attachment ou mundo. Para velocidade estável, a própria página recomenda **LinearVelocity**. Fonte: https://create.roblox.com/docs/en-us/reference/engine/classes/VectorForce.md
- **LinearVelocity**: "aplica força para manter velocidade linear constante". Fonte: https://create.roblox.com/docs/en-us/reference/engine/classes/LinearVelocity.md
- **AlignOrientation**: aplica torque para alinhar attachments ou um attachment com uma orientação alvo. Fonte: https://create.roblox.com/docs/en-us/reference/engine/classes/AlignOrientation.md

### 6.2 Fórum: flutuação e onda [fórum]

- **Oscilação**: um thread relata que a força de flutuação com `BodyForce` (equivalente a `VectorForce`) quica sem parar. Solução relatada: aplicar força só enquanto abaixo da água e zerar acima. Fonte: https://devforum.roblox.com/t/calculating-custom-buoyancy/240104 [fórum, lido]
- **Alternativa**: `BodyPosition` + `BodyGyro` (APIs legadas) para seguir a altura da água. Mesma fonte.
- **Arquimedes**: `Fa = ρ·g·V` (força = densidade × gravidade × volume submerso); funciona bem para formas simples. Fonte: https://devforum.roblox.com/t/how-to-simulate-buoyancy-on-a-skinned-mesh-ocean/3791132 [fórum, lido]
- **Amostragem em vários pontos do casco**: calcular a altura da onda em pontos fixos do casco, aplicar força no ponto (`ApplyImpulseAtPosition` em Unity/dabidar, citado no fórum). Mesma fonte.
- **Onda Gerstner** em água customizada: exige malha de água com deformação e amostragem de altura. Fonte: https://devforum.roblox.com/t/how-to-simulate-buoyancy-on-a-skinned-mesh-ocean/3791132 [fórum, lido]
- **Propulsão e rotação**: uma resposta sugere VectorForce para avanço e Torque para girar (fonte: https://devforum.roblox.com/t/how-to-make-a-boat-move-along-the-water/1680041 [busca]). Usar **AlignOrientation** para o barco seguir a inclinação da onda.

### 6.3 Recomendação prática

1. Água de jogo: malha com ondas Gerstner (ou ondas somadas) e função `GetHeight(x, z, t)` compartilhada entre cliente e servidor.
2. Barco: 4 a 6 pontos de amostragem no casco; cada ponto aplica flutuação só se estiver abaixo da superfície, com amortecimento vertical.
3. Movimento: LinearVelocity para avanço; AlignOrientation para inclinação.
4. Validar no Studio com captura de tela (regra do projeto), não só por código.

## 7. Open Cloud Assets API: Model com bones (skinning)

**Respondido em parte:**

- **Importer (Studio): mantém bones**. A página do Importer diz que `.fbx` e `.gltf` importam "rigs, skinning e animation data", e tem "Rig General" e "Keep Zero Influence Bones". Fonte: https://create.roblox.com/docs/en-us/studio/importer.md [doc]
- **Open Cloud Create Asset (Model)**: aceita `.fbx`/`.gltf`/`.glb` e cria "um `Class.Model` contendo um ou mais `Class.MeshPart`". A página **não diz** se bones e skinning são preservados no upload por API. Fontes: https://create.roblox.com/docs/en-us/cloud/guides/usage-assets.md ; https://create.roblox.com/docs/en-us/reference/cloud/assets/v1.md [doc]
- Os modelos enviados por API são empacotados como **packages**: https://create.roblox.com/docs/en-us/cloud/guides/usage-assets.md [doc]
- **Não confirmado**: se um Model enviado pela API mantém rig e skinning. A documentação só menciona o Importer para rigs. **Teste necessário**: subir um `.fbx` rigado pequeno pela API e conferir no Studio se há `Bone` e `SkinnedMesh`/`MeshPart` com skin.
- Atualização só funciona para `.fbx` (cria nova versão).

## 8. Licenças: Poly Haven e ambientCG

- **Poly Haven**: todos os assets são **CC0** ("no rights reserved", uso comercial permitido, sem atribuição obrigatória). Fonte: https://polyhaven.com/license [doc, lido]
- **ambientCG**: "All assets are released under the Creative Commons CC0 license". Fonte: https://ambientcg.com/ [doc, lido]
- Ressalva: CC0 vale para as texturas. Não vale para marcas ou pessoas fotografadas. Nenhuma das texturas abaixo traz esse caso.

## 9. Texturas CC0 recomendadas (1K)

Download 1K obtido da API oficial. **Nada foi baixado.**

### Poly Haven (API: `https://api.polyhaven.com/files/{id}`; arquivos 1K em JPG)

| Uso no jogo | Asset | Página | Licença | Download 1K (color/diffuse) |
|---|---|---|---|---|
| Pedras de rio | clean_pebbles | https://polyhaven.com/a/clean_pebbles | CC0 | https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/clean_pebbles/clean_pebbles_diff_1k.jpg |
| Areia molhada | damp_beach_sand | https://polyhaven.com/a/damp_beach_sand | CC0 | https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/damp_beach_sand/damp_beach_sand_diff_1k.jpg |
| Lama molhada | brown_mud_02 | https://polyhaven.com/a/brown_mud_02 | CC0 | https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/brown_mud_02/brown_mud_02_diff_1k.jpg |
| Chão de floresta (solo) | forest_ground_05 | https://polyhaven.com/a/forest_ground_05 | CC0 | https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/forest_ground_05/forest_ground_05_diff_1k.jpg |
| Musgo / chão florestal | forest_leaves_02 (categoria "Mossy Ground") | https://polyhaven.com/a/forest_leaves_02 | CC0 | https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/forest_leaves_02/forest_leaves_02_diffuse_1k.jpg |
| Casca 1 (sulcada) | bark_brown_02 | https://polyhaven.com/a/bark_brown_02 | CC0 | https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/bark_brown_02/bark_brown_02_diff_1k.jpg |
| Casca 2 (fissurada, salgueiro) | bark_willow_02 | https://polyhaven.com/a/bark_willow_02 | CC0 | https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/bark_willow_02/bark_willow_02_diff_1k.jpg |
| Casca 3 (lisa/descascando, plátano) | bark_platanus | https://polyhaven.com/a/bark_platanus | CC0 | https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/bark_platanus/bark_platanus_diff_1k.jpg |
| Tábuas de deck (dock) | brown_planks_07 (siding) | https://polyhaven.com/a/brown_planks_07 | CC0 | https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/brown_planks_07/brown_planks_07_diff_1k.jpg |
| Metal pintado gasto | rusty_painted_metal | https://polyhaven.com/a/rusty_painted_metal | CC0 | https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/rusty_painted_metal/rusty_painted_metal_diff_1k.jpg |

Observações:
- Alumínio pintado gasto: não há asset de alumínio exato na lista. `rusty_painted_metal` é o mais próximo.
- Tábuas: `brown_planks_08` e `brown_planks_09` são "Weathered Planks" e podem servir melhor para deck velho. Não foram conferidas em arquivo.
- Para SurfaceAppearance usar `nor_gl` (não `nor_dx`), ver seção 4.5. Os mapas `arm`/`rough` da Poly Haven são ORM e precisam ser separados para o Roblox.

### ambientCG (1K-JPG; download é ZIP)

| Uso no jogo | Asset | Página | Licença | Download 1K |
|---|---|---|---|---|
| Corda | Rope001 | https://ambientcg.com/a/Rope001 | CC0 | https://ambientcg.com/get?file=Rope001_1K-JPG.zip |
| Corda (alternativa) | Rope002 | https://ambientcg.com/a/Rope002 | CC0 | https://ambientcg.com/get?file=Rope002_1K-JPG.zip |
| Musgo | Moss002 | https://ambientcg.com/a/Moss002 | CC0 | https://ambientcg.com/get?file=Moss002_1K-JPG.zip |

- Água normal: **não encontrado** em CC0 nos resultados da busca em ambientCG ("water" trouxe gelo, chão e imperfeições de superfície). Não incluir sem confirmar.
- Download 1K das texturas ambientCG foi obtido de `https://ambientcg.com/api/v2/full_json?id={id}&include=downloadData` (campo `downloadLink`).

Total: 13 texturas (10 Poly Haven + 3 ambientCG). Lista pedida: 10 a 15.

## 10. Pendências

- Confirmar com teste real se o Open Cloud preserva rig e skinning de Model (seção 7).
- Testar o FishSim com Blender 4.0.2 e verificar headless: a página exige 4.2.0.
- Confirmar a resolução máxima de textura (4096 ou 1024) na documentação atual.
- Encontrar uma água normal CC0 (não encontrada).
- Confirmar o rate limit da Open Cloud (100/min na referência; 60/60 s citado em busca).
- Ler as seções de rig e animação de peixe (studio.blender.org/training) — a página lida não as cobre.

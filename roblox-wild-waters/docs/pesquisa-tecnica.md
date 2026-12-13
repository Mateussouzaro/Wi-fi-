# Pesquisa técnica: simulador de pesca realista no Roblox

Status da pesquisa: **parcial**. Os domínios `studio.blender.org`, `extensions.blender.org`, `create.roblox.com`, `polyhaven.com` e `ambientcg.com` não resolveram no ambiente de pesquisa (`getaddrinfo ENOTFOUND`). Por isso, nenhuma página desses domínios foi lida. O conteúdo abaixo vem apenas de trechos de busca (WebSearch) e está marcado como tal. Nada foi inventado: quando a informação não foi encontrada, está escrito explicitamente.

Para completar a pesquisa, é preciso liberar esses domínios nas configurações de rede da sessão e repetir as leituras.

---

## 1. Modelagem do casco (Blender Studio, "Gold: modelling the boat")

- **Não foi possível ler a página** (`studio.blender.org` inacessível).
- Técnicas de blockout, edge flow e detail pass: **não verificadas**.
- Fonte: https://studio.blender.org/blog/gold-modelling-the-boat/

## 2. Modelagem, rigging e animação do peixe (Blender Studio, "Anglerfish")

- **Não foi possível ler a página** (`studio.blender.org` inacessível).
- Workflow de modelagem, rig e animação: **não verificado**.
- Fonte: https://studio.blender.org/training/anglerfish/

## 3. Add-on FishSim (Blender Extensions)

- **Página não lida** (`extensions.blender.org` inacessível). Os dados abaixo vêm de trecho de busca.
- Licença: **GPL-3.0-or-later** (conforme trecho da listagem).
- Compatibilidade declarada no trecho: Blender 4.2 LTS e superiores, versão 4.2.0. **Blender 4.0.2 não está listado.** Não testado.
- Autor: Nerk. Código-fonte: https://github.com/nerk987/FishSim
- Execução headless: **nenhuma informação encontrada**. Não foi possível confirmar.
- Fontes: https://extensions.blender.org/add-ons/fishsim/ ; https://relatedrepos.com/gh/nerk987/FishSim

## 4. Requisitos do Roblox para malhas e Blender

- **Páginas não lidas** (`create.roblox.com` inacessível): `/docs/art/blender`, `/docs/studio/importer`, `/docs/art/modeling/export-requirements`.
- Limites de triângulos, texturas, bones por malha, influências por vértice, escala, orientação, FBX vs glTF e requisitos de SurfaceAppearance/PBR: **não verificados**. Não preencher com valores de memória.
- Ponto de partida para ler depois: https://create.roblox.com/docs/art/blender

## 5. Água realista e efeitos no Roblox

### 5.1 Propriedades de água do Terrain (trecho de busca)

| Propriedade | Faixa / padrão (conforme trecho) | Observação |
|---|---|---|
| `WaterTransparency` | 0 (opaca) a 1 (totalmente transparente); padrão 0.3 | Algumas propriedades só aparecem em playtest |
| `WaterReflectance` | 0 (sem reflexo) a 1 (opaca); padrão 1 | |
| `WaterWaveSize` | 0 (sem ondas) a 1 (ondas grandes) | Fórum pede aumento do limite (sugestão: 10) |
| `WaterWaveSpeed` | 0 (parada) a 100 (turbulenta) | |
| Cor | `WaterColor` (não verificado no trecho) | Confirmar na referência oficial |

- Caveat do trecho: as propriedades de água valem apenas para terreno de **Smooth Terrain**.
- Fontes:
  - https://create.roblox.com/docs/reference/engine/classes/Terrain.md
  - https://create.roblox.com/docs/parts/terrain.md
  - https://devforum.roblox.com/t/new-water-properties/20309
  - https://devforum.roblox.com/t/terrainwaterreflectance-is-live/29398

### 5.2 Esteiras de barco, espuma e ondulações

- Nenhuma técnica verificada foi encontrada nos trechos de busca para esteira, espuma ou ripples em Terrain water.
- Caminhos observados no fórum que merecem leitura direta (não lidos):
  - https://devforum.roblox.com/t/water-animations-waves/260820
  - https://devforum.roblox.com/t/how-do-i-make-my-own-water-animation/519165
  - https://devforum.roblox.com/t/upcoming-underwater-lighting-improvements/865915?page=2
- Caminho de implementação aplicável com base no consenso do fórum (ver seção 6): água customizada (malha com ondas Gerstner) e partículas/decals para espuma, em vez de depender do Terrain.

## 6. Física de barco: flutuação e ondas

Fontes (trechos de busca, não lidas integralmente):

- https://devforum.roblox.com/t/calculating-custom-buoyancy/240104
- https://devforum.roblox.com/t/how-to-simulate-buoyancy-on-a-skinned-mesh-ocean/3791132
- https://devforum.roblox.com/t/roblox-physics-or-custom-forces-for-roblox-terrain-water/675999
- https://devforum.roblox.com/t/how-to-make-a-boat-move-along-the-water/1680041
- https://devforum.roblox.com/t/how-do-i-make-it-so-a-boat-can-float-on-the-water-and-move-with-the-waves/1285286

Pontos extraídos dos trechos:

- **Terrain water não oferece flutuação realista sozinho**: o consenso dos threads é que é preciso água customizada e amostragem de força por casco.
- **Amostragem de altura de onda em vários pontos do casco**: calcular a altura da onda em pontos fixos do casco, obter a orientação e a posição relativas ao centro de massa, e aplicar a força.
- **Flutuação com VectorForce**: um thread descreve oscilação perpétua. A causa relatada: quando o barco encosta em parede, a força de flutuação corrige o movimento para cima de forma excessiva. Sugestão: limitar a força ou amortecer o movimento vertical.
- **Propulsão e direção** (sugestão de resposta, não validada): VectorForce para avanço/ré e Torque para rotação.
- **BodyPosition e BodyGyro** foram sugeridos para posicionar o barco pela altura da onda. São APIs legadas; verificar se a referência atual do Roblox (AlignOrientation, LinearVelocity) é preferível. Não verificado.

## 7. Open Cloud Assets API: Model com ossos (skinning)

- Trecho de busca (https://create.roblox.com/docs/cloud/guides/usage-assets, não lido diretamente):
  - Formatos de Model aceitos: `.fbx`, `.gltf`, `.glb`, `.rbxm`, `.rbxmx`.
  - Endpoint de Create Asset com `x-api-key`; upload como multipart form data.
  - Limite de arquivo: **20 MB** por chamada.
  - Rate limit: **60 requisições a cada 60 s por IP**.
  - Um Model importa como container com um ou mais `MeshPart`.
  - Atualização: o trecho diz que atualmente só é possível atualizar o conteúdo de arquivos `.fbx`, e cada atualização cria uma nova versão.
  - Referência: https://create.roblox.com/docs/reference/cloud/assets/v1
- **Resposta à pergunta: não confirmada.** Nenhum trecho menciona skinned mesh ou ossos via API. Não é possível afirmar que Model com bones funciona pela API, nem que só `Mesh` funciona. Verificar na página do Assets API e no guia do Importer quando liberada.
- Recomendação prática até confirmar: exportar o peixe rigado e testar um upload com um arquivo pequeno antes de depender do fluxo.

## 8. Licenças: Poly Haven e ambientCG

- **Não verificado.** Ambos os domínios não resolveram. Não é possível afirmar que são CC0.
- Verificar antes de usar: https://polyhaven.com/license e https://ambientcg.com/.

---

## Pendências

- Liberar na rede da sessão: `studio.blender.org`, `extensions.blender.org`, `create.roblox.com`, `polyhaven.com`, `ambientcg.com`.
- Depois, reler as páginas das seções 1, 2, 3, 4, 7 e 8 com WebFetch.
- Testar FishSim com Blender 4.0.2 (versão listada é 4.2+): exige checagem no código-fonte.

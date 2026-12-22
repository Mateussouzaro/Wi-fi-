# Materiais do Hotel Blackwood — contrato entre a biblioteca PBR, a arte e o código
Story: FACELESS-SISTEMAS. Definido pela sessão principal em 2026-12-22; completa `design/kit.md`.

- **Biblioteca:** `assets/materiais/materiais.json` (dono: sessão principal; ausente = o código usa material e cor nativos).
  `materiais.<chave>` = `{nome, base, studs, padrao, cor, normal, rugosidade, metal|null, tom}`;
  `decalques.<chave>` = `{onde, largura, altura, cor, normal|null, rugosidade|null}`, `onde` = `parede_alto|parede_meio|parede_baixo|piso|teto|sombra`.
- **`build.py`** grava no arquivo do lugar (script não pode escrever estas texturas): `MaterialService/<nome>` (MaterialVariant, para
  Parts simples e peças provisórias) e `ReplicatedStorage/Materiais/<chave>` (SurfaceAppearance modelo, para as malhas do kit), e gera
  `Shared/Materiais.luau`. O código só clona o SurfaceAppearance; no clone pode mudar `Color` (é assim que cada quarto ganha o seu tom).
- **Malhas do kit:** um objeto por material, `<parte>__<chave do material>`. Parte fixa: `Fixo__mogno`, `Fixo__latao`. Parte móvel com
  vários materiais: `Folha__mogno` + `Folha__latao` (o código agrupa pelo prefixo antes de `__`). `Luz*` e `Tela*` seguem a mesma regra.
  Sem textura embutida; UV na escala certa, repetindo.
- **Decalques:** espalhados por sala de forma determinística (semente = id da sala), densidade em `Config.DECALQUES` por qualidade
  gráfica, sem cobrir portas, telas e interativos, sem repetir lado a lado. `sombra` = faixa suave nos encontros parede-piso e parede-teto.
- **Luz no arquivo do lugar:** `LightingStyle = Realistic (0)`, `PrioritizeLightingQuality = true`, `Technology = Future (4)`.

## Chaves de material
| grupo | chaves |
|---|---|
| paredes | `papel_vinho` `papel_saguao` `papel_quarto` `papel_escritorio` `reboco` `reboco_podre` `azulejo_branco` `azulejo_verde` `bloco_pintado` `tijolo` `concreto` |
| pisos | `carpete_vinho` `carpete_quarto` `taco` `ladrilho_saguao` `ladrilho_banheiro` `lajota` `cimento` `chapa_xadrez` `passadeira` `tapete_saguao` |
| tetos | `teto_gesso` `teto_madeira` `teto_ondulado` |
| peças | `mogno` `madeira_velha` `madeira_pintada` `latao` `ferro` `metal_pintado` `ferrugem` `cromado` `tecido_cortina` `tecido_cama` `couro` `marmore` `porcelana` `vidro_sujo` `papel_velho` `borracha` `plastico_bege` `lona` `folha_seca` |

Acabamento → material (parede de cima / lambri / piso / teto):
| acabamento | em cima | lambri | piso | teto |
|---|---|---|---|---|
| saguao | `papel_saguao` | `mogno` | `ladrilho_saguao` | `teto_madeira` |
| corredor | `papel_vinho` | `mogno` | `carpete_vinho` | `teto_gesso` |
| quarto | `papel_quarto` | `madeira_pintada` | `carpete_quarto` ou `taco` | `teto_gesso` |
| banheiro | `reboco` | `azulejo_branco` | `ladrilho_banheiro` | `teto_gesso` |
| escritorio | `papel_escritorio` | `mogno` | `taco` | `teto_gesso` |
| tecnico | `reboco_podre` | `azulejo_verde` | `lajota` | `concreto` |
| concreto | `bloco_pintado` | `bloco_pintado` | `cimento` | `concreto` |

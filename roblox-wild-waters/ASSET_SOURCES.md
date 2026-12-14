# Wild Waters: origem dos assets

| Asset | Origem | Licença |
|---|---|---|
| Barco jon14 (casco, motor, hélice, acessórios) + texturas | Gerado por `tools/modelagem/barco_param.py` (Blender 4.0, geometria paramétrica + shader procedural assado no Cycles) | Original do projeto |
| Carpa comum + rig + texturas | Gerado por `tools/modelagem/peixe_param.py` | Original do projeto |
| Vegetação do Rio Esmeralda (8 árvores, 7 rochas/falésias, grama, juncos, samambaias, ninféias, tronco caído) | Gerado por `tools/modelagem/vegetacao_param.py` (geometria paramétrica; atlas de folhas/agulhas pintados em `vegetacao_texturas.py`; cor das rochas e do tronco assada no Cycles) | Original do projeto |
| Casca `bark_brown_02` (abeto, tronco caído) | Poly Haven, https://polyhaven.com/a/bark_brown_02 , 1K diff JPG -> `assets/fonte/texturas_cc0/` | CC0 |
| Casca `bark_willow_02` (amieiro) | Poly Haven, https://polyhaven.com/a/bark_willow_02 , 1K diff JPG | CC0 |
| Musgo `Moss002` (topo das rochas e do tronco) | ambientCG, https://ambientcg.com/a/Moss002 , 1K-JPG Color | CC0 |

Bétula: casca pintada por código (a lista CC0 de `docs/pesquisa-tecnica.md` não tem bétula). Céu: o padrão do Roblox + Atmosphere + nuvens do Terrain (sem HDRI).
Até a WILD-FATIA nenhuma textura de terceiros era usada; desde a WILD-AMBIENTE só as três CC0 acima. Imagens do usuário em `design/` (referências) servem só como guia visual; nada foi copiado (o rótulo de marca da referência do pesqueiro não foi reproduzido). Não usamos Hunyuan 3D nem Lupa.

## UI das lojas (WILD-LOJAS) — pack SKILLTEUS V8 dev-supply (dono)
- Free Buttons: Buy, ShopIcon, VIP; Facet Icons (256 px): coin, diamond, star, luck, luck-gold, target, chest-diamonds,
  clock, hammer, cursor-speed, arrows-ring. Licença dev-supply.com/#/license: uso nos próprios jogos; **não redistribuir
  os arquivos**. Só as imagens usadas foram enviadas como Image do dono (ids em `config/ids.json`, chaves `ui_*`/`ic_*`);
  os PNG originais NÃO estão no repositório (cópias temporárias fora do git).

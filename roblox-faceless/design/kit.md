# Kit de peças do Hotel Blackwood — contrato entre arte e código
Story: FACELESS-SISTEMAS. O `build.py` lê as tabelas entre KIT:INICIO e KIT:FIM e gera `src/ReplicatedStorage/Shared/Kit.luau`:
este arquivo é a única fonte das medidas. Peça sem id usa uma provisória do mesmo tamanho. Materiais: `design/materiais.md`.

## 1. Regras que valem para todas as peças
- **Unidade:** 1 unidade do Blender = 1 stud (0,28 m). Personagem: 5 studs de altura. Monstro: 10.
- **Eixos (já no Roblox):** X = largura, Y = altura, Z = profundidade, **frente = −Z**. No Blender: frente = +Y, cima = +Z
  (exportar GLB com Y para cima; Roblox = (x, z, −y) do Blender). O upload gira 180° em Y e o código desfaz, como no jogo anterior.
- **Origem do arquivo (0,0,0) = pivô da peça.** Tipos de pivô usados nas tabelas:
  | pivô | onde fica a origem | a caixa ocupa |
  |---|---|---|
  | `chao` | centro da base, encostada no piso | x ±L/2, y 0..A, z ±P/2 |
  | `modulo` | pé do módulo, no EIXO da parede, centro da largura | x ±L/2, y 0..A, z −P..0 |
  | `vao` | centro do vão, no piso, no eixo da parede | x ±L/2, y 0..A, z ±P/2 |
  | `parede` | centro da face de trás (a que encosta na parede) | x ±L/2, y ±A/2, z −P..0 |
  | `teto` | ponto preso no teto, centro | x ±L/2, y −A..0, z ±P/2 |
  | `piso` | centro da face de CIMA (a que se pisa) | x ±L/2, y −A..0, z ±P/2 |
  | `forro` | centro da face de BAIXO (a que se vê) | x ±L/2, y 0..A, z ±P/2 |
  | `lance` | centro da borda de baixo do lance; sobe para −Z | x ±L/2, y 0..A, z −P..0 |
  | `quina` | cruzamento dos eixos das duas paredes, no piso | x 0..L, y 0..A, z −P..0 (o código gira para o quadrante vazio) |
- **Partes móveis = objetos separados**, com o nome da tabela. A malha fica na posição FECHADA; o eixo está na coluna "partes".
- **Cor na malha:** `<parte>__<material>__RRGGBB` tinge a textura do material com essa cor (multiplica); sem o terceiro pedaço, branca.
- **Tudo que acende é objeto separado com nome começando em `Luz`** (o código troca material e cor). **Telas** começam em `Tela`.
- **Colisão:** não modelar. O código cria caixas invisíveis pela coluna "colisão" (`caixa` = a caixa da tabela, `rampa`, `nenhuma`).
- **Estrago:** `_b` = danificada, `_c` = muito danificada, com a MESMA caixa, pivô e nomes. Sem o arquivo `_b`, o código usa a base.
- **Orçamento:** módulo de parede/porta ≤ 1,5k tris; móvel ≤ 3k; carro, lustre, cabine e gerador ≤ 6k; textura 1024 (pequenos em atlas).
- **Textos** (número do quarto, placas, telas) são do código: deixar a chapa lisa. Nada de marca real nem de placa de outro jogo.
- **Emblema original do hotel:** uma árvore sem folhas cujo tronco é uma chave antiga. Usar no balcão, tapetes, chaveiros e mostrador.
- **Cores:** vinho `#4A1420`, latão `#B08D3E`, papel `#E6D6B0`, madeira `#2E1B12`, azulejo `#5E7A6C`, âmbar da luz `#FFB45E`, lua `#7C9CC4`.

## 2. Grade única
- Malha de **5 studs**; toda parede fica centrada numa linha da malha. Módulos de 10 (padrão) e 5 (acerto).
- Parede = **duas metades de 0,5** costas com costas, uma de cada ambiente: cada sala tem o próprio acabamento e nada aparece atrás.
  O pano fica em z = −0,5; lambri, moldura e rodapé (já embutidos) avançam no máximo até z = −0,75. A cornija de `saguao`,
  `corredor` e `escritorio` vai até z = −1,06, só acima de y = 11 (a colisão não muda).
- **Canto vivo** (convexo) leva uma `quina_*` no quadrante vazio, onde as metades deixam um entalhe de 0,5 × 0,5; canto interno não precisa.
- **Níveis (piso pronto):** subsolo y = −14, térreo y = 0, 1º andar y = 14. Pé-direito 12 (saguão 26 = 12 + faixa de 2 + 12).
- **Vãos**, sempre no centro de um módulo de 10: `porta` 5 × 8,5; `arco` 8 × 10,5; `janela` 5 × 7 com peitoril em y = 2,5; `duto` 5 × 5 no piso.
- Corredor: 10 de eixo a eixo (9 livres). Escadas: 7 de subida em 10 de comprimento por lance.

## 3. Planta (x para leste, z para sul, em studs; medidas de eixo a eixo)
| ambiente | nível | x | z | acabamento |
|---|---|---|---|---|
| Saguão e recepção | térreo | −30..30 | 0..50 | saguao (alto até 26) |
| Mezanino oeste e leste | 1º | −30..−20 e 20..30 | 0..20 | saguao |
| Escritório da gerência | térreo | −55..−30 | 20..45 | escritorio |
| Sala de segurança | térreo | 30..55 | 0..20 | concreto |
| Elevador 1 (quebrado) e 2 | térreo e subsolo | 30..40 | 25..35 e 35..45 | cabine |
| Escada de serviço | térreo→subsolo | −30..0 | −10..0 | concreto |
| Corredor A (longo) | 1º | −30..80 | −10..0 | corredor |
| Corredor B (perna do L) | 1º | 70..80 | −60..−10 | corredor |
| Quartos 101 a 105 (20 × 25) | 1º | −30..70 | −35..−10 | quarto + banheiro 10 × 10 |
| Quartos 106 e 107 (25 × 25) | 1º | 30..80 | 0..25 | quarto + banheiro 15 × 10 |
| Quarto 108 (25 × 25) | 1º | 80..105 | −35..−10 | quarto + banheiro 15 × 10 |
| Escada de emergência | 1º→subsolo | 60..80 | −100..−60 | concreto |
| Corredor técnico (em L) | subsolo | 0..70 e 60..70 | −10..0 e −60..−10 | tecnico |
| Geradores | subsolo | 0..30 | −40..−10 | concreto |
| Porão | subsolo | 30..60 | −40..−10 | concreto |
| Estacionamento | subsolo | 40..120 | 0..60 | concreto |
| Rampa de saída | subsolo→rua | 120..150 | 10..30 | concreto |

## 4. Módulos
<!-- KIT:INICIO -->
### 4.1 Paredes
Acabamentos: `saguao` (lambri alto de madeira escura com painéis, papel adamascado apagado em cima), `corredor` (lambri médio, papel
vinho com o emblema em ouro velho), `quarto` (rodapé alto, papel claro floral desbotado; o código tinge por quarto), `banheiro`
(azulejo branco quebrado até 7, reboco em cima), `escritorio` (lambri e papel verde-musgo), `tecnico` (azulejo verde-água até 8, reboco
manchado, cano fino no alto), `concreto` (bloco pintado e descascado).
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `parede_saguao_10` | 10 × 12 × 0.75 | modulo | — | parede | b c | também a fileira de cima do saguão |
| `parede_saguao_5` | 5 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_saguao_porta` | 10 × 12 × 0.75 | modulo | — | parede | — | vão 5 × 8,5 |
| `parede_saguao_arco` | 10 × 12 × 0.75 | modulo | — | parede | — | vão 8 × 10,5 |
| `parede_saguao_janela` | 10 × 12 × 0.75 | modulo | — | parede | b | vão 5 × 7, peitoril 2,5 |
| `friso_saguao_10` | 10 × 2 × 0.9 | modulo | — | parede | — | faixa entre as duas fileiras, com emblema |
| `friso_saguao_5` | 5 × 2 × 0.9 | modulo | — | parede | — | |
| `parede_corredor_10` | 10 × 12 × 0.75 | modulo | — | parede | b c | |
| `parede_corredor_5` | 5 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_corredor_porta` | 10 × 12 × 0.75 | modulo | — | parede | b | |
| `parede_corredor_arco` | 10 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_corredor_janela` | 10 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_quarto_10` | 10 × 12 × 0.75 | modulo | — | parede | b c | |
| `parede_quarto_5` | 5 × 12 × 0.75 | modulo | — | parede | b | |
| `parede_quarto_porta` | 10 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_quarto_janela` | 10 × 12 × 0.75 | modulo | — | parede | b | |
| `parede_banheiro_10` | 10 × 12 × 0.75 | modulo | — | parede | b | |
| `parede_banheiro_5` | 5 × 12 × 0.75 | modulo | — | parede | b | |
| `parede_banheiro_porta` | 10 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_escritorio_10` | 10 × 12 × 0.75 | modulo | — | parede | b | |
| `parede_escritorio_5` | 5 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_escritorio_porta` | 10 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_escritorio_janela` | 10 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_tecnico_10` | 10 × 12 × 0.75 | modulo | — | parede | b c | |
| `parede_tecnico_5` | 5 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_tecnico_porta` | 10 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_tecnico_arco` | 10 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_tecnico_duto` | 10 × 12 × 0.75 | modulo | — | parede | — | vão 5 × 5 no piso para `duto_grade` |
| `parede_concreto_10` | 10 × 12 × 0.75 | modulo | — | parede | b c | |
| `parede_concreto_5` | 5 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_concreto_porta` | 10 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_concreto_arco` | 10 × 12 × 0.75 | modulo | — | parede | — | |
| `parede_concreto_duto` | 10 × 12 × 0.75 | modulo | — | parede | — | vão 5 × 5 no piso para `duto_grade` |
| `friso_concreto_10` | 10 × 2 × 0.75 | modulo | — | parede | — | emenda entre andares nas escadas |
| `friso_concreto_5` | 5 × 2 × 0.75 | modulo | — | parede | — | |
| `quina_saguao` | 1.1 × 12 × 1.1 | quina | — | nenhuma | — | canto vivo: junta de duas metades de parede |
| `quina_corredor` | 1.1 × 12 × 1.1 | quina | — | nenhuma | — |  |
| `quina_quarto` | 1.1 × 12 × 1.1 | quina | — | nenhuma | — |  |
| `quina_banheiro` | 1.1 × 12 × 1.1 | quina | — | nenhuma | — |  |
| `quina_escritorio` | 1.1 × 12 × 1.1 | quina | — | nenhuma | — |  |
| `quina_tecnico` | 1.1 × 12 × 1.1 | quina | — | nenhuma | — |  |
| `quina_concreto` | 1.1 × 12 × 1.1 | quina | — | nenhuma | — |  |
| `rodape_solto_10` | 10 × 0.8 × 0.3 | modulo | — | nenhuma | b | rodapé avulso para fechar cantos e entulho |

### 4.2 Pisos e tetos
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `piso_saguao_10` | 10 × 0.5 × 10 | piso | — | nenhuma | b | ladrilho preto e marfim em losango, borda gasta |
| `piso_saguao_5` | 5 × 0.5 × 5 | piso | — | nenhuma | — | |
| `piso_madeira_10` | 10 × 0.5 × 10 | piso | — | nenhuma | b | taco em espinha |
| `piso_madeira_5` | 5 × 0.5 × 5 | piso | — | nenhuma | b | |
| `piso_carpete_10` | 10 × 0.5 × 10 | piso | — | nenhuma | b | carpete vinho com folhas e chaves em ouro velho (nunca hexágonos) |
| `piso_carpete_5` | 5 × 0.5 × 5 | piso | — | nenhuma | — | |
| `piso_banheiro_10` | 10 × 0.5 × 10 | piso | — | nenhuma | b | ladrilho pequeno |
| `piso_banheiro_5` | 5 × 0.5 × 5 | piso | — | nenhuma | — | |
| `piso_tecnico_10` | 10 × 0.5 × 10 | piso | — | nenhuma | b | lajota encardida |
| `piso_tecnico_5` | 5 × 0.5 × 5 | piso | — | nenhuma | — | |
| `piso_concreto_10` | 10 × 0.5 × 10 | piso | — | nenhuma | b | cimento com mancha de óleo |
| `piso_concreto_5` | 5 × 0.5 × 5 | piso | — | nenhuma | — | |
| `teto_saguao_10` | 10 × 0.5 × 10 | forro | — | nenhuma | b | caixotões de madeira |
| `teto_gesso_10` | 10 × 0.5 × 10 | forro | — | nenhuma | b c | gesso manchado; `_c` com buraco e ripas |
| `teto_gesso_5` | 5 × 0.5 × 5 | forro | — | nenhuma | b | |
| `teto_concreto_10` | 10 × 0.5 × 10 | forro | — | nenhuma | b | laje com vigota |
| `teto_concreto_5` | 5 × 0.5 × 5 | forro | — | nenhuma | — | |
| `tapete_corredor_10` | 5 × 0.1 × 10 | chao | — | nenhuma | b | passadeira; emenda no eixo Z |
| `tapete_saguao` | 18 × 0.1 × 14 | chao | — | nenhuma | — | medalhão com o emblema |

### 4.3 Portas, janelas, colunas e escadas
Porta: dobradiça no eixo vertical x = +2.35, z = 0 (à esquerda de quem olha a frente); abre para +Z até 100°. Folha fechada
4,7 × 8,3 × 0,3 com centro em (0, 4,2, 0). O batente cobre a emenda das duas metades da parede.
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `porta_quarto` | 6 × 9 × 1.4 | vao | Batente, Folha | porta | b | almofadada, maçaneta e chapa oval de latão lisa a y = 6,2 na frente |
| `porta_banheiro` | 6 × 9 × 1.4 | vao | Batente, Folha | porta | — | pintada de creme, descascada |
| `porta_servico` | 6 × 9 × 1.4 | vao | Batente, Folha | porta | b | madeira lisa com chapa de metal embaixo |
| `porta_seguranca` | 6 × 9 × 1.4 | vao | Batente, Folha, LuzTranca | porta | — | aço, visor estreito aramado; LuzTranca ao lado da maçaneta |
| `porta_corta_fogo` | 6 × 9 × 1.4 | vao | Batente, Folha | porta | c | aço vermelho-escuro, barra antipânico; `_c` arrombada |
| `porta_principal` | 8 × 10.5 × 1.2 | vao | FolhaE, FolhaD | caixa | — | cabe no arco; duas folhas com vidro fosco, corrente e cadeado |
| `janela` | 5 × 7 × 0.6 | vao | LuzVidro | caixa | b | origem no peitoril (y = 2,5); LuzVidro = vidro com luar |
| `cortina` | 7.5 × 9.5 × 0.8 | parede | PanoE, PanoD | nenhuma | b | varão de latão, forro rasgado |
| `coluna_saguao` | 3 × 26 × 3 | chao | — | caixa | — | base e capitel de madeira, fuste de mármore falso |
| `coluna_concreto` | 2.5 × 12 × 2.5 | chao | — | caixa | b | faixa amarela gasta até y = 4 |
| `escada_nobre` | 10 × 7 × 10 | lance | — | rampa | — | 14 degraus de 0,5; passadeira vinho com varetas de latão; fechada dos lados (almofada triangular) e atrás |
| `painel_patamar` | 10 × 7 × 0.5 | modulo | — | nenhuma | — | frente almofadada do patamar da escadaria; origem no plano do bloco |
| `pilar_patamar` | 1.7 × 12 × 1.7 | chao | — | caixa | — | quina do patamar, do piso ao mezanino |
| `pendente` | 1.2 × 3.3 × 1.2 | chao | — | nenhuma | — | canto do mezanino: cubo que recebe os dois frisos e pinha para baixo |
| `escada_concreto` | 10 × 7 × 10 | lance | — | rampa | — | 14 degraus com quina de metal |
| `balaustrada_10` | 10 × 3.6 × 0.6 | chao | — | guarda | b | balaústres torneados, corrimão largo |
| `balaustrada_lance` | 0.6 × 10.6 × 10 | lance | — | guarda | — | a mesma, inclinada (sobe 7 em 10) |
| `pilar_balaustrada` | 1.2 × 5 × 1.2 | chao | — | caixa | — | pilar de canto com pinha |
| `corrimao_lance` | 0.4 × 10 × 10 | lance | — | nenhuma | — | cano de metal das escadas de concreto |

### 4.4 Recepção e elevadores
A cabine é igual no térreo e no subsolo: no térreo abre a frente (−Z), no subsolo abre a de trás (+Z).
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `balcao_recepcao` | 20 × 4.2 × 3.4 | chao | Gaveta | caixa | — | frente para o hóspede; Gaveta do lado de dentro (+Z), x = 5, desliza 1,2 em +Z |
| `painel_chaves` | 8 × 6 × 0.8 | parede | — | nenhuma | — | escaninhos com ganchos e chaves |
| `sino_recepcao` | 0.8 × 0.6 × 0.8 | chao | — | nenhuma | — | campainha de balcão |
| `placa_latao` | 6 × 1.4 × 0.2 | parede | — | nenhuma | — | chapa lisa com moldura; o código escreve |
| `elevador_moldura` | 10 × 12 × 1.6 | vao | Ponteiro | moldura | — | cabe no arco; passagem 6 × 9; Ponteiro gira em Z com centro (0, 10.3, −0.75) |
| `elevador_cabine` | 8 × 10.5 × 8 | chao | GradeFrente, GradeTras, LuzTeto, Painel | cabine | b | piso interno em y = 0; grades sanfonadas recolhem para +X; Painel na parede −X |
| `elevador_teclado` | 1.4 × 2.2 × 0.4 | parede | LuzVisor | nenhuma | — | teclado de latão 3 × 4 com visor |

### 4.5 Quarto e banheiro
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `cama_casal` | 7 × 5.5 × 9 | chao | — | cama | b | cabeceira em +Z; **vão livre de 2,3 embaixo** aberto nos dois lados e no pé |
| `cama_solteiro` | 4.4 × 5 × 8.5 | chao | — | cama | b | mesmo vão de 2,3 |
| `guarda_roupa` | 5 × 9 × 3 | chao | Corpo, PortaE, PortaD | armario | b | oco (4,4 × 8 × 2,4 livres); fresta de 0,25 entre as portas; dobradiças em x = ±2.3, z = −1.4; abrem para −Z |
| `criado_mudo` | 2.4 × 2.6 × 2 | chao | Gaveta | caixa | — | Gaveta desliza 1,2 em −Z |
| `comoda` | 5 × 4 × 2.2 | chao | Gaveta | caixa | b | |
| `abajur` | 1.4 × 2.4 × 1.4 | chao | LuzCupula | nenhuma | — | |
| `tv_antiga` | 3.2 × 2.8 × 2.6 | chao | Tela | nenhuma | — | tubo, antena |
| `telefone` | 1.3 × 0.9 × 1.3 | chao | Fone | nenhuma | — | disco |
| `poltrona` | 3.8 × 3.8 × 3.6 | chao | — | caixa | b | |
| `cadeira` | 2 × 4 × 2 | chao | — | caixa | b | `_b` caída não muda a caixa: o código gira |
| `mesa_redonda` | 3.6 × 3 × 3.6 | chao | — | caixa | — | |
| `malas` | 3 × 2.6 × 2 | chao | — | caixa | — | duas malas empilhadas |
| `quadro_a` | 3 × 4 × 0.25 | parede | Tela | nenhuma | — | moldura dourada; retrato com o rosto riscado |
| `quadro_b` | 4.5 × 3 × 0.25 | parede | Tela | nenhuma | — | paisagem do hotel |
| `espelho` | 3 × 4.6 × 0.3 | parede | Tela | nenhuma | b | vidro separado |
| `pia` | 3 × 3.2 × 2.2 | chao | — | caixa | b | encosta em +Z |
| `vaso_sanitario` | 2 × 3.6 × 3 | chao | — | caixa | — | encosta em +Z |
| `banheira` | 4 × 2.6 × 7.5 | chao | — | caixa | b | pés de garra |
| `cortina_box` | 0.3 × 7.5 × 7.5 | chao | — | nenhuma | — | cortina manchada ao lado da banheira |
| `brinquedos` | 3 × 1.2 × 3 | chao | — | nenhuma | — | cavalinho, blocos e boneca de pano |
| `maquina_escrever` | 1.8 × 1 × 1.6 | chao | — | nenhuma | — | |
| `mural_jornais` | 8 × 5 × 0.2 | parede | — | nenhuma | — | recortes e barbante (texto ilegível) |
| `lencol_espelho` | 3.4 × 5 × 0.5 | parede | — | nenhuma | — | espelho coberto com lençol |
| `planta_morta` | 2.4 × 5 × 2.4 | chao | — | caixa | — | vaso com planta seca |

### 4.6 Luzes
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `arandela` | 1.8 × 2.6 × 1.4 | parede | LuzCupula | nenhuma | b | braço de latão, cúpula de vidro leitoso |
| `lustre` | 12 × 9 × 12 | teto | LuzVelas | nenhuma | — | aro de latão com 12 velas elétricas |
| `luminaria_teto` | 2.4 × 1.6 × 2.4 | teto | LuzVidro | nenhuma | b | globo do corredor e dos quartos |
| `lampada_tubular` | 5 × 0.6 × 1 | teto | LuzTubo | nenhuma | b | fluorescente do subsolo |
| `luz_emergencia` | 1.4 × 0.9 × 0.6 | parede | LuzVidro | nenhuma | — | bloco com duas lentes |
| `placa_saida` | 3 × 1.2 × 0.3 | parede | LuzVidro | nenhuma | — | |

### 4.7 Escritório e segurança
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `mesa_escritorio` | 7 × 3.2 × 3.6 | chao | Gaveta | caixa | — | o lado de sentar é +Z; Gaveta desliza 1,2 em +Z |
| `cadeira_escritorio` | 2.6 × 4.4 × 2.6 | chao | — | caixa | — | |
| `estante` | 6 × 9 × 1.8 | chao | — | caixa | b | livros e pastas |
| `arquivo` | 2 × 5.4 × 2.6 | chao | Gaveta | caixa | b | aço; Gaveta = a de cima, desliza 1,8 em −Z |
| `cofre` | 2.6 × 3 × 2.6 | chao | Porta | caixa | — | |
| `relogio_carrilhao` | 2.6 × 9 × 1.8 | chao | Pendulo | caixa | — | Pendulo gira em Z com centro (0, 6.4, −0.4) |
| `mesa_seguranca` | 10 × 3.6 × 3.6 | chao | LuzPainel | caixa | — | painel inclinado; o lado de sentar é −Z |
| `monitores` | 10 × 5 × 2.2 | parede | Tela1, Tela2, Tela3, Tela4, Tela5, Tela6 | nenhuma | — | 3 × 2 tubos de imagem com suporte |
| `gravador_fita` | 2.4 × 0.9 × 1.8 | chao | LuzPainel | nenhuma | — | videocassete |
| `armario_metal` | 3.6 × 8.4 × 2.8 | chao | Corpo, Porta | armario | b | oco (3,2 × 7,6 × 2,4); fresta vertical de 0,25; dobradiça x = +1.7, z = −1.3 |
| `caixa_fusiveis` | 3 × 4 × 0.9 | parede | Tampa, LuzEstado | nenhuma | — | soquetes em x = −0.8, 0, 0.8, y = 0, z = −0.5; Tampa com dobradiça x = +1.45, z = −0.85 |

### 4.8 Subsolo
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `gerador` | 10 × 6.4 × 5 | chao | Alavanca, Ventoinha, LuzPainel | caixa | — | painel e Alavanca na frente em (3.4, 3.4, −2.5); Alavanca gira em X; Ventoinha gira em X em (−4.6, 3, 0) |
| `tanque` | 5 × 5.4 × 8 | chao | — | caixa | b | cilindro deitado sobre berço |
| `tubos_10` | 10 × 1.6 × 1.6 | teto | — | nenhuma | b | três canos com abraçadeira, ao longo de X |
| `tubos_curva_d` | 2.6 × 1.6 × 1.6 | teto | — | nenhuma | — | ponta +X da linha: os canos dobram e somem no forro (Planta põe sozinha em toda ponta solta) |
| `tubos_curva_e` | 2.6 × 1.6 × 1.6 | teto | — | nenhuma | — | a mesma para a ponta −X |
| `tubo_vertical` | 1.4 × 12 × 1.4 | chao | — | caixa | — | registro com volante |
| `quadro_eletrico` | 4 × 6 × 1 | parede | LuzPainel | nenhuma | — | |
| `prateleira_metal` | 8 × 8 × 2.4 | chao | — | caixa | b | caixas, latas, lençóis |
| `caixas` | 4 × 4.4 × 4 | chao | — | caixa | b | papelão e madeira |
| `caldeira` | 7 × 10 × 7 | chao | LuzBoca | caixa | — | porão |
| `carrinho_lavanderia` | 5 × 4.4 × 3.4 | chao | — | caixa | — | saco de lona com lençóis |
| `carro_a` | 7 × 5.4 × 16 | chao | LuzFarol | caixa | b | sedã dos anos 80 sem marca, pneus vazios |
| `carro_b` | 7.4 × 7.6 × 17 | chao | LuzFarol | caixa | — | furgão do hotel com o emblema |
| `guarita` | 8 × 9 × 8 | chao | — | guarita | — | cabine de vigia; porta aberta (3,6 × 8) na frente |
| `alavanca_portao` | 2 × 4.6 × 1.4 | chao | Haste, LuzEstado | caixa | — | Haste gira em X com centro (0, 2.6, 0) |
| `poste_rua` | 8.7 × 15.8 × 2.2 | chao | LuzVidro | nenhuma | — | poste antigo da rua; lanterna em x +3,24 e z 11,8 (colisão à parte) |
| `arvore_morta` | 12 × 18 × 12 | chao | — | nenhuma | b | árvore seca (só o lado de fora) |
| `muro_rua_10` | 10 × 8.2 × 3.2 | chao | — | nenhuma | — | muro com pilar em −x e grade de lanças |
| `letreiro_rua` | 13.4 × 13.8 × 1.8 | chao | LuzNeon, LuzVagas | nenhuma | — | BLACKWOOD em néon; LuzVagas recebe o texto HÁ VAGAS |
| `portao_garagem` | 20 × 11 × 1 | vao | Folha | porta | — | Folha de enrolar sobe 10; trilhos fixos |
| `cancela` | 1.4 × 4 × 12 | chao | — | cancela | b | cancela quebrada; só o gabinete segura (pelo braço se passa) |
| `barril` | 2.4 × 3.4 × 2.4 | chao | — | caixa | — | |
| `cone` | 1.4 × 2 × 1.4 | chao | — | nenhuma | — | |

### 4.9 Itens de mão e detalhes
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `lanterna` | 0.55 × 0.55 × 2 | chao | LuzLente | nenhuma | — | lente em −Z; também na mão do jogador |
| `megafone` | 1.5 × 1.9 × 2.5 | chao | LuzLed | nenhuma | — | megafone de emergência dos anos 90; boca em −Z; na mão esquerda de cada jogador |
| `megafone_vip` | 1.5 × 1.9 × 2.5 | chao | LuzLed | nenhuma | — | o mesmo megafone em latão e laca vinho, de quem tem o VIP |
| `lanterna_especial` | 0.8 × 0.8 × 2.6 | chao | LuzLente | nenhuma | — | lanterna de busca da loja; punho no mesmo lugar da `lanterna`; lente em −Z |
| `radar` | 1.5 × 2.85 × 0.8 | chao | LuzVisor | nenhuma | — | detector do vigia; o que acende no tubo é verde; vitrine do balcão |
| `tenis` | 1.6 × 0.8 × 1.7 | chao | — | nenhuma | — | par de tênis de corrida sem marca; vitrine do balcão |
| `relogio_bolso` | 1.1 × 1.7 × 0.7 | chao | — | nenhuma | — | relógio de bolso no suporte; vitrine do balcão |
| `sais` | 0.55 × 1.1 × 0.55 | chao | — | nenhuma | — | vidro de sais de cheiro; vitrine do balcão |
| `chave_honra` | 2.1 × 0.6 × 1.5 | chao | — | nenhuma | — | chave dourada na almofada; vitrine do balcão |
| `bandeja_achados` | 3.3 × 0.2 × 1.3 | chao | — | nenhuma | — | tabuleiro do balcão "Achados e perdidos" (a placa fica na frente do balcão) |
| `bateria` | 0.6 × 0.9 × 0.6 | chao | — | nenhuma | — | |
| `chave` | 0.6 × 0.15 × 1.6 | chao | — | nenhuma | — | deitada, com chaveiro do emblema |
| `fusivel` | 0.5 × 1.5 × 0.5 | chao | — | nenhuma | — | cerâmica com pontas de cobre |
| `fita_video` | 1.6 × 0.35 × 1 | chao | — | nenhuma | — | |
| `documento` | 1.3 × 0.06 × 1.7 | chao | — | nenhuma | — | folha timbrada com o emblema |
| `extintor` | 1 × 2.8 × 1 | parede | — | nenhuma | — | |
| `carrinho_malas` | 3.6 × 7 × 5.6 | chao | — | caixa | — | arco de latão com malas |
| `caixa_musica` | 1.4 × 1 × 1 | chao | Tampa | nenhuma | — | caixinha de música com manivela; Tampa abre em X |
| `vela` | 0.6 × 1.2 × 0.6 | chao | LuzChama | nenhuma | — | |
| `entulho` | 6 × 1.6 × 5 | chao | — | nenhuma | — | reboco, ripas e papel |
| `jornais` | 3 × 0.1 × 3 | chao | — | nenhuma | — | folhas espalhadas |
| `poca` | 6 × 0.05 × 6 | chao | — | nenhuma | — | poça d'água |

### 4.10 Restaurante (parede `saguao`, piso `piso_madeira_10`, teto `teto_saguao_10`)
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `mesa_jantar` | 5.8 × 4 × 5.8 | chao | — | caixa | b | redonda, toalha comprida, louça posta; `_b` = remexida |
| `cadeira_jantar` | 2 × 4.7 × 2.6 | chao | — | caixa | b | senta virada para −Z; a 3,5 do centro da mesa |
| `mesa_banquete` | 15.8 × 5.5 × 5 | chao | Tampa | caixa | — | bufê com a refeição de doze pessoas intacta; Tampa = cloche do meio, sobe 1,2 |
| `aparador` | 8 × 4.6 × 2.5 | chao | — | caixa | — | encosta na parede (+Z) |
| `piano` | 6 × 6.5 × 7.8 | chao | — | caixa | — | cauda aberta; teclado em −Z |
| `banco_piano` | 3.3 × 2.1 × 1.5 | chao | — | caixa | — |  |
| `carrinho_servico` | 3.5 × 3.9 × 1.8 | chao | — | caixa | — | prata, xícaras e guardanapos |
| `porta_cozinha` | 6 × 9 × 1.4 | vao | Batente, Folha | porta | — | vaivém de restaurante com visor redondo; dobradiça x = +2.37, z = 0; abre para os dois lados |
| `passa_prato` | 6.2 × 7.6 × 2.1 | vao | — | caixa | — | balcão de passar pratos no vão `janela`; origem no peitoril (y = 2,5); pode ficar aberto para ver a cozinha |
| `lustre_jantar` | 7.3 × 3.3 × 7.2 | teto | LuzVelas | nenhuma | — | lustre baixo para pé-direito 12: oito tulipas de vidro |

### 4.11 Cozinha (parede `tecnico`, piso `piso_tecnico_10`, teto `teto_concreto_10`)
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `fogao_industrial` | 8.2 × 5 × 4.2 | chao | — | caixa | — | seis bocas e dois fornos |
| `coifa` | 9.2 × 3.5 × 4.8 | teto | — | nenhuma | — | sobre o fogão |
| `bancada_inox` | 8 × 4 × 3 | chao | — | caixa | — | tem espelho em +Z: para ilha, duas de costas |
| `pia_industrial` | 8 × 5.9 × 3.2 | chao | — | caixa | — | duas cubas |
| `panelas_teto` | 7.8 × 3.7 × 3 | teto | — | nenhuma | — | varal de panelas; balançam e batem (som) |
| `geladeira_industrial` | 5 × 8.6 × 4.2 | chao | Corpo, Porta | armario | — | esconderijo oco (4,4 × 6,9 × 2,9); fresta de 0,25 do lado do trinco; dobradiça x = +2.36, z = −1.6 |
| `prateleira_louca` | 6 × 7.7 × 1.8 | chao | — | caixa | — | pratos, xícaras e copos |
| `monta_carga` | 4.6 × 8.4 × 3.9 | chao | Folha, LuzEstado | caixa | — | elevador de pratos; Folha sobe 3,4 |

### 4.12 Lavanderia (parede `tecnico`, piso `piso_tecnico_10`, teto `teto_concreto_10`)
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `lavadora_industrial` | 5.4 × 7.8 × 5 | chao | Porta, LuzPainel | caixa | b | Porta com dobradiça x = +1.75, z = −2.06; `_b` = lençol preso na porta |
| `secadora` | 4.8 × 12 × 4.8 | chao | PortaA, PortaB, LuzPainel | caixa | — | duas em torre; duto até o teto; dobradiças x = +1.57, z = −1.96 |
| `calandra` | 10.2 × 5.1 × 4.3 | chao | LuzPainel | caixa | — | rolos de passar lençol; entrada em −Z |
| `varal_lencois` | 10 × 9.8 × 0.9 | teto | Pano1, Pano2, Pano3 | nenhuma | b | tapa a visão, não segura ninguém; os panos balançam em X em torno de y = −0.62 |
| `tanque_lavar` | 7 × 5 × 3.2 | chao | — | caixa | — | dois tanques de cimento |
| `pilha_lencois` | 3.9 × 3.1 × 2.9 | chao | — | caixa | — |  |
| `calha_saida` | 3.8 × 12 × 4 | chao | — | caixa | — | fim da calha da roupa suja; costas em +Z |
| `calha_porta` | 2.9 × 3.1 × 0.5 | parede | Folha | nenhuma | — | portinhola da calha nos corredores; Folha bascula em X, dobradiça y = −1.16; chapa lisa para o texto |

### 4.13 Laboratório (parede `banheiro`, piso `piso_tecnico_10`, teto `teto_concreto_10`)
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `prateleira_rostos` | 8 × 9 × 1.8 | chao | — | caixa | — | moldes de gesso dos doze hóspedes, o rosto vai sumindo do 1º ao 12º; o 13º suporte está vazio; plaquinhas lisas |
| `mascara_gesso` | 1.1 × 1.8 × 0.9 | chao | — | nenhuma | — | molde solto (o do 1º hóspede), dá para pegar |
| `mesa_exame` | 4.5 × 5 × 8.2 | chao | — | cama | — | vão livre de 2,3 embaixo; aro de prender a cabeça em +Z; lençol caído em −X |
| `luz_cirurgica` | 6.3 × 4.7 × 5 | teto | LuzVidro | nenhuma | — | foco de sete lentes |
| `bancada_lab` | 9.3 × 6.1 × 3.4 | chao | Gaveta | caixa | — | microscópio, frascos, caderno; Gaveta desliza 1,2 em −Z |
| `tanque_vidro` | 5 × 11.2 × 5 | chao | LuzAgua | caixa | b | uniforme de mensageiro boiando vazio; `_b` = vidro quebrado, vazio, a lâmpada pisca |
| `camera_retrato` | 2.6 × 6.3 × 4.1 | chao | — | caixa | — | máquina de fole apontada para −Z |
| `cadeira_retrato` | 3.1 × 6 × 4.4 | chao | — | caixa | — | apoio de ferro que segurava a cabeça |

### 4.14 Dutos e passagens secretas
Dutos: 5 × 5 por fora, 4,5 livres, piso de dentro em y = 0,25; só as faces de dentro existem. O código põe a colisão pelo traçado de `RESERVAS.DUTOS`.
| chave | caixa (x × y × z) | pivô | partes móveis | colisão | estrago | nota |
|---|---|---|---|---|---|---|
| `duto_reto` | 5 × 5 × 5 | chao | — | nenhuma | — | ao longo de Z |
| `duto_fresta` | 5 × 5 × 5 | chao | LuzFresta | nenhuma | — | reto com a chapa de +X rasgada e luz vazando |
| `duto_curva` | 5 × 5 × 5 | chao | — | nenhuma | — | aberta em −Z e +X |
| `duto_t` | 5 × 5 × 5 | chao | — | nenhuma | — | reto em Z com ramal em +X |
| `duto_rampa` | 5 × 7.8 × 5 | chao | — | nenhuma | — | desce 2,8 em 5 (29°): piso em y 2,8 em +Z e em y 0 em −Z |
| `duto_grade` | 6 × 5.4 × 5 | vao | Grade | nenhuma | — | boca no vão `duto`: flange na parede e 2,5 de duto para +Z; Grade com dobradiça x = +2.2, z = −0.58 |
| `armario_boca` | 7 × 9.4 × 9.8 | chao | — | nenhuma | — | armário atrás das portas de MANUTENÇÃO, com a parede arrombada e o túnel dele; em relação ao vão da porta: `CFrame.new(0, 0, 5.4)`; livre para a folha até x 3,2 e z 4,65 |
| `parede_quarto_passagem` | 10 × 12 × 0.75 | modulo | Painel | parede | — | lado do 106: vão 4,4 × 7,5 no centro; Painel (papel, rodapé e mural) recua 0,36 em +Z e corre 4,5 em X por dentro da parede |
| `parede_quarto_rasgada` | 10 × 12 × 0.75 | modulo | — | parede | — | lado do 107: o mesmo vão, papel rasgado e ripas quebradas |
| `guarda_roupa_fundo` | 5 × 9 × 3.5 | chao | Corpo, PortaE, PortaD, Fundo | armario | — | guarda-roupa do porão; costas do Corpo em z = +1.5; Fundo (4,4 × 7,3) abre para o laboratório, dobradiça x = −2.2, z = +1.45 |
| `uni_mensageiro` | 3.7 × 5.5 × 1.6 | chao | Head, LeftFoot, LeftHand, LeftLowerArm, LeftLowerLeg, LeftUpperArm, LeftUpperLeg, LowerTorso, RightFoot, RightHand, RightLowerArm, RightLowerLeg, RightUpperArm, RightUpperLeg, UpperTorso | nenhuma | — | casca de cada membro R15: jaqueta curta vinho com alamares dourados, luvas brancas, calça escura com listra e chapéu redondo; vestida por Shared/Uniformes, nunca posta no hotel |
| `uni_governanta` | 3.7 × 5.4 × 1.6 | chao | Head, LeftFoot, LeftHand, LeftLowerArm, LeftLowerLeg, LeftUpperArm, LeftUpperLeg, LowerTorso, RightFoot, RightHand, RightLowerArm, RightLowerLeg, RightUpperArm, RightUpperLeg, UpperTorso | nenhuma | — | o mesmo: vestido verde-carvão com avental de renda, laço nas costas, molho de chaves e tiara de babado |
| `uni_zelador` | 3.7 × 5.4 × 1.6 | chao | Head, LeftFoot, LeftHand, LeftLowerArm, LeftLowerLeg, LeftUpperArm, LeftUpperLeg, LowerTorso, RightFoot, RightHand, RightLowerArm, RightLowerLeg, RightUpperArm, RightUpperLeg, UpperTorso | nenhuma | — | o mesmo: macacão azul com zíper e etiqueta, HOTEL BLACKWOOD nas costas, cinto de ferramentas, luvas de couro, botas e boné |
| `uni_gerente` | 3.7 × 4.1 × 1.6 | chao | LeftFoot, LeftHand, LeftLowerArm, LeftLowerLeg, LeftUpperArm, LeftUpperLeg, LowerTorso, RightFoot, RightHand, RightLowerArm, RightLowerLeg, RightUpperArm, RightUpperLeg, UpperTorso | nenhuma | — | o mesmo: camisa marfim, colete verde adamascado com corrente de relógio, gravata-borboleta vinho e calça risca de giz |
| `uni_honra` | 3.7 × 4.1 × 1.6 | chao | LeftFoot, LeftHand, LeftLowerArm, LeftLowerLeg, LeftUpperArm, LeftUpperLeg, LowerTorso, RightFoot, RightHand, RightLowerArm, RightLowerLeg, RightUpperArm, RightUpperLeg, UpperTorso | nenhuma | — | o mesmo, do VIP: roupão de veludo esmeralda com lapela dourada matelassê, faixa vinho com borlas, lenço e medalha de chave |
<!-- KIT:FIM -->

## 5. Ordem de modelagem sugerida (o que mais aparece primeiro)
1. `parede_corredor_*`, `porta_quarto`, `arandela`, `tapete_corredor_10`, `teto_gesso_10`, `piso_carpete_10`.
2. `parede_saguao_*`, `friso_saguao_10`, `escada_nobre`, `balaustrada_*`, `coluna_saguao`, `lustre`, `balcao_recepcao`, `painel_chaves`.
3. `elevador_cabine`, `elevador_moldura`, `guarda_roupa`, `cama_casal`, `criado_mudo`, `parede_quarto_*`, `janela`, `cortina`.
4. `gerador`, `parede_tecnico_*`, `parede_concreto_*`, `monitores`, `mesa_seguranca`, `caixa_fusiveis`, `portao_garagem`, `carro_a`.
5. O restante, em qualquer ordem.

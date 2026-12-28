# LAST BUS: FUJA DO TORNADO — contexto do projeto

Jogo cooperativo original (1 a 12 jogadores, pt-BR). Pedido completo do dono: `design/pedido.md` (cópia do prompt dele).
Universo **10781707792** / lugar **111847059153946** (era o Roube um Carro, que continua salvo em `roblox-roube-um-carro/`).

## Regras do dono (valem sempre)
- **Não publicar e não comprar nada.** Só envio `Saved` (não aparece para jogadores) para testar no servidor do Roblox. Publicar só com o sim dele.
- Não mexer no FACELESS (nem pasta, nem universo 10780697961). Não tocar em nenhum outro universo.
- Entregar `.rbxlx` editável. Trabalhar por etapas sem tirar o que já funciona. Mandar fotos quando ficar pronto.
- Nada de marcas reais, cruz vermelha, álcool, cigarro, aposta, sangue. Só recursos próprios ou CC0 (`assets/LICENCAS.md`).

## Etapas
1. **km 0–10 completo** (rodoviária, posto, mercado, oficina, ponto de resgate, abrigo provisório) — em andamento.
2. km 10–100: mais 7 regiões, sobreviventes, melhorias do ônibus, missões, finais.

## Decisões
- 1 km do jogo = `Config.KM` = 400 studs. 1 stud = 0,28 m. O ônibus anda para +X; o tornado vem de −X, com o pôr do sol atrás dele.
- Frente do ônibus = −Z local (Roblox); no modelador = +Y. Direita (portas) = +X.
- Mapa montado pelo servidor em trechos, por semente (`Modules/Mapa`), com as peças de `ServerStorage/Kit`. No Studio: Barra de Comando → `require(game.ServerStorage.Modules.Previa).montar()`.
- Peças: `tools/modelagem/lb_*.py`. Cada peça leva a malha, as **caixas de colisão** (`p.solido`) e os **pontos** (`p.ponto`: luz, item, uso). Tudo vai para `assets/modelos/kit.json` e dali para o lugar; nada de coordenada copiada à mão.
- Estrago do mundo em 4 níveis (0 inteiro, 1 sem luz, 2 vidros e placas, 3 telhado voa): partes chamadas `Vidro`, `Placa`, `Telha` somem/voam no cliente.
- Ônibus: física própria (`Shared/OnibusFisica` pura + `Shared/OnibusControle`), sem dobradiças. Estacionado = ancorado. Quem dirige tem a posse de rede; o servidor confere velocidade e gasta o diesel.
- Quem está a bordo anda em coordenadas do ônibus (solda + C0 no aparelho; o servidor guarda BX, BZ, BR em atributos), então ninguém escorrega na curva.
- Tornado: regra pura (`Shared/TempestadeRegra`): distância ao longo da rota + velocidade; o desenho é do cliente e fica no máximo a ~1000 studs, encolhido na mesma proporção.
- Um servidor = uma viagem. Quem entra com a viagem andando acorda no banco de trás do ônibus. `DE NOVO` reinicia no mesmo servidor.

## Como rodar
- `python3 build.py` → `place.rbxl` (envio) e `place.rbxlx` (Studio). `bash tests/run_all.sh [filtro]` → testes.
- `python3 tools/modelagem/kit_enviar.py confere|envia [regex]` → peças. `python3 tools/materiais/gerar.py` / `enviar.py` → texturas.

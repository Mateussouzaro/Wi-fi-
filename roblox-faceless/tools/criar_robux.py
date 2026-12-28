#!/usr/bin/env python3
"""criar_robux.py — cria no Roblox os produtos da loja do FACELESS (Story: FACELESS-LOJA) e grava os ids em config/ids.json ("produtos").

Os itens permanentes também são produtos (developer products): quem guarda o que cada pessoa tem é o nosso DataStore (Modules/Dados), por isso o
gamepass não é preciso; se um dia existir um passe com a mesma chave em "passes", ele vale como o item.
O preço vem de Shared/Config.luau (Config.LOJA.ITENS), para a tela e o Roblox nunca discordarem; o ícone é assets/loja/<chave>.png (tools/modelagem/loja_icones.py).
Repetir é seguro: lista os que existem e reaproveita o de mesmo nome; não cria duas vezes. --precos põe nos que já existem o preço da tabela.
O proxy do agente põe a chave de API: este programa não a lê nem a mostra.

uso (de roblox-faceless/): python3 tools/criar_robux.py [--so radar,vip] [--precos] [--ver]
"""
import json, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
IDS = ROOT / "config" / "ids.json"
U = 10780697961
BASE = f"https://apis.roblox.com/developer-products/v2/universes/{U}/developer-products"
NOMES = {  # chave -> nome na janela de compra do Roblox, descrição
    "radar": ("Radar do monstro", "Mostra de que lado ele está, em que andar e a quantos metros. Vale para sempre."),
    "lanterna": ("Lanterna especial", "Luz mais branca, mais forte e de alcance maior, e a pilha dura mais. Vale para sempre."),
    "corrida": ("Corrida aprimorada", "Você corre um pouco mais rápido, cansa menos e recupera o fôlego antes. Vale para sempre."),
    "renascer": ("Renascimentos infinitos", "Caiu? Você levanta sozinho depois de 8 segundos, quantas vezes precisar. Vale para sempre."),
    "vip": ("VIP do Blackwood", "Fichas em dobro, uma pilha extra no começo da partida e o megafone dourado. Vale para sempre."),
    "skins": ("Uniformes do hotel", "Quatro uniformes do Hotel Blackwood para o seu personagem. Vale para sempre."),
    "renascer1": ("1 renascimento", "Levanta você na hora, uma vez. Fica guardado até usar."),
    "pilhas3": ("3 pilhas reserva", "Três pilhas para a lanterna. Ficam guardadas até usar."),
}
PRONTOS = ["radar", "lanterna", "corrida", "renascer", "vip", "renascer1", "pilhas3"]  # "skins" entra quando os uniformes estiverem no jogo


def precos():
    t = (ROOT / "src/ReplicatedStorage/Shared/Config.luau").read_text(encoding="utf-8")
    bloco = t[t.index("Config.LOJA = {"):]
    bloco = bloco[bloco.index("ITENS"):bloco.index("DEVOLVE")]
    return {k: int(v) for k, v in re.findall(r"(\w+) = \{ preco = (\d+)", bloco)}


def curl(args):
    r = subprocess.run(["curl", "-sS", "-m", "60", "-w", "\n%{http_code}"] + args, capture_output=True, text=True)
    corpo, _, code = r.stdout.rpartition("\n")
    return int(code or 0), corpo or r.stderr


def existentes():
    achados, cursor = {}, ""
    while True:
        code, corpo = curl([BASE + "/creator?pageSize=50" + (f"&pageToken={cursor}" if cursor else "")])
        if code != 200:
            sys.exit(f"não deu para listar os produtos: HTTP {code}: {corpo[:200]}")
        x = json.loads(corpo)
        for p in x.get("developerProducts", []):
            achados[p.get("name")] = p
        cursor = x.get("nextPageToken") or ""
        if not cursor:
            return achados


def ident(x):
    return int(x.get("productId") or x.get("id") or 0)


def main(a):
    so = a[a.index("--so") + 1].split(",") if "--so" in a else PRONTOS
    ids = json.loads(IDS.read_text(encoding="utf-8"))
    grupo, tabela, ja = ids.setdefault("produtos", {}), precos(), existentes()
    if "--ver" in a:
        for n, p in ja.items():
            print(n, json.dumps(p, ensure_ascii=False)[:400])
        return 0
    ruim = 0
    for chave in so:
        nome, desc = NOMES[chave]
        preco, icone = tabela[chave], ROOT / "assets/loja" / f"{chave}.png"
        campos = ["--form-string", f"name={nome}", "--form-string", f"description={desc}", "--form-string", "isForSale=true", "--form-string", f"price={preco}"]
        if nome in ja:
            grupo[chave] = ident(ja[nome])
            print(f"{chave}: já existe {grupo[chave]}")
            if "--precos" in a:
                code, corpo = curl(["-X", "PATCH", f"{BASE}/{grupo[chave]}"] + campos)
                print(f"   preço {preco}: HTTP {code} {'' if code // 100 == 2 else corpo[:160]}")
                ruim += code // 100 != 2
            continue
        code, corpo = curl(["-X", "POST", BASE] + campos + ["-F", f"imageFile=@{icone};type=image/png"])
        if code // 100 == 2:
            grupo[chave] = ident(json.loads(corpo))
            print(f"{chave}: criado {grupo[chave]} por {preco} Robux")
        else:
            ruim += 1
            print(f"{chave}: falhou HTTP {code}: {corpo[:200]}")
    IDS.write_text(json.dumps(ids, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    return 1 if ruim else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

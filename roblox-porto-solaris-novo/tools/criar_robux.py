#!/usr/bin/env python3
"""Robux shop of Porto Solaris on Roblox: the game passes and developer products of src/ReplicatedStorage/Shared/
LojaRobux.luau (one passe(...)/produto(...) per line), with the icons the owner made (one .png per item, named by
the item's `icone`; the newest version wins: name_v2.png over name.png).

STAGE 1 = DRY RUN ONLY. It reads the items, finds and checks each icon, asks Roblox (GET, read only) whether the
API key may list the experience's game passes and developer products, and prints what stage 2 would create.
It never sends POST or PATCH and writes nothing: the key still gets 403 "Scope not authorized" on both APIs.
Text on the icons (2x, VIP, amounts) is a later step.

When the items exist, their ids go to data/robux.json ({"chave": id}) and IdsRobux.luau is generated from it;
this stage only shows the IdsRobux it would write.

usage: python3 -I tools/criar_robux.py <icons folder>
"""
import json, os, re, subprocess, sys

U = "10777067411"  # Porto Solaris (place 91632191355714)
PROIBIDO = "10777060687"  # never touched by this tool
assert U != PROIBIDO

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
LOJA = os.path.join(RAIZ, "src", "ReplicatedStorage", "Shared", "LojaRobux.luau")
IDS = os.path.join(RAIZ, "src", "ReplicatedStorage", "Shared", "IdsRobux.luau")
DADOS = os.path.join(RAIZ, "data", "robux.json")
LISTAS = {
    "passe": "https://apis.roblox.com/game-passes/v1/universes/%s/game-passes/creator?pageSize=100" % U,
    "produto": "https://apis.roblox.com/developer-products/v2/universes/%s/developer-products/creator?pageSize=100" % U,
}
LINHA = re.compile(r'^\s*(passe|produto)\("(\w+)", (\d+), (true|false), "([^"]*)", "([^"]*)", "(\w+)"', re.M)


def itens():
    """The items of LojaRobux.luau, in file order: (tipo, chave, robux, venda, nome, desc, icone)."""
    texto = open(LOJA, encoding="utf-8").read()
    out = [(t, k, int(r), v == "true", n, d, i) for t, k, r, v, n, d, i in LINHA.findall(texto)]
    chamadas = len(re.findall(r'^\s*(?:passe|produto)\(', texto, re.M))
    if len(out) != chamadas:
        sys.exit("LojaRobux.luau: %d itens, mas só %d no formato de uma linha" % (chamadas, len(out)))
    return out


def icone(pasta, nome):
    """The newest icon file for `nome` in `pasta` (name_vN.png with the highest N, else name.png), or None."""
    melhor, versao = None, -1
    for f in os.listdir(pasta):
        m = re.fullmatch(re.escape(nome) + r"(?:_v(\d+))?\.png", f)
        if m:
            v = int(m.group(1) or 1)
            if v > versao:
                melhor, versao = os.path.join(pasta, f), v
    return melhor


def conferir_icone(caminho):
    """Problems with an icon (Roblox crops it to a circle: square, at least 512 px), as a list of strings."""
    try:
        from PIL import Image
    except ImportError:
        return []
    with Image.open(caminho) as im:
        w, h = im.size
        erros = []
        if w != h:
            erros.append("não é quadrado (%dx%d)" % (w, h))
        if min(w, h) < 512:
            erros.append("pequeno (%dx%d)" % (w, h))
        return erros


def listar(url):
    """GET only (a read): (HTTP status, start of the answer). The proxy adds the API key."""
    assert PROIBIDO not in url and U in url
    r = subprocess.run(["curl", "-s", "-m", "30", "-X", "GET", "-w", "\n%{http_code}", url], capture_output=True, text=True)
    corpo, _, status = r.stdout.rpartition("\n")
    return status or "sem resposta (%s)" % r.returncode, corpo.strip()[:160]


def main():
    if len(sys.argv) != 2 or not os.path.isdir(sys.argv[1]):
        sys.exit(__doc__)
    pasta = sys.argv[1]
    lista = itens()
    ids = json.load(open(DADOS)) if os.path.exists(DADOS) else {}
    print("Porto Solaris, universo %s: %d itens (%d passes, %d produtos). SIMULAÇÃO: nada é criado nem gravado.\n"
          % (U, len(lista), sum(t == "passe" for t, *_ in lista), sum(t == "produto" for t, *_ in lista)))
    faltam = []
    for tipo, chave, robux, venda, nome, desc, ic in lista:
        arq = icone(pasta, ic)
        if not arq:
            faltam.append((chave, ic))
            estado = "SEM ÍCONE (%s.png)" % ic
        else:
            erros = conferir_icone(arq)
            estado = os.path.basename(arq) + (" (" + ", ".join(erros) + ")" if erros else "")
        if "R$" in nome + desc:
            sys.exit("%s: nunca R$ (no Brasil é o real)" % chave)
        acao = "já existe (id %s)" % ids[chave] if ids.get(chave) else "criaria"
        print("  %-7s %-18s %4d Robux  %-9s %-9s %-20s %s" % (tipo, chave, robux, "à venda" if venda else "fora", acao, nome, estado))
    print()
    for tipo, url in LISTAS.items():
        status, corpo = listar(url)
        print("  GET lista de %ss: HTTP %s %s" % (tipo, status, corpo))
        if status == "403":
            print("    -> a chave da API não tem a permissão de %ss desta experiência: a etapa 2 espera por ela." % tipo)
    print()
    if faltam:
        print("Faltam ícones: " + ", ".join("%s (%s.png)" % f for f in faltam))
    print("IdsRobux.luau que seria gerado (data/robux.json %s):" % ("lido" if ids else "ainda não existe"))
    corpo = "".join("\t%s = %d,\n" % (k, int(ids[k])) for _, k, *_ in lista if ids.get(k))
    print("  return {" + ("\n" + corpo + "  }" if corpo else "}"))
    print("\nNenhum POST/PATCH enviado. Nenhum arquivo gravado.")
    return 1 if faltam else 0


if __name__ == "__main__":
    sys.exit(main())

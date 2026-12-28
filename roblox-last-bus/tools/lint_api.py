#!/usr/bin/env python3
"""Static Roblox API lint of src/**/*.luau (copied from the previous game). Story: FACELESS-SISTEMAS.

Finds, outside comments:
  - Enum.X.Y (and aliases `local M = Enum.Material` -> M.Y) not in tools/api_whitelist.json  (v6 crash: CorrugatedSteel)
  - Instance.new("C") / GetService("S") with an unknown class
  - property writes `obj.Prop = ...` (obj starts lowercase or is workspace/game) with an unknown property name
  - ANY access to a restricted member (whitelist "restritos": security != None or NotScriptable in the API dump,
    e.g. Lighting.Technology): such properties are set only in the place file (build.py)
  - property writes and calls that need a capability game scripts never have (whitelist "sem_permissao", e.g. Decal.NormalMapContent):
    they work in Luau Execution (Open Cloud) and in Studio plugins but THROW in a live server, so the smoke cannot catch them
Whitelist "pendentes" = known bad names in files owned by another stage: printed as PENDENTE, not counted as errors.

usage:
  python3 -I tools/lint_api.py [--src DIR]           lint (exit 1 on any error)
  python3 -I tools/lint_api.py --trecho 'CODE'       lint a code snippet (tests/test_lint.lua)
  python3 -I tools/lint_api.py --lugar place.rbxlx   offline check: Lighting Technology/LightingStyle/PrioritizeLightingQuality + StreamingEnabled
  python3 -I tools/lint_api.py --gerar --dump API-Dump.json   rebuild the whitelist from src/, checked against the
      public API dump (download it into its own folder; it is untrusted data, only parsed as JSON)
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
WL = ROOT / "tools" / "api_whitelist.json"
ENUM = re.compile(r"\bEnum\.([A-Za-z_]\w*)\.([A-Za-z_]\w*)")
ALIAS = re.compile(r"\blocal\s+([A-Za-z_]\w*)\s*=\s*Enum\.([A-Za-z_]\w*)\s*$", re.M)
NEW = re.compile(r"\bInstance\.new\(\s*\"(\w+)\"")
SERV = re.compile(r"GetService\(\s*\"(\w+)\"")
WRITE = re.compile(r"\b([a-z_]\w*|workspace|game)((?:\.\w+|\[[^\]\n]*\])*)\.([A-Z]\w*)\s*=(?!=)")
ESPECIAIS = {"PluginOrOpenCloud", "InternalTest", "Assistant", "RemoteCommand", "AssetCreateUpdate", "PlatformAvatarEditing"}  # nunca de um script de jogo
RESTR = re.compile(r"[.:]\s*(\w+)\b")


def sem_comentarios(src):
    """Blanks out comments and string contents (keeps line numbers and the quotes)."""
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("--", i):
            m = re.match(r"--\[(=*)\[", src[i:])
            if m:
                j = src.find("]" + m.group(1) + "]", i)
                j = n if j < 0 else j + len(m.group(1)) + 2
            else:
                j = src.find("\n", i)
                j = n if j < 0 else j
            out.append(re.sub(r"[^\n]", " ", src[i:j]))
            i = j
        elif c in "\"'":
            j = i + 1
            while j < n and src[j] != c and src[j] != "\n":
                j += 2 if src[j] == "\\" else 1
            out.append(c + src[i + 1:j] + (c if j < n else ""))  # strings kept: Instance.new("X") needs them
            i = j + 1
        else:
            out.append(c)
            i += 1
    return "".join(out)


def achados(texto):
    """[(kind, name, line)] for one file's text. kind: enum | classe | prop | acesso."""
    t = sem_comentarios(texto)
    linha = lambda pos: t.count("\n", 0, pos) + 1
    r = []
    for m in ENUM.finditer(t):
        r.append(("enum", f"{m.group(1)}.{m.group(2)}", linha(m.start())))
    for m in ALIAS.finditer(t):
        al, en = m.group(1), m.group(2)
        for k in re.finditer(r"(?<![\w.])" + re.escape(al) + r"\.([A-Za-z_]\w*)", t):
            r.append(("enum", f"{en}.{k.group(1)}", linha(k.start())))
    for m in NEW.finditer(t):
        r.append(("classe", m.group(1), linha(m.start())))
    for m in SERV.finditer(t):
        r.append(("classe", m.group(1), linha(m.start())))
    for m in WRITE.finditer(t):
        nome = m.group(3)
        if not nome.isupper() and not re.fullmatch(r"[A-Z][A-Z0-9_]+", nome):
            r.append(("prop", nome, linha(m.start(3))))
    for m in RESTR.finditer(t):
        r.append(("acesso", m.group(1), linha(m.start(1))))
    return r


def carregar():
    return json.loads(WL.read_text(encoding="utf-8"))


def conjuntos(wl):
    enums = {f"{e}.{i}" for e, its in wl["enums"].items() for i in its}
    return enums, set(wl["classes"]), set(wl["propriedades"]), set(wl["restritos"])


def lint_texto(texto, nome, wl):
    enums, classes, props, restr = conjuntos(wl)
    props = props | set(wl.get("campos", []))  # NOITE-FATIA: campos de tabela do jogo (ctx.Modelos...) e de tipos de dados
    pend, sem_perm = wl.get("pendentes", {}), wl.get("sem_permissao", {"escrita": [], "chamada": []})
    erros, pendentes, vistos = [], [], set()
    for kind, val, ln in achados(texto):
        msg = None
        if kind == "enum" and val not in enums:
            msg = f"Enum.{val} desconhecido"
            chave = f"Enum.{val}"
        elif kind == "classe" and val not in classes:
            msg, chave = f'classe "{val}" desconhecida', val
        elif kind == "prop" and val not in props and val not in restr and val not in sem_perm["escrita"]:
            msg, chave = f"propriedade .{val} desconhecida", val
        elif kind == "prop" and val in sem_perm["escrita"] or kind == "acesso" and val in sem_perm["chamada"]:
            msg, chave = f".{val} exige permissão que script de jogo não tem (só no place.rbxlx, via build.py)", val
        elif kind in ("acesso", "prop") and val in restr:
            msg, chave = f".{val} é restrita (só no place.rbxlx, via build.py)", val
        if msg:
            if (chave, ln) in vistos:
                continue
            vistos.add((chave, ln))
            pe = pend.get(chave)
            if pe and any(nome.endswith(a) for a in pe["arquivos"]):
                pendentes.append(f"{nome}:{ln}: {msg} -> {pe['correcao']}")
            else:
                erros.append(f"{nome}:{ln}: {msg}")
    return erros, pendentes


def lint_src(src, wl):
    erros, pend = [], []
    for p in sorted(pathlib.Path(src).rglob("*.luau")):
        e, pd = lint_texto(p.read_text(encoding="utf-8"), str(p.relative_to(ROOT) if p.is_relative_to(ROOT) else p), wl)
        erros += e
        pend += pd
    return erros, pend


def gerar_membros(d, src):
    """tests/membros_api.lua: para cada classe que o jogo usa, os membros (com os herdados) citados no código. O simulador recusa o resto."""
    por = {c["Name"]: c for c in d["Classes"]}
    citados = set()
    for p in pathlib.Path(src).rglob("*.luau"):
        citados |= set(re.findall(r"\b([A-Z]\w+)\b", sem_comentarios(p.read_text(encoding="utf-8"))))
    usadas = sorted(c for c in por if c in citados or c in ("Part", "MeshPart", "Player", "Humanoid", "Model", "Folder"))
    linhas = []
    for c in usadas:
        nomes, k = set(), c
        while k in por:
            nomes |= {m["Name"] for m in por[k]["Members"]}
            k = por[k].get("Superclass")
        nomes &= citados
        linhas.append(f'\t{c} = "{" ".join(sorted(nomes))}",')
    (ROOT / "tests" / "membros_api.lua").write_text("-- GERADO por tools/lint_api.py --gerar, da lista oficial da API. NÃO EDITAR.\nreturn {\n" + "\n".join(linhas) + "\n}\n", encoding="utf-8")


def gerar(dump_path, src):
    d = json.loads(pathlib.Path(dump_path).read_text(encoding="utf-8"))
    gerar_membros(d, src)
    d_enums = {e["Name"]: {i["Name"] for i in e["Items"]} for e in d["Enums"]}
    d_classes = {c["Name"] for c in d["Classes"]}
    d_props, restr = set(), set()
    livre, presa = {"escrita": set(), "chamada": set()}, {"escrita": set(), "chamada": set()}  # nomes com e sem permissão especial
    for c in d["Classes"]:
        for m in c["Members"]:
            if m["MemberType"] == "Callback":
                d_props.add(m["Name"])
            cap = m.get("Capabilities") or {}
            tipo = "escrita" if m["MemberType"] == "Property" else "chamada"
            cap = cap.get("Write", []) if isinstance(cap, dict) else cap
            seg = m.get("Security", {})
            seg = seg.get("Write") if isinstance(seg, dict) else seg
            if ESPECIAIS & set(cap):
                presa[tipo].add(m["Name"])
            elif seg == "None":
                livre[tipo].add(m["Name"])
            if m["MemberType"] != "Property":
                continue
            sec = m.get("Security", {})
            sec = sec if isinstance(sec, dict) else {"Read": sec, "Write": sec}
            if sec.get("Read") != "None" or sec.get("Write") != "None" or "NotScriptable" in (m.get("Tags") or []):
                if c["Name"] in ("Lighting", "Workspace"):
                    restr.add(m["Name"])
            else:
                d_props.add(m["Name"])
    restr |= {"Technology", "StreamingEnabled", "SignalBehavior"}  # plan-v2 §1.4: only the place file sets these
    usados = {"enum": set(), "classe": set(), "prop": set()}
    if WL.exists():  # união com a lista atual: código de outra etapa em andamento não apaga nomes em uso
        velho = carregar()
        usados["enum"] |= {f"{e}.{i}" for e, its in velho.get("enums", {}).items() for i in its}
        usados["classe"] |= set(velho.get("classes", []))
        usados["prop"] |= set(velho.get("propriedades", []))
    for p in sorted(pathlib.Path(src).rglob("*.luau")):
        for kind, val, _ in achados(p.read_text(encoding="utf-8")):
            if kind in usados:
                usados[kind].add(val)
    enums, fora = {}, []
    for v in sorted(usados["enum"]):
        e, i = v.split(".", 1)
        if i in d_enums.get(e, ()):
            enums.setdefault(e, []).append(i)
        else:
            fora.append("Enum." + v)
    classes = sorted(c for c in usados["classe"] if c in d_classes)
    fora += sorted(c for c in usados["classe"] if c not in d_classes)
    props = sorted(p for p in usados["prop"] if p in d_props and p not in restr)
    nao_roblox = sorted(p for p in usados["prop"] if p not in d_props and p not in restr)
    antigo = carregar() if WL.exists() else {}
    wl = {
        "_leia": "Lista branca do tools/lint_api.py, gerada do código (--gerar) e conferida contra o API-Dump.json público "
                 "(MaximumADHD/Roblox-Client-Tracker). Nomes fora do dump NÃO entram: viram erro do lint. "
                 "'pendentes' = erros conhecidos só nos arquivos listados (de outra etapa: dono + correção), avisados sem quebrar; em qualquer outro arquivo são erro.",
        "conferido": antigo.get("conferido", {}),
        "enums": enums, "classes": classes, "propriedades": props,
        "restritos": sorted(restr & (d_props | restr)),
        "sem_permissao": {k: sorted(presa[k] - livre[k] - {"Disconnect", "Connect", "Once", "Wait"}) for k in presa},  # sinais não estão no dump
        "pendentes": antigo.get("pendentes", {}),
        "campos": antigo.get("campos", []),
    }
    WL.write_text(json.dumps(wl, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print("fora do dump (erros reais):", fora)
    print("propriedades que não são da Roblox (campos de tabela; ignore se for o caso):", nao_roblox)


def lugar(path):
    t = pathlib.Path(path).read_text(encoding="utf-8")
    m = re.search(r'<Item class="Lighting"[^>]*>\s*<Properties>(.*?)</Properties>', t, re.S)
    quer = ('<token name="Technology">4</token>', '<token name="LightingStyle">0</token>', '<bool name="PrioritizeLightingQuality">true</bool>')
    falta = [q for q in quer if not m or q not in m.group(1)] + ([] if '<bool name="StreamingEnabled">true</bool>' in t else ["StreamingEnabled"])
    ok = not falta
    print("luz e streaming certos no arquivo do lugar" if ok else "FALHOU no arquivo do lugar: " + ", ".join(falta))
    return 0 if ok else 1


def main(a):
    if "--gerar" in a:
        gerar(a[a.index("--dump") + 1], ROOT / "src")
        return 0
    if "--lugar" in a:
        return lugar(a[a.index("--lugar") + 1])
    wl = carregar()
    if "--trecho" in a:
        erros, pend = lint_texto(a[a.index("--trecho") + 1], "trecho", wl)
    else:
        erros, pend = lint_src(a[a.index("--src") + 1] if "--src" in a else ROOT / "src", wl)
    for p in pend:
        print("PENDENTE", p)
    for e in erros:
        print("ERRO", e)
    print(f"lint_api: {len(erros)} erro(s), {len(pend)} pendente(s)")
    return 1 if erros else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

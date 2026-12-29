#!/usr/bin/env python3
"""Turns the game's Luau into plain Lua 5.3 so the offline tests can run it with fengari (tests/rbxmock.lua).
Only for the tests: the game itself ships the .luau files unchanged.

Handled (the Luau this project uses): type annotations on locals, parameters and return types, `::` casts,
`type`/`export type` statements, compound assignment (+= -= *= /= ..=), and generic `for k, v in t do`
(becomes `pairs(t)`). Anything else unusual makes the converted file fail to load, which the test reports.

usage: python3 tests/luau2lua.py <src dir> <out dir>      (X.luau / X.server.luau / X.client.luau -> X.lua)
"""
import pathlib, re, sys

IDENT = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")


class Scan:
    def __init__(self, s):
        self.s, self.i, self.out = s, 0, []

    def peek(self, k=0):
        j = self.i + k
        return self.s[j] if j < len(self.s) else ""

    def ws(self, newlines=True):
        """skip spaces (and comments), return the skipped text"""
        st = self.i
        while self.i < len(self.s):
            c = self.s[self.i]
            if c in " \t\r" or (newlines and c == "\n"):
                self.i += 1
            elif self.s.startswith("--", self.i) and newlines:
                self.i = skip_comment(self.s, self.i)
            else:
                break
        return self.s[st:self.i]


def skip_long(s, i):
    """i at '[' of [[ or [=[; returns index after the closing bracket, or None"""
    m = re.match(r"\[(=*)\[", s[i:])
    if not m:
        return None
    close = "]" + m.group(1) + "]"
    j = s.find(close, i + len(m.group(0)))
    return len(s) if j < 0 else j + len(close)


def skip_comment(s, i):
    if s.startswith("--[", i):
        j = skip_long(s, i + 2)
        if j:
            return j
    j = s.find("\n", i)
    return len(s) if j < 0 else j


def skip_string(s, i):
    q = s[i]
    j = i + 1
    while j < len(s):
        if s[j] == "\\":
            j += 2
            continue
        if s[j] == q:
            return j + 1
        j += 1
    return j


def skip_type(s, i):
    """i at the start of a type expression; returns the index right after it"""
    def ws(i):
        while i < len(s) and s[i] in " \t\r\n":
            i += 1
        return i

    def balanced(i, o, c):
        d = 0
        while i < len(s):
            if s[i] in "\"'":
                i = skip_string(s, i)
                continue
            if s[i] == o:
                d += 1
            elif s[i] == c:
                d -= 1
                if d == 0:
                    return i + 1
            i += 1
        return i

    def simple(i):
        i = ws(i)
        if i < len(s) and s[i] == "(":
            i = balanced(i, "(", ")")
            j = ws(i)
            if s.startswith("->", j):
                return full(j + 2)
        elif i < len(s) and s[i] == "{":
            i = balanced(i, "{", "}")
        elif i < len(s) and s[i] in "\"'":
            i = skip_string(s, i)
        else:
            m = IDENT.match(s, i)
            if not m:
                return i
            i = m.end()
            while s.startswith(".", i) and IDENT.match(s, i + 1):
                i = IDENT.match(s, i + 1).end()
            if m.group(0) == "typeof" and s.startswith("(", i):
                i = balanced(i, "(", ")")
            if s.startswith("<", i):
                i = balanced(i, "<", ">")
        while i < len(s) and s[i] == "?":
            i += 1
        return i

    def full(i):
        i = simple(i)
        while True:
            j = ws(i)
            if j < len(s) and s[j] in "|&":
                i = simple(j + 1)
            else:
                return i

    return full(i)


def strip_types(s):
    out, i, n = [], 0, len(s)
    expect_params = False  # after `function name`, the next '(' opens a parameter list
    while i < n:
        c = s[i]
        if s.startswith("--", i):
            j = skip_comment(s, i)
            out.append(s[i:j]); i = j; continue
        if c in "\"'":
            j = skip_string(s, i)
            out.append(s[i:j]); i = j; continue
        if c == "[" and re.match(r"\[=*\[", s[i:]):
            j = skip_long(s, i)
            out.append(s[i:j]); i = j; continue
        if s.startswith("::", i):
            i = skip_type(s, i + 2); continue
        m = IDENT.match(s, i)
        if m and (i == 0 or not (s[i - 1].isalnum() or s[i - 1] in "_.:")):
            w = m.group(0)
            line_start = s.rfind("\n", 0, i) + 1
            if w in ("type", "export") and s[line_start:i].strip() == "":
                mm = re.match(r"(export\s+)?type\s+[A-Za-z_]\w*(\s*<[^>]*>)?\s*=", s[i:])
                if mm:
                    i = skip_type(s, i + mm.end()); continue
            if w == "function":
                expect_params = True
                out.append(w); i = m.end(); continue
            if w == "local":
                out.append(w); i = m.end()
                # local a: T, b: U = ...   (not `local function`)
                while True:
                    j = i
                    while j < n and s[j] in " \t":
                        j += 1
                    mm = IDENT.match(s, j)
                    if not mm or mm.group(0) == "function":
                        break
                    out.append(s[i:mm.end()]); i = mm.end()
                    j = i
                    while j < n and s[j] in " \t":
                        j += 1
                    if s.startswith(":", j) and not s.startswith("::", j):
                        i = skip_type(s, j + 1)
                    j = i
                    while j < n and s[j] in " \t":
                        j += 1
                    if s.startswith(",", j):
                        out.append(s[i:j + 1]); i = j + 1
                        continue
                    break
                continue
            out.append(w); i = m.end(); continue
        if c == "(" and expect_params:
            expect_params = False
            # parameter list: name [: type] , ...  then ) [: returntype]
            out.append("("); i += 1
            while i < n:
                j = i
                while j < n and s[j] in " \t\r\n":
                    j += 1
                if s.startswith(")", j):
                    out.append(s[i:j + 1]); i = j + 1; break
                if s.startswith("...", j):
                    out.append(s[i:j + 3]); i = j + 3
                else:
                    mm = IDENT.match(s, j)
                    if not mm:
                        raise SyntaxError("parameter list near: " + s[j:j + 40])
                    out.append(s[i:mm.end()]); i = mm.end()
                j = i
                while j < n and s[j] in " \t":
                    j += 1
                if s.startswith(":", j):
                    i = skip_type(s, j + 1)
                j = i
                while j < n and s[j] in " \t\r\n":
                    j += 1
                if s.startswith(",", j):
                    out.append(s[i:j + 1]); i = j + 1
            # return type
            j = i
            while j < n and s[j] in " \t":
                j += 1
            if s.startswith(":", j) and not s.startswith("::", j):
                i = skip_type(s, j + 1)
            continue
        out.append(c); i += 1
    return "".join(out)


COMPOUND = re.compile(r"^(\s*)(.+?)\s*(\+|-|\*|/|\.\.)=\s*(.+?)\s*(;?)\s*$")
FOR_IN = re.compile(r"^(\s*for\s+[\w\s,]+?\s+in\s+)(.+?)(\s+do\b.*)$")
ITER = re.compile(r"^(i?pairs\s*\(|next\b|string\.gmatch|utf8\.|.*:gmatch\()")


def lines_fix(s):
    out = []
    for line in s.split("\n"):
        m = COMPOUND.match(line)
        if m and "--" not in m.group(2) and not m.group(2).lstrip().startswith(("if ", "local ")):
            line = f"{m.group(1)}{m.group(2)} = {m.group(2)} {m.group(3)} ({m.group(4)}){m.group(5)}"
        m = FOR_IN.match(line)
        if m and not ITER.match(m.group(2)):
            line = f"{m.group(1)}pairs({m.group(2)}){m.group(3)}"
        out.append(line)
    return "\n".join(out)


def convert(code):
    return lines_fix(strip_types(code))


def main(src, dst):
    src, dst = pathlib.Path(src), pathlib.Path(dst)
    n = 0
    for p in src.rglob("*.luau"):
        name = re.sub(r"(\.server|\.client)?\.luau$", ".lua", p.name)
        o = dst / p.relative_to(src).parent / name
        o.parent.mkdir(parents=True, exist_ok=True)
        o.write_text(convert(p.read_text(encoding="utf-8")), encoding="utf-8")
        n += 1
    print("converted", n, "files to", dst)


if __name__ == "__main__":
    main(*sys.argv[1:3])

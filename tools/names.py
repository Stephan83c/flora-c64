#!/usr/bin/env python3
"""Checks the invented names: widths (192 pixels at most), all different, and how many the random generator can reach."""
import re
from pathlib import Path
R = Path(__file__).resolve().parent.parent / "src"
t = (R / "names.asm").read_text(); fo = (R / "fonts.asm").read_text()
def words(l): return "".join(re.findall(r'\.text "([A-Z@]+)"', re.split(r"\n\w+:|\n}", t[t.index("\n" + l + ":") + 2:])[0])).split("@")[:-1]
tab = lambda l: [int(v) for v in re.search(l + r":\s+\.byte ([\d,]+)", fo)[1].split(",")]
adv, capi = tab("adv"), tab("capi")
wl = lambda s: sum(adv[ord(c) - 65] for c in s)
G, M, E, P = (words(l) for l in ("genus", "middle", "ending", "epithet"))
assert [len(x) for x in (G, M, E, P)] == [16, 8, 16, 32], [len(x) for x in (G, M, E, P)]
assert all(capi[ord(g[0]) - 65] for g in G)
first = {}
for g in G:
    for m in M:
        for e in E: first.setdefault(g + m + e, []).append((g, m, e))
print("first words:", len(first), "of", 16 * 8 * 16, [v for v in first.values() if len(v) > 1][:12])
w1 = sorted(((adv[capi[ord(f[0]) - 65]] + wl(f[1:]), f) for f in first), reverse=True); w2 = sorted(((wl(p), p) for p in P), reverse=True)
print("widest:", w1[0], w2[0], "total", w1[0][0] + 5 + w2[0][0], "of 192; longest", max(map(len, first)) + 2 + max(map(len, P)), "bytes of 32")
def step(s):                             # "rand" of random.asm: new state, A
    lo, hi = s & 255, s >> 8
    a = (hi & 1) << 7 | lo >> 1; c = lo & 1; a ^= hi; hi = a
    a = c << 7 | a >> 1; a ^= lo; lo = a; hi ^= lo
    return hi << 8 | lo, hi ^ lo
got = set()
for s in range(1, 65536):
    s, a = step(s); fam = a >> 5         # colours, then the green, then make_name
    s, a = step(s); lo, hi = s & 255, s >> 8
    got.add(G[lo & 15] + M[hi & 7] + E[lo >> 4] + " " + P[fam * 4 + (hi >> 3 & 3)])
print("names reached:", len(got), "of", len(first) * 32)

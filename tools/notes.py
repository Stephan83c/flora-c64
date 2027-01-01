#!/usr/bin/env python3
"""Reads the notes of the flute in VICE (warp) and checks that they belong to the scale: notes.py [readings]"""
import collections, math, subprocess, sys, time
from screenshots import R, peek, sym
MODES = {0: (0,2,4,5,7,9,11), 7: (0,2,4,6,7,9,11)}; N = "C C# D D# E F F# G G# A A# B".split()
v = subprocess.Popen(["x64sc", "-default", "-console", "-warp", "+sound", "-remotemonitor", "-autostartprgmode", "1", "-autostart", str(R / "build/flora.prg")],
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
try:
    time.sleep(4); seen = collections.Counter(); wrong = 0; keys = set()
    for _ in range(int(sys.argv[1]) if len(sys.argv) > 1 else 200):
        b = peek(sym["mu_new"], 64); g = lambda n: b[sym[n] - sym["mu_new"]]
        f = g("mu_f3") + 256 * b[sym["mu_f3"] - sym["mu_new"] + 1]
        if g("mu_age") < 2 or not f or g("mu_bar") < 1: continue
        n = round(12 * math.log2(f * 985248 / 16777216 / 16.3516)); seen[n] += 1; keys.add((N[g("mu_key")], g("mu_mode")))
        if (n - g("mu_key")) % 12 not in MODES[g("mu_mode")]: wrong += 1
        time.sleep(.02)
    print("range", *(f"{N[n % 12]}{n // 12}" for n in (min(seen), max(seen))), "different notes", len(seen), "keys", sorted(keys), "out of scale", wrong, "of", sum(seen.values()))
finally: v.kill()

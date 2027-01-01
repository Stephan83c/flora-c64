#!/usr/bin/env python3
"""Records FLORA in VICE (real time) and checks that it makes sound: sound.py [seconds] [ntsc]. Run it after any change to the IRQ."""
import array, math, subprocess, sys, tempfile, wave
from pathlib import Path
R = Path(__file__).resolve().parent.parent
n = next((int(a) for a in sys.argv[1:] if a.isdigit()), 40)
with tempfile.TemporaryDirectory() as d:
    v = subprocess.Popen(["x64sc", "-default", "-console", "-sounddev", "wav", "-soundarg", d + "/m.wav", *(["-ntsc"] if "ntsc" in sys.argv else []),
                          "-autostartprgmode", "1", "-autostart", str(R / "build/flora.prg")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try: v.wait(n)
    except subprocess.TimeoutExpired: v.terminate(); v.wait()
    w = wave.open(d + "/m.wav"); sr = w.getframerate(); a = array.array("h", w.readframes(w.getnframes()))[::w.getnchannels()]
quiet = 0
for s in range(10, len(a) // sr - 1, 3):
    b = a[s * sr:(s + 3) * sr]; m = sum(b) / len(b); rms = math.sqrt(sum((x - m) ** 2 for x in b) / len(b)); quiet += rms < 300
    print(f"{s:3} s  level {rms:5.0f}  peak {max(map(abs, b)):5}")
print("SILENCE!" if quiet else "sound OK"); sys.exit(quiet > 0)

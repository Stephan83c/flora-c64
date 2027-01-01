#!/usr/bin/env python3
"""SPACE at random moments, in VICE (warp): stress.py [presses] [ntsc]. Checks that a new flower always gets finished."""
import random, subprocess, sys, time
from screenshots import R, cmd, peek, sym
n = next((int(a) for a in sys.argv[1:] if a.isdigit()), 150)
v = subprocess.Popen(["x64sc", "-default", "-console", "-warp", "+sound", "-remotemonitor", "-autostartprgmode", "1", *(["-ntsc"] if "ntsc" in sys.argv else []),
                      "-autostart", str(R / "build/flora.prg")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
try:
    time.sleep(4); bad = 0
    for i in range(n):
        cmd(f"> {sym['skip']:04x} 01"); time.sleep(random.random() * .25)
        if i % 10 == 9:
            cmd(f"> {sym['pollen_on']:04x} 00"); end = time.time() + 20
            while time.time() < end and not peek(sym["pollen_on"])[0]: time.sleep(.03)
            f = peek(sym["frame"])[0]; time.sleep(.1)
            if time.time() > end or f == peek(sym["frame"])[0]: bad += 1; print("stuck after", i + 1)
    print(n, "presses,", bad, "failures")
finally:
    try: cmd("quit")
    except OSError: pass
    time.sleep(1); v.kill()

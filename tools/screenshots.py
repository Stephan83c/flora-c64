#!/usr/bin/env python3
"""VICE screenshots without a window: screenshots.py folder [flowers] [seed] [ntsc] [steps=N]
Warp mode. Each flower is caught once finished (pollen on), then SPACE is simulated.
steps=N: N screenshots 0.25 s apart while the first flowers are painted. seed: start from a known draw."""
import re, socket, subprocess, sys, time
from pathlib import Path
R = Path(__file__).resolve().parent.parent
sym = {m[2]: int(m[1], 16) for m in re.finditer(r"al C:([0-9a-f]+) \.(\w+)", (R / "build/flora.vs").read_text())}
PROMPT = re.compile(rb"\(C:\$[0-9a-f]{4}\) $")
def cmd(*lines):
    s = socket.create_connection(("127.0.0.1", 6510), 5); s.settimeout(0.1); out = b""
    for l in lines:
        s.sendall(l.encode() + b"\n"); reply, end = b"", time.time() + 3
        while time.time() < end:
            try: reply += s.recv(65536)
            except socket.timeout:
                if PROMPT.search(reply): break
        out += reply
    s.sendall(b"x\n"); time.sleep(0.03); s.close()
    return out.decode("latin1")
def peek(a, n=1):
    b = []
    for _, rest in re.findall(r">C:([0-9a-f]{4})  ((?:[0-9a-f]{2} +)+)", cmd(f"m {a:04x} {a+n-1:04x}")): b += [int(v, 16) for v in rest.split()]
    return b[:n]
if __name__ == "__main__":
    folder = Path(sys.argv[1]).resolve(); folder.mkdir(parents=True, exist_ok=True)
    nums = [int(a) for a in sys.argv[2:] if a.isdigit()] + [6]
    steps = next((int(a[6:]) for a in sys.argv if a.startswith("steps=")), 0)
    v = subprocess.Popen(["x64sc", "-default", "-console", *([] if steps else ["-warp"]), "+sound", "-remotemonitor", "-autostartprgmode", "1",
                          *(["-ntsc"] if "ntsc" in sys.argv else []), "-autostart", str(R / "build/flora.prg")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        time.sleep(4)
        if steps:
            for i in range(steps): cmd(f'screenshot "{folder}/s{i:02}.png" 2'); time.sleep(.25)
        else:
            end = time.time() + 30                            # presentation, then the flowers
            while time.time() < end and not peek(sym["text_step"])[0]: time.sleep(.05)
            cmd(f'screenshot "{folder}/title.png" 2', f"> {sym['skip']:04x} 01")
            for i in range(nums[0]):
                end = time.time() + 40
                while time.time() < end and not peek(sym["pollen_on"])[0]: time.sleep(.05)
                z = peek(sym["m"], 4)
                cmd(f'screenshot "{folder}/f{i:02}.png" 2')
                print(i, "m k1 k2 inv", z, "late" if time.time() > end else "", flush=True)
                cmd(f"> {sym['pollen_on']:04x} 00", f"> {sym['skip']:04x} 01")
                time.sleep(.3)
    finally:
        try: cmd("quit")
        except OSError: pass
        try: v.wait(3)
        except subprocess.TimeoutExpired: v.kill()

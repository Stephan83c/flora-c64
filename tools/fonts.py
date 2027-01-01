#!/usr/bin/env python3
"""Makes src/fonts.asm: italic letters of the names (P052) and the big title (Z003), from the URW base 35 fonts.
fonts.py [preview.png]. The result is kept in the repository: the fonts are only needed to change it."""
import re, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
R = Path(__file__).resolve().parent.parent
D = "/usr/share/fonts/opentype/urw-base35/"
CAPS = "ABCDFGHLMNOPRV"; LOW = "abcdefghijklmnopqrstuvwxyz"; H = 21
f = ImageFont.truetype(D + "P052-Italic.otf", 18)
glyphs, adv, brg = [], [], []
for ch in LOW + CAPS:
    im = Image.new("1", (40, 40)); ImageDraw.Draw(im).text((10, 20), ch, font=f, fill=1, anchor="ls")
    box = im.getbbox()
    if box[2] - box[0] > 16 or box[1] < 5 or box[3] > 26: print("cut:", ch, box)
    glyphs.append([sum((im.getpixel((box[0] + x, 5 + y)) and 255) // 255 << (15 - x) for x in range(16)) for y in range(H)]); brg.append(box[0] - 10); adv.append(round(f.getlength(ch)))
# widest name
t = (R / "src/names.asm").read_text()
def words(l): return "".join(re.findall(r'\.text "([A-Z@]+)"', re.split(r"\n\w+:|\n}", t[t.index("\n" + l + ":") + 2:])[0])).split("@")[:-1]
w = lambda s: sum(adv[LOW.index(c)] for c in s.lower()[1:]) + adv[26 + CAPS.index(s[0])]
wl = lambda s: sum(adv[LOW.index(c)] for c in s.lower())
widest = max((w(g + e), g + e) for g in words("genus") for e in words("ending")); ep = max((wl(x), x) for x in words("epithet"))
print("widest:", widest, ep, "total", widest[0] + 5 + ep[0], "of 192")
# big title: 4 levels of grey, wide pixels
Z = 8; b = ImageFont.truetype(D + "Z003-MediumItalic.otf", 92 * Z)
im = Image.new("L", (400 * Z, 160 * Z)); ImageDraw.Draw(im).text((40 * Z, 100 * Z), "Flora", font=b, fill=255, anchor="ls")
im = im.crop(im.getbbox()); tw, th = (round(im.width / Z / 2) + 3) // 4 * 4, round(im.height / Z)
im = im.resize((tw, th), Image.BOX); print("title", tw, "x", th)
lev = lambda v: 0 if v < 50 else 1 if v < 115 else 2 if v < 180 else 3
rows = [[sum(lev(im.getpixel((x + k, y))) << (6 - 2 * k) for k in range(4)) for x in range(0, tw, 4)] for y in range(th)]
hexs = lambda l: ",".join("$%02x" % v for v in l)
out = ["// Made by tools/fonts.py from P052 Italic and Z003 (URW base 35 fonts): do not edit", f".const TW={tw // 4}", f".const TH={th}",
       "adv:    .byte " + ",".join(map(str, adv)), "brg:    .byte " + ",".join(str(v & 255) for v in brg), "capi:   .byte " + ",".join(str(26 + CAPS.index(c)) if c in CAPS else "0" for c in LOW.upper()), "glyphs:"]
out += ["        .byte " + hexs(b for v in g for b in (v >> 8, v & 255)) for g in glyphs]
out += ["bigt:"] + ["        .byte " + hexs(r) for r in rows]
(R / "src/fonts.asm").write_text("\n".join(out) + "\n")
if len(sys.argv) > 1:
    p = Image.new("L", (400, 130))
    for l, s in enumerate(["Magnolisia purpurea", "Celestantha glacialis", "An endless herbarium"]):
        x = 4
        for i, c in enumerate(s):
            if c == " ": x += 5; continue
            g = (26 + CAPS.index(c)) if c.isupper() else LOW.index(c)
            for y in range(H):
                for k in range(16):
                    if glyphs[g][y] >> (15 - k) & 1: p.putpixel((x + k + brg[g], y + l * 24), 255)
            x += adv[g]
    p.paste(im.resize((tw * 2, th), 0).point(lambda v: lev(v) * 85), (205, 2)); p.resize((1200, 390), 0).save(sys.argv[1])

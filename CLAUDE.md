# Flora_C64: "FLORA" (2027-01-01)

Endless herbarium of superformula flowers, painted live at 1 MHz (Kick Assembler, 50 and 60 Hz). Request: "always with the superformula,
make flowers, very aesthetic". Shared knowledge base (not in this repository, in French): `../BaseC64/`. On-screen texts and notes in **English**.

- `make` → `build/flora.prg`; `make vice`, `make deploy` (C64 Ultimate), `make d64`.
- `src/flora.asm` memory map, startup, compositions, stem, leaves, flower, clearing; `shape.asm` superformula, filled shapes, `bloom`;
  `convert.asm` 16 colours -> multicolour cell; `text.asm` IRQs, pollen, keys; `names.asm` names in italics, messages; `title.asm` presentation;
  `tables.asm` tables and colour ramps.
- `fonts.asm` is made by `tools/fonts.py` (P052 Italic and Z003, URW base 35): do not edit it. `random.asm` is a copy from superformula_worlds_c64; `convert.asm` comes from its `refresh`.
- `tools/prototype.py sheet.png [seed]`: look of the flowers on the PC with the limits of the C64. Try any new idea there FIRST, then port it.
- `tools/petals.py sheet.png [seed]`: the nine families of petals, same principle.
- `tools/screenshots.py folder [n] [ntsc] [steps=N]`, `tools/stress.py [presses] [ntsc]` (SPACE at random moments).

- `tools/sound.py [seconds] [ntsc]`: records the sound and fails on silence. **Run it after any change to the IRQ.**
- `tools/notes.py`: checks that the flute stays in the scale.

## Principles
- **No numbers on screen** (explicit request): the formula (M, N1, N2, N3) was removed. Name in italics at the top, like a botanical plate;
  fixed menu at the bottom (explicit request): spread out: `M MUSIC` at the left edge, `S STOP` next to the seconds, which are alone,
  in discreet dark grey, at the right edge; keys in the colour of the flower, MUTED in grey (`menu_place`). S stops or starts the countdown to the next flower, SPACE = next now.
  The menu is run by the IRQ (`menu` in `names.asm`): it only writes `line`, copied to the sprites four characters per frame.
- Presentation: "Flora" written from left to right, then a wreath of 12 small flowers, credits.
- Music (explicit request: something "floral"): waltz, soft bells + flute + bass, few accompaniment notes (constant plucked arpeggios were "tiring": do not bring them back), major or lydian, phrases of two bars picked from 8 (`phrases`, `plan`).
  Five soft notes of the current chord when a layer opens (upwards) and when the flower crumbles (downwards): `petal_note`, triangle released
  before its peak. A plucked harp glissando was judged too hard. Vibrato 3 cents.
- Names: first word (16) + middle (8) + ending (16) + adjective (32, 4 per colour family), taken from the 16-bit state of `rand`, so each of its
  65,535 states gives a different name. Run `tools/names.py` after any change to the words, to `rand`, or to the draws before `make_name`.
- Butterfly (`butterfly.asm`): wings drawn by `draw_shape` in a corner of the picture once the flower is on the screen, then turned into
  16 sprites at $5300 (4 wing positions of 2 x 2 multicolour sprites). It takes sprites 0-3 from the pollen. States in `bst`.
- Light: `light_step` brightens the colours of a ring of cells (`bright2`), copies of the originals at $A000. Nothing is redrawn.
- Memory: music, names, title, butterfly and fonts are loaded at $5800-$77F9 then moved to $E000 (RAM under the KERNAL). **Nearly full**: about
  85 bytes left there, 38 at $575A-$577F, and the code must end below $5300. The BBS can only start programs of 28 KB (28,672 bytes) at most.
- **One big flower at a time** (explicit request, 2027-01-01): the bouquets of three were removed, do not bring them back.
- Petals must **differ clearly from flower to flower** (explicit request: "the petals are always the same"): 9 families in `fam_t` (round, star, heart,
  fringe, lance, ribbon, bell, wheel, long and short), all seen before one repeats; 6 patterns; one flower in two changes family inside.
  A petal = product of two superformulas (`petal` then `add_curve`: logs added), the second one repeated inside the petal (notch, fringe, tip).
- The heart is a superformula too, never a plain circle (explicit request): 7 families in `heart`, seeds pushed inwards with the outline,
  a second heart inside two times out of three.
- Leaves are superformulas too (explicit request): m = 2 times a second curve for teeth or lobes, 7 families (`lf_*`), `new_leaf`.
- n2 = n3 <= 1. Negative n1 gives round petals with sharp gaps, positive n1 pointed ones. The sum only depends on the phase m.phi/4: one petal
  of 256 phases (`PT`, `PS`) is computed, then repeated m times (`around`). Depth of the petals: 100 at most (log units).
- A layer = gradient (profile, log of edge / distance) + per-angle shading (sides, one lit side, vein, light from the upper left) + 4 x 4 dither.
  Each layer has a dark rim that detaches it from the one below (2 for the outer layer, otherwise the stem looks cut; 5 inside).
- `bloom` converts the cells from the centre outwards: this is what makes the flower open.
- Cells: black + 3 colours. Ramps of neighbouring hues, dark to bright; avoid yellow in the roses.
- The IRQ owns `$D011` (write `d011v`) and uses `mrand`, never `rand`. SPACE sets `skip`; long routines test it and jump to `abort`.

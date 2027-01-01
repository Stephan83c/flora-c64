# FLORA: an endless herbarium for the Commodore 64

*[Version française](README.fr.md)*

![Flora](docs/title.png)

Flowers that grow before your eyes on a stock 1 MHz C64. The stem rises, the leaves appear, then each layer of petals opens from the heart.
Petals, leaves and hearts are all computed live with Johan Gielis' [superformula](https://en.wikipedia.org/wiki/Superformula), and everything
is drawn at random: shapes, colours, invented Latin names and music.

| | | |
|---|---|---|
| ![Anemera azurea](docs/azurea.png) | ![Heliantha carmina](docs/carmina.png) | ![Anemia borealis](docs/borealis.png) |
| ![Begonisia rosea](docs/rosea.png) | ![Violalia lutea](docs/lutea.png) | ![Anemera flammea and its butterfly](docs/butterfly.png) |

## Run it

Download `flora.prg` or `flora.d64` from the [latest release](../../releases/latest).

- **C64 / C64 Ultimate**: load the PRG or the disk, then `RUN`.
- **VICE**: `x64sc flora.prg`

| Key | |
|---|---|
| **SPACE** or fire (port 2) | next flower |
| **S** | stop or start the countdown to the next flower |
| **M** | music on or off |

PAL (50 Hz) and NTSC (60 Hz) are detected at start. The PAL version runs on a C64 Ultimate and in VICE; the 60 Hz version was tested in VICE only.

## What is inside

- **Petals**: products of two superformulas (logarithms added), 9 families: round, star, heart, fringe, lance, ribbon, bell, pinwheel, long and short.
- **Leaves** (7 families) and **hearts** (7 families) are superformulas too; the seeds sit on the golden angle and follow the outline.
- **Butterfly**: wings drawn by the superformula for each flower, then turned into sprites; it flies in and rests on the heart.
- **Light**: a ring of light runs over the petals from the heart, by changing the colours of the cells only.
- **Painting**: 16-colour picture, dithered gradients, veins and light, converted to multicolour cells from the centre outwards: the flower opens.
- **Names** in proportional italics, made of sprites in the opened borders.
- **Music**: a slow waltz composed for each flower, with soft notes in tune when the petals open.

## Build

Needs [Kick Assembler](http://theweb.dk/KickAssembler/) (Java).

```
make KICKASS=/path/to/KickAss.jar
make d64                         # disk image (needs c1541)
make deploy ULTIMATE=<address>   # send to a C64 Ultimate (REST API)
```

`tools/` (Python 3, Pillow, VICE): prototypes of the flowers on the PC, screenshots, sound and stress tests.

## Credits

Code and music: Stéphan, with the help of Claude. Superformula: Johan Gielis, 2003. Lettering made from P052 and Z003 (URW++ base 35 fonts).
License: [GPL-3.0](LICENSE).

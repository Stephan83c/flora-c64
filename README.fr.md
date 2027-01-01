# FLORA : un herbier sans fin pour Commodore 64

*[English version](README.md)*

![Flora](docs/title.png)

Des fleurs qui poussent sous vos yeux sur un C64 d'origine à 1 MHz. La tige monte, les feuilles apparaissent, puis chaque couche de pétales
s'ouvre depuis le cœur. Pétales, feuilles et cœurs sont calculés en direct avec la [superformule](https://fr.wikipedia.org/wiki/Superformule)
de Johan Gielis, et tout est tiré au hasard : formes, couleurs, noms latins inventés et musique.

| | | |
|---|---|---|
| ![Anemera azurea](docs/azurea.png) | ![Heliantha carmina](docs/carmina.png) | ![Anemia borealis](docs/borealis.png) |
| ![Begonisia rosea](docs/rosea.png) | ![Violalia lutea](docs/lutea.png) | ![Anemera flammea et son papillon](docs/butterfly.png) |

## Lancer la démo

Télécharger `flora.prg` ou `flora.d64` dans la [dernière version](../../releases/latest).

- **C64 / C64 Ultimate** : charger le PRG ou la disquette, puis `RUN`.
- **VICE** : `x64sc flora.prg`

| Touche | |
|---|---|
| **ESPACE** ou feu (port 2) | fleur suivante |
| **S** | arrête ou relance le compte à rebours avant la fleur suivante |
| **M** | musique ou silence |

Le PAL (50 Hz) et le NTSC (60 Hz) sont détectés au démarrage. La version PAL tourne sur un C64 Ultimate et dans VICE ; la version 60 Hz n'a été
testée que dans VICE.

## Ce qu'il y a dedans

- **Pétales** : produits de deux superformules (logarithmes ajoutés), 9 familles : ronds, étoile, cœur, franges, fer de lance, rubans, corolle,
  hélice, longs et courts.
- **Feuilles** (7 familles) et **cœurs** (7 familles) sont aussi des superformules ; les graines, placées selon l'angle d'or, suivent le contour.
- **Papillon** : ailes dessinées par la superformule pour chaque fleur, puis changées en sprites ; il arrive en volant et se pose sur le cœur.
- **Lumière** : un anneau de lumière parcourt les pétales depuis le cœur, en changeant seulement les couleurs des cases.
- **Peinture** : image en 16 couleurs, dégradés tramés, nervures et lumière, convertie en cases multicolores du centre vers le bord : la fleur s'ouvre.
- **Noms** en italique proportionnelle, faits de sprites dans les bordures ouvertes.
- **Musique** : une valse lente composée pour chaque fleur, avec des notes douces et accordées quand les pétales s'ouvrent.

## Compiler

Il faut [Kick Assembler](http://theweb.dk/KickAssembler/) (Java).

```
make KICKASS=/chemin/KickAss.jar
make d64                          # disquette (demande c1541)
make deploy ULTIMATE=<adresse>    # envoi vers un C64 Ultimate (API REST)
```

`tools/` (Python 3, Pillow, VICE) : prototypes des fleurs sur PC, captures, essais de son et de robustesse.

## Crédits

Code et musique : Stéphan, avec l'aide de Claude. Superformule : Johan Gielis, 2003. Lettres tirées de P052 et Z003 (polices URW++ base 35).
Licence : [GPL-3.0](LICENSE).

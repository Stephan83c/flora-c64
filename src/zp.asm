// Zero page and variables
.pc = $02 "ZP" virtual
rnd:    .word 0
p0:     .byte 0           // products
p1:     .byte 0
p2:     .byte 0
ml:     .byte 0
mh:     .byte 0
mn:     .byte 0
t0:     .byte 0
t1:     .byte 0
t2:     .byte 0
t3:     .byte 0
it0:    .byte 0           // interrupt only
it1:    .byte 0
it2:    .byte 0
mt0:    .byte 0
frame:  .byte 0           // frame counters (IRQ)
frameh: .byte 0
skip:   .byte 0           // SPACE or fire was pressed
bp:     .word 0           // row of the picture
src:    .word 0
dst:    .word 0
scp:    .word 0
clp:    .word 0
cx:     .byte 0           // shape: centre, log of the radius, shadow
cy:     .byte 0
slog:   .byte 0
slogs:  .byte 0           // slog + shadow
shadow: .byte 0
rx:     .byte 0
ry:     .byte 0
dx:     .byte 0
dy:     .byte 0
lyv:    .byte 0
lxv:    .byte 0
u:      .byte 0
ang:    .byte 0
xp:     .byte 0
rbay:   .fill 4,0         // dither thresholds of the row
phase:  .byte 0
m:      .byte 0           // superformula
k1:     .byte 0
k2:     .byte 0
inv:    .byte 0           // 1 = negative n1: round petals
tmax:   .byte 0
n4:     .byte 0           // exponent n2 x 4 of the curve being computed
swv:    .byte 0           // swirl of the pixel
alt:    .byte 0           // every other petal is shorter
vein:   .byte 0           // 0 none, 1 thin, 2 throat of a bell
idx:    .byte 0
cc:     .byte 0           // conversion of a cell
cr:     .byte 0
c1:     .byte 0
c2:     .byte 0
c3:     .byte 0
best:   .byte 0
nlist_: .byte 0
hist:   .fill 16,0
cb:     .fill 16,0
list:   .fill 16,0
lp:     .word 0           // list of cells around a centre
cellx:  .byte 0
celly:  .byte 0
reach:  .byte 0
rampn:  .byte 0
layer:  .byte 0
layers: .byte 0
twist:  .byte 0
kind:   .byte 0
small:  .byte 0
fam:    .byte 0
green:  .byte 0
fx:     .byte 0           // flower
fy:     .byte 0
fs:     .byte 0
cnt:    .byte 0
tmp:    .byte 0
sx:     .word 0           // stem
svx:    .word 0
.errorif * > $100, "zero page full"

.pc = $c200 "Variables" virtual
PT:     .fill 256,0       // one petal: log(largest radius / radius) against its phase
PS:     .fill 256,0       // one petal: shading, signed
LRA:    .fill 256,0       // the same for every angle of the screen
SHA:    .fill 256,0       // with the light, + 64
RTL:    .fill 256,0       // level -> colour, low nibble
RTH:    .fill 256,0       // high nibble
TT:     .fill 256,0       // log2 of the superformula sum against the phase
SW0:    .fill 256,0       // swirl against log(edge / distance): none, one way, the other
SW1:    .fill 256,0
SW2:    .fill 256,0
stemx:  .fill 200,0
is_pal: .byte 0
.label seed0 = $02a7

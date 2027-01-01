//============================================================================
// FLORA: an endless herbarium of superformula flowers, painted live (multicolour bitmap, 1 MHz).
// Petals, leaves and names are all drawn at random. SPACE or fire (port 2): next flower.
//============================================================================
// Memory map ($01 = $35)
//  $0801-$577F code, tables, music   $5780 sprites   $5C00 screen   $6000 bitmap
//  $8000-$BE7F picture in 16 colours, 2 pixels per byte   $C000 font   $C200- variables (zp.asm)
// Shapes are drawn in the 16-colour picture, then "bloom" converts the cells from the centre outwards.
.encoding "screencode_upper"
.const SEED=$cff0
.const PIC=$8000
.const SCR=$5c00
.const BMP=$6000
.const P_LEAF=6
.const P_HEART=7
.const FAMILIES=9
.const LEAVES=7
.const HEARTS=7
.const SECONDS=20                // time to look at a finished flower
.const TITLE_RAMP=12*15-5*4
.const WING_RAMP=TITLE_RAMP+5
.const BFLY=$5300               // 16 sprites of the butterfly
.const R_GREEN=8*15              // ramps of the stems and leaves
#import "zp.asm"
// cells around a centre, nearest first; distance in cells
.var ofx=List()
.var ofy=List()
.var ld=List()
.for (var d=0;d<=160;d++) .for (var y=-12;y<=12;y++) .for (var x=-12;x<=12;x++) .if (x*x+y*y==d && ofx.size()<512) { .eval ofx.add(x)
  .eval ofy.add(y)
  .eval ld.add(floor(sqrt(d))) }
.const CELLS=ofx.size()

.pc = $0801 "BASIC"
:BasicUpstart(start)
.pc = $0820 "Code"
start:  sei
        cld
        ldx #$ff
        txs
        lda #0
        sta $d011                // screen off until the old picture is gone from the RAM
        sta $d015
        sta $d020
        sta skip
        sta frame
        sta frameh
        jsr seed_init
        lda #$7f
        sta $dc0d
        sta $dd0d
        lda $dc0d
        lda $dd0d
        lda #$35
        sta $01
        lda #0
        sta $d01a
        sta $d021
        lda $dd00
        and #$fc
        ora #2
        sta $dd00
        lda #$78                 // screen $5C00, bitmap $6000
        sta $d018
        lda #$18
        sta $d016
        lda $02a6
        sta is_pal
        ldx #4                   // already moved if the program is started again without loading
!:      lda upper,x
        cmp markc,x
        beq !same+
        jmp !moved+
!same:
        dex
        bpl !-
        ldx #0
!:      .for (var p=0;p<32;p++) {
        lda upper+p*256,x
        sta $e000+p*256,x        // the vectors, at the very end, are set later
        }
        inx
        beq !moved+
        jmp !-
!moved: jsr copy_font
        jsr clear_sprites
        jsr clear_screen
        jsr swirl_init
        lda #0
        sta $7fff                // shown in the opened borders
        jsr mus_init
        jsr irq_init
        lda #$3b
        sta d011v
        lda #0                   // first the presentation
        sta skip
        jsr clear_picture
        jsr title_page
        lda #0
        jsr wait_title
        jmp next
abort:  ldx #$ff                 // SPACE during the painting
        txs
next:   lda #0
        sta pollen_on
        jsr bfly_leave
        jsr name_out
        lda #7                   // the notes come down with the petals
        clc
        jsr mus_gliss
        jsr dissolve
        lda rnd                  // the next run differs as well
        sta SEED
        lda rnd+1
        sta SEED+1
plate:  lda #0
        sta skip
        jsr clear_picture
!:      lda #8                   // never the same colours twice in a row
        jsr rand_mod
        cmp fam
        beq !-
        sta fam
        lda #4
        jsr rand_mod
        sta t0
        asl
        asl
        adc t0
        adc #R_GREEN
        sta green
        jsr make_name
        jsr name_in
        lda #SECONDS
        sta secs
        lda #1                   // the menu stays from now on
        sta menu_on
        lda #2
        sta text_step
        jsr single
        lda #$ff
        sta pollen_on
        jsr light_init
        jsr bfly_build
!w:     jsr wait_frame           // SPACE jumps to "abort"
        jsr light_step
        lda secs                 // end of the countdown (see "menu")
        bne !w-
        jsr mus_request
        jmp next
markc:  .text "FLORA"
// messages of the presentation: credits, then how to start, twice, 4 seconds each
wait_title: {
        lda #4
        sta left
one:    lda left
        and #1
        tax
        jsr message
        lda #0
        sta frame
loop:   lda skip
        bne end
        ldy frame                // fade in, stay, fade out
        lda #3
        cpy #200
        bcs !+
        cpy #24
        bcs !set+
        tya
        lsr
        lsr
        lsr
        bpl !set+
!:      cpy #224
        bcs !gone+
        tya
        sbc #200-1
        lsr
        lsr
        lsr
        sta tmp
        lda #2
        sec
        sbc tmp
        bpl !set+
        lda #0
!set:   sta text_step
        jmp loop
!gone:  dec left
        bne one
end:    lda #0
        sta text_step
        rts
left:   .byte 0
}
// ------------------------------------------------------------------ one big flower, two leaves
single: lda #0
        sta small
        lda #9
        jsr rand_mod
        clc
        adc #76
        sta fx
        lda #87
        sta fy
        lda #206
        sta fs
        ldy #0
        jsr rand
        and #63
        bit rnd
        bpl !+
        eor #$ff
        dey
!:      sta svx
        sty svx+1
        lda #4
        jsr stem
        jsr new_leaf
        ldx #195                 // to the right, then to the left
        ldy #14
        lda #170
        jsr one_leaf
        ldx #190
        ldy #102
        lda #170
        jsr one_leaf
        jmp flower
// leaf of size A (+ 0..7) from line X, direction Y (+ 0..11)
one_leaf: {
        sta slog
        stx line_
        sty t3
        jsr rand
        and #7
        clc
        adc slog
        sta slog
        lda #12
        jsr rand_mod
        clc
        adc t3
        ldx line_
        jmp leaf
line_:  .byte 0
}
// family of the leaves of this plant: superformula with m = 2, times a second one for teeth or lobes
new_leaf: {
!:      lda #LEAVES
        jsr rand_mod
        cmp lkind
        beq !-                   // never the same twice in a row
        sta lkind
        rts
}
lkind:  .byte 0
//       lens  slender  toothed  lobed  wavy  broad  fern
lf_n:   .byte 4,4,4,4,4,3,4
lf_k:   .byte 13,19,10,8,10,8,9
lf_kb:  .byte 0,0,6,13,6,4,16
lf_nb:  .byte 1,1,1,2,2,1,1
lf_q:   .byte 1,1,10,5,6,14,9
// ------------------------------------------------------------------ stem, leaves
// stem of width A, from the flower fx,fy down to the ground with the lean svx; grows upwards
stem: { sta wid
        lda green
        jsr set_ramp
        lda #$80
        sta sx
        ldy fy
        lda fx
        sta sx+1
!:      lda sx+1
        sta stemx,y
        lda sx
        clc
        adc svx
        sta sx
        lda sx+1
        adc svx+1
        sta sx+1
        tya                      // straightens towards the ground
        lsr
        bcs !n+
        lda svx
        ora svx+1
        beq !n+
        lda svx+1
        bmi !m+
        dec svx
        jmp !n+
!m:     inc svx
        bne !n+
        inc svx+1
!n:     iny
        cpy #200
        bne !-
        ldy #199
row:    sty yy
        lda #0
        sta cnt
        lda stemx,y
        sec
        sbc #2
        sta xp
!p:     lda yy                   // threshold
        and #3
        asl
        asl
        sta tmp
        lda xp
        and #3
        ora tmp
        tay
        lda bay,y
        ldx cnt
        ldy wid
        cpy #3
        bne !+
        inx
        inx
        inx
        inx
!:      clc
        adc stem_l,x
        tax
        lda RTL,x
        ldx xp
        ldy yy
        jsr plot
        inc xp
        inc cnt
        lda cnt
        cmp wid
        bne !p-
        lda yy
        and #7
        bne !+
        jsr cells
!:      lda yy
        and #1
        bne !+
        jsr wait_frame
!:      ldy yy
        cpy fy
        beq !end+
        dey
        jmp row
!end:   rts
cells:  lda yy                   // the three cells around the stem
        lsr
        lsr
        lsr
        sta cr
        ldy yy
        lda stemx,y
        lsr
        lsr
        sec
        sbc #1
        sta cc
        lda #3
        sta cnt
!:      lda cc
        cmp #40
        bcs !+
        jsr convert
!:      inc cc
        dec cnt
        bne !--
        rts
wid:    .byte 0
yy:     .byte 0
stem_l: .byte 64+58,64+46,64+34,64+22,  64+58,64+42,64+26
}
wait_frame: lda skip
        beq !+
        jmp abort
!:      lda frame
!:      cmp frame
        beq !-
        rts
// leaf of direction A (256 = one turn) from line X of the stem; slog = log of half its length.
// It is the superformula with m = 2, one side of the vein in the light.
leaf:   stx ly
        pha
        lda stemx,x
        sta lx
        pla
// the same from the point lx, ly
leaf_xy: {
        sta dir
        lda #2
        sta m
        ldy lkind
        lda lf_n,y
        sta k2
        lda lf_k,y
        sta k1
        lda #0
        sta inv
        sta twist
        sta vein
        sta alt
        sta swirl
        jsr petal
        ldy lkind
        lda lf_kb,y
        beq !+
        sta ck
        lda lf_nb,y
        sta cn
        lda lf_q,y
        sta cq
        lda #1                   // round lobes, sharp gaps
        sta ci
        lda #0
        sta co
        jsr add_curve
!:      jsr shade
        lda dir
        asl
        eor #$ff
        clc
        adc #1
        sta phase
        jsr around
        ldx #0
!:      txa
        sec
        sbc dir
        tay
        lda leaf_s,y             // vein and upper side, for a leaf to the right
        ldy dir
        cpy #64
        bcc !+
        txa
        eor #$ff
        sec
        adc dir                  // mirrored for a leaf to the left
        tay
        lda leaf_s,y
!:      sta SHA,x
        inx
        bne !--
        ldx slog
        lda ex,x
        sta ml
        ldx dir
        lda sinb,x
        jsr smul
        sta tmp
        lda ly
        sec
        sbc tmp
        sta cy
        lsr ml
        lda cosb,x
        jsr smul
        clc
        adc lx
        sta cx
        lda green
        jsr set_ramp
        lda #3
        sta shadow
        lda #P_LEAF
        jsr draw_shape
        jmp bloom
dir:    .byte 0
}
lx:     .byte 0
ly:     .byte 0
// ------------------------------------------------------------------ the flower
flower: {
        lda fx
        sta cx
        lda fy
        sta cy
        lda fs
        sta slog
        lda #2                   // thin shadow: the outer petals touch the stem
        sta shadow
        jsr new_petal
        jsr rand
        sta phase
        lda #4                   // number of layers
        jsr pick
        ldx small                // small flowers: 3 at most
        beq !+
        cmp #4
        bcc !+
        lda #3
!:      sta layers
        lda #0
        sta layer
one:    jsr around               // phase comes back to its start: m x 256
        lda phase                // next layer: between the petals of this one
        clc
        adc #128
        sta phase
        lda layers               // outer colours, then inner colours
        lsr
        adc #0
        sta tmp
        ldx fam
        lda ramp_o,x
        ldy layer
        cpy tmp
        bcc !+
        adc #4                   // C = 1
!:      jsr set_ramp
        lda layer                // one flower in two changes its petals inside
        beq !+
        cmp tmp
        bne !+
        jsr rand
        bmi !+
        lda slog
        pha
        jsr new_petal
        pla
        sta slog
        jsr around
!:      lda kind
        jsr draw_shape
        lda small                // soft notes open with the petals, higher for the inner ones
        bne !quiet+
        lda layer
        sec
        jsr mus_gliss
!quiet: jsr bloom
        lda slog
        sec
        ldx rec
        sbc fam_t+20,x
        sta slog
        lda #5                   // wider between two layers of petals
        sta shadow
        inc layer
        lda layer
        cmp layers
        bne one

        ldx fam
        lda ramp_o,x
        clc
        adc #10
        jsr set_ramp
        lda small
        bne !no+
        jsr rand
        bmi !no+
        jsr stamens
        lda slog
        sec
        sbc #16
        sta slog
!no:    // heart, then its seeds on the golden angle
        lda #0
        sta swirl
        lda #16
        jsr rand_mod
        sta tmp
        ldx small
        lda slog
        sec
        sbc tmp
        sec
        sbc #4
        cmp h_min,x
        bcs !+
        lda h_min,x
!:      cmp #152
        bcc !+
        lda #152
!:      sta slog
        ldx #80                  // number of seeds, and how far apart
        lda #0
        bit rnd
        bpl !+
        ldx #40
        lda #16
!:      ldy small
        beq !+
        ldx #14
        lda #40
!:      jsr heart
        lda small
        bne !end+
        jsr rand                 // two flowers out of three: another heart inside
        cmp #85
        bcc !end+
        lda slog
        sec
        sbc #30
        cmp #84
        bcc !end+
        sta slog
        ldx fam
        lda ramp_o,x
        clc
        adc #5
        jsr set_ramp
        ldx #20
        lda #32
        jmp heart
!end:   rts
h_min:  .byte 124,80
ramp_o: .fill 8,i*15
}
// ------------------------------------------------------------------ families of petals
// A family not seen since the last turn of all of them, with its two curves and its pattern
new_petal: {
!:      lda #FAMILIES
        jsr rand_mod
        tax
        lda seen,x
        bne !-
        inc seen,x
        inc nseen
        ldy nseen
        cpy #FAMILIES
        bne !+
        stx tmp
        ldx #FAMILIES-1          // all seen: start again, without the last one
        lda #0
!z:     sta seen,x
        dex
        bpl !z-
        ldx tmp
        inc seen,x
        lda #1
        sta nseen
!:      txa
        asl
        asl
        asl
        sta rec
        asl
        adc rec                  // x 24
        sta rec
        lda #0
        jsr pick
        sta m
        lda #8
        jsr pick2
        sta k2
        lda #10
        jsr pick2
        sta k1
        ldx rec
        lda fam_t+12,x
        sta inv
        jsr petal
        ldx rec
        lda fam_t+13,x
        beq !one+
        sta cn
        lda fam_t+18,x
        sta ci
        lda fam_t+19,x
        sta co
        lda #14
        jsr pick2
        sta ck
        lda #16
        jsr pick2
        sta cq
        jsr add_curve
!one:   ldx rec
        lda fam_t+21,x
        sta vein
        lda fam_t+22,x           // swirl: one way or the other
        beq !+
        jsr rand
        and #1
        clc
        adc #1
!:      sta swirl
        ldx rec
        lda fam_t+23,x
        beq !+
        jsr rand
        and #7
        ora #16-8
        clc
        adc #6                   // 14 to 21
        and #$1e
!:      sta alt
        lda #0
        sta twist
        jsr rand
        and #3
        beq !+                   // 0 none, 1 one side lit, 2 the other
        tax
        dex
        beq !t+
        ldx #1
        bne !t2+
!t:     ldx #2
!t2:    stx twist
!:      jsr shade
        // pattern of the petals
!:      lda #6
        jsr rand_mod
        cmp kind
        beq !-                   // never the same twice in a row
        cmp #5
        bne !+
        ldx vein                 // no stripes across the streaks of a bell: it looked speckled
        cpx #2
        beq !-
!:      sta kind
        rts
seen:   .fill FAMILIES,0
nseen:  .byte 0
}
rec:    .byte 0
// one of the 4 (2) values of field A of the family
pick:   jsr pick_f
        and #3
        bpl !+
pick2:  jsr pick_f
        and #1
!:      clc
        adc rec
        adc pick_a
        tax
        lda fam_t,x
        rts
pick_f: sta pick_a
        jmp rand
pick_a: .byte 0
//       petals         layers     n2 x 4  4/|n1|  n1<0   second curve: n2 x 4, 4/|n1|, petals, n1<0, offset
//                                                        then step between layers, vein, swirl, long and short
fam_t:  .byte 5,6,8,10,   2,3,4,3,   2,3,   6,8,   1,    0, 0,0, 0,0, 0,0,     20,1,0,0    // round
        .byte 5,6,7,8,    2,3,2,3,   4,4,   6,8,   0,    0, 0,0, 0,0, 0,0,     22,1,0,0    // star
        .byte 5,5,6,7,    1,2,2,3,   2,2,   8,9,   1,    2, 3,4, 2,2, 1,0,     26,1,0,0    // heart
        .byte 5,6,7,8,    3,4,5,4,   3,3,   7,6,   1,    1, 2,3, 6,8, 1,0,     15,1,0,0    // fringe
        .byte 6,7,8,6,    2,3,3,2,   2,2,   8,7,   1,    4, 5,7, 1,1, 0,128,   20,1,0,0    // lance
        .byte 13,16,19,21, 2,3,3,2,  1,1,   9,11,  1,    0, 0,0, 0,0, 0,0,     16,0,0,0    // ribbon
        .byte 5,5,6,7,    1,1,1,1,   3,3,   2,3,   1,    2, 1,1, 2,2, 1,0,     46,2,0,0    // bell
        .byte 5,6,7,8,    1,2,3,2,   1,2,   9,8,   1,    0, 0,0, 0,0, 0,0,     24,0,1,0    // wheel
        .byte 8,10,12,10, 2,3,2,3,   2,2,   8,7,   1,    4, 0,6, 1,1, 0,128,   22,1,0,1    // long and short
swirl_init: ldx #0
!:      lda #0
        sta SW0,x
        lda swirl_t,x
        sta SW1,x
        eor #$ff
        clc
        adc #1
        sta SW2,x
        inx
        bne !-
        rts
// ------------------------------------------------------------------ the heart
// A superformula of its own, never a plain circle; X seeds on the golden angle, pushed inwards where
// the outline goes in; A = log of their spacing
heart: {
        stx cnt
        sta gap
!:      lda #HEARTS
        jsr rand_mod
        cmp last
        beq !-                   // never the same twice in a row
        sta last
        tay
        lda h_n,y
        sta k2
        lda h_k,y
        sta k1
        lda h_inv,y
        sta inv
        lda h_mr,y
        sta tmp
        lda h_m,y
        pha
        lda tmp
        jsr rand_mod
        sta tmp
        pla
        clc
        adc tmp
        sta m
        lda #0
        sta alt
        sta vein
        sta twist
        sta swirl
        jsr petal
        jsr shade
        jsr rand
        sta phase
        jsr around
        lda #P_HEART
        jsr draw_shape
        dec cnt
seed:   ldx cnt
        ldy seed_a,x
        lda slog
        clc
        adc gap
        sec
        sbc LRA,y
        tay
        lda ex,y
        sta ml
        lda seed_x,x
        jsr smul
        clc
        adc cx
        sta xp
        lda seed_y,x
        jsr smul
        clc
        adc cy
        tay
        lda cnt
        and #1
        tax
        lda rmp+3,x
        ldx xp
        jsr plot
        iny
        lda rmp+1
        jsr plot
        dec cnt
        bne seed
        jmp bloom
gap:    .byte 0
last:   .byte 0
//      star  daisy  clover  cog  starfish  soft polygon  rosette
h_m:    .byte 5,8,3,11,5,3,5
h_mr:   .byte 4,5,2,5,2,4,3      // m = h_m + 0..h_mr-1
h_n:    .byte 4,2,3,1,4,4,1
h_k:    .byte 6,5,8,3,10,4,5
h_inv:  .byte 0,1,1,1,0,0,1
}
// ring of anthers, on two radii
stamens: {
        lda #3
        jsr rand_mod
        tax
        lda steps,x
        sta st
        lda #0
        sta an
        sta odd
!l:     ldx slog
        lda odd
        eor #1
        sta odd
        beq !+
        txa
        sec
        sbc #11
        tax
!:      lda ex,x
        sta ml
        ldx an
        lda sinb,x
        jsr smul
        clc
        adc cy
        sta yy
        lsr ml
        lda cosb,x
        jsr smul
        clc
        adc cx
        tax
        ldy yy
        lda rmp+4
        jsr plot
        iny
        lda rmp+4
        jsr plot
        inx
        lda rmp+3
        jsr plot
        dey
        lda rmp+4
        jsr plot
        iny
        iny
        lda rmp+1
        jsr plot
        dex
        lda rmp+1
        jsr plot
        lda an
        clc
        adc st
        sta an
        bcc !l-
        rts
steps:  .byte 22,16,13
st:     .byte 0
an:     .byte 0
odd:    .byte 0
yy:     .byte 0
}
// ------------------------------------------------------------------ clearing
clear_picture: lda #0
        tax
!:      .for (var p=0;p<63;p++) sta PIC+p*256,x
        inx
        beq !+
        jmp !-
!:      rts
clear_screen: lda #0
        tax
!:      .for (var p=0;p<32;p++) sta BMP+p*256,x
        inx
        bne !-
!:      .for (var p=0;p<4;p++) {
        sta SCR+p*250,x
        sta $d800+p*250,x
        }
        inx
        cpx #250
        bne !-
        lda #0
        rts
// the picture crumbles: cells in the order of a 10-bit shift register
dissolve: {
        lda #1
        sta p0
        lda #0
        sta p1
!l:     lda p1
        sta dst+1
        lda p0
        asl
        rol dst+1
        asl
        rol dst+1
        asl
        rol dst+1
        sta dst
        lda dst+1
        cmp #>8000
        bcc !ok+
        bne !no+
        lda dst
        cmp #<8000
        bcs !no+
!ok:    lda dst+1
        adc #>BMP                // C = 0
        sta dst+1
        ldy #7
        lda #0
!:      sta (dst),y
        dey
        bpl !-
!no:    lda p0
        and #11
        bne !+
        lda frame
!w:     cmp frame
        beq !w-
!:      lsr p1
        ror p0
        bcc !+
        lda p1
        eor #2
        sta p1
        lda p0
        eor #$40
        sta p0
!:      lda p0
        cmp #1
        bne !l-
        lda p1
        bne !l-
        ldy #7                   // cell 0 is never reached
        lda #0
!:      sta BMP,y
        dey
        bpl !-
        rts
}
#import "random.asm"
#import "shape.asm"
#import "convert.asm"
#import "text.asm"
#import "tables.asm"
.errorif * > BFLY, "no room for the butterfly"
.pc = BFLY+$400 "Words"
words_g:
        :Genus()
.errorif * > SPRD, "no room for the words"
// Loaded where sprites, screen and bitmap will be, then moved to the RAM under the KERNAL
.pc = $5800 "Upper part"
upper:
.pseudopc $e000 {
mark:   .text "FLORA"
#import "music.asm"
#import "fonts.asm"
#import "title.asm"
#import "names.asm"
#import "butterfly.asm"
upper_end:
}
.errorif * > $77fa, "upper part too long"

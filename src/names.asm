.label dests=cb                  // zero page of "convert", free while a name is drawn
.function colp(i) { .return SPRN+floor(i/3)*64+mod(i,3) }
// Names in italics (top border) and menu (bottom border)
// message X of the presentation -> "line", which the IRQ shows
message: lda #0
        sta text_step
        txa                      // x 24
        beq !+
        lda #24
!:      tax
        ldy #0
!:      lda messages,x
        sta line,y
        inx
        iny
        cpy #24
        bne !-
        rts
messages: .text "STEPHAN 2027 WITH CLAUDE"
        .text "SPACE   ENTER THE GARDEN"
// Called by the IRQ, 50 or 60 times per second: keys, countdown, text of the menu.
// M: music on or off. S: stop (the flower stays) or start.
menu: { lda #$ef                 // M
        sta $dc00
        lda $dc01
        and #$10
        sta it0
        lda #$fd                 // S
        sta $dc00
        lda $dc01
        and #$20
        ora it0
        eor #$30
        ldx #$ff
        stx $dc00
        tax
        eor old
        stx old
        and old                  // new presses only
        sta it0
        and #$10
        beq !+
        lda mu_goal
        eor #15
        sta mu_goal
!:      lda menu_on
        bne !+
        jmp show
!:
        lda it0
        and #$20
        beq !+
        lda stopped
        eor #1
        sta stopped
!:      lda stopped              // countdown, once the flower is finished
        bne !+
        lda pollen_on
        beq !+
        dec ticks
        bne !+
        ldx #50
        lda is_pal
        bne !p+
        ldx #60
!p:     stx ticks
        lda secs
        beq !+
        dec secs
        lda #8                   // the digits first: they also change place from 10 to 9
        sta pos
!:      ldx #23                  // three characters per sprite: see menu_place
!:      lda model,x
        sta line,x
        dex
        bpl !-
        lda mu_goal
        bne !+
        ldx #4
!s:     lda muted_t,x
        sta line+3,x
        dex
        bpl !s-
!:      lda stopped
        beq !+
        ldx #4
!s:     lda start_t,x
        sta line+15,x
        dex
        bpl !s-
!:      lda secs                 // seconds: one or two digits
        ldx #'0'
!:      cmp #10
        bcc !+
        sbc #10
        inx
        bne !-
!:      ora #'0'
        cpx #'0'
        beq !one+
        stx line+9
        sta line+10
        bne show
!one:   sta line+9
show:   // four characters per frame from "line" to the sprites
        lda #4
        sta it1
!c:     ldx pos
        inx
        cpx #24
        bcc !+
        ldx #0
!:      stx pos
        lda #0
        sta from+2
        lda line,x
        asl
        asl
        asl
        rol from+2
        sta from+1
        lda from+2
        adc #>FONT               // C = 0: 64 characters
        sta from+2
        lda dest_l,x
        sta to+1
        lda dest_h,x
        sta to+2
        ldx #0
        ldy #0
from:   lda FONT,y
to:     sta SPRP,x
        inx
        inx
        inx
        iny
        cpy #8
        bne from
        dec it1
        bne !c-
        rts
model:  .text "M  MUSIC    S  STOP     "
start_t: .text "START"
muted_t: .text "MUTED"
old:    .byte $30
pos:    .byte 0
ticks:  .byte 50
dest_l: .fill 24, <(SPRP+floor(i/3)*64+mod(i,3))
dest_h: .fill 24, >(SPRP+floor(i/3)*64+mod(i,3))
}
// The menu on the screen, line Y: music at the left edge of the picture, stop or start next to
// the seconds, which are at the right edge. Keys in the colour of the flower, what is off in dark grey.
menu_place: {
        .for (var i=0;i<7;i++) sty $d001+2*i
        .for (var i=0;i<7;i++) {
        lda #(SPRP-$4000)/64+i
        sta SCR+$3f8+i
        }
        .const LEFT=24           // left edge of the picture
        .const RIGHT=252         // ends 22 pixels before the seconds
        lda #LEFT
        sta $d000
        lda #LEFT+14
        sta $d002
        lda #LEFT+38
        sta $d004
        ldx #<(344-16)           // right edge of the picture
        lda secs
        cmp #10
        bcs !+
        ldx #<(344-8)
!:      stx $d006
        ldy #$78                 // beyond 255: STOP or START, seconds
        lda #<(RIGHT+8)          // STOP is shorter than START: same distance from the seconds
        ldx stopped
        beq !+
        ldy #$68                 // (not the key of START)
        lda #RIGHT
!:      sty $d010
        sta $d008
        clc
        adc #14
        sta $d00a
        clc
        adc #24
        sta $d00c
        lda #$7f
        sta low_on
        lda age                  // the characters are there after a few frames
        cmp #12
        bcs !+
        inc age
        lda #0
        sta low_on
        rts
!:      ldx name_f
        lda name_cols+3,x
        sta $d027
        sta $d02b
        ldx #15
        stx $d02c
        stx $d02d
        lda mu_goal
        bne !+
        ldx #11
!:      stx $d028
        stx $d029
        lda #11                  // seconds: discreet
        sta $d02a
        rts
age:    .byte 0
}
line:   .fill 24,32
menu_on: .byte 0
stopped: .byte 0
secs:   .byte 0                  // seconds left
name_in: lda fam
        asl
        asl
        sta name_f
        lda #0
        sta name_t
        lda #1
        sta name_dir
        rts
name_out: lda #$ff
        sta name_dir
        rts
// word X of the list scp (words end with @) is added to "buf"
add_word: {
        ldy #0
!skip:  cpx #0
        beq !copy+
!:      lda (scp),y
        iny
        cmp #0
        bne !-
        dex
        jmp !skip-
!copy:  lda (scp),y
        beq !end+
        ldx line_n
        sta buf,x
        inc line_n
        iny
        bne !copy-
!end:   rts
}
line_n: .byte 0
buf:    .fill 32,0
.macro Words(list) {
        lda #<list
        sta scp
        lda #>list
        sta scp+1
        jsr add_word
}
// invented Latin name; the second word describes the colour
make_name: {
!:      lda name_t               // the last one has faded out
        bne !-
        sta line_n
        lda rnd                  // 13 bits of the state of "rand", plus the colours drawn just before:
        and #15                  // each of its 65535 states has a name of its own (tools/names.py)
        tax
        :Words(words_g)
        lda rnd+1
        and #7
        tax
        :Words(middle)
        lda rnd
        lsr
        lsr
        lsr
        lsr
        tax
        :Words(ending)
        ldx line_n
        lda #32
        sta buf,x
        inc line_n
        lda rnd+1                // 4 for each family of colours
        and #$18
        lsr
        lsr
        lsr
        sta t0
        lda fam
        asl
        asl
        ora t0
        tax
        :Words(epithet)
        ldx line_n
        lda #0
        sta buf,x
        lda #<buf
        ldx #>buf
        jmp draw_name
middle: .text "@OL@UR@AV@IM@EN@OD@IL@"
ending: .text "ARIA@ANTHA@IA@ELLA@INA@ERA@ISIA@ALIA@ULA@ORA@ETTA@ONIA@OSA@IDIA@ERIA@ICA@"
epithet: .text "ROSEA@CARMINA@RUBRA@BELLA@CAERULEA@AZUREA@MARINA@CYANEA@AUREA@LUTEA@SOLARIS@FLAVA@"
        .text "VIOLACEA@PURPUREA@LILACINA@REGIA@IGNEA@FLAMMEA@ARDENS@RUTILA@ALBA@NIVEA@CANDIDA@LACTEA@"
        .text "MAGICA@REGALIS@MIRABILIS@GRACILIS@GLACIALIS@BOREALIS@GELIDA@POLARIS@"
}
// placed after the sprites of the butterfly, see flora.asm
.macro Genus() {
genus:  .text "ROS@HELI@LILI@ASTR@CALEND@ORCH@MAGNOL@VIOL@CAMELL@DAHL@ANEM@NYMPH@BEGON@GENT@PRIMUL@CELEST@"
}
// text at A/X (capitals, ends with 0), centred on 192 pixels: first letter large, the others small
draw_name: {
        sta scp
        stx scp+1
        lda #0
        tax
!:      sta SPRN,x
        sta SPRN+256,x
        inx
        bne !-
        sta pen
        tay
!w:     jsr glyph                // width
        beq !+
        lda pen
        clc
        adc wid
        sta pen
        iny
        bne !w-
!:      lda #192
        sec
        sbc pen
        lsr
        sta pen
        ldy #0
!c:     jsr glyph
        bne !+
        rts
!:      cpx #$ff
        beq !space+
        sty place
        jsr blit
        ldy place
!space: lda pen
        clc
        adc wid
        sta pen
        iny
        bne !c-
// character Y: X = glyph ($FF = space), wid = width; Z = 1 at the end
glyph:  lda (scp),y
        beq !end+
        cmp #32
        beq !sp+
        tax
        dex
        cpy #0
        bne !+
        lda capi,x
        tax
!:      lda adv,x
        sta wid
        rts                      // never zero
!sp:    ldx #$ff
        lda #5
        sta wid
!end:   rts
// glyph X at column pen
blit:   lda #<glyphs
        sta src
        lda #>glyphs
        sta src+1
        lda pen
        clc
        adc brg,x
        sta tmp
        cpx #0
        beq !f+
!:      lda src
        clc
        adc #42
        sta src
        bcc !n+
        inc src+1
!n:     dex
        bne !-
!f:     lda tmp
        and #7
        sta sh
        lda tmp
        lsr
        lsr
        lsr
        tax
        .for (var i=0;i<3;i++) {
        lda colp_l+i,x
        sta dests+2*i
        lda colp_h+i,x
        sta dests+2*i+1
        }
        lda #0
        sta row
!r:     lda row
        asl
        tay
        lda (src),y
        sta t0
        iny
        lda (src),y
        sta t1
        lda #0
        sta t2
        ldx sh
        beq !+
!s:     lsr t0
        ror t1
        ror t2
        dex
        bne !s-
!:      lda row                  // rows are 3 bytes apart
        asl
        adc row
        tay
        .for (var i=0;i<3;i++) {
        lda t0+i
        ora (dests+2*i),y
        sta (dests+2*i),y
        }
        inc row
        lda row
        cmp #21
        bne !r-
        rts
pen:    .byte 0
wid:    .byte 0
sh:     .byte 0
row:    .byte 0
place:  .byte 0
colp_l: .fill 27, i<24 ? <colp(i) : <spare
colp_h: .fill 27, i<24 ? >colp(i) : >spare
}
spare:  .fill 64,0

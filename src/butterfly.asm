// The butterfly: wings drawn by the superformula in a corner of the picture (no longer needed once the
// flower is on the screen), turned into 4 x 4 sprites: four positions of the wings, 48 x 42 pixels.
// It flies in, rests on the heart, flies away, and comes back if the flower stays.
bfly_build: {
        lda #0                   // hidden while its sprites change
        sta bst
        sta bready
        ldx #54
!r:     lda rowl,x
        sta bp
        lda rowh,x
        sta bp+1
        ldy #14
        lda #0
!:      sta (bp),y
        dey
        bpl !-
        dex
        bpl !r-
        lda #12
        sta cx
        lda #21
        sta cy
        lda #0
        sta swirl
        sta shadow
        sta alt
        sta twist
        sta vein
        sta phase
        lda #4                   // four wings, round or notched
        sta m
        lda #2
        jsr rand_mod
        clc
        adc #1
        sta k2
        lda #3
        jsr rand_mod
        clc
        adc #8
        sta k1
        lda #1
        sta inv
        jsr petal
        lda #2
        sta cn
        lda #1
        sta ci
        jsr rand
        and #3
        sta ck
        jsr rand
        and #1
        clc
        adc #2
        sta cq
        jsr add_curve
        jsr shade
        jsr around
        ldx #128                 // the lower wings are smaller
!:      lda LRA,x
        clc
        adc #15
        sta LRA,x
        inx
        bne !-
        lda #153                 // dark edge, then the wings
        sta slog
        lda #WING_RAMP
        jsr set_ramp
        lda #P_LEAF
        jsr draw_shape
        lda #144
        sta slog
        lda #WING_RAMP+5
        jsr set_ramp
        lda #6
        jsr rand_mod
        jsr draw_shape
        // sprites: the same wings, narrower and narrower
        lda #0
        sta cnt                  // column of the map, 24 per position
        sta dst
        lda #>BFLY
        sta dst+1
frame_: lda #0
        sta cr
half:   lda #0
        sta cc                   // 3 x row in the sprite
row:    ldx cr
        lda rowl,x
        sta bp
        lda rowh,x
        sta bp+1
        ldx cnt
        lda cc
        sta xp
        jsr three
        lda cc
        clc
        adc #64
        sta xp
        jsr three
        ldx cr                   // body and feelers
        cpx #6
        bcc !nobody+
        cpx #31
        bcs !nobody+
        cpx #12
        bcc !+
        ldx #12
!:      ldy cc
        iny
        iny
        lda (dst),y
        and body_ml-6,x
        ora body_l-6,x
        sta (dst),y
        tya
        clc
        adc #62
        tay
        lda (dst),y
        and body_mr-6,x
        ora body_r-6,x
        sta (dst),y
!nobody: inc cr
        lda cc
        clc
        adc #3
        sta cc
        cmp #63
        bne row
        lda dst                  // lower half
        eor #$80
        sta dst
        bmi half
        inc dst+1
        lda cnt
        clc
        adc #24
        sta cnt
        cmp #96
        bne frame_
        ldx fam                  // colours that stand out on this flower
        lda col_d,x
        sta bcol
        lda col_w,x
        sta bcol+1
        lda col_l,x
        sta bcol+2
        lda fx                   // where it rests: the heart
        clc
        adc #32
        sta resty
        lda fy
        clc
        adc #29
        sta resty+1
        lda #20
        sta btime
        lda #1
        sta bready
        rts
// three bytes of four wide pixels; X = column of the map
three:  lda #3
        sta t2
!b:     lda #4
        sta t3
        lda #0
        sta tmp
!p:     asl tmp
        asl tmp
        ldy wing_x,x
        bmi !no+
        tya
        lsr
        tay
        lda (bp),y
        bcs !+
        lsr
        lsr
        lsr
        lsr
!:      and #3
        ora tmp
        sta tmp
!no:    inx
        dec t3
        bne !p-
        ldy xp
        lda tmp
        sta (dst),y
        inc xp
        dec t2
        bne !b-
        rts
//      rose blue gold violet fire white orchid ice
col_d:  .byte 9,9,6,9,6,9,9,2
col_w:  .byte 7,8,14,7,3,8,7,10
col_l:  .byte 1,7,1,1,1,7,1,1
body_l: .byte $10,$10,$04,$04,$01,$01,$01
body_ml: .byte $cf,$cf,$f3,$f3,$fc,$fc,$fc
body_r: .byte $04,$04,$10,$10,$40,$40,$40
body_mr: .byte $f3,$f3,$cf,$cf,$3f,$3f,$3f
}
// the flower goes: so does the butterfly
bfly_leave: {
        lda #0
        sta bready
        php
        sei
        lda bst
        beq !+
        cmp #3
        beq !+
        jsr leave
!:      plp
        rts
}
// interrupt: towards a place off the screen
leave:  jsr side
        sta btx
        jsr mrand
        and #63
        adc #66
        sta bty
        lda #3
        sta bst
        rts
side:   jsr mrand                // left or right, out of sight
        bmi !+
        lda #8
        rts
!:      lda #204
        rts
// interrupt, once per frame
bfly_move: {
        lda bst
        bne !here+
        lda bready
        beq !no+
        lda frame                // away: comes back after a while
        and #3
        bne !no+
        dec btime
        bne !no+
        jsr side
        sta bpos+1
        jsr mrand
        and #63
        adc #70
        sta bpos+3
        lda resty
        sta btx
        lda resty+1
        sta bty
        lda #1
        sta bst
!no:    rts
!here:  inc banim
        cmp #2
        bne fly
        lda banim                // at rest: slow wings
        lsr
        lsr
        lsr
        and #15
        tax
        lda slow,x
        sta bframe
        lda banim
        and #1
        bne !+
        dec btime
        bne !+
        jmp leave
!:      rts
fly:    lda banim
        lsr
        and #7
        tax
        lda quick,x
        sta bframe
        lda #0
        sta it2                  // becomes non-zero while far
        ldx #2
!axis:  txa
        lsr
        tay
        lda btx,y                // speed = distance / 32, limited
        sec
        sbc bpos+1,x
        tay
        clc
        adc #2
        cmp #5
        bcc !+
        inc it2
!:      tya
        bmi !m+
        cmp #24
        bcc !+
        lda #24
!:      ldy #0
        beq !go+
!m:     cmp #<-24
        bcs !+
        lda #<-24
!:      ldy #$ff
!go:    sty it1
        asl
        rol it1
        asl
        rol it1
        asl
        rol it1
        clc
        adc bpos,x
        sta bpos,x
        lda it1
        adc bpos+1,x
        sta bpos+1,x
        dex
        dex
        bpl !axis-
        lda it2
        beq arrived
        lda bphase               // fluttering: up and down, a little sideways
        clc
        adc #7
        sta bphase
        tay
        lda sinb,y
        ldx #2
        jsr sway
        lda bphase
        asl
        tay
        lda cosb,y
        ldx #0
        jsr sway
        jmp place
arrived: lda bst
        cmp #3
        beq !gone+
        lda #2
        sta bst
        lda #200                 // 8 seconds on the heart
        sta btime
        jmp place
!gone:  lda #0
        sta bst
        lda #90
        sta btime
        rts
sway:   sec
        sbc #128
        ldy #0
        bcs !+
        dey
!:      clc
        adc bpos,x
        sta bpos,x
        tya
        adc bpos+1,x
        sta bpos+1,x
        rts
// bpos (pixels / 2, + 32) -> sprite positions of the two halves
place:  lda bpos+1
        sec
        sbc #32
        ldy #0
        bcs !+
        dey
!:      sty it1
        sta it0
        lda bpos
        asl
        rol it0
        rol it1
        ldx #0
        jsr half
        lda it0
        clc
        adc #24
        sta it0
        bcc !+
        inc it1
!:      inx
half:   lda it1
        bmi !left+
        sta bsh,x
        lda it0
        sta bsl,x
        rts
!left:  lda it0                  // beyond the left edge: the line is 504 pixels long
        clc
        adc #<504
        sta bsl,x
        lda #1
        sta bsh,x
        rts
quick:  .byte 0,1,2,3,3,2,1,0
slow:   .byte 0,0,0,0,1,2,3,3,2,1,0,0,0,1,1,0
}
bst:    .byte 0                  // 0 away, 1 flying in, 2 at rest, 3 flying away
bready: .byte 0                  // its sprites are ready
btime:  .byte 0
banim:  .byte 0
bphase: .byte 0
bframe: .byte 0
bpos:   .word 0,0                // x, y, with fractions
btx:    .byte 0                  // where it goes
bty:    .byte 0
resty:  .byte 0,0
bcol:   .byte 0,0,0
bsl:    .byte 0,0
bsh:    .byte 0,0

// ------------------------------------------------------------------ light
// A ring of light runs over the flower from the heart: the colours of the cells become brighter, then
// come back. No drawing: only screen and colour RAM change.
.const KEEP_S=$a000              // copies of the colours, in the 16-colour picture (free at that time)
.const KEEP_C=$a400
light_init: {
        ldx #0
!:      .for (var p=0;p<4;p++) {
        lda SCR+p*250,x
        sta KEEP_S+p*250,x
        lda $d800+p*250,x
        sta KEEP_C+p*250,x
        }
        inx
        cpx #250
        bne !-
        lda fx
        lsr
        lsr
        sta cellx
        lda fy
        lsr
        lsr
        lsr
        sta celly
        lda #40
        sta lpause
        rts
}
// once per frame
light_step: {
        lda lpause
        beq !+
        dec lpause
        bne !no+
        lda #0
        sta lpos
        sta lpos+1
        sta lpos+2
        sta lpos+3
        lda #14                  // width of the ring, in frames
        sta lag
!no:    rts
!:      ldx #0                   // front: brighter
        jsr advance
        lda lag
        beq !+
        dec lag
        rts
!:      ldx #2                   // back: as before
        jsr advance
        bcc !+
        lda #200                 // next one in 4 seconds
        sta lpause
!:      rts
// next cells of the list, faster and faster; C = 1 at the end
advance: stx t3
        lda lpos,x
        sta lp
        lda lpos+1,x
        sta lp+1
        lsr                      // 2 + position / 32
        lda lp
        ror
        lsr
        lsr
        lsr
        lsr
        clc
        adc #2
        sta cnt
one:    lda lp+1
        cmp #>CELLS
        bcc !+
        lda lp
        cmp #<CELLS
        bcs !end+
!:      ldy lp
        lda lp+1
        beq !+
        lda cell_x+256,y
        ldx cell_y+256,y
        jmp !go+
!:      lda cell_x,y
        ldx cell_y,y
!go:    clc
        adc cellx
        cmp #40
        bcs !out+
        tay
        txa
        clc
        adc celly
        cmp #25
        bcs !out+
        tax
        lda scrl,x
        sta scp
        sta clp
        sta src
        sta dst
        lda scrh,x
        sta scp+1
        clc
        adc #>($d800-SCR)
        sta clp+1
        lda scrh,x
        clc
        adc #>(KEEP_S-SCR)
        sta src+1
        adc #>(KEEP_C-KEEP_S)
        sta dst+1
        lda (src),y
        ldx t3
        bne !+
        tax
        lda bright2,x
!:      sta (scp),y
        lda (dst),y
        ldx t3
        bne !+
        and #15
        tax
        lda bright2,x            // the high nibble, black, stays black
!:      sta (clp),y
!out:   inc lp
        bne !+
        inc lp+1
!:      dec cnt
        bne one
        clc
!end:   ldx t3
        lda lp
        sta lpos,x
        lda lp+1
        sta lpos+1,x
        rts
}
lpos:   .word 0,0
lag:    .byte 0
lpause: .byte 0

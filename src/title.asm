.const PLACES=12             // flowers of the wreath
.const TOP=64                // first line of the big word
// Presentation: the word Flora written in the middle of a wreath of small flowers
title_page: {
        lda #<title_s
        ldx #>title_s
        jsr draw_name
        lda #R_GREEN+5
        sta green
        lda #5                   // white
        sta fam
        jsr name_in
        ldx #0
        jsr message
        lda #3                   // the credits stay until the wreath is finished
        sta text_step
        jsr word_
        // leaves first, then the flowers, around an ellipse
        jsr new_leaf
        lda #8
        sta at
!:      jsr place
        lda at
        clc
        adc #58
        jsr one
        jsr place
        lda at
        sec
        sbc #72
        jsr one
        lda at
        clc
        adc #256/PLACES
        sta at
        bcc !-
        lda #1
        sta small
        lda #0
        sta at
        sta num
!f:     jsr place
        lda lx
        sta fx
        lda ly
        sta fy
        lda num
        and #1
        tax
        lda sizes,x
        sta fs
        lda #8
        jsr rand_mod
        sta fam
        jsr flower
        lda at
        clc
        adc #256/PLACES
        sta at
        inc num
        lda num
        cmp #PLACES
        bne !f-
        lda #0
        sta small
        rts
one:    ldx #136
        stx slog
        jmp leaf_xy
// point of the ellipse at angle "at" -> lx, ly
place:  ldx at
        lda #62
        sta ml
        lda cosb,x
        jsr smul
        clc
        adc #80
        sta lx
        lda #74
        sta ml
        lda sinb,x
        jsr smul
        sta tmp
        lda #100
        sec
        sbc tmp
        sta ly
        rts
at:     .byte 0
num:    .byte 0
sizes:  .byte 150,130
// the big word, lit from above, then shown from left to right as if written
word_:  lda #TITLE_RAMP
        jsr set_ramp
        lda #<bigt
        sta src
        lda #>bigt
        sta src+1
        lda #TOP
        sta yy
row:    lda #80-TW*2
        sta xx
        ldy #0
byte:   lda (src),y
        sta bits
        sty t3
        lda #4
        sta cnt
!p:     lda #0
        asl bits
        rol
        asl bits
        rol
        tax
        beq !no+
        lda edge,x
        cpx #3
        bne !+
        lda yy                   // body of the letters: gradient
        sec
        sbc #TOP
        lsr
        eor #$ff
        clc
        adc #64+62
!:      sta lev
        lda yy
        and #3
        asl
        asl
        sta tmp
        lda xx
        and #3
        ora tmp
        tay
        lda bay,y
        clc
        adc lev
        tax
        lda RTL,x
        ldx xx
        ldy yy
        jsr plot
!no:    inc xx
        dec cnt
        bne !p-
        ldy t3
        iny
        cpy #TW
        bne byte
        lda src
        clc
        adc #TW
        sta src
        bcc !+
        inc src+1
!:      inc yy
        lda yy
        cmp #TOP+TH
        bne row
        lda #(80-TW*2)/4
        sta cc
!c:     lda #TOP/8
        sta cr
!r:     jsr convert
        inc cr
        lda cr
        cmp #(TOP+TH)/8+1
        bne !r-
        jsr wait_frame
        jsr wait_frame
        inc cc
        lda cc
        cmp #20+TW/2+1
        bne !c-
        rts
edge:   .byte 0,64+18,64+34,0
xx:     .byte 0
yy:     .byte 0
bits:   .byte 0
lev:    .byte 0
title_s: .text "AN ENDLESS HERBARIUM"
        .byte 0
}

// Superformula petals and the filled polar shapes.
// r(phi) = ( |cos(m phi/4)|^n2 + |sin(m phi/4)|^n3 )^(-1/n1), n2 = n3 = k2/4 (at most 1), |n1| = 4/k1.
// The sum only depends on the phase m.phi/4, so one petal (256 phases) gives the curve for any m.
// Positive n1: pointed petals. Negative n1 (inv = 1): round petals with sharp gaps.

// 16 x 8 -> 24 bits: p2:p1:p0 = mh:ml * mn, with the quarter squares
mul168: lda mn
        sta a1+1
        sta a3+1
        sta a5+1
        sta a7+1
        eor #$ff
        sta a2+1
        sta a4+1
        sta a6+1
        sta a8+1
        ldy ml
        sec
a1:     lda sql1,y
a2:     sbc sql2,y
        sta p0
a3:     lda sqh1,y
a4:     sbc sqh2,y
        sta p1
        ldy mh
        sec
a5:     lda sql1,y
a6:     sbc sql2,y
        tax
a7:     lda sqh1,y
a8:     sbc sqh2,y
        sta p2
        txa
        clc
        adc p1
        sta p1
        bcc !+
        inc p2
!:      rts
// p2:p1:p0 = log number ml:mh x n2 (n4 / 4)
by_n2:  lda n4
        sta mn
        jsr mul168
        lsr p2
        ror p1
        ror p0
        lsr p2
        ror p1
        ror p0
        rts
// TT = 256 x log2( |cos|^n2 + |sin|^n2 ), 0..255, for a whole quarter wave; tmax = its middle
sum_table: {
        lda #128
        sta idx
point:  ldy idx
        lda lsinl,y
        sta ml
        lda lsinh,y
        sta mh
        jsr by_n2
        lda p0
        sta t0
        lda p1
        sta t1
        ldy idx
        lda lcosl,y
        sta ml
        lda lcosh,y
        sta mh
        jsr by_n2                // p0 = -log2(larger term), at most 128
        lda t0                   // log2(1 + 2^-d), d = difference
        sec
        sbc p0
        sta t0
        lda t1
        sbc p1
        ldx #0
        cmp #8
        bcs !far+
        lsr
        ror t0
        lsr
        ror t0
        lsr
        ror t0
        ldy t0
        ldx corr,y
!far:   txa
        sec
        sbc p0
        bcs !+
        lda #0
!:      ldx idx
        sta TT,x
        pha
        txa
        eor #$ff
        tax
        inx                      // 256 - idx
        pla
        sta TT,x
        dec idx
        lda idx
        cmp #$ff
        bne point
        lda TT+128
        sta tmax
        rts
}
// PT = PT + ck/32 x curve: two superformulas multiplied are two logs added.
// The curve is read at phase x cq + co; ci = 1: negative n1. At most 100.
add_curve: {
        lda cn
        sta n4
        jsr sum_table
        lda #0
        sta idx
        lda co
        sta phase
!l:     ldx phase
        lda TT,x
        ldy ci
        beq !+
        eor #$ff                 // tmax - log
        sec
        adc tmax
        bcs !+
        lda #0
!:      sta ml
        lda #0
        sta mh
        lda ck
        sta mn
        jsr mul168
        lda p0
        asl
        rol p1
        asl
        rol p1
        asl
        rol p1
        ldx idx
        lda p1
        clc
        adc PT,x
        cmp #100
        bcc !+
        lda #100
!:      sta PT,x
        lda phase
        clc
        adc cq
        sta phase
        inc idx
        bne !l-
        rts
}
cn:     .byte 0                  // curve: n2 x 4, 4 / |n1|, sign of n1, petals inside the petal, offset
ck:     .byte 0
ci:     .byte 0
cq:     .byte 0
co:     .byte 0
// new petal: first curve = n2 = k2/4, |n1| = 4/k1, inv
petal:  ldx #0
        txa
!:      sta PT,x
        inx
        bne !-
        sta co
        lda #1
        sta cq
        lda k2
        sta cn
        lda k1
        sta ck
        lda inv
        sta ci
        jmp add_curve
// PS: sides of the petal darker, one side lit, vein
shade: {
        lda m
        lsr
        lsr
        eor #$ff
        sec
        adc m
        sta t0                   // half width of the vein
        lda vein
        cmp #2
        bne !+
        lda #7
        sta t0
!:      ldy #0
each:   lda PT,y
        cmp #50
        bcc !s+
        lda #50
!s:     lsr
        eor #$ff
        clc
        adc #1
        ldx twist
        beq !t+
        dex
        beq !p+
        sec
        sbc twc,y
        jmp !t+
!p:     clc
        adc twc,y
!t:     sta PS,y
        lda vein
        beq !n+
        cmp #2
        bne !v+
        lda PS,y                 // bell: streaks out of the throat
        clc
        adc streak,y
        sta PS,y
!v:     tya
        ldx inv
        beq !+
        eor #$80
!:      cmp #$80                 // distance to the axis of the petal
        bcc !+
        eor #$ff
        adc #0
!:      cmp t0
        bcs !n+
        lda PS,y
        sec
        sbc #12
        sta PS,y
!n:     iny
        beq !+
        jmp each
!:
        rts
}
// one layer: the petal repeated m times from phase "phase", lit from the upper left
around: {
        ldx #0
        stx odd
!:      ldy phase
        lda odd
        and alt
        clc
        adc PT,y
        sta LRA,x
        lda PS,y
        clc
        adc light,x
        sta SHA,x
        tya
        clc
        adc m
        sta phase
        bcc !+
        lda odd
        eor #$ff
        sta odd
!:      inx
        bne !--
        rts
odd:    .byte 0
}
// ramp at offset A of "ramps" -> colours rmp and tables level -> colour
set_ramp: {
        tax
        ldy #0
!:      lda ramps,x
        sta rmp,y
        inx
        iny
        cpy #5
        bne !-
        ldy #0
!:      ldx bucket,y
        lda rmp,x
        sta RTL,y
        tax
        lda x16,x
        sta RTH,y
        iny
        bne !-
        rts
}
rmp:    .fill 5,0
// pixel of level Y + LIGHTing at angle "ang", column A; out of the shape: nothing
.macro Pixel(angle) {
        cmp #160
        bcs !out+
        sta xp
        lda ang
        .if (angle==1) {         // left, above: 128 - angle
        eor #$ff
        sec
        adc #128
        }
        .if (angle==2) {         // left, below
        eor #$80
        }
        .if (angle==3) {         // right, below
        eor #$ff
        clc
        adc #1
        }
        clc
        adc swv
        tay
        lda u
        sec
        sbc LRA,y
        bcc !out+
        sbc shadow
        bcc !dark+
        tax
        lda $ff00,x
        .eval profs.add(*-1)
        clc
        adc SHA,y
        sta tmp
        lda xp
        and #3
        tax
        lda tmp
        adc rbay,x
        tax
        lda xp
        lsr
        tay
        bcs !odd+
        lda (bp),y
        and #$0f
        ora RTH,x
        sta (bp),y
        bcc !out+
!odd:   lda (bp),y
        and #$f0
        ora RTL,x
        sta (bp),y
        bcs !out+
!dark:  lda xp
        lsr
        tay
        lda #$0f
        bcc !+
        lda #$f0
!:      and (bp),y
        sta (bp),y
!out:
}
.var profs=List()
// shape of centre cx,cy and log size slog, with the tables LRA and SHA; A = profile
draw_shape: {
        clc
        adc #>profiles
        sta pr0
        sta pr1
        sta pr2
        sta pr3
        lda slog
        clc
        adc shadow
        sta slogs
        tax
        lda ex,x
        sta ry
        lsr
        clc
        adc #1
        sta rx
        lda ry
        eor #$ff
        clc
        adc #1
        sta dy
        ldx swirl
        lda sw_page,x
        sta sw+2
row:    lda skip
        beq !+
        jmp abort
!:      lda dy
        clc
        adc cy
        cmp #200
        bcc !+
        jmp nextrow
!:      tay
        lda rowl,y
        sta bp
        lda rowh,y
        sta bp+1
        tya
        and #3
        asl
        asl
        tax
        .for (var i=0;i<4;i++) {
        lda bay+i,x
        sta rbay+i
        }
        lda dy
        bpl !+
        eor #$ff
        clc
        adc #1
!:      tax
        lda lgy,x
        sta lyv
        ldx rx
// one row: log distance and angle are the same on both sides of the centre
pix:    stx dx
        lda lgy+128,x            // log(2x): wide pixels
        cmp lyv
        bcc !steep+
        sta lxv
        sbc lyv
        tax
        lda slogs
        sec
        sbc lxv
        bcc !far+
        sbc hyp,x
        bcc !far+
        sta u
        lda atn,x
        bcs !a+
!far:   jmp next
!steep: sbc lyv                  // C = 0: one too low
        eor #$ff
        tax
        lda slogs
        sec
        sbc lyv
        bcc !far-
        sbc hyp,x
        bcc !far-
        sta u
        lda #64
        sbc atn,x
!a:     sta ang                  // angle in the first quarter
        ldx u
sw:     lda SW0,x
        sta swv
        lda dy
        bpl !+
        jmp up
!:
        lda dx
        beq !r+
        lda cx
        sec
        sbc dx
        :Pixel(2)
!r:     lda cx
        clc
        adc dx
        :Pixel(3)
        jmp next
up:     lda dx
        beq !r+
        lda cx
        sec
        sbc dx
        :Pixel(1)
!r:     lda cx
        clc
        adc dx
        :Pixel(0)
next:   ldx dx
        dex
        bmi nextrow
        jmp pix
nextrow: lda dy
        inc dy
        cmp ry
        beq !+
        jmp row
!:      rts
.label pr0=profs.get(0)
.label pr1=profs.get(1)
.label pr2=profs.get(2)
.label pr3=profs.get(3)
}
swirl:  .byte 0
sw_page: .byte >SW0,>SW1,>SW2
// colour A at column X, line Y (ignored out of the picture); X, Y preserved
plot: { cpx #160
        bcs !no+
        cpy #200
        bcs !no+
        sta pcol
        sty ty
        lda rowl,y
        sta bp
        lda rowh,y
        sta bp+1
        txa
        lsr
        tay
        bcs !odd+
        lda pcol
        asl
        asl
        asl
        asl
        sta pcol
        lda (bp),y
        and #$0f
        bcc !w+
!odd:   lda (bp),y
        and #$f0
!w:     ora pcol
        sta (bp),y
        ldy ty
!no:    rts
pcol:   .byte 0
ty:     .byte 0
}
// A = (A-128) * ml / 128, ml < 128, signed; ml, X preserved
smul: { sec
        sbc #128
        php
        bcs !+
        eor #$ff
        adc #1
!:      sta mn
        lda #0
        ldy #8
!:      lsr mn
        bcc !n+
        clc
        adc ml
!n:     ror
        dey
        bne !-
        asl
        plp
        bcs !+
        eor #$ff
        adc #1
!:      rts
}
// shows the shape just drawn, cell after cell, from its centre outwards: it opens
bloom: {
        ldx slogs
        lda ex,x
        lsr
        lsr
        lsr
        clc
        adc #2
        sta reach
        lda cx
        lsr
        lsr
        sta cellx
        lda cy
        lsr
        lsr
        lsr
        sta celly
        lda #0
        sta lp
        sta lp+1
cell:   lda skip
        beq !+
        jmp abort
!:      lda lp+1
        cmp #>CELLS
        bcc !+
        lda lp
        cmp #<CELLS
        bcs !end+
!:      ldy lp
        lda lp+1
        beq !+
        lda cell_d+256,y
        cmp reach
        bcs !end+
        lda cell_x+256,y
        ldx cell_y+256,y
        jmp !go+
!:      lda cell_d,y
        cmp reach
        bcs !end+
        lda cell_x,y
        ldx cell_y,y
!go:    clc
        adc cellx
        cmp #40
        bcs !no+
        sta cc
        txa
        clc
        adc celly
        cmp #25
        bcs !no+
        sta cr
        jsr convert
!no:    inc lp
        bne cell
        inc lp+1
        bne cell
!end:   rts
}

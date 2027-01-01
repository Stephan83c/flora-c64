// Cell cc,cr of the 16-colour picture -> multicolour bitmap: black + the 3 most frequent colours.
// From Superformula Worlds.
convert: {
        ldx cr
        lda cc
        asl
        clc
        adc cell_l,x
        sta src
        lda cell_h,x
        adc #0
        sta src+1
        lda scrl,x
        sta scp
        sta clp
        lda scrh,x
        sta scp+1
        clc
        adc #>($d800-SCR)
        sta clp+1
        lda cc
        sta dst
        lda #0
        sta dst+1
        asl dst
        asl dst
        asl dst
        rol dst+1
        lda dst
        clc
        adc bml,x
        sta dst
        lda dst+1
        adc bmh,x
        sta dst+1
        .for (var i=0;i<16;i++) {
        .if (i==8 || i==14) inc src+1
        ldy #<(floor(i/2)*80+mod(i,2))
        lda (src),y
        sta cb+i
        tax
        lda hin,x
        tax
        inc hist,x
        lda cb+i
        and #15
        tax
        inc hist,x
        }
        ldy #0                   // colours present, except black = background
        .for (var i=15;i>0;i--) {
        lda hist+i
        beq !+
        lda #i
        sta list,y
        iny
!:
        }
        lda #0
        sta c1
        sta c2
        sta c3
        sta hist
        cpy #4
        bcc !few+
        jmp many
!few:   cpy #0
        beq !coded+
        .for (var i=0;i<3;i++) {
        ldx list+i
        stx c1+i
        lda #0
        sta hist,x
        .for (var k=0;k<4;k++) {
        lda #(i+1)<<(6-2*k)
        sta code+16*k,x
        }
        cpy #i+1
        beq !coded+
        }
!coded: ldy cc
        ldx c1
        lda x16,x
        ora c2
        sta (scp),y
        lda c3
        sta (clp),y
        .for (var i=0;i<8;i++) {
        ldx cb+2*i
        ldy hin,x
        lda code,y
        ldy lon,x
        ora code+16,y
        ldx cb+2*i+1
        ldy hin,x
        ora code+32,y
        ldy lon,x
        ora code+48,y
        ldy #i
        sta (dst),y
        }
        rts
many:   sty nlist_
        .for (var i=0;i<3;i++) {
        jsr most
        stx c1+i
        .for (var k=0;k<4;k++) {
        lda #(i+1)<<(6-2*k)
        sta code+16*k,x
        }
        }
        ldy nlist_
!m:     dey
        bmi !end+
        sty t2
        ldx list,y
        lda hist,x
        beq !m-                  // one of the three
        lda #0
        sta hist,x
        lda x16,x
        sta t0
        tay
        lda dist,y               // black
        sta best
        lda #0
        sta t1
        .for (var i=0;i<3;i++) {
        lda c1+i
        ora t0
        tay
        lda dist,y
        cmp best
        bcs !+
        sta best
        lda #i+1
        sta t1
!:
        }
        ldy t1
        .for (var k=0;k<4;k++) {
        lda codes+4*k,y
        sta code+16*k,x
        }
        ldy t2
        jmp !m-
!end:   jmp !coded-
most:   lda #0                   // X = most frequent colour left, removed
        sta best
        ldy nlist_
        dey
!:      ldx list,y
        lda hist,x
        cmp best
        bcc !+
        beq !+
        sta best
        stx t1
!:      dey
        bpl !--
        ldx t1
        lda #0
        sta hist,x
        rts
codes:  .byte 0,64,128,192, 0,16,32,48, 0,4,8,12, 0,1,2,3
}

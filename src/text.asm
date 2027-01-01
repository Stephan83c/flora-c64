// Interrupts: name of the flower in the top border, pollen over the picture, formula in the
// bottom border (borders opened by the 24/25 rows trick), then the music.
.const FONT=$c000         // copy of the character ROM, 64 characters
.const SPRN=$5800         // name: 8 sprites
.const SPRP=$5a00         // formula: 8 sprites
.const SPRD=$5780         // pollen: 2 sprites

copy_font: lda #$33              // character ROM visible (interrupts are off)
        sta $01
        ldx #0
!:      lda $d000,x
        sta FONT,x
        lda $d100,x
        sta FONT+256,x
        inx
        bne !-
        lda #$35
        sta $01
        rts
irq_init: lda #<irq
        sta $fffe
        lda #>irq
        sta $ffff
        lda #<nmi                // RESTORE key
        sta $fffa
        lda #>nmi
        sta $fffb
        lda #0
        sta irqn
        sta $d01b
        sta $d01c
        sta $d01d
        sta $d017
        lda #$0b
        sta d011v
        sta $d011
        lda #5
        sta $d012
        lda #1
        sta $d01a
        lda #$ff
        sta $d019
        cli
        rts
irq:    pha
        txa
        pha
        tya
        pha
        ldx irqn                 // every handler sets the next line, THEN clears $D019
        beq irq_top
        dex
        bne !+
        jmp irq_pollen
!:      jmp irq_low
irq_end: pla
        tay
        pla
        tax
        pla
nmi:    rti

// 8 sprites side by side: a line of 24 characters
.macro TextLine(page) {
        .for (var i=0;i<8;i++) {
        lda #<(88+24*i)
        sta $d000+2*i
        sty $d001+2*i
        lda #(page-$4000)/64+i
        sta SCR+$3f8+i
        stx $d027+i
        }
        lda #$80
        sta $d010
}
irq_top: lda d011v               // line 5
        sta $d011
        lda #51
        sta $d012
        lda #$ff
        sta $d019
        inc irqn
        ldy #28
        lda is_pal
        bne !+
        ldy #30
!:      :TextLine(SPRN)
        lda name_dir             // the name appears from left to right, and fades out
        beq !n+
        bmi !o+
        lda name_t
        cmp #64
        bcs !n+
        inc name_t
        bne !n+
!o:     lda name_t
        beq !n+
        dec name_t
        beq !n+
        dec name_t
!n:     .for (var i=0;i<8;i++) {
        lda name_t
        sec
        sbc #i*4
        bcs !+
        lda #0
!:      lsr
        lsr
        lsr
        cmp #3
        bcc !+
        lda #3
!:      ora name_f
        tax
        lda name_cols,x
        sta $d027+i
        }
        lda #$ff
        sta $d015
        jmp irq_end
// black, then three steps, for each family
name_cols: .byte 0,2,4,10,  0,6,14,3,  0,9,8,7,  0,6,4,14,  0,2,8,7,  0,11,12,1,  0,6,4,10,  0,11,14,13
name_f: .byte 0                  // family x 4
name_t: .byte 0
name_dir: .byte 0                // 1 appears, $FF fades out

irq_pollen: {                    // line 51
        lda #238
        sta $d012
        lda #$ff
        sta $d019
        inc irqn
        ldx #7
        ldy #14
!:      cpx #4                   // the butterfly takes four sprites
        bcs !p+
        lda bst
        bne butterfly
!p:     lda poy,x
        sta $d001,y
        lda pox,x                // x / 2
        asl
        sta $d000,y
        rol $d010                // from sprite 7 down to 0
        lda poy,x
        lsr
        lsr
        lsr
        sta it0
        txa
        pha
        ldx it0
        lda po_glow,x
        sta it0
        pla
        tax
        lda it0
        sta $d027,x
        txa
        and #1
        clc
        adc #(SPRD-$4000)/64
        sta SCR+$3f8,x
        dey
        dey
        dex
        bpl !-
        lda pollen_on
        sta $d015
        jmp irq_end
butterfly:
        lda #$0f
        sta $d01c
        lda bsh                  // 2 x 2 sprites: $D010 has four bits already
        lsr
        lda bsh+1
        rol
        sta it0                  // right, left
        asl
        asl
        ora it0
        sta it0
        lda $d010
        asl
        asl
        asl
        asl
        ora it0
        sta $d010
        lda bsl
        sta $d000
        sta $d004
        lda bsl+1
        sta $d002
        sta $d006
        lda bpos+3
        sta $d001
        sta $d003
        clc
        adc #21
        sta $d005
        sta $d007
        lda bframe
        asl
        asl
        adc #(BFLY-$4000)/64
        tax
        .for (var i=0;i<4;i++) {
        stx SCR+$3f8+i
        inx
        }
        lda bcol
        sta $d025
        lda bcol+2
        sta $d026
        lda bcol+1
        .for (var i=0;i<4;i++) sta $d027+i
        lda pollen_on
        ora #$0f
        sta $d015
        jmp irq_end
}
irq_low: {                       // line 238
        lda #0
        sta irqn
        sta $d01c
        lda #5
        sta $d012
        lda #$ff
        sta $d019
        ldy #254
        lda is_pal
        bne !+
        ldy #250
!:      lda menu_on
        beq !+
        jsr menu_place
        jmp !w+
!:      ldx text_step
        lda greys,x
        tax
        :TextLine(SPRP)
        lda #$ff
        sta low_on
!w:     lda $d012                // 24 rows at line 248: the border never closes
        cmp #248
        bcs !+
        cmp #236                 // late by more than a frame: do not wait
        bcs !w-
!:      lda d011v
        and #$f7
        sta $d011
        lda low_on
        sta $d015
        inc frame
        bne !+
        inc frameh
!:      // pollen: rises and sways
        ldx #7
!p:     lda poyl,x
        sec
        sbc pospeed,x
        sta poyl,x
        lda poy,x
        sbc #0
        sta poy,x
        cmp #62                  // lower than the handler at line 51, which sets the sprites
        bcs !+
        lda #213                 // back to the bottom, somewhere else
        sta poy,x
        jsr mrand
        and #127
        adc #24
        sta pobase,x
!:      lda frame
        lsr
        clc
        adc pophase,x
        tay
        lda sinb,y
        lsr
        lsr
        lsr
        clc
        adc pobase,x
        sta pox,x
        dex
        bpl !p-
        // keyboard: remember a new press
        lda #$7f
        sta $dc00
        lda $dc01
        ldx #$ff
        stx $dc00
        and $dc00
        and #$10
        bne !up+
        lda keyold
        bne !k+
        lda #1
        sta keyold
        sta skip
        bne !k+
!up:    lda #0
        sta keyold
!k:     jsr menu
!m:     jsr bfly_move
        jsr mus_play
        jmp irq_end
}
irqn:   .byte 0
d011v:  .byte $0b
text_step: .byte 0               // brightness of the message: 0 to 3
greys:  .byte 0,11,12,15
keyold: .byte 1
low_on: .byte 0                  // sprites of the bottom line
pollen_on: .byte 0
poy:    .fill 8,70+i*18
poyl:   .fill 8,0
pox:    .fill 8,0
pobase: .byte 40,120,64,140,30,96,76,110
pophase: .fill 8,i*37
pospeed: .byte 60,95,75,120,50,85,105,68
po_glow: .fill 32, i<8 ? 0 : (i<10 ? 9 : (i<12 ? 8 : (i<20 ? 7 : (i<23 ? 10 : (i<25 ? 8 : 9)))))

clear_sprites: lda #0
        tax
!:      sta SPRN,x
        sta SPRN+256,x
        sta SPRP,x
        sta SPRP+256,x
        inx
        bne !-
        ldx #127
!:      sta SPRD,x
        dex
        bpl !-
        lda #$60                 // pollen grains: 2 x 2, and a small cross
        sta SPRD
        sta SPRD+3
        lda #$40
        sta SPRD+64
        sta SPRD+64+6
        lda #$e0
        sta SPRD+64+3
        rts

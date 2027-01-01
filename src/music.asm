.const HOLD=$80
// A slow waltz composed for the flowers: bass (voice 1, triangle), soft bells (voice 2, filtered triangle) and
// flute (voice 3, triangle). Called once per frame by the IRQ, which has its own generator (mrand).
// The bells also play a few notes in the current chord when petals open: see mus_gliss.
// Zero page shared with the rest of the IRQ (menu, pollen): nothing in it lasts until the next call.
.label mdeg=it1
.label mtm=it2
.label mv=mt0

mus_init: ldx #$18
        lda #0
!:      sta $d400,x
        dex
        bpl !-
        sta mu_bar
        sta mu_gl
        sta mu_gate
        sta mu_vol
        sta mu_step
        lda #30
        sta mu_tick
        lda #$1f                 // bass: no attack, long decay
        sta $d405
        lda #$0a
        sta $d406
        lda #$0a                 // bells
        sta $d40c
        lda #$09
        sta $d40d
        lda #$57                 // flute: soft attack
        sta $d413
        lda #$99
        sta $d414
        lda #$22                 // only the bells go through the filter
        sta $d417
        lda #15
        sta mu_goal
        jsr rand
        sta mr
        jsr rand
        ora #1                   // never zero
        sta mr+1
        lda #12
        jsr rand_mod
        sta mu_key
// the main program asks for another tune; it starts after the current bar
mus_request: lda #1
        sta mu_new
        rts
// glissando: A = first note of the scale of chord notes (0..15), C = 1: upwards, 0: downwards
mus_gliss: {
        php
        sei
        sta mu_gi
        lda #0
        rol
        sta mu_gup
        lda #1
        sta mu_gt
        lda #5
        sta mu_gl
        plp
        rts
}
mrand:  lda mr+1
        lsr
        lda mr
        ror
        eor mr+1
        sta mr+1
        ror
        eor mr
        sta mr
        eor mr+1
        sta mr+1
        eor mr
        rts
compose: {
        lda #0
        sta mu_new
        sta mu_bar
        jsr mrand                // neighbouring key
        and #3
        tax
        lda mu_key
        clc
        adc modul,x
        cmp #12
        bcc !+
        sbc #12
!:      sta mu_key
        jsr mrand                // major, or lydian one time in four
        and #3
        tax
        lda scales,x
        sta mu_mode
        jsr mrand
        and #3
        clc
        adc #13                  // 13 to 16 frames per eighth note
        sta mu_len
        jsr mrand
        and #$18
        sta mu_prog
        jsr mrand
        and #3
        sta mu_arp
        // two phrases of two bars, used as A A B A, then B A B A, then silence
!:      jsr mrand
        and #7
        sta mu_a
        jsr mrand
        and #7
        cmp mu_a
        beq !-
        sta mu_b
        rts
modul:  .byte 0,5,7,9
scales: .byte 0,0,0,7
}
// X = note of degree mdeg (-14..) above the chord, plus A semitones
note:   clc
        adc mu_key
        sta mtm
        lda mu_key               // keys from -5 to 6: the flute stays in the middle
        cmp #7
        bcc !+
        lda mtm
        sbc #12
        sta mtm
!:      lda mtm
        sec
        sbc #24
        sta mtm
        lda mdeg
        clc
        adc mu_chord
        clc
        adc #14
!:      cmp #7
        bcc !+
        sbc #7
        tax
        lda mtm
        clc
        adc #12
        sta mtm
        txa
        jmp !-
!:      clc
        adc mu_mode
        tax
        lda modes,x
        clc
        adc mtm
!:      cmp #96
        bcc !+
        sbc #12
        bcs !-
!:      ldx is_pal
        bne !+
        adc #96                  // 60 Hz: other clock, second half of the table (C = 0)
!:      tax
        rts
// soft bell: triangle, round attack, long decay
bell:   lda #0
        sta mu_gg
        lda #$3a
        sta $d40c
        lda freql,x
        sta $d407
        lda freqh,x
        sta $d408
        lda #$10
        sta $d40b
        lda #$11
        sta $d40b
        lda #$40
        sta mu_cut
        rts
// note of the glissando: triangle with a slow attack, released before its peak: a breath more than a string
petal_note: lda #$60
        sta $d40c
        lda freql,x
        sta $d407
        lda freqh,x
        sta $d408
        lda #$10
        sta $d40b
        lda #$11
        sta $d40b
        lda #3
        sta mu_gg
        lda #$38
        sta mu_cut
        rts

mus_play: {
        lda is_pal
        bne !+
        dec mu_skip              // 60 Hz: one call in six skipped
        bne !+
        lda #6
        sta mu_skip
        rts
!:      inc mfr
        lda mfr                  // volume: slow fades
        and #3
        bne !v+
        lda mu_vol
        cmp mu_goal
        beq !v+
        bcc !u+
        dec mu_vol
        bcs !v+
!u:     inc mu_vol
!v:     lda mu_vol
        ora #$10                 // low-pass
        sta $d418
        lda mu_cut
        cmp #$20
        bcc !+
        sbc #2
        sta mu_cut
!:      sta $d416
        lda mu_gg                // end of a soft note
        beq !+
        dec mu_gg
        bne !+
        lda #$10
        sta $d40b
!:      // glissando
        lda mu_gl
        beq !g+
        dec mu_gt
        bne !g+
        lda #7
        sta mu_gt
        dec mu_gl
        ldy mu_gi
        lda gl_deg,y
        sta mdeg
        lda #36
        jsr note
        jsr petal_note
        lda mu_gi
        ldx mu_gup
        beq !d+
        clc
        adc #1
        bne !s+
!d:     sec
        sbc #1
        bcs !s+
        lda #0
!s:     and #15
        sta mu_gi
!g:     // flute: end of the note, vibrato (3 cents) on the long ones
        lda mu_gate
        beq !+
        dec mu_gate
        bne !+
        lda #$10
        sta $d412
!:      lda mu_age
        cmp #24
        bcs !vib+
        inc mu_age
        bne !tick+
!vib:   lda mfr
        lsr
        lsr
        and #3
        tay
        lda mu_f3+1
        lsr
        cpy #1
        beq !up+
        cpy #3
        beq !down+
        lda #0
!up:    clc
        adc mu_f3
        sta $d40e
        lda mu_f3+1
        adc #0
        sta $d40f
        jmp !tick+
!down:  sta mtm
        lda mu_f3
        sec
        sbc mtm
        sta $d40e
        lda mu_f3+1
        sbc #0
        sta $d40f
!tick:  dec mu_tick
        beq !step+
        rts

!step:  lda mu_step
        bne !nobar+
        lda mu_new
        beq !+
        jsr compose
!:      lda mu_bar
        and #7
        ora mu_prog
        tax
        lda progs,x
        sta mu_chord
        lda #0                   // bass: root, then the fifth in the middle of the bar
        beq !bass+
!nobar: cmp #3
        bne !nobass+
        lda mu_bar
        lsr
        bcc !nobass+
        lda #4
!bass:  sta mdeg
        lda #24
        jsr note
        lda freql,x
        sta $d400
        lda freqh,x
        sta $d401
        lda #$10
        sta $d404
        lda #$11
        sta $d404
!nobass:
        lda mu_gl                // bells, unless petals are opening
        bne !flute+
        lda mu_bar               // another pattern every four bars
        lsr
        lsr
        clc
        adc mu_arp
        and #3
        sta mtm
        asl
        adc mtm
        asl
        asl                      // x 12: two bars
        adc mu_step
        tax
        lda mu_bar
        lsr
        bcc !+
        txa
        adc #5                   // C = 1: second bar
        tax
!:      lda arps,x
        bmi !flute+
        sta mdeg
        lda #36
        jsr note
        jsr bell
!flute: // phrase of this pair of bars
        lda mu_bar
        lsr
        and #15
        tax
        lda plan,x
        beq !end+                // silence
        cmp #2
        lda mu_a
        bcc !+
        lda mu_b
        bcs !p+
!:
!p:     sta mtm                  // phrase x 12 + step
        asl
        adc mtm
        asl
        asl
        sta mtm
        lda mu_bar
        lsr
        lda mu_step
        bcc !+
        adc #5                   // C = 1: second bar
!:      adc mtm
        tax
        lda phrases,x
        cmp #HOLD
        beq !end+
        sta mdeg
        lda #0                   // length until the next note: 1 to 6 steps
        tay
!:      iny
        inx
        cpy #6
        beq !+
        lda phrases,x
        cmp #HOLD
        beq !-
!:      lda #0
!:      clc
        adc mu_len
        dey
        bne !-
        sec
        sbc #4                   // short breath
        sta mu_gate
        lda #48
        jsr note
        lda freql,x
        sta mu_f3
        sta $d40e
        lda freqh,x
        sta mu_f3+1
        sta $d40f
        lda #0
        sta mu_age
        lda #$10
        sta $d412
        lda #$11
        sta $d412
!end:   lda mu_len
        sta mu_tick
        ldx mu_step              // the last eighth note of a bar lingers a little
        cpx #5
        bne !+
        inc mu_tick
        inc mu_tick
!:      inx
        cpx #6
        bne !+
        inc mu_bar
        ldx #0
!:      stx mu_step
        rts
}
//            A A B A   B A B A   pause   A A B A   pause       (two bars each, 0 = bells alone)
plan:   .byte 0,1,1,2,  1,2,1,0,  0,1,2,1,  1,2,1,0
// twelve eighth notes, degrees above the root of the chord
phrases: .byte 4,HOLD,HOLD,2,HOLD,4,      7,HOLD,HOLD,HOLD,HOLD,HOLD
        .byte 2,HOLD,3,4,HOLD,2,          4,HOLD,HOLD,HOLD,HOLD,HOLD
        .byte 7,HOLD,6,4,HOLD,HOLD,       2,HOLD,4,HOLD,HOLD,HOLD
        .byte 4,5,4,2,HOLD,HOLD,          4,HOLD,HOLD,HOLD,HOLD,HOLD
        .byte 0,HOLD,2,4,HOLD,7,          9,HOLD,7,HOLD,HOLD,HOLD
        .byte 7,HOLD,HOLD,9,HOLD,7,       4,HOLD,HOLD,HOLD,HOLD,HOLD
        .byte 4,HOLD,7,HOLD,6,4,          2,HOLD,HOLD,HOLD,HOLD,HOLD
        .byte 2,4,HOLD,7,HOLD,HOLD,       4,HOLD,2,HOLD,HOLD,HOLD
        .byte 0                  // end of the last phrase
// accompaniment: two bars, few notes and a lot of air (six plucked notes per bar were tiring)
arps:   .byte HOLD,HOLD,4,HOLD,7,HOLD,      HOLD,HOLD,9,HOLD,HOLD,HOLD
        .byte HOLD,HOLD,7,HOLD,HOLD,HOLD,   HOLD,HOLD,4,HOLD,HOLD,HOLD
        .byte HOLD,HOLD,4,HOLD,HOLD,9,      HOLD,HOLD,HOLD,HOLD,7,HOLD
        .byte HOLD,HOLD,2,HOLD,4,HOLD,      HOLD,HOLD,7,HOLD,4,HOLD
// notes of the chord, for the glissando
gl_deg: .byte 0,2,4,7,9,11,14,16,18,21,23,25,28,25,23,21
// degrees of the chords (-3 to 3), eight bars
progs:  .byte 0,<-2,3,<-3,  0,<-2,1,<-3
        .byte 0,2,3,<-3,    <-2,3,1,<-3
        .byte 0,3,0,<-3,    <-2,3,<-3,0
        .byte 0,<-3,<-2,3,  0,3,1,<-3
modes:  .byte 0,2,4,5,7,9,11,  0,2,4,6,7,9,11    // major, lydian
.function sidf(n,clk) { .return min(65535,round(16.3516*pow(2,n/12)*16777216/clk)) }
freql:  .fill 96, <sidf(i,985248)
        .fill 96, <sidf(i,1022727)
freqh:  .fill 96, >sidf(i,985248)
        .fill 96, >sidf(i,1022727)
mr:     .word 1
mfr:    .byte 0                  // frame counter: must NOT be in it0..mt0
mu_new: .byte 0
mu_key: .byte 0
mu_mode: .byte 0
mu_len: .byte 14
mu_prog: .byte 0
mu_arp: .byte 0
mu_a:   .byte 0
mu_b:   .byte 0
mu_chord: .byte 0
mu_bar: .byte 0
mu_step: .byte 0
mu_tick: .byte 0
mu_skip: .byte 6
mu_cut: .byte $20
mu_gate: .byte 0
mu_age: .byte 0
mu_f3:  .word 0
mu_vol: .byte 0                  // volume, and the one it goes to (M key)
mu_goal: .byte 15
mu_gl:  .byte 0                  // glissando: notes left, place, direction, timer
mu_gi:  .byte 0
mu_gup: .byte 0
mu_gt:  .byte 0
mu_gg:  .byte 0                  // frames before the release of a soft note

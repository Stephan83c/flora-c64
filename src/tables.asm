// ------------------------------------------------------------------ tables
.function log2(v) { .return log(v)/log(2) }
.function clamp(v,a,b) { .return max(a,min(b,v)) }
bay:    .byte 0,8,2,10, 12,4,14,6, 3,11,1,9, 15,7,13,5
// colours, dark to bright: outer petals, inner petals, heart (8 families)
ramps:  .byte 0,2,4,10,15,  0,2,4,10,1,   0,9,8,7,1      // rose
        .byte 0,6,14,3,1,   0,6,4,14,3,   0,9,8,7,1      // blue
        .byte 0,9,8,7,1,    0,2,8,7,7,    0,9,2,8,10     // gold
        .byte 0,6,4,14,3,   0,6,4,10,15,  0,9,8,7,1      // violet
        .byte 0,2,2,8,7,    0,9,2,10,7,   0,11,9,8,7     // fire
        .byte 0,11,14,15,1, 0,4,10,15,1,  0,9,8,7,1      // white
        .byte 0,6,4,4,10,   0,4,10,15,1,  0,5,13,7,1     // orchid
        .byte 0,6,14,3,13,  0,11,14,3,1,  0,2,4,10,7     // ice
        .byte 0,9,5,5,13,   0,11,5,13,7,  0,6,5,3,13,  0,9,5,13,7   // leaves
        .fill 20,0
        .byte 0,4,10,15,1                                // title
        .byte 1,1,1,1,1,  1,1,2,2,3                      // butterfly: bits of the sprites
x16:    .fill 16,i*16
// the same colours in a brighter light, for two nibbles at a time
.var br=List().add(0,1,10,1,14,13,14,1,7,8,15,12,15,1,3,1)
bright2: .fill 256, br.get(i>>4)*16+br.get(i&15)
// column of the wings for the 24 columns of each position; $FF = empty
.var ws=List().add(1,0.78,0.5,0.24)
.function wing(c,s) { .var x=round(11.5+(c-11.5)/s)
  .return x<0 || x>23 ? 255 : x }
wing_x: .fill 96, wing(mod(i,24),ws.get(floor(i/24)))
code:   .fill 64,0               // colour -> bits, for each of the 4 pixels of a byte
rowl:   .fill 200, <(PIC+i*80)
rowh:   .fill 200, >(PIC+i*80)
cell_l: .fill 25, <(PIC+i*640)
cell_h: .fill 25, >(PIC+i*640)
bml:    .fill 25, <(BMP+i*320)
bmh:    .fill 25, >(BMP+i*320)
scrl:   .fill 25, <(SCR+i*40)
scrh:   .fill 25, >(SCR+i*40)
seed_x: .fill 80, 128+round(63*sqrt(i/80)*cos(i*2.39996))
seed_a: .fill 80, mod(25600-round(i*2.39996*128/PI),256)
seed_y: .fill 80, 128+round(126*sqrt(i/80)*sin(i*2.39996))
cell_x: .fill CELLS, <ofx.get(i)
cell_y: .fill CELLS, <ofy.get(i)
cell_d: .fill CELLS, ld.get(i)
.align $100
.function lcos(i) { .return i>=256 ? 3840 : min(3840, round(-256*log2(cos(i/256*PI/2)))) }
.function lsin(i) { .return i==0 ? 3840 : min(3840, round(-256*log2(sin(i/256*PI/2)))) }
lcosl:  .fill 256, <lcos(i)
lcosh:  .fill 256, >lcos(i)
lsinl:  .fill 256, <lsin(i)
lsinh:  .fill 256, >lsin(i)
corr:   .fill 256, min(255,round(256*log2(1+pow(2,-i*8/256))))
sinb:   .fill 320, 128+round(127*sin(i*2*PI/256))
.align $100
cosb:   .fill 256, 128+round(127*cos(i*2*PI/256))
ex:     .fill 256, min(255,round(pow(2,i/32)))
lgy:    .fill 128, i==0 ? 0 : round(32*log2(i))
        .fill 128, i==0 ? 0 : round(32*log2(2*i))
hyp:    .fill 256, round(16*log2(1+pow(2,-i/16)))
atn:    .fill 256, round(atan(pow(2,-i/32))*128/PI)
light:  .fill 256, 64+round(7*cos((i-96)*2*PI/256))
twc:    .fill 256, <round(12*cos(i*PI/256))
streak: .fill 256, <round(6*cos(i*8*PI/256))
swirl_t: .fill 256, round(44*pow(2,-i/32))
bucket: .fill 256, clamp(floor((i-64)/16),0,4)
.function ax(i) { .return min(mod(i,128),128-mod(i,128)) }
leaf_s: .fill 256, 64+(ax(i)<2 ? 16 : (i<128 ? 8 : -12))
hin:    .fill 256, i>>4
lon:    .fill 256, i&15
.function rho(i) { .return pow(2,-i/32) }
// level 0..63 against log2(edge / distance): dark heart, bright heart, ring of light, leaf, heart
profiles:
        .fill 256, clamp(round(63*(0.12+0.95*pow(rho(i),1.3))),0,63)
        .fill 256, clamp(round(63*(1.05-0.75*rho(i)*rho(i))),0,63)
        .fill 256, clamp(round(63*(0.35+0.65*abs(cos(rho(i)*PI*1.15)))),0,63)
        .fill 256, clamp(round(63*(rho(i)>0.86 ? 1 : 0.15+0.55*rho(i))),0,63)        // bright rim
        .fill 256, clamp(round(63*(rho(i)<0.42 ? 0.05 : 0.35+0.6*rho(i))),0,63)       // dark eye
        .fill 256, clamp(round(63*(0.25+0.5*rho(i)+(mod(floor(rho(i)*11),2)==1 ? 0.22 : 0))),0,63)   // stripes
        .fill 256, 38+(mod(floor(i/5),2)==0 ? 0 : 7)
        .fill 256, clamp(round(63*(0.75-0.6*rho(i)*rho(i))),0,63)
sql1:   .fill 512, <floor(i*i/4)
sqh1:   .fill 512, >floor(i*i/4)
sql2:   .fill 512, <floor((i-255)*(i-255)/4)
sqh2:   .fill 512, >floor((i-255)*(i-255)/4)
.var rgb = List().add($000000,$ffffff,$68372b,$70a4b2,$6f3d86,$588d43,$352879,$b8c76f,$6f4f25,$433900,$9a6759,$444444,$6c6c6c,$9ad284,$6c5eb5,$959595)
.function comp(c,k) { .return mod(floor(rgb.get(c)/pow(256,k)),256) }
.function cdist(a,b) {
  .var d=0
  .for (var k=0;k<3;k++) .eval d=d+(comp(a,k)-comp(b,k))*(comp(a,k)-comp(b,k))*(k==1?2:1)
  .return min(255,round(sqrt(d)/2))
}
dist:   .fill 256, cdist(floor(i/16),mod(i,16))
.errorif * > SPRD, "program too long"

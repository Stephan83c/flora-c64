#!/usr/bin/env python3
"""Look of the flowers on the PC, with the limits of the C64: same integer tables, same dithering,
same 4 x 8 cells (black + 3 colours). prototype.py sheet.png [first_seed]"""
import math, random, sys
from collections import Counter
from PIL import Image
PAL=[0x000000,0xffffff,0x68372b,0x70a4b2,0x6f3d86,0x588d43,0x352879,0xb8c76f,0x6f4f25,0x433900,0x9a6759,0x444444,0x6c6c6c,0x9ad284,0x6c5eb5,0x959595]
RGB=[((c>>16)&255,(c>>8)&255,c&255) for c in PAL]
BAY=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5]
lg=lambda v:round(32*math.log2(v)) if v>0 else 0
LG=[lg(i) for i in range(256)]
HYP=[round(16*math.log2(1+2**(-i/16))) for i in range(256)]
ATN=[round(math.atan(2**(-i/32))*128/math.pi) for i in range(256)]
EX=[min(255,round(2**(i/32))) for i in range(256)]
SIN=[round(127*math.sin(i*2*math.pi/256)) for i in range(256)]
clamp=lambda v,a,b:max(a,min(b,v))
# radial profiles: level 0..63 against u = log2(edge/distance) x 32
def prof(f): return [clamp(round(63*f(2**(-i/32))),0,63) for i in range(256)]
P_DEEP =prof(lambda r:0.12+0.95*r**1.3)            # dark heart, bright tips
P_GLOW =prof(lambda r:1.05-0.75*r**2)              # bright heart, deep tips
P_BAND =prof(lambda r:0.35+0.65*abs(math.cos(r*math.pi*1.15)))  # a ring of light
PROF=[P_DEEP,P_GLOW,P_BAND]
def superf(m,k1,k2,inv):
    """log(largest radius / radius), 256 angles; inv = negative n1: round petals, sharp gaps"""
    n=k2/4; G=[]
    for k in range(256):
        a=m*k*2*math.pi/256/4
        G.append(math.log2(abs(math.cos(a))**n+abs(math.sin(a))**n+1e-9)*32*k1/4*(1 if inv else -1))
    g=max(G); return [clamp(round(g-x),0,127) for x in G]
class Pic:
    def __init__(s): s.p=[[0]*160 for _ in range(200)]
    def dot(s,x,y,lev,ramp):
        if 0<=x<160 and 0<=y<200: s.p[y][x]=ramp[min(4,(clamp(int(lev),0,63)+BAY[(y&3)*4+(x&3)])>>4)]
    def raw(s,x,y,c):
        if 0<=x<160 and 0<=y<200: s.p[y][x]=c
    def shape(s,cx,cy,slog,LR,rot,pr,sh,ramp,sq=0,shadow=5):
        """shadow: dark border around the shape, in log units"""
        S=slog+shadow; rx=EX[S]//2+1; ry=EX[max(0,S-sq)]
        for dy in range(-ry,ry+1):
            ly=LG[abs(dy)]+sq if dy else 0
            for dx in range(-rx,rx+1):
                lx=LG[abs(2*dx)]
                if dx==0 and dy==0: d=0;a=0
                elif lx>=ly: d=lx+HYP[min(255,lx-ly)]; a=ATN[min(255,lx-ly)]
                else: d=ly+HYP[min(255,ly-lx)]; a=64-ATN[min(255,ly-lx)]
                if dy==0:a=0
                if dx<0:a=128-a
                if dy>0:a=-a
                i=(a+rot)&255; u=S-d-LR[i]
                if u<0: continue
                if u<shadow: s.raw(cx+dx,cy+dy,0); continue
                s.dot(cx+dx,cy+dy,pr[min(255,u-shadow)]+sh[i]+LIGHT[a&255],ramp)
    def image(s,z=2):
        im=Image.new("RGB",(320,200)); px=im.load()
        for r in range(25):
            for c in range(40):
                h=Counter(s.p[r*8+y][c*4+x] for y in range(8) for x in range(4)); h.pop(0,None)
                keep=[0]+[k for k,_ in sorted(h.items(),key=lambda t:(-t[1],-t[0]))[:3]]
                for y in range(8):
                    for x in range(4):
                        v=s.p[r*8+y][c*4+x]
                        if v not in keep: v=min(keep,key=lambda k:sum((a-b)**2*w for a,b,w in zip(RGB[k],RGB[v],(1,2,1))))
                        for q in (0,1): px[c*8+x*2+q,r*8+y]=RGB[v]
        return im.resize((320*z,200*z),0)
# light from the upper left
LIGHT=[round(7*math.cos((a-96)*2*math.pi/256)) for a in range(256)]
def shade(LR,m,twist,vein):
    """per-angle correction: sides of the petals darker, one side lit, central vein"""
    out=[]
    for k in range(256):
        ph=(k*m/256)%1                                  # 0..1 across a petal
        v=-LR[k]*0.45+twist*math.cos(ph*math.pi)
        if vein and abs(ph-0.5)*256/m<0.8: v-=12
        out.append(round(v))
    return out
GREEN=[[0,9,5,5,13],[0,11,5,13,7],[0,6,5,3,13],[0,9,5,13,7]]
# families: (outer, inner, heart) ramps, dark to bright
FAM=[("rose",[0,2,4,10,15],[0,2,4,10,1],[0,9,8,7,1]),
 ("blue",[0,6,14,3,1],[0,6,4,14,3],[0,9,8,7,1]),
 ("gold",[0,9,8,7,1],[0,2,8,7,7],[0,9,2,8,10]),
 ("violet",[0,6,4,14,3],[0,6,4,10,15],[0,9,8,7,1]),
 ("fire",[0,2,2,8,7],[0,9,2,10,7],[0,11,9,8,7]),
 ("white",[0,11,14,15,1],[0,4,10,15,1],[0,9,8,7,1]),
 ("orchid",[0,6,4,4,10],[0,4,10,15,1],[0,5,13,7,1]),
 ("ice",[0,6,14,3,13],[0,11,14,3,1],[0,2,4,10,7])]
def stem(p,cx,cy,ramp,rnd,w=4,lean=None):
    x=cx; v=lean if lean is not None else rnd.uniform(-.25,.25); y=cy
    pts=[]
    while y<200:
        for i in range(w): p.dot(round(x)-w//2+i,y,58-i*(50//w),ramp)
        pts.append((round(x),y)); x+=v; v*=.985; y+=1
    return pts
def leaf(p,x,y,ang,slog,ramp):
    """two-sided pointed leaf: length from the foot, arched vein"""
    L=EX[slog]; c,s=math.cos(ang),math.sin(ang)
    for t in range(0,L*2):
        q=t/(L*2); wd=math.sin(math.pi*q**0.8)*L*0.24
        bx=x+c*t/2/2; by=y-s*t/2+10*q*q
        for k in range(-int(wd),int(wd)+1):
            lev=(50 if k<0 else 27)-abs(k)*1.0+(8 if (t//3+abs(k))%5==0 else 0)-10*(q<.15)
            if k==0: lev=62
            p.dot(round(bx+s*k/2),round(by+c*k),lev,ramp)
def heart(p,cx,cy,slog,ramp,rnd,n):
    R=EX[slog]
    circ=[0]*256
    p.shape(cx,cy,slog,circ,0,prof(lambda r:0.75-0.6*r*r),[0]*256,ramp,shadow=5)
    for i in range(1,n):                               # seeds on the golden angle
        r=R*math.sqrt(i/n)*0.97; a=i*2.39996
        x=round(cx+r*math.cos(a)/2); y=round(cy+r*math.sin(a))
        p.raw(x,y,ramp[4] if i>n*.45 else ramp[3]); p.raw(x,y+1,ramp[1])
def stamens(p,cx,cy,r0,r1,n,ramp,rnd):
    for i in range(n):
        a=(i+.5)*2*math.pi/n; r=r1*(1 if i%2 else .8)
        for t in range(r0,int(r)):p.raw(round(cx+t*math.cos(a)/2),round(cy+t*math.sin(a)),ramp[2])
        x=round(cx+r*math.cos(a)/2);y=round(cy+r*math.sin(a))
        for d in((0,0),(1,0),(0,1),(1,1)):p.raw(x+d[0],y+d[1],ramp[4])
        p.raw(x,y+2,ramp[1]);p.raw(x+1,y+2,ramp[1])
# petals: (k1, k2, inverted) round, notched, long; pointed
PET=[(8,3,1),(6,2,1),(10,3,1),(4,2,1),(8,2,1),(10,2,1),(6,1,1),(3,2,0),(5,4,0)]
def flower(p,cx,cy,slog,rnd,fam=None,small=False):
    f=fam or rnd.choice(FAM)
    k1,k2,inv=rnd.choice(PET); m=rnd.choice([5,6,7,8,8,10,12] if inv else [5,6,7,8,9]); layers=rnd.choice([2,3] if small else [2,3,3,4,5]); rot=rnd.randrange(256)
    kind=rnd.choice([0,0,1,2]); tw=rnd.choice([-12,0,12,12])
    lr=superf(m,k1,k2,inv)
    if not inv: lr=[min(127,v) for v in lr]
    s=slog
    for l in range(layers):
        sh=shade(lr,m,tw,not small)
        ramp=f[1] if l<(layers+1)//2 else f[2]
        p.shape(cx,cy,s,lr,rot,PROF[kind],sh,ramp,shadow=5 if not small else 8)
        rot+=round(128/m) ; s-=(rnd.choice([14,18]) if layers>3 else 22)
    st=rnd.random()<.5 and not small
    if st: stamens(p,cx,cy,EX[max(0,s-30)],EX[s]-2,rnd.choice([12,16,20]),f[3],rnd)
    heart(p,cx,cy,clamp(s-(30 if st else 14),76 if small else 90,150),f[3],rnd,14 if small else rnd.choice([40,60,80]))
    return f"{f[0]} m{m} L{layers} k{k1},{k2},{inv} P{kind} t{tw}"
def plate(seed):
    rnd=random.Random(seed); p=Pic(); g=rnd.choice(GREEN); fam=FAM[seed%8]
    if seed%3==2:                                       # bouquet: three flowers, back to front
        st=rnd.getstate(); t=""
        for cx,cy,s,le in rnd.choice([((36,62,172,.28),(122,54,168,-.25),(80,104,182,0.02)),((46,118,164,.2),(118,112,168,-.22),(80,62,184,0))]):
            pts=stem(p,cx,cy,g,rnd,3,le)
            x,y=pts[int(len(pts)*.6)]; leaf(p,x,y,.6 if le<=0.1 else math.pi-.6,168,g)
            t=flower(p,cx,cy,s,rnd,fam,True)
        return p,"bouquet "+t
    cx,cy=80+rnd.randint(-6,6),82
    pts=stem(p,cx,cy,g,rnd)
    for y,a in((188,.55),(180,math.pi-.6)):
        x=[q for q in pts if q[1]==y][0][0]; leaf(p,x,y,a,186,g)
    return p,flower(p,cx,cy,201,rnd,fam)
if __name__=="__main__":
    s0=int(sys.argv[2]) if len(sys.argv)>2 else 0
    sheet=Image.new("RGB",(3*330,3*210),(40,40,40))
    for i in range(9):
        p,t=plate(s0+i); print(s0+i,t); sheet.paste(p.image(1),(i%3*330+5,i//3*210+5))
    sheet.save(sys.argv[1])

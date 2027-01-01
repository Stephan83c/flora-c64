#!/usr/bin/env python3
"""Families of petals on the PC (product of two superformulas): petals.py sheet.png [seed]. One family per picture."""
import math, random, sys
from PIL import Image
from prototype import *
def T(ph,n):
    a=(ph&255)*math.pi/512; return 256*math.log2(abs(math.cos(a))**n+abs(math.sin(a))**n) if ph&255 else 0
def curve(n4,k,inv,q=1,off=0):
    n=n4/4; mx=T(128,n); return [round(((mx-T(p*q+off,n)) if inv else T(p*q+off,n))*k/32) for p in range(256)]
add=lambda a,b:[min(100,x+y) for x,y in zip(a,b)]
# name, m choices, layers, first curve (n4,k,inv), second curve (n4,k,inv,q,off), step, swirl, alternate
def fam_of(t,r):
    c=r.choice
    return {
    0:("round", c([5,6,8,10]),c([2,3,4]),(c([1,2,3]),c([6,8]),1),None,20,0,0),
    1:("star",  c([5,6,7,8]),c([2,3]),(4,c([6,8]),0),None,22,0,0),
    2:("heart", c([5,5,6]),c([1,2,2]),(2,c([8,9]),1),(2,c([3,4]),1,2,0),26,0,0),
    3:("fringe",c([5,6,7,8]),c([3,4,5]),(3,7,1),(1,c([2,3]),1,c([6,8]),0),15,0,0),
    4:("lance", c([6,7,8]),c([2,3]),(2,8,1),(4,c([5,7]),0,1,128),20,0,0),
    5:("ribbon",c([13,16,19,21]),c([2,3]),(1,c([9,11]),1),None,c([12,20]),0,0),
    6:("bell",  c([5,5,6]),1,(3,2,1),(2,1,1,2,0),30,0,0),
    7:("wheel", c([5,6,7,8]),c([1,2,3]),(c([1,2]),9,1),None,24,c([-1,1]),0),
    8:("altern",c([8,10,12]),c([2,3]),(2,8,1),c([None,(4,6,0,1,128)]),22,0,c([14,20]))}[t]
PR={"deep":P_DEEP,"glow":P_GLOW,"band":P_BAND,
 "rim":prof(lambda r:1.1 if r>.86 else 0.15+0.55*r),
 "eye":prof(lambda r:0.05 if r<.42 else 0.35+0.6*r),
 "stripe":prof(lambda r:0.25+0.5*r+(0.22 if int(r*11)%2 else 0))}
def shape2(p,cx,cy,slog,P,SH,m,ph0,pr,ramp,swirl,alt,shadow):
    S=slog+shadow; rx=EX[S]//2+1; ry=EX[S]
    for dy in range(-ry,ry+1):
        ly=LG[abs(dy)]
        for dx in range(-rx,rx+1):
            lx=LG[abs(2*dx)]
            if lx>=ly: d=lx+HYP[lx-ly]; a=ATN[lx-ly]
            else: d=ly+HYP[ly-lx]; a=64-ATN[ly-lx]
            if dx<0:a=128-a
            if dy>0:a=-a
            a&=255; u=S-d
            if u<0: continue
            f=(a*m+ph0) ; 
            if swirl: f+=swirl*m*(round(44*2**(-u/32)))
            per=(f>>8)&1; f&=255
            u-=P[f]+(alt if per else 0)
            if u<0: continue
            if u<shadow: p.raw(cx+dx,cy+dy,0); continue
            p.dot(cx+dx,cy+dy,pr[min(255,u-shadow)]+SH[f]+LIGHT[a],ramp)
def flower2(p,cx,cy,slog,t,r,f):
    name,m,L,A,B,step,sw,alt=fam_of(t,r)
    P=curve(*A)
    if B: P=add(P,curve(*B))
    tw=r.choice([0,12,12,-12]); kind=r.choice(["deep","glow","eye"] if t==6 else list(PR))
    SH=[round(-min(P[i],50)/2+tw*math.cos(i*math.pi/256)-(12 if abs(i-128)<m*.8 and t not in(5,7) else 0)) for i in range(256)]
    if t==6: SH=[round(6*math.cos(i*8*math.pi/256)-P[i]/2-(14 if abs(i-128)<7 else 0)) for i in range(256)]
    ph=r.randrange(256); s=slog
    for l in range(L):
        shape2(p,cx,cy,s,P,SH,m,ph,PR[kind],f[1] if l<(L+1)//2 else f[2],sw,alt,2 if l==0 else 5); ph+=128; s-=step
    heart(p,cx,cy,clamp(s-(30 if t==6 else 8),90,140),f[3],r,r.choice([40,80]))
    return f"{name} m{m} L{L} {kind}"
if __name__=="__main__":
    s0=int(sys.argv[2]) if len(sys.argv)>2 else 0
    sheet=Image.new("RGB",(3*330,3*210),(40,40,40))
    for t in range(9):
        r=random.Random(s0*100+t); p=Pic(); stem(p,80,82,GREEN[0],r)
        print(flower2(p,80,82,201,t,r,FAM[(t+s0)%8])); sheet.paste(p.image(1),(t%3*330+5,t//3*210+5))
    sheet.save(sys.argv[1])

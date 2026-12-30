"""Kept for later (docs/zombie-designs.md). Legion: a colossus of the dead who climb over each other. A still: it has no clips."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import math
import core
from core import rnd
from zombie_brush import *

core.RAMPS.update({"b_ash": ["#17131c", "#3a3340", "#6a5f66", "#9c8e88", "#cbbda9", "#f2e8d0"], "b_king": ["#15121f", "#332f45", "#5d5a70", "#8f8c98", "#c0bdbb", "#ecebdd"], "b_veil": ["#0c0913", "#1c1628", "#302642", "#4a3a60", "#6c5886", "#a08cb8"]})
ASH, KING, VEIL = "b_ash", "b_king", "b_veil"


def pt(p,a,l): return (p[0]+l*math.cos(math.radians(a)),p[1]+l*math.sin(math.radians(a)))
# ---------------------------------------------------------------- one of the many
def corpse(c,p,deg,ramp,step,seed,k=1.0,reach=None):
    """A small dead body, its hip at p, its head toward deg."""
    s=Zed(); r=lambda i:rnd(seed,i,7)
    hip=p; neck=pt(p,deg,7*k); side=1 if r(0)>.5 else -1
    lo=max(1,step-1)
    for i in range(2):   # legs
        a=deg+180+(-26 if i else 22)+40*(r(1+i)-.5); kn=pt(hip,a,4.6*k); ft=pt(kn,a+side*(20+50*r(3+i)),4.6*k)
        s.stroke(Place(),[hip,kn,ft],ramp,lo if i else step); s.stroke(Place(),[(hip[0]+1,hip[1]),(kn[0]+1,kn[1]),(ft[0]+1,ft[1])],ramp,max(1,(lo if i else step)-1))
    nx,ny=-math.sin(math.radians(deg)),math.cos(math.radians(deg)); w=2.3*k
    s.slab(Place(),[(hip[0]-nx*w*.8,hip[1]-ny*w*.8),(neck[0]-nx*w*1.15,neck[1]-ny*w*1.15),(neck[0]+nx*w*1.15,neck[1]+ny*w*1.15),(hip[0]+nx*w*.8,hip[1]+ny*w*.8)],ramp,step,dark=9)
    m=pt(hip,deg,3.4*k)
    if r(9)>.55: s.stroke(Place(),[(m[0]-nx*1.4,m[1]-ny*1.4),(m[0]+nx*1.4,m[1]+ny*1.4)],MEAT if r(8)>.5 else ramp,max(1,step-1 if r(8)<=.5 else 2))
    for i in range(2):
        a=(reach if reach is not None else deg+(-1 if i else 1)*(30+90*r(5+i)))+(i*26-13 if reach is not None else 0); sh=(neck[0]+(nx if i else -nx)*w,neck[1]+(ny if i else -ny)*w)
        el=pt(sh,a,4.4*k); hd=pt(el,a+30*(r(11+i)-.5),4.6*k)
        s.stroke(Place(),[sh,el,hd],ramp,min(4,step+(1-i))); s.dots(ramp,min(5,step+1),hd)
    h=pt(neck,deg+20*(r(13)-.5),2.6*k); q=2.4*k
    s.slab(Place(),[(h[0]-q,h[1]-q*.4),(h[0]-q*.5,h[1]-q),(h[0]+q*.7,h[1]-q),(h[0]+q,h[1]),(h[0]+q*.5,h[1]+q),(h[0]-q*.6,h[1]+q*.8)],ramp,min(4,step+1),dark=9)
    x,y=round(h[0]),round(h[1])
    if step>2: s.px[x,y]=("white",4); s.px[x+1,y]=("red",3)
    else: s.px[x,y]=HOLE,0
    c.lay(s.px,9)
def mass(pts,flow,light,seed,gap=10.4,k=1.3,edge=True):
    """A shape filled with the dead, who all climb the way `flow` says."""
    c=Zed(); poly=smooth(pts,6); base=fill(poly); c.lay({q:(HOLE,1) for q in base},0)
    from beast_titan_brush import inside
    x0,x1=min(p[0] for p in poly),max(p[0] for p in poly); y0,y1=min(p[1] for p in poly),max(p[1] for p in poly)
    B=[]; j=0; y=y0
    while y<y1:
        x=x0+(gap/2 if j%2 else 0); i=0
        while x<x1:
            u,v=x+(rnd(i,j,seed)-.5)*gap*.8,y+(rnd(i,j,seed+1)-.5)*gap*.7
            if inside(poly,u,v): B.append((rnd(i,j,seed+2)+ (light(u,v))*1.2,u,v,i*31+j))
            x+=gap; i+=1
        y+=gap*.8; j+=1
    R=(ASH,ASH,ASH,BRUISE,ASH,PALE,ASH,ASH)
    for o,u,v,s in sorted(B):
        l=light(u,v)
        corpse(c,(u,v),flow(u,v)+70*(rnd(s,4,seed)-.5),R[int(rnd(s,5,seed)*8)],max(1,min(4,round(.7+3.4*l*l+.5*l+.5*(rnd(s,6,seed)-.5)))),s+seed*97,k)
    return c
def legion():
    """A colossus of the dead. Ground 160."""
    c=Zed(); X=Place()
    li=lambda x0,y0,x1,y1:(lambda u,v:max(0,min(1,((u-x0)*(x1-x0)+(v-y0)*(y1-y0))/((x1-x0)**2+(y1-y0)**2))))
    # far arm, raised to fall on whoever stands ahead
    f=mass([(84,70),(100,52),(116,36),(122,18),(132,18),(133,36),(122,56),(104,76),(90,84)],lambda u,v:-60,li(80,100,150,0),3)
    c.stamp(f.dimmer())
    for a,l in ((-120,17),(-92,21),(-64,22),(-36,19),(10,15)):
        p=pt((127,20),a,5); 
        for t in range(2 if l>16 else 1): q=pt(p,a,t*9+3); corpse(c,q,a+(8 if t else 0),(ASH,PALE,BRUISE)[int(l)%3],3-0*t,int(l)*7+t,1.15,a+8)
    # the heap he rises from
    c.stamp(mass([(2,160),(6,146),(18,132),(34,118),(60,112),(88,118),(104,132),(118,148),(126,160)],lambda u,v:-90+(u-62)*.7,li(40,175,75,105),5))
    # trunk, leaning ahead
    c.stamp(mass([(26,128),(22,100),(26,72),(38,50),(58,40),(80,44),(94,60),(96,84),(88,108),(78,130),(50,136)],lambda u,v:-80+(u-55)*.5,li(20,130,92,34),8))
    # a face that is only a gap between them
    c.stamp(mass([(66,46),(66,28),(76,16),(92,14),(106,22),(111,36),(108,50),(98,60),(82,62),(70,56)],lambda u,v:-100+(u-85)*2.4,li(62,62,100,16),12,8.6,1.1))
    c.slab(X,ragged([(86,27),(98,23),(107,27),(108,35),(98,39),(88,36)],1.3,3,1),HOLE,1)
    c.slab(X,ragged([(84,46),(96,42),(111,41),(113,50),(104,60),(92,60),(85,54)],1.3,3,2),HOLE,1)
    c.slab(X,[(95,28),(103,27),(104,33),(97,35)],"red",2); c.slab(X,[(97,29),(102,29),(102,32),(98,33)],"red",4,dark=0); c.dots("red",5,(99,30),(100,30),(100,31))
    c.slab(X,[(90,50),(107,48),(103,56),(93,57)],"red",1,dark=0)
    for u,v,l,a in ((88,45,8,80),(95,43,7,95),(102,42,9,88),(108,42,7,100)): corpse(c,(u,v-2),a,ASH,3,int(u),.75,a)
    # near arm, on which it leans
    c.stamp(mass([(44,56),(58,48),(72,56),(76,78),(84,100),(92,122),(94,142),(76,146),(66,124),(54,102),(44,80)],lambda u,v:100,li(38,96,84,84),17,9.6))
    for i,(p,a) in enumerate((((74,146),150),((80,149),120),((88,150),80),((96,147),44),((98,140),14))): corpse(c,p,a,(ASH,PALE,ASH,BRUISE,ASH)[i],3+(i>1),i*13+5,1.35,a)
    # those who fall off and walk
    for q,a,s in (((8,150),-150,2),((24,122),-160,3),((22,88),-170,2),((112,150),-20,3),((40,48),-120,3),((62,38),-95,4)): corpse(c,q,a,ASH,s,int(q[0]*3),1.3,a)
    return c


def still():
    """The figure on a canvas of its own."""
    f = core.Fig()
    f.paint(legion().px, False)
    return f

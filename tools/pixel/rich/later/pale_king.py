"""Kept for later (docs/zombie-designs.md). The Pale King: starved, crowned, on limbs far too long. A still: it has no clips."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import math
import core
from core import rnd
from zombie_brush import *

core.RAMPS.setdefault("zn_soul", ["#2a0f52", "#5e25a8", "#a044e6", "#d283ff", "#f0c6ff", "#ffffff"])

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
def bone(a,b,w0,prof,bend):
    """Points and widths of one part of a limb, swollen where its muscle sits."""
    d=math.dist(a,b) or 1; n=(-(b[1]-a[1])/d,(b[0]-a[0])/d); m=len(prof)-1
    return [(a[0]+(b[0]-a[0])*i/m+n[0]*bend*math.sin(math.pi*i/m),a[1]+(b[1]-a[1])*i/m+n[1]*bend*math.sin(math.pi*i/m)) for i in range(m+1)],[w0*q for q in prof]
def limb(c,a,b,cc,w,ramp,step,seed=None,thin=1.0):
    """An arm a-b-c: a knotted upper half, a bony elbow, a forearm that is all cord."""
    X=Place(); seed=int(a[0]*3+a[1]) if seed is None else seed
    P,W=bone(a,b,w,(1.05,1.3,1.12,.7*thin),1.2); Q,V=bone(b,cc,w,(.78,1.12,.9,.62*thin,.5),-1)
    c.flesh(X,[(strip(Q,V),ramp,w*.55,0),(strip(P,W),ramp,w*.62,1.5)],base=step-.35,size=2.4,seed=seed,grain=.6)
    dx=math.degrees(math.atan2(b[1]-a[1],b[0]-a[0])); m=P[1]
    k=seed%3
    if k==0: c.meat(X,[pt(m,dx+q,w*.55*(1.5 if q%180==0 else .8)) for q in range(0,360,45)],dx,seed)
    elif k==1: c.stitch(X,[pt(m,dx-90,w*.6),pt(m,dx,1.5),pt(m,dx+90,w*.6)],gap=2.8,long=1.4)
    else: c.sores(X,m,Q[1]); c.crack(X,Q[1],Q[2],Q[3])
    e=pt(b,(dx+math.degrees(math.atan2(b[1]-cc[1],b[0]-cc[0])))/2 if 0 else dx+10,0)
    c.slab(X,[pt(b,dx-70,w*.42),pt(b,dx-10,w*.5),pt(b,dx+50,w*.3),pt(b,dx+190,w*.2)],BONE,max(2,round(step)-0),dark=9)
def strip(P,W):
    L,R=[],[]
    for i,p in enumerate(P):
        q0,q1=P[max(0,i-1)],P[min(len(P)-1,i+1)]; d=math.dist(q0,q1) or 1; w=W[i]/2
        n=(-(q1[1]-q0[1])/d*w,(q1[0]-q0[0])/d*w); L.append((p[0]+n[0],p[1]+n[1])); R.append((p[0]-n[0],p[1]-n[1]))
    e=P[-1]; f=P[0]
    return L+R[::-1]
def hand(c,p,a,k,ramp,step,nails=BONE):
    X=Place()
    for d in (-40,-14,12,38):
        m=pt(p,a+d,4.4*k); e=pt(m,a+d*.4+16,4*k); c.spine(X,[p,m,e],2.6*k,1.6*k,ramp,step,step); c.spine(X,[e,pt(e,a+d*.3+34,3.4*k)],1.7*k,.8,nails,3,5)
    c.slab(X,[pt(p,a+q,2.6*k) for q in range(0,360,60)],ramp,step)
# ---------------------------------------------------------------- the king
def king():
    c=Zed(); X=Place(); G=170
    def long(P,W,ramp,b,seed):
        c.flesh(X,[(strip(P,W),ramp,max(W)*.6,0)],base=b,size=2.6,seed=seed)
    # shroud behind him, to the floor
    c.slab(X,ragged([(38,60),(52,40),(66,48),(60,90),(54,130),(58,168),(44,162),(36,170),(24,164),(12,170),(20,130),(28,92)],1.6,5,2),VEIL,2,((50,40),(30,170)))
    for a,b,s in (((46,60),(24,160),1),((52,66),(38,164),4),((40,80),(18,166),3),((56,80),(50,160),1),((58,60),(47,130),4)): c.stroke(X,[a,b],VEIL,s)
    # far arm: a stilt he leans on
    far=c; c=Zed()
    limb(c,(78,48),(104,98),(107,162),9,KING,2.3,5,.9); hand(c,(107,162),60,1.5,KING,2)
    out=c.dimmer(); c=far; c.stamp(out)
    # legs, thin as posts, knees high
    for P,b in (([(50,112),(72,122),(66,146),(70,166)],2.2),([(42,114),(30,128),(36,148),(30,166)],2.7)):
        limb(c,P[0],P[1],P[-1],9.5,KING,b,int(P[0][0])+2,.9)
        c.slab(X,[(P[-1][0]-5,G-7),(P[-1][0]+4,G-7),(P[-1][0]+14,G),(P[-1][0]-6,G)],KING,round(b))
        for q in (6,10): c.dots(BONE,4,(P[-1][0]+q+3,G-1),(P[-1][0]+q+2,G-1))
    # hips, wasp waist, a cage of ribs with a light in it
    c.flesh(X,[([(36,104),(48,98),(58,104),(58,116),(46,122),(36,116)],KING,8,0)],seed=8)
    c.slab(X,ragged([(34,108),(60,106),(64,126),(56,146),(50,128),(44,150),(38,128),(30,140)],1.4,4,5),VEIL,3,((48,104),(44,150)))
    c.spine(X,[(47,104),(42,88),(40,74)],7,6,BONE,2,3)
    for i in range(5): c.dots(BONE,1,(45-i,100-i*5),(46-i,100-i*5),(44-i,100-i*5))
    c.slab(X,[(38,82),(36,62),(44,46),(60,38),(76,42),(82,54),(76,72),(64,84),(50,90)],HOLE,1)
    for r,(rx,s) in enumerate(((13,1),(9.5,3),(6,4),(3,5))): c.slab(X,ragged([pt((61,64),q,rx*(1 if q%90 else 1.2)) for q in range(0,360,30)],.8,3,r),"zn_soul",s,dark=0)
    for i in range(6):
        t=i/5; a=(40+2*t,54+t*28); b=(80-4*t-10*t*t,52+t*22)
        c.spine(X,[a,((a[0]+b[0])/2,(a[1]+b[1])/2+7),b],3.2,2.2,BONE,3,4)
    c.flesh(X,[([(34,60),(40,44),(56,33),(74,34),(84,42),(80,50),(66,45),(52,50),(44,62),(38,74)],KING,8,4)],seed=9)
    for i,(u,v,a) in enumerate(((35,62,190),(36,54,200),(40,46,216),(46,40,232),(54,35,250),(62,33,262))): c.spine(X,[(u,v),pt((u,v),a,8)],4,1,BONE,3,4)
    # mantle over the shoulders
    c.slab(X,ragged([(32,70),(36,50),(48,36),(66,30),(78,36),(74,44),(62,42),(52,50),(46,66),(48,86),(38,80),(34,92)],1.4,4,8),VEIL,3,((60,30),(36,90)))
    for a,b,s in (((44,46),(38,78),1),((54,38),(46,56),4),((66,34),(58,42),4)): c.stroke(X,[a,b],VEIL,s)
    c.slab(X,[(60,30),(76,33),(80,40),(74,42),(60,36)],BELL,3); 
    for u in (63,68,73): c.dots("red",4,(u,35),(u+1,35)); c.dots("red",2,(u,36),(u+1,36))
    # neck stretched ahead, a long bowed face, a crown grown into the brow
    long([(74,38),(88,32),(98,34)],(9,6.4,7),KING,2.6,10); c.meat(X,[(80,34),(92,30),(92,36),(82,40)],-10,2)
    H=Place((101,36),22)
    c.flesh(H,[([(-8,-4),(-4,-13),(6,-15),(14,-10),(16,-2),(12,5),(4,6),(-4,4)],KING,7,0),([(4,-9),(14,-9),(17,-4),(8,-4)],KING,3,5)],seed=11,size=2.4)
    c.slab(H,[(0,4),(12,4),(13,20),(9,26),(4,20)],HOLE,1)
    c.flesh(H,[([(-3,3),(2,6),(4,18),(12,22),(13,28),(6,30),(0,22),(-4,10)],KING,3,0)],seed=12,size=2.2)
    for u,v in ((5,4),(8,4),(11,4)): c.slab(H,[(u,v),(u+2,v),(u+1.4,v+5)],BONE,4)
    for u,v in ((5,19),(8,20.4),(11,22)): c.slab(H,[(u,v),(u+2,v+.6),(u+1,v-4.6)],BONE,4)
    c.slab(H,[(6,-6),(13,-6),(13,-1),(7,-1)],HOLE,1); c.eye(H,(9,-4))
    for a,l in ((-150,11),(-125,15),(-104,20),(-84,17),(-62,14),(-40,10)): c.spine(H,[pt((4,-8),a,6),pt((4,-9),a,l),pt((4,-9),a+7,l+5)],4,1,BELL,3,5)
    c.slab(H,[(-7,-7),(-4,-14),(5,-17),(14,-13),(17,-8),(5,-11.6),(-3,-9)],BELL,4,((4,-17),(5,-10))); c.dots("red",4,H((6,-14)),H((7,-14)),H((6,-13)))
    # hair, what is left
    for i in range(4): c.spine(H,[(-6+i,-5),(-10+i*.6,6),(-8+i,18+i*3)],1.8,.8,SHROUD,3,2)
    # the endless arm: up, over, and down to the ground two bodies ahead
    limb(c,(62,42),(106,68),(143,148),11,KING,3.0,3,.95)
    c.stitch(X,[(118,86),(123,98),(130,110)]); c.veins(X,[(112,78),(120,92),(126,108),(134,124)])
    B=Place((136,132),-24); c.slab(B,[(-5,-4),(4.6,-4),(4.2,4),(-4.4,4)],BELL,3,((1,-4),(1,4))); c.stroke(B,[(-4,-3),(4,-3)],BELL,5); c.dots("red",4,B((0,0)),B((1,0)))
    for d in (-52,-28,-4,20,46):
        q=(144,150); m=pt(q,70+d,11); e=pt(m,62+d*.5,8); c.spine(X,[q,m,e],4.4,3,KING,3,3); c.spine(X,[e,pt(e,80,3),pt(e,112,9)],3,.9,BONE,3,5)
    c.slab(X,[(137,146),(146,143),(152,150),(148,157),(139,156)],KING,3,((145,143),(143,158)))
    # who crawls out from under the shroud
    for q,a,r,s in (((22,160),-160,ASH,3),((54,160),-30,HIDE,3),((40,156),-80,ASH,2)): corpse(c,q,a,r,s,int(q[0]),1,a)
    return c


def still():
    """The figure on a canvas of its own."""
    f = core.Fig()
    f.paint(king().px, False)
    return f

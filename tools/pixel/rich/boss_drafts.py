"""Drafts of the next boss (docs/images/boss-designs.png): stills of three designs, built by nothing. What is not picked goes."""
import math
from zombie_brush import *
import core
from core import rnd
core.RAMPS.update({
 "b_ash": ["#17131c","#3a3340","#6a5f66","#9c8e88","#cbbda9","#f2e8d0"],
 "b_king": ["#15121f","#332f45","#5d5a70","#8f8c98","#c0bdbb","#ecebdd"],
 "b_veil": ["#0c0913","#1c1628","#302642","#4a3a60","#6c5886","#a08cb8"],
 "b_worm": ["#1f141a","#4b3236","#7f5d54","#b08d74","#d6bb96","#f3e4c2"],
})
ASH,KING,VEIL,WORM="b_ash","b_king","b_veil","b_worm"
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
def hill(x,y,cx,cy,r): return 0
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
# ---------------------------------------------------------------- the crawler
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
def crawler():
    c=Zed(); X=Place(); G=118
    path=smooth([(10,96),(28,84),(48,88),(70,96),(92,92),(108,76),(114,54),(122,32),(140,20),(158,28)],8,False)
    L=[0]
    for a,b in zip(path,path[1:]): L.append(L[-1]+math.dist(a,b))
    def at(s):
        for i in range(1,len(L)):
            if L[i]>=s:
                t=(s-L[i-1])/(L[i]-L[i-1]); a,b=path[i-1],path[i]; return (a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t),math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]))
        return path[-1],20
    n=13; S=[at(L[-1]*(i+.4)/n) for i in range(n)]
    def arms(near):
        o=Zed()
        for i,(p,a) in enumerate(S[:-1]):
            on=p[1]>70; ph=(i*2.4+(0 if near else 1.5)); w=(7.4 if near else 6)
            sh=pt(p,a+90,7)
            if on:
                f=(p[0]+(8*math.sin(ph))+(5 if near else 9),G-3-(5 if math.cos(ph)>.7 else 0)); d=1 if math.sin(ph)>-.2 else 1
                el=(sh[0]+(f[0]-sh[0])*.35-9,(sh[1]+f[1])/2-3)
                limb(o,sh,el,f,w,(WORM,PALE,WORM,BRUISE)[i%4],2.7 if near else 2.2); hand(o,f,40,.8,(WORM,PALE,WORM,BRUISE)[i%4],3 if near else 2)
            else:
                e=pt(sh,a+66+12*math.sin(ph),13); h=pt(e,a+2+20*math.sin(ph*1.7),14)
                limb(o,sh,e,h,w,(WORM,PALE,WORM,BRUISE)[i%4],2.8 if near else 2.2); hand(o,h,a+10,.95,(WORM,PALE,WORM,BRUISE)[i%4],3 if near else 2)
        return o
    c.stamp(arms(False).dimmer())
    # tail: legs of the last one, dragged
    limb(c,(12,96),(4,106),(-10,115),7,WORM,2.6); limb(c,(14,99),(8,112),(-4,117),7,PALE,2.8)
    for i,(p,a) in enumerate(S):
        w=11+7*math.sin(math.pi*min(1,(i+2)/n*1.05))**.6; l=L[-1]/n
        Y=Place(p,a)
        ramp=(WORM,PALE,WORM,BRUISE)[i%4]
        c.flesh(Y,[([(-l*.62,-w*.72),(0,-w*.95),(l*.6,-w*.7),(l*.7,0),(l*.5,w*.7),(-l*.1,w*.8),(-l*.6,w*.55),(-l*.75,0)],ramp,w*.8,0),
                   ([(-l*.4,-w*.7),(l*.45,-w*.6),(l*.5,-w*.05),(-l*.35,0)],ramp,w*.45,4)],seed=i*5+3,size=2.8)
        if i%3==1: c.ribs(Y,[(-l*.4,0),(l*.45,-1),(l*.4,w*.6),(-l*.35,w*.62)],[[(-l*.25+q*4,-w*.1),(-l*.3+q*4,w*.3),(-l*.1+q*4,w*.62)] for q in range(3)],2,i)
        elif i%3==2: c.meat(Y,[(-l*.4,-w*.1),(l*.4,-w*.2),(l*.4,w*.5),(-l*.3,w*.5)],0,i)
        else: c.veins(Y,[(-l*.4,w*.2),(0,w*.35),(l*.4,w*.1)]); c.sores(Y,(0,0),(l*.2,w*.4))
        # sewn to the next, its spine out
        c.stroke(Y,[(-l*.62,-w*.7),(-l*.72,0),(-l*.55,w*.6)],MEAT,2); c.stroke(Y,[(-l*.55,-w*.7),(-l*.65,0),(-l*.48,w*.6)],MEAT,3)
        for v in (-.5,-.1,.3): c.stroke(Y,[(-l*.85,w*v),(-l*.42,w*v)],SHROUD,4)
        for q in (-.35,.1,.5): c.spine(Y,[(l*q,-w*.7),(l*q-3,-w*.7-5.4)],3.4,1,BONE,3,4)
    c.stamp(arms(True))
    # two arms for mandibles, each ending in one blade
    limb(c,(160,18),(178,4),(194,14),8.4,PALE,2.4,1); c.spine(X,[(191,11),(200,20),(200,38)],5.4,1,BONE,3,5)
    H=Place((158,28),20)
    c.slab(H,[(0,0),(30,-3),(30,8),(14,12),(0,8)],HOLE,1); c.slab(H,[(4,2),(20,1),(18,7),(6,8)],"red",1,dark=0)
    J=Place(H((-2,5)),44)
    c.flesh(J,[([(-8,-5),(2,-3),(16,0),(27,-3),(30,1),(24,7),(8,8),(-6,5)],WORM,6,0)],seed=4,size=2.4)
    for u in (6,11,16,21,26): c.spine(J,[(u,0),(u+1.5,-7+abs(u-16)*.15)],3,1,BONE,3,5)
    c.flesh(H,[([(-16,-6),(-10,-15),(2,-17),(14,-14),(26,-8),(33,-3),(32,2),(20,3),(4,4),(-8,8),(-17,4)],WORM,9,0),([(0,-14),(12,-13),(22,-7),(16,-4),(4,-7)],WORM,4,6),([(18,-6),(30,-3),(32,1),(20,2)],WORM,4,5)],seed=2,size=2.6)
    c.patch(H,[(-12,-9),(-6,-15),(4,-16),(3,-10),(-6,-5)],BONE,0,.6,2); c.stitch(H,[(-14,-2),(-4,-3),(6,-15)],gap=3.4)
    c.meat(H,[(0,-3),(9,-3),(12,2),(2,4)],10,3)
    for q in ((14,-8),(8,-9),(19,-5)): c.eye(H,q,"zombie_big" if q[0]==14 else "zombie")
    c.dots(HOLE,0,H((30,-2)),H((29,-2)),H((30,-1)))
    for u,l in ((8,6),(13,7),(18,6),(23,8),(28,9)): c.spine(H,[(u,2),(u+1,2+l*.6),(u,2+l)],3.2,1,BONE,3,5)
    limb(c,(150,42),(166,62),(188,58),9,WORM,3.0,0); c.spine(X,[(185,58),(197,60),(204,78)],6,1,BONE,3,5)
    return c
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

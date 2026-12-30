"""Kept for later (docs/zombie-designs.md). A Hulk with the railings of a churchyard run through him, a lantern on them, a
gravestone for a fist. A still, made of parts of the Hulk of the game (zombie_hulk.py)."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from zombie_brush import *
from zombie_hulk import claw, far_fore, far_upper, turned
import zombie_hulk as Z

X = Place()


def still():
    c=Zed()
    # railings of a churchyard run through him
    for u,l,d in ((10,30,-26),(18,36,-16),(27,38,-8),(37,34,2)):
        x=Place((u+2,34),d)
        c.stroke(x,[(0,0),(0,-l)],IRON,2); c.stroke(x,[(1,0),(1,-l)],IRON,4); c.stroke(x,[(2,0),(2,-l+1)],IRON,1)
        c.slab(x,[(-2,-l),(1,-l-8),(4,-l)],IRON,4)
    for a,b in (((-2,14),(40,4)),((0,18),(40,8))):
        c.stroke(X,[a,b],IRON,3); c.stroke(X,[(a[0],a[1]+1),(b[0],b[1]+1)],RUST,2)
    # a lantern on the rail
    c.chain([(-3,16),(-4,24)])
    x=Place((-4,26),0)
    c.turned(x,[(0,2),(3,5),(4,5)],IRON); c.slab(x,[(-4,4),(4,4),(4,12),(-4,12)],"beast_amber",4); c.slab(x,[(-2,6),(2,6),(2,11),(-2,11)],"beast_amber",5,dark=0)
    for u in (-4,0,4): c.stroke(x,[(u,4),(u,12)],IRON,1)
    c.slab(x,[(-5,12),(5,12),(4,15),(-4,15)],IRON,3)
    # far arm
    f=Zed(); el=(82,54); f.stamp(claw(turned(-30),0),(88,72)); f.stamp(far_fore(Z.angle(el,(88,72)),),el); f.stamp(far_upper(Z.angle((66,38),el)),(66,38)); c.stamp(f.dimmer())
    Z.leg(c,(52,72),(58,90),0,1); Z.leg(c,(22,72),(20,91),0,0)
    c.flesh(X,[([(8,72),(5,54),(10,38),(22,28),(42,24),(60,28),(72,40),(74,56),(66,72),(48,80),(22,80)],HIDE,20,0),
      ([(8,46),(14,34),(28,26),(46,24),(60,30),(56,40),(36,44),(20,50),(12,58)],HIDE,11,8),
      ([(34,54),(52,48),(68,52),(72,62),(62,76),(46,82),(34,74)],BRUISE,13,6),
      ([(8,60),(20,56),(32,60),(32,74),(20,80),(9,72)],HIDE,9,5)],seed=7)
    c.ribs(X,[(12,50),(24,46),(36,48),(36,62),(24,64),(12,60)],[[(36,49),(24,48),(12,53)],[(37,54),(24,53),(12,58)],[(36,59),(25,59),(14,63)]],3,2)
    c.meat(X,[(18,30),(34,25),(44,28),(36,38),(22,42)],-15,3)
    c.stitch(X,[(38,60),(50,55),(62,57),(71,62)]); c.stitch(X,[(48,26),(46,34),(52,42)])
    for i in range(9): c.tuft(X,(12+i*4.4,38-i*2+i*i*.1),250+i*5,4+i*3%4,3,MOSS,2+i%3,.15)
    for q in ((9,50),(7,56),(10,44)): c.shelf(X,q,9,-10)
    for i,q in ((0,(40,74)),(2,(52,76)),(1,(24,76))): c.stamp(Z.shroud(i),q)
    c.chain([(8,70),(24,76),(42,78),(60,72),(70,62)],RUST)
    # head low between the shoulders
    Z.head(c,(66,44),6)
    # the great arm, a grave for a fist
    sh,w=(40,38),(74,66)
    el=(44,62)
    a=Zed()
    x=Place((74,58),14)
    a.tomb(x,(2,37),25,40,0,"arch",3,"cross",4); a.crack(x,(8,2),(5,8),(9,14))
    a.stamp(Z.forearm(Z.angle(el,(66,72)),),(66,72))
    a.chain([(60,60),(72,66),(86,68)]); a.chain([(58,68),(70,76),(84,80)])
    fi=Place((66,72),-70)
    a.stamp(Z.fist(-66),(66,72)) 
    a.stamp(Z.upper(Z.angle(sh,el),0),sh)
    c.stamp(a)
    return figure(c,46,99,76)

'''Cel-shaded cutouts. Each drawing occupies a 100-unit square.
Seams only touch existing paint. Godot supplies the outer contour.
'''
import math
from pathlib import Path

import skia
from ink import Sprite, rgb, mix

INK = '#301b29'
BONE = '#ffedc4'
RED = '#f05442'
GOLD = '#faba41'
LEAF = '#a8d949'
TEAL = '#2cb69b'
BLUE = '#78ddeb'
WOOD = '#985443'
STONE = '#c4b7ab'
SLATE = '#786577'
VIOLET = '#9153b2'
O = Sprite.oval


def path(d):
    if isinstance(d, skia.Path):
        return d
    p = skia.Path()
    tokens = iter(d.split())
    commands = {'M': (p.moveTo, 2), 'L': (p.lineTo, 2), 'Q': (p.quadTo, 4),
                'C': (p.cubicTo, 6), 'Z': (p.close, 0)}
    for command in tokens:
        fn, n = commands[command]
        fn(*(float(next(tokens)) for _ in range(n)))
    return p



def paint(d, color, seam=2, shade=True, radius=2.8):
    # Round the shape once so the fill, seam, and shadow agree at corners.
    p = path(d)
    if radius and (isinstance(d, str) or p.getSegmentMasks() == 1):
        rounded = skia.Path()
        skia.Paint(PathEffect=skia.CornerPathEffect.Make(radius)).getFillPath(p,rounded)
        p = rounded
    if seam:
        pen = skia.Paint(Color=rgb(INK), AntiAlias=True, StrokeWidth=2*seam,
                         Style=skia.Paint.kStroke_Style, StrokeJoin=skia.Paint.kRound_Join)
        pen.setBlendMode(skia.BlendMode.kSrcATop)
        sheet.c.drawPath(p, pen)
    sheet.fill(p,color)
    if shade and color != INK:
        r = p.computeTightBounds()
        size = min(7, min(r.width(),r.height())*.15)
        lit = skia.Path(p)
        lit.offset(-size*.56,-size)
        sheet.c.save()
        sheet.c.clipPath(p,doAntiAlias=True)
        sheet.c.clipPath(lit,skia.ClipOp.kDifference,True)
        sheet.fill(p,mix(color,'#502440',.24))
        sheet.c.restore()


def line(d, width=2, color=INK):
    sheet.stroke(path(d), width, color)


def dot(x,y,r,color=INK):
    paint(O(x,y,r,r),color,0,False)


def shard(x,y,r,color):
    paint(f'M {x} {y-r*1.33} L {x+r} {y} L {x} {y+r*1.33} L {x-r} {y} Z',color,1.8,radius=1.7)


def eyes(x,y,gap=11,r=10,tilt=0):
    # A smaller far eye keeps the face turned down the road.
    for side in [-1,1]:
        u,v = x+gap*side,y-side*tilt
        size = r*(1.09 if side==1 else .91)
        paint(O(u,v,size,size*1.13),'#fff9db',2.1,False)
        dot(u-size*.25,v+1,size*.52)
        dot(u-size*.36,v-size*.13,size*.15,'#fffdf5')


def grin(x,y,w):
    sheet.c.save()
    sheet.c.translate(x,y)
    sheet.c.scale(w/22,w/22)
    paint('M -11 0 Q -1 3 11 -3 C 9 12 -8 13 -11 0 Z',INK,0,radius=1)
    paint('M -6 1 L 0 1 L -2 6 L -5 6 Z',BONE,0,False,1)
    sheet.c.restore()


def leafling():
    paint('M 41 61 Q 70 49 92 70 L 78 71 L 84 83 Q 63 78 48 70 Z',RED)
    paint('M 31 60 Q 59 49 66 75 Q 86 88 71 92 Q 59 95 49 83 C 29 105 15 87 30 78 Z','#6bb94e')
    paint('M 27 63 Q 49 56 62 57 L 68 69 Q 51 81 29 76 Z',RED)
    paint('M 19 40 Q 6 32 8 10 Q 32 9 39 29 Q 48 29 54 31 Q 67 7 94 9 Q 96 41 66 47 C 76 80 12 81 10 55 Q 9 45 19 40 Z',LEAF)
    line('M 20 22 Q 25 24 30 32 M 66 35 Q 72 25 83 21',3,'#568536')
    eyes(36,48,11,10,1)
    grin(36,62,22)


def foxfire():
    paint('M 46 62 C 81 60 45 23 74 11 Q 97 4 92 25 Q 106 47 85 58 Q 79 74 56 75 Z','#865b7d')
    line('M 89 28 Q 78 34 76 24',2.5)
    paint('M 9 53 Q 10 45 21 38 L 23 12 Q 37 17 40 30 L 60 14 Q 67 29 59 44 Q 80 52 80 76 Q 81 91 70 86 L 57 76 Q 26 102 25 80 L 33 71 Q 9 71 9 53 Z','#ff883e')
    paint('M 9 55 Q 16 48 24 57 L 51 46 Q 45 68 24 68 Q 11 67 9 55 Z',BONE,0,False)
    eyes(32,46,10,9,2)
    dot(16,58,4)
    line('M 26 62 Q 31 65 36 60',2.4)


def shellback():
    for x in [25,51,76]:
        paint(O(x,76,9,10),'#b995df')
    paint('M 13 61 Q 15 23 58 27 Q 94 30 95 72 Q 60 82 15 73 Z','#6861c3')
    for x,y in [(35,32),(61,29),(82,42)]:
        paint(f'M {x-9} {y+4} Q {x-5} {y-7} {x+6} {y-16} L {x+10} {y+7} Q {x} {y+12} {x-9} {y+4}', BONE)
    paint(O(32,62,27,20),'#be9ae6')
    eyes(27,56,11,10,-2)
    line('M 22 74 Q 27 70 33 74',2.6)


def shade():
    paint('M 9 75 Q 18 65 16 44 C 16 5 83 6 87 39 Q 88 54 72 43 L 66 39 Q 61 64 92 72 Q 78 88 61 80 Q 48 97 34 81 Q 16 91 9 75 Z','#c5a7eb')
    paint('M 15 51 C 15 22 66 24 58 54 Q 55 68 31 66 Q 15 65 15 51 Z','#483160')
    for x in [26,44]:
        paint(O(x,50,4,8),BONE,0,False)
    paint(O(58,69,8,7),'#c5a7eb')


def twins():
    paint('M 10 52 Q 18 40 27 38 Q 38 34 30 19 Q 57 22 58 59 C 62 100 -9 92 10 52 Z','#ffe073')
    line('M 14 59 Q 19 66 25 59 M 30 59 Q 35 66 40 59 M 23 72 Q 27 68 31 72',3)
    paint('M 49 45 Q 78 25 61 11 Q 85 9 82 37 C 118 95 30 105 43 57 Z',GOLD)
    eyes(67,55,10,9,1)
    grin(66,69,20)


def bat():
    paint('M 39 49 Q 12 28 3 60 Q 16 55 17 74 Q 26 65 37 78 L 65 78 Q 72 64 84 75 Q 82 59 98 61 Q 88 29 60 49 Z',VIOLET)
    paint('M 26 46 Q 13 25 27 8 Q 45 16 46 39 L 54 39 Q 62 13 81 10 Q 90 31 73 49 C 85 89 11 90 26 46 Z','#f07397')
    line('M 29 22 Q 34 27 36 37 M 74 23 L 65 38',4,'#a63468')
    eyes(46,54,11,10,1)
    grin(46,68,24)


def king():
    paint('M 30 39 C 67 27 88 55 96 88 L 77 84 Q 70 96 35 87 Z','#743e7a')
    paint('M 18 51 Q 2 60 8 73 L 19 69 Q 9 93 31 90 L 44 81 Q 57 103 73 86 L 66 51 Z',RED)
    paint('M 10 46 Q 9 18 45 21 Q 77 22 70 57 Q 64 74 31 67 Q 10 65 10 46 Z',RED)
    for x in [11,65]:
        paint(Sprite.poly([(x+6,41),(x-6,32),(x+3,14),(x+5,28),(x+16,35)],True),BONE)
    paint('M 26 28 L 18 8 L 33 15 L 42 3 L 49 16 L 63 9 L 57 29 Z',GOLD)
    dot(41,20,3,RED)
    eyes(36,41,11,10,-1)
    line('M 19 30 L 32 33 M 41 33 L 54 29',3.5)
    paint(O(27,59,20,11),'#ff9b84')
    dot(19,58,2.6)
    dot(30,58,2.6)
    paint(O(69,70,12,10),RED)
    shard(52,69,7,GOLD)



def rocks():
    for x,y,r in [(59,54,31),(26,68,19),(74,71,16)]:
        paint(f'M {x-r} {y+5} Q {x-r*.85} {y-r*.84} {x} {y-r*.8} Q {x+r*.82} {y-r*.8} {x+r} {y+3} Q {x+r*1.12} {y+r*.83} {x} {y+r*.76} Q {x-r*1.15} {y+r*.8} {x-r} {y+5} Z',SLATE if x==26 else '#aaa0ae')
    paint('M 31 43 Q 30 29 44 30 Q 52 20 63 29 Q 80 29 76 41 Q 65 34 59 43 Q 53 51 47 40 Z','#779553')


def tree():
    paint('M 7 87 C 42 73 44 53 24 48 Q 9 44 8 21 Q 21 38 38 37 Q 46 30 32 9 Q 45 10 51 20 L 63 6 Q 64 17 56 32 Q 52 42 58 49 Q 77 43 78 18 Q 86 25 84 34 L 96 29 Q 93 41 79 47 C 53 61 71 78 92 87 Q 81 93 61 84 Q 50 102 36 84 Q 16 94 7 87 Z','#ac6545')
    paint(O(47,59,4,7),'#573641',1.5)


def frost():
    shard(50,50,31,BLUE)
    line('M 50 14 L 50 80 M 26 49 L 50 59 L 75 49',4,BONE)


def grave():
    paint('M 19 82 L 17 38 C 15 0 82 1 82 38 L 79 82 Z',STONE)
    paint('M 10 89 Q 11 78 19 78 L 80 78 Q 88 78 90 89 Q 52 93 10 89 Z','#988286')
    paint('M 52 27 C 23 37 37 73 66 54 Q 42 52 52 27 Z',INK,0)
    paint('M 16 33 Q 12 22 28 19 Q 35 6 55 11 Q 71 10 71 24 Q 66 32 57 26 Q 48 34 41 22 Q 30 23 32 36 Z','#749054')


def crystals():
    for x,y,w,h,d,c in [(43,6,15,79,7,'#ef5658'),(17,36,12,52,16,'#cc344a'),(82,28,13,58,-15,'#dc3c53')]:
        paint(Sprite.poly([(x,y),(x+w,y+17),(x+d+9,y+h),(x+d-9,y+h),(x-w,y+17)]),c)
        paint(Sprite.poly([(x,y),(x+w,y+17),(x+d+9,y+h),(x+d,y+h)]),'#ab3049',0)
    for x in [28,55,69]:
        paint(Sprite.blob(x,86,11,6,seed=x),SLATE,1.5)


def urn():
    paint('M 31 17 C 31 31 -5 30 30 88 L 70 88 C 104 24 70 38 68 17 Z','#ca6a48')
    paint('M 20 49 Q 50 56 80 49 L 77 63 Q 50 70 23 63 Z',GOLD,0,False)
    paint(O(50,17,23,8),WOOD)
    paint(O(50,16,15,4),INK,0)
    shard(50,58,10,TEAL)
    paint(Sprite.rrect(26,84,48,8,3),WOOD)


def pillar():
    paint('M 16 84 Q 29 46 38 18 L 71 27 Q 56 56 48 85 Z','#c4ac98')
    paint('M 31 16 Q 35 6 41 7 Q 62 9 80 21 Q 85 24 77 34 Q 53 24 32 23 Q 28 22 31 16 Z',STONE,1.4)
    paint('M 10 89 Q 12 79 18 79 L 55 79 Q 65 79 67 89 Q 67 92 63 92 L 13 92 Q 9 92 10 89 Z',STONE,1.4)
    paint('M 38 80 Q 35 73 45 74 Q 55 66 60 76 Q 70 76 66 84 Q 61 85 54 81 Q 43 86 38 80 Z','#839c5e',1.4)


def lantern():
    paint('M 25 37 L 75 37 L 69 76 L 31 76 Z','#ffcf55')
    line('M 34 38 L 38 72 M 66 38 L 62 72',3)
    shard(50,56,8,BONE)
    paint('M 9 39 Q 36 35 50 8 Q 59 30 91 38 L 82 45 L 65 41 L 50 46 L 35 41 L 18 45 Z',TEAL)
    line('M 50 16 L 50 40')
    paint(O(50,10,5,5),GOLD)
    paint('M 21 91 L 28 71 L 72 71 L 80 91 Z',STONE)


def portal():
    paint('M 7 92 L 10 45 Q 12 11 50 10 Q 88 11 90 46 L 93 92 Z','#77617c')
    paint('M 23 93 L 24 49 C 25 17 74 17 76 49 L 77 93 Z','#482345')
    line('M 30 88 C 98 51 47 22 31 54 C 23 77 69 69 52 52',6,'#d061bc')
    shard(50,21,9,'#e181cd')
    for x in (15,84):
        paint(Sprite.blob(x,84,11,9,n=6,seed=x),STONE)



def canopy(color, top='#b3dc55'):
    paint('M 16 79 C -2 77 1 47 18 47 Q 16 25 36 28 C 45 6 75 17 74 36 Q 94 34 91 54 C 105 76 82 88 65 82 Q 48 93 34 82 Q 22 87 16 79 Z',color)
    paint('M 16 51 Q 17 39 29 40 Q 38 22 53 32 Q 68 22 72 43 Q 59 37 51 49 Q 33 42 28 56 Z',top,0,False)


def bush():
    canopy('#57ae50')


def berries():
    canopy('#369767')
    for x,y in [(26,61),(40,55),(38,68),(71,48),(78,59)]:
        paint(O(x,y,6,6),'#fa535a',1.6)


def oak():
    paint('M 19 94 Q 44 78 34 48 L 65 48 Q 55 76 81 93 L 54 89 L 43 96 L 38 89 Z',WOOD)
    sheet.c.save()
    sheet.c.translate(0,-9)
    sheet.c.scale(1,.89)
    canopy('#53963d')
    sheet.c.restore()


def outcrop(body='#9895a0', light='#ccc3ba', side=SLATE, cap='#8bc448'):
    paint('M 8 75 Q 7 58 25 29 Q 31 20 60 21 Q 76 23 87 63 L 87 81 L 21 84 Z',body,radius=6)
    paint('M 11 62 L 26 27 L 62 24 L 45 56 Z',light,0,False,6)
    paint('M 55 84 Q 58 58 72 57 Q 89 54 96 82 Q 85 89 55 84 Z',side)
    if cap:
        paint('M 19 40 Q 11 26 31 22 Q 39 8 56 17 Q 80 14 77 35 Q 73 43 62 35 Q 53 52 41 36 Q 27 47 19 40 Z',cap)


def lake(reeds=False, rim='#c4a365', water='#46bfd0', glint='#bbf8e8', plants=True, stones=(('#9895a0'), STONE)):
    paint('M 7 46 C 15 33 29 43 34 26 C 41 6 76 14 80 32 C 82 44 101 44 95 67 C 89 86 67 76 56 84 C 37 96 9 87 10 71 Q -1 60 7 46 Z',rim)
    paint('M 11 50 C 22 38 32 52 39 30 C 45 15 71 19 74 35 C 78 49 94 47 89 65 C 82 77 65 70 53 79 C 36 89 13 81 16 69 Q 7 61 11 50 Z',water,1.6)
    line('M 44 34 Q 53 23 65 32 M 23 69 Q 29 78 43 74',3,glint)
    if plants:
        paint('M 72 59 L 86 56 C 86 43 57 44 58 56 C 58 67 79 68 85 62 Z','#85c84f',1.4)
        if reeds:
            for x,y in [(18,26),(27,17),(34,29)]:
                line(f'M 28 53 L {x} {y}',2.6)
                paint(O(x,y,3,7),WOOD,1.3)
        else:
            paint('M 57 53 Q 46 51 46 42 L 54 44 Q 53 39 59 34 Q 65 39 64 44 L 73 41 Q 71 55 57 53 Z','#ff98ad',1.5)
    paint(O(20,81,10,6),stones[0],1.6)
    paint(O(32,84,6,4),stones[1],1.3)


# --- Environments beyond the grove reuse the grove shapes with new palettes.

SNOW = '#f4fbff'
ICE = '#a9e4f4'


def snowbush():
    canopy('#4f8f86', '#dff3f2')
    for x,y in [(30,40),(56,30),(74,50)]:
        paint(O(x,y,9,5),SNOW,1.4)


def iceboulder():
    outcrop('#8fb6d1', '#d6f1fb', '#5f7f9f', SNOW)
    shard(70,70,6,ICE)


def pine():
    paint(Sprite.rrect(43,74,14,20,3),WOOD)
    for y,w in [(58,40),(40,32),(22,23)]:
        paint(f'M {50-w} {y+18} Q 50 {y+10} {50+w} {y+18} L 50 {y-16} Z','#3f7f62',radius=4)
        for side in (-1, 1):
            paint(O(50+side*(w-7),y+14,7,4),SNOW,1.3,False)
    paint('M 41 14 L 50 4 L 59 14 Q 55 18 50 14 Q 45 18 41 14 Z',SNOW,1.4,False,2)


def icepond():
    lake(rim='#d3e7f2', water='#8fd3ea', glint='#f4ffff', plants=False, stones=('#9fb2c8','#c9d8e6'))
    line('M 30 50 L 44 58 L 52 50 M 44 58 L 46 70 M 62 40 L 70 52',2,'#5f9fbf')
    paint(O(76,66,8,5),SNOW,1.3)


def drybush():
    canopy('#b48a4a', '#e7c37a')
    for x,y in [(28,58),(64,46)]:
        line(f'M {x} {y} L {x+10} {y-12}',2.4,'#6e4a2e')


def sandstone():
    outcrop('#d98d5c', '#f6c590', '#a65f45', None)
    line('M 20 60 Q 45 55 80 64 M 26 44 Q 46 40 70 46',2.4,'#a65f45')


def cactus():
    paint(Sprite.rrect(38,16,24,76,12),'#4f9a55')
    paint('M 38 58 L 22 58 Q 14 58 14 50 L 14 32 Q 14 26 20 26 Q 26 26 26 32 L 26 46 L 38 46 Z','#4f9a55',radius=4)
    paint('M 62 46 L 76 46 Q 84 46 84 38 L 84 24 Q 84 18 78 18 Q 72 18 72 24 L 72 36 L 62 36 Z','#4f9a55',radius=4)
    line('M 50 22 L 50 86',2,'#2f6b3f')
    for x,y in [(45,30),(55,44),(45,62),(55,76),(19,38),(79,30)]:
        line(f'M {x-2} {y} L {x+2} {y}',1.6,BONE)
    paint(O(50,16,6,5),'#ff7aa8',1.3)
    paint(Sprite.blob(50,92,22,6,seed=3),'#d9a86a',1.4)


def oasis():
    lake(rim='#e8c47e', water='#3fc0c8', glint='#c8fff4', plants=False, stones=('#c98d5c','#e6b07c'))
    line('M 78 70 Q 74 50 80 32',5,WOOD)
    for k in range(5):
        a = -2.6 + k*0.55
        x, y = 80+math.cos(a)*27, 32+math.sin(a)*19
        paint(f'M 80 32 Q {80+math.cos(a)*10} {32+math.sin(a)*10-6} {x} {y} Q {80+math.cos(a)*12} {32+math.sin(a)*8+4} 80 32 Z','#5fae4a',1.4,radius=1)


def ashbush():
    canopy('#5b4a60', '#8a6e7d')
    for x,y in [(30,56),(52,40),(72,60)]:
        paint(O(x,y,4,4),'#ff8a3d',1.2,False)


def obsidian():
    outcrop('#3e3048', '#6d5b80', '#2a2033', None)
    line('M 30 70 L 42 52 L 38 40 M 42 52 L 58 48 L 66 62',3,'#ff7a32')


def spire():
    paint('M 22 92 L 30 30 L 44 14 L 58 22 L 72 92 Z','#4a3a52')
    paint('M 30 30 L 44 14 L 50 40 L 38 92 L 22 92 Z','#6a5878',0)
    line('M 44 26 L 50 48 L 44 66 L 52 84',3.4,'#ff8a3d')
    paint(Sprite.blob(48,92,30,6,seed=5),'#2a2033',1.4)


def lavapool():
    lake(rim='#3a2c3e', water='#ff7a32', glint='#ffe07a', plants=False, stones=('#5b4a60','#4a3a52'))
    for x,y,r in [(34,52,5),(60,62,4),(52,36,3)]:
        paint(O(x,y,r,r),'#ffd05a',1.3,False)


# --- Top-down towers. A base and a turret head share one 100-unit frame
# centred on (50,50); heads point up and the game rotates them to aim.
# Tier 1 is a plain wooden stand, tier 2 stone, tier 3 a gilded fort.

IRON = '#5d5866'
STEEL = '#a9b3c2'
COPPER = '#d0803f'
DARKWOOD = '#6e3b33'
ACCENT = {'slingshot': LEAF, 'bubble': BLUE, 'mortar': RED,
          'robot': '#ff8a2a', 'nightlight': '#8f7bff', 'piggy': GOLD}


def regular(cx, cy, r, n, rot=0.0):
    return Sprite.poly([(cx + math.cos(rot + math.tau * k / n) * r,
                         cy + math.sin(rot + math.tau * k / n) * r) for k in range(n)])


def thick(d, width, color, seam=1.6):
    # A stroked curve turned into a filled shape so it gets seams and shading.
    out = skia.Path()
    skia.Paint(Style=skia.Paint.kStroke_Style, StrokeWidth=width,
               StrokeCap=skia.Paint.kRound_Cap).getFillPath(path(d), out)
    paint(out, color, seam, radius=0)


def ring(cx, cy, r, width, color):
    thick(O(cx, cy, r, r), width, color, 1.2)


def turned(angle, draw):
    sheet.c.save()
    sheet.c.translate(50, 50)
    sheet.c.rotate(angle)
    sheet.c.translate(-50, -50)
    draw()
    sheet.c.restore()


def base(kind, tier):
    accent = ACCENT[kind]
    if tier == 1:
        paint(regular(50, 50, 31, 8, math.pi / 8), WOOD)
        for x in (39, 61):
            line(f'M {x} 24 L {x} 76', 2, DARKWOOD)
    elif tier == 2:
        paint(Sprite.rrect(14, 14, 72, 72, 13), STONE)
        paint(O(50, 50, 31, 31), SLATE)
        ring(50, 50, 30, 4, accent)
    elif kind == 'slingshot':
        # Overlapping laurel leaves frame the royal bow.
        paint(O(50,50,40,40),DARKWOOD)
        for k in range(4):
            turned(45+90*k, lambda: paint('M 39 27 Q 34 11 52 1 Q 65 12 60 27 Z',LEAF))
        ring(50,50,33,6,GOLD)
    elif kind == 'bubble':
        paint(regular(50,50,43,6),'#4475bf')
        for k in range(3):
            turned(120*k, lambda: paint('M 36 26 L 39 12 L 44 16 L 50 1 L 56 16 L 61 12 L 64 26 Z','#acfcff'))
        paint(O(50,50,31,31),'#61b5ed')
    elif kind == 'mortar':
        paint(Sprite.rrect(10,11,80,78,16),IRON)
        for k in range(4):
            turned(k*90, lambda: paint('M 4 31 L 4 12 Q 4 4 12 4 L 31 4 L 31 19 L 19 31 Z',RED))
        ring(50,50,35,6,GOLD)
    elif kind == 'robot':
        paint(O(50,50,39,39),'#862d41')
        for k in range(4):
            turned(k*90, lambda: paint('M 32 24 Q 48 21 54 1 Q 69 20 61 31 Z','#ff742c'))
        ring(50,50,32,5,GOLD)
    elif kind == 'nightlight':
        paint(regular(50,50,47,8,math.pi/8),'#513679')
        for k in range(2):
            turned(k*180, lambda: paint('M 24 22 L 50 2 L 49 12 L 72 9 L 46 28 L 47 19 Z','#99f5ff',radius=1))
        ring(50,50,29,5,accent)
    else:
        paint(Sprite.rrect(5,7,90,86,17),DARKWOOD)
        paint(Sprite.rrect(9,11,82,78,14),GOLD)
        paint(Sprite.rrect(16,18,68,64,10),'#793942')


def tip(x,y,r):
    paint(f'M {x} {y-r} L {x+r} {y+r} L {x} {y+r*.55} L {x-r} {y+r} Z', '#f5f4e9', 1.8, radius=1)


def arrow_head(tier):
    if tier == 1:
        paint(O(50, 58, 10, 10), STEEL)
        paint(Sprite.rrect(46, 34, 8, 32, 3), '#e2a565')
        thick('M 28 48 Q 50 30 72 48', 5.5, '#e2a565')
        line('M 28 48 L 50 56 L 72 48', 1.4, BONE)
        line('M 50 56 L 50 26', 2.4, DARKWOOD)
        tip(50, 24, 7)
    elif tier == 2:
        paint(O(50, 57, 14, 14), IRON)
        paint(Sprite.rrect(44, 30, 12, 36, 4), WOOD)
        thick('M 22 48 Q 50 24 78 48', 6, STEEL)
        line('M 22 48 L 50 58 L 78 48', 1.3, BONE)
        for x in (43, 57):
            thick(f'M {x} 56 L {x} 22', 3.6, '#ffc476', 1)
            tip(x, 19, 6)
    else:
        paint(O(50, 60, 17, 17), IRON)
        ring(50, 60, 13, 3, GOLD)
        thick('M 14 50 Q 50 18 86 50', 8, GOLD)
        line('M 14 50 L 50 63 L 86 50', 1.6, BONE)
        for x in (35, 50, 65):
            thick(f'M {x} 60 L {x} 14', 4, '#ffe39b', 1.3)
            tip(x, 10 if x == 50 else 17, 7)


def frost_head(tier):
    if tier == 1:
        paint(Sprite.rrect(45.5, 26, 9, 22, 3), '#c4f1ff')
        paint(O(50, 54, 14, 14), BLUE)
        shard(50, 54, 6, BONE)
    elif tier == 2:
        paint(Sprite.rrect(44, 16, 12, 30, 4), '#c4f1ff')
        ring(50, 20, 5.5, 2.2, STEEL)
        paint(O(50, 55, 19, 19), '#4f8fc9')
        shard(50, 55, 8, BONE)
    else:
        for x in (40, 60):
            paint(Sprite.rrect(x - 6, 12, 12, 32, 4), '#c4f1ff')
            ring(x, 16, 5.5, 2.4, GOLD)
        paint(O(50, 54, 22, 22), '#3a6fb0')
        ring(50, 54, 17, 3, GOLD)
        shard(50, 54, 12, '#e8fbff')


def bomb_head(tier):
    def bomb(x, y, r):
        thick(f'M {x+3} {y-r+2} Q {x+2} {y-r-8} {x+13} {y-r-9}', 4, '#ffcb68')
        paint(O(x,y,r,r), '#322d40')
        paint(O(x-r*.35,y-r*.4,r*.24,r*.2), '#afa9bb', 0, False)
        shard(x+13,y-r-10,4.5,'#ff8d21')
    if tier == 1:
        bomb(49,54,15)
    elif tier == 2:
        paint(Sprite.rrect(27,30,46,46,12), IRON)
        for x in (26,74):
            paint(Sprite.rrect(x-6,36,12,32,4),RED)
        ring(50,51,21,4,STEEL)
        bomb(50,51,17)
    else:
        paint(Sprite.rrect(12,28,76,47,13), IRON)
        for x in (31,69):
            paint(Sprite.rrect(x-14,19,28,60,7),RED)
            ring(x,49,18,4,GOLD)
            bomb(x,49,15)


def flame(x,y,r):
    sheet.c.save()
    sheet.c.translate(x,y)
    sheet.c.scale(r/10,r/10)
    paint('M 0 10 Q -13 8 -8 -6 L -4 -2 Q 2 -8 0 -15 Q 19 6 0 10 Z', '#ff6326')
    paint('M 0 9 Q -6 7 1 -3 Q 8 7 0 9 Z', '#ffeb66',0,False)
    sheet.c.restore()


def fire_head(tier):
    if tier == 1:
        paint(O(50, 62, 12, 12), RED)
        paint(Sprite.rrect(46.5, 28, 7, 26, 2.5), SLATE)
        flame(50,29,7)
    elif tier == 2:
        for x in (39, 61):
            paint(O(x, 64, 11, 11), RED)
            line(f'M {x-8} 64 L {x+8} 64', 1.4)
        paint(Sprite.rrect(40, 38, 20, 24, 5), IRON)
        paint('M 45 40 L 55 40 L 57 18 L 43 18 Z', '#6b6470', radius=1.5)
        paint('M 41 20 L 59 20 L 56 12 L 44 12 Z', STEEL, radius=1.5)
        flame(50,16,9)
    else:
        for x in (31, 50, 69):
            paint(O(x, 70, 11, 11), RED)
        paint(Sprite.rrect(30, 40, 40, 26, 8), IRON)
        for a in (-20, 0, 20):
            def nozzle():
                paint('M 45 44 L 55 44 L 57 18 L 43 18 Z', '#6b6470', radius=1.5)
                paint('M 40 20 L 60 20 L 57 10 L 43 10 Z', GOLD, radius=1.5)
                flame(50,12,7)
            turned(a, nozzle)


def tesla_head(tier):
    orb = '#9ff6ff'
    if tier == 1:
        paint(O(50, 50, 13, 13), COPPER)
        ring(50, 50, 9, 2, '#8a4f2c')
        paint(O(50, 50, 6, 6), orb)
    elif tier == 2:
        for k in range(3):
            def prong():
                paint(Sprite.rrect(47, 18, 6, 24, 2.5), COPPER)
                paint(O(50, 18, 5, 5), orb)
            turned(120 * k, prong)
        paint(O(50, 50, 17, 17), COPPER)
        ring(50, 50, 12.5, 2.2, '#8a4f2c')
        paint(O(50, 50, 8.5, 8.5), orb)
    else:
        for k in range(4):
            def prong():
                paint(Sprite.rrect(46.5, 10, 7, 30, 3), COPPER)
                paint(O(50, 9, 6, 6), orb)
            turned(90 * k + 45, prong)
        paint(O(50, 50, 22, 22), '#8a4f2c')
        ring(50, 50, 18, 3.2, GOLD)
        paint(O(50, 50, 11, 11), orb)


def gold_head(tier):
    def coins(spots, r=4.2):
        for x, y in spots:
            paint(O(x, y, r, r * .85), GOLD, 1.2)
    if tier == 1:
        line('M 32 68 L 62 36', 3.2, '#e2a565')
        paint('M 54 30 Q 68 30 72 44 Q 64 38 56 38 Z', STEEL, 1.2, radius=1)
        coins([(42, 56), (54, 58), (48, 48), (60, 50), (38, 46), (50, 40)], 5.2)
    elif tier == 2:
        for x in (36, 64):
            paint(O(x, 68, 5, 7), IRON)
            paint(O(x, 32, 5, 7), IRON)
        paint(Sprite.rrect(31, 28, 38, 46, 7), WOOD)
        paint(Sprite.rrect(36, 33, 28, 36, 5), DARKWOOD)
        coins([(44, 44), (56, 44), (50, 52), (43, 58), (57, 58), (50, 40)], 4.8)
    else:
        paint(Sprite.rrect(24, 26, 52, 50, 8), '#7a3a30')
        for x in (34, 66):
            paint(Sprite.rrect(x - 4, 26, 8, 50, 2), GOLD, 1.4)
        paint(Sprite.rrect(30, 32, 40, 38, 5), '#4a2622')
        coins([(40, 42), (50, 40), (60, 42), (44, 52), (56, 52), (50, 61), (39, 61), (61, 61)], 5)
        shard(50, 50, 5, RED)


HEADS = {'slingshot': arrow_head, 'bubble': frost_head, 'mortar': bomb_head,
         'robot': fire_head, 'nightlight': tesla_head, 'piggy': gold_head}


def tower_sheet(kind):
    cells = []
    for tier in (1, 2, 3):
        cells.append(lambda t=tier: base(kind, t))
        cells.append(lambda t=tier: HEADS[kind](t))
    return cells


def arrow_shot():
    line('M 50 88 L 50 20', 6, WOOD)
    paint('M 50 6 L 60 26 L 40 26 Z', STEEL, 1.6, radius=1)
    paint('M 44 74 L 50 80 L 56 74 L 56 92 L 50 86 L 44 92 Z', RED, 1.4, radius=1)


def bomb_shot():
    paint(O(48, 56, 34, 34), '#2c2832')
    dot(38, 44, 7, '#6a6274')
    paint('M 66 30 Q 74 18 84 16 L 86 22 Q 78 24 72 34 Z', WOOD, 1.4, radius=1)
    shard(86, 14, 8, '#ffb030')


SHEETS = {
    'meadow': [bush, berries, oak, outcrop, lake, lambda: lake(True)],
    'monsters': [leafling, foxfire, shellback, shade, twins, bat, king, rocks, tree],
    'shots': [arrow_shot, frost, bomb_shot],
    **{'td_' + k: tower_sheet(k) for k in HEADS},
    'scenery': [grave, crystals, urn, pillar, lantern, portal],
    'frost': [snowbush, iceboulder, pine, icepond],
    'dunes': [drybush, sandstone, cactus, oasis],
    'ember': [ashbush, obsidian, spire, lavapool],
}


def build():
    global sheet
    folder = Path(__file__).parent / 'masters'
    folder.mkdir(exist_ok=True)
    for name, drawings in SHEETS.items():
        sheet = Sprite(1200,1200)
        for i, draw in enumerate(drawings):
            sheet.c.save()
            sheet.c.translate(i%3*400,i//3*400)
            sheet.c.scale(4,4)
            draw()
            sheet.c.restore()
        sheet.save(str(folder / (name+'.png')))


if __name__ == '__main__':
    build()


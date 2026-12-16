
'''Seeded ground layers. Sprite art lives separately in assets/sprites.'''
import math
import random

import skia
from ink import Sprite, rgb

O = Sprite.oval
INK = '#35222a'


def clouds(sheet, rng, road, colors=None):
    # Wrap the repeating clay tile on both axes.
    for scale, count in [(210, 72), (83, 220), (27, 430)]:
        for _ in range(count):
            x, y = rng.uniform(0, sheet.w), rng.uniform(0, sheet.h)
            r = scale * rng.uniform(.55, 1.4) / (4 if road else 1)
            pick = colors or (['#6f3946', '#ffc38a'] if road else ['#204653', '#ffd86e', '#c6d087'])
            paint = skia.Paint(Color=rgb(rng.choice(pick), 21 if road else 30),
                               MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, r*.35))
            for dx in ([-sheet.w, 0, sheet.w] if road else [0]):
                for dy in ([-sheet.h, 0, sheet.h] if road else [0]):
                    if -2*r < x+dx < sheet.w+2*r and -2*r < y+dy < sheet.h+2*r:
                        sheet.c.drawPath(O(x+dx, y+dy, r, r*.72), paint)


def flower(s, x, y, r, color):
    for k in range(5):
        angle = 1.257*k
        petal = O(x+r*math.cos(angle), y+r*math.sin(angle), r*.79, r*.79)
        s.fill(petal, color)
        s.stroke(petal, r*.27, INK)
    s.fill(O(x, y, r*.6, r*.6), '#fbbc55')


def terrain(out):
    rng = random.Random(994)
    tile = Sprite(512, 512)
    tile.c.clear(rgb('#dfa26a'))
    clouds(tile, rng, True)
    for _ in range(95):
        x, y = rng.uniform(12,500), rng.uniform(12,500)
        r = rng.uniform(1,4)
        tile.fill(O(x,y,r,r*.65), rng.choice(['#924e39','#ffc48b']), 58)
    tile.save(out('path_moss'))

    s = Sprite(1920,1080)
    s.c.clear(rgb('#8fb768'))
    clouds(s, rng, False)
    for _ in range(68):
        x, y = rng.uniform(0,s.w), rng.uniform(0,s.h)
        for k in range(rng.randint(2,4)):
            u = x+k*8
            s.line([(u,y),(u+5,y-rng.uniform(3,8))],3,'#ffe895',95)
    for _ in range(96):
        x, y = rng.uniform(0,s.w), rng.uniform(0,s.h)
        for sign in [-1,1]:
            s.curve((x,y),(x+sign*5,y-18),(x+sign*rng.uniform(6,17),y-rng.uniform(15,30)),
                    3,'#243e39',85)
    for _ in range(24):
        flower(s,rng.uniform(0,s.w),rng.uniform(0,s.h),rng.uniform(2.4,4.6),'#f7e7b4')
    s.save(out('room_lights_out'))


# Other environments: same layering as the grove with their own palette and ground marks.
THEMES = {
    'frost': dict(road='#b3cbe0', road_clouds=['#6d8fb0', '#ffffff'], specks=['#7d9bbd', '#ffffff'],
                  ground='#e3f0f6', clouds=['#8fb3cf', '#ffffff', '#b9d6e6'], marks='twig', flecks='#ffffff'),
    'dunes': dict(road='#b98463', road_clouds=['#6f3946', '#f2c08a'], specks=['#7f4a35', '#e8b183'],
                  ground='#ecc583', clouds=['#c98a4b', '#fff0b8', '#d9a55c'], marks='dry', flecks='#fff3c4'),
    'ember': dict(road='#9c8686', road_clouds=['#3a2c3e', '#d8b3a0'], specks=['#4a3a52', '#e0c0b0'],
                  ground='#4e3d4b', clouds=['#2a1f2c', '#7a4a4a', '#ff7a3a'], marks='crack', flecks='#ffb066'),
}


def themed(out, name):
    pal = THEMES[name]
    rng = random.Random(sum(map(ord, name)))
    tile = Sprite(512, 512)
    tile.c.clear(rgb(pal['road']))
    clouds(tile, rng, True, pal['road_clouds'])
    for _ in range(95):
        x, y = rng.uniform(12, 500), rng.uniform(12, 500)
        r = rng.uniform(1, 4)
        tile.fill(O(x, y, r, r*.65), rng.choice(pal['specks']), 58)
    tile.save(out('path_' + name))

    s = Sprite(1920, 1080)
    s.c.clear(rgb(pal['ground']))
    clouds(s, rng, False, pal['clouds'])
    for _ in range(68):
        x, y = rng.uniform(0, s.w), rng.uniform(0, s.h)
        for k in range(rng.randint(2, 4)):
            u = x + k*8
            s.line([(u, y), (u+5, y-rng.uniform(3, 8))], 3, pal['flecks'], 95)
    for _ in range(80):
        x, y = rng.uniform(0, s.w), rng.uniform(0, s.h)
        if pal['marks'] == 'crack':
            pts = [(x, y)]
            for _ in range(3):
                pts.append((pts[-1][0] + rng.uniform(-22, 22), pts[-1][1] + rng.uniform(6, 18)))
            s.line(pts, 4, '#1f1622', 140)
            s.line(pts, 1.6, '#ff7a32', 170)
        elif pal['marks'] == 'twig':
            s.curve((x, y), (x+8, y-10), (x+rng.uniform(12, 22), y-rng.uniform(4, 14)), 3, '#6b5a6e', 110)
        else:
            for sign in [-1, 1]:
                s.curve((x, y), (x+sign*5, y-14), (x+sign*rng.uniform(6, 15), y-rng.uniform(12, 24)),
                        3, '#8a6b35', 110)
    s.save(out('room_' + name))

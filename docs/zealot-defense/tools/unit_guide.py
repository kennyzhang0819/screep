"""Build a per-unit guide (description, attacks, abilities with tooltips) for Zealot Defense units.
Layers: CASC game files (non-Warcraft/HotS) -> StarCoop (cache) -> DCS_Mode -> map."""
import os, re, glob, csv, sys, collections, mpyq
import xml.etree.ElementTree as ET
sys.path.insert(0, os.path.dirname(__file__))
from strings_load import load as load_strings, SC, MAP, MODS, COOP, BAD

OUT = sys.argv[1]
S = load_strings()
# extra name sources (ObjectStrings) for the map/mods/coop
for p in [f'{MAP}/enUS.SC2Data/LocalizedData/ObjectStrings.txt', f'{MODS}/DCS_Mode_9.SC2Mod/enUS.SC2Data/LocalizedData/ObjectStrings.txt']:
    if os.path.exists(p):
        for line in open(p, encoding='utf-8', errors='replace').read().splitlines():
            if '=' in line:
                k, v = line.split('=', 1); S.setdefault(k.strip('\ufeff'), v)

# ---------- catalogs ----------
FAM = re.compile(r'C(Abil|Unit|Weapon|Effect|Behavior|Button|Upgrade|Validator|Accumulator)')
CAT = collections.defaultdict(list)   # (family,id) -> [elements in load order]
def add_xml(data, tag):
    try:
        root = ET.fromstring(data)
    except ET.ParseError:
        return
    for el in root:
        m = FAM.match(el.tag)
        if not m or 'id' not in el.attrib: continue
        CAT[(m.group(1), el.attrib['id'])].append(el)

casc = []
for p in glob.glob(SC + '/*.xml'):
    b = open(p, 'rb').read()
    ids = re.findall(rb'<C[A-Z][A-Za-z]+\s+(?:default="1"\s+)?id="([^"]+)"', b)
    if not ids: continue
    bad = sum(1 for i in ids if BAD.search(i.decode('utf-8', 'replace')))
    if bad / len(ids) > 0.2: continue
    casc.append(b)
for b in casc: add_xml(b, 'casc')
a = mpyq.MPQArchive(COOP)
for n in a.files:
    if n.startswith(b'base.sc2data\\GameData') and n.endswith(b'.xml'):
        add_xml(a.read_file(n), 'coop')
for p in glob.glob(f'{MODS}/DCS_Mode_9.SC2Mod/Base.SC2Data/GameData/*.xml'):
    add_xml(open(p, 'rb').read(), 'dcs')
for p in glob.glob(f'{MAP}/Base.SC2Data/GameData/*.xml'):
    add_xml(open(p, 'rb').read(), 'map')
print('catalog entries', len(CAT), file=sys.stderr)

def chain(fam, i, depth=0):
    """layers for id, latest first, then parent's layers"""
    out = list(reversed(CAT.get((fam, i), [])))
    if depth > 12: return out
    par = next((e.attrib['parent'] for e in out if 'parent' in e.attrib), None)
    if par and par != i:
        out += chain(fam, par, depth + 1)
    return out

def array_links(fam, i, tag, attr='Link'):
    """union of array items across chain, honoring removed=1 on latest layers"""
    seen, removed, res = set(), set(), []
    for el in chain(fam, i):
        for c in el.findall(tag):
            v = c.attrib.get(attr)
            if not v: continue
            if c.attrib.get('removed') == '1': removed.add(v); continue
            if v in removed or v in seen: continue
            seen.add(v); res.append(v)
    return res

def gv(el, name):
    if name in el.attrib: return el.attrib[name]
    c = el.find(name)
    if c is not None: return c.attrib.get('value', c.attrib.get('DefaultButtonFace'))
    return None

def card_faces(i):
    """merge CardLayouts earliest->latest: indexed buttons patch, unindexed append, removed delete"""
    cards = {}
    for el in reversed(chain('Unit', i)):
        for pos, cl in enumerate(el.findall('CardLayouts')):
            ci = cl.attrib.get('index', str(pos))
            if cl.attrib.get('removed') == '1': cards.pop(ci, None); continue
            card = cards.setdefault(ci, [])
            for lb in cl.findall('LayoutButtons'):
                if 'index' in lb.attrib:
                    k = int(lb.attrib['index'])
                    while len(card) <= k: card.append(None)
                    if lb.attrib.get('removed') == '1': card[k] = None; continue
                    old = card[k]
                    merged = dict(old) if old else {}
                    for n in ('Face', 'Type', 'AbilCmd', 'Requirements'):
                        v = gv(lb, n)
                        if v is not None: merged[n] = v
                    card[k] = merged
                else:
                    card.append({n: gv(lb, n) or '' for n in ('Face', 'Type', 'AbilCmd', 'Requirements')})
    seen, res = set(), []
    for ci in sorted(cards, key=lambda x: (not x.isdigit(), int(x) if x.isdigit() else 0, x)):
        for b in cards[ci]:
            if not b or not b.get('Face') or b['Face'] in seen: continue
            seen.add(b['Face']); res.append(b)
    return res

def field(fam, i, path):
    parts = re.findall(r'([A-Za-z0-9_]+)(?:\[([^\]]+)\])?', path)
    for el in chain(fam, i):
        cur = [el]; ok = True
        for k, (name, idx) in enumerate(parts):
            last = k == len(parts) - 1
            nxt = []
            for c in cur:
                kids = c.findall(name)
                if idx:
                    if idx.isdigit():
                        withi = [x for x in kids if x.attrib.get('index') == idx]
                        kids = withi or (kids[int(idx):int(idx)+1] if not any('index' in x.attrib for x in kids) else [])
                    else:
                        kids = [x for x in kids if x.attrib.get('index') == idx]
                if kids: nxt += kids
                elif last and name in c.attrib: return c.attrib[name]
            if not nxt: ok = False; break
            cur = nxt
        if ok:
            for c in cur:
                if 'value' in c.attrib: return c.attrib['value']
    return None

CATNAME = {'Effect': 'Effect', 'Behavior': 'Behavior', 'Abil': 'Abil', 'Weapon': 'Weapon', 'Unit': 'Unit', 'Upgrade': 'Upgrade', 'Validator': 'Validator', 'Accumulator': 'Accumulator'}
REF = re.compile(r'([A-Z][A-Za-z]+),([^,\s()*+/-]+),([A-Za-z0-9_.\[\]]+)')

def resolve_d(attrs):
    if 'time' in attrs: return f"{attrs['time']} seconds"
    ref = attrs.get('ref', '')
    prec = int(attrs.get('precision', '0') or 0)
    bad = []
    def sub(m):
        c, i, p = m.groups()
        v = field(CATNAME.get(c, c), i, p) if c in CATNAME else None
        if v is None: bad.append(1); return '0'
        try: float(v); return v
        except ValueError: bad.append(1); return '0'
    expr = REF.sub(sub, ref)
    if bad or not re.fullmatch(r'[\d.\s()*+/-]+', expr): return '?'
    try:
        v = eval(expr, {'__builtins__': {}})
    except Exception:
        return '?'
    return f'{v:.{prec}f}' if prec else (str(int(round(v))) if abs(v - round(v)) < 1e-6 else f'{v:.2f}'.rstrip('0'))

def clean(t):
    if not t: return ''
    t = re.sub(r'<d\s+([^>]*?)/>', lambda m: resolve_d(dict(re.findall(r'(\w+)="([^"]*)"', m.group(1)))), t)
    t = re.sub(r'<d\s[^>]*$', '?', t)
    t = t.replace('<n/>', ' ').replace('<br/>', ' ')
    t = re.sub(r'<[^>]+>', '', t)
    return re.sub(r'\s+', ' ', t).strip()

GENERIC = {'Move', 'Stop', 'Attack', 'AttackMove', 'MoveHoldPosition', 'MovePatrol', 'Hold', 'HoldPosition', 'Patrol', 'Cancel',
           'CancelLast', 'CancelBuilding', 'CancelSlot', 'Rally', 'SetRallyPoint', 'SetWorkerRally', 'SelectBuilder', 'Halt', 'AcquireMove',
           'StopPlanetaryFortress', 'AttackBuilding', 'Gather', 'ReturnCargo', 'MoveTurn', 'StopGeneric', 'AttackRedirect', 'StopRedirect',
           'BuildingStop', 'HoldFire', 'WeaponHoldFire', 'Scan', 'ScanMove', 'Detection', 'Unknown'}

def unit_name(u):
    return clean(S.get(f'Unit/Name/{u}', '')) or u

def find_damage(eff, depth=0, hits=1):
    ch = chain('Effect', eff)
    if not ch or depth > 6: return None
    tag = ch[0].tag
    if tag == 'CEffectDamage':
        amt = field('Effect', eff, 'Amount')
        if not amt: return None
        txt = f'{float(amt):g} dmg' + (f' x{hits}' if hits > 1 else '')
        bonus = []
        for el in ch:
            for c in el.findall('AttributeBonus'):
                v = c.attrib.get('value'); k = c.attrib.get('index')
                if v and k and float(v) and k not in [b[0] for b in bonus]: bonus.append((k, v))
        if bonus: txt += ' (' + ', '.join(f'+{float(v):g} vs {k}' for k, v in bonus) + ')'
        if field('Effect', eff, 'AreaArray') or any(el.findall('AreaArray') for el in ch): txt += ' splash'
        return txt
    for nm in ('ImpactEffect', 'PeriodicEffectArray', 'InitialEffect', 'EffectArray', 'AreaArray'):
        kids = []
        for el in ch:
            for c in el.findall(nm):
                v = c.attrib.get('value') or c.attrib.get('Effect')
                if v and v not in kids: kids.append(v)
            if kids: break
        if nm == 'EffectArray' and kids and len(set(kids)) == 1: hits *= len(kids)
        for k in kids:
            r = find_damage(k, depth + 1, hits)
            if r: return r
    return None

def weapons(u):
    out = []
    for w in array_links('Unit', u, 'WeaponArray'):
        nm = clean(S.get(f'Weapon/Name/{w}', '')) or w
        tt = clean(S.get(f'Weapon/Tooltip/{w}', ''))
        rng = field('Weapon', w, 'Range'); per = field('Weapon', w, 'Period')
        eff = field('Weapon', w, 'DisplayEffect') or field('Weapon', w, 'Effect') or w
        dmg = find_damage(eff)
        bits = []
        if dmg: bits.append(dmg)
        if per: bits.append(f'every {float(per):g}s')
        if rng: bits.append(f'range {float(rng):g}')
        flags = ' '.join(c.attrib.get('index', '') for el in chain('Weapon', w)[:1] for c in el.findall('Options') if c.attrib.get('value') == '1')
        if 'Hidden' in flags: continue
        if '#' in nm: nm = w
        out.append((nm, ', '.join(bits), tt))
    # collapse identical turrets (e.g. 8 laser batteries)
    merged = collections.OrderedDict()
    for nm, st, tt in out:
        key = (st, tt) if st else (nm, st, tt)
        if key in merged: merged[key][3] += 1
        else: merged[key] = [nm, st, tt, 1]
    return [(nm + (f' x{n}' if n > 1 else ''), st, tt) for nm, st, tt, n in merged.values()]

def abilities(u):
    res, morphs, seen = [], [], set()
    for b in card_faces(u):
        f, typ, cmd, req = b.get('Face'), b.get('Type', ''), b.get('AbilCmd') or '', b.get('Requirements') or ''
        if cmd.startswith('FDTrainUnitForMorph'):
            ab, _, slot = cmd.partition(',')
            tgt = field('Abil', ab, f'InfoArray[{slot}].Unit')
            if tgt: morphs.append(tgt)
            continue
        if f in GENERIC or f in seen or typ in ('CancelSubmenu', 'Submenu', 'Undefined'): continue
        if req and typ == 'Passive': continue   # campaign upgrade indicators etc.
        nm = clean(S.get(f'Button/Name/{f}', ''))
        tt = clean(S.get(f'Button/Tooltip/{f}', ''))
        if not nm and not tt: continue
        if nm in ('Move', 'Stop', 'Attack', 'Hold Position', 'Patrol', 'Cancel', 'Rally', 'Set Rally Point', 'Set Worker Rally Point', 'Gather', 'Return Cargo'): continue
        seen.add(f); res.append((nm or f, tt, typ + (' (needs upgrade)' if req else '')))
    return res, morphs

# ---------- which units ----------
D = sys.argv[2]
groups = collections.defaultdict(set)
for r in csv.DictReader(open(f'{D}/bundles.csv', encoding='utf-8-sig')):
    if r['enabled'] != 'true': continue
    for m in re.finditer(r'(\d+)x ?([A-Za-z0-9_]+)', r['contents']):
        groups[m.group(2)].add(r['group_type'].replace('Random', ''))
for r in csv.DictReader(open(f'{D}/all_random_pool.csv', encoding='utf-8-sig')):
    groups[r['unit_id']].add('AllRandom:' + r['pool'])

rows, done = [], set()
queue = sorted(groups)
while queue:
    u = queue.pop(0)
    if u in done: continue
    done.add(u)
    abl, morphs = abilities(u)
    for t in morphs:
        groups[t].add('MorphFrom:' + u)
        if t not in done: queue.append(t)
    desc = clean(S.get(f'Button/Tooltip/{u}', '')) or clean(S.get(f'Unit/Description/{u}', ''))
    rows.append(dict(unit_id=u, name=unit_name(u), groups=' '.join(sorted(groups[u])), description=desc,
                     attacks=weapons(u), abilities=abl, morphs=morphs,
                     life=field('Unit',u,'LifeMax'), shields=field('Unit',u,'ShieldsMax'), armor=field('Unit',u,'LifeArmor'),
                     attributes=' '.join(c.attrib['index'] for el in chain('Unit',u)[:1] for c in el.findall('Attributes') if c.attrib.get('value')=='1')))

import json
json.dump(rows, open(OUT, 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print('units', len(rows), 'with desc', sum(1 for r in rows if r['description']),
      'with attacks', sum(1 for r in rows if r['attacks']), 'with abilities', sum(1 for r in rows if r['abilities']), file=sys.stderr)

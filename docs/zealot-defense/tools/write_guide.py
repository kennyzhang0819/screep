import json,csv,sys,re
R=json.load(open(sys.argv[1],encoding='utf-8')); out=sys.argv[2]
N={r['unit_id']:r['name'] for r in R}
def sect(r):
    g=r['groups']
    if 'Hero' in g.split(): return 'Heroes (500-gas Hero draw)'
    if 'Special' in g.split(): return 'Specials (1,000-gas Special draw)'
    if 'MorphFrom' in g and not any(x in g for x in ('General','Support','AllRandom')): return 'Morph variants (only reachable by morphing another unit)'
    if 'Support' in g.split(): return 'Support draw units'
    return 'General / All-Random units'
order=['Heroes (500-gas Hero draw)','Specials (1,000-gas Special draw)','Support draw units','General / All-Random units','Morph variants (only reachable by morphing another unit)']
def num(v):
    try: return f'{float(v):g}'
    except: return None
L=['# Zealot Defense RE: unit guide','',
'Every unit a player can get in Zealot Defense RE: what it is, its attack, its abilities, and what it can morph into. Text is the game\'s own tooltip text, pulled from the StarCraft II install (base game, campaign, co-op) with the map\'s and its mods\' changes layered on top.','',
'Notes on accuracy:',
'- Numbers inside tooltips are filled in from the game data; a `?` means the number lives somewhere the extractor could not resolve.',
'- Attack lines are base values before upgrades. HP and damage are best-effort: StarCraft\'s data stacks many layers, and a few units may show a campaign value where the map changes it by script.',
'- "Morphs into" comes from the map\'s morph buttons (`FDTrainUnitForMorph*`): a unit you draw can be turned into one of these variants.',
'- Draw groups: Hero, Special, Support, General are bundle draws; `AllRandom:<pool>` is the All-Random mode pool; `MorphFrom:<unit>` means reachable by morphing.','']
for s in order:
    rs=sorted([r for r in R if sect(r)==s],key=lambda r:r['name'].lower())
    L+=[f'## {s} ({len(rs)})','']
    for r in rs:
        L.append(f"### {r['name']} (`{r['unit_id']}`)")
        stats=[]
        if num(r.get('life')): stats.append(f"{num(r['life'])} HP")
        if num(r.get('shields')) and float(r['shields']): stats.append(f"{num(r['shields'])} shields")
        if num(r.get('armor')): stats.append(f"{num(r['armor'])} armor")
        if r.get('attributes'): stats.append(r['attributes'])
        meta=' · '.join(stats)
        L.append(f"*{r['groups']}*" + (f" · {meta}" if meta else ''))
        L.append('')
        if r['description']: L+=[r['description'],'']
        for nm,st,tt in r['attacks']:
            L.append(f"- **Attack: {nm}**" + (f" ({st})" if st else '') + (f": {tt}" if tt else ''))
        for nm,tt,typ in r['abilities']:
            tag=' *(passive)*' if typ.startswith('Passive') else ''
            if 'needs upgrade' in typ: tag+=' *(needs upgrade)*'
            L.append(f"- **{nm}**{tag}" + (f": {tt}" if tt else ''))
        if r['morphs']:
            L.append('- **Morphs into:** '+', '.join(f"{N.get(m,m)} (`{m}`)" for m in r['morphs']))
        L.append('')
open(out+'/unit-guide.md','w',encoding='utf-8').write('\n'.join(L))
with open(out+'/data/unit_guide.csv','w',encoding='utf-8-sig',newline='') as f:
    w=csv.writer(f); w.writerow(['unit_id','name','section','draw_groups','life','shields','armor','attributes','description','attacks','abilities','morphs_into'])
    for r in sorted(R,key=lambda r:(order.index(sect(r)),r['name'].lower())):
        w.writerow([r['unit_id'],r['name'],sect(r),r['groups'],num(r.get('life')) or '',num(r.get('shields')) or '',num(r.get('armor')) or '',r.get('attributes',''),r['description'],
            ' | '.join(f"{a[0]} ({a[1]})" for a in r['attacks']),
            ' | '.join(f"{a[0]}: {a[1]}" for a in r['abilities']),
            ', '.join(r['morphs'])])
print(len(L),'lines', {s:sum(1 for r in R if sect(r)==s) for s in order})

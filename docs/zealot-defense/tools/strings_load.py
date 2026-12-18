import os,re,glob,mpyq
SC='C:/Users/Kenny/AppData/Local/Temp/claude/s/768209822354/scratchpad/casc_out'
MAP='C:/Users/Kenny/Documents/StarCraft II/Maps/Extracted/ZealotDefenseRE_latest.SC2Map'
MODS='C:/Users/Kenny/Documents/StarCraft II/Mods'
COOP=r'C:/ProgramData/Blizzard Entertainment/Battle.net/Cache/ec/19/ec19d4ca188f1f6cfadcc26c9d73ad399c71f623251dd30ccd28ed4c18011126.s2ma'
BAD=re.compile(r'@LM|Storm_|War3|Grom|Jaina|Frontiers|^[A-Za-z]{4}(@|$)')
def parse(txt):
    d={}
    for line in txt.splitlines():
        if '=' in line:
            k,v=line.split('=',1); d[k.strip('\ufeff')]=v
    return d
def load():
    layers=[]
    # CASC text files: skip ones dominated by Warcraft/Heroes keys
    for p in glob.glob(SC+'/*.txt'):
        d=parse(open(p,encoding='utf-8',errors='replace').read())
        if not d: continue
        bad=sum(1 for k in d if BAD.search(k.split('/')[-1]))
        if bad/len(d)>0.2: continue
        layers.append(('casc',d))
    a=mpyq.MPQArchive(COOP)
    for n in a.files:
        if n.startswith(b'enus.sc2data') and n.endswith(b'GameStrings.txt'):
            layers.append(('coop',parse(a.read_file(n).decode('utf-8','replace'))))
    for mod in ['DCS_Mode_9.SC2Mod','MengskIgonMod.SC2Mod']:
        for p in glob.glob(f'{MODS}/{mod}/enUS.SC2Data/LocalizedData/GameStrings.txt'):
            layers.append(('mod',parse(open(p,encoding='utf-8',errors='replace').read())))
    layers.append(('map',parse(open(f'{MAP}/enUS.SC2Data/LocalizedData/GameStrings.txt',encoding='utf-8',errors='replace').read())))
    S={}
    for _,d in layers: S.update(d)
    return S

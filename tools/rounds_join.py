"""Joins the towns of several leagues (tools/rounds_league.gd) into the pool that ships with the game.
Run: python3 -I tools/rounds_join.py [grid=NAME] LEAGUE.json... (writes data/rounds/towns.json, a town to a line, or towns.NAME.json)
"""
import json, os, sys

BARE = {"watchpod", "gazer", "medic", "nurse", "ambulance", "bulb", "plague_grub"}  # who cannot hurt anybody

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "rounds", "towns.json")
GRID = next((a[5:] for a in sys.argv if a.startswith("grid=")), "")
if GRID:
    OUT = OUT.replace("towns.json", "towns.%s.json" % GRID)
towns = [t for path in sys.argv[1:] if not path.startswith("grid=") for t in json.load(open(path)) if any(h["kind"] not in BARE for h in t["houses"])]  # one without a weapon is a free win
towns.sort(key=lambda t: (t["round"], t["id"]))
with open(OUT, "w") as f:
    f.write("[\n" + ",\n".join(json.dumps(t, separators=(",", ":"), sort_keys=True) for t in towns) + "\n]\n")
print("%d towns" % len(towns))

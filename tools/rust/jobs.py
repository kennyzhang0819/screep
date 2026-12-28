#!/usr/bin/env python3
"""Fights for holding rust/ against the game (docs/rust.md): random towns of the units and commanders that are ported, from one house
to a full yard. jobs.py HOW_MANY SEED > jobs.jsonl; the ported houses are read from standard input, one to a line. With `shop` behind
the seed: players of the lab with random plans, who go shopping, and towns they lay out."""
import json, random, sys

WHO = {"lab_plain": 16, "night_agent": 16, "copyvine": 16, "grease_monk": 16, "architect": 16, "mole": 16, "duplicator": 12, "iron_sergeant": 16, "brood_matron": 16,
       "marshal": 16, "stoker": 16}

# Rules that only show where two of a kind meet: two slows, two stuns, two auras on one body. Random towns seldom have them.
TOGETHER = [("sapper", "canopy_ark"), ("thunderer", "elder_bloom", "mammoth", "rhino", "thornblade", "snapvine"), ("nest", "nurse", "bear", "wolf"), ("bulb", "bramble", "ironbark"),
            ("watchpod", "gazer", "blightwing"), ("sporecaller", "flamer", "sporecap", "dew_lens"), ("mosquito", "medic", "ambulance", "nurse"), ("kite_bloom", "snapvine", "mosquito", "raider"),
            ("marksman", "nightthorn", "chopper", "croc", "snapmine", "canopy_ark"), ("hacker", "bulb", "seed_gate", "nest", "moth"), ("pollen_mother", "medic", "watchpod", "gazer"),
            ("howitzer", "bomber", "skyhawk", "snapper"),
            ("thunderer", "thornblade"), ("elder_bloom", "thornblade", "rhino"), ("snapvine", "thornblade", "elder_bloom"),
            ("canopy_ark", "chopper", "bat", "kite_bloom", "skyhawk"), ("nest", "conscript", "wolf", "archer", "sporecaller"), ("elder_bloom", "ironbark", "bramble", "storm_lotus"), ("mammoth", "wolf", "guard", "rhino"),
            ("sporecap", "marksman", "sporecaller", "bulb"), ("mosquito", "hacker", "snapvine", "bat"), ("sporecap", "bear", "pollen_mother", "bomber"), ("mosquito", "marksman", "cruiser", "dew_lens"),
            ("sporecaller", "hacker", "ironbark", "howitzer"), ("bulb", "sporecap", "rhino", "rover"), ("snapvine", "nightthorn", "marksman", "sporecap"), ("sporecap", "mosquito", "seed_gate", "elder_bloom")]


def town(rng, who, kinds, n, levels, i):
    plots = rng.sample(range(16 - WHO[who], 16) if who != "duplicator" else range(12), min(n, WHO[who]))
    return {"v": 12, "id": "rust-%d" % i, "run": 0, "who": who, "round": 1, "wins": 0, "losses": 0, "hero": False,
            "houses": [{"plot": p, "kind": k, "makes": k, "level": l, "parts": rng.choice([1, 1, 2]) if l < 3 and who != "duplicator" else 1}
                       for p in plots for k in [rng.choice(kinds)] for l in [rng.choice(levels)]]}


def plan(rng, who, kinds):
    some = lambda part: rng.sample(kinds, rng.randint(0, int(len(kinds) * part)))
    return {"who": who, "worth": {k: rng.choice((round(rng.uniform(0.2, 3), 3), rng.uniform(0.2, 3), 1, 0)) for k in some(1)}, "path": {}, "scouts": rng.randint(0, 8),
            "rolls": rng.randint(0, 6), "bar": round(rng.uniform(0, 2), 2), "pair": rng.choice((0.0, -0.45, 2.0, round(rng.uniform(-0.3, 1.5), 2))), "kin": rng.choice((0.0, 2.0, round(rng.uniform(0, 1), 2))),
            "saves": rng.randint(1, 9), "order": rng.choice((0.0, 5.0, round(rng.uniform(0, 3), 2))), "column": {k: rng.randint(0, 3) for k in some(0.3)}}


def shopping(rng, kinds, i):
    who = list(WHO)[i % len(WHO)]
    if i % 5 == 4:
        # As few of a kind as a player who merges all he can would leave: one that is about to merge is put on the other.
        return {"do": "settle", "key": str(i), "town": town(rng, who, kinds, rng.randint(1, 12), [1, 1, 2, 3], i), "plan": plan(rng, rng.choice(list(WHO)), kinds) if i % 2 else {"worth": {}, "order": 1.0, "column": {}}}
    foes = [town(rng, "lab_plain", kinds, rng.randint(1, 6), [1], n) for n in range(rng.randint(1, 4))]
    return dict({"do": "run", "key": str(i), "plan": plan(rng, who, kinds), "seed": rng.randint(0, 2 ** 40), "rounds": sorted(rng.sample(range(1, 16), rng.randint(1, 6)))}, **({"foes": foes} if rng.random() < 0.7 else {}))


def main():
    kinds, rng = sys.stdin.read().split(), random.Random(int(sys.argv[2]))
    if "shop" in sys.argv:
        for i in range(int(sys.argv[1])):
            print(json.dumps(shopping(rng, kinds, i)))
        return
    pile = []
    for i in range(int(sys.argv[1])):
        n = rng.choice([1, 2, 3, 4, 5, 6, 8, 16] if i % 4 else [1, 2, 3])
        levels = rng.choice([[1], [1], [1, 1, 2], [1, 2, 3]] if n < 8 else [[1], [1], [1, 1, 1, 2]])
        if len(pile) < 3:
            pile += rng.sample(kinds, len(kinds))
        few = [pile.pop() for _ in range(rng.randint(1, 3))] if rng.random() < 0.7 else kinds
        theirs = kinds
        if i % 8 == 5:  # some who cannot be hit: these fights go to the clock, or to a clearing away
            few, theirs = [[k for k in kinds if k in some] or kinds for some in (("guard", "wolf", "bear", "buggy", "sapper"), ("bat", "storm_lotus", "guard"))]
        elif i % 8 in (1, 3, 6):
            few = [k for k in rng.choice(TOGETHER) if k in kinds] or kinds
            theirs = [k for k in rng.choice(TOGETHER) if k in kinds] or kinds
            n = rng.choice((4, 6, 9))
            if rng.random() < 0.4:  # tough ones, who live to feel the second of two
                n, levels = rng.choice((3, 4)), [3]
        whos = [rng.choice(list(WHO)) for _ in "ab"]
        print(json.dumps({"do": "fight", "key": str(i), "seed": rng.randint(1, 10 ** 6), "a": town(rng, whos[0], few, n, levels, i),
                          "b": town(rng, whos[1], theirs, max(1, n + rng.randint(-1, 1)), levels, i)}))


main()

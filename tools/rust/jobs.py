#!/usr/bin/env python3
"""Fights for holding rust/ against the game (docs/rust.md): random towns of the units and commanders that are ported, from one house
to a full yard. jobs.py HOW_MANY SEED > jobs.jsonl; the ported houses are read from standard input, one to a line."""
import json, random, sys

WHO = {"lab_plain": 16, "night_agent": 16, "copyvine": 16, "grease_monk": 16, "architect": 16, "mole": 16, "duplicator": 12, "iron_sergeant": 16, "brood_matron": 16,
       "marshal": 16, "stoker": 16}


def town(rng, who, kinds, n, levels, i):
    plots = rng.sample(range(16 - WHO[who], 16) if who != "duplicator" else range(12), min(n, WHO[who]))
    return {"v": 10, "id": "rust-%d" % i, "run": 0, "who": who, "round": 1, "wins": 0, "losses": 0, "hero": False,
            "houses": [{"plot": p, "kind": k, "makes": k, "level": l, "parts": rng.choice([1, 1, 2]) if l < 3 and who != "duplicator" else 1}
                       for p in plots for k in [rng.choice(kinds)] for l in [rng.choice(levels)]]}


def main():
    kinds, rng = sys.stdin.read().split(), random.Random(int(sys.argv[2]))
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
        whos = [rng.choice(list(WHO)) for _ in "ab"]
        print(json.dumps({"do": "fight", "key": str(i), "seed": rng.randint(1, 10 ** 6), "a": town(rng, whos[0], few, n, levels, i),
                          "b": town(rng, whos[1], theirs, max(1, n + rng.randint(-1, 1)), levels, i)}))


main()

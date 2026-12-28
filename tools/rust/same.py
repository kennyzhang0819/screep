#!/usr/bin/env python3
"""Whether two files of answers to the same fights agree (docs/rust.md): same.py GAME RUST. Of tools/lab/worker.gd and of screep-fight."""
import json, sys

KEYS = ("r", "t", "looks", "came", "left", "print")


def rows(path):
    return {r["key"]: r for r in map(json.loads, open(path, encoding="utf-8"))}


a, b = rows(sys.argv[1]), rows(sys.argv[2])
bad = [k for k in a if "error" in a[k] or any(a[k].get(x) != b.get(k, {}).get(x) for x in KEYS)]
for k in bad[:8]:
    print("fight %s: %s" % (k, [(x, a[k].get(x), b.get(k, {}).get(x)) for x in KEYS if a[k].get(x) != b.get(k, {}).get(x)] or a[k]))
took = [sum(r["ms"] for r in x.values()) for x in (a, b)]
print("%d of %d answers the same; %.1f s in the game, %.3f s in Rust, %.0f times as fast" % (len(a) - len(bad), len(a), took[0] / 1000, took[1] / 1000, took[0] / max(took[1], 1e-9)))
sys.exit(1 if bad or len(a) != len(b) or not a else 0)

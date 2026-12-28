#!/usr/bin/env python3
"""Whether two files of answers to the same fights agree (docs/rust.md): same.py GAME RUST. Of tools/lab/worker.gd and of screep-fight."""
import json, sys

# Down to how a number is written: the lab makes its keys from answers.
said = lambda r: {k: json.dumps(v, sort_keys=True) for k, v in r.items() if k not in ("ms", "key")}


def rows(path):
    return {r["key"]: r for r in map(json.loads, open(path, encoding="utf-8"))}


a, b = rows(sys.argv[1]), rows(sys.argv[2])
bad = [k for k in a if "error" in a[k] or said(a[k]) != said(b.get(k, {}))]
for k in bad[:8]:
    x, y = said(a[k]), said(b.get(k, {}))
    print("%s: %s" % (k, [(n, x.get(n), y.get(n)) for n in sorted(set(x) | set(y)) if x.get(n) != y.get(n)] or a[k]))
took = [sum(r["ms"] for r in x.values()) for x in (a, b)]
print("%d of %d answers the same; %.1f s in the game, %.3f s in Rust, %.0f times as fast" % (len(a) - len(bad), len(a), took[0] / 1000, took[1] / 1000, took[0] / max(took[1], 1e-9)))
sys.exit(1 if bad or len(a) != len(b) or not a else 0)

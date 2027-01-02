"""Who stands about in a fight though there is somebody he could hit (docs/rounds.md, "Nobody stands about"): all armies of the run against the
towns the game ships, of every hero, and those towns against each other. Somebody stands about who for two seconds neither strikes nor casts nor gets
nearer to the nearest he can hit or to whom he goes for, and is not kept from it by the other side.

    python3 tools/lab/idle.py [--towns 3] [--seed 1] [--out FILE] [--show 12]

--towns is of every hero against every army, --out keeps every case with its fight, to play again. Needs rust/ built (docs/rust.md)."""
import argparse, collections, json, os, random, subprocess, tempfile, types

import fast, zombies
from rules import ROOT



FIELD = types.SimpleNamespace(rows=3)  # of the grid, which zombies.army asks for


def jobs(many, seed, game):
    rng = random.Random(seed)
    towns = [json.loads(l.rstrip().rstrip(",")) for l in open(os.path.join(game, "data/rounds/towns.json"), encoding="utf-8") if l.startswith("{")]
    acts = zombies.played(json.load(open(os.path.join(game, zombies.ZOMBIES), encoding="utf-8"))["acts"], None)
    of = collections.defaultdict(list)
    for t in towns:
        of[t["round"], t["who"]].append(t)
    last = max(n for n, _ in of)
    out = []
    for (n, who), all_ in sorted(of.items()):
        for stage in [n] + ([n + 1] if n == last else []):
            for i in range(len(acts[stage - 1])):
                for t in rng.sample(all_, min(many, len(all_))):
                    out.append({"do": "fight", "key": "run %d.%d %s %s" % (stage, i, who, t["id"]), "a": t, "b": zombies.army(FIELD, acts, stage, i), "seed": rng.randrange(1, 1000)})
        for t in rng.sample(all_, min(many, len(all_))):
            foe = rng.choice([x for x in towns if x["round"] == n and x["id"] != t["id"]])
            out.append({"do": "fight", "key": "versus %d %s %s %s %s" % (n, who, t["id"], foe["who"], foe["id"]), "a": t, "b": foe, "seed": rng.randrange(1, 1000)})
    return out


def cause(c):
    h = c["how"]
    still = c["moved"] < 0.5 and c["way"] < 1.5
    if not h["room"]:
        return "no free place to hit from"
    if h["gap"] < h["min"]:
        return "too close for its gun"
    if h["gap"] <= h["range"]:
        return "idles with somebody in reach"
    if c["x"] < -1.0 and c["away"] > 1.0:
        return "turns back" if h["order"] != "stop" else "stands far behind"
    if still:
        return "stands" if h["target"] else "stands and knows of nobody"
    return "goes round and round"


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--towns", type=int, default=3)
    a.add_argument("--seed", type=int, default=1)
    a.add_argument("--out")
    a.add_argument("--show", type=int, default=12)
    a.add_argument("--game", default=ROOT, help="another copy of the game, whose own program plays it")
    a = a.parse_args()
    todo = jobs(a.towns, a.seed, a.game)
    with tempfile.TemporaryDirectory() as tmp:
        asked, told = os.path.join(tmp, "jobs"), os.path.join(tmp, "out")
        with open(asked, "w", encoding="utf-8") as f:
            f.writelines(json.dumps(j) + "\n" for j in todo)
        subprocess.run([os.path.join(a.game, os.path.relpath(fast.PROGRAM, ROOT)), a.game, "idle", asked, told], check=True)
        rows = [json.loads(l) for l in open(told, encoding="utf-8")]
    bad = [r for r in rows if "error" in r]
    for r in bad[:3]:
        print(r["key"], r["error"])
    good = [(j, r) for j, r in zip(todo, rows) if "error" not in r]
    for where in ("run", "versus"):
        some = [(j, r) for j, r in good if j["key"].startswith(where)]
        cases = [(c, j) for j, r in some for c in r["idle"]]
        alive = sum(r["alive"] for _, r in some)
        print("\n%s: %d fights, %d cases in %d of them, %.2f%% of the time of all who have a weapon and somebody to hit" % (where, len(some), len(cases), sum(bool(r["idle"]) for _, r in some), 100 * sum(c["long"] for c, _ in cases) / max(1, alive)))
        by = collections.defaultdict(list)
        for c, j in cases:
            by[cause(c)].append((c, j))
        for why, l in sorted(by.items(), key=lambda x: -sum(c["long"] for c, _ in x[1])):
            kinds = collections.Counter("%s %s" % (("ours", "theirs")[c["side"]], c["kind"]) for c, _ in l).most_common(a.show)
            worst, j = max(l, key=lambda x: x[0]["long"])
            print("  %-32s %5d, %6.0f s in all, longest %4.1f s: %s in %s, seed %d, from tick %d" % (why, len(l), sum(c["long"] for c, _ in l) / 30, worst["long"] / 30, worst["kind"], j["key"], j["seed"], worst["from"]))
            print("      " + ", ".join("%s %d" % k for k in kinds))
    if a.out:
        with open(a.out, "w", encoding="utf-8") as f:
            f.writelines(json.dumps(dict(c, cause=cause(c), fight=j)) + "\n" for j, r in good for c in r["idle"])


if __name__ == "__main__":
    main()

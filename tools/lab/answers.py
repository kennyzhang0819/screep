"""How hard the zombie run is for somebody who looks at the army that waits and answers it (docs/zombie-run.md). The players of zombies.py buy blindly, so
a run that is even for them is easy for a person. Here one has several towns to choose from in each round, all his own hero's, and takes one that wins.
He knows how the fight ends, which nobody does, so this is a little better than a person is.

    python3 tools/lab/answers.py [--runs 8] [--of 1,3] [--seed 5]      after tools/lab/zombies.py with the same seed, whose lessons it uses

--runs is of every hero, --of how many towns there are to choose from. The aim: of three, about half of the runs are won, and the bosses are the hardest."""
import argparse, collections, json, os, random, statistics

import balance, rules, zombies
from balance import lord


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--runs", type=int, default=8)
    a.add_argument("--of", default="1,3")
    a.add_argument("--seed", type=int, default=5)
    a.add_argument("--jobs", type=int, default=os.cpu_count() or 2)
    a = a.parse_args()
    many = [int(k) for k in a.of.split(",")]
    r = rules.freeze(".", ".")
    b = balance.Bench(balance.mixed(r.dir), a.jobs, os.path.join(zombies.HOME, "tmp-%d" % os.getpid()))
    acts = zombies.played(json.load(open(os.path.join(r.dir, zombies.ZOMBIES), encoding="utf-8"))["acts"], None)
    homes = {w: e.get("pack") for w, e in json.load(open(os.path.join(r.dir, rules.FILES["commanders"]), encoding="utf-8")).items()}
    known = json.load(open(os.path.join(zombies.HOME, "%d.belief.json" % a.seed), encoding="utf-8"))
    pl, rng = balance.Players(b, a.seed, lambda t: None, known), random.Random("%d answers" % a.seed)
    runs = []
    for w in [w for w in b.who if homes.get(lord(w)) == b.pack(w)]:
        for _ in range(a.runs):
            picks = [rng.randrange(len(s)) for s in acts]
            plans = [dict(balance.drawn(b, w, pl.units, pl.habits, pl.rng, pl.nrng, 0.6), **zombies.WAYS["merges"]) for _ in range(max(many))]
            runs.append((lord(w), picks, [zombies.Player(q, rng.randrange(1, 10 ** 6), picks) for q in plans]))
    each = [p for _, _, ps in runs for p in ps]
    for p, row in zip(each, b.play([{"do": "run", "plan": p.plan, "seed": p.seed, "rounds": zombies.TURNS} for p in each])):
        p.towns = [x["town"] for x in row["towns"]]
    for k in many:
        won, lost, first = [0] * len(runs), [0] * len(runs), collections.defaultdict(list)
        for turn in zombies.TURNS:
            on = [i for i in range(len(runs)) if won[i] < zombies.STAGES and lost[i] < zombies.LIVES]
            if not on:
                break
            rows = b.play([{"do": "fight", "a": runs[i][2][j].towns[turn - 1], "b": zombies.army(b, acts, won[i] + 1, runs[i][1][won[i]]), "seed": 1} for i in on for j in range(k)])
            for n, i in enumerate(on):
                good = any(x["r"] > 0 for x in rows[n * k:n * k + k])
                first[won[i] + 1].append(good)
                won[i], lost[i] = won[i] + good, lost[i] + (not good)
        share = lambda l: "%.0f%%" % (100 * statistics.fmean(l))
        print("\nBest of %d: %s of %d runs won, %s without losing a life" % (k, share([w >= zombies.STAGES for w in won]), len(runs), share([w >= zombies.STAGES and not l for w, l in zip(won, lost)])))
        print("fights won by round: " + ", ".join("%d %s" % (n, share(first[n])) for n in sorted(first)))
        print("runs won by hero: " + ", ".join("%s %s" % (h, share([w >= zombies.STAGES for w, x in zip(won, runs) if x[0] == h])) for h in sorted({x[0] for x in runs})))


if __name__ == "__main__":
    main()

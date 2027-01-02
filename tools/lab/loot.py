"""What the units are worth that Night Agent steals from the armies of Start (data/squad/packs/zombies.stolen.json), beside those one can buy: in towns of the lab's
players, two houses are changed for two of each kind in turn, at level 2, and all of these fight the same army or town. The aim is that a stolen kind does
about as well as the units of its tier in the shop of the Humans, scouts aside, and never better than the best of them.

    python3 tools/lab/loot.py [--towns 48] [--seed 5] [--draft]      after tools/lab/zombies.py with the same seed, whose lessons it uses"""
import argparse, json, os, random, statistics

import balance, fast, rules, zombies
from balance import lord

AT = {1: (3, 5), 2: (5, 8), 3: (7, 10), 4: (10, 13), 5: (12, 15)}  # the rounds a tier is weighed in


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--towns", type=int, default=48, help="for each tier")
    a.add_argument("--seed", type=int, default=5)
    a.add_argument("--tiers", default="1,2,3,4,5")
    a.add_argument("--jobs", type=int, default=os.cpu_count() or 2)
    a.add_argument("--draft", action="store_true", help="by a port that has not been held against the scripts yet")
    a = a.parse_args()
    r = rules.freeze(".", ".")
    why = "" if a.draft else fast.why_not(r.dir) or fast.why_no_shop(r.dir)
    if why:
        raise SystemExit("%s: run tools/rust/check.py first, or take --draft" % why)
    b = balance.Bench(balance.mixed(r.dir), a.jobs, os.path.join(zombies.HOME, "tmp-%d" % os.getpid()))
    acts = zombies.played(json.load(open(os.path.join(r.dir, zombies.ZOMBIES), encoding="utf-8"))["acts"], None)
    known = json.load(open(os.path.join(zombies.HOME, "%d.belief.json" % a.seed), encoding="utf-8"))
    pl, rng = balance.Players(b, a.seed, lambda t: None, known), random.Random("%d loot" % a.seed)
    thief = next(w for w in b.who if "steals" in b.who[w] and b.pack(w) == "humans")
    hero = [w for w in b.who if b.pack(w) == "humans" and lord(w) in ("marshal", "grease_monk", "night_agent")]
    plans = [dict(balance.drawn(b, rng.choice(hero), pl.units, pl.habits, pl.rng, pl.nrng, 0.6), **zombies.WAYS["merges"]) for _ in range(a.towns)]
    rounds = sorted({x for some in AT.values() for x in some})
    runs = [{int(x["round"]): x["town"] for x in row["towns"]} for row in b.play([{"do": "run", "plan": p, "seed": rng.randrange(1, 10 ** 6), "rounds": rounds} for p in plans])]
    print("| Tier | Kind | Units | Lead, points off the mean of the tier | Fights won |\n|---|---|---|---|---|")
    for tier in map(int, a.tiers.split(",")):
        bought = [k for k, t in b.pool["humans"].items() if t == tier and not b.scout(k)]
        kinds = bought + [k for k, h in b.houses.items() if h.get("stolen", {}).get("tier") == tier]
        towns, foes, whose = [], [], []
        for i, (plan, run) in enumerate(zip(plans, runs)):
            at = AT[tier][i % 2]
            town = dict(run[at], who=thief, pack="humans")
            out = set(rng.sample([h["plot"] for h in town["houses"]], min(2, len(town["houses"]))))
            stage = rng.choice([s for s in range(max(1, at - 1), min(15, at + 1) + 1)])
            foe = zombies.army(b, acts, stage, rng.randrange(len(acts[stage - 1]))) if i % 4 < 3 else runs[i - 1][at]
            for k in kinds:
                towns.append(dict(town, houses=[h for h in town["houses"] if h["plot"] not in out] + [{"plot": p, "kind": k, "makes": k, "level": 2, "parts": 1} for p in sorted(out)]))
                foes.append(foe), whose.append(plan)
        rows = b.play([{"do": "fight", "a": t, "b": f, "seed": 1} for t, f in zip(balance.laid(b, towns, whose), foes)])
        lead = {k: [100 * (x["looks"][-1][0] - x["looks"][-1][2]) for x in rows[i::len(kinds)]] for i, k in enumerate(kinds)}
        won = {k: statistics.fmean(x["r"] > 0 for x in rows[i::len(kinds)]) for i, k in enumerate(kinds)}
        mean = [statistics.fmean(lead[k][i] for k in bought) for i in range(len(plans))]
        for k in sorted(kinds, key=lambda k: -statistics.fmean(lead[k])):
            off = [x - m for x, m in zip(lead[k], mean)]
            print("| %d | %s | %d | %+.0f ± %.0f | %.0f |" % (tier, "**%s**" % k if k not in bought else k, b.houses[k]["units"], statistics.fmean(off), 1.96 * statistics.stdev(off) / len(off) ** 0.5, 100 * won[k]))


if __name__ == "__main__":
    main()

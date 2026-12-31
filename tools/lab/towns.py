"""What towns look like and what pays in the build phase (docs/balance-lab.md, "Towns"): how full, how merged and how big they are, of which tiers
the winning ones are, whether whoever merges beats whoever spreads out of the same shop, and how commanders and packs do meanwhile.
Its players learn first, as those of balance.py do. Half an effort is some 5,000 fights.

    python3 tools/lab/towns.py [--seed 6] [--effort 0.5] [--change change.json] [--ideas FILE.belief.json]"""
import argparse, collections, json, os, random, statistics, time

import balance, fast, rules
from balance import ROUNDS, lord

HOME = os.path.join(rules.HOME, "towns")
AT = (3, 6, 9, 12, 14)
PLAIN = lambda w: lord(w) not in ("duplicator", balance.NOBODY)


class Bench(balance.Bench):
    def full_runs(self, plans, seeds, foes):
        """Runs of these plans with where the copper went: [{round: {town, left, spent, paid}}]."""
        jobs = [dict({"do": "run", "plan": p, "seed": s, "rounds": ROUNDS}, **({"foes": [foes[(s + r) % len(foes)][r] for r in ROUNDS]} if foes and "steals" in self.who[p["who"]] else {})) for p, s in zip(plans, seeds)]
        return [{int(x["round"]): x for x in row["towns"]} for row in self.play(jobs)]

    def clash(self, pairs, rng):
        """[(points of the first, seconds, units that came first and second)]"""
        turned = [rng.random() < 0.5 for _ in pairs]
        rows = self.play([{"do": "fight", "a": b if t else a, "b": a if t else b, "seed": 1} for (a, b), t in zip(pairs, turned)])
        return [(0.5 + 0.5 * (-1 if t else 1) * r["r"], r["t"], *(r["came"][::-1] if t else r["came"])) for r, t in zip(rows, turned)]

    def wants(self, town):
        """How many units a town would send if there were no limit."""
        m = self.who[town["who"]].get("merge", self.rules["MERGE"])
        return sum(self.houses[h["makes"]]["units"] * (((self.rules["MERGE"] if int(h["level"]) >= self.rules["LEVELS"] else m) * (int(h["level"]) - 1) or 1) + int(h.get("parts", 1)) - 1) for h in town["houses"] if h["makes"] in self.houses)


def looks(b, town):
    """What there is to say of a town."""
    n = [b.copies(town["who"], h) for h in town["houses"]]
    pool = b.shop[town["who"]]
    tier = [pool.get(h["kind"], b.tier(h["kind"])) for h in town["houses"]]
    all_ = max(1, sum(n))
    share = lambda l: sum(c for c, h in zip(n, town["houses"]) if int(h["level"]) >= l) / all_
    return {"plots": len(n), "full": float(len(n) >= b.who[town["who"]].get("plots", b.cells)), "kinds": len({h["kind"] for h in town["houses"]}), "copies": sum(n), "copper in level 2+": share(2), "copper in level 3": share(3),
            "plots of tiers 1, 2": sum(t <= 2 for t in tier), "plots of tier 5": sum(t == 5 for t in tier), "copper in tier 5": sum(c for c, t in zip(n, tier) if t == 5) / all_,
            "grown": sum(int(h.get("grown", 0)) for h in town["houses"]) / max(1, len(n)), "units": b.wants(town), "over the limit": float(b.wants(town) > b.rules["LIMIT"])}


def mean(rows):
    return {k: statistics.fmean(r[k] for r in rows) for k in rows[0]} if rows else {}


def measure(b, seed, effort, say, known=None):
    times = lambda k: max(1, round(k * effort))
    pl = balance.Players(b, seed, say, known)
    for i in range(3 if known else 6):
        say("lesson %d" % (i + 1))
        pl.turn(times(6))
    rng = random.Random("%s towns" % seed)
    plans, homes, full = collections.defaultdict(list), collections.defaultdict(list), collections.defaultdict(list)
    twice = [p for p in pl.crowd(balance.PLANS, 0.6) for _ in range(balance.SEEDS)]
    for p, run in zip(twice, b.full_runs(twice, [rng.randrange(1, 10 ** 6) for _ in twice], pl.foes)):
        plans[p["who"]].append(p)
        full[p["who"]].append(run)
        homes[p["who"]].append({k: x["town"] for k, x in run.items()})
    out = {"belief": pl.belief(), "pair": collections.Counter(str(p["pair"]) for w in plans if PLAIN(w) for p in plans[w][::2]),
           "towns": {k: mean([dict(looks(b, x[k]["town"]), left=x[k]["left"], sold=x[k]["spent"]["sold"]) for w in full if PLAIN(w) for x in full[w]]) for k in AT}}
    say("the good ones meet")
    pairs, of = [], []
    for k in ROUNDS:
        for _ in range(times(20)):
            order = rng.sample(list(homes), len(homes))
            for x, y in zip(order[::2], order[1::2]):
                m, n = rng.randrange(len(homes[x])), rng.randrange(len(homes[y]))
                pairs.append((homes[x][m][k], homes[y][n][k]))
                of.append((x, m, y, n, k))
    got = b.clash(pairs, rng)
    rows = [((x, m // 2), (y, n // 2), g[0], x, y, k) for (x, m, y, n, k), g in zip(of, got)]
    real = [w for w in rows if balance.NOBODY not in (lord(w[3]), lord(w[4]))]
    out["commander"] = balance.table(real, b, lambda w: [lord(w)])
    out["pack"] = balance.table([w for w in real if b.pack(w[3]) != b.pack(w[4])], b, lambda w: [b.pack(w)])
    out["fights"] = {k: {"seconds": statistics.fmean(g[1] for o, g in zip(of, got) if o[4] == k), "units a side": statistics.fmean((g[2] + g[3]) / 2 for o, g in zip(of, got) if o[4] == k)} for k in AT}
    out["winners"] = {k: mean([looks(b, homes[w][m][k]) for (x, m0, y, n0, r), g in zip(of, got) if r == k and g[0] != 0.5 for w, m in [(x, m0) if g[0] > 0.5 else (y, n0)] if PLAIN(w)]) for k in AT}
    there = balance.presence(b, homes, real)
    out["there"] = sorted(((round(v), "%s %d" % (k, b.pool[p][k])) for (p, k), v in there.items()), reverse=True)
    say("the same plan out of the same shop, keen on merging and avoiding it")
    some = rng.sample([p for w in homes if PLAIN(w) for p in plans[w][::2]], min(times(400), sum(len(plans[w]) // 2 for w in homes if PLAIN(w))))
    seeds = [rng.randrange(1, 10 ** 6) for _ in some]
    a, z = ([{k: x["town"] for k, x in run.items()} for run in b.full_runs([dict(p, **new) for p in some], seeds, pl.foes)] for new in ({"pair": 0.8, "swap": 0.5}, {"pair": -0.3, "swap": 0.5}))
    out["merging"] = {k: (100 * statistics.fmean(g[0] for g in b.clash([(x[r], y[r]) for x, y in zip(a, z) for r in (k - 1, k, k + 1)], rng)), 3 * len(a)) for k in (6, 9, 12)}
    say("where they stand")
    pairs = []
    for _ in range(times(300)):
        w = rng.choice([w for w in homes if PLAIN(w) and not {"plots", "digs", "line"} & set(b.who[w])])
        t = homes[w][rng.randrange(len(homes[w]))][rng.randint(5, 12)]
        pairs.append((t, dict(t, houses=[dict(h, plot=(b.cells // b.rows - 1 - h["plot"] // b.rows) * b.rows + h["plot"] % b.rows) for h in t["houses"]])))
    out["order"] = (100 * statistics.fmean(g[0] for g in b.clash(pairs, rng)), len(pairs))
    return out, homes, plans, rng


def paper(m):
    L = ["Keen on merging against avoiding it, rounds 6, 9, 12: " + ", ".join("%.0f%% of %d" % v for v in m["merging"].values()), "In order against back to front: %.0f%% of %d" % m["order"],
         "What good players want of merging (`pair`): " + ", ".join("%s: %d" % x for x in sorted(m["pair"].items())), ""]
    for what in ("towns", "winners", "fights"):
        L += ["| %s, round | %s |" % (what.capitalize(), " | ".join(map(str, AT))), "|---" * (len(AT) + 1) + "|"]
        L += ["| %s | %s |" % (k, " | ".join("%.2f" % m[what][r][k] for r in AT)) for k in m[what][AT[0]]] + [""]
    for what in ("pack", "commander"):
        for w in sorted({k[0] for k in m[what]}, key=lambda w: -m[what][w, None][0]):
            L.append("%-14s %s" % (w, "  ".join("%s %.0f ±%.0f" % ((s or "all",) + m[what][w, s][:2]) for s in (None, *balance.STAGES))))
        L.append("")
    return L + ["In winning towns of rounds 9 to 14, %: " + ", ".join("%s %d" % (k, v) for v, k in m["there"])]


def bench(change, jobs, label="towns"):
    r = rules.freeze(".", ".", change, label)
    why = fast.why_not(r.dir) or fast.why_no_shop(r.dir)
    if why:
        raise SystemExit("%s: run tools/rust/check.py first" % why)
    return Bench(balance.mixed(r.dir), jobs, os.path.join(HOME, "tmp-%d" % os.getpid())), r


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--seed", type=int, default=6)
    p.add_argument("--effort", type=float, default=0.5)
    p.add_argument("--jobs", type=int, default=4)
    p.add_argument("--change")
    p.add_argument("--ideas")
    p.add_argument("--out", help="NAME of what it writes in build/lab/towns")
    a = p.parse_args()
    began = time.time()
    b, r = bench(json.load(open(a.change, encoding="utf-8")) if a.change else None, a.jobs)
    m, *_ = measure(b, a.seed, a.effort, lambda t: print(time.strftime("%H:%M:%S"), t, flush=True), json.load(open(a.ideas, encoding="utf-8")) if a.ideas else None)
    base = os.path.join(HOME, a.out or "%s-%d" % (r.id, a.seed))
    json.dump(m.pop("belief"), open(base + ".belief.json", "w", encoding="utf-8"))
    print("\n" + "\n".join(paper(m)))
    print("%d fights, %.0f s; players kept in %s.belief.json" % (b.fights, time.time() - began, base))

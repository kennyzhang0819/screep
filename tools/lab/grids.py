"""How towns look and what wins on another grid (docs/balance/2026-12-29-nine.md): the variants of data/rounds/grids.json, each with players who
learned on it from nothing (balance.py), measured the same way. One variant and seed at a time, a JSON to each:

    python3 tools/lab/grids.py NAME [--seed 6] [--effort 1] [--jobs 2] [--parts builds,units]      # plain is the game as it is
    python3 tools/lab/grids.py --table NAME...                                                    # side by side, over all seeds there are"""
import argparse, collections, glob, json, math, os, random, statistics, sys, time

import balance, fast, pool, rules
from balance import lord, spread, stage

balance.ROUNDS = ROUNDS = list(range(1, 15))
balance.STAGES["late"] = (9, 14)
HOME = os.path.join(rules.HOME, "grids")
AT = (3, 5, 6, 9, 11, 12, 14)


class Bench(balance.Bench):
    def full_runs(self, plans, seeds, foes):
        """Runs of these plans with where the copper went: [{round: {town, left, spent, paid}}]."""
        jobs = [dict({"do": "run", "plan": p, "seed": s, "rounds": ROUNDS}, **({"foes": [foes[(s + r) % len(foes)][r] for r in ROUNDS]} if foes and "steals" in self.who[p["who"]] else {})) for p, s in zip(plans, seeds)]
        return [{int(x["round"]): x for x in row["towns"]} for row in self.play(jobs)]

    def clash(self, pairs, rng):
        """[(points of the first, his lead, seconds, units that came first and second)]"""
        turned = [rng.random() < 0.5 for _ in pairs]
        rows = self.play([{"do": "fight", "a": b if t else a, "b": a if t else b, "seed": 1} for (a, b), t in zip(pairs, turned)])
        out = []
        for r, t in zip(rows, turned):
            x, s = r["looks"][-1], -1 if t else 1
            out.append((0.5 + 0.5 * s * r["r"], s * (x[0] - x[2]) * abs(x[0] - x[2]), r["t"], *(r["came"][::-1] if t else r["came"])))
        return out

    def units(self, town):
        """How many units a town would send if there were no limit."""
        r, sum_ = self.rules, 0
        for h in town["houses"]:
            many, l = self.houses[h["kind"]].get("many", False), int(h["level"])
            n = 1 if l == 1 else r["LEVEL_UNITS"] if l == 2 else (r["MANY_UNITS"] if many else r["TOP_UNITS"]) if l == 3 else r["MANY_LAST_UNITS"] if many else r["LAST_UNITS"]
            sum_ += self.houses[h["makes"]]["units"] * (n + int(h.get("parts", 1)) - 1) if h["makes"] in self.houses else 0
        return sum_


def looks(b, town):
    """What there is to say of a town."""
    n = [b.copies(town["who"], h) for h in town["houses"]]
    level = [int(h["level"]) for h in town["houses"]]
    all_ = max(1, sum(n))
    return {"plots": len(n) / (b.who[town["who"]].get("plots", b.cells)), "full": float(len(n) >= b.who[town["who"]].get("plots", b.cells)), "houses": len(n), "kinds": len({h["kind"] for h in town["houses"]}), "copies": sum(n),
            **{"level %d" % l: sum(c for c, x in zip(n, level) if x >= l) / all_ for l in (2, 3, 4)}, "top": max(level + [0]),
            "single": sum(c == 1 for c in n) / max(1, len(n)), "units": b.units(town), "over": float(b.units(town) > b.rules["LIMIT"])}


def mean(rows):
    return {k: round(statistics.fmean(r[k] for r in rows), 3) for k in rows[0]} if rows else {}


def rate(rows):
    """Win rate with its margin, whole players drawn anew: rows of (player, player, points)."""
    m, e, n = spread(rows, lambda w: [("x", w[2])])["x"]
    return [round(m, 1), round(e, 1), n]


def versus(b, mine, homes, who_of, rounds, rng, laps):
    """Runs of some players against the good ones of all: [(player, foe, points)]."""
    pairs, of = [], []
    for i, run in enumerate(mine):
        for r in rounds:
            for _ in range(laps):
                w = rng.choice([x for x in homes if x != who_of[i]])
                n = rng.randrange(len(homes[w]))
                pairs.append((run[r], homes[w][n][r]))
                of.append((("mine", i), (w, n // balance.SEEDS)))
    return [(m, n, won) for (m, n), (won, *_) in zip(of, b.clash(pairs, rng))]


def luck(rows):
    """How far runs of the same plan lie apart by their shops alone, in points of rounds won (one standard deviation, without the noise of fights):
    rows of (who, run, points above what this round's foe usually leaves)."""
    runs = collections.defaultdict(list)
    for who, m, p in rows:
        runs[who, m].append(p)
    within, noise, plans = [], [], []
    for (who, m), a in runs.items():
        c = runs.get((who, m ^ 1))
        if m % 2 == 0 and c and len(a) > 3 and len(c) > 3:
            x, y = statistics.fmean(a), statistics.fmean(c)
            within.append((x - y) ** 2 / 2)
            noise.append((statistics.variance(a) / len(a) + statistics.variance(c) / len(c)) / 2)
            plans.append((x + y) / 2)
    of = lambda v: 100 * math.sqrt(max(0.0, v))
    shop = statistics.fmean(within) - statistics.fmean(noise)
    return {"shop": round(of(shop), 1), "plan": round(of(statistics.variance(plans) - statistics.fmean(within) / 2), 1)}


def measure(name, seed, effort, jobs, parts, say, taught=None):
    change = None if name == "plain" else {k: v for k, v in json.load(open(os.path.join(rules.ROOT, "data", "rounds", "grids.json"), encoding="utf-8"))[name].items() if k != "note"}
    r = rules.freeze("grids", ".", change, name)
    why = fast.why_not(r.dir) or fast.why_no_shop(r.dir)
    if why:
        raise SystemExit(why)
    b = Bench(balance.mixed(r.dir), jobs, os.path.join(HOME, "tmp"))
    began, times = time.time(), lambda k: max(1, round(k * effort))
    kept = os.path.join(HOME, "%s-%d.belief.json" % (r.id, seed))
    pl = balance.Players(b, seed, say)
    os.makedirs(HOME, exist_ok=True)
    if os.path.exists(kept):
        for n, f in (("units", pl.units), ("habits", pl.habits)):
            f.load(json.load(open(kept, encoding="utf-8"))[n])
        pl.know = True
    else:
        if taught:  # what units are worth is known, half as surely, from another grid: how to play on this one is learned from nothing
            d = json.load(open(json.load(open(os.path.join(HOME, taught + ".where")))["at"], encoding="utf-8"))["units"]
            for what, i in d["names"]:
                pl.units.name(_key(what), max(0.12, min(d["prior"][i], 2.0 * d["cov"][i][i] ** 0.5)), d["at"][i])
            pl.units.solve()
        for i in range(3 if taught else 6):
            say("lesson %d" % (i + 1))
            pl.know = i > 0 or bool(taught)
            pl.turn(times(6))
        json.dump({"units": pl.units.dump(), "habits": pl.habits.dump()}, open(kept, "w", encoding="utf-8"))
    rng = random.Random("%s grids" % seed)
    pl.rng, pl.nrng = random.Random(seed + 1), balance.np.random.default_rng(seed + 1)
    if not pl.foes:
        pl.foes = b.runs(pl.crowd(1, 0.6), [rng.randrange(1, 10 ** 6) for _ in b.who], None)
    plans, homes, full = {}, {}, {}
    twice = [p for p in pl.crowd(balance.PLANS, 0.6) for _ in range(balance.SEEDS)]
    for p, run in zip(twice, b.full_runs(twice, [rng.randrange(1, 10 ** 6) for _ in twice], pl.foes)):
        plans.setdefault(p["who"], []).append(p)
        full.setdefault(p["who"], []).append(run)
        homes.setdefault(p["who"], []).append({k: x["town"] for k, x in run.items()})
    out = {"grid": name, "seed": seed, "copper": pl.units.get("copper"), "level": {l: round(pl.units.get(("level", l)) / max(0.4, pl.units.get("copper")), 3) for l in (2, 3, 4)},
           "habits": {h: collections.Counter(str(p[h]) for ps in plans.values() for p in ps[::2]) for h in balance.HABITS}}
    # --- how the towns look ---
    plain = [w for w in homes if lord(w) not in ("duplicator", "nobody")]
    out["towns"] = {k: mean([dict(looks(b, x[k]["town"]), left=x[k]["left"], rolls=x[k]["spent"]["rolls"], sold=x[k]["spent"]["sold"]) for w in plain for x in full[w]]) for k in ROUNDS}
    out["twins"] = {k: mean([looks(b, x[k]["town"]) for w in full if lord(w) == "duplicator" for x in full[w]]) for k in AT}
    new = lambda x, k: len({h["kind"] for h in x[k]["town"]["houses"]} - {h["kind"] for h in x[k - 1]["town"]["houses"]})
    out["new"] = {k: round(statistics.fmean(new(x, k) for w in plain for x in full[w]), 2) for k in ROUNDS[1:]}
    # --- the good ones meet ---
    say("the good ones meet")
    pairs, of = [], []
    for k in ROUNDS:
        for _ in range(times(14)):
            order = rng.sample(list(homes), len(homes))
            for x, y in zip(order[::2], order[1::2]):
                m, n = rng.randrange(len(homes[x])), rng.randrange(len(homes[y]))
                pairs.append((homes[x][m][k], homes[y][n][k]))
                of.append((x, m, y, n, k))
    got = b.clash(pairs, rng)
    rows = [((x, m // 2), (y, n // 2), g[0], x, y, k) for (x, m, y, n, k), g in zip(of, got)]
    real = [w for w in rows if balance.NOBODY not in (lord(w[3]), lord(w[4]))]
    key = lambda t: {"%s %s" % (k[0], k[1] or "all"): [round(v[0], 1), round(v[1], 1), v[2]] for k, v in t.items()}
    out["commander"] = key(balance.table(real, b, lambda w: [lord(w)]))
    out["nobody"] = key({k: v for k, v in balance.table(rows, b, lambda w: [lord(w)]).items() if k[0] == balance.NOBODY})
    out["pair"] = key({k: v for k, v in balance.table(real, b, lambda w: [w]).items() if k[1] is None})
    out["pack"] = key(balance.table([w for w in real if b.pack(w[3]) != b.pack(w[4])], b, lambda w: [b.pack(w)]))
    out["fights"] = {k: {"seconds": round(statistics.fmean(g[2] for o, g in zip(of, got) if o[4] == k), 1), "clock": round(100 * statistics.fmean(g[2] >= 60 for o, g in zip(of, got) if o[4] == k), 1),
                         "came": round(statistics.fmean((g[3] + g[4]) / 2 for o, g in zip(of, got) if o[4] == k), 1), "lead": round(statistics.fmean(math.sqrt(abs(g[1])) for o, g in zip(of, got) if o[4] == k), 3)} for k in ROUNDS}
    out["winners"] = {k: mean([looks(b, homes[o[0]][o[1]][k] if g[0] > 0.5 else homes[o[2]][o[3]][k]) for o, g in zip(of, got) if o[4] == k and g[0] != 0.5 and lord(o[0] if g[0] > 0.5 else o[2]) not in ("duplicator", "nobody")]) for k in AT}
    his = {k[0]: v[0] / 100 for k, v in balance.table(rows, b, lambda w: [w]).items() if k[1] is None}
    out["luck"] = luck([z for (x, m, y, n, k), g in zip(of, got) for z in ((x, m, g[0] + his[y] - 1), (y, n, 1 - g[0] + his[x] - 1))])
    there = balance.presence(b, homes, real)
    out["there"] = {p: {k: round(v, 1) for (q, k), v in there.items() if q == p} for p in b.pool}
    # How many kinds winning late towns are made of, as if all were bought alike.
    out["variety"] = {p: round(math.exp(-sum(v / t * math.log(v / t) for v in d.values() if v > 0)), 1) for p, d in out["there"].items() for t in [sum(d.values())]}
    # --- one more round of shopping ---
    say("a round ahead")
    pairs, of = [], []
    for k in range(3, ROUNDS[-1]):
        for _ in range(times(90)):
            x, y = rng.choice(list(homes)), rng.choice(list(homes))
            m, n = rng.randrange(len(homes[x])), rng.randrange(len(homes[y]))
            pairs.append((homes[x][m][k + 1], homes[y][n][k]))
            of.append((x, m // 2, y, n // 2, k))
    ahead = [((x, m), (y, n), g[0], k) for (x, m, y, n, k), g in zip(of, b.clash(pairs, rng))]
    out["ahead"] = {s: rate([w for w in ahead if a <= w[3] <= z]) for s, (a, z) in {"3-5": (3, 5), "6-8": (6, 8), "9-11": (9, 11), "12-13": (12, 13)}.items()}
    # --- the same players with one habit changed, and players who know nothing, against the good ones ---
    say("habits")
    some = [(w, p) for w in homes if lord(w) != balance.NOBODY for p in plans[w][::2][:2]]
    bent = {"as they are": {}, "spreads": {"pair": -0.3}, "merges": {"pair": 0.8}, "merges first": {"pair": 3.0}, "never sells": {"swap": 9.0}}
    out["bent"] = {}
    seeds = [rng.randrange(1, 10 ** 6) for _ in some]
    for what, new in bent.items():
        mine = [{k: x["town"] for k, x in run.items()} for run in b.full_runs([dict(p, **new) for _, p in some], seeds, pl.foes)]
        got = versus(b, mine, homes, [w for w, _ in some], [5, 6, 7, 8, 9, 10, 11, 12, 13, 14][::1 if effort >= 1 else 2], rng, 1)
        out["bent"][what] = {"won": rate(got), "merged": round(statistics.fmean(looks(b, run[11])["level 2"] for run in mine), 3), "kinds": round(statistics.fmean(looks(b, run[11])["kinds"] for run in mine), 2)}
    say("players who know nothing")
    know, pl.know = pl.know, False
    novices = pl.crowd(1 if effort < 1 else 2, 1.0)
    pl.know = know
    mine = b.runs(novices, [rng.randrange(1, 10 ** 6) for _ in novices], pl.foes)
    out["novices"] = {s: rate(versus(b, mine, homes, [p["who"] for p in novices], span, rng, 1)) for s, span in (("1-4", range(1, 5)), ("5-8", range(5, 9)), ("9-14", range(9, 15)))}
    # --- where they stand ---
    say("order")
    pairs = []
    for _ in range(times(300)):
        w = rng.choice([w for w in homes if lord(w) not in ("mole", "architect", "duplicator")])
        t, how = homes[w][rng.randrange(len(homes[w]))][rng.randint(5, 12)], len(pairs) % 2
        cols = b.cells // b.rows
        at = rng.sample(range(b.cells), b.cells)
        pairs.append((t, dict(t, houses=[dict(h, plot=(cols - 1 - h["plot"] // b.rows) * b.rows + h["plot"] % b.rows if how else at[h["plot"]]) for h in t["houses"]])))
    got = b.clash(pairs, rng)
    out["order"] = {"back to front": [round(100 * statistics.fmean(g[0] for g in got[1::2]), 1), len(got[1::2])], "anyhow": [round(100 * statistics.fmean(g[0] for g in got[::2]), 1), len(got[::2])]}
    if "builds" in parts:
        say("builds")
        out["builds"] = {n: {"share": round(e["share"], 2), **{c: [round(x, 1) for x in e[c][:2]] for c in ["field"] + list(b.packs)}} for n, e in balance.builds(b, homes, plans, rng, times(50)).items()}
    if "units" in parts:
        say("units")
        out["units"] = {"%s %s" % k: dict(tier=v["tier"], all=[round(x, 2) for x in v["all"]]) for k, v in balance.weigh(b, homes, plans, rng, times(60)).items()}
    json.dump({"at": kept}, open(os.path.join(HOME, "%s-%d.where" % (name, seed)), "w"))
    json.dump(out, open(os.path.join(HOME, "%s-%d.json" % (name, seed)), "w", encoding="utf-8"), indent=1)
    say("%s, seed %d: %.0f s" % (name, seed, time.time() - began))


def _key(k):
    return tuple(_key(x) if isinstance(x, list) else x for x in k) if isinstance(k, list) else k


def _dump(self):
    return {"names": [[k, i] for k, i in self.names.items()], "prior": self.prior, "mean": self.mean, "at": self.at.tolist(), "cov": self.cov.tolist()}


def _load(self, d):
    np = balance.np
    self.names, self.prior, self.mean = {_key(k): i for k, i in d["names"]}, d["prior"], d["mean"]
    self.at, self.cov = np.array(d["at"]), np.array(d["cov"])
    self.half = np.linalg.cholesky(self.cov + 1e-10 * np.eye(len(self.at)))


balance.Fit.dump, balance.Fit.load = _dump, _load


def table(names):
    """Side by side: the average over the seeds, and how far they lie apart."""
    got = {n: [json.load(open(p, encoding="utf-8")) for p in sorted(glob.glob(os.path.join(HOME, "%s-*.json" % n))) if "belief" not in p and os.path.basename(p)[len(n) + 1:-5].isdigit()] for n in names}
    def row(what, get, f="%.2f"):
        cells = []
        for n in names:
            v = [get(d) for d in got[n]]
            v = [x for x in v if x is not None]
            cells.append("-" if not v else f % statistics.fmean(v) + (" (%s)" % ", ".join(f % x for x in v) if len(v) > 1 else ""))
        print("| %s | %s |" % (what, " | ".join(cells)))
    def at(*way):
        def get(d):
            for k in way:
                d = d.get(str(k), d.get(k)) if isinstance(d, dict) else d[k]
                if d is None:
                    return None
            return d
        return get
    print("| | %s |" % " | ".join(names) + "\n" + "|---" * (len(names) + 1) + "|")
    for k in AT:
        for what in ("plots", "full", "houses", "kinds", "copies", "level 2", "level 3", "level 4", "left", "sold", "rolls", "units", "over"):
            row("r%d %s" % (k, what), at("towns", k, what))
    for k in (6, 9, 12, 14):
        for what in ("kinds", "level 2", "level 3", "level 4"):
            row("winners r%d %s" % (k, what), at("winners", k, what))
    for k in (4, 6, 9, 12):
        row("new kinds r%d" % k, at("new", k))
    for k in (3, 5, 9, 12, 14):
        for what in ("seconds", "clock", "came", "lead"):
            row("fight r%d %s" % (k, what), at("fights", k, what), "%.1f" if what != "lead" else "%.2f")
    for s in ("3-5", "6-8", "9-11", "12-13"):
        row("a round ahead %s" % s, at("ahead", s, 0), "%.0f")
    for w in ("as they are", "spreads", "merges", "merges first", "never sells"):
        row("bent: %s" % w, at("bent", w, "won", 0), "%.0f")
        row("   merged r11", at("bent", w, "merged"))
        row("   kinds r11", at("bent", w, "kinds"), "%.1f")
    for s in ("1-4", "5-8", "9-14"):
        row("novices %s" % s, at("novices", s, 0), "%.0f")
    for what in ("shop", "plan"):
        row("luck: %s" % what, at("luck", what), "%.1f")
    for what in ("back to front", "anyhow"):
        row("in order against %s" % what, at("order", what, 0), "%.0f")
    for p in ("beasts", "plants", "humans"):
        for s in ("all", "early", "middle", "late"):
            row("%s %s" % (p, s), at("pack", "%s %s" % (p, s), 0), "%.0f")
        row("variety %s" % p, at("variety", p), "%.1f")
    for c in ("mole", "brood_matron", "architect", "marshal", "copyvine", "iron_sergeant", "grease_monk", "duplicator", "stoker", "night_agent"):
        for s in ("all", "early", "middle", "late"):
            row("%s %s" % (c, s), at("commander", "%s %s" % (c, s), 0), "%.0f")
    for n in ("Swarm", "Up close", "Blood Scent", "Builders", "Infantry", "Oil and fire", "Growers", "Sky", "Hold"):
        row("build %s" % n, at("builds", n, "field", 0), "%.0f")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("names", nargs="+")
    p.add_argument("--table", action="store_true")
    p.add_argument("--seed", type=int, default=6)
    p.add_argument("--effort", type=float, default=1.0)
    p.add_argument("--jobs", type=int, default=2)
    p.add_argument("--parts", default="")
    p.add_argument("--taught", help="NAME-SEED of another grid, whose players know what units are worth")
    a = p.parse_args()
    if a.table:
        table(a.names)
    else:
        for n in a.names:
            measure(n, a.seed, a.effort, a.jobs, a.parts, lambda t: print(time.strftime("%H:%M:%S"), t, flush=True), a.taught)

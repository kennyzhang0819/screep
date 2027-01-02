"""One look at how balanced the game is (docs/balance-lab.md, "The yardstick"), in which any commander plays any pack: packs by stage,
commanders by stage, every pair of the two, what a copper of every unit is worth within its tier of its pack, builds against their answers,
and the ten with the pack of their entries, as in Freeplay.

First players learn: every pair gets a crowd of plans (tools/lab/player.gd), whose towns fight; a linear fit says which units and habits
won, and the next crowd is drawn from what it believes, as unsure as it is. What it learns of a unit counts for all commanders, what it
learns of a commander for all packs, and what is special to a pair for the pair. Then the good ones of every pair meet, in every round alike.
All is played by rust/, so its port has to be up to date (tools/rust/check.py). Needs numpy."""
import collections, glob, json, math, os, random, re, shutil, time

import fast, rules
from rules import CONSTANTS, LabError

try:
    import numpy as np
except ImportError:
    np = None

ROUNDS = list(range(1, 15))  # a run lasts so many at most
STAGES = {"early": (1, 4), "middle": (5, 8), "late": (9, 14)}
HABITS = {"scouts": (0, 1, 2, 4, 7), "rolls": (0, 1, 2, 4), "bar": (0.6, 0.9, 1.2, 1.7), "wait": (0.6, 1.0, 1.5, 2.2, 3.0), "pair": (-0.3, 0.0, 0.3, 0.8, 1.6), "swap": (0.0, 0.5, 1.0), "high": (0.0, 0.5, 1.0)}
PLOT = {1: 1.0, 2: 1.4, 3: 2.1, 4: 3.2, 5: 6.0}  # what one copy does on a plot of its own late in a run, by tier: single plots of good towns changed for one another (29 December 2026)
TRIED, PROOF = 5, 24  # players of every pair who try a build, and their fights before the best of them are chosen
NOISE = 0.5  # what a lead is off by when all is known
BAND = {"pack": (45, 55), "pack stage": (40, 60), "commander": (42, 58), "hero": (45, 55), "commander stage": (35, 65), "pair": (35, 65), "unit": (0.8, 1.25)}
NOBODY = "nobody"  # a commander without a rule, to see what the others' are worth
PLANS, SEEDS = 10, 2  # good players of every pair (twice as many where there are only the ten), and runs of each


def lord(who):
    return who.split("@")[0]


def sorts(folder, kinds):
    """What a commander's rule may tell units apart by: {kind: [words]}."""
    units, out = {}, {}
    for path in glob.glob(os.path.join(folder, rules.PACKS, "*.json")):
        d = json.load(open(path, encoding="utf-8"))
        for where in ("units", "variants"):
            units.update(d.get(where, {}))

    def stat(k, what):
        e = units[k]
        return e[what] if what in e else stat(e.get("from") or e["like"], what) if "from" in e or "like" in e else None

    for k, h in kinds.items():
        reach = stat(k, "range") or 0
        out[k] = [stat(k, "weight") or "light"] + ["air"] * bool(stat(k, "air")) + (["close"] if reach <= 2.5 else ["far"] if reach >= 7 else []) + ["many"] * (h["units"] >= 6) + ["cannot attack"] * (not stat(k, "dmg"))
    return out


class Bench:
    """The rules in a folder, and the program that plays them."""

    def __init__(self, folder, threads, home):
        self.folder, self.threads, self.home = folder, threads, home
        read = lambda p: json.load(open(os.path.join(folder, p), encoding="utf-8"))
        self.houses, self.packs, self.who = (read("data/rounds/%s.json" % n) for n in ("houses", "packs", "commanders"))
        self.pool = {p: {k: int(e["tier"]) for k, e in d["houses"].items()} for p, d in self.packs.items()}
        self.home_of = {k: p for p, d in self.pool.items() for k in d}
        self.shop = {w: self.pool[e["pack"]] for w, e in self.who.items()}  # whom everybody can buy
        self.heroes = False  # whether each is looked at with his own pack alone, or all with every pack
        self.sorts, self.likes = sorts(folder, self.houses), read("likes.json")
        text = open(os.path.join(folder, "sim", "rounds_defs.gd"), encoding="utf-8").read()
        self.opens = dict(enumerate([1] + json.loads(re.search(r"^const TIER_OPENS := (\[[^\]]*\])", text, re.M)[1]), 1))  # the round a tier is open from
        self.rules = {n: v for f, n, v in json.loads(fast._says(folder, "numbers")) if f == CONSTANTS}
        self.rows, self.cells = int(self.rules["ROWS"]), int(self.rules["ROWS"] * self.rules["COLS"])
        self.fights = self.seconds = 0

    def pack(self, who):
        return self.who[who]["pack"]

    def tier(self, kind):
        return self.pool[self.home_of[kind]][kind] if kind in self.home_of else int(self.houses[kind].get("stolen", self.houses[kind]).get("tier") or 3)

    def group(self, who):
        """Whose units are weighed against each other: those of one shop."""
        return who if self.heroes else self.pack(who)

    def entry(self, who, kind):
        """What the pack of a commander says of a unit; one from another pack does not grow."""
        e = self.packs[self.home_of[kind]]["houses"][kind] if kind in self.home_of else {}
        return e if self.home_of.get(kind) == self.pack(who) else {k: v for k, v in e.items() if k != "grows"}

    def scout(self, kind):
        return self.houses[kind].get("scout", False)

    def copies(self, who, h):
        """R.copies of sim/rounds_defs.gd."""
        m, l, p = self.who[who].get("merge", 3), int(h["level"]), int(h.get("parts", 1))
        return m * (l - 1) + p - min(l - 1, 1)

    def makes(self, kind, grown):
        turns = self.packs[self.home_of[kind]]["houses"][kind].get("turns") if kind in self.home_of else None
        return turns["into"] if turns and grown >= turns["at"] else kind

    def play(self, jobs):
        os.makedirs(self.home, exist_ok=True)
        a, b = (os.path.join(self.home, "%s-%d" % (n, os.getpid())) for n in ("jobs", "answers"))
        with open(a, "w", encoding="utf-8") as f:
            f.writelines(json.dumps(dict(j, key=str(i))) + "\n" for i, j in enumerate(jobs))
        began = time.time()
        if not fast.play(self.folder, a, b, self.threads):
            raise LabError("rust/ does not play these rules")
        rows = [json.loads(l) for l in open(b, encoding="utf-8")]
        os.remove(a), os.remove(b)
        bad = [r["error"] for r in rows if "error" in r]
        if bad:
            raise LabError("rust/ refused %d jobs: %s" % (len(bad), bad[0]))
        if jobs and jobs[0]["do"] == "fight":
            self.fights += len(jobs)
            self.seconds += time.time() - began
        return rows

    def robs(self, plan, seed, foes):
        """Whom a thief has beaten in each round of a run, as a part of the job: every other run the armies of Start one after the other, else towns of others, two of three."""
        if "steals" not in self.who[plan["who"]]:
            return {}
        if seed % 2:
            import zombies
            acts = zombies.played(json.load(open(os.path.join(self.folder, zombies.ZOMBIES), encoding="utf-8"))["acts"], None)
            return {"foes": [zombies.army(self, acts, r, (seed + r) % len(acts[r - 1])) for r in ROUNDS]}
        return {"foes": [foes[(seed + r) % len(foes)][r] if (seed + r) % 3 else {} for r in ROUNDS]} if foes else {}

    def runs(self, plans, seeds, foes):
        """The towns of a run of each plan, {round: town}. `foes` are runs to steal from, another in every round."""
        jobs = [dict({"do": "run", "plan": p, "seed": s, "rounds": ROUNDS}, **self.robs(p, s, foes)) for p, s in zip(plans, seeds)]
        return [{int(x["round"]): x["town"] for x in row["towns"]} for row in self.play(jobs)]

    def fight(self, pairs, rng):
        """How each pair of towns ends, as (points of the first, his lead): who stands left is drawn."""
        turned = [rng.random() < 0.5 for _ in pairs]
        rows = self.play([{"do": "fight", "a": b if t else a, "b": a if t else b, "seed": 1} for (a, b), t in zip(pairs, turned)])
        out = []
        for r, t in zip(rows, turned):
            x = r["looks"][-1]
            lead, won = (x[0] - x[2]) * abs(x[0] - x[2]), r["r"]
            out.append((0.5 - 0.5 * won, -lead) if t else (0.5 + 0.5 * won, lead))
        return out


# --- what is believed ---

class Fit:
    """A linear fit with a prior for every number, each named; `at` and `half` are what is believed and how surely."""

    def __init__(self):
        self.names, self.prior, self.mean, self.rows, self.ys = {}, [], [], [], []

    def name(self, what, spread, mean=0.0):
        if what not in self.names:
            self.names[what] = len(self.prior)
            self.prior.append(spread)
            self.mean.append(mean)
        return self.names[what]

    def add(self, plus, minus, y):
        self.rows.append((plus, minus))
        self.ys.append(y)

    def solve(self):
        n = len(self.prior)
        X = np.zeros((len(self.rows), n), dtype=np.float32)
        for i, (plus, minus) in enumerate(self.rows):
            for k, v in plus:
                X[i, k] += v
            for k, v in minus:
                X[i, k] -= v
        X = X.astype(np.float64)
        mean, prior = np.array(self.mean), np.array(self.prior)
        A = X.T @ X / NOISE ** 2 + np.diag(prior ** -2.0)
        b = X.T @ (np.array(self.ys) - X @ mean) / NOISE ** 2
        self.cov = np.linalg.inv(A)
        self.cov = (self.cov + self.cov.T) / 2
        self.at = mean + self.cov @ b
        self.half = np.linalg.cholesky(self.cov + 1e-10 * np.eye(n))
        return self

    def get(self, what, at=None):
        i = self.names.get(what)
        return 0.0 if i is None else float((self.at if at is None else at)[i])

    def draw(self, rng, heat):
        return self.at + heat * (self.half @ rng.standard_normal(len(self.at)))


def when(r):
    return (r - 6.5) / 5.5


def himself(f, b, who, r):
    c, p, t = lord(who), b.pack(who), when(r)
    return [(f.name(("commander", c), 0.4), 1.0), (f.name(("commander later", c), 0.3), t), (f.name(("pack", p), 0.3), 1.0), (f.name(("pack later", p), 0.3), t), (f.name(("pair", who), 0.2), 1.0)]


def content(b, f, who, town, r):
    """A town as the fit of what units are worth sees it."""
    out, t, c = himself(f, b, who, r), when(r), lord(who)
    copies = [(h, b.copies(who, h)) for h in town["houses"]]
    all_ = sum(n for _, n in copies) or 1.0
    digs = "digs" in b.who[who]
    for h, n in copies:
        k, s = h["kind"], n / all_
        out += [(f.name(("unit", k), 0.35), s), (f.name(("later", k), 0.25), s * t), (f.name(("his", who, k), 0.12), s)]
        out += [(f.name(("sort", c, x), 0.2), s) for x in b.sorts[k]]
        if int(h["level"]) > 1:
            out += [(f.name(("level", int(h["level"])), 0.2), s), (f.name(("level", int(h["level"]), c), 0.12), s)]
        if digs and int(h["plot"]) < b.rows:
            out += [(f.name(("back", c), 0.3), s), (f.name(("back", c, k), 0.25), s)] + [(f.name(("back", c, x), 0.2), s) for x in b.sorts[k]]
    return out + [(f.name("copper", 0.5, 1.0), math.log(r)), (f.name("copper later", 0.3), math.log(r) * t)]


def ways(b, f, plan, r):
    """And its player's habits, as the fit of those sees them."""
    out = himself(f, b, plan["who"], r)
    for h in HABITS:
        if h == "wait" and "free_rolls" not in b.who[plan["who"]]:  # there is nothing to wait for
            continue
        out += [(f.name((h, plan[h]), 0.15), 1.0), (f.name((h, plan[h], lord(plan["who"])), 0.12), 1.0), (f.name((h, plan[h], b.pack(plan["who"])), 0.08), 1.0)]
    return out


def worths(b, f, who, at, r):
    """What a copper of every kind is worth to him around round r."""
    out, k = {}, max(0.4, f.get("copper", at))
    for kind in b.houses:
        t = when(max(r, b.opens[b.tier(kind)]))
        out[kind] = 1.0 + (f.get(("unit", kind), at) + f.get(("later", kind), at) * t + f.get(("his", who, kind), at) + sum(f.get(("sort", lord(who), x), at) for x in b.sorts[kind])) / k
    return out


def drawn(b, who, units, habits, rng, nrng, heat):
    """A player who goes by what is believed, as far as `heat` says off it."""
    at, c = units.draw(nrng, heat) if units else None, lord(who)
    taste = {k: math.exp(rng.gauss(0, 0.2 if units else 0.6)) for k in b.houses}
    minds = []
    for a, near in ((1, 4), (5, 7.5), (9, 11)):  # he goes by what will be good for the next rounds
        w = worths(b, units, who, at, near) if units else {k: 1.0 + 0.15 * (b.tier(k) - 3) for k in b.houses}
        minds.append({"from": a, "worth": {k: round(min(6.0, max(0.1, v) ** 1.5 * taste[k]), 3) for k, v in w.items()}})
    plan = {"who": who, "worth": minds[0]["worth"], "later": minds[1:], "path": {}, "kin": 0.0, "saves": 99, "order": 1.0, "column": {}}
    seen = habits.draw(nrng, heat) if habits else None
    for h, some in HABITS.items():
        plan[h] = rng.choice(some) if not habits else max(some, key=lambda v: sum(habits.get((h, v, *x), seen) for x in ((), (c,), (b.pack(who),))))
    for mind in [plan] + plan["later"]:  # a grid has room for so many, so a copy is worth more than its copper; how much of that he sees is a habit
        mind["worth"] = {k: round(v * PLOT[b.tier(k)] ** plan["high"], 3) for k, v in mind["worth"].items()}
    if "digs" in b.who[who]:
        likes = lambda k: units.get(("back", c), at) + units.get(("back", c, k), at) + sum(units.get(("back", c, x), at) for x in b.sorts[k]) if units else rng.gauss(-0.2, 0.3)
        plan["column"] = {k: 0 for k in b.shop[who] if likes(k) > 0}
    return plan


class Players:
    """Everybody's players, who learn from the fights of all."""

    def __init__(self, b, seed, say, known=None):
        self.b, self.say, self.rng, self.nrng = b, say, random.Random(seed), np.random.default_rng(seed)
        self.units, self.habits = Fit(), Fit()
        self.know = False
        self.foes = []
        if known:
            self.lean(known)

    def lean(self, known):
        """Starts from what was believed under other rules, half as surely. Of a commander nobody has seen, what is known of the one he is `like`."""
        likes = self.b.likes.items()
        same = lambda what, a, z: [z + x[len(a):] if isinstance(x, str) and (x == a or x.startswith(a + "@")) else x for x in what] if isinstance(what, list) else what
        for f, was in ((self.units, known["units"]), (self.habits, known["habits"])):
            seen = {str(e[0]) for e in was}
            was = was + [[new] + e[1:] for z, a in likes for e in was for new in [same(e[0], a, z)] if new != e[0] and str(new) not in seen]
            for what, spread, at, sure in was:
                f.name(_tuple(what), max(0.12, min(spread, 2.0 * sure)), at)
            f.solve()
        self.know = True

    def belief(self):
        return {n: [[k if isinstance(k, str) else list(k), f.prior[i], round(float(f.at[i]), 4), round(float(f.cov[i, i]) ** 0.5, 4)] for k, i in f.names.items()] for n, f in (("units", self.units), ("habits", self.habits))}

    def crowd(self, n, heat):
        return [drawn(self.b, w, self.units if self.know else None, self.habits if self.know and self.habits.names else None, self.rng, self.nrng, heat) for w in self.b.who for _ in range(n)]

    def turn(self, n, heat=1.0):
        """One lesson: a new crowd plays its runs, everybody's towns fight those of others, and the fits learn from it."""
        b, rng = self.b, self.rng
        plans = self.crowd(n, heat)
        runs = b.runs(plans, [rng.randrange(1, 10 ** 6) for _ in plans], self.foes)
        pairs, of = [], []
        for r in ROUNDS:
            order = rng.sample(range(len(plans)), len(plans))
            for i, j in zip(order[::2], order[1::2]):
                # Now and then against a town of the round after: what more copper is worth.
                q = min(ROUNDS[-1], r + 1) if rng.random() < 0.12 else r
                pairs.append((runs[i][r], runs[j][q]))
                of.append((i, r, j, q))
        got = b.fight(pairs, rng)
        for (i, r, j, q), (won, lead) in zip(of, got):
            y = 0.5 * (won - 0.5) + 0.5 * lead
            self.units.add(content(b, self.units, plans[i]["who"], runs[i][r], r), content(b, self.units, plans[j]["who"], runs[j][q], q), y)
            if r == q:
                self.habits.add(ways(b, self.habits, plans[i], r), ways(b, self.habits, plans[j], r), y)
        self.units.solve(), self.habits.solve()
        self.know = True
        self.foes = runs
        points = collections.defaultdict(list)
        for (i, r, j, q), (won, _) in zip(of, got):
            if r == q:
                points[lord(plans[i]["who"])].append(won), points[lord(plans[j]["who"])].append(1 - won)
                points[b.pack(plans[i]["who"])].append(won), points[b.pack(plans[j]["who"])].append(1 - won)
        rate = {w: sum(p) / len(p) for w, p in points.items()}
        self.say("  %d fights, x%.2f a copper; %s" % (len(pairs), self.units.get("copper"), " ".join("%s %.0f" % (w[:9], 100 * v) for w, v in sorted(rate.items(), key=lambda x: -x[1]))))


def _tuple(x):
    return tuple(x) if isinstance(x, list) else x


# --- the measurement ---

def spread(rows, key, times=200, seed=1):
    """Win rates by key(row) with their 95% margins, by drawing whole players anew: fights of one player are no news of each other.
    A row is (player a, player b, points of a, ...); key gives [(what, points)]."""
    rng = np.random.default_rng(seed)
    ids = {}
    for row in rows:
        ids.setdefault(row[0], len(ids)), ids.setdefault(row[1], len(ids))
    w = rng.exponential(1.0, (times, len(ids)))
    sums = {}
    for row in rows:
        for what, points in key(row):
            s = sums.setdefault(what, ([], [], []))
            s[0].append(ids[row[0]]), s[1].append(ids[row[1]]), s[2].append(points)
    out = {}
    for what, (a, c, p) in sums.items():
        p = np.array(p)
        ws = w[:, a] * w[:, c]
        out[what] = (100 * float(p.mean()), 196 * float((ws @ p / ws.sum(1)).std()), len(p))
    return out


def stage(r):
    return next(s for s, (a, z) in STAGES.items() if a <= r <= z)


def meet(b, homes, rng, laps):
    """Everybody against everybody, paired anew in every round and lap: [(player, player, points, who, who, round)]. A run is told by
    its place among those of its pair, SEEDS runs to a player."""
    pairs, of = [], []
    for r in ROUNDS:
        for _ in range(laps):
            order = rng.sample(list(homes), len(homes))
            for x, y in zip(order[::2], order[1::2]):
                m, n = rng.randrange(len(homes[x])), rng.randrange(len(homes[y]))
                pairs.append((homes[x][m][r], homes[y][n][r]))
                of.append(((x, m // SEEDS), (y, n // SEEDS), x, y, r))
    return [(m, n, won, x, y, r) for (m, n, x, y, r), (won, _) in zip(of, b.fight(pairs, rng))]


def table(rows, b, names):
    """Everybody's win rates, by whatever `names`(who) gives, and by stage."""
    return spread(rows, lambda w: [((x, s), p) for s in (None, stage(w[5])) for who, p in ((w[3], w[2]), (w[4], 1 - w[2])) for x in names(who)])


def swapped(b, town, r, rng, part=0.6):
    """The town with some of its kinds changed for others of their tier and shop, as many copies."""
    pool = b.shop[town["who"]]
    to = {}
    for k in {h["kind"] for h in town["houses"]}:
        if k in pool and rng.random() < part:
            to[k] = rng.choice([x for x in pool if pool[x] == pool[k]])
    return changed(b, town, r, rng, lambda h: to.get(h["kind"], h["kind"]))


def raised(b, town, r, rng):
    """The town with more of its copper in the tiers that open late, or little would be learned of those."""
    pool = b.shop[town["who"]]
    high = [k for k in pool if pool[k] >= 3 and b.opens[pool[k]] <= r]
    to = {k: rng.choice(high) for k in {h["kind"] for h in town["houses"]} if high and pool.get(k, 3) < 3 and rng.random() < 0.6}
    return changed(b, town, r, rng, lambda h: to.get(h["kind"], h["kind"]))


def changed(b, town, r, rng, into):
    houses = []
    for h in town["houses"]:
        k = into(h)
        if k != h["kind"]:
            g = min(100, b.entry(town["who"], k).get("grows", 0) * rng.randint(0, max(0, r - b.opens[b.tier(k)])))
            if b.packs[b.home_of[k]].get("ranks") if k in b.home_of else False:
                g = min(45, h.get("grown", 0))  # the rank is the house's, not the unit's
            h = {"plot": h["plot"], "kind": k, "makes": b.makes(k, g), "level": h["level"], "parts": h.get("parts", 1)}
            if g:
                h.update(grown=g, honed=g)
        houses.append(h)
    return dict(town, houses=houses)


def laid(b, towns, plans):
    return [x["town"] for x in b.play([{"do": "settle", "town": t, "plan": p} for t, p in zip(towns, plans)])]


def weigh(b, homes, plans, rng, each):
    """What a copper of each unit is worth: good players' towns with kinds changed at random for others of their tier, against each other."""
    f, pairs, of = Fit(), [], []
    by = collections.defaultdict(list)
    for w in homes:
        if b.heroes or "digs" not in b.who[w] and "steals" not in b.who[w]:  # where a unit stands or came from is no matter of its own
            by[b.group(w)].append(w)
    towns, whose = [], []
    for p, some in by.items():
        for r in ROUNDS:
            for i in range(each // 2 if r < 5 else each if r < 9 else each * 2):
                w = rng.choice(some)
                m = rng.randrange(len(homes[w]))
                base = homes[w][m][r] if i % 2 else raised(b, homes[w][m][r], r, rng)
                for less in (False, i % 4 == 0):
                    t = swapped(b, base, r, rng)
                    if less and len(t["houses"]) > 3:  # what a copper is worth: a fifth or so less of it
                        t = dict(t, houses=rng.sample(t["houses"], len(t["houses"]) - max(1, len(t["houses"]) // 5)))
                    towns.append(t), whose.append(plans[w][m])
                of.append((p, w, r))
    towns = laid(b, towns, whose)
    got = b.fight(list(zip(towns[::2], towns[1::2])), rng)
    for (p, w, r), x, y, (won, lead) in zip(of, towns[::2], towns[1::2], got):
        f.add(_mix(b, f, w, x, p, r), _mix(b, f, w, y, p, r), 0.5 * (won - 0.5) + 0.5 * lead)
    f.solve()
    out = {}
    for p in by:
        pool = b.shop[p] if b.heroes else b.pool[p]
        for t in sorted(set(pool.values())):
            peers = [k for k in pool if pool[k] == t]
            fighters = [k for k in peers if not b.scout(k)]
            for k in peers:
                res = []
                for s, (a, z) in STAGES.items():
                    if z < b.opens[t]:
                        res.append(None)
                        continue
                    at = when((max(a, b.opens[t]) + z) / 2.0)
                    res.append(_rel(f, k, fighters, at, p))
                first = b.opens[t]
                out[p, k] = {"tier": t, "all": _rel(f, k, fighters, when((first + ROUNDS[-1]) / 2.0), p), "by": res}
    return out


def _mix(b, f, who, town, p, r):
    t, out = when(r), []
    copper = [(h, b.copies(who, h)) for h in town["houses"]]
    all_ = sum(c for _, c in copper)
    for h, c in copper:
        s = c / all_
        out += [(f.name(("unit", h["kind"]), 0.6), s), (f.name(("later", h["kind"]), 0.4), s * t)]
        if b.heroes:
            out.append((f.name(("his", p, h["kind"]), 0.3), s))
    return out + [(f.name("copper", 0.4, 1.2), math.log(all_)), (f.name("copper later", 0.15), math.log(all_) * t)]


def _rel(f, kind, peers, t, who=None):
    """x times what a copper of its peers is worth, those in the middle of them, and the 95% margin of it."""
    v = np.zeros(len(f.at))
    peers = sorted(peers, key=lambda k: f.get(("unit", k)) + f.get(("later", k)) * t + f.get(("his", who, k)))
    peers = peers[1:-1] if len(peers) > 4 else peers  # one that is far off is not to make all others look it
    for k, s in [(kind, 1.0)] + [(x, -1.0 / len(peers)) for x in peers]:
        for n, m in (("unit", 1.0), ("later", t)):
            if (n, k) in f.names:
                v[f.names[n, k]] += s * m
        if ("his", who, k) in f.names:
            v[f.names["his", who, k]] += s
    c = max(0.3, f.get("copper") + f.get("copper later") * t)
    return 1.0 + float(v @ f.at) / c, 1.96 * float(v @ f.cov @ v) ** 0.5 / c


def builds(b, homes, plans, rng, each):
    """Towns that go for one thing, against good towns and against the same with six plots of its answers."""
    d = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "builds.json"), encoding="utf-8"))
    pairs, of = [], []
    late = [r for r in ROUNDS if r >= 8]
    for name, e in d["builds"].items():
        some = [w for w in homes if b.pack(w) == e["pack"]]
        kinds = set(e["of"]) | {k for k, x in b.packs[e["pack"]]["houses"].items() if e.get("key") and x.get(e["key"])}
        bent = []
        for w in some:
            for p in rng.sample(plans[w][::SEEDS], min(TRIED, len(plans[w][::SEEDS]))):
                more, less = rng.choice((1.5, 3.0)), rng.choice((0.3, 0.5, 0.7))  # how far he goes for it
                bend = lambda worth: {k: round(min(9.0, v * more) if k in kinds else v * less, 3) for k, v in worth.items()}
                bent.append(dict(p, worth=bend(p["worth"]), later=[dict(x, worth=bend(x["worth"])) for x in p["later"]]))
        seeds, foes = [rng.randrange(1, 10 ** 6) for _ in bent], [some[0] for some in homes.values()]
        runs = b.runs(bent, seeds, foes)
        # Some of them know how it is played: those who do best against good towns go on, in runs of their own.
        meets = [(i, rng.choice(late), rng.choice(homes[rng.choice([w for w in homes if lord(w) != NOBODY])])) for i in range(len(bent)) for _ in range(PROOF)]
        won = [0.0] * len(bent)
        for (i, _, _), (x, _) in zip(meets, b.fight([(runs[i][r], home[r]) for i, r, home in meets], rng)):
            won[i] += x
        best = [bent[i] for i in sorted(range(len(bent)), key=lambda i: -won[i])[:max(4, len(bent) // 5)]]
        bent = [p for p in best for _ in range(3)]
        runs = b.runs(bent, [rng.randrange(1, 10 ** 6) for _ in bent], foes)
        share = [sum(b.copies(t["who"], h) for h in t["houses"] if h["kind"] in kinds) / sum(b.copies(t["who"], h) for h in t["houses"]) for run in runs for r, t in run.items() if r in late]
        e["share"] = sum(share) / len(share)
        field = [w for w in homes if lord(w) != NOBODY]
        for case in ["field"] + list(b.packs):
            for _ in range(2 * each if case == "field" else each):
                i, r = rng.randrange(len(runs)), rng.choice(late)
                w = rng.choice([w for w in field if case == "field" or b.pack(w) == case])
                m = rng.randrange(len(homes[w]))
                t = homes[w][m][r]
                if case != "field":
                    can = [k for k in d["answers"][e["sort"]][case] if b.opens[b.tier(k)] <= r and k in b.pool[case]]
                    there = [h["plot"] for h in t["houses"] if h["kind"] not in can]
                    turn = {p: rng.choice(can) for p in rng.sample(there, min(round(b.cells * 3 / 8), len(there)))}
                    t = changed(b, t, r, rng, lambda h: turn.get(h["plot"], h["kind"]))
                pairs.append((runs[i][r], t))
                of.append(((name, i), (w, m), name, case, plans[w][m]))
    fixed = laid(b, [t for _, t in pairs], [x[4] for x in of])
    got = b.fight([(a, t) for (a, _), t in zip(pairs, fixed)], rng)
    rate = spread([(x[0], x[1], won, x[2], x[3]) for x, (won, _) in zip(of, got)], lambda row: [((row[3], row[4]), row[2])])
    return {n: {"pack": e["pack"], "share": e["share"], **{c: rate[n, c] for c in ["field"] + list(b.packs)}} for n, e in d["builds"].items()}


def presence(b, homes, rows):
    """In what part of the winning late towns of its pack each unit stands."""
    won, n = collections.Counter(), collections.Counter()
    for m, o, p, x, y, r in rows:
        if r >= 9 and p != 0.5:
            w, i = m if p > 0.5 else o
            n[b.group(w)] += 1
            for k in {h["kind"] for h in homes[w][i][r]["houses"]}:
                won[b.group(w), k] += 1
    return {(p, k): 100.0 * won[p, k] / max(1, n[p]) for p, pool in (b.shop if b.heroes else b.pool).items() for k in pool}


def split(b, rates):
    """How much of a pair is its commander and its pack, and how much is special to it: (what is expected of each pair by the two, how far
    pairs lie apart for real, how far off the two they do), all in points."""
    who, packs = sorted({lord(w) for w in rates}), list(b.packs)
    T = np.array([[rates["%s@%s" % (w, p)][0] for p in packs] for w in who])
    E = np.array([[rates["%s@%s" % (w, p)][1] / 1.96 for p in packs] for w in who])
    both = T.mean(1, keepdims=True) + T.mean(0, keepdims=True) - T.mean()
    free = (len(who) - 1) * (len(packs) - 1)
    off = ((T - both) ** 2).sum() / free - (E ** 2).mean()
    var = lambda x, n: max(0.0, float(x.var(ddof=1) - (E ** 2).mean() / n)) ** 0.5
    return {"expected": {"%s@%s" % (w, p): float(both[i, j]) for i, w in enumerate(who) for j, p in enumerate(packs)},
            "all": var(T.reshape(-1), 1), "commanders": var(T.mean(1), len(packs)), "packs": var(T.mean(0), len(who)), "special": max(0.0, float(off)) ** 0.5}


def trained(b, seed, say, known, effort):
    """Everybody's players once they have learned, and good ones of each with their runs."""
    pl = Players(b, seed, say, known)
    turns, n = (3, 5) if known else (6, 6)
    for i in range(turns):
        say("lesson %d of %d" % (i + 1, turns))
        pl.turn(max(2, round(n * effort)))
    rng, times = random.Random("%s measure" % seed), lambda k: max(1, round(k * effort))
    say("the good ones meet")
    plans, homes = {}, {}
    twice = [p for p in pl.crowd(PLANS * (2 if b.heroes else 1), 0.6) for _ in range(SEEDS)]
    for p, run in zip(twice, b.runs(twice, [rng.randrange(1, 10 ** 6) for _ in twice], pl.foes)):
        plans.setdefault(p["who"], []).append(p)
        homes.setdefault(p["who"], []).append(run)
    return pl, rng, times, plans, homes


def measure(b, seed, say, known=None, effort=1.0, parts=("units", "builds", "lent")):
    if np is None:
        raise LabError("the balance look needs numpy: python3 -m pip install numpy")
    began = time.time()
    pl, rng, times, plans, homes = trained(b, seed, say, known, effort)
    rows = meet(b, homes, rng, times(24))
    out = {"belief": pl.belief()}
    real = [w for w in rows if NOBODY not in (lord(w[3]), lord(w[4]))]
    out["pair"] = table(real, b, lambda w: [w])
    out["commander"] = table(real, b, lambda w: [lord(w)])
    out["commander"].update({k: v for k, v in table([w for w in rows if (lord(w[3]) == NOBODY) != (lord(w[4]) == NOBODY)], b, lambda w: [lord(w)]).items() if k[0] == NOBODY})
    apart = [w for w in real if b.pack(w[3]) != b.pack(w[4])]
    out["pack"] = table(apart, b, lambda w: [b.pack(w)])
    out["pack"].update(spread(apart, lambda w: [((b.pack(x), b.pack(y), s), p) for s in (None, stage(w[5])) for x, y, p in ((w[3], w[4], w[2]), (w[4], w[3], 1 - w[2]))]))
    out["split"] = split(b, {w: v for (w, s), v in out["pair"].items() if s is None})
    out["there"] = presence(b, homes, real)
    say("those of today meet, each with the pack he is tied to")
    tied = {"%s@%s" % (w, p): homes["%s@%s" % (w, p)] for w, p in b.tied.items()}
    today = meet(b, tied, rng, times(20))
    out["today"] = table(today, b, lambda w: [lord(w)])
    out["today"].update(table([w for w in today if b.pack(w[3]) != b.pack(w[4])], b, lambda w: [b.pack(w)]))
    if "lent" in parts:
        say("everybody once more by the plans of others")
        out["lent"] = lent(b, homes, plans, pl, rng, times(2))
    if "units" in parts:
        say("units are weighed")
        out["unit"] = weigh(b, homes, plans, rng, max(4, times(80)))
    if "builds" in parts:
        say("builds meet their answers")
        out["build"] = builds(b, homes, plans, rng, max(10, times(70)))
    say("%d fights in %.0f s, %.0f s in all" % (b.fights, b.seconds, time.time() - began))
    return out


def own(folder, ruleless):
    """The same rules, with nobody once for every hero's pack, as `nobody@mole`, if his rule is to be weighed."""
    to = "%s-own-%d" % (folder, os.getpid())  # several may look at the same rules at a time
    shutil.copytree(folder, to)
    path = os.path.join(to, rules.FILES["commanders"])
    who = json.load(open(path, encoding="utf-8"))
    with open(os.path.join(to, "likes.json"), "w", encoding="utf-8") as f:
        json.dump({w: e.pop("like") for w, e in who.items() if "like" in e}, f)
    if ruleless:
        for w, e in list(who.items()):
            who["%s@%s" % (NOBODY, w)] = {"name": "No rule", "bends": "", "face": "", "color": "ffffff", "trait": "", "rule": "", "pack": e["pack"]}
    with open(path, "w", encoding="utf-8") as f:
        json.dump(who, f)
    return to


def measure_heroes(b, seed, say, known=None, effort=1.0, parts=("units",)):
    """Every hero with his own pack against all others with theirs, as the game offers them."""
    began, b.heroes = time.time(), True
    pl, rng, times, plans, homes = trained(b, seed, say, known, effort)
    real = [w for w in homes if lord(w) != NOBODY]
    rows = meet(b, {w: homes[w] for w in real}, rng, times(48))
    out = {"belief": pl.belief(), "hero": table(rows, b, lambda w: [w]), "there": presence(b, homes, rows)}
    out["hero"].update(table([w for w in rows if b.pack(w[3]) != b.pack(w[4])], b, lambda w: [b.pack(w)]))
    out["against"] = spread(rows, lambda w: [((x, y), p) for x, y, p in ((w[3], w[4], w[2]), (w[4], w[3], 1 - w[2]))])
    if len(real) < len(homes):
        say("those without a rule meet them, each out of the pack of a hero")
        pairs, of = [], []
        for w in real:
            x = "%s@%s" % (NOBODY, w)
            for r in ROUNDS:
                for _ in range(times(8)):
                    y = rng.choice([y for y in real if y != w])
                    m, n = rng.randrange(len(homes[x])), rng.randrange(len(homes[y]))
                    pairs.append((homes[x][m][r], homes[y][n][r]))
                    of.append(((x, m // SEEDS), (y, n // SEEDS), w))
        out["ruleless"] = spread([(m, n, won, w) for (m, n, w), (won, _) in zip(of, b.fight(pairs, rng))], lambda x: [(x[3], x[2])])
    if "units" in parts:
        say("units are weighed")
        out["unit"] = weigh(b, {w: homes[w] for w in real}, plans, rng, max(4, times(24)))
    say("%d fights in %.0f s, %.0f s in all" % (b.fights, b.seconds, time.time() - began))
    return out


def paper_heroes(b, m):
    st = [None] + list(STAGES)
    names = {w: e["name"] for w, e in b.who.items()}
    heads = " | ".join(s.capitalize() for s in STAGES)
    real = sorted([w for w in b.who if lord(w) != NOBODY], key=lambda w: -m["hero"][w, None][0])
    L = ["Win rates of a round, every hero with his own pack against all others with theirs. `!` is off the yardstick for sure, `?` perhaps. ± is the 95% margin; another crowd of players (`--seed`) moves things by about as much again.", "",
         "| Hero | All | %s | %s |" % (heads, "His pack without his rule"), "|---" * 6 + "|"]
    for w in real:
        L.append("| %s, %s | %s | %s |" % (names[w], b.pack(w), " | ".join(pc(m["hero"].get((w, s)), "commander stage" if s else "hero") for s in st), "%.0f ±%.0f" % m["ruleless"][w][:2] if "ruleless" in m else "-"))
    L += ["| **%s** | %s | |" % (p, " | ".join(pc(m["hero"].get((p, s)), "pack stage" if s else "pack") for s in st)) for p in b.packs if (p, None) in m["hero"]]
    L += ["", "| Wins of a row against a column | %s |" % " | ".join(real), "|---" * (len(real) + 1) + "|"]
    L += ["| %s | %s |" % (w, " | ".join("%.0f" % m["against"][w, x][0] if (w, x) in m["against"] else "-" for x in real)) for w in real]
    L += ["", "Of the winning towns of rounds 9 to 14, in how many %% a unit stands%s." % (", and what a copper of it is worth over the average of its tier in that pack, the best and the worst left out" if "unit" in m else ""), ""]
    for w in real:
        L.append("**%s**" % names[w])
        for t in range(1, 6):
            some = sorted([k for k in b.shop[w] if b.shop[w][k] == t], key=lambda k: -(m["unit"][w, k]["all"][0] if "unit" in m else m["there"][w, k]))
            L.append("- %d: " % t + ", ".join("%s%s %.0f%%" % (k, " x%.2f±%.2f" % m["unit"][w, k]["all"] if "unit" in m and not b.scout(k) else "", m["there"][w, k]) for k in some))
        L.append("")
    return L


def lent(b, homes, plans, pl, rng, laps):
    """Every pair played by what nobody's players do with that pack, against the same field: where that does as well, his own have not
    understood him, or there is nothing to understand."""
    some = [dict(p, who=w) for w in homes if lord(w) != NOBODY for p in plans["%s@%s" % (NOBODY, b.pack(w))][::2 * SEEDS]]
    runs = b.runs(some, [rng.randrange(1, 10 ** 6) for _ in some], pl.foes)
    pairs, of, field = [], [], [w for w in homes if lord(w) != NOBODY]
    for i, (p, run) in enumerate(zip(some, runs)):
        for r in ROUNDS:
            for _ in range(laps):
                y = rng.choice([x for x in field if x != p["who"]])
                n = rng.randrange(len(homes[y]))
                pairs.append((run[r], homes[y][n][r]))
                of.append((("lent", i), (y, n // SEEDS), p["who"]))
    return spread([(m, n, won, w) for (m, n, w), (won, _) in zip(of, b.fight(pairs, rng))], lambda x: [(x[3], x[2])])


# --- on paper ---

def mark(x, off, low, high):
    """! for whatever is out of its band for sure, ? for what may be."""
    return "!" if x + off < low or x - off > high else "?" if x < low or x > high else ""


def pc(g, band):
    return "-" if g is None else "%.0f ±%.0f%s" % (g[0], g[1], mark(g[0], g[1], *BAND[band]))


def paper(b, m):
    st, packs = [None] + list(STAGES), list(b.packs)
    heads = " | ".join(s.capitalize() for s in STAGES)
    names = {lord(w): e["name"].split(",")[0] for w, e in b.who.items()}
    L = ["Win rates of a round, against the mixed field of all pairs. `!` is off the yardstick for sure, `?` perhaps. ± is the 95% margin; another crowd of players (`--seed`) moves things by about as much again.", ""]
    L += ["## Packs", "", "Over all commanders, against the other two.", "", "| Pack | All | %s |" % heads, "|---" * 5 + "|"]
    L += ["| %s | %s |" % (p, " | ".join(pc(m["pack"].get((p, s)), "pack stage" if s else "pack") for s in st)) for p in packs]
    L += ["| %s against %s | %s |" % (p, q, " | ".join(pc(m["pack"].get((p, q, s)), "pack stage" if s else "pack") for s in st)) for i, p in enumerate(packs) for q in packs[i + 1:]]
    L += ["", "## Commanders", "", "Over all three packs, and with each.", "", "| Commander | All | %s | %s |" % (heads, " | ".join(p.capitalize() for p in packs)), "|---" * (5 + len(packs)) + "|"]
    order = sorted(names, key=lambda w: -m["commander"][w, None][0])
    for w in order:
        L.append("| %s | %s | %s |" % (names[w], " | ".join(pc(m["commander"].get((w, s)), "commander stage" if s else "commander") for s in st), " | ".join(pc(m["pair"].get(("%s@%s" % (w, p), None)), "pair") for p in packs)))
    x = m["split"]
    L += ["", "Pairs lie %.0f points apart (one standard deviation, without what is chance): commanders %.0f, packs %.0f, and %.0f that is special to the pair." % (x["all"], x["commanders"], x["packs"], x["special"]), ""]
    far = sorted(x["expected"], key=lambda w: -abs(m["pair"][w, None][0] - x["expected"][w]))
    far = [w for w in far if abs(m["pair"][w, None][0] - x["expected"][w]) > m["pair"][w, None][1]]
    if far:
        L += ["| Furthest from what its commander and its pack make it | Is | Would be |", "|---|---|---|"] + ["| %s | %s | %.0f |" % (b.who[w]["name"], pc(m["pair"][w, None], "pair"), x["expected"][w]) for w in far]
    if "lent" in m:
        some = [w for w in m["lent"] if m["lent"][w][0] > m["pair"][w, None][0] + 3]
        L += ["", "Played by the plans of a commander without a rule instead, these do better, so their own players have not understood them: " + (", ".join("%s (%.0f, not %.0f)" % (b.who[w]["name"], m["lent"][w][0], m["pair"][w, None][0]) for w in some) or "none") + "."]
    L += ["", "## Today's ten", "", "Each with the pack he is tied to in the game, among themselves.", "", "| | All | %s |" % heads, "|---" * 5 + "|"]
    for p in packs:
        L.append("| **%s** | %s |" % (p.capitalize(), " | ".join(pc(m["today"].get((p, s)), "pack stage" if s else "pack") for s in st)))
    for w in sorted(b.tied, key=lambda w: -m["today"][w, None][0]):
        L.append("| %s, %s | %s |" % (names[w], b.tied[w], " | ".join(pc(m["today"].get((w, s)), "commander stage" if s else "commander") for s in st)))
    if "unit" in m:
        L += ["", "## Units", "", "What a copper of it is worth over the average of its tier in its pack, the best and the worst of them left out, and in what part of the winning towns of rounds 9 to 14 it stands.", ""]
        for p in packs:
            L += ["| %s | Tier | Worth | %s | In winning towns |" % (p.capitalize(), heads), "|---" * 7 + "|"]
            for k in sorted([k for k in b.pool[p] if (p, k) in m["unit"]], key=lambda k: (b.pool[p][k], -m["unit"][p, k]["all"][0])):
                u = m["unit"][p, k]
                x, e = u["all"]
                L.append("| %s | %d | x%.2f ±%.2f%s | %s | %.0f%% |" % (k, u["tier"], x, e, "" if b.scout(k) else mark(x, e, *BAND["unit"]), " | ".join("-" if y is None else "%.2f" % y[0] for y in u["by"]), m["there"][p, k]))
            L.append("")
    if "build" in m:
        L += ["", "## Builds", "", "Rounds 8 to 14. A build is good players bent to it, the best fifth of those who tried; its answers are six plots of a good town of each pack changed for what is made against it.", "",
              "| Build | Pack | Copper in it | Wins against good towns | %s |" % " | ".join("vs answers of %s" % p for p in packs), "|---" * (4 + len(packs)) + "|"]
        L += ["| %s | %s | %.0f%% | %.0f ±%.0f | %s |" % (n, e["pack"], 100 * e["share"], *e["field"][:2], " | ".join("%.0f ±%.0f" % e[p][:2] for p in packs)) for n, e in m["build"].items()]
    return L


def run(args, say, change=None, version=None):
    """`lab.py balance`."""
    r = rules.freeze(version, args.rules, change, args.label)
    why = fast.why_not(r.dir) or fast.why_no_shop(r.dir)
    if why and not args.unchecked:
        raise LabError("%s: run tools/rust/check.py first, or give --unchecked" % why)
    known = json.load(open(args.ideas, encoding="utf-8")) if args.ideas else None
    parts = tuple(args.parts.split(","))
    if args.heroes:
        b = Bench(own(r.dir, "rule" in parts), args.jobs, os.path.join(rules.HOME, "balance"))
        m = measure_heroes(b, args.seed, say, known, args.effort, parts)
        lines = paper_heroes(b, m)
        shutil.rmtree(b.folder, ignore_errors=True)
    else:
        b = Bench(mixed(r.dir), args.jobs, os.path.join(rules.HOME, "balance"))
        b.tied = {w: e["pack"] for w, e in json.load(open(os.path.join(r.dir, rules.FILES["commanders"]), encoding="utf-8")).items()}
        m = measure(b, args.seed, say, known, args.effort, parts)
        lines = paper(b, m)
    base = args.out or os.path.join(rules.HOME, "balance", "%s-%s%d" % (r.id, "heroes-" if args.heroes else "", args.seed))
    with open(base + ".md", "w", encoding="utf-8", newline="\n") as f:
        f.write("# Balance of %s%s\n\n%s\n" % (r.meta["commit"], " with " + json.dumps(change) if change else "", "\n".join(lines)))
    with open(base + ".belief.json", "w", encoding="utf-8") as f:
        json.dump(m.pop("belief"), f)
    with open(base + ".json", "w", encoding="utf-8") as f:
        json.dump({k: [[list(x) if isinstance(x, tuple) else x, y] for x, y in v.items()] for k, v in m.items()}, f)
    say("\n" + "\n".join(lines))
    say("kept in %s.md" % base)


def mixed(folder):
    """The same rules with every commander, and nobody, once for every pack, as `mole@plants`: one name for each,
    since all is counted by it. It is what R.who of sim/rounds_defs.gd makes of the two."""
    to = folder + "-mixed"
    shutil.rmtree(to, ignore_errors=True)
    shutil.copytree(folder, to)
    path = os.path.join(to, rules.FILES["commanders"])
    who, packs = (json.load(open(os.path.join(to, rules.FILES[n]), encoding="utf-8")) for n in ("commanders", "packs"))
    who[NOBODY] = {"name": "No rule", "bends": "", "face": "", "color": "ffffff", "trait": "", "rule": ""}
    with open(os.path.join(to, "likes.json"), "w", encoding="utf-8") as f:
        json.dump({w: e.pop("like") for w, e in who.items() if "like" in e}, f)
    with open(path, "w", encoding="utf-8") as f:
        json.dump({"%s@%s" % (w, p): dict(e, pack=p, name="%s, %s" % (e["name"], p)) for w, e in who.items() for p in packs}, f)
    return to

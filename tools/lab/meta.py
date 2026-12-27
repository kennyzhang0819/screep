"""The search for the best ways to play (docs/balance-lab.md). A plan (tools/lab/player.gd) buys in the real shop; plans are bred by the
thousand against a field of one good player for each commander, by what the model says their towns are worth, and the best then have
to prove it in real fights, which teach the model in turn."""
import glob, json, math, os

import model, pool, stats
from bench import WHOLE, Trial
from rules import LabError, digest
from trials import EVEN, apart, placed, settled, turned

NEVER = 99  # a round nobody gets to


def name_of(plan):
    return digest(json.dumps(plan, sort_keys=True))[:8]


def rounds_of(game):
    """The rounds that count: a run that ends well takes about so many."""
    return list(range(1, game.rules["WINS"] + 3))


def fresh(bench, m, who, rng):
    """A sensible player, who buys by what the model says things are worth."""
    g = bench.game
    path = {b: max(range(len(g.paths[b])), key=lambda i: m.worth(g.paths[b][i], 2)) for b in g.bases if g.paths[b]}
    return {"who": who, "worth": {b: round(math.exp(m.worth(b)), 2) for b in g.bases}, "path": path,
            "tiers": [rng.choice((2, 3, 4)) + 3 * i for i in range(len(g.tiers) - 1)], "rolls": rng.choice((1, 2, 3)), "bar": 1.0,
            "pair": rng.choice((0.0, 0.3, 0.6)), "kin": 0.3, "saves": rng.choice((2, 4, 6)), "order": 1.0, "column": {}}


def ideas(results):
    """The best plans of a search under other rules, for each commander: a start, not a result."""
    last = {}
    for path in sorted(glob.glob(os.path.join(results, "journal-main-*.jsonl")), key=os.path.getmtime):
        for page in pool.whole_lines(path, True):
            last = page["note"]["best"] if page["trial"] == "meta" else last
    if not last:
        raise LabError("nobody has searched for plans in %s yet" % results)
    return {w: [e["plan"] for e in some] for w, some in last.items()}


def suited(bench, m, plan):
    """A plan from other rules for these: who is new is worth what the model says, who is gone is forgotten."""
    g = bench.game
    return dict(plan, worth={b: plan["worth"].get(b, round(math.exp(m.worth(b)), 2)) for b in g.bases}, path={b: min(plan["path"].get(b, 0), len(g.paths[b]) - 1) for b in g.bases if g.paths[b]},
                column={b: min(c, g.cols - 1) for b, c in plan["column"].items() if b in g.bases}, tiers=(plan["tiers"] + [NEVER] * len(g.tiers))[:len(g.tiers) - 1])


def change(bench, plan, rng, mate=None):
    """A plan a little different from another, or got from two."""
    g = bench.game
    p = json.loads(json.dumps(plan))
    if mate and rng.random() < 0.3:
        for k in p["worth"]:
            if rng.random() < 0.5:
                p["worth"][k] = mate["worth"][k]
        for k in ("tiers", "rolls", "bar", "pair", "kin", "saves", "order", "path"):
            if rng.random() < 0.5:
                p[k] = json.loads(json.dumps(mate[k]))
    for _ in range(rng.choice((1, 2, 2, 3))):
        what = rng.choice(("some", "one", "pack", "path", "tiers", "rolls", "bar", "pair", "kin", "saves", "order", "column"))
        if what == "some":
            for k in rng.sample(g.bases, 6):
                p["worth"][k] = min(9.0, p["worth"][k] * math.exp(rng.gauss(0, 0.4)))
        elif what == "one":
            k = rng.choice(g.bases)
            p["worth"][k] = min(9.0, p["worth"][k] * rng.choice((0.3, 2.0, 3.0)))
        elif what == "pack":
            pack, by = rng.choice(sorted({g.kinds[b]["pack"] for b in g.bases})), rng.choice((0.6, 1.5, 2.0))
            for b in g.bases:
                if g.kinds[b]["pack"] == pack:
                    p["worth"][b] = min(9.0, p["worth"][b] * by)
        elif what == "path" and p["path"]:
            b = rng.choice(sorted(p["path"]))
            p["path"][b] = rng.randrange(len(g.paths[b]))
        elif what == "tiers" and p["tiers"]:
            i = rng.randrange(len(p["tiers"]))
            p["tiers"][i] = NEVER if rng.random() < 0.1 else max(1, min(14, (p["tiers"][i] if p["tiers"][i] < NEVER else 6) + rng.choice((-2, -1, 1, 2))))
        elif what == "rolls":
            p["rolls"] = max(0, min(8, p["rolls"] + rng.choice((-2, -1, 1, 2))))
        elif what == "bar":
            p["bar"] = min(4.0, p["bar"] * math.exp(rng.gauss(0, 0.3)))
        elif what == "pair":
            p["pair"] = max(-0.45, min(2.0, p["pair"] + rng.gauss(0, 0.4)))
        elif what == "kin":
            p["kin"] = max(-0.5, min(2.0, p["kin"] + rng.gauss(0, 0.4)))
        elif what == "saves":
            p["saves"] = rng.choice((1, 2, 3, 4, 5, 6, 8, NEVER))
        elif what == "order":
            p["order"] = max(0.0, min(5.0, p["order"] + rng.gauss(0, 0.8)))
        elif what == "column":
            b = rng.choice(g.bases)
            p["column"][b] = rng.randrange(g.cols)
    p["worth"] = {k: round(v, 2) for k, v in p["worth"].items()}
    for k in ("bar", "pair", "kin", "order"):
        p[k] = round(p[k], 2)
    return p


def sober(bench):
    """How much of its confidence the model has earned on towns out of the real shop, by how its forecasts of earlier batches
    came out: 1 when all of it."""
    seen = [(e, model.won(bench.store.rows[k])) for p in bench.of("meta") for k, e in zip(p["jobs"], p["note"]["guess"])]
    return stats.fit([(y, 1.0, e) for e, y in seen], 1, lambda p, e, want: (p[0] * e, {0: e}) if want else p[0] * e, [0.6], [0.6], [0.3])[0][0] if seen else 0.6


class Field:
    """Those one has to beat: towns by round, with how strong the model takes them to be."""

    def __init__(self, m, towns, trust):
        self.m = m
        self.k = m.sure * math.exp(m.value("slope")) * trust
        self.copper = {n: sum(m.game.worth_of(t) for t in ts) / len(ts) for n, ts in towns.items()}
        self.by = {n: [m.strength(m.parts(t, self.copper[n])) for t in ts] for n, ts in towns.items()}

    def score(self, n, town):
        """The chance to win of a town of round n against one of them, by the model."""
        s = self.m.strength(self.m.parts(town, self.copper[n]))
        return sum(stats.logistic(self.k * (s - f)) for f in self.by[n]) / len(self.by[n])


def shopped(bench, players, rounds, foes=None, robs=()):
    """What players, each a plan and a seed, have in their yards: {round: town} for each. Runs are not kept: they are cheap and many."""
    jobs = []
    for p, s in players:
        j = {"do": "run", "plan": p, "seed": s, "rounds": rounds}
        if foes and p["who"] in robs:
            j["foes"] = foes
        jobs.append(j)
    return [{int(x["round"]): x for x in row["towns"]} for row in bench.crew.play(jobs, bench.cost, None, keep=False)]


def played(bench, plans, seeds, rounds, foes=None, robs=()):
    """The towns of plans: for every plan, for every seed, {round: town}."""
    got = shopped(bench, [(p, s) for p in plans for s in seeds], rounds, foes, robs)
    return [got[i:i + len(seeds)] for i in range(0, len(got), len(seeds))]


class Meta(Trial):
    """The search itself. A batch is one generation: breed against the field, let the best new plan of every commander fight, and
    keep for each the few that do best."""
    name, share = "meta", 0.45
    KEEP, YOUNG, GENERATIONS, SEEDS, FIGHTS = 3, 9, 6, 3, 4
    extra = 35.0

    def __init__(self, ideas=None):
        self.ideas = ideas or {}

    def ready(self, bench):
        return len(bench.of("units")) >= 4 and len(bench.of("commanders")) >= 2

    def batch(self, bench, n, until):
        g, rng, m = bench.game, bench.rng(self.name, n), bench.model(*WHOLE)
        last, trust = bench.last(self.name), sober(bench)
        rounds = [rng.choice(pair) for pair in zip(*[iter(rounds_of(g))] * 2)]
        if last:
            best, robs, foes = json.loads(json.dumps(last["best"])), last["robs"], last["foes"]  # the note of the last batch stays as it was
        else:
            known = {w: [suited(bench, m, p) for p in self.ideas.get(w, [])] for w in g.who}
            best = {w: [{"plan": p, "fights": 0, "won": 0.0, "off": 0.0} for p in (known[w] + [fresh(bench, m, w, rng) for _ in range(self.KEEP)])[:self.KEEP]] for w in g.who}
            foes = [bench.town(g.plain, [(rng.choice(g.bases), 1, p) for p in range(3)]) for _ in rounds_of(g)]
            some = [best[w][0]["plan"] for w in g.who]
            a, b = played(bench, some, [1], rounds), played(bench, some, [1], rounds, foes, tuple(g.who))
            robs = [w for w, x, y in zip(g.who, a, b) if x != y]
        everybody = [(w, e) for w in g.who for e in best[w]]
        seeds = [rng.randrange(1, 10 ** 6) for _ in range(self.SEEDS + 2)]
        # The field: the best of every commander, in runs of their own.
        firsts = [best[w][0]["plan"] for w in g.who]
        homes = played(bench, firsts, seeds[self.SEEDS:], rounds, foes, robs)
        field = Field(m, {r: [run[r]["town"] for runs in homes for run in runs] for r in rounds}, trust)

        def judge(plans):
            return [sum(field.score(r, run[r]["town"]) for run in runs for r in rounds) / (len(runs) * len(rounds)) for runs in played(bench, plans, seeds[:self.SEEDS], rounds, foes, robs)]

        herd = {w: [] for w in g.who}
        for (w, e), s in zip(everybody, judge([e["plan"] for _, e in everybody])):
            e["score"] = s
            herd[w].append((s, e["plan"]))
        for _ in range(self.GENERATIONS):
            young = []
            for w in g.who:
                parents = sorted(herd[w], key=lambda x: -x[0])[:4]
                for i in range(self.YOUNG):
                    of, way = parents[min(len(parents) - 1, int(rng.expovariate(1.0)))][1], rng.random()
                    # Now and then what does well for another commander, or somebody quite new.
                    young.append((w, change(bench, of, rng, rng.choice(parents)[1]) if way < 0.86 else dict(rng.choice(firsts), who=w) if way < 0.93 else fresh(bench, m, w, rng)))
            for (w, p), s in zip(young, judge([p for _, p in young])):
                herd[w].append((s, p))
        # Real fights: the best new one and the best known of every commander, each at rounds of their own.
        jobs, of = [], []
        known = {name_of(e["plan"]) for _, e in everybody}
        news = {}
        for w in g.who:
            new = next((x for x in sorted(herd[w], key=lambda x: -x[0]) if name_of(x[1]) not in known), None)
            if new:
                news[w] = {"plan": new[1], "fights": 0, "won": 0.0, "off": 0.0, "score": new[0]}
        fighters = [(w, e) for w in g.who for e in ([news[w]] if w in news else []) + best[w][:1]]
        runs = played(bench, [e["plan"] for _, e in fighters], seeds[:1], rounds, foes, robs)
        for (w, e), run in zip(fighters, runs):
            for r in rng.sample(rounds, self.FIGHTS):
                i = rng.choice([i for i, x in enumerate(g.who) if x != w])
                a, b = run[0][r]["town"], rng.choice(homes[i])[r]["town"]
                left = rng.random() < 0.5
                jobs.append(bench.fight(a, b) if left else bench.fight(b, a))
                of.append([name_of(e["plan"]), name_of(firsts[i]), r, left])
        rows = bench.play(jobs, until)
        if rows is None:
            return None
        # What each did beyond what the model expected of his towns counts for him, the more the oftener it was seen.
        for (_, e), row, (_, _, _, left) in zip([f for f in fighters for _ in range(self.FIGHTS)], rows, of):
            y = stats.logistic(1.5 * model.lead(row) / m.unit)
            p = stats.logistic(1.5 / model.SHARP * m._slopes(m.at, m.pair(row["a"], row["b"]), False))
            e["fights"] += 1
            e["won"] += model.won(row) if left else 1.0 - model.won(row)
            e["off"] += (y - p) if left else (p - y)
        for w in g.who:
            all_ = best[w] + ([news[w]] if w in news else [])
            for e in all_:
                e["rate"] = round(stats.logistic(math.log(e["score"] / (1.0 - e["score"])) + 4.0 * e["off"] / (e["fights"] + 12.0)), 4)
                e.update({"score": round(e["score"], 4), "off": round(e["off"], 4)})
            all_.sort(key=lambda e: -e["rate"])
            best[w] = all_[:self.KEEP]
        met = [rng.choice(homes)[0][min(rounds, key=lambda r: abs(r - k))]["town"] for k in rounds_of(g)]
        top = max((e["rate"], w) for w in g.who for e in best[w][:1])
        self.told = "%s leads with %.0f%%, last %.0f%%" % (top[1], 100 * top[0], 100 * min(best[w][0]["rate"] for w in g.who))
        return jobs, {"best": best, "robs": robs, "foes": met, "of": of, "rounds": rounds, "trust": round(trust, 3), "guess": [round(m.edge(j["a"], j["b"]), 3) for j in jobs]}


def all_meet(bench, rng, homes, r):
    """Fights of everybody against everybody at round r, out of a few runs of each: the jobs, and [i, j, r, whether i stands left]."""
    jobs, of = [], []
    for i in range(len(homes)):
        for j in range(i):
            a, b = rng.choice(homes[i])[r]["town"], rng.choice(homes[j])[r]["town"]
            left = rng.random() < 0.5
            jobs.append(bench.fight(a, b) if left else bench.fight(b, a))
            of.append([i, j, r, left])
    return jobs, of


class Table(Trial):
    """The best plan of every commander against every other one, each pair at one round after another: who beats whom."""
    name, share = "table", 0.12
    LAPS = 12

    def ready(self, bench):
        return len(bench.of("meta")) >= 6

    def batch(self, bench, n, until):
        g, rng, last = bench.game, bench.rng(self.name, n), bench.last(self.name)
        if not last or last["lap"] >= self.LAPS or not bench.recent(self.name):
            meta = bench.last("meta")
            last = {"lap": 0, "start": n, "plans": [meta["best"][w][0]["plan"] for w in g.who], "robs": meta["robs"], "foes": meta["foes"]}
        rounds = rounds_of(g)
        order = bench.rng(self.name, last["start"], "rounds").sample(range(self.LAPS), self.LAPS)
        band = len(rounds) / self.LAPS
        r = rounds[int(order[last["lap"]] * band + rng.random() * band)]
        homes = played(bench, last["plans"], [rng.randrange(1, 10 ** 6) for _ in range(2)], [r], last["foes"], last["robs"])
        jobs, of = all_meet(bench, rng, homes, r)
        if bench.play(jobs, until) is None:
            return None
        return jobs, dict(last, lap=last["lap"] + 1, of=of)


class Equals(Trial):
    """Everybody against everybody with the same plan, one of the best six each time: what is left between commanders is their rule
    and their hero, not how good a plan the search has found for them."""
    name, share = "equals", 0.07

    def ready(self, bench):
        return len(bench.of("meta")) >= 6

    def batch(self, bench, n, until):
        g, rng, meta = bench.game, bench.rng(self.name, n), bench.last("meta")
        plan = sorted((meta["best"][w][0] for w in g.who), key=lambda e: -e["rate"])[n % 6]["plan"]
        rounds = rounds_of(g)
        r = rounds[int(((5 * n + n // 6) % 6 + rng.random()) * len(rounds) / 6)]
        homes = played(bench, [dict(plan, who=w) for w in g.who], [rng.randrange(1, 10 ** 6) for _ in range(2)], [r], meta["foes"], meta["robs"])
        jobs, of = all_meet(bench, rng, homes, r)
        if bench.play(jobs, until) is None:
            return None
        return jobs, {"of": of, "plan": plan}


def company(bench, rng, n, rounds):
    """So many good players of late, each with a shop of his own, and all their towns: [(commander, {round: town})]."""
    g, meta = bench.game, bench.last("meta")
    some = []
    while len(some) < n:
        some += rng.sample([e["plan"] for w in g.who for e in meta["best"][w][:2]], min(n - len(some), 2 * len(g.who)))
    runs = shopped(bench, [(p, rng.randrange(1, 10 ** 6)) for p in some], rounds, meta["foes"], meta["robs"])
    return [(p["who"], {r: x["town"] for r, x in run.items()}) for p, run in zip(some, runs)]


class Runs(Trial):
    """Whole runs, as the game has them: good players go through their rounds side by side until so many wins or losses, and each time
    those meet who have about the same record. What a won or lost round says about the next, and early rounds about a run."""
    name, share = "runs", 0.09
    PLAYERS = 24

    def ready(self, bench):
        return len(bench.of("meta")) >= 6

    def batch(self, bench, n, until):
        g, rng = bench.game, bench.rng(self.name, n)
        wins, lives = g.rules["WINS"], g.rules["LIVES"]
        rounds = list(range(1, wins + lives))
        players = company(bench, rng, self.PLAYERS, rounds)
        won, lost = [0] * len(players), [0] * len(players)
        jobs, of = [], []
        for r in rounds:
            there = [i for i in range(len(players)) if won[i] < wins and lost[i] < lives]
            if len(there) < 2:
                break
            luck = {i: rng.random() for i in there}
            there.sort(key=lambda i: (won[i] - lost[i], luck[i]))
            met = [[there[k], there[k + 1], r, rng.random() < 0.5, True] for k in range(0, len(there) - 1, 2)]
            if len(there) % 2:
                met.append([there[-1], there[-2], r, rng.random() < 0.5, False])  # against a town whose player has had his fight
            fights = [bench.fight(*(players[x][1][r] for x in ((i, j) if left else (j, i)))) for i, j, _, left, _ in met]
            rows = bench.play(fights, until)
            if rows is None:
                return None
            for row, (i, j, _, left, both) in zip(rows, met):
                s = row["r"] if left else -row["r"]
                for x, y in ((i, s), (j, -s))[:2 if both else 1]:
                    won[x] += y > 0
                    lost[x] += y < 0
            jobs += fights
            of += met
        return jobs, {"of": of, "who": [w for w, _ in players]}


class Rivals(Trial):
    """The same two players against each other in every round: how often it is the other one next time, with nobody's luck in whom he
    meets. All rounds come alike often, so it also says how fights end early and late."""
    name, share = "rivals", 0.09
    PAIRS = 12

    def ready(self, bench):
        return len(bench.of("meta")) >= 6

    def batch(self, bench, n, until):
        rng, rounds = bench.rng(self.name, n), rounds_of(bench.game)
        players = company(bench, rng, 2 * self.PAIRS, rounds)
        jobs, of = [], []
        for i in range(self.PAIRS):
            for r in rounds:
                left = rng.random() < 0.5
                a, b = players[2 * i][1][r], players[2 * i + 1][1][r]
                jobs.append(bench.fight(a, b) if left else bench.fight(b, a))
                of.append([2 * i, 2 * i + 1, r, left])
        return (jobs, {"of": of, "who": [w for w, _ in players]}) if bench.play(jobs, until) else None


class Rematch(Trial):
    """Fights of rivals once more with the sides changed over and both yards upside down, which should mean nothing: how much of a
    result is the towns, and how much the day."""
    name, share = "rematch", 0.03
    FIGHTS = 60

    def ready(self, bench):
        return len(bench.of("rivals")) > 0

    def batch(self, bench, n, until):
        g, rng = bench.game, bench.rng(self.name, n)
        over = lambda t: placed(t, [h["plot"] // g.rows * g.rows + g.rows - 1 - h["plot"] % g.rows for h in t["houses"]])
        first = rng.sample([k for p in bench.of("rivals") for k in p["jobs"]], self.FIGHTS)
        jobs = [bench.fight(over(r["b"]), over(r["a"]), r["seed"] + 1) for r in (bench.store.rows[k] for k in first)]
        return (jobs, {"of": first}) if bench.play(jobs, until) else None


class Swaps(Trial):
    """A unit in the company it would really keep: in a good player's town all houses of one kind are changed for another that costs
    the same, both towns are laid out well, and they fight. Every other time any such change is tried, which shows whether the model
    knows, and else of a few the one that promises the closest fight, which tells most."""
    name, share = "swaps", 0.08
    FIGHTS, TOWNS = 120, 36

    def ready(self, bench):
        return len(bench.of("meta")) >= 6

    def batch(self, bench, n, until):
        g, rng, meta, m = bench.game, bench.rng(self.name, n), bench.last("meta"), bench.model(*WHOLE)
        rounds = [rng.choice(pair) for pair in zip(*[iter(rounds_of(g))] * 2)]
        plans = [e["plan"] for w in g.who for e in meta["best"][w]]
        towns = [run[r]["town"] for (run,) in played(bench, [rng.choice(plans) for _ in range(self.TOWNS)], [rng.randrange(1, 10 ** 6)], rounds, meta["foes"], meta["robs"]) for r in rounds]
        # Which kinds stand in which town, and what part of its copper is in them.
        there = []
        for t in towns:
            all_, by = g.worth_of(t), {}
            for k, _, c, _, _ in g.houses(t):
                by[g.kinds[k]["base"]] = by.get(g.kinds[k]["base"], 0.0) + c / all_
            there.append(by)
        pile, some, of = [], [], []
        while len(of) < self.FIGHTS:
            if not pile:
                pile = rng.sample(g.bases, len(g.bases))
            new = pile.pop()
            can = [(i, k, v) for i, by in enumerate(there) for k, v in by.items() if k != new and g.kinds[k]["tier"] == g.kinds[new]["tier"]]
            if not can:
                break
            made = lambda h: new if int(h["level"]) == 1 or not g.paths[new] else rng.choice(g.paths[new])
            other = lambda i, old: dict(towns[i], houses=[dict(h, kind=new, makes=made(h)) if g.kinds[h["makes"]]["base"] == old else h for h in towns[i]["houses"]])
            blind = len(of) // len(g.bases) % 2 == 0
            i, old, part = min(rng.choices(can, [v for _, _, v in can], k=1 if blind else EVEN), key=lambda x: abs(m.edge(other(*x[:2]), towns[x[0]])) - 0.5 * x[2])
            some += [towns[i], other(i, old)]
            of.append([old, new, blind, rng.random() < 0.5])
        laid = settled(bench, some)
        jobs = [bench.fight(b, a) if left else bench.fight(a, b) for a, b, (_, _, _, left) in zip(laid[::2], laid[1::2], of)]
        return (jobs, {"of": of}) if bench.play(jobs, until) else None


class Health(Trial):
    """What the towns of good players tell about the game itself: each against itself, against itself with its houses put down
    anyhow, with no neighbours, or with front and back changed over, and against the game's own scripted player."""
    name, share = "health", 0.1
    EACH = 24

    def ready(self, bench):
        return len(bench.of("meta")) >= 6

    def batch(self, bench, n, until):
        g, rng, meta = bench.game, bench.rng(self.name, n), bench.last("meta")
        rounds = rounds_of(g)
        plans = [e["plan"] for w in g.who for e in meta["best"][w]]
        runs = played(bench, [rng.choice(plans) for _ in range(self.EACH * 2)], [rng.randrange(1, 10 ** 6)], rounds, meta["foes"], meta["robs"])
        towns = [(r, run[0][r]["town"]) for r, run in ((rng.choice(rounds), run) for run in runs)]
        jobs, of = [], []
        script = bench.crew.play([{"do": "scripted", "round": r, "seed": rng.randrange(1, 10 ** 6)} for r, _ in towns[::2]], bench.cost, None)
        ways = {"mirror": lambda t: t, "anyhow": lambda t: placed(t, rng.sample(range(g.who[t["who"]]["plots"]), len(t["houses"]))) if len(t["houses"]) > 1 else None, "apart": lambda t: apart(g, rng, t), "columns": lambda t: turned(g, t)}
        for i, (r, t) in enumerate(towns):
            for what in ("anyhow", "apart", "columns") if i % 2 else ("mirror", "scripted"):
                other = ways[what](t) if what != "scripted" else script[i // 2]["town"]
                if other is None:
                    continue
                left = rng.random() < 0.5
                jobs.append(bench.fight(t, other) if left else bench.fight(other, t))
                of.append([what, r, left])
        if bench.play(jobs, until) is None:
            return None
        return jobs, {"of": of}


class Changed(Trial):
    """The best plans with something changed, by the model over many runs, and in real fights against themselves as they were, out of
    the same shop. `changes` gives [(what, which, the changed plans)], `EACH` how many fights each of them gets."""
    EACH, SEEDS = {}, 6

    def ready(self, bench):
        return len(bench.of("meta")) >= 6

    def changes(self, bench, rng, plans):
        raise NotImplementedError

    def batch(self, bench, n, until):
        g, rng, meta = bench.game, bench.rng(self.name, n), bench.last("meta")
        m = bench.model(*WHOLE)
        rounds = [rng.choice(pair) for pair in zip(*[iter(rounds_of(g))] * 2)]
        plans = [meta["best"][w][0]["plan"] for w in g.who]
        seeds = [rng.randrange(1, 10 ** 6) for _ in range(self.SEEDS)]
        homes = played(bench, plans, seeds, rounds, meta["foes"], meta["robs"])
        field = Field(m, {r: [run[r]["town"] for runs in homes for run in runs[:2]] for r in rounds}, sober(bench))
        rate = lambda all_: [sum(field.score(r, run[r]["town"]) for run in runs for r in rounds) / (len(runs) * len(rounds)) for runs in all_]
        was = rate(homes)
        table, jobs, of = {}, [], []
        changes = self.changes(bench, rng, plans)
        all_ = played(bench, [p for _, _, others in changes for p in others], seeds, rounds, meta["foes"], meta["robs"])
        for k, (what, which, _) in enumerate(changes):
            towns = all_[k * len(plans):(k + 1) * len(plans)]
            table.setdefault(what, []).append([round(b - a, 4) for a, b in zip(was, rate(towns))])
            for i in range(len(plans)) if self.EACH[what] == "all" else rng.sample(range(len(plans)), self.EACH[what]):
                s, r = rng.randrange(len(seeds)), rng.choice(rounds)
                a, b = towns[i][s][r]["town"], homes[i][s][r]["town"]
                if a["houses"] == b["houses"] and a["hero"] == b["hero"]:
                    continue
                left = rng.random() < 0.5
                jobs.append(bench.fight(a, b) if left else bench.fight(b, a))
                of.append([what, i if which is None else which, r, left])
        if bench.play(jobs, until) is None:
            return None
        return jobs, {"table": table["habit"], "swaps": table["swap"][0], "of": of} if "habit" in table else {"table": table, "of": of}


def styles(g):
    """The sorts of unit a player may go for, by what the game says of them: (name, kinds)."""
    stat = lambda b, k, d=None: g.kinds[b]["stats"].get(k, d)
    out = [(p, lambda b, p=p: g.kinds[b]["pack"] == p) for p in sorted({g.kinds[b]["pack"] for b in g.bases})]
    out += [("light units", lambda b: stat(b, "weight") == "light"), ("heavy units", lambda b: stat(b, "weight") == "heavy"), ("flyers", lambda b: stat(b, "air", False)),
            ("units that fight up close", lambda b: g.kinds[b]["column"] == g.cols - 1), ("units that shoot", lambda b: g.kinds[b]["column"] < g.cols - 1 and stat(b, "role") != "heal"),
            ("houses that send many", lambda b: g.kinds[b]["sends"] > min(k["sends"] for k in g.kinds.values())), ("the dearest houses", lambda b: g.kinds[b]["tier"] == g.tiers[-1])]
    got = [(name, [b for b in g.bases if test(b)]) for name, test in out]
    return [(name, some) for name, some in got if 3 <= len(some) < len(g.bases)]


class Styles(Changed):
    """Is there another way to play? The best plans bent to one sort of unit: only the shop's best of the rest is still bought."""
    name, share, extra = "styles", 0.07, 12.0
    EACH = {"style": 8}

    def changes(self, bench, rng, plans):
        return [("style", i, [dict(p, worth={k: round(min(9.0, v * 3.0) if k in some else v * 0.25, 2) for k, v in p["worth"].items()}) for p in plans]) for i, (_, some) in enumerate(styles(bench.game))]


class Economy(Changed):
    """What the choices of a run are worth: the best plans with one habit changed, and every commander played by the plan of
    another."""
    name, share = "economy", 0.07
    HABITS = (("next tiers 2 rounds sooner", "tiers", lambda v: [max(1, t - 2) for t in v]), ("next tiers 2 rounds later", "tiers", lambda v: [t + 2 for t in v]), ("never a next tier", "tiers", lambda v: [NEVER for _ in v]),
        ("no rerolls", "rolls", lambda v: 0), ("3 more rerolls a round", "rolls", lambda v: v + 3), ("keeps clear of merging", "pair", lambda v: -0.45), ("merges at any price", "pair", lambda v: 2.0),
        ("any faction", "kin", lambda v: 0.0), ("one faction", "kin", lambda v: 2.0), ("columns before neighbours", "order", lambda v: 5.0), ("neighbours before columns", "order", lambda v: 0.0))
    extra = 15.0
    EACH = {"habit": 8, "swap": "all"}

    def changes(self, bench, rng, plans):
        out = [("habit", h, [dict(p, **{key: how(p[key])}) for p in plans]) for h, (_, key, how) in enumerate(self.HABITS)]
        # Does his rule ask for anything of its own? Every commander with somebody else's plan.
        lent = [rng.choice([p for p in plans if p["who"] != p_["who"]]) for p_ in plans]
        return out + [("swap", None, [dict(p, who=own["who"]) for own, p in zip(plans, lent)])]

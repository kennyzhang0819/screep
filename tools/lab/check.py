"""Whether the balance lab is to be trusted (docs/balance-lab.md): it puts itself to tests with known answers."""
import json, math, os, random, shutil, tempfile, time

import analysis, model, pool, report, rules, stats, trials, versus
from bench import Bench
from rules import LabError


class Few(trials.Units):
    """The units trial, small: few fights of few houses."""
    FIGHTS = 4
    SIZES = trials.Units.SIZES[:1]


class Stage(pool.Crew):
    """A crew that makes its fights up, by strengths of its own: for going through all there is in the lab in seconds. The shop and the
    yard are the game's the first time, and after that everybody comes home with what he or his like had then."""
    towns = None  # commander -> {round: town}

    def play(self, jobs, guess=lambda job: 5.0, until=None, keep=True):
        what = jobs[0]["do"] if jobs else ""
        if what == "run" and self.towns:
            return [{"towns": [self.home(j, r) for r in j["rounds"]]} for j in jobs]
        if what == "settle" and self.towns:
            return [{"town": j["town"]} for j in jobs]
        if what != "fight":
            rows = super().play(jobs, guess, until, keep)
            if what == "run":
                self.towns = {j["plan"]["who"]: {int(x["round"]): x["town"] for x in row["towns"]} for j, row in zip(jobs, rows)}
            return rows
        for j in jobs:
            k = self.key(j)
            if k not in self.store.rows:
                self.store.rows[k] = dict(j, key=k, **self.made_up(j, random.Random(k)))
        return [self.store.rows[self.key(j)] for j in jobs]

    def home(self, job, r):
        there = self.towns[job["plan"]["who"]]
        near = sorted(there, key=lambda n: abs(n - r))[:2]
        return {"round": r, "town": there[random.Random("%s %s %s" % (json.dumps(job["plan"], sort_keys=True), job["seed"], r)).choice(near)]}

    def made_up(self, job, rng):
        worth = lambda t: math.log(0.5 + (3.0 if t["hero"] else 0.0) + sum(3.0 ** (h["level"] - 1) * math.exp(random.Random(h["makes"]).gauss(0, 0.35)) for h in t["houses"]))
        e = 3.0 * (worth(job["a"]) - worth(job["b"])) + rng.gauss(0, 0.9)
        r = 0 if rng.random() < 0.03 else 1 if e > 0 else -1
        looks = []
        for turn in range(1, 6):
            f = max(-1.0, min(1.0, e / 3.0))
            a, b = (max(0.0, 1.0 - turn / 5.0 * (1.0 - max(0.0, x))) for x in (f, -f))
            looks.append([round(a, 4), round(10 * a), round(b, 4), round(10 * b)])
        return {"r": r, "t": 15.0, "looks": looks, "came": [10, 10], "left": [{}, {}], "print": rng.randrange(10 ** 9), "ms": 1}


def run(args, bench_of, ruleset, say, all_):
    r = ruleset(args, args.rules)
    b = bench_of(args, r, "check")
    failed = []

    def expect(ok, what):
        say("%s  %s" % ("ok  " if ok else "FAIL", what))
        if not ok:
            failed.append(what)

    try:
        expect(len(b.game.bases) >= 2 and all(k["price"] > 0 and k["sends"] > 0 for k in b.game.kinds.values()), "%d units, %d commanders and their numbers are read from the game" % (len(b.game.bases), len(b.game.who)))
        recovers(b, expect)
        rehearsal(args, b, expect, all_, as_the_game(args, b, expect))
        reaches(args, b, bench_of, expect)
        sides(b, expect, 6 if args.quick else 60)
        again(args, b, expect, 2 if args.quick else 5)
        if not args.quick:
            # What has been played of these rules anyway will do, if there is enough of it.
            main = bench_of(args, r, look=True)
            x = main if len(main.of("units")) >= 8 else b
            alike(x, expect)
            planted(args, x, bench_of, expect, say)
    finally:
        b.close()
    if failed:
        raise LabError("%d checks failed" % len(failed))
    say("the lab is fit for use")


FIGHTS = 70  # made up for each unit there is, to find its strength again


def recovers(b, expect):
    """Strengths planted in made-up fights are found again, early and late in a run, and as surely as the fit says."""
    g, rng = b.game, b.rng("planted")
    true = model.Model(g)
    for name, i in true.index.items():
        if name[0] in ("item", "grow", "merged"):
            true.at[i] = rng.gauss(0, {"item": 0.35, "grow": 0.25, "merged": 0.1}[name[0]])
    rows = []
    for _ in range(FIGHTS * len(g.bases)):
        copper = rng.choice((12, 20, 32, 70)) * g.dear
        t = [trials.muster(b, rng, copper * rng.uniform(0.8, 1.25), lambda k, l: 1.0) for _ in range(2)]
        e = true._slopes(true.at, true.pair(*t), False) + rng.gauss(0, 0.6)
        x = math.copysign(min(1.0, math.sqrt(0.2 * abs(e))), e)
        rows.append({"a": t[0], "b": t[1], "r": 1 if e > 0 else -1, "looks": [[max(0.0, x), 1, max(0.0, -x), 1]]})
    m = model.Model(g).learn(rows)
    z, off = [], []
    for k, copper in ((k, c) for k in g.bases for c in g.stages.values()):
        (x, e), (y, _) = m.contrast([(k, 1)], g.items, copper), true.contrast([(k, 1)], g.items, copper)
        z.append((x - y) / e)
        off.append(x - y)
    spread, error = math.sqrt(sum(v * v for v in z) / len(z)), math.sqrt(sum(v * v for v in off) / len(off))
    expect(spread < 1.4 and error < 0.15, "strengths planted in %d made-up fights, early and late in a run, are found again to x%.2f, %d of %d within their 95%% interval" % (len(rows), math.exp(error), sum(abs(v) < 1.96 for v in z), len(z)))


def as_the_game(args, b, expect):
    """A fight on the copy goes as in the working copy, where that is what the copy was made of. Returns a fight."""
    rng = b.rng("as the game")
    town = lambda: trials.muster(b, rng, 14 * b.game.dear, lambda k, l: 1.0, off=0.3)
    jobs = [b.fight(town(), town()) for _ in range(2)]
    rows = b.crew.play(jobs, b.cost)
    expect(all(len(r["looks"]) >= 1 and all(len(x) == 4 for x in r["looks"]) and min(r["came"]) > 0 for r in rows), "a fight is played to its end and looked at on the way")
    if args.rules != ".":
        return rows[0]
    here = rules.Rules.__new__(rules.Rules)
    here.id, here.dir, here.meta = b.rules.id, rules.ROOT, b.rules.meta
    here.install = lambda: "res://tools/lab/worker.gd"
    tmp = tempfile.mkdtemp(prefix="lab")
    here.results = tmp
    store = pool.Store(here)
    try:
        crew = pool.Crew(args.godot, here, store, args.jobs)
        there = crew.play(jobs, b.cost)
        expect([r["print"] for r in rows] == [r["print"] for r in there], "a fight on the copy goes as in the game's own folder, to the bit")
    finally:
        store.close()
        shutil.rmtree(tmp, ignore_errors=True)
    return rows[0]


def rehearsal(args, b, expect, all_, real):
    """Every trial, the report, a change, a sweep and a comparison, gone through once with few and made-up fights, which look like the
    `real` one: whether all of it still fits the game."""
    benches, dirs = [], []

    def stage(r):
        dirs.append(tempfile.mkdtemp(prefix="lab"))
        r.results = dirs[-1]
        benches.append(Bench(args.godot, r, args.jobs, args.seed, lambda text: None, "rehearsal", crew=Stage))
        return benches[-1]

    try:
        x = stage(rules.Rules(b.rules.id))
        few = {"FIGHTS": 12, "TOWNS": 4, "PLAYERS": 6, "PAIRS": 2, "EACH": 2, "YOUNG": 2, "GENERATIONS": 1, "SEEDS": 1}
        for name, kind in all_.items():
            t = kind()
            for k, v in few.items():
                if isinstance(getattr(t, k, None), int):
                    setattr(t, k, min(v, getattr(t, k)))  # the numbers of a trial, as small as they go
            t.ready = lambda bench: True
            if name == "units":
                t.FIGHTS = max(120, 2 * len(x.game.bases))
            x.work([t], batches={"commanders": 3, "table": 3}.get(name, 1))
            if name == "units":
                known = x.model("units", whole=True)
                x.model = lambda *a, **k: known  # going through it all does not take a new one each time
        del x.model
        made = next(r for r in x.store.rows.values() if r["do"] == "fight")
        a = analysis.analyse(x, quick=True)
        text = report.write(a)
        missing = [s for s in ("## Units", "## Commanders", "## Ways to play", "## From round to round", "### How fights end", "### Habits", "### Other styles") if s not in text]
        expect(set(made) == set(real) and len(made["looks"][0]) == len(real["looks"][0]) and not missing, "all %d trials go through with made-up fights, and the report says something of each%s" % (len(all_), ": but " + ", ".join(missing) if missing else ""))
        change = {"units": {k: {"hp": "*0.5"} for k in x.game.bases[:4]}, "commanders": {w: {"hero": None} for w in x.game.who if x.game.who[w]["hero"]}, "rules": {"LEVEL_MULT": 2.0}}
        y = stage(rules.freeze(b.rules.meta["engine"], args.rules, change, "check: changes"))
        lines, _ = versus.whatif(x, y, 0.01, lambda text: None, time.time)
        swept = versus.sweep(x, [x, y], ["1", "2"], "merging", 1, lambda text: None)
        expect(len(lines) > 10 and len(swept) == 3 and len(versus.compare(a, json.loads(json.dumps(a)))) > 5, "so do a change, a sweep and a comparison")
    finally:
        for x in benches:
            x.close()
        for d in dirs:
            shutil.rmtree(d, ignore_errors=True)


def reaches(args, b, bench_of, expect):
    """A change of every sort gets through to the game, and to nothing else."""
    g = b.game
    unit, who = g.bases[-1], next(iter(g.who))
    by_tier = isinstance(g.rules["PRICE"], dict)  # else every house costs the same
    change = {"units": {unit: {"hp": "*2"}}, "houses": {unit: {"tier": g.tiers[0]}}, "commanders": {who: {"hero": None}}, "rules": {"LEVEL_MULT": g.rules["LEVEL_MULT"] * 2, "PRICE": {str(g.tiers[0]): g.rules["PRICE"][str(g.tiers[0])] + 1} if by_tier else g.rules["PRICE"] + 1}}
    n = bench_of(args, rules.freeze(b.rules.meta["engine"], args.rules, change, "check: changes"), "check")
    n.close()
    units, whos, numbers = versus.apart(g, n.game)
    dearer = {k for k in g.kinds if not by_tier or g.kinds[k]["tier"] == g.tiers[0]}
    expect(set(units) == dearer | {k for k in g.kinds if g.kinds[k]["base"] == unit} and whos == ([who] if g.who[who]["hero"] else []) and set(numbers) == {"LEVEL_MULT", "PRICE"} and n.game.kinds[unit]["stats"]["hp"] == g.kinds[unit]["stats"]["hp"] * 2,
        "a change of a unit, a house, a commander and two rules gets through to the game, and nothing else changes")


def sides(b, expect, n):
    """Equal towns come out even, and it does not matter who stands where."""
    rng = b.rng("sides")
    sizes = trials.Units.SIZES
    town = lambda i: trials.muster(b, rng, sizes[i % len(sizes)][0] * b.game.dear, lambda k, l: 1.0, off=0.3)
    towns = [town(i) for i in range(n)]
    mirror = b.crew.play([b.fight(t, t) for t in towns], b.cost)
    left = sum(model.won(r) for r in mirror)
    low, high = stats.wilson(left, n, 2.58)
    leads = [model.lead(r) for r in mirror]
    mean = sum(leads) / n
    err = math.sqrt(sum((x - mean) ** 2 for x in leads) / max(1, n - 1) / n)
    expect(low <= 0.5 <= high and (abs(mean) < 2.6 * err + 0.02), "a town against itself: the left side wins %g of %d, lead %+.3f +- %.3f" % (left, n, mean, 1.96 * err))
    if n < 20:
        return
    pairs = list(zip(towns[::2], towns[1::2]))
    there, back = b.crew.play([b.fight(x, y) for x, y in pairs], b.cost), b.crew.play([b.fight(y, x) for x, y in pairs], b.cost)
    alike_ = sum(x["r"] == -y["r"] for x, y in zip(there, back))
    expect(alike_ >= 0.8 * len(pairs), "with the sides changed over the same town wins %d of %d times" % (alike_, len(pairs)))


def again(args, b, expect, n):
    """The same seed gives the same trial, in one go or cut off and taken up again; and changed rules never see old answers."""
    old, benches = rules.HOME, []
    pages = []
    try:
        for how in ("whole", "cut"):
            tmp = tempfile.mkdtemp(prefix="lab")
            r = rules.Rules(b.rules.id)
            r.results = tmp
            benches.append(tmp)
            some = [Few()]
            if how == "whole":
                x = Bench(args.godot, r, args.jobs, args.seed, lambda t: None, "again")
                x.work(some, batches=n)
            else:
                # As if somebody had pulled the plug: half the answers of a lot are there, and one line only by half.
                x = Bench(args.godot, r, args.jobs, args.seed, lambda t: None, "again")
                x.work(some, batches=n - 1)
                jobs = []
                x.play = lambda j, until: jobs.extend(j) or x.crew.play(j[: len(j) // 2], x.cost, until) and None
                some[0].batch(x, n - 1, None)
                x.close()
                with open(os.path.join(tmp, "answers.jsonl"), "a", encoding="utf-8") as f:
                    f.write('{"key": "cut off he')
                x = Bench(args.godot, r, args.jobs, args.seed, lambda t: None, "again")
                x.work(some, batches=1)
            pages.append(([p for p in x.pages], {k: (v["print"], v["r"]) for k, v in x.store.rows.items() if v["do"] == "fight"}, x.model("units", whole=True).at))
            x.close()
        expect(pages[0][0] == pages[1][0] and pages[0][1] == pages[1][1], "a trial that was cut off and taken up again goes through the same %d fights with the same ends" % len(pages[0][1]))
        expect(pages[0][2] == pages[1][2], "and comes to the same strengths, to the last digit")
    finally:
        for tmp in benches:
            shutil.rmtree(tmp, ignore_errors=True)
    kind = b.game.bases[0]
    other = rules.freeze(b.rules.meta["engine"], args.rules, {"units": {kind: {"hp": "*1.01"}}}, "check")
    word = rules.freeze(b.rules.meta["engine"], args.rules, {"note": "nothing"})
    expect(other.id != b.rules.id and other.results != b.rules.results and word.id == b.rules.id, "one number changed is another ruleset with results of its own, no number changed the same")


def alike(x, expect):
    """The error bars are what they say: two halves of the same trial differ by as much as they claim to be unsure."""
    t = trials.Units()
    t.FIGHTS = 60
    x.work([t], batches=max(0, 8 - len(x.of("units"))))
    rows = x.rows("units", whole=True)
    z = []
    for turn in range(3):
        order = list(range(len(rows)))
        x.rng("halves", turn).shuffle(order)
        half = [model.Model(x.game).learn([rows[i] for i in order[k::2]]) for k in (0, 1)]
        for k, l in x.game.items:
            (p, e), (q, f) = (m.contrast([(k, l)], x.game.items) for m in half)
            z.append((p - q) / math.hypot(e, f))
    spread = math.sqrt(sum(v * v for v in z) / len(z))
    expect(0.6 < spread < 1.3, "two halves of %d fights differ by %.2f of what their error bars allow (1 is right, less is careful)" % (len(rows), spread))


def planted(args, b, bench_of, expect, say):  # b has been through `alike`
    """A unit made better in secret must come out as overpowered, one made worse as underpowered, and nobody else for it."""
    m = b.model("units", whole=True)
    fair = sorted((k for k in b.game.bases if b.game.kinds[k]["stats"].get("dmg", 0) > 0 and b.game.kinds[k]["stats"]["role"] != "heal"), key=lambda k: abs(m.against(k)[0]))
    up, down = fair[0], fair[1]
    by = {up: 1.8, down: 0.55}
    change = {"units": {k: rules.scaled(b.game.kinds[k]["stats"], v) for k, v in by.items()}}
    r = rules.freeze(b.rules.meta["engine"], args.rules, change, "check: planted")
    n = bench_of(args, r, "check")
    try:
        t = trials.Units({(up, 1): 5.0, (down, 1): 5.0})
        t.FIGHTS = 60
        n.work([t], batches=max(0, 12 - len(n.of("units"))))
        after = n.model("units", whole=True)
        for k, what, sign in ((up, "overpowered", 1), (down, "underpowered", -1)):
            (x, e), (y, f) = m.against(k), after.against(k)
            expect(analysis.verdict(y, f) == what, "%s was x%.2f (%s); made x%.2f as good a fighter it is x%.2f (%.2f to %.2f): %s" % (k, math.exp(x), analysis.verdict(x, e), by[k], math.exp(y), math.exp(y - 1.96 * f), math.exp(y + 1.96 * f), analysis.verdict(y, f)))
        moved = [k for k in b.game.bases if k not in (up, down) and abs(m.against(k)[0] - after.against(k)[0]) > 3.3 * math.hypot(m.against(k)[1], after.against(k)[1])]
        expect(len(moved) <= 1, "of the other %d units, %d moved for sure" % (len(b.game.bases) - 2, len(moved)))
        say("      over %d fights before and %d after" % (m.count, after.count))
    finally:
        n.close()

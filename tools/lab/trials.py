"""What the balance lab tries (docs/balance-lab.md). Each trial is an endless row of batches, and each batch hangs only on the seed, its
number and what came before it. No unit, commander or price is named here: all of it comes from the game's own data."""
import math

from bench import WHOLE, Trial, muster, put

EVEN = 4  # foes looked at for one that is about as strong: an even fight tells most
MORE = 0.15  # share of the fights that are the same town against more of itself: what more copper does, whatever it is spent on


class Units(Trial):
    """What a copper of each unit is worth: towns of random houses from the first rounds to the last, no commander, matched to be
    about even. Who is least known comes most."""
    name, share = "units", 0.26
    SIZES = ((11, 1, 0.15), (17, 2, 0.2), (24, 9, 0.2), (36, 9, 0.15), (54, 9, 0.15), (85, 9, 0.15))  # copper, how many tiers, how often
    FIGHTS = 150

    def __init__(self, focus=None, sure=0.0):
        self.focus = focus or {}  # item -> how many times as often
        self.sure = sure  # enough once everybody is known to within such a factor

    def ready(self, bench):
        return self.sure <= 1.0 or any(math.exp(1.96 * bench.model(*WHOLE).against(k)[1]) > self.sure for k in bench.game.bases)

    def batch(self, bench, n, until):
        g, rng, m = bench.game, bench.rng(self.name, n), bench.model(*WHOLE)
        errors = {c: {i: m.contrast([i], (), c * g.dear)[1] for i in g.items} for c, _, _ in self.SIZES}
        jobs = []
        for i in range(self.FIGHTS):
            size, tiers, _ = rng.choices(self.SIZES, [s[2] for s in self.SIZES])[0]
            dim = {i: max(0.1, e) ** 1.5 * self.focus.get(i, 1.0) for i, e in errors[size].items()}
            copper, tiers = size * g.dear, g.tiers[:tiers]
            a = muster(bench, rng, copper * rng.uniform(0.85, 1.15), lambda k, l: dim[(k, l)], tiers)
            if rng.random() < MORE:
                b = self.more(bench, rng, a)
                jobs.append(bench.fight(a, b) if rng.random() < 0.5 else bench.fight(b, a))
                continue
            foes = [muster(bench, rng, copper * rng.uniform(0.75, 1.3), lambda k, l: dim[(k, l)], tiers) for _ in range(EVEN)]
            jobs.append(bench.fight(a, min(foes, key=lambda b: abs(m.edge(a, b)))))
        self.told = "a unit is known to x%.2f" % math.exp(1.96 * sorted(m.against(k)[1] for k in g.bases)[len(g.bases) // 2])
        return (jobs, {}) if bench.play(jobs, until) else None

    def more(self, bench, rng, town):
        """The same town with some of its houses twice."""
        g = bench.game
        houses = [(h["makes"], h["level"], h["plot"]) for h in town["houses"]]
        free = [p for p in range(g.cols * g.rows) if p not in {p for _, _, p in houses}]
        goal, now = g.worth_of(town) * rng.uniform(1.15, 1.7), g.worth_of(town)
        while free and now < goal:
            k, l, _ = rng.choice(houses)
            houses.append((k, l, put(g, rng, free, k, 0.25)))
            now += g.copper(k, l)
        return bench.town(town["who"], houses)


class Duels(Trial):
    """Everybody against everybody, one kind on each side for the same copper and nobody next to his own: who counters whom."""
    name, share = "duels", 0.06
    FIGHTS = 120

    def pairs(self, bench):
        g, out = bench.game, []
        for level in (1, 2):
            all_ = [k for k, l in g.items if l == level]
            some = [(a, b, level) if (i + j) % 2 else (b, a, level) for i, a in enumerate(all_) for j, b in enumerate(all_) if i < j]
            bench.rng(self.name, level).shuffle(some)
            out += some
        return out

    def copper(self, bench):
        """The least that buys whole houses of every price, at least two of the dearest."""
        prices = {k["price"] for k in bench.game.kinds.values()}
        n = math.lcm(*prices)
        while n < 2 * max(prices):
            n += math.lcm(*prices)
        return n

    def army(self, bench, kind, level):
        g = bench.game
        n = round(self.copper(bench) / g.kinds[kind]["price"])
        want = g.kinds[kind]["column"]
        apart = [p for p in range(g.cols * g.rows) if sum(divmod(p, g.rows)) % 2 == want % 2]
        apart.sort(key=lambda p: (abs(p // g.rows - want), abs(p % g.rows - (g.rows - 1) / 2.0)))
        return bench.town(g.plain, [(kind, level, p) for p in apart[:n]])

    def ready(self, bench):
        return len(bench.of(self.name)) * self.FIGHTS < len(self.pairs(bench))

    def batch(self, bench, n, until):
        some = self.pairs(bench)[n * self.FIGHTS:(n + 1) * self.FIGHTS]
        jobs = [bench.fight(self.army(bench, a, l), self.army(bench, b, l)) for a, b, l in some]
        return (jobs, {}) if bench.play(jobs, until) else None


class Tiny(Duels):
    """The smallest fights there are: one house of the first tier on each side. Do they end at all?"""
    name, share = "tiny", 0.03

    def pairs(self, bench):
        g = bench.game
        some = [k for k in g.bases if g.kinds[k]["tier"] == g.tiers[0]]
        out = [(a, b, 1) if (i + j) % 2 else (b, a, 1) for i, a in enumerate(some) for j, b in enumerate(some) if i <= j]
        bench.rng(self.name).shuffle(out)
        return out

    def army(self, bench, kind, level):
        g = bench.game
        return bench.town(g.plain, [(kind, level, g.kinds[kind]["column"] * g.rows + (g.rows - 1) // 2)])


class Commanders(Trial):
    """What a commander adds in a fight, his rule and his hero apart: the same houses on both sides, one side with him, and as
    much more copper for the other as he is taken to be worth by then. Half the towns are laid out as his player would."""
    name, share = "commanders", 0.12
    SIZES = ((10, 1, 0.25), (20, 2, 0.25), (38, 9, 0.25), (72, 9, 0.25))
    FIGHTS = 120

    def ready(self, bench):
        return len(bench.of("units")) >= 4

    def batch(self, bench, n, until):
        g, rng = bench.game, bench.rng(self.name, n)
        if n == 0:
            return self.rules(bench, until)
        works = bench.of(self.name)[0]["note"]["works"]
        cases = [(w, h) for w in g.who for h in (True, False) if (g.who[w]["hero"] or not h) and (h or works[w])]
        if not cases:
            return [], {}
        m = bench.model(*WHOLE)
        unknown = [m.error(("hero", w)) * 0.35 if h else m.error(("rule", w)) for w, h in cases]
        jobs, some = [], []
        for i in range(self.FIGHTS):
            who, hero = rng.choices(cases, [max(0.03, u) for u in unknown])[0]
            copper, tiers, _ = rng.choices(self.SIZES, [s[2] for s in self.SIZES])[0]
            copper, tiers = copper * g.dear, g.tiers[:tiers]
            some.append((muster(bench, rng, copper, lambda k, l: 1.0, tiers, who=who, hero=hero, most=g.who[who]["plots"]), tiers))
        laid = settled(bench, [t for t, _ in some[::2]])
        for i, (a, tiers) in enumerate(some):
            a = laid[i // 2] if i % 2 == 0 else a
            most = g.who[a["who"]]["plots"]
            b = dict(a, who=g.plain, hero=False)
            # More houses, one at a time, for whoever is behind.
            for _ in range(g.cols * g.rows):
                e = m.edge(a, b) + rng.gauss(0, 0.6)
                side = b if e > 0 else a
                free = [p for p in range(most if side is a else g.cols * g.rows) if p not in {h["plot"] for h in side["houses"]}]
                can = [(k, l) for k, l in g.items if g.kinds[k]["tier"] in tiers]
                k, l = rng.choice(can)
                more = bench.town(side["who"], [(h["makes"], h["level"], h["plot"]) for h in side["houses"]] + ([(k, l, put(g, rng, free, k, 0.25))] if free else []), side["hero"])
                if not free or abs(m.edge(more, b) if side is a else m.edge(a, more)) >= abs(m.edge(a, b)):
                    break
                if side is a:
                    a = more
                else:
                    b = more
            jobs.append(bench.fight(a, b) if rng.random() < 0.5 else bench.fight(b, a))
        return (jobs, {}) if bench.play(jobs, until) else None

    def rules(self, bench, until):
        """Whose rule does anything in a fight at all: the same fight with and without him, houses in the first and the last column."""
        g, rng = bench.game, bench.rng(self.name, "rules")
        front = min(c["plots"] for c in g.who.values()) // g.rows - 1 # the last column everybody has
        plots = [p for p in range(g.cols * g.rows) if p // g.rows in (0, front)]
        kinds = rng.sample(g.bases, len(plots))
        foe = bench.town(g.plain, [(k, 1, p) for k, p in zip(rng.sample(g.bases, len(plots)), plots)])
        cases = [g.plain] + list(g.who)
        jobs = [bench.fight(bench.town(w, [(k, 1, p) for k, p in zip(kinds, plots)]), foe) for w in cases]
        rows = bench.play(jobs, until)
        if rows is None:
            return None
        return jobs, {"works": {w: r["print"] != rows[0]["print"] for w, r in zip(cases[1:], rows[1:])}}


ANYBODY = {"worth": {}, "order": 1.0, "column": {}}  # where a player with no views of his own puts houses (tools/lab/player.gd)


def settled(bench, towns):
    """The same towns, laid out as a player would: neighbours of a faction together, everybody about in his column."""
    return [r["town"] for r in bench.crew.play([{"do": "settle", "town": t, "plan": ANYBODY} for t in towns], bench.cost, None, keep=False)]


class Merging(Trial):
    """Three houses of a kind, or the one they merge into, the rest of the town the same and all of it laid out well: in a yard with
    room, in one with room and merged once already, where two make one of the highest level, and in a full one, where merging makes room for two houses more."""
    name, share = "merging", 0.05
    CASES = ("room", "again", "full")
    FIGHTS = 120

    def batch(self, bench, n, until):
        g, rng = bench.game, bench.rng(self.name, n)
        plots, kinds = g.cols * g.rows, []
        towns, of = [], []
        for i in range(self.FIGHTS):
            case = self.CASES[i % len(self.CASES)]
            if not kinds:
                kinds = rng.sample(g.bases, len(g.bases))
            base = kinds.pop()
            made = rng.choice(g.paths[base] or [base])  # what a merged one sends
            before, after = ((base, 1), (made, 2)) if case != "again" else ((made, 2), (made, 3))
            if case == "full":
                others = [(rng.choice(g.bases), 1) for _ in range(plots - g.merge)]
            else:
                left, others = rng.choice((0, 9, 18, 36)) * g.dear, []
                while left >= min(x["price"] for x in g.kinds.values()) and len(others) < plots - g.merge:
                    o = rng.choice([b for b in g.bases if g.copper(b, 1) <= left])
                    others.append((o, 1))
                    left -= g.copper(o, 1)
            more = [(rng.choice(g.bases), 1) for _ in range(g.merge - 1)] if case == "full" else []
            for houses in ([after] + others + more, [before] * (g.merge if case != "again" else 2) + others):
                towns.append(bench.town(g.plain, [(a, l, p) for (a, l), p in zip(houses, rng.sample(range(plots), len(houses)))]))
            of.append([case, base, rng.random() < 0.5])
        towns = settled(bench, towns)
        jobs = [bench.fight(a, b) if left else bench.fight(b, a) for a, b, (_, _, left) in zip(towns[::2], towns[1::2], of)]
        return (jobs, {"of": of}) if bench.play(jobs, until) else None


def placed(town, plots):
    """The same houses on other plots."""
    return dict(town, houses=sorted((dict(h, plot=p) for h, p in zip(town["houses"], plots)), key=lambda h: h["plot"]))


def turned(g, town):
    """The last column first and the first last: the same neighbours, but healers and guns in front."""
    last = (g.who[town["who"]]["plots"] if town["who"] in g.who else g.cols * g.rows) // g.rows - 1
    return placed(town, [(last - h["plot"] // g.rows) * g.rows + h["plot"] % g.rows for h in town["houses"]])


def apart(g, rng, town):
    """Everybody in the column he was in, but next to as few of his own as can be; None if that is no fewer."""
    kin = lambda t: sum(n for _, _, _, n, _ in g.houses(t))
    best = town
    for _ in range(150):
        plots = []
        for c in range(g.cols):
            here = [h["plot"] for h in town["houses"] if h["plot"] // g.rows == c]
            plots += [c * g.rows + r for r in rng.sample(range(g.rows), len(here))]
        t = placed(town, plots)
        if kin(t) < kin(best):
            best = t
    return best if kin(best) < kin(town) else None


class Yard(Trial):
    """What it matters where houses stand: random towns with everybody in his own column against the same with front and back
    changed over, and towns laid out for neighbours against the same without any."""
    name, share = "yard", 0.05
    CASES = ("front", "neighbours")
    FIGHTS = 120

    def batch(self, bench, n, until):
        g, rng = bench.game, bench.rng(self.name, n)
        front = lambda t: sum(g.kinds[h["makes"]]["column"] == g.cols - 1 for h in t["houses"])
        firsts, of = [], []
        for i in range(self.FIGHTS):
            case, t = self.CASES[i % len(self.CASES)], None
            while t is None or case == "front" and not 2 <= front(t) <= len(t["houses"]) - 2:
                t = muster(bench, rng, rng.choice((24, 36, 54)) * g.dear, lambda k, l: 1.0, off=0.0)
            firsts.append(t)
            of.append([case, rng.random() < 0.5])
        laid = iter(settled(bench, firsts[1::2]))
        jobs, notes = [], []
        for t, (case, left) in zip(firsts, of):
            a = t if case == "front" else next(laid)
            b = turned(g, a) if case == "front" else apart(g, rng, a)
            if b:
                jobs.append(bench.fight(a, b) if left else bench.fight(b, a))
                notes.append([case, left])
        return (jobs, {"of": notes}) if bench.play(jobs, until) else None


def varied(bench, n):
    """A set of fights with everything in it: every unit at every level and every commander, small towns and big, and towns of
    the game's own scripted player. For telling whether two versions fight alike."""
    g, rng = bench.game, bench.rng("varied")
    kinds, whos = [], []

    def deal(pile, all_, k):
        while len(pile) < k:
            some = list(all_)
            rng.shuffle(some)
            pile.extend(some)
        return [pile.pop(0) for _ in range(k)]

    script = bench.crew.play([{"do": "scripted", "round": 3 + i % 10, "seed": 1000 + i} for i in range(2 * (n // 3))], bench.cost)
    jobs = [bench.fight(a["town"], b["town"], i + 1) for i, (a, b) in enumerate(zip(script[::2], script[1::2]))]
    while len(jobs) < n:
        sides = []
        for who in deal(whos, g.who, 2):
            free, houses = list(range(g.who[who]["plots"])), []
            for k, l in deal(kinds, [(k, l) for k, l in g.items] + [(k, 3) for k in g.merged if g.levels > 2], rng.choice((4, 6, 9))):
                houses.append((k, l, put(g, rng, free, k, 0.3)))
            sides.append(bench.town(who, houses, bool(g.who[who]["hero"])))
        jobs.append(bench.fight(*sides, len(jobs) + 1))
    return jobs

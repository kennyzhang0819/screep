"""How strong a town is, as numbers fitted to fights (docs/balance-lab.md). A house is worth its copper times what a copper of its
kind is worth, and that is made of its kind, how big the armies are, its level, its neighbours, its column, and what its commander's
rule does for such a house; a hero adds copper of his own. The logit of doing better in a fight is `slope` times the logarithm of
the two towns' strengths. All of it is fitted together, so a unit is not blamed for its price, its neighbours, its company or its
commander."""
import math

import stats

SHARP = 0.5  # how much of a lead counts as having as good as won, in typical leads
LOOSE, DOUBT = 0.12, 60  # a first guess at the spread of what is left unexplained, and how many fights it counts for
SIDES = ("light", "far", "back", "front", "line")  # what a commander's rule may tell houses apart by
STAGES = (3, 6, 10)  # rounds at which units are weighed: early, in the middle of a run, and late


class Game:
    """What the lab knows of a ruleset: only what tools/lab/worker.gd found in the game's own data."""

    def __init__(self, info):
        self.info = info
        self.kinds, self.who, self.rules, self.plain = info["kinds"], info["commanders"], info["rules"], info["plain"]
        r = self.rules
        self.cols, self.rows, self.merge, self.levels, self.kin = r["COLS"], r["ROWS"], r["MERGE"], r["LEVELS"], r.get("KIN", 0.0)  # neighbours meant something until December 2026
        self.bases = [k for k in self.kinds if self.kinds[k]["base"] == k]
        # The variants a merged house may become, if the game has any; else it goes on as it was, only stronger.
        self.paths = {b: [k for k in self.kinds if self.kinds[k]["base"] == b and k != b] for b in self.bases}
        self.tiers = sorted({k["tier"] for k in self.kinds.values()})
        self.merged = [k for b in self.bases for k in (self.paths[b] or [b])] if self.levels > 1 else []
        self.items = [(b, 1) for b in self.bases] + [(k, 2) for k in self.merged]
        # Sizes of towns are written for the prices of December 2026 and go along with them.
        self.dear = sum(self.kinds[b]["price"] for b in self.bases) / len(self.bases) / (124 / 30)
        self.stages = {n: self.purse(n) for n in STAGES}

    def purse(self, n):
        """Copper that has come in by round n, the tiers paid for: about what stands in the yard."""
        income = self.rules["INCOME"]
        got = sum(income[min(i, len(income) - 1)] if isinstance(income, list) else income for i in range(n))
        return max(3.0, got - (0.7 * sum(self.rules["TIER_COST"].values()) if n > 5 else 0.0))

    def size(self, copper):
        """How big a town is, as the logarithm of its copper: nothing for a small one."""
        return math.log(max(copper, 3.0) / (30.0 * self.dear))

    def copper(self, kind, level, parts=1):
        return self.kinds[kind]["price"] * self.merge ** (level - 1) * parts

    def beside(self, plot):
        c, r = divmod(plot, self.rows)
        return [q for q, ok in ((plot - 1, r > 0), (plot + 1, r < self.rows - 1), (plot - self.rows, c > 0), (plot + self.rows, c < self.cols - 1)) if ok]

    def houses(self, town):
        """(kind, level, copper, neighbours of its faction, plot) of every house."""
        packs = {int(h["plot"]): self.kinds[h["makes"]]["pack"] for h in town["houses"]}
        return [(h["makes"], int(h["level"]), self.copper(h["makes"], int(h["level"]), int(h.get("parts", 1))), sum(packs.get(q) == packs[int(h["plot"])] for q in self.beside(int(h["plot"]))), int(h["plot"])) for h in town["houses"]]

    def lined(self, plots):
        """In how many rows and columns without a gap each plot is, for those that are in any."""
        plots, out = set(plots), {}
        for line in [[c * self.rows + r for r in range(self.rows)] for c in range(self.cols)] + [[c * self.rows + r for c in range(self.cols)] for r in range(self.rows)]:
            if plots.issuperset(line):
                out.update((p, out.get(p, 0) + 1) for p in line)
        return out

    def worth_of(self, town):
        return sum(self.copper(h["makes"], int(h["level"]), int(h.get("parts", 1))) for h in town["houses"])

    def sent(self, town):
        """How many units a town sends, about."""
        return sum(self.kinds[h["makes"]]["sends"] for h in town["houses"])


def lead(row):
    """How much better the left side did in a fight: the square of what part of its health its army had left at the end over the
    other's. One only a little stronger already has a good part left; the square goes along with how much stronger it was."""
    x = row["looks"][-1]
    return (x[0] - x[2]) * abs(x[0] - x[2])


def won(row):
    return 0.5 + 0.5 * row["r"]


class Model:
    """Parameters by name. Fit it with `learn`, ask it with `strength` and `odds`."""

    def __init__(self, game, works=None):
        """`works` says of each commander whether his rule does anything in a fight; if not, it has no strength of its own."""
        self.game = game
        works = works or {}
        rules = [w for w in game.who if works.get(w, True)]
        prior = [(("item", b), 0.0, 0.5) for b in game.bases] + [(("grow", b), 0.0, 0.3) for b in game.bases]
        # A variant may be anything; the same unit, only stronger, will hardly gain more or less than others by it.
        prior += [(("merged", k), 0.0, 0.45 if game.paths[game.kinds[k]["base"]] else 0.15) for k in game.merged]
        prior += [("level 2", 0.0, 0.7), ("level 3", 0.0, 0.7), ("near", 1.0, 0.5), ("off", 0.0, 0.3), ("grows", 0.0, 0.5), ("side", 0.0, 0.5), ("slope", 1.0, 0.7)]
        prior += [(("rule", w), 0.0, 0.4) for w in rules] + [(("when", w, s), 0.0, 0.25) for w in rules for s in SIDES]
        prior += [(("hero", w), math.log(8.0), 1.0) for w in game.who if game.who[w]["hero"]]
        self.names = [p[0] for p in prior]
        self.index = {n: i for i, n in enumerate(self.names)}
        self.mean, self.spread = [p[1] for p in prior], [p[2] for p in prior]
        self.at = list(self.mean)
        self.cov = None
        self.phi, self.count, self.unit, self.sure = LOOSE, 0, 0.5, 1.0

    # --- a town ---

    def parts(self, town, copper=None):
        """A town as the fit wants it: of every house its copper and [(parameter, how much of it)] whose sum is the logarithm of
        what a copper there is worth; and the same for the hero. `copper` is how big the armies of the fight are. It has to be the
        same for both sides, or more copper and units that grow could not be told apart."""
        g, at, out = self.game, self.index, []
        who, houses = town["who"], g.houses(town)
        size = g.size(copper or g.worth_of(town))
        rule = at.get(("rule", who), -1)
        lined = g.lined(int(h["plot"]) for h in town["houses"]) if rule >= 0 else {}
        for k, l, c, n, p in houses:
            kind, col = g.kinds[k], p // g.rows
            terms = [(at[("item", kind["base"])], 1.0), (at[("grow", kind["base"])], size)]
            if l >= 2:
                terms.append((at["level 2"], 1.0))
                if ("merged", k) in at:
                    terms.append((at[("merged", k)], 1.0))
            if l >= 3:
                terms.append((at["level 3"], float(l - 2)))
            if n:
                terms.append((at["near"], math.log(1.0 + g.kin * n)))
            if col != kind["column"]:
                terms.append((at["off"], float(abs(col - kind["column"]))))
            if rule >= 0:
                terms.append((rule, 1.0))
                for side, there in (("light", kind["stats"].get("weight") == "light"), ("far", kind["column"] < g.cols - 1), ("back", col == 0), ("front", col == g.cols - 1), ("line", lined.get(p, 0))):
                    if there:
                        terms.append((at[("when", who, side)], float(there)))
            out.append((float(c), terms))
        hero = at.get(("hero", who), -1) if town.get("hero") else -1
        return out, [(hero, 1.0), (at["grows"], size)] if hero >= 0 else None

    def pair(self, a, b):
        """The two towns of a fight as the fit wants them."""
        copper = (self.game.worth_of(a) + self.game.worth_of(b)) / 2.0
        return self.parts(a, copper), self.parts(b, copper)

    def strength(self, parts, at=None, slopes=False):
        """The logarithm of a town's strength, and with `slopes` how it hangs on each parameter."""
        at = at or self.at
        houses, hero = parts
        w = []
        for c, terms in houses:
            e = 0.0
            for i, z in terms:
                e += at[i] * z
            w.append(c * math.exp(e))
        lone = math.exp(sum(at[i] * z for i, z in hero)) if hero else 0.0
        s = sum(w) + lone + 0.5  # so that nobody at all has a logarithm
        if not slopes:
            return math.log(s)
        d = {}
        for (_, terms), x in zip(houses, w):
            x /= s
            for i, z in terms:
                d[i] = d.get(i, 0.0) + x * z
        if hero:
            for i, z in hero:
                d[i] = d.get(i, 0.0) + lone / s * z
        return math.log(s), d

    # --- fitting ---

    def _slopes(self, at, what, want):
        a, b = what
        slope, side = self.index["slope"], self.index["side"]
        k = math.exp(at[slope])
        if not want:
            return k * (self.strength(a, at) - self.strength(b, at)) + at[side]
        (sa, da), (sb, db) = self.strength(a, at, True), self.strength(b, at, True)
        d = {i: k * v for i, v in da.items()}
        for i, v in db.items():
            d[i] = d.get(i, 0.0) - k * v
        d[slope] = k * (sa - sb)
        d[side] = 1.0
        return k * (sa - sb) + at[side], d

    def trust(self, other, but=()):
        """Starts from what another model knows, all but some parameters."""
        for n, i in self.index.items():
            if n in other.index and n not in but:
                self.at[i] = self.mean[i] = other.value(n)
                self.spread[i] = max(0.01, other.error(n))
        self.phi, self.unit = other.phi, other.unit

    def learn(self, rows, by="lead", settle=True):
        """Fits everything to fights. `by` is what counts as doing better: the lead over the fight (says far more), or only who won.
        Without `settle` the spread of units and the size of a lead stay as they are, for a fit that goes on from another."""
        rows = [r for r in rows if r["a"]["houses"] or r["b"]["houses"]]
        if len(rows) < 12:
            return self
        if settle:
            leads = sorted(abs(lead(r)) for r in rows)
            self.unit = max(0.05, leads[len(leads) // 2])
        ys = [stats.logistic(SHARP * lead(r) / self.unit) if by == "lead" else won(r) for r in rows]
        what = [self.pair(r["a"], r["b"]) for r in rows]
        # Of units it is found out, too, how far they differ at all: how much of a surprise one that stands out is.
        groups = [([self.index[(what, b)] for b in self.game.bases], *limits) for what, *limits in (("item", 0.5, 0.15, 1.0), ("grow", 0.3, 0.1, 0.6))]
        for turn in range(6):
            data = [(y, 1.0 / self.phi, x) for y, x in zip(ys, what)]
            self.at, self.cov, _ = stats.fit(data, len(self.names), self._slopes, self.at, self.mean, self.spread, 12 if turn == 0 else 3)
            # The spread of what is left unexplained sets how sure the fit may be.
            known = sum(1.0 - self.cov[i][i] / self.spread[i] ** 2 for i in range(len(self.names)))
            left = 0.0
            for y, x in zip(ys, what):
                p = min(max(stats.logistic(self._slopes(self.at, x, False)), 0.01), 0.99)
                left += (y - p) ** 2 / (p * (1.0 - p))
            was, self.phi = self.phi, (left + DOUBT * LOOSE) / (max(0.0, len(rows) - known) + DOUBT)
            if not settle:
                break
            moved = 0.0
            for some, guess, least, most in groups:
                far = sum(self.at[i] ** 2 + self.cov[i][i] for i in some)
                wide = min(most, max(least, math.sqrt((far + guess ** 2 * 15) / (len(some) + 15))))
                moved = max(moved, abs(wide - self.spread[some[0]]))
                for i in some:
                    self.spread[i] = wide
            if abs(self.phi - was) < 0.05 * was and moved < 0.02:
                break
        self.count = len(rows)
        # How much a logit of the lead is in odds of winning.
        got = [(won(r), 1.0, self._slopes(self.at, x, False)) for r, x in zip(rows, what)]
        k = stats.fit(got, 1, lambda p, e, want: (p[0] * e, {0: e}) if want else p[0] * e, [1.0], [1.0], [1.0])[0][0]
        self.sure = max(0.2, k)
        return self

    def edge(self, a, b):
        """The logit of the left side winning, sides being fair."""
        a, b = self.pair(a, b)
        return self.sure * math.exp(self.at[self.index["slope"]]) * (self.strength(a) - self.strength(b))

    def value(self, name):
        return self.at[self.index[name]] if name in self.index else 0.0

    def error(self, name):
        i = self.index.get(name, -1)
        return math.sqrt(max(0.0, self.cov[i][i])) if self.cov and i >= 0 else self.spread[i] if i >= 0 else 0.0

    # --- a unit ---

    def terms(self, kind, level, copper=None):
        """The logarithm of what a copper of a kind is worth in a town of so much copper, else in the middle of a run, as
        {parameter: how much of it}."""
        g = self.game
        t = {self.index[("item", g.kinds[kind]["base"])]: 1.0, self.index[("grow", g.kinds[kind]["base"])]: g.size(copper or g.stages[STAGES[1]])}
        if level >= 2:
            t.update({self.index["level 2"]: 1.0, self.index[("merged", kind)]: 1.0})
        if level >= 3:
            t[self.index["level 3"]] = level - 2.0
        return t

    def worth(self, kind, level=1, copper=None):
        return sum(self.at[i] * z for i, z in self.terms(kind, level, copper).items())

    def like(self, kind, level=1, copper=None):
        """Whom a unit is held against: those of its tier and level, but for the best and the worst of them, or one that is far
        off would make all others look wrong."""
        g = self.game
        some = sorted(((k, l) for k, l in g.items if l == level and g.kinds[k]["tier"] == g.kinds[kind]["tier"]), key=lambda i: self.worth(*i, copper))
        return some[1:-1] if len(some) >= 5 else some

    def against(self, kind, level=1, copper=None):
        """What a copper of a unit is worth over its like: the logarithm, and how sure it is."""
        return self.contrast([(kind, level)], self.like(kind, level, copper), copper)

    def growth(self, kind):
        """How much more a unit is worth over its like each time the armies double: the logarithm, and how sure it is."""
        some = [k for k, _ in self.like(kind)]
        c = {self.index[("grow", kind)]: math.log(2.0)}
        for k in some:
            c[self.index[("grow", k)]] = c.get(self.index[("grow", k)], 0.0) - math.log(2.0) / len(some)
        return self.sum_of(c)

    def contrast(self, plus, minus=(), copper=None):
        """How far the mean of some units' worth is from the mean of others', and how sure that is; units are (kind, level)."""
        c = {}
        for some, sign in ((plus, 1.0), (minus, -1.0)):
            for k, l in some:
                for i, z in self.terms(k, l, copper).items():
                    c[i] = c.get(i, 0.0) + sign * z / len(some)
        return self.sum_of(c)

    def sum_of(self, c):
        """A sum of parameters, given as {parameter: how much of it}, and how sure it is."""
        far = sum(a * self.at[i] for i, a in c.items())
        if not self.cov:
            return far, math.sqrt(sum((a * self.spread[i]) ** 2 for i, a in c.items()))
        return far, math.sqrt(max(sum(a * b * self.cov[i][j] for i, a in c.items() for j, b in c.items()), 1e-9))

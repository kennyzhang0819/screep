"""The bench of the balance lab: one ruleset, its answers so far, the crew that plays, and a journal of what has been tried. Trials
take turns by what their fights are likely to cost, not by the clock, so the same ruleset and seed always go through the same
fights in the same order, whenever they are cut off and taken up again."""
import json, os, random, time

import model, pool
from rules import digest


# The trials of whole towns: what the strengths go by.
WHOLE = ("units", "commanders", "merging", "yard", "meta", "table", "equals", "swaps", "runs", "rivals", "rematch", "health", "economy", "styles")


class Bench:
    def __init__(self, godot, rules, size, seed=1, say=print, name="main", look=False, crew=pool.Crew):
        """With `look` nothing is added: for reports, also while a run is going on."""
        self.rules, self.seed, self.say = rules, seed, say
        self.store = pool.Store(rules, look)
        self.crew = crew(godot, rules, self.store, size, say)
        self.game = model.Game(self.crew.play([{"do": "info"}])[0])
        # Another way to look at fights or to play runs begins a journal of its own; what has not changed is still in the store.
        self.path = os.path.join(rules.results, "journal-%s-%d-%s.jsonl" % (name, seed, digest(self.crew.stamps["fight"], self.crew.stamps["run"])[:6]))
        self.pages = []  # every batch done: {trial, n, jobs, cost, note}
        for page in pool.whole_lines(self.path, look):
            if any(k not in self.store.rows for k in page["jobs"]):
                if look:
                    break
                say("some answers are gone: going back to before %s, batch %d" % (page["trial"], page["n"] + 1))
                with open(self.path, "w", encoding="utf-8", newline="\n") as f:
                    f.write("".join(json.dumps(p, separators=(",", ":")) + "\n" for p in self.pages))
                break
            self.pages.append(page)
        self._models = {}

    def close(self):
        self.store.close()

    def rng(self, *what):
        return random.Random("/".join(str(x) for x in (self.seed,) + what))

    def of(self, trial):
        return [p for p in self.pages if p["trial"] == trial]

    def recent(self, trial):
        """The batches of a trial since the search had come two thirds of its way: what players did who did not know better yet
        says little about the game."""
        gone, out, all_ = 0, [], len(self.of("meta"))
        for p in self.pages:
            gone += p["trial"] == "meta"
            if p["trial"] == trial and 3 * gone >= 2 * all_:
                out.append(p)
        return out

    def last(self, trial):
        """What the last batch of a trial left behind, or {}."""
        got = self.of(trial)
        return got[-1]["note"] if got else {}

    def rows(self, *trials, whole=False, recent=False):
        """The fights of some trials, oldest first: all of them with `whole`, those of late in the search with `recent`, else up to
        where strengths were last worked out."""
        out = []
        for t in trials:
            pages = self.recent(t) if recent else self.of(t)
            for p in pages if whole or recent else pages[:settled(len(pages))]:
                out += [self.store.rows[k] for k in p["jobs"]]
        return out

    def model(self, *trials, by="lead", whole=False):
        """The strengths as the fights of some trials have them. They are always worked out from scratch: a fit that began from
        an older one would hang on when that was made."""
        rows = self.rows(*trials, whole=whole)
        key = (trials, by, len(rows))
        if key not in self._models:
            self._models = {k: v for k, v in self._models.items() if k[:2] != key[:2]}
            works = self.of("commanders")[0]["note"]["works"] if self.of("commanders") else None
            self._models[key] = model.Model(self.game, works).learn(rows, by)
        return self._models[key]

    def cost(self, job):
        """Seconds a job is likely to take, a fight by how many units it has. Only their proportion counts."""
        if job["do"] == "fight":
            return 0.1 + 0.015 * (self.game.sent(job["a"]) + self.game.sent(job["b"]))
        return 0.0014 * max(job.get("rounds", [1]))

    def fight(self, a, b, seed=1):
        return {"do": "fight", "a": a, "b": b, "seed": seed}

    def town(self, who, houses, hero=False):
        """A town as sim/rounds.gd would hand it out. houses are (kind, level, plot)."""
        return {"v": self.game.info["version"], "id": "lab", "run": 0, "round": 1, "wins": 0, "losses": 0, "who": who, "hero": bool(hero),
                "houses": [{"plot": p, "kind": self.game.kinds[k]["base"], "makes": k, "level": l} for k, l, p in sorted(houses, key=lambda h: h[2])]}

    # --- going through the trials ---

    def work(self, trials, until=None, batches=None):
        """Runs the trials in turn until a time or for so many batches. Returns whether anything is left to do."""
        done = 0
        while (until is None or time.time() < until) and (batches is None or done < batches):
            open_ = [t for t in trials if t.ready(self)]
            if not open_:
                return False
            spent = {t.name: sum(p["cost"] for p in self.of(t.name)) for t in open_}
            t = min(open_, key=lambda t: spent[t.name] / t.share)
            n = len(self.of(t.name))
            began = time.time()
            got = t.batch(self, n, until)
            if got is None:
                return True
            jobs, note = got
            page = {"trial": t.name, "n": n, "jobs": [self.crew.key(j) for j in jobs], "cost": round(sum(self.cost(j) for j in jobs) + t.extra, 1), "note": note}
            with open(self.path, "a", encoding="utf-8", newline="\n") as f:
                f.write(json.dumps(page, separators=(",", ":")) + "\n")
            self.pages.append(page)
            done += 1
            self.say("%s %-10s batch %d: %d fights in %.0f s%s" % (time.strftime("%H:%M:%S"), t.name, n + 1, len(jobs), time.time() - began, "  " + t.told if t.told else ""))
        return True

    def play(self, jobs, until):
        return self.crew.play(jobs, self.cost, until)


def settled(n):
    """How many batches the strengths go by when there are n: working them out takes time, and more fights change them less and less."""
    return n if n < 8 else n - n % 4 if n < 40 else n - n % 10 if n < 200 else n - n % 50


class Trial:
    """One question put to the game. `batch` plays the n-th lot of fights and returns (jobs, note), or None when time ran out;
    all it may go by is the bench, n and what earlier batches left."""
    name, share, extra, told = "", 1.0, 0.0, ""

    def ready(self, bench):
        return True

    def batch(self, bench, n, until):
        raise NotImplementedError


def muster(bench, rng, copper, weight, tiers=None, off=0.25, who=None, hero=False, most=None):
    """A town of random houses for about so much copper. weight(item) says how likely each is; `off` is the share that stands in
    another column than its own."""
    g = bench.game
    who = who or g.plain
    plots = most or (g.who[who]["plots"] if who in g.who else g.cols * g.rows)
    free = list(range(plots))
    left, out = copper, []
    pool_ = [(k, l, g.copper(k, l), weight(k, l)) for k, l in g.items if tiers is None or g.kinds[k]["tier"] in tiers]
    if copper >= 45 * g.dear:
        pool_ += [(k, 3, g.copper(k, 3), weight(k, 2) * 0.12) for k, l in g.items if l == 2 and g.levels >= 3]
    while free:
        can = [x for x in pool_ if x[2] <= left and x[3] > 0]
        if not can:
            break
        k, l, c, _ = rng.choices(can, [x[3] for x in can])[0]
        out.append((k, l, put(g, rng, free, k, off)))
        left -= c
    return bench.town(who, out, hero)


def put(game, rng, free, kind, off):
    """Takes a free plot for a kind: in its own column, or the nearest there is; now and then anywhere."""
    if rng.random() < off:
        return free.pop(rng.randrange(len(free)))
    want = game.kinds[kind]["column"]
    near = min(abs(p // game.rows - want) for p in free)
    spot = rng.choice([p for p in free if abs(p // game.rows - want) == near])
    free.remove(spot)
    return spot

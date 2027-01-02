"""How hard the zombie run is (docs/zombie-run.md): whole runs of the lab's players against the acts of data/rounds/zombies.json, the first there is for each place, with what
share of them is won, where they end, how each army does the first time it is met, and all of it by hero.

    python3 tools/lab/zombies.py [--runs 24] [--seed 1] [--ideas FILE.belief.json] [--learn 6] [--draft]

Three players go shopping: one who merges (`pair` 0.8), the same one who spreads instead (-0.3), and one who buys whatever he fancies. The first
two have learned from fights of towns, as those of towns.py do; what they know is kept beside the results and used again with --ideas. None of
them looks at the army that waits. --draft plays by a port that has not been held against the scripts yet, for trying armies out."""
import argparse, collections, json, os, random, re, statistics, time

import balance, fast, rules
from balance import lord

HOME = os.path.join(rules.HOME, "zombies")
ZOMBIES = "data/rounds/zombies.json"
TURNS, LIVES, STAGES = list(range(1, 19)), 3, 15  # fifteen to win and at most two lost on the way, and one to spare
VERSION = int(re.search(r"^const VERSION := (\d+)", open(os.path.join(rules.ROOT, "sim", "rounds_defs.gd"), encoding="utf-8").read(), re.M)[1])
PLACES = ("back", "middle", "front")
WAYS = {"merges": {"pair": 0.8, "swap": 0.5, "scouts": 0}, "spreads": {"pair": -0.3, "swap": 0.5, "scouts": 0}, "at random": None}


def army(b, all_, stage, i):
    """army() of sim/zombies.gd."""
    houses = []
    for c, place in enumerate(PLACES):
        for r, what in enumerate(all_[stage - 1][i].get(place, [])):
            if what.split():
                kind, n, level = (what.split() + ["1"])[:3]
                houses.append({"plot": c * b.rows + r, "kind": kind, "makes": kind, "level": int(level), "n": int(n)})
    return {"v": VERSION, "id": "zombies-%d-%d" % (stage, i), "run": 0, "who": "zombies", "round": stage, "wins": stage - 1, "losses": 0, "tier": 5, "hero": False, "houses": houses}


def played(acts, lands):
    """The rounds of a run through these lands with their own enemies, drawn or not, or without any the first of each act as the game has it."""
    if lands:
        return [r for l in lands.split(",") for a in acts if a["id"] == l for r in a["rounds"]]
    by, out = {x["id"]: x for x in acts}, []
    for place in range(1, 4):
        a = next(x for x in acts if x["place"] == place and not x.get("parked"))
        if "until" in a:
            out += [by[r]["until"][i] if isinstance(r, str) else r for i, r in enumerate(a["until"])]
        else:
            out += a["rounds"]
    return out


def anyhow(plan, rng):
    """Somebody who buys what he fancies, one of a kind as soon as another, and does not reroll for it."""
    fancy = lambda: {k: round(rng.uniform(0.2, 2.0), 3) for k in plan["worth"]}
    return dict(plan, worth=fancy(), later=[], scouts=0, rolls=0, bar=0.0, wait=0.0, pair=0.0, swap=0.0, order=0.0)


class Player:
    def __init__(self, plan, seed, picks):
        self.plan, self.seed, self.picks = plan, seed, picks
        self.wins = self.losses = 0
        self.log = []
        self.beaten = []  # the army of each turn so far, {} where he lost: a thief steals from those

    def over(self):
        return self.losses >= LIVES or self.wins >= STAGES


def shop(b, players, turn):
    """Their towns. What a player finds in his shop has nothing to do with his fights, so all of them come first, but for a thief, who starts over each turn with what he has beaten by then."""
    thief = lambda p: "steals" in b.who[p.plan["who"]]
    some = [p for p in players if thief(p) or turn == 1]
    for p, row in zip(some, b.play([{"do": "run", "plan": p.plan, "seed": p.seed, "rounds": [turn] if thief(p) else TURNS, "foes": p.beaten} for p in some]) if some else []):
        p.towns = [None] * (turn - 1) * thief(p) + [x["town"] for x in row["towns"]]


def play(b, players, all_):
    """Whole runs."""
    for turn in TURNS:
        on = [p for p in players if not p.over()]
        if not on:
            break
        shop(b, on, turn)
        foes = [army(b, all_, p.wins + 1, p.picks[p.wins]) for p in on]
        rows = b.play([{"do": "fight", "a": p.towns[turn - 1], "b": foe, "seed": 1} for p, foe in zip(on, foes)])
        for p, foe, r in zip(on, foes, rows):
            p.log.append((p.wins + 1, p.picks[p.wins], r["r"], r["t"], r["looks"][-1]))
            p.beaten.append(foe if r["r"] > 0 else {})
            p.wins, p.losses = p.wins + (r["r"] > 0), p.losses + (r["r"] <= 0)
    return players


def percent(rows):
    rows = list(rows)
    return "%3.0f" % (100 * statistics.fmean(rows)) if rows else "  -"


def paper(done, all_):
    L = []
    for way, players in done.items():
        L += ["**%s**: %s%% of %d runs won, %.1f of fifteen armies beaten" % (way, percent(p.wins >= STAGES for p in players), len(players), statistics.fmean(p.wins for p in players)), ""]
    first = lambda players, s, i=None: [r > 0 for p in players for k, (stage, at, r, _, _) in enumerate(p.log) if stage == s and (i is None or at == i) and (k == 0 or p.log[k - 1][0] != s)]
    again = lambda players, s: [r > 0 for p in players for k, (stage, _, r, _, _) in enumerate(p.log) if stage == s and k and p.log[k - 1][0] == s]
    ends = lambda players, s: percent(p.losses >= LIVES and p.wins == s - 1 for p in players)
    L += ["| Round | %s |" % " | ".join("%s: won at first | again | runs that end here" % w for w in done), "|---" * (1 + 3 * len(done)) + "|"]
    for s in range(1, STAGES + 1):
        L.append("| %d | %s |" % (s, " | ".join("%s | %s | %s" % (percent(first(p, s)), percent(again(p, s)), ends(p, s)) for p in done.values())))
    good = next(iter(done.values()))
    heroes = sorted({lord(p.plan["who"]) for p in good})
    L += ["", "First time an army is met, %s:" % next(iter(done)), "", "| Army | Won | of | Seconds |", "|---|---|---|---|"]
    for s in range(1, STAGES + 1):
        for i, a in enumerate(all_[s - 1]):
            won = first(good, s, i)
            L.append("| %d %s | %s | %d | %.0f |" % (s, a["name"], percent(won), len(won), statistics.fmean([t for p in good for stage, at, _, t, _ in p.log if (stage, at) == (s, i)] or [0])))
    L += ["", "| Hero | %s | %s |" % (" | ".join("runs won, " + w for w in done), " | ".join(map(str, range(1, STAGES + 1)))), "|---" * (1 + len(done) + STAGES) + "|"]
    for h in heroes:
        his = lambda way: [p for p in done[way] if lord(p.plan["who"]) == h]
        L.append("| %s | %s | %s |" % (h, " | ".join(percent(p.wins >= STAGES for p in his(w)) for w in done), " | ".join(percent(first(his(next(iter(done))), s)) for s in range(1, STAGES + 1))))
    return L


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--runs", type=int, default=24, help="of every hero, for every way to play")
    p.add_argument("--seed", type=int, default=1)
    p.add_argument("--jobs", type=int, default=os.cpu_count() or 2)
    p.add_argument("--learn", type=int, default=6, help="lessons, where nothing is known yet")
    p.add_argument("--ideas")
    p.add_argument("--only", help="heroes, with commas")
    p.add_argument("--lands", help="three of them with commas: with their own enemies, drawn or not")
    p.add_argument("--draft", action="store_true")
    a = p.parse_args()
    began = time.time()
    r = rules.freeze(".", ".")
    why = "" if a.draft else fast.why_not(r.dir) or fast.why_no_shop(r.dir)
    if why:
        raise SystemExit("%s: run tools/rust/check.py first, or take --draft" % why)
    homes = {w: e.get("pack") for w, e in json.load(open(os.path.join(r.dir, rules.FILES["commanders"]), encoding="utf-8")).items()}
    os.makedirs(HOME, exist_ok=True)
    b = balance.Bench(balance.mixed(r.dir), a.jobs, os.path.join(HOME, "tmp-%d" % os.getpid()))
    all_ = json.load(open(os.path.join(r.dir, ZOMBIES), encoding="utf-8"))["acts"]
    all_ = played(all_, a.lands)
    say = lambda t: print(time.strftime("%H:%M:%S"), t, flush=True)
    pl = balance.Players(b, a.seed, say, json.load(open(a.ideas, encoding="utf-8")) if a.ideas else None)
    if not a.ideas:
        for i in range(a.learn):
            say("lesson %d" % (i + 1))
            pl.turn(3)
        with open(os.path.join(HOME, "%d.belief.json" % a.seed), "w", encoding="utf-8") as f:
            json.dump(pl.belief(), f)
    rng = random.Random("%d zombies" % a.seed)
    some = [w for w in b.who if homes.get(lord(w)) == b.pack(w) and (not a.only or lord(w) in a.only.split(","))]
    plans = [balance.drawn(b, w, pl.units, pl.habits, pl.rng, pl.nrng, 0.6) for w in some for _ in range(max(1, a.runs // 2))]
    runs = [(q, rng.randrange(1, 10 ** 6), [rng.randrange(len(s)) for s in all_]) for q in plans for _ in range(2)]
    done = {}
    for way, habit in WAYS.items():
        say(way)
        done[way] = play(b, [Player(anyhow(q, rng) if habit is None else dict(q, **habit), seed, picks) for q, seed, picks in runs], all_)
    print("\n" + "\n".join(paper(done, all_)))
    print("\n%d fights, %.0f s" % (b.fights, time.time() - began))


if __name__ == "__main__":
    main()

"""What the fights of the balance lab say (docs/balance-lab.md): one plain dictionary, for people (report.py) and machines alike."""
import math

import model, stats
from bench import WHOLE
from meta import Economy, rounds_of, styles
from rules import scaled
from trials import Duels

Z = 1.96
SURE = 0.95
FAR, SOME = 1.25, 1.1  # times the average of its like from which a unit is out of line, and from which it is worth a look


def analyse(bench, quick=False):
    g = bench.game
    out = {"ruleset": bench.rules.id, "label": bench.rules.meta.get("label", ""), "commit": bench.rules.meta.get("commit", ""), "change": bench.rules.meta.get("change"),
           "engine": bench.rules.meta.get("engine"), "seed": bench.seed, "merge": g.merge, "fights": {t: sum(len(p["jobs"]) for p in bench.of(t)) for t in dict.fromkeys(p["trial"] for p in bench.pages)}}
    small = bench.rows("units", whole=True)
    if len(small) < 60:
        return out
    m = bench.model(*WHOLE, whole=True)
    out["stages"] = {str(n): c for n, c in g.stages.items()}
    out["model"] = fitted(bench, m, small, quick)
    out["units"] = units(bench, m, quick)
    out["tiers"] = tiers(g, m)
    out["variants"] = variants(g, m)
    if bench.of("duels"):
        out["duels"] = duels(bench, m)
    if len(bench.of("commanders")) > 1:
        out["commanders"] = commanders(bench)
    if bench.of("meta"):
        out["meta"] = metas(bench)
    if bench.of("swaps"):
        out["swaps"] = swaps(bench, m, out["units"])
    if bench.recent("equals"):
        out["equals"] = equals(bench)
    if bench.of("merging"):
        out["merging"] = two_ways(bench, "merging")
    if bench.of("yard"):
        out["yard"] = two_ways(bench, "yard")
    if bench.recent("runs") or bench.recent("rivals"):
        out["between"] = between(bench)
    if bench.of("tiny"):
        rows = bench.rows("tiny", whole=True)
        out["tiny"] = dict(endings(rows), slow=[[r[s]["houses"][0]["makes"] for s in "ab"] for r in rows if ended(r) != "wiped"])
    out["health"] = health(bench)
    if bench.recent("economy"):
        out["economy"] = economy(bench)
    if bench.recent("styles"):
        out["styles"] = ways(bench)
    out["choices"] = choices(bench, out)
    return out


def interval(x, e):
    return {"is": round(math.exp(x), 3), "low": round(math.exp(x - Z * e), 3), "high": round(math.exp(x + Z * e), 3)}


def verdict(x, e):
    over, under = (lambda f: stats.normal_cdf((x - math.log(f)) / e)), (lambda f: stats.normal_cdf((-math.log(f) - x) / e))
    if over(FAR) > SURE:
        return "overpowered"
    if under(FAR) > SURE:
        return "underpowered"
    if over(SOME) > SURE:
        return "strong"
    if under(SOME) > SURE:
        return "weak"
    return "fair" if x - Z * e > -math.log(FAR) and x + Z * e < math.log(FAR) else "unclear"


# --- units ---

def fitted(bench, m, rows, quick):
    g = bench.game
    copper = [(g.worth_of(r["a"]) - g.worth_of(r["b"]), r["r"]) for r in rows]
    even = [(c, r) for c, r in copper if c and r]
    out = {"slope": round(math.exp(m.value("slope")), 2), "neighbours": {str(n): interval(m.value("near") * math.log(1.0 + n * g.kin), m.error("near") * math.log(1.0 + n * g.kin)) for n in (1, 2, 3)}, "column": [round(m.value("off"), 3), round(m.error("off"), 3)],
           "unexplained": round(m.phi, 3), "copper_tells": round(sum((c > 0) == (r > 0) for c, r in even) / max(1, len(even)), 3)}
    if not quick:
        # Forecasts of fights the model has not seen.
        order = list(range(len(rows)))
        bench.rng("folds").shuffle(order)
        right = n = 0
        for f in range(4):
            held = set(order[f::4])
            k = model.Model(g).learn([r for i, r in enumerate(rows) if i not in held])
            for i in held:
                if rows[i]["r"]:
                    n += 1
                    right += (k.edge(rows[i]["a"], rows[i]["b"]) > 0) == (rows[i]["r"] > 0)
        out["model_tells"] = round(right / max(1, n), 3)
    return out


def units(bench, m, quick):
    g = bench.game
    seen = {}
    for r in bench.rows(*WHOLE, whole=True):
        for t in (r["a"], r["b"]):
            for k, l, _, _, _ in g.houses(t):
                seen[(k, min(l, 2))] = seen.get((k, min(l, 2)), 0) + 1
    by_win = bench.model(*WHOLE, by="won", whole=True) if not quick else None
    out = []
    for k, l in g.items:
        x, e = m.against(k, l)
        by = {n: m.against(k, l, c) for n, c in g.stages.items()}
        u = {"kind": k, "name": g.kinds[k]["stats"].get("name", k), "level": l, "base": g.kinds[k]["base"], "tier": g.kinds[k]["tier"], "copper": g.copper(k, l), "seen": seen.get((k, l), 0),
             "against_its_like": interval(x, e), "by_round": {str(n): dict(interval(*v), verdict=verdict(*v)) for n, v in by.items()}, "against_all": interval(*m.contrast([(k, l)], g.items)), "verdict": verdict(x, e), "sigma": round(x / e, 1)}
        if l == 1:
            y, f = m.growth(k)
            u["doubling"] = dict(interval(y, f), sigma=round(y / f, 1))
        if l == 2 and k == g.kinds[k]["base"]:
            # The same unit, only stronger: what is new is whether merging does more for it than for others.
            u["by_merging"] = interval(m.value(("merged", k)), m.error(("merged", k)))
        if u["verdict"] in ("overpowered", "underpowered") and "by_merging" not in u:
            # A first guess at what would put it right: all it fights with, by one over what it is worth.
            u["to_try"] = {"units": {k: scaled(g.kinds[k]["stats"], max(0.4, min(2.2, math.exp(-x))))}}
        if by_win:
            wx, we = by_win.against(k, l)
            u["by_wins_only"] = interval(wx, we)
            u["wins_disagree"] = round((wx - x) / math.sqrt(we * we), 1)
        out.append(u)
    return sorted(out, key=lambda u: -u["against_its_like"]["is"])


def swaps(bench, m, told):
    """Whether units are worth in good players' towns what small ones say: how the strengths found there forecast these fights, and
    what each unit comes to by these alone."""
    rows = bench.rows("swaps", whole=True)
    known = bench.model("units", "commanders", whole=True)  # which have seen none of these towns
    seen = [(known.edge(r["a"], r["b"]), model.won(r)) for p in bench.of("swaps") for r, of in zip((bench.store.rows[k] for k in p["jobs"]), p["note"]["of"]) if of[2] is True]
    at, cov, _ = stats.fit([(w, 1.0, e) for e, w in seen], 1, lambda p, e, want: (p[0] * e, {0: e}) if want else p[0] * e, [1.0], [1.0], [1.0])
    clear = [(e, w) for e, w in seen if w != 0.5]
    here = model.Model(bench.game, {w: False for w in bench.game.who})
    here.trust(known, [(what, b) for what in ("item", "grow") for b in bench.game.bases] + [("merged", k) for k in bench.game.merged])
    here.learn(rows)
    out = {"fights": len(rows), "blind": len(seen), "holds": [round(at[0], 2), round(math.sqrt(cov[0][0]), 2)], "told": [sum((e > 0) == (w > 0.5) for e, w in clear), len(clear)], "units": {}}
    for u in told:
        if u["level"] == 1:
            (x, e), (y, f) = m.against(u["kind"], 1), here.against(u["kind"], 1)
            u["in_good_towns"] = interval(y, f)
            out["units"][u["kind"]] = dict(interval(y, f), apart=round((y - x) / math.hypot(e, f), 1))
    return out


def tiers(g, m):
    """What a copper is worth in the houses of each tier and level, against the first, the best and the worst of each left out."""
    out = []
    of = lambda t, l: m.like(next(k for k, x in g.items if x == l and g.kinds[k]["tier"] == t), l)
    first = of(g.tiers[0], 1)
    for l in (1, 2):
        for t in g.tiers:
            some = of(t, l) if any(x == l and g.kinds[k]["tier"] == t for k, x in g.items) else []
            if some:
                x, e = m.contrast(some, first) if some != first else (0.0, 0.0)
                out.append(dict(interval(x, e), tier=t, level=l))
    if g.levels > 1:
        out.append(dict(interval(m.value("level 2"), m.error("level 2")), tier=0, level=2, note="merged once, against as bought"))
    if g.levels > 2:
        out.append(dict(interval(m.value("level 3"), m.error("level 3")), tier=0, level=3, note="merged twice, against once"))
    return out


def variants(g, m):
    out = []
    for b in g.bases:
        if len(g.paths[b]) == 2:
            a, c = sorted(g.paths[b], key=lambda k: -m.worth(k, 2))
            x, e = m.contrast([(a, 2)], [(c, 2)])
            out.append(dict(interval(x, e), base=b, better=a, other=c, sigma=round(x / e, 1)))
    return sorted(out, key=lambda v: -v["is"])


def duels(bench, m):
    g, out = bench.game, {}
    unit = m.unit
    for level in (1, 2):
        lead, wins, n = {}, {}, {}
        for r in bench.rows("duels", whole=True):
            a, b = r["a"]["houses"][0], r["b"]["houses"][0]
            if a["level"] != level:
                continue
            x = max(-3.0, min(3.0, model.lead(r) / unit))
            for me, foe, s, won in ((a["makes"], b["makes"], x, model.won(r)), (b["makes"], a["makes"], -x, 1.0 - model.won(r))):
                lead.setdefault(me, {})[foe] = round(s, 2)
                wins[me] = wins.get(me, 0.0) + won
                n[me] = n.get(me, 0) + 1
        out["level_%d" % level] = {k: {"won": wins[k], "of": n[k], "worst": sorted(lead[k], key=lead[k].get)[:3], "best": sorted(lead[k], key=lead[k].get)[-3:][::-1], "lead": lead[k]} for k in sorted(wins, key=lambda k: -wins[k] / n[k])}
    # How much of who counters whom is left in a fight of mixed towns.
    base = {(a, b): x for a, v in out["level_1"].items() for b, x in v["lead"].items()}
    k = math.exp(m.value("slope"))
    copper = Duels().copper(bench)
    rest = {(a, b): max(-4.0, min(4.0, model.SHARP * x)) - k * (m.worth(a, 1, copper) - m.worth(b, 1, copper)) for (a, b), x in base.items()}
    rows = []
    for r in bench.rows("units", whole=True):
        ha, hb = ([(g.kinds[x[0]]["base"], x[2]) for x in g.houses(r[s])] for s in "ab")
        ca, cb = sum(c for _, c in ha), sum(c for _, c in hb)
        if ca and cb:
            rows.append((model.won(r), 1.0, (m.edge(r["a"], r["b"]), sum(x * y / ca / cb * rest.get((a, b), 0.0) for a, x in ha for b, y in hb))))
    at, cov, _ = stats.fit(rows, 2, lambda p, x, want: (p[0] * x[0] + p[1] * x[1], {0: x[0], 1: x[1]}) if want else p[0] * x[0] + p[1] * x[1], [1.0, 0.0], [1.0, 0.0], [0.5, 1.0])
    out["counters_in_mixed_towns"] = [round(at[1], 3), round(math.sqrt(cov[1][1]), 3)]
    return out


# --- commanders ---

def in_his_towns(m, who, towns):
    """What a commander's rule multiplies the strength of the towns by that are built for it."""
    mine = [i for name, i in m.index.items() if name[0] in ("rule", "when") and name[1] == who]
    if not mine or not towns:
        return None
    without = list(m.at)
    for i in mine:
        without[i] = 0.0
    far, by = 0.0, dict.fromkeys(mine, 0.0)
    for t in towns:
        parts = m.parts(t)
        s, d = m.strength(parts, slopes=True)
        far += (s - m.strength(parts, without)) / len(towns)
        for i in mine:
            by[i] += d.get(i, 0.0) / len(towns)
    return interval(far, math.sqrt(sum(a * b * m.cov[i][j] for i, a in by.items() for j, b in by.items())))


def commanders(bench):
    g, m = bench.game, bench.model(*WHOLE, whole=True)
    last = bench.of("table")[-1]["note"]["start"] if bench.of("table") else 0
    late = [r[s] for p in bench.of("table") if p["note"]["start"] == last for r in (bench.store.rows[k] for k in p["jobs"]) for s in "ab"]
    works = bench.of("commanders")[0]["note"]["works"]
    seen = {}
    for r in bench.rows("commanders", whole=True):
        for t in (r["a"], r["b"]):
            seen[t["who"]] = seen.get(t["who"], 0) + 1
    out = []
    for w in g.who:
        c = {"id": w, "name": g.who[w]["name"], "trait": g.who[w]["trait"], "fights": seen.get(w, 0), "rule_in_fights": works[w]}
        if works[w]:
            c["rule"] = interval(m.value(("rule", w)), m.error(("rule", w)))
            c["rule_by_house"] = {s: interval(*m.sum_of({m.index[("rule", w)]: 1.0, m.index[("when", w, s)]: 1.0})) for s in model.SIDES}
            c["rule_in_his_towns"] = in_his_towns(m, w, [t for t in late if t["who"] == w])
        if g.who[w]["hero"]:
            c["hero_copper"] = interval(m.value(("hero", w)), m.error(("hero", w)))
        c["by_round"] = {}
        for n in (2, 5, 8, 11):
            army = g.purse(n)
            # Rule and hero together, as if the town had so many times the copper.
            draws = []
            rng = bench.rng("commanders", w, n)
            for i in range(400):
                z = (0.0, 0.0) if i == 0 else (rng.gauss(0, 1), rng.gauss(0, 1))
                rule = math.exp(m.value(("rule", w)) + z[0] * m.error(("rule", w))) if works[w] else 1.0
                hero = math.exp(m.value(("hero", w)) + z[1] * m.error(("hero", w)) + m.value("grows") * g.size(army)) if g.who[w]["hero"] else 0.0
                draws.append(rule + hero / army)
            first, draws = draws[0], sorted(draws[1:])
            c["by_round"][str(n)] = {"is": round(first, 3), "low": round(draws[9], 3), "high": round(draws[-10], 3)}
        out.append(c)
    return sorted(out, key=lambda c: -c["by_round"]["5"]["is"])


# --- ways to play ---

def look_of(g, towns):
    """Who a set of towns is made of: shares of copper by base kind, by faction, by tier, and how far merged."""
    kinds, packs, tiers_, levels, all_ = {}, {}, {}, {}, 0.0
    for t in towns:
        for k, l, c, _, _ in g.houses(t):
            for d, key in ((kinds, g.kinds[k]["base"]), (packs, g.kinds[k]["pack"]), (tiers_, g.kinds[k]["tier"]), (levels, l)):
                d[key] = d.get(key, 0.0) + c
            all_ += c
    part = lambda d: {k: round(v / max(all_, 1.0), 3) for k, v in sorted(d.items(), key=lambda x: -x[1])}
    return {"kinds": part(kinds), "packs": part(packs), "tiers": part(tiers_), "levels": part(levels)}


def alike(a, b):
    """How much two shares of copper have in common, 0 to 1."""
    return sum(min(a.get(k, 0.0), b.get(k, 0.0)) for k in a)


def run_value(rules, odds):
    """Wins before so many losses, and the chance to end the run well, from the chance to win each round."""
    state, wins, well = {(0, 0): 1.0}, 0.0, 0.0
    for n in range(200):
        p = odds[min(n, len(odds) - 1)]
        then = {}
        for (w, l), q in state.items():
            for won, x in ((True, p), (False, 1.0 - p)):
                a, b = w + won, l + (not won)
                if a >= rules["WINS"]:
                    wins += q * x * a
                    well += q * x
                elif b >= rules["LIVES"]:
                    wins += q * x * a
                else:
                    then[(a, b)] = then.get((a, b), 0.0) + q * x
        state = then
        if not state:
            break
    return round(wins, 2), round(well, 3)


def metas(bench):
    g, m = bench.game, bench.model(*WHOLE, whole=True)
    last = bench.last("meta")
    pages = bench.of("meta")
    seen = [(e, model.won(bench.store.rows[k])) for p in pages for k, e in zip(p["jobs"], p["note"]["guess"])]
    trust = pages[-1]["note"]["trust"]
    out = {"generations": len(pages), "to_win": g.rules["WINS"], "forecasts_right": round(sum((e > 0) == (y > 0.5) for e, y in seen) / max(1, len(seen)), 3), "trust": trust,
           "best_by_generation": [{w: p["note"]["best"][w][0]["rate"] for w in g.who} for p in pages[:: max(1, len(pages) // 12)]]}
    laps = bench.of("table")
    done = None
    for p in reversed(laps):  # the newest table with something to say
        lap = p["note"]
        if lap["lap"] >= 3:
            done = lap["start"]
            break
    if done is None:
        out["best"] = [{"who": w, "rate": last["best"][w][0]["rate"], "plan": last["best"][w][0]["plan"]} for w in g.who]
        return out
    pages = [p for p in laps if p["note"]["start"] == done]
    plans = pages[-1]["note"]["plans"]
    n = len(plans)
    k = m.sure * math.exp(m.value("slope"))
    fights, power, towns = [], [dict() for _ in plans], [dict() for _ in plans]
    met = [(i, j, r, left, bench.store.rows[key]) for p in pages for key, (i, j, r, left) in zip(p["jobs"], p["note"]["of"])]
    size = {r: stats.mean_error([g.worth_of(x[4][s]) for x in met if x[2] == r for s in "ab"])[0] for r in {x[2] for x in met}}
    for i, j, r, left, row in met:
        a, b = (row["a"], row["b"]) if left else (row["b"], row["a"])
        sa, sb = m.strength(m.parts(a, size[r])), m.strength(m.parts(b, size[r]))
        for x, s, t in ((i, sa, a), (j, sb, b)):
            power[x].setdefault(r, []).append(s)
            towns[x].setdefault(r, []).append(t)
        fights.append((i, j, r, k * (sa - sb), model.won(row) if left else 1.0 - model.won(row)))
    # What each plan does beyond what its towns are taken to be worth.
    def slopes(at, x, want):
        i, j, e = x
        s = at[n] * e + at[i] - at[j]
        return (s, {n: e, i: 1.0, j: -1.0}) if want else s
    at, cov, _ = stats.fit([(w, 1.0, (i, j, e)) for i, j, _, e, w in fights], n + 1, slopes, [0.0] * n + [trust], [0.0] * n + [trust], [0.5] * n + [0.3])
    rounds = sorted({r for f in fights for r in [f[2]]})

    middle = [{r: sum(power[i][r]) / len(power[i][r]) for r in rounds} for i in range(n)]

    def odds(i, j, r, at=at):
        return sum(stats.logistic(at[n] * k * (a - b) + at[i] - at[j]) for a in power[i][r] for b in power[j][r]) / (len(power[i][r]) * len(power[j][r]))

    pay = [[0.5 if i == j else sum(odds(i, j, r) for r in rounds) / len(rounds) for j in range(n)] for i in range(n)]
    # The mix nothing beats, for a hundred ways things may well be: one who leads by a hair must not look like the only one.
    mixes = []
    for x in stats.draws(at, cov, 100, bench.rng("mix")):
        some = [[0.5 if i == j else sum(stats.logistic(x[n] * k * (middle[i][r] - middle[j][r]) + x[i] - x[j]) for r in rounds) / len(rounds) for j in range(n)] for i in range(n)]
        mixes.append(stats.equilibrium(some, 1500))
    mix = [sum(m_[i] for m_ in mixes) / len(mixes) for i in range(n)]
    real = [[[0.0, 0] for _ in range(n)] for _ in range(n)]
    for i, j, _, _, w in fights:
        real[i][j][0] += w
        real[i][j][1] += 1
        real[j][i][0] += 1.0 - w
        real[j][i][1] += 1
    # Is there more to who beats whom than who is stronger?
    chi = dof = 0.0
    for i in range(n):
        for j in range(i):
            some = [(w, stats.logistic(at[n] * e + at[i] - at[j])) for a, b, _, e, w in fights if (a, b) == (i, j)]
            if some:
                v = sum(p * (1 - p) for _, p in some)
                chi += (sum(w - p for w, p in some)) ** 2 / max(v, 0.05)
                dof += 1
    dof -= n
    # What stands in the yard at each round, a merged house as the copper others would need for it.
    yard = [{r: sum(g.worth_of(t) for t in towns[i][r]) / len(towns[i][r]) for r in rounds} for i in range(n)]
    usual = {r: sorted(y[r] for y in yard)[n // 2] for r in rounds}
    best = []
    for i, p in enumerate(plans):
        late = [t for r in rounds if r >= 6 for t in towns[i][r]]
        won, of = sum(real[i][j][0] for j in range(n)), sum(real[i][j][1] for j in range(n))
        by_round = {r: round(sum(odds(i, j, r) for j in range(n) if j != i) / (n - 1), 3) for r in rounds}
        curve = [by_round[min(rounds, key=lambda r: abs(r - x))] for x in rounds_of(g)]
        wins, well = run_value(g.rules, curve)
        low, high = stats.wilson(won, of)
        best.append({"who": p["who"], "name": g.who[p["who"]]["name"], "rate": round(sum(pay[i][j] for j in range(n) if j != i) / (n - 1), 3), "won": won, "of": of, "low": round(low, 3), "high": round(high, 3),
                     "error": round(math.sqrt(cov[i][i]) * 0.22, 3), "by_round": {str(r): v for r, v in by_round.items()}, "wins_in_a_run": wins, "ends_well": well, "in_the_mix": round(mix[i], 3),
                     "yard": round(sum(yard[i][r] / usual[r] for r in rounds) / len(rounds), 2), "looks": look_of(g, late), "early": look_of(g, [t for r in rounds if r < 6 for t in towns[i][r]]), "plan": p})
    order = sorted(range(n), key=lambda i: -best[i]["rate"])
    looks = [best[i]["looks"]["kinds"] for i in range(n)]
    use = {}
    for i in range(n):
        for kind, v in looks[i].items():
            use[kind] = use.get(kind, 0.0) + v / n
    share = [v for v in use.values() if v > 0]
    who = {i: best[i]["who"] for i in order}
    out.update({"best": [best[i] for i in order], "pay": {who[i]: {who[j]: round(pay[i][j], 3) for j in order} for i in order}, "won": {who[i]: {who[j]: "%g/%d" % tuple(real[i][j]) for j in order if j != i} for i in order},
                "mix_is_worth": round(stats.spread_of(mix), 2), "beyond_strength": {"chi2": round(chi, 1), "dof": dof, "sigma": round((chi - dof) / math.sqrt(2 * max(1.0, dof)), 1)},
                "alike": round(sum(alike(looks[i], looks[j]) for i in range(n) for j in range(i)) / (n * (n - 1) / 2), 3), "use": {a: round(b, 3) for a, b in sorted(use.items(), key=lambda x: -x[1])}, "kinds_worth": round(math.exp(-sum(v * math.log(v) for v in share)), 1)})
    return out


def equals(bench):
    """How commanders do who all follow the same plans. Everybody has met everybody equally often."""
    who, got = list(bench.game.who), {}
    for p in bench.recent("equals"):
        for key, (i, j, _, left) in zip(p["jobs"], p["note"]["of"]):
            r = bench.store.rows[key]
            won, lead = (model.won(r), model.lead(r)) if left else (1.0 - model.won(r), -model.lead(r))
            got.setdefault(i, []).append((won, lead))
            got.setdefault(j, []).append((1.0 - won, -lead))
    out = []
    for i, some in got.items():
        won, n = sum(w for w, _ in some), len(some)
        low, high = stats.wilson(won, n)
        mean, error = stats.mean_error([l for _, l in some])
        out.append({"who": who[i], "name": bench.game.who[who[i]]["name"], "won": won, "of": n, "share": round(won / n, 3), "low": round(low, 3), "high": round(high, 3), "lead": round(mean, 3), "error": round(error, 3)})
    return sorted(out, key=lambda c: -c["share"])


# --- from round to round ---

def shares(won, of):
    low, high = stats.wilson(won, of)
    return {"won": won, "of": of, "share": round(won / of, 3) if of else 0.0, "low": round(low, 3), "high": round(high, 3)}


def between(bench):
    """Whether a player who is behind comes back in the next rounds, and what from: whole runs with the game's own choice of foes, and
    the same two players against each other in every round."""
    g, out, early = bench.game, {}, 3
    runs = []
    for p in bench.recent("runs"):
        by = {}
        for key, (i, j, r, left, both) in zip(p["jobs"], p["note"]["of"]):
            s = bench.store.rows[key]["r"] * (1 if left else -1)
            by.setdefault(i, []).append(s)
            if both:
                by.setdefault(j, []).append(-s)
        runs += by.values()
    if runs:
        after = {s: [y > 0 for x in runs for s_, y in zip(x, x[1:]) if s_ == s and y] for s in (1, -1)}
        out["runs"] = {"runs": len(runs), "wins": round(sum(s > 0 for x in runs for s in x) / len(runs), 2), "ends_well": shares(sum(sum(s > 0 for s in x) >= g.rules["WINS"] for x in runs), len(runs)),
                       "after_a_win": shares(sum(after[1]), len(after[1])), "after_a_loss": shares(sum(after[-1]), len(after[-1])), "early": []}
        for n in range(early + 1):
            some = [x for x in runs if sum(s > 0 for s in x[:early]) == n and len(x) > early]
            later = [s > 0 for x in some for s in x[early:] if s]
            if some:
                out["runs"]["early"].append({"won_of_the_first": n, "runs": len(some), "later": shares(sum(later), len(later)), "ends_well": sum(sum(s > 0 for s in x) >= g.rules["WINS"] for x in some)})
    pairs, towns = [], []
    for p in bench.recent("rivals"):
        by, has = {}, {}
        for key, (i, j, r, left) in zip(p["jobs"], p["note"]["of"]):
            row = bench.store.rows[key]
            by.setdefault((i, j), {})[r] = row["r"] * (1 if left else -1)
            for x, t in ((i, row["a"] if left else row["b"]), (j, row["b"] if left else row["a"])):
                has.setdefault(x, {})[r] = t
        pairs += by.values()
        towns += has.values()
    if pairs:
        again = {}
        for lag in (1, 2, 3, 5, 8):
            same = [x[r] == x[r + lag] for x in pairs for r in x if x.get(r) and x.get(r + lag)]
            again[str(lag)] = shares(sum(same), len(same))
        out["rivals"] = {"pairs": len(pairs), "same_winner": again, "jumps": jumps(bench, towns)}
    return out


def jumps(bench, towns):
    """How far a town moves against the others from one round to the next, by what the model says it is worth, and what came with it.
    towns are {round: town}, one for each player."""
    m, g = bench.model(*WHOLE, whole=True), bench.game
    rounds = sorted({r for t in towns for r in t})
    size = {r: sum(g.worth_of(t[r]) for t in towns if r in t) / sum(r in t for t in towns) for r in rounds}
    worth = [{r: m.strength(m.parts(x, size[r])) for r, x in t.items()} for t in towns]
    usual = {r: sum(w[r] for w in worth if r in w) / sum(r in w for w in worth) for r in rounds}
    steps = []
    for t, w in zip(towns, worth):
        for r in rounds:
            if r in w and r + 1 in w:
                a, b = ([(int(h["level"]), g.kinds[h["makes"]]["tier"]) for h in x["houses"]] for x in (t[r], t[r + 1]))
                merged, best = (lambda s: (sum(l > 1 for l, _ in s), max((l for l, _ in s), default=1))), (lambda s: max((x for _, x in s), default=0))
                new = [k for k, there in (("a merge", any(y > x for x, y in zip(merged(a), merged(b)))), ("the first of a tier", best(b) > best(a) > 0), ("the hero", t[r + 1]["hero"] and not t[r]["hero"])) if there]
                steps.append(((w[r + 1] - usual[r + 1]) - (w[r] - usual[r]), r, new))
    steps.sort(key=lambda s: s[0])
    up = steps[-max(1, len(steps) // 10):]
    middle = lambda some: math.exp(sorted(abs(v) for v in some)[len(some) // 2])
    pearson = lambda x, y: sum((a - sum(x) / len(x)) * (b - sum(y) / len(y)) for a, b in zip(x, y)) / max(1e-9, math.sqrt(sum((a - sum(x) / len(x)) ** 2 for a in x) * sum((b - sum(y) / len(y)) ** 2 for b in y)))
    keeps = {}
    for a, b in ((r, r + lag) for lag in (1, 3, 6) for r in rounds):
        both = [(w[a] - usual[a], w[b] - usual[b]) for w in worth if a in w and b in w]
        if len(both) > 3:
            keeps.setdefault(str(b - a), []).append(pearson(*zip(*both)))
    return {"steps": len(steps), "typical": round(middle([s for s, _, _ in steps]), 3), "apart": round(middle([w[r] - usual[r] for w in worth for r in w]), 3),
            "one_in_ten": round(math.exp(up[0][0]), 3), "comes_with": {k: [round(sum(k in s[2] for s in some) / len(some), 3) for some in (up, steps)] for k in ("a merge", "the first of a tier", "the hero")},
            "keeps": {lag: round(sum(v) / len(v), 2) for lag, v in keeps.items()}}


# --- the game itself ---

def ended(r):
    """How a fight ended: with nobody left on a side, when time was up, or in a draw."""
    x = r["looks"][-1]
    return "draw" if r["r"] == 0 else "wiped" if min(x[1], x[3]) == 0 else "time"


def endings(rows):
    n, how = len(rows), [ended(r) for r in rows]
    left = sorted(r["looks"][-1][0 if r["r"] > 0 else 2] for r in rows if r["r"]) or [0.0]
    return {"fights": n, **{k: round(how.count(k) / n, 3) for k in ("wiped", "time", "draw")}, "seconds": round(sum(r["t"] for r in rows) / n, 1), "longest": round(max(r["t"] for r in rows), 1),
            "left_of_the_winner": round(left[len(left) // 2], 3), "close": round(sum(x < 0.2 for x in left) / len(left), 3)}


def stalled(g, rows):
    """Who is still there when time is up: for each kind the part of such fights it is left in, against the part of all fights it takes
    part in; and how often a side has nobody left but healers, who do not fight."""
    late = [r for r in rows if ended(r) != "wiped" and all(r["left"])]
    heals = lambda k: k in g.kinds and g.kinds[k]["stats"].get("role") == "heal"
    there, seen = {}, {}
    for r in late:
        for k in set(r["left"][0]) | set(r["left"][1]):
            there[k] = there.get(k, 0) + 1
    for r in rows:
        for k in {h["makes"] for s in "ab" for h in r[s]["houses"]}:
            seen[k] = seen.get(k, 0) + 1
    return {"fights": len(late), "of": len(rows), "only_healers": sum(any(all(heals(k) for k in side) for side in r["left"]) for r in late), "who": [{"kind": k, "left_in": round(n / len(late), 3), "seen_in": round(seen.get(k, 0) / len(rows), 3)} for k, n in sorted(there.items(), key=lambda x: -x[1])[:6]]}


def by_round(bench):
    """How fights of good players end, round by round."""
    got = {}
    for t in ("meta", "table", "equals", "runs", "rivals"):
        for p in bench.recent(t):
            for key, of in zip(p["jobs"], p["note"]["of"]):
                got.setdefault(of[2], []).append(bench.store.rows[key])
    return [dict(endings(rows), round=r, copper=round(sum(bench.game.worth_of(x[s]) for x in rows for s in "ab") / 2 / len(rows), 1)) for r, rows in sorted(got.items())]


def health(bench):
    g = bench.game
    out = {}
    every = [r for t in dict.fromkeys(p["trial"] for p in bench.pages) for r in bench.rows(t, whole=True)]
    left, drawn = sum(r["r"] > 0 for r in every), sum(r["r"] == 0 for r in every)
    out["all"] = dict(shares(left + drawn / 2, len(every)), draws=round(drawn / len(every), 4))
    out["stalled"] = stalled(g, every)
    # Does the better town win? The same with more houses is better, whatever any model says.
    richer = []
    for r in bench.rows("units", whole=True):
        a, b = (sorted((h["makes"], h["level"], h["plot"]) for h in r[s]["houses"]) for s in "ab")
        if a != b and (set(a) <= set(b) or set(b) <= set(a)):
            more = g.worth_of(r["a"]) / g.worth_of(r["b"])
            richer.append((max(more, 1.0 / more), model.won(r) if more > 1.0 else 1.0 - model.won(r)))
    richer.sort()
    half = len(richer) // 2
    if half:
        out["more_of_the_same"] = [dict(shares(sum(w for _, w in some), len(some)), copper=round(sum(m for m, _ in some) / len(some), 2)) for some in (richer[:half], richer[half:])]
    rows = bench.rows("meta", "table", "equals", "runs", "rivals", recent=True)
    if len(rows) < 30:
        return out
    out["real_towns"] = endings(rows)
    out["by_round"] = by_round(bench)
    halfway = [(x[0] - x[2], r["r"]) for r in rows if r["r"] and len(r["looks"]) > 2 for x in [r["looks"][(len(r["looks"]) - 1) // 2]]]
    out["ahead_halfway"] = shares(sum((x > 0) == (r > 0) for x, r in halfway), len(halfway))
    twice = [(bench.store.rows[k], bench.store.rows[j]) for p in bench.of("rematch") for k, j in zip(p["note"]["of"], p["jobs"])]
    if twice:
        out["same_again"] = shares(sum(a["r"] == -b["r"] for a, b in twice), len(twice))
    # What is known of a real fight before it begins.
    m = bench.model(*WHOLE, whole=True)
    even = [(g.worth_of(r["a"]) - g.worth_of(r["b"]), r["r"]) for r in rows if r["r"]]
    told = [(c, w) for c, w in even if c]
    out["copper_tells"] = [round(sum((c > 0) == (w > 0) for c, w in told) / max(1, len(told)), 3), len(told)]
    out["model_tells_seen"] = round(sum((m.edge(r["a"], r["b"]) > 0) == (r["r"] > 0) for r in rows if r["r"]) / max(1, len(even)), 3)
    tests = {}
    for p in bench.recent("health"):
        for key, (what, _, left_) in zip(p["jobs"], p["note"]["of"]):
            r = bench.store.rows[key]
            t = tests.setdefault(what, [0.0, []])
            t[0] += model.won(r) if left_ or what == "mirror" else 1.0 - model.won(r)
            t[1].append(model.lead(r) * (1 if left_ or what == "mirror" else -1))
    out["tests"] = {}
    for what, (won, leads) in tests.items():
        low, high = stats.wilson(won, len(leads))
        mean, error = stats.mean_error(leads)
        out["tests"][what] = {"won": won, "of": len(leads), "share": round(won / len(leads), 3), "low": round(low, 3), "high": round(high, 3), "lead": round(mean, 3), "error": round(error, 3)}
    return out


def changed(bench, pages, what, i, x):
    """How plans with something changed did: by the model (`x`, what it made of their chances), and against their old selves."""
    mean, error = stats.mean_error(x)
    won, leads = 0.0, []
    for p in pages:
        for key, (kind, j, _, left) in zip(p["jobs"], p["note"]["of"]):
            if (kind, j) == (what, i):
                r = bench.store.rows[key]
                won += model.won(r) if left else 1.0 - model.won(r)
                leads.append(model.lead(r) * (1 if left else -1))
    low, high = stats.wilson(won, len(leads)) if leads else (0.0, 1.0)
    lead, off = stats.mean_error(leads)
    return {"by_the_model": round(mean, 3), "error": round(error, 3), "won": won, "of": len(leads), "low": round(low, 3), "high": round(high, 3), "lead": round(lead, 3), "lead_error": round(off, 3)}


def ways(bench):
    """The best plans bent to one sort of unit."""
    pages = bench.recent("styles")
    out = [dict(changed(bench, pages, "style", i, [v for p in pages for v in p["note"]["table"]["style"][i]]), style=name, units=len(some)) for i, (name, some) in enumerate(styles(bench.game))]
    return sorted(out, key=lambda s: -s["won"] / max(1, s["of"]))


def economy(bench):
    """Habits, and commanders with somebody else's plan."""
    pages, g = bench.recent("economy"), bench.game
    habits = [dict(changed(bench, pages, "habit", h, [v for p in pages for v in p["note"]["table"][h]]), habit=name) for h, (name, _, _) in enumerate(Economy.HABITS)]
    swaps = [dict(changed(bench, pages, "swap", i, [p["note"]["swaps"][i] for p in pages]), who=w) for i, w in enumerate(g.who)]
    return {"habits": sorted(habits, key=lambda x: -x["by_the_model"]), "with_anothers_plan": sorted(swaps, key=lambda x: x["by_the_model"])}


def tricks(s):
    """The special rules a player has to learn about a unit; armor, health and the like are only numbers."""
    out = [s["ability"]["name"]] if s.get("ability") else []
    out += ["mode " + s["mode"]["name"]] if s.get("mode") else []
    out += [k for k, v in s.get("passive", {}).items() if isinstance(v, (dict, bool))]
    out += ["bonus against " + " and ".join(s["bonus"])] if s.get("bonus") else []
    return out + [k for k in ("hits", "splash", "cleave", "line", "sweep", "multi", "bounce", "stun") if s.get(k)]


def choices(bench, a):
    """What the game asks a player to learn, and whether it is ever a question: for a start that is simple."""
    g = bench.game
    use = a.get("meta", {}).get("use")
    worth = {u["kind"]: u["against_its_like"] for u in a["units"] if u["level"] == 1}
    duel = a.get("duels", {}).get("level_1", {})
    units_ = []
    for k in g.bases:
        s = g.kinds[k]["stats"]
        u = {"kind": k, "name": s.get("name", k), "tier": g.kinds[k]["tier"], "tricks": tricks(s), "worth": worth[k]["is"]}
        if use is not None:
            u["use"] = use.get(k, 0.0)
        # Whoever does the same job: the same tier and column, and as good or bad against the same foes.
        best = None
        for o in g.bases:
            if o != k and g.kinds[o]["tier"] == g.kinds[k]["tier"] and g.kinds[o]["column"] == g.kinds[k]["column"] and k in duel and o in duel:
                both = [(duel[k]["lead"][f], duel[o]["lead"][f]) for f in duel[k]["lead"] if f in duel[o]["lead"]]
                if len(both) >= 8:
                    mx, my = sum(x for x, _ in both) / len(both), sum(y for _, y in both) / len(both)
                    sx, sy = sum((x - mx) ** 2 for x, _ in both), sum((y - my) ** 2 for _, y in both)
                    r = sum((x - mx) * (y - my) for x, y in both) / math.sqrt(max(sx * sy, 1e-9))
                    if best is None or r > best[1]:
                        best = (o, r)
        if best:
            u["like"] = [best[0], round(best[1], 2)]
        units_.append(u)
    out = {"units": sorted(units_, key=lambda u: (u.get("use", 0.0), -len(u["tricks"])))}
    if a.get("meta", {}).get("pay"):
        best = {p["who"]: p for p in a["meta"]["best"]}
        lent = {s["who"]: s for s in a.get("economy", {}).get("with_anothers_plan", [])}
        out["commanders"] = [{"who": w, "name": p["name"], "buys_like_others": round(sum(alike(p["looks"]["kinds"], q["looks"]["kinds"]) for q in best.values() if q is not p) / (len(best) - 1), 3), "with_anothers_plan": lent.get(w)} for w, p in best.items()]
        plans = [p["plan"] for p in best.values()]
        out["agree"] = {k: sorted(p[k] for p in plans) for k in ("rolls", "pair", "kin", "order", "bar")}
        out["agree"]["tiers"] = [sorted(p["tiers"][i] for p in plans) for i in range(len(plans[0]["tiers"]))]
    return out


def cases(pages, rows):
    """What came of fights with a note of [case, ..., whether the first of the two stood on the left], by case."""
    got = {}
    for p in pages:
        for key, of in zip(p["jobs"], p["note"]["of"]):
            r = rows[key]
            left = of[-1]
            got.setdefault(of[0], []).append((model.won(r) if left else 1.0 - model.won(r), model.lead(r) * (1 if left else -1), of))
    return got


def two_ways(bench, trial):
    """A trial that plays the same town two ways: how the first of them did, by case."""
    out = {}
    for case, some in cases(bench.of(trial), bench.store.rows).items():
        won, n = sum(w for w, _, _ in some), len(some)
        mean, error = stats.mean_error([l for _, l, _ in some])
        low, high = stats.wilson(won, n)
        out[case] = {"won": won, "of": n, "low": round(low, 3), "high": round(high, 3), "lead": round(mean, 3), "error": round(error, 3)}
    return out

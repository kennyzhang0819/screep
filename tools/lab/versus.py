"""One version of the rules against another (docs/balance-lab.md): the same fights played under both, so that what is left between
them is the change."""
import itertools, math

import analysis, model, stats
from bench import WHOLE
from rules import LabError


def apart(a, b):
    """What differs between two games: units and commanders by name, and numbers of the rules with their old and new value."""
    units = [k for k in a.kinds if k not in b.kinds or a.kinds[k] != b.kinds[k]] + [k for k in b.kinds if k not in a.kinds]
    whos = [w for w in a.who if w not in b.who or a.who[w] != b.who[w]] + [w for w in b.who if w not in a.who]
    rules = {k: (a.rules.get(k), b.rules.get(k)) for k in sorted(set(a.rules) | set(b.rules)) if a.rules.get(k) != b.rules.get(k)}
    return units, whos, rules


def together(m, pairs, units):
    """What a change has made some units worth, one with another, as a logarithm and how sure it is: how far the lead moved in each fight
    against how much more of one side's strength was in them. Nothing else differs between a fight and itself."""
    k, xs, ys = math.exp(m.value("slope")), [], []
    for old, new in pairs:
        parts = m.pair(old["a"], old["b"])
        in_them = []
        for town, p in zip((old["a"], old["b"]), parts):
            w = [c * math.exp(sum(m.at[i] * z for i, z in terms)) for c, terms in p[0]]
            in_them.append(sum(x for x, h in zip(w, town["houses"]) if h["makes"] in units) / math.exp(m.strength(p)))
        xs.append(k * (in_them[0] - in_them[1]))
        ys.append(model.SHARP / m.unit * (model.lead(new) - model.lead(old)))
    all_ = sum(x * x for x in xs) or 1e-9
    by = sum(x * y for x, y in zip(xs, ys)) / all_
    return by, math.sqrt(sum((x * (y - by * x)) ** 2 for x, y in zip(xs, ys))) / all_


def mixed(*lists):
    """One of each in turn, as long as there are any."""
    return [x for some in itertools.zip_longest(*lists) for x in some if x is not None]


def carried(row, game):
    """A fight as it can be played under other rules, or None when one of its units or commanders is not there."""
    out = []
    for t in (row["a"], row["b"]):
        if t["who"] not in game.who and t["who"] != game.plain or any(h["makes"] not in game.kinds for h in t["houses"]):
            return None
        out.append(dict(t, v=game.info["version"]))
    return {"do": "fight", "a": out[0], "b": out[1], "seed": row["seed"]}


def replay(rows, new, until=None, lot=40):
    """Plays fights again under the rules of bench `new`, a lot at a time while there is time. Returns the pairs (old, new)."""
    pairs = []
    for i in range(0, len(rows), lot):
        part = [(r, j) for r, j in ((r, carried(r, new.game)) for r in rows[i:i + lot]) if j]
        got = new.crew.play([j for _, j in part], new.cost, until)
        if got is None:
            break
        pairs += zip([r for r, _ in part], got)
    return pairs


def has(game, town, unit):
    """The share of a town's copper that is in one kind of house."""
    all_ = game.worth_of(town)
    return sum(game.copper(h["makes"], int(h["level"]), int(h.get("parts", 1))) for h in town["houses"] if h["makes"] == unit) / all_ if all_ else 0.0


def whatif(old, new, minutes, say, now, named=()):
    """What a change does, on fights the old rules have already seen; to units that are `named` too, if only code has changed.
    Returns lines to print and the numbers."""
    units, whos, rules = apart(old.game, new.game)
    if any(u not in old.game.kinds for u in named):
        raise LabError("no unit is called %s" % " or ".join(u for u in named if u not in old.game.kinds))
    units += [u for u in named if u not in units]
    if not (units or whos or rules) and old.rules.id == new.rules.id:
        raise LabError("that changes nothing")
    say("changed: %s" % (", ".join(units + whos + ["%s %s to %s" % (k, *v) for k, v in rules.items()]) or "how things work, no number"))
    out = {"old": old.rules.id, "new": new.rules.id, "units": units, "commanders": whos, "rules": rules}
    lines = []
    seen = mixed(old.rows("swaps", whole=True)[::-1], old.rows("units", whole=True)[::-1])
    end = now() + minutes * 60
    shares = (0.55 if units else 0.0, 0.25 if whos else 0.0)
    if units:
        a = old.model(*WHOLE, whole=True)
        mine = [r for r in seen if any(has(old.game, r[s], u) for u in units for s in "ab")]
        if len(mine) < 40:
            raise LabError("the old rules have too few fights with %s: play them first (lab.py run --only units --minutes 20)" % ", ".join(units))
        pairs = replay(mine[:600], new, now() + minutes * 60 * shares[0])
        # Whoever was not changed is still worth what he was.
        b = model.Model(new.game)
        b.trust(a, [(what, new.game.kinds[u]["base"]) for what in ("item", "grow") for u in units if u in new.game.kinds])
        b.learn([n for _, n in pairs], settle=False)
        lines += ["%d fights with the changed units, and what a copper of each is worth of its like, before and after:" % len(pairs), ""]
        out["worth"] = {}
        for u in units:
            if u not in new.game.kinds or u not in old.game.kinds:
                continue
            level = 1 if old.game.kinds[u]["base"] == u else 2
            (x, e), (y, f) = a.against(u, level), b.against(u, level)
            d = [(model.lead(n) - model.lead(o)) * (1 if has(old.game, o["a"], u) > has(old.game, o["b"], u) else -1) for o, n in pairs if has(old.game, o["a"], u) != has(old.game, o["b"], u)]
            mean, err = stats.mean_error(d)
            stages = {str(n): [analysis.interval(*z.against(u, level, c)) for z in (a, b)] for n, c in old.game.stages.items()}
            out["worth"][u] = {"before": analysis.interval(x, e), "after": analysis.interval(y, f), "verdict_before": analysis.verdict(x, e), "verdict_after": analysis.verdict(y, f), "by_round": stages, "lead": [round(mean, 3), round(err, 3)], "fights": len(d)}
            w = out["worth"][u]
            lines.append("- %s: %s; it was %s and is %s. Its side's lead %+.2f +- %.2f." % (old.game.kinds[u]["stats"].get("name", u), ", ".join("round %s x%.2f to x%.2f (%.2f to %.2f)" % (n, p["is"], q["is"], q["low"], q["high"]) for n, (p, q) in stages.items()), w["verdict_before"], w["verdict_after"], mean, 1.96 * err))
        if len(units) > 1:
            out["worth_together"] = analysis.interval(*together(a, pairs, set(units)))
            lines.append("- All %d together: worth x%.2f (%.2f to %.2f) of what they were." % (len(units), *(out["worth_together"][k] for k in ("is", "low", "high"))))
        lines.append("")
    if whos:
        mine = [r for r in old.rows("commanders", whole=True) if (r["a"]["who"] in whos) != (r["b"]["who"] in whos)]
        if len(mine) < 20:
            raise LabError("the old rules have too few fights with %s: play them first (lab.py run --only units,commanders --minutes 20)" % ", ".join(whos))
        pairs = replay(mine[-400:], new, now() + minutes * 60 * shares[1])
        out["commanders_lead"] = {}
        for w in whos:
            d = [((model.lead(n) - model.lead(o)) * s, (n["r"] * s + 1) / 2, (o["r"] * s + 1) / 2) for o, n in pairs for s in [1 if o["a"]["who"] == w else -1] if w in (o["a"]["who"], o["b"]["who"])]
            if d:
                mean, err = stats.mean_error([v[0] for v in d])
                was, is_ = sum(v[2] for v in d) / len(d), sum(v[1] for v in d) / len(d)
                out["commanders_lead"][w] = {"fights": len(d), "won_before": round(was, 3), "won_after": round(is_, 3), "lead": [round(mean, 3), round(err, 3)]}
                lines.append("- %s: won %.0f%% of %d fights, now %.0f%%; his lead %+.2f +- %.2f." % (old.game.who.get(w, {"name": w})["name"], 100 * was, len(d), 100 * is_, mean, 1.96 * err))
        lines.append("")
        pairs = replay(old.rows("equals", recent=True), new, now() + minutes * 60 * 0.6)
        if pairs:
            t = out["same_plan"] = by_commander(pairs)
            lines += ["%d fights of everybody against everybody with the same plan, before and after:" % len(pairs), ""]
            lines += ["- %s: %.0f%% to %.0f%% of %d." % (old.game.who.get(w, {"name": w})["name"], 100 * c["before"], 100 * c["after"], c["of"]) for w, c in sorted(t.items(), key=lambda x: -x[1]["after"])] + [""]
    real = mixed(old.rows("meta", recent=True)[::-1], old.rows("table", recent=True)[::-1])
    if real:
        pairs = replay(real, new, max(now() + 0.6 * (end - now()), now() + 15))
        if pairs:
            out["real_towns"] = real_towns(pairs)
            t = out["real_towns"]
            x, y = t["before"], t["after"]
            lines += ["%d fights of good players' towns, before and after:" % len(pairs), "", "- %.0f%% end the other way." % (100 * t["other_winner"]),
                      "- One side is wiped out in %.0f%%, now %.0f%%; draws %.0f%%, now %.0f%%. A fight takes %.0f s, now %.0f s; the winner has %.0f%% of his army left, now %.0f%%." % (*(100 * v[k] for k in ("wiped", "draw") for v in (x, y)), x["seconds"], y["seconds"], 100 * x["left_of_the_winner"], 100 * y["left_of_the_winner"])]
            t["commanders"] = by_commander(pairs)
            moved = sorted(((c["after"] - c["before"], w, c) for w, c in t["commanders"].items() if c["of"] >= 10 and c["after"] != c["before"]), key=lambda x: -abs(x[0]))[:4]
            lines.append("- Most moved: %s." % (", ".join("%s %.0f%% to %.0f%% (%+.0f +- %.0f, %d fights)" % (old.game.who.get(w, {"name": w})["name"], 100 * c["before"], 100 * c["after"], 100 * v, 196 * c["error"], c["of"]) for v, w, c in moved) or "nobody"))
        out["same_rival"] = step = next_round(old, new, max(end, now() + 15))
        if step:
            lines.append("- Between rounds: against the same rival the other one wins the next time in %.0f%%, now in %.0f%% (%d fights)." % (*(100 * (1.0 - step[k]["share"]) for k in ("before", "after")), step["fights"]))
    elif not lines:
        lines.append("Only rules changed, and the old ones have no towns of good players yet: run them for longer first.")
    return lines, out


def next_round(old, new, until):
    """How often the same of two rivals wins in the next round again, before and after a change; nothing without rivals."""
    met = [(old.store.rows[key], (p["n"], of[0]), of[2], of[3]) for p in old.recent("rivals") for key, of in zip(p["jobs"], p["note"]["of"])]
    pairs = replay([m[0] for m in met], new, until)
    if not pairs:
        return {}
    out = {"fights": len(pairs)}
    for i, when in enumerate(("before", "after")):
        by = {}
        for both, (_, who, r, left) in zip(pairs, met):
            by.setdefault(who, {})[r] = both[i]["r"] * (1 if left else -1)
        same = [x[r] == x[r + 1] for x in by.values() for r in x if x.get(r) and x.get(r + 1)]
        out[when] = analysis.shares(sum(same), len(same))
    return out


def by_commander(pairs):
    """What part of his fights each commander won before and after, and how sure the difference is."""
    by = {}
    for o, n in pairs:
        for s, sign in (("a", 1), ("b", -1)):
            by.setdefault(o[s]["who"], []).append(((1 + o["r"] * sign) / 2.0, (1 + n["r"] * sign) / 2.0))
    return {w: {"before": round(sum(x for x, _ in v) / len(v), 3), "after": round(sum(y for _, y in v) / len(v), 3), "error": round(stats.mean_error([y - x for x, y in v])[1], 3), "of": len(v)} for w, v in by.items()}


def real_towns(pairs):
    """How fights of good players' towns ended before and after."""
    out = {when: analysis.endings([p[i] for p in pairs]) for i, when in enumerate(("before", "after"))}
    return dict(out, other_winner=round(sum(a["r"] != b["r"] for a, b in pairs) / len(pairs), 3))


def sweep(old, news, values, trial, batches, say):
    """The fights of one trial under one value of a rule after another. For every case of the trial: how often the first of its two
    towns won at each value, and the value at which neither does better."""
    pages = old.of(trial)[:batches]
    rows = [old.store.rows[k] for p in pages for k in p["jobs"]]
    notes = [of for p in pages for of in p["note"]["of"]]
    got = []
    for v, new in zip(values, news):
        pairs = replay(rows, new)
        if len(pairs) < len(rows):
            raise LabError("not every fight can be played at %s" % v)
        got.append([n for _, n in pairs])
        say("%s: %d fights" % (v, len(rows)))
    out = {}
    rng = old.rng("sweep")
    unit = sorted(abs(model.lead(r)) for some in got for r in some)
    unit = max(0.05, unit[len(unit) // 2])
    # Numbers are taken to work by how many times bigger they are, but for one that may be nothing.
    scale, back = (math.log, math.exp) if min(float(v) for v in values) > 0 else (float, float)
    for case in dict.fromkeys(of[0] for of in notes):
        some = [i for i, of in enumerate(notes) if of[0] == case]
        side = {i: 1 if notes[i][-1] else -1 for i in some}
        table = []
        for v, rows_ in zip(values, got):
            won = sum((rows_[i]["r"] * side[i] + 1) / 2 for i in some)
            low, high = stats.wilson(won, len(some))
            table.append({"value": v, "won": won, "of": len(some), "low": round(low, 3), "high": round(high, 3), "lead": round(sum(model.lead(rows_[i]) * side[i] for i in some) / len(some), 3)})

        def even(sample):
            data = [(stats.logistic(model.SHARP * model.lead(rows_[i]) * side[i] / unit), 1.0, scale(float(v))) for v, rows_ in zip(values, got) for i in sample]
            (c, k), _, _ = stats.fit(data, 2, lambda p, x, want: (p[0] + p[1] * x, {0: 1.0, 1: x}) if want else p[0] + p[1] * x, [0.0, 0.0], [0.0, 0.0], [5.0, 5.0])
            return -c / k if abs(k) > 1e-6 else math.inf

        tries = sorted(even([rng.choice(some) for _ in some]) for _ in range(200)) if len(values) > 1 else []
        limits = [back(max(-9.0, min(9.0, x))) for x in ([even(some), tries[4], tries[-5]] if tries else [])]
        out[case] = {"values": table, "even_at": [round(x, 2) for x in limits]}
    return out


def compare(a, b):
    """Two analyses of different rules side by side: lines to print. Only what moved for sure is listed."""
    lines = ["%s (%s) against %s (%s)" % (a["ruleset"], a["commit"], b["ruleset"], b["commit"]), ""]
    if "units" not in a or "units" not in b:
        raise LabError("both have to be run first")
    was = {(u["kind"], u["level"]): u for u in a["units"]}
    moved = []
    for u in b["units"]:
        o = was.get((u["kind"], u["level"]))
        if o and "by_merging" not in u:
            x, y = o["against_its_like"], u["against_its_like"]
            wide = lambda i: (math.log(i["high"]) - math.log(i["low"])) / 3.92
            z = (math.log(y["is"]) - math.log(x["is"])) / math.hypot(wide(x), wide(y))
            moved.append((z, u, x, y))
    lines += ["Units that are worth more or less than they were (beyond 2.6 sigma, of %d):" % len(moved), ""]
    some = [m for m in sorted(moved, key=lambda m: -abs(m[0])) if abs(m[0]) > 2.6]
    lines += ["- %s (level %d): x%.2f to x%.2f (%+.1f sigma), %s to %s" % (u["name"], u["level"], x["is"], y["is"], z, was[(u["kind"], u["level"])]["verdict"], u["verdict"]) for z, u, x, y in some] or ["- none"]
    new = [u["name"] for u in b["units"] if (u["kind"], u["level"]) not in was]
    gone = [u["name"] for k, u in was.items() if k not in {(u["kind"], u["level"]) for u in b["units"]}]
    lines += ["- new: %s" % ", ".join(new)] * bool(new) + ["- gone: %s" % ", ".join(gone)] * bool(gone) + [""]
    if a.get("commanders") and b.get("commanders"):
        c = {x["id"]: x for x in a["commanders"]}
        lines += ["What commanders add in a fight at round 5:", ""] + ["- %s: x%.2f to x%.2f" % (x["name"], c[x["id"]]["by_round"]["5"]["is"], x["by_round"]["5"]["is"]) for x in b["commanders"] if x["id"] in c and abs(math.log(x["by_round"]["5"]["is"] / c[x["id"]]["by_round"]["5"]["is"])) > 0.08] + [""]
    if a.get("meta", {}).get("pay") and b.get("meta", {}).get("pay"):
        c = {x["who"]: x for x in a["meta"]["best"]}
        lines += ["Played as well as the search knows how, against the others:", ""] + ["- %s: %.0f%% to %.0f%%" % (x["name"], 100 * c[x["who"]]["rate"], 100 * x["rate"]) for x in b["meta"]["best"] if x["who"] in c] + [""]
    ha, hb = a["health"].get("real_towns"), b["health"].get("real_towns")
    if ha and hb:
        lines += ["Fights of good players:", ""] + ["- %s: %s to %s" % (k.replace("_", " "), ha[k], hb[k]) for k in ("wiped", "time", "draw", "seconds", "left_of_the_winner")] + [""]
    return lines

"""Writes what the balance lab found so that a person can read it (docs/balance-lab.md says what each number means)."""
import json, math

ORDER = ("overpowered", "underpowered", "strong", "weak", "unclear", "fair")


def x(i):
    return "x%.2f (%.2f to %.2f)" % (i["is"], i["low"], i["high"])


def by(lead, error):
    """A lead and how sure it is, or nothing when there are too few fights to say."""
    return "%+.2f +- %.2f" % (lead, 1.96 * error) if error < 5.0 else ""


def pct(v, digits=0):
    return "%.*f%%" % (digits, 100 * v)


def table(head, rows):
    return ["| " + " | ".join(head) + " |", "|" + "---|" * len(head)] + ["| " + " | ".join(str(c) for c in r) + " |" for r in rows] + [""]


def ended(e):
    return "%s end with one side wiped out, %s when time is up and %s in a draw, after %.0f s; the winner has %s of his army's health left" % (*(pct(e[k]) for k in ("wiped", "time", "draw")), e["seconds"], pct(e["left_of_the_winner"]))


def names(a):
    return {u["kind"]: u["name"] for u in a["units"]}


def moves(u):
    """Whether a unit is worth more, or less, over its like the bigger the armies get: for sure, or an empty word."""
    d = u.get("doubling")
    return "" if not d or abs(d["sigma"]) < 2.6 else "grows" if d["is"] > 1.0 else "fades"


def write(a, title="Balance report"):
    out = ["# " + title, "", "Ruleset `%s`%s, engine %s, seed %d. %s." % (a["ruleset"], " (%s)" % a["commit"] if a["commit"] else "", a["engine"], a["seed"], ", ".join("%d fights of %s" % (n, t) for t, n in a["fights"].items())), ""]
    if a.get("change"):
        out += ["With this change laid over it: `%s`" % a["change"], ""]
    if "units" not in a:
        return "\n".join(out + ["Too few fights yet to say anything: run it longer.", ""])
    out += ["Written by `tools/lab/lab.py`; [balance-lab.md](../balance-lab.md) says how to read it. Numbers in brackets are 95% intervals.", ""]
    out += found(a) + suggest(a) + simple(a) + unit_tables(a) + two_ways(a) + commander_tables(a) + meta_tables(a) + between_tables(a) + health_tables(a)
    return "\n".join(out)


def found(a):
    out = ["## In short", ""]
    all_ = [u for u in a["units"] if "by_merging" not in u]
    by = {v: [u for u in all_ if u["verdict"] == v] for v in ORDER}
    name = lambda u: "%s%s" % (u["name"], "" if u["level"] == 1 else " (level %d)" % u["level"])
    first, middle, last = a["stages"]
    for v, what in (("overpowered", "Too strong for their price"), ("underpowered", "Too weak for their price")):
        some = sorted(by[v], key=lambda u: -abs(math.log(u["against_its_like"]["is"])))
        then = lambda u: " (x%.2f at round %s, x%.2f at round %s)" % (u["by_round"][first]["is"], first, u["by_round"][last]["is"], last) if moves(u) else ""
        out.append("- **%s** (at least a quarter off the average of their tier in the middle of a run, 95%% sure): %s." % (what, ", ".join("%s x%.2f%s" % (name(u), u["against_its_like"]["is"], then(u)) for u in some) or "nobody"))
        some = [(u, n) for u in all_ if u["verdict"] != v for n in (first, last) if u["by_round"][n]["verdict"] == v]
        if some:
            out.append("- %s early or late only: %s." % (what, ", ".join("%s x%.2f at round %s" % (name(u), u["by_round"][n]["is"], n) for u, n in some)))
    if "swaps" in a:
        there = {u["kind"]: u["in_good_towns"] for u in all_ if u["level"] == 1}
        up, down = [u for u in by["overpowered"] if there.get(u["kind"], {"low": 0.0})["low"] > 1.0], [u for u in by["underpowered"] if there.get(u["kind"], {"high": 9.0})["high"] < 1.0]
        out.append("- Of these, swapped into good players' towns, for sure above the average there as well: %s; below it: %s. Units good players have plenty of already are worth less as one more." % (", ".join(name(u) for u in up) or "nobody", ", ".join(name(u) for u in down) or "nobody"))
    out.append("- %d of %d are fair within a quarter, %d lean to one side, %d are not settled yet." % (len(by["fair"]), len(all_), len(by["strong"]) + len(by["weak"]), len(by["unclear"])))
    t = {(d["tier"], d["level"]): d for d in a["tiers"]}
    top = max(k for k, _ in t if k)
    if (top, 1) in t:
        out.append("- A copper in tier %d is worth %s of one in tier 1; merged once, tier 1 is worth %s." % (top, x(t[(top, 1)]), x(t[(1, 2)])))
    if a.get("commanders"):
        c = a["commanders"]
        out.append("- In a fight at round 5 %s adds most (as good as %s more copper), %s least (%s)." % (c[0]["name"], pct(c[0]["by_round"]["5"]["is"] - 1), c[-1]["name"], pct(c[-1]["by_round"]["5"]["is"] - 1)))
    for k, v in a.get("merging", {}).items():
        if k in ("room", "full"):
            out.append("- %s a merged house wins %g of %d against %s." % ("With room in the yard" if k == "room" else "In a full yard", v["won"], v["of"], "the %d it was made of" % a["merge"] if k == "room" else "them, with %d more on the plots it frees" % (a["merge"] - 1)))
    y = a.get("yard", {})
    if "front" in y and "neighbours" in y:
        out.append("- A town laid out for neighbours wins %g of %d against the same with none. A town with everybody in his own column wins %g of %d (%s to %s) against the same with front and back changed over." % (y["neighbours"]["won"], y["neighbours"]["of"], y["front"]["won"], y["front"]["of"], pct(y["front"]["low"]), pct(y["front"]["high"])))
    m = a.get("meta", {})
    if m.get("pay"):
        b = m["best"]
        out.append("- Played as well as the search knows how, %s wins %s against the others and %s %s." % (b[0]["name"], pct(b[0]["rate"]), b[-1]["name"], pct(b[-1]["rate"])))
        s = m["beyond_strength"]["sigma"]
        out.append("- Who beats whom %s. What nothing beats, as far as is known, is a mix of %s." % ("follows from who is stronger: no rock, paper, scissors to be seen" if s < 2 else "is more than who is stronger (%.1f sigma)" % s, ", ".join("%s %s" % (p["name"], pct(p["in_the_mix"])) for p in sorted(b, key=lambda p: -p["in_the_mix"]) if p["in_the_mix"] > 0.03)))
    h = a.get("health", {})
    e = h.get("real_towns")
    if e:
        out.append("- Good players' fights: %s." % ended(e))
    t = a.get("tiny")
    if t:
        out.append("- One house against one: %s." % ended(t))
    w = a.get("between", {})
    if "runs" in w:
        out.append("- Whoever lost a round wins the next in %s, whoever won it in %s." % tuple(pct(w["runs"][k]["share"]) for k in ("after_a_loss", "after_a_win")))
        some = w["runs"]["early"]
        if len(some) > 1:
            out.append("- Players who won %d of the first three rounds won %s of those after, players who won %d of them %s." % (some[-1]["won_of_the_first"], pct(some[-1]["later"]["share"]), some[0]["won_of_the_first"], pct(some[0]["later"]["share"])))
    if "rivals" in w:
        out.append("- Against the same rival the winner is another one in the next round in %s." % pct(1.0 - w["rivals"]["same_winner"]["1"]["share"]))
    return out + [""]


def suggest(a):
    """Changes that would bring those out of line back, by how sure and how far off they are."""
    out = ["## Suggested changes", "", "Nothing here is applied. `lab.py whatif` tries one: put it in a file and see before and after on the same fights. All a unit fights with is multiplied, its abilities too, by one over what it is worth: a first guess.", ""]
    use = a.get("meta", {}).get("use", {})
    rows = []
    for u in a["units"]:
        if u["verdict"] in ("overpowered", "underpowered") and "by_merging" not in u:
            v = u["against_its_like"]["is"]
            rows.append((abs(math.log(v)) * min(6.0, abs(u["sigma"])) * (1.0 + 4.0 * use.get(u["base"], 0.0)), ["%s%s" % (u["name"], "" if u["level"] == 1 else ", level %d" % u["level"]), u["verdict"], x(u["against_its_like"]), pct(use.get(u["base"], 0.0)) if use else "", "`%s`" % json.dumps(u["to_try"])]))
    if not rows:
        return out + ["No unit is out of line for sure.", ""]
    return out + table(["Unit", "", "Worth its copper at round %s" % list(a["stages"])[1], "Share of good players' copper (its house)", "To try"], [r for _, r in sorted(rows, key=lambda r: -r[0])])


def simple(a):
    """What could be left out of a game that wants to start simple: rules to learn that are never a question."""
    c = a.get("choices", {})
    if not c.get("commanders"):
        return []
    called = names(a)
    idle = ["%s%s" % (u["name"], " (%s)" % ", ".join(u["tricks"]) if u["tricks"] else "") for u in c["units"] if u["use"] < 0.01]
    pairs = {tuple(sorted((u["name"], called[u["like"][0]]))) + (u["like"][1],) for u in c["units"] if u.get("like") and u["like"][1] >= 0.85}
    out = ["## What could be left out", "", "Rules a player has to learn, and how much good players make of them.", "",
           "- **Units good players leave in the shop** (under 1%% of their copper): %s." % (", ".join(idle) or "none"),
           "- **Units that do the same job** (same tier and column, and good and bad against the same foes: 1 is exactly alike): %s." % (", ".join("%s and %s (%.2f)" % p for p in sorted(pairs, key=lambda p: -p[2])) or "none"), "",
           "How a commander's own best plan does against another commander's plan under the same commander, and how much of what he buys the others buy too. A rule that asks for nothing of its own is about even.", ""]
    rows = []
    for p in c["commanders"]:
        s = p["with_anothers_plan"]
        lent = ["%+.1f%% +- %.1f" % (100 * s["by_the_model"], 196 * s["error"]), "%g of %d" % (s["won"], s["of"]), by(s["lead"], s["lead_error"])] if s else ["", "", ""]
        rows.append((-s["by_the_model"] if s else 0.0, [p["name"], *lent, pct(p["buys_like_others"])]))
    out += table(["Commander", "With another's plan, by the model", "Won with another's plan", "Lead", "Buys what others buy"], [r for _, r in sorted(rows, key=lambda r: r[0])])
    g = c["agree"]
    tiers = " and ".join("%s to %s" % (t[0], t[-1] if t[-1] < 90 else "never") for t in g["tiers"])
    return out + ["The best plans agree on this much: next tiers from round %s; rerolls a round at most %d to %d." % (tiers, g["rolls"][0], g["rolls"][-1]), ""]


def two_ways(a):
    out, n = [], a["merge"]
    rows = lambda m, cases: [[cases.get(k, k), "%g of %d" % (v["won"], v["of"]), "%s to %s" % (pct(v["low"]), pct(v["high"])), by(v["lead"], v["error"])] for k, v in m.items()]
    if a.get("merging"):
        cases = {"room": "%d houses as bought, with room in the yard" % n, "again": "%d houses merged once, with room" % n,
                 "full": "%d houses in a full yard, against 1 and %d more on the plots it frees" % (n, n - 1)}
        out += ["### One merged house or the %d it was made of" % n, "", "The rest of the town the same, everything laid out well. Even would be half.", ""]
        out += table(["Against", "The merged one wins", "", "Lead"], rows(a["merging"], cases))
    if a.get("yard"):
        cases = {"front": "Everybody in his own column, against front and back changed over", "neighbours": "Laid out for neighbours, against the same columns with none"}
        out += ["### Where houses stand", "", "Random towns, the same houses on both sides.", ""] + table(["", "The first wins", "", "Lead"], rows(a["yard"], cases))
    return out


def unit_tables(a):
    stages, fought = list(a["stages"]), "duels" in a
    out = ["## Units", "", "What a copper of each is worth against the average of its tier and level, the best and the worst of them left out, in armies as big as they are at that round (%s copper). "
           "Then how that changes each time the armies double, where it does for sure." % ", ".join("%.0f" % c for c in a["stages"].values()), ""]
    for level in (1, 2):
        some = [u for u in a["units"] if u["level"] == level and "by_merging" not in u]
        there = level == 1 and "swaps" in a
        head = ["Unit"] + ["Round %s" % n for n in stages] + ["At round %s" % stages[1], "Each doubling", "Times seen"] + ["Swapped into good players' towns"] * there + ["Duels won"] * fought
        for t in sorted({u["tier"] for u in some}):
            rows = []
            for u in some:
                if u["tier"] == t:
                    name = u["name"] + (" (`%s`)" % u["kind"] if u["kind"] != u["name"].lower() else "")
                    change = "%s x%.2f" % (moves(u), u["doubling"]["is"]) if moves(u) else ""
                    rows.append([name] + [x(v) for v in u["by_round"].values()] + [u["verdict"], change, u["seen"]] + ([x(u["in_good_towns"])] if there else []) + ([duel(a, u)] if fought else []))
            out += ["### Tier %d, %s" % (t, "as bought" if level == 1 else "merged once"), ""] + table(head, rows)
    rows = [["Tier %d%s" % (t["tier"], "" if t["level"] == 1 else ", merged once") if t["tier"] else t["note"].capitalize(), x(t)] for t in a["tiers"] if t["is"] != 1.0 or t["tier"] != 1]
    out += ["### Tiers and merging", "", "What a copper is worth in the middle of a run, against one in tier 1 as bought.", ""] + table(["Houses", "Worth"], rows)
    odd = [u for u in a["units"] if "by_merging" in u and (u["by_merging"]["low"] > 1.0 or u["by_merging"]["high"] < 1.0)]
    if odd:
        out += ["Merging does more or less for these than for others: %s." % ", ".join("%s %s" % (u["name"], x(u["by_merging"])) for u in odd), ""]
    sure = [v for v in a["variants"] if v["low"] > 1.0]
    if a["variants"]:
        out += ["### Variants", "", "%d of %d pairs are settled: there one variant is better than the other, 95%% sure." % (len(sure), len(a["variants"])), ""]
        out += table(["House", "Better", "Other", "By"], [[v["base"], v["better"], v["other"], x(v)] for v in sure])
    if a.get("duels", {}).get("level_1"):
        called, c = names(a), a["duels"]["counters_in_mixed_towns"]
        kinds = lambda some: ", ".join(called[k] for k in some)
        out += ["### One against one", "", "Only one kind on each side, the same copper, nobody next to his own. Of who counters whom here %s of it is left in mixed towns (%.2f +- %.2f)." % (pct(max(0.0, c[0])), c[0], c[1]), ""]
        out += table(["Unit", "Won", "Does worst against", "Does best against"], [[called[k], "%g of %d" % (v["won"], v["of"]), kinds(v["worst"]), kinds(v["best"])] for k, v in a["duels"]["level_1"].items()])
    return out


def duel(a, u):
    d = a["duels"].get("level_%d" % u["level"], {}).get(u["kind"])
    return "%g/%d" % (d["won"], d["of"]) if d else ""


def commander_tables(a):
    if not a.get("commanders"):
        return []
    sides = {"light": "light units", "far": "units that shoot", "back": "the back column", "front": "the front column", "line": "full lines"}
    rows = []
    for c in a["commanders"]:
        felt = sorted(((abs(math.log(i["is"])), "%s %s" % (sides[s], x(i))) for s, i in c.get("rule_by_house", {}).items() if i["low"] > 1.05 or i["high"] < 0.95), reverse=True)
        rule = [x(c["rule"]), x(c["rule_in_his_towns"]) if c.get("rule_in_his_towns") else "", "; ".join(t for _, t in felt[:2])] if "rule" in c else ["none", "none", ""]
        hero = "%.1f (%.1f to %.1f)" % tuple(c["hero_copper"][k] for k in ("is", "low", "high")) if "hero_copper" in c else "no hero"
        rows.append([c["name"], *rule, hero] + ["x%.2f" % v["is"] for v in c["by_round"].values()])
    out = ["## Commanders", "", "In a fight: what his rule multiplies the strength of a town by, one of houses that do not play to it and the ones built for him; which houses it does most for or against; "
           "and how much copper his hero is worth. Then rule and hero together in a town of any houses, as if it had so many times the copper.", ""]
    return out + table(["Commander", "Rule, any houses", "Rule, his own towns", "Most of all", "Hero, in copper"] + ["Round %s" % n for n in a["commanders"][0]["by_round"]], rows)


def meta_tables(a):
    m = a.get("meta")
    if not m or not m.get("pay"):
        return []
    best, called = m["best"], names(a)
    rows = []
    for p in best:
        plan = p["plan"]
        spent = ", ".join("%s %s" % (called[k], pct(v)) for k, v in list(p["looks"]["kinds"].items())[:4])
        tiers = ", ".join("round %d" % n if n < 90 else "never" for n in plan["tiers"])
        rows.append([p["name"], "%s +- %s" % (pct(p["rate"]), pct(1.96 * p["error"])), "%g of %d" % (p["won"], p["of"]), "%.1f" % p["wins_in_a_run"], pct(p["ends_well"]), "x%.2f" % p["yard"], spent, tiers, plan["rolls"], pct(p["in_the_mix"])])
    out = ["## Ways to play", "", "The best plan the search found for each commander after %d generations, played through the real shop, everybody against everybody at %d rounds. "
           "Before a fight the model told %s of the winners." % (m["generations"], len(best[0]["by_round"]), pct(m["forecasts_right"])), ""]
    out += table(["Commander", "Wins against the others", "Fights won", "Wins in a run", "Runs with %d wins" % m["to_win"], "Copper in the yard, against the usual", "Spent on, from round 6", "Next tiers from", "Rerolls a round, at most", "In the mix nothing beats"], rows)
    if a.get("equals"):
        own = {p["who"]: p["rate"] for p in best}
        rows = [[c["name"], "%g of %d" % (c["won"], c["of"]), "%s (%s to %s)" % (pct(c["share"]), pct(c["low"]), pct(c["high"])), by(c["lead"], c["error"]), pct(own[c["who"]])] for c in a["equals"]]
        out += ["### The same plan for everybody", "", "Everybody against everybody again, but all by the same plan, the best six in turn: what is left between them is rule and hero.", ""]
        out += table(["Commander", "Fights won", "", "Lead", "By his own plan"], rows)
    rows = [[p["name"]] + ["" if q is p else "%s (%s)" % (pct(m["pay"][p["who"]][q["who"]]), m["won"][p["who"]][q["who"]]) for q in best] for p in best]
    out += ["### Who beats whom", "", "Chance of the commander on the left to win, all rounds together (fights won of those played).", ""] + table([""] + [p["name"] for p in best], rows)
    out += ["### By round", ""] + table(["Commander"] + list(best[0]["by_round"]), [[p["name"]] + [pct(v) for v in p["by_round"].values()] for p in best])
    bases = list(dict.fromkeys(u["base"] for u in a["units"]))
    out += ["### What good players buy", "", "Share of the copper that stands in the yards of these players from round 6 on. As much variety as %.1f houses bought alike, of %d; two of them have %s in common." % (m["kinds_worth"], len(bases), pct(m["alike"])), "",
            ", ".join("%s %s" % (called[k], pct(v, 1)) for k, v in m["use"].items()), ""]
    never = [called[b] for b in bases if m["use"].get(b, 0.0) < 0.005]
    return out + (["Hardly ever bought: %s." % ", ".join(never), ""] if never else [])


def between_tables(a):
    w = a.get("between")
    if not w:
        return []
    out = ["## From round to round", ""]
    share = lambda s: "%s (%s to %s)" % (pct(s["share"]), pct(s["low"]), pct(s["high"]))
    if "runs" in w:
        r = w["runs"]
        out += ["%d whole runs of good players, who meet others of about the same record as in the game: %.1f rounds won in each, %s of them with %d wins." % (r["runs"], r["wins"], pct(r["ends_well"]["share"]), a["meta"]["to_win"]), "",
                "- Whoever lost a round wins the next one in %s, whoever won it in %s." % (share(r["after_a_loss"]), share(r["after_a_win"])), ""]
        out += table(["Won of the first three rounds", "Runs", "Won of the rounds after", "Ended with %d wins" % a["meta"]["to_win"]], [[e["won_of_the_first"], e["runs"], share(e["later"]), e["ends_well"]] for e in r["early"]])
    if "rivals" in w:
        r, j = w["rivals"], w["rivals"]["jumps"]
        out += ["The same two players in every round (%d pairs), with nobody's luck in whom he meets:" % r["pairs"], ""] + table(["Rounds later", "The same one wins again"], [[lag, share(s)] for lag, s in r["same_winner"].items() if s["of"]])
        out += ["- **Spikes:** from one round to the next a town commonly moves by x%.2f against the others, up or down, and commonly it is x%.2f from their middle. One step in ten is x%.2f or more upwards." % (j["typical"], j["apart"], j["one_in_ten"]),
                "- **What comes with these:** " + ", ".join("%s in %s (in %s of all steps)" % (k, pct(v[0]), pct(v[1])) for k, v in j["comes_with"].items()) + ".",
                "- **How much of an edge stays:** " + ", ".join("%s after %s round%s" % (pct(max(0.0, v)), k, "" if k == "1" else "s") for k, v in j["keeps"].items()) + ".", ""]
    return out


def health_tables(a):
    h, out = a.get("health", {}), ["## The game itself", ""]
    share = lambda s: "%s (%s to %s)" % (pct(s["share"]), pct(s["low"]), pct(s["high"]))
    if "all" in h:
        out += ["- **Sides:** the left one wins %s of %d fights (%s to %s); %s are draws." % (pct(h["all"]["share"], 1), h["all"]["of"], pct(h["all"]["low"], 1), pct(h["all"]["high"], 1), pct(h["all"]["draws"], 1))]
    j = h.get("stalled", {})
    if j.get("fights"):
        called = names(a)
        out += ["- **The clock:** %d of all %d fights (%s) end by it, %d of them with nobody but healers left on a side. Who is still there: %s." % (j["fights"], j["of"], pct(j["fights"] / j["of"], 1), j["only_healers"], ", ".join("%s in %s (it takes part in %s of all)" % (called.get(w["kind"], w["kind"]), pct(w["left_in"]), pct(w["seen_in"])) for w in j["who"]))]
    if "more_of_the_same" in h:
        out += ["- **Does the better town win?** One with %s more copper beats the same with fewer houses in %s, one with %s more in %s." % tuple(x for e in h["more_of_the_same"] for x in (pct(e["copper"] - 1), share(e)))]
    if "same_again" in h:
        out += ["- **Luck:** with the sides changed over and both yards upside down the same town wins again in %s." % share(h["same_again"])]
    if "real_towns" in h:
        out += ["- **How much is decided before the fight:** of good players' fights more copper alone tells %s of the winners, the strengths above %s." % (pct(h["copper_tells"][0]), pct(h["model_tells_seen"])),
                "- **How soon it is decided:** whoever has more of his army left halfway wins in %s." % share(h["ahead_halfway"])]
        row = lambda name, e: [name, e["fights"], "%.0f" % e["copper"] if "copper" in e else ""] + [pct(e[k]) for k in ("wiped", "time", "draw")] + ["%.0f s" % e["seconds"], "%.0f s" % e["longest"], pct(e["left_of_the_winner"]), pct(e["close"])]
        out += ["", "### How fights end", "", "Good players' towns, round by round" + (", and one house of the first tier against another." if "tiny" in a else "."), ""]
        out += table(["Round", "Fights", "Copper a side", "A side wiped out", "Time up", "A draw", "Length", "The longest", "Left of the winner's army", "Under a fifth left"], [row(e["round"], e) for e in h["by_round"]] + [row("All", h["real_towns"])] + ([row("One house each", a["tiny"])] if "tiny" in a else []))
        cases = {"mirror": "Left side of a town against itself", "anyhow": "As the player put it, against the same houses put down anyhow", "apart": "Against the same with no neighbours, columns kept", "columns": "Against the same with front and back changed over, neighbours kept", "scripted": "Against the game's own scripted player"}
        if h.get("tests"):
            out += ["### The same town, changed", ""] + table(["", "Won", "", "Lead"], [[cases.get(k, k), "%g of %d" % (t["won"], t["of"]), "%s (%s to %s)" % (pct(t["share"]), pct(t["low"]), pct(t["high"])), by(t["lead"], t["error"])] for k, t in h["tests"].items()])
    if a.get("economy"):
        out += ["### Habits", "", "The best plans with one habit changed: what it does to their chance to win a round by the model, and in fights against themselves out of the same shop.", ""] + table(["Habit", "By the model", "Won against the old self", "Lead"], [[e["habit"], "%+.1f%% +- %.1f" % (100 * e["by_the_model"], 196 * e["error"]), "%g of %d" % (e["won"], e["of"]), by(e["lead"], e["lead_error"])] for e in a["economy"]["habits"]])
    if a.get("styles"):
        out += ["### Other styles", "", "The best plans bent to one sort of unit, worth three times as much to them and all others a quarter.", ""] + table(["Going for", "Kinds", "By the model", "Won against the old self", "Lead"], [[s["style"], s["units"], "%+.1f%% +- %.1f" % (100 * s["by_the_model"], 196 * s["error"]), "%g of %d" % (s["won"], s["of"]), by(s["lead"], s["lead_error"])] for s in a["styles"]])
    m, s = a["model"], a.get("swaps")
    out += ["## How far to trust this", ""] + (["- Swapped into good players' towns, units count for %.2f +- %.2f of what they do in random ones, whose strengths told %d of %d winners there." % (s["holds"][0], 1.96 * s["holds"][1], *s["told"])] if s and s["blind"] else [])
    out += ["- Which town of two random ones wins: more copper alone tells %s%s." % (pct(m["copper_tells"]), ", the strengths above %s of fights they have not seen" % pct(m["model_tells"]) if "model_tells" in m else ""),
            "- A neighbour of its faction makes a house worth %s, two %s, three %s. A column off his own changes what a unit is worth by %+.1f%% +- %.1f." % (*(x(m["neighbours"][n]) for n in ("1", "2", "3")), 100 * (math.exp(m["column"][0]) - 1), 196 * m["column"][1]), ""]
    return out

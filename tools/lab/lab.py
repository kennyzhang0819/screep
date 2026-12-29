"""The balance lab: plays rounds by the thousand and says who is too strong, who too weak, and how the game is best played
(docs/balance-lab.md). Python 3 and Godot, nothing else.

    python3 tools/lab/lab.py run --minutes 60          every trial on the game as it is now; again to go on; writes a report
    python3 tools/lab/lab.py balance                   packs, commanders, units and builds against the yardstick, in a few minutes
    python3 tools/lab/lab.py whatif change.json        what a change would do, on the same fights before and after
    python3 tools/lab/lab.py sweep LEVEL_MULT 1.8,2.1,2.5,3     one number of the rules at one value after another
    python3 tools/lab/lab.py compare OLD NEW           two versions that have both been run
    python3 tools/lab/lab.py same OLD NEW              whether two versions fight alike, to the bit
    python3 tools/lab/lab.py check                     whether the lab itself is to be trusted
"""
import argparse, functools, json, os, shutil, sys, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import analysis, balance, check, pool, report, rules, trials, meta, versus
from bench import Bench
from rules import LabError

TRIALS = {t.name: t for t in (trials.Units, trials.Duels, trials.Tiny, trials.Commanders, trials.Merging, trials.Yard, meta.Meta, meta.Table, meta.Equals, meta.Swaps,
    meta.Runs, meta.Rivals, meta.Rematch, meta.Health, meta.Economy, meta.Styles)}


def say(text):
    print(text, flush=True)


def short(path):
    """A path as seen from here, where it can be."""
    try:
        return os.path.relpath(path)
    except ValueError:
        return path


def ruleset(args, what, change=None, label=""):
    """A version by what the person calls it: a ruleset of the lab, "." for the working copy, or a git commit or branch."""
    if change is None and any(r.id.startswith(what) or r.meta.get("label") == what for r in rules.known()) and what != ".":
        return next(r for r in rules.known() if r.id.startswith(what) or r.meta.get("label") == what)
    return rules.freeze(pool.version_of(args.godot), what, change, label)


def load(path):
    try:
        return json.load(open(path, encoding="utf-8"))
    except (OSError, ValueError) as e:
        raise LabError("cannot read the change in %s: %s" % (path, e))


def bench_of(args, r, name="main", look=False):
    # Whether two versions of the scripts fight alike only the scripts can tell.
    by_scripts = args.scripts or name == "same"
    return Bench(args.godot, r, args.jobs, args.seed, say, name, look, functools.partial(pool.Crew, by_scripts=by_scripts))


def run(args):
    r = ruleset(args, args.rules, load(args.change) if args.change else None, args.label)
    say("ruleset %s: %s" % (r.id, r.meta["commit"]))
    b = bench_of(args, r)
    try:
        how = {"units": {"sure": args.sure}, "meta": {"ideas": meta.ideas(ruleset(args, args.ideas).results) if args.ideas else None}}
        some = [TRIALS[t](**how.get(t, {})) for t in (args.only.split(",") if args.only else TRIALS)]
        more = True
        if args.minutes or args.batches:
            more = b.work(some, time.time() + args.minutes * 60 if args.minutes else None, args.batches or None)
    except KeyboardInterrupt:
        say("stopped; the same command goes on from here")
        more = True
    finally:
        b.close()
    paper(b, args.out)
    if not more:
        say("these trials have nothing left to try")


def paper(b, out=None, title="Balance report"):
    """Writes the report and its numbers, beside the results or where asked."""
    a = analysis.analyse(b)
    base = out or os.path.join(rules.HOME, "reports", "%s-%d" % (b.rules.id, b.seed))
    os.makedirs(os.path.dirname(os.path.abspath(base)), exist_ok=True)
    with open(base + ".md", "w", encoding="utf-8", newline="\n") as f:
        f.write(report.write(a, title))
    with open(base + ".json", "w", encoding="utf-8", newline="\n") as f:
        f.write(tidy(a))
    say("report: %s.md" % short(base))
    return a


def tidy(a):
    """The numbers as JSON with a line for each thing, so that two reports can be told apart by diff."""
    line = lambda x: json.dumps(x, separators=(",", ":"))
    out = []
    for k, v in a.items():
        if isinstance(v, list) and v:
            v = "[\n%s]" % ",\n".join(line(x) for x in v)
        elif isinstance(v, dict) and len(v) > 3:
            v = "{\n%s}" % ",\n".join("%s:%s" % (line(x), line(y)) for x, y in v.items())
        else:
            v = line(v)
        out.append("%s:%s" % (line(k), v))
    return "{\n%s\n}\n" % ",\n".join(out)


def report_(args):
    paper(bench_of(args, ruleset(args, args.rules), look=True), args.out, args.title)


def whatif(args):
    """A change is a file laid over the rules, or another version of the game whose code differs."""
    file = os.path.isfile(args.change)
    change = load(args.change) if file or args.change.endswith(".json") else None
    old, new = bench_of(args, ruleset(args, args.rules)), None
    try:
        r = rules.freeze(pool.version_of(args.godot), args.rules if file else args.change, change, args.label or os.path.splitext(os.path.basename(args.change))[0])
        if r.id == old.rules.id:
            raise LabError("that changes nothing")
        new = bench_of(args, r)
        lines, numbers = versus.whatif(old, new, args.minutes, say, time.time, args.units.split(",") if args.units else [])
    finally:
        old.close()
        if new:
            new.close()
    keep("whatif-%s-%s" % (old.rules.id, r.id), "What if: %s" % r.meta["label"].replace("-", " "), ["`%s` against ruleset `%s`." % (json.dumps(change) if change else r.meta["commit"] or args.change, old.rules.id), ""] + lines, dict(numbers, change=change))


def sweep(args):
    """One number of the rules at one value after another, on the same fights."""
    old = bench_of(args, ruleset(args, args.rules))
    news = []
    try:
        if len(old.of(args.trial)) < args.batches:
            t = TRIALS[args.trial]()
            if not t.ready(old):
                raise LabError("%s needs towns of good players: run the lab on these rules for longer first" % args.trial)
            old.work([t], batches=args.batches - len(old.of(args.trial)))
        values = args.values.split(",")
        for v in values:
            r = rules.freeze(pool.version_of(args.godot), args.rules, {"rules": {args.rule: json.loads(v)}})
            news.append(old if r.id == old.rules.id else bench_of(args, r))
        got = versus.sweep(old, news, values, args.trial, args.batches, say)
    finally:
        for b in [old] + [n for n in news if n is not old]:
            b.close()
    lines = ["How often the first of the two towns wins the fights of `%s` on ruleset `%s`, and the lead he has." % (args.trial, old.rules.id), ""]
    lines += ["| %s | %s | Even at |" % (args.rule, " | ".join(values)), "|" + "---|" * (len(values) + 2)]
    for case, c in got.items():
        low, high = min(float(v) for v in values), max(float(v) for v in values)
        even = "%.2f (%.2f to %.2f)" % tuple(c["even_at"]) if c["even_at"] and low - 0.6 * abs(low) < c["even_at"][0] < 2.5 * high else "nowhere near these values"
        lines.append("| %s | %s | %s |" % (case, " | ".join("%g of %d, %+.2f" % (t["won"], t["of"], t["lead"]) for t in c["values"]), even))
    keep("sweep-%s-%s-%s" % (old.rules.id, args.rule, args.trial), "%s at %s" % (args.rule, ", ".join(values)), lines, {"rule": args.rule, "trial": args.trial, "cases": got})


def keep(name, title, lines, numbers):
    say("\n" + "\n".join(lines) + "\n")
    at = os.path.join(rules.HOME, "reports", name)
    os.makedirs(os.path.dirname(at), exist_ok=True)
    with open(at + ".json", "w", encoding="utf-8", newline="\n") as f:
        json.dump(numbers, f, indent=1)
    with open(at + ".md", "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(["# " + title, ""] + lines) + "\n")
    say("kept in %s.md" % short(at))


def compare(args):
    got = []
    for v in (args.old, args.new):
        got.append(analysis.analyse(bench_of(args, ruleset(args, v), look=True), quick=True))
    say("\n".join(versus.compare(*got)))


def list_(args):
    for r in rules.known():
        path = os.path.join(r.results, "answers.jsonl")
        n = sum(1 for _ in open(path, encoding="utf-8")) if os.path.exists(path) else 0
        say("%s  %6d answers  %-14s %s%s" % (r.id, n, r.meta.get("label", ""), r.meta["commit"], "  " + json.dumps(r.meta["change"]) if r.meta.get("change") else ""))


def same(args):
    """Whether two versions fight alike, to the bit: for a change that should only be faster or tidier."""
    versions = [ruleset(args, v) for v in (args.old, args.new)]
    if versions[0].id == versions[1].id:
        say("these are the same rules: nothing in sim/ or data/ differs but words and spacing")
        return
    rows, games = [], []
    for r in versions:
        b = bench_of(args, r, "same")
        try:
            jobs = trials.varied(b, args.fights)
            rows.append(b.crew.play(jobs, b.cost))
            games.append(b.game.info)
        finally:
            b.close()
    apart = [i for i, (x, y) in enumerate(zip(*rows)) if x["print"] != y["print"]]
    units = {h["makes"] for x in rows[0] for t in (x["a"], x["b"]) for h in t["houses"]}
    ms = [sum(x["ms"] for x in some) for some in rows]
    say("%s against %s: %d of %d fights went alike all along (%d units, %d commanders); time %.0f s and %.0f s" % (versions[0].id, versions[1].id, len(jobs) - len(apart), len(jobs), len(units), len({t["who"] for x in rows[0] for t in (x["a"], x["b"])}), ms[0] / 1000, ms[1] / 1000))
    if apart:
        raise LabError("they do not fight alike: fights %s" % ", ".join(str(i + 1) for i in apart[:12]))
    if args.adopt:
        old, new = (r.results for r in versions)
        there = {row["key"] for row in pool.whole_lines(os.path.join(new, "answers.jsonl"))}
        more = [row for row in pool.whole_lines(os.path.join(old, "answers.jsonl"), True) if row["key"] not in there]
        with open(os.path.join(new, "answers.jsonl"), "a", encoding="utf-8", newline="\n") as f:
            f.write("".join(json.dumps(row, separators=(",", ":")) + "\n" for row in more))
        for n in os.listdir(old):
            if n.startswith("journal-main-"):
                shutil.copy(os.path.join(old, n), new)
        say("what is known of the old one now counts for the new: %d answers more" % len(more))


def main():
    p = argparse.ArgumentParser(prog="lab.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--godot", help="the console Godot; else $GODOT, the path, or where winget puts it")
    p.add_argument("--jobs", type=int, default=os.cpu_count() or 2, help="how many fights at a time")
    p.add_argument("--scripts", action="store_true", help="play every fight in Godot, even where rust/ could (docs/rust.md)")
    p.add_argument("--seed", type=int, default=1, help="another seed is another lot of fights")
    sub = p.add_subparsers(dest="do", required=True)
    s = sub.add_parser("run", help="play the trials, and write a report")
    s.add_argument("--minutes", type=float, default=0, help="for so long")
    s.add_argument("--batches", type=int, default=0, help="or for so many lots of fights")
    s.add_argument("--only", help="some of " + ",".join(TRIALS))
    s.add_argument("--sure", type=float, default=0, help="enough of the units trial once every unit is known to within such a factor, as 1.2")
    s.add_argument("--ideas", help="a version whose best plans the search starts from; else it starts from nothing")
    s.add_argument("--rules", default=".", help="a ruleset of the lab, a git commit or branch, or . for the working copy")
    s.add_argument("--change", help="a file with a change to lay over it")
    s.add_argument("--label", default="", help="a name for the ruleset")
    s.add_argument("--out", help="where to write the report, without an ending")
    s.set_defaults(go=run)
    s = sub.add_parser("report", help="write the report again")
    s.add_argument("--rules", default=".")
    s.add_argument("--out")
    s.add_argument("--title", default="Balance report")
    s.set_defaults(go=report_)
    s = sub.add_parser("whatif", help="what would a change do?")
    s.add_argument("change", help="a file: {\"units\": {kind: {...}}, \"houses\": ..., \"commanders\": ..., \"rules\": {NAME: value}}; or, for changed code, a git commit or branch or a folder with the game in it")
    s.add_argument("--units", help="kinds whose worth is to be looked at, if the change does not name them")
    s.add_argument("--minutes", type=float, default=10)
    s.add_argument("--rules", default=".")
    s.add_argument("--label", default="")
    s.set_defaults(go=whatif)
    s = sub.add_parser("sweep", help="one number of the rules at one value after another")
    s.add_argument("rule", help="a constant of sim/rounds_defs.gd, or file.NAME for another in sim/")
    s.add_argument("values", help="with commas between")
    s.add_argument("--trial", default="merging", help="whose fights: merging or yard, or health once there are towns of good players")
    s.add_argument("--batches", type=int, default=2)
    s.add_argument("--rules", default=".")
    s.set_defaults(go=sweep)
    s = sub.add_parser("compare", help="two versions that have both been run")
    s.add_argument("old")
    s.add_argument("new")
    s.set_defaults(go=compare)
    s = sub.add_parser("balance", help="packs, commanders, units and builds against the yardstick, in a few minutes")
    s.add_argument("--rules", default=".")
    s.add_argument("--change", help="a file with a change to lay over it")
    s.add_argument("--ideas", help="the .belief.json of a look at other rules, for the players to start from")
    s.add_argument("--effort", type=float, default=1.0, help="times as many fights")
    s.add_argument("--parts", default="lent,units,builds", help="some of lent,units,builds; packs, commanders and their pairs always come")
    s.add_argument("--heroes", action="store_true", help="every hero with his own pack alone, as the game offers them; `--parts units,rule` for what each unit and each rule is worth")
    s.add_argument("--unchecked", action="store_true", help="also where the port has not been held against these scripts")
    s.add_argument("--label", default="")
    s.add_argument("--out", help="where to write it, without an ending")
    s.set_defaults(go=lambda args: balance.run(args, say, load(args.change) if args.change else None, pool.version_of(args.godot)))
    s = sub.add_parser("rules", help="list the rulesets there are")
    s.set_defaults(go=list_)
    s = sub.add_parser("check", help="is the lab itself to be trusted?")
    s.add_argument("--quick", action="store_true", help="well under a minute, for the tests")
    s.add_argument("--rules", default=".")
    s.set_defaults(go=lambda args: check.run(args, bench_of, ruleset, say, TRIALS))
    s = sub.add_parser("same", help="do two versions fight alike, to the bit?")
    s.add_argument("old")
    s.add_argument("new")
    s.add_argument("--fights", type=int, default=45)
    s.add_argument("--adopt", action="store_true", help="if so, let what was played with the old one count for the new")
    s.set_defaults(go=same)
    args = p.parse_args()
    try:
        args.godot = pool.find_godot(args.godot)
        args.go(args)
    except LabError as e:
        sys.exit("lab: %s" % e)


if __name__ == "__main__":
    main()

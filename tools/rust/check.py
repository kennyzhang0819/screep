#!/usr/bin/env python3
"""Holds the fight and the shop in rust/ against the game's scripts (docs/rust.md): the same random fights by both, everything about every body, shot
and zone after every tick, on the arena and on copies of it with rock in the way. If all of it is the same it says so in
rust/checked.json, and the balance lab plays its fights with that build until the scripts or the port change. Some of the copies have
every number of the rules changed at once, since the lab tries others with nobody looking, and some have the abilities of the units dealt out anew, since
any unit may have any of them. The lab's player goes shopping by random plans
in both as well, there too, and every town and copper he ends up with is compared.

    python3 tools/rust/check.py [--fights 72] [--seed N] [--godot PATH] [--jobs N] [--no-build]

Two to four minutes on four cores. Rules that seldom matter may slip through one run: every run plays other fights, and rust/checked.json
counts them all. Needs Rust (rustup.rs), Python 3 and Godot."""
import argparse, json, os, random, re, shutil, subprocess, sys, tempfile, time

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "lab"))
import fast, pool, rules  # noqa: E402

ROCKS = ("scattered", "dense", "shut in", "gaps")
OTHERS = 4  # copies with other numbers
MOVED = 4  # copies in which the abilities are dealt out anew
LEAST = {"COLS": 4, "ROWS": 4, "MERGE": 3, "LEVELS": 3}  # or the towns of jobs.py would not be fair


FIXED = []  # numbers of a grid that its towns hang on


def rocks(kind, rows, rng):
    """The ground of the arena with rock in the way."""
    g = [list(r) for r in rows]
    high, wide = len(g), len(g[0])
    inner = [(x, y) for y in range(1, high - 1) for x in range(2, wide - 2)]
    if kind in ("scattered", "dense"):
        some = rng.sample(inner, 50 if kind == "scattered" else len(inner) // 5)
    elif kind == "shut in":  # some of them round the middle, where everybody is to be able to get
        at = [(wide // 2, high // 2)] + [(rng.randrange(5, wide - 5), rng.randrange(3, high - 3)) for _ in range(6)]
        some = [(x, y) for cx, cy in at for x, y in inner if max(abs(x - cx), abs(y - cy)) == 2]
    else:
        some = [(x, y) for x in (22, 27, 33) for gap in [rng.randrange(2, high - 2)] for y in range(1, high - 1) if y != gap]
    for x, y in some:
        g[y][x] = "#"
    return ["".join(r) for r in g]


def renumber(at, numbers, rng):
    """Gives every number of the rules another value, in the scripts of a copy."""
    for file, path, v in numbers:
        p = os.path.join(at, "sim", file + ".gd")
        text = open(p, encoding="utf-8").read()
        name, *way = path.split(".")
        if name in FIXED:
            continue
        i = re.search(r"^(?:const|static var) %s\b[^=]*=" % name, text, re.M).end()
        for k in way:
            i = text.index('"%s":' % k, i) + len(k) + 3
        old = re.compile(r"\s*([-+0-9.eE]+)").match(text, i)
        if "." in old[1]:
            new = repr(round(v * rng.uniform(0.75, 1.3), 4))
        else:
            least = LEAST.get(name, 1)
            new = str(max(least, int(v) + rng.choice((-1, 0, 1)) if v < 20 else round(v * rng.uniform(0.8, 1.2))))
        open(p, "w", encoding="utf-8", newline="\n").write(text[:old.start(1)] + new + text[old.end(1):])
    return at


def deal(at, rng):
    """Gives units of the pool abilities of others, up to three each: an entry has to do the same whoever has it (docs/units/kits.md)."""
    folder = os.path.join(at, "data", "squad", "packs")
    files = {f: json.load(open(os.path.join(folder, f), encoding="utf-8")) for f in sorted(os.listdir(folder))}
    pooled = json.load(open(os.path.join(at, "data", "rounds", "houses.json"), encoding="utf-8"))
    units = [(k, s, part == "variants") for d in files.values() for part in ("units", "variants") for k, s in d.get(part, {}).items() if k in pooled]
    all_there_are = [a for _, s, _ in units for a in s.get("abilities") or ([s["ability"]] if s.get("ability") else [])]
    for _, s, path in units:
        some = {a["name"]: a for a in rng.sample(all_there_are, rng.randint(0, 3))}
        s.pop("ability", None)
        s.pop("abilities", None)
        if some:
            s.update({"abilities": list(some.values())} if len(some) > 1 or rng.random() < 0.5 else {"ability": list(some.values())[0]})
        elif path:
            s["ability"] = None
    for f, d in files.items():
        json.dump(d, open(os.path.join(folder, f), "w", encoding="utf-8"))
    return at


def reshop(at, rng):
    """Other prices, and commanders who have the rules of others as well."""
    p = os.path.join(at, "sim", "rounds_defs.gd")
    text = open(p, encoding="utf-8").read()
    for name, new in (("INCOME", rng.randint(6, 16)), ("PRICE", rng.randint(1, 5)), ("REROLL", rng.randint(0, 3)), ("SHOP", rng.randint(2, 8)), ("TIERS", rng.randint(2, 5)), ("TIER_STEP", rng.randint(1, 12)), ("TIER_ROUND", rng.randint(0, 6)), ("TIER_SCOUT", rng.randint(0, 4))):
        text, n = re.subn(r"^(const %s := )(\{[^}]*\}|\d+)" % name, lambda m: m[1] + str(new), text, flags=re.M)
        if n != 1:
            sys.exit("%s is not where it was" % name)
    open(p, "w", encoding="utf-8", newline="\n").write(text)
    p = os.path.join(at, "data", "rounds", "commanders.json")
    who = json.load(open(p, encoding="utf-8"))
    for c in who.values():
        for k, v in (("steals", rng.randint(1, 3)), ("fee", rng.randint(0, 2)), ("repeats", rng.randint(1, 3)), ("free_rolls", rng.randint(1, 3)), ("income", rng.randint(1, 3)), ("rewards", rng.randint(0, 2)), ("hoard", rng.randint(2, 9)), ("line", 0.35)):
            if rng.random() < 0.3:
                c.setdefault(k, v)
    json.dump(who, open(p, "w", encoding="utf-8"))
    p = os.path.join(at, "data", "rounds", "houses.json")
    houses = json.load(open(p, encoding="utf-8"))
    packs = os.path.join(at, "data", "rounds", "packs.json")
    packed = json.load(open(packs, encoding="utf-8"))
    for shop in [houses] + [x["houses"] for x in packed.values()]:
        known = set()
        for h in shop.values():
            if "tier" in h and h["tier"] in known:  # one of every tier stays, or there would be nobody to offer
                h["tier"] = rng.choice((h["tier"], h["tier"], 1, 2, 3))
            known.add(h.get("tier"))
    for h in houses.values():
        h["scout"] = rng.random() < 0.1
    json.dump(houses, open(p, "w", encoding="utf-8"))
    json.dump(packed, open(packs, "w", encoding="utf-8"))
    return at


GRID = {}  # laid over every copy
WITH = []  # and what jobs.py is told of it


def lay_grid(at):
    if GRID:
        for p, text in rules.patch(rules.read(at), GRID).items():
            open(os.path.join(at, p), "w", encoding="utf-8", newline="\n").write(text)


def copy_with(kind, at, rng):
    """A copy of all that a fight needs, on other ground if `kind` is one of ROCKS."""
    for part in ("sim", "data", os.path.join("tools", "lab"), os.path.join("tools", "rust")):
        shutil.copytree(os.path.join(ROOT, part), os.path.join(at, part), ignore=shutil.ignore_patterns("__pycache__"))
    lay_grid(at)
    with open(os.path.join(at, "project.godot"), "w") as f:
        f.write("config_version=5\n\n[application]\n\nconfig/name=\"rocks\"\n")
    if kind not in ROCKS:
        return at
    path = os.path.join(at, "data", "missions", "maps", "arena.json")
    land = json.load(open(path, encoding="utf-8"))
    land["ground"] = rocks(kind, land["ground"], rng)
    json.dump(land, open(path, "w", encoding="utf-8"))
    return at


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--fights", type=int, default=120, help="a quarter of them among rock, a quarter with other numbers, a quarter with abilities dealt out anew")
    p.add_argument("--seed", type=int, default=None, help="other fights every time, unless this is given")
    p.add_argument("--godot")
    p.add_argument("--grid", help="another grid of data/rounds/grids.json, on all of the lands; it is only looked at, checked.json stays as it is")
    p.add_argument("--jobs", type=int, default=os.cpu_count() or 2)
    p.add_argument("--no-build", action="store_true")
    args = p.parse_args()
    if args.grid:
        GRID.update({k: v for k, v in json.load(open(os.path.join(ROOT, "data", "rounds", "grids.json"), encoding="utf-8"))[args.grid].items() if k != "note"})
        WITH.append("grid=" + args.grid)
        LEAST.update({k: v for k, v in GRID["rules"].items() if k in LEAST})
        FIXED.extend(("COLS", "ROWS", "LEVELS", "LAST_COPIES"))
    seed = args.seed if args.seed is not None else random.randrange(10 ** 6)
    godot = pool.find_godot(args.godot)
    if not args.no_build and subprocess.run(["cargo", "build", "--release", "--workspace", "-q"], cwd=fast.HOME).returncode:
        sys.exit("rust/ does not build")
    built, scripts = fast.port(), fast.scripts_of(ROOT)
    ask = lambda *what: subprocess.run([fast.PROGRAM, *what], capture_output=True, text=True)
    kinds = ask(ROOT, "ported").stdout
    pooled = json.load(open(os.path.join(ROOT, "data", "rounds", "houses.json"), encoding="utf-8"))
    missing = sorted(set(pooled) - set(kinds.split()))
    if missing:
        print("not ported: " + ", ".join(missing))
    rng = random.Random(seed)
    home = tempfile.mkdtemp(prefix="screep-rust-")
    try:
        # A land, its fights, and how many: whole towns of the pool are made by jobs.py.
        lands = [("the arena", ROOT if not args.grid else copy_with("", os.path.join(home, "plain"), rng), args.fights - args.fights // 4 * 3)]
        lands += [(k, copy_with(k, os.path.join(home, "land%d" % i), rng), max(1, args.fights // 4 // len(ROCKS))) for i, k in enumerate(ROCKS)]
        numbers = json.loads(ask(ROOT, "numbers").stdout)
        for i in range(OTHERS):
            at = renumber(copy_with("", os.path.join(home, "other%d" % i), rng), numbers, rng)
            if fast.scripts_of(at) != scripts:
                sys.exit("a copy with other numbers is taken for other scripts")
            lands.append(("numbers %d" % (i + 1), at, max(1, args.fights // 4 // OTHERS)))
        for i in range(MOVED):
            lands.append(("moved %d" % (i + 1), deal(copy_with("", os.path.join(home, "moved%d" % i), rng), rng), max(1, args.fights // 4 // MOVED)))
        # Shopping, on the same lands but those with rock, and on more with other prices.
        stalls = [land[:2] for land in lands if land[0] not in ROCKS and not land[0].startswith("moved")] + [("prices %d" % (i + 1), reshop(copy_with("", os.path.join(home, "shop%d" % i), rng), rng)) for i in range(OTHERS)]
        waiting, crew, began = [], [], time.time()
        for i, (name, land) in enumerate(stalls):
            at = os.path.join(home, "stall%d" % i)
            os.makedirs(at)
            open(os.path.join(at, "jobs"), "w").write(subprocess.run([sys.executable, os.path.join(ROOT, "tools", "rust", "jobs.py"), str(args.fights), str(seed + 50 + i), "shop", *WITH], input=kinds, capture_output=True, text=True, check=True).stdout)
            waiting.append(["res://tools/lab/worker.gd", land, os.path.join(at, "jobs"), os.path.join(at, "game")])
        for i, (name, land, n) in enumerate(lands):
            at = os.path.join(home, "traces%d" % i)
            os.makedirs(at)
            jobs = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "rust", "jobs.py"), str(n), str(seed + i), *WITH], input=kinds, capture_output=True, text=True, check=True).stdout
            open(os.path.join(at, "jobs"), "w").write(jobs)
            of = min(n, args.jobs * 2)
            waiting += [["res://tools/rust/trace.gd", land, os.path.join(at, "jobs"), at, str(part), str(of)] for part in range(of)]
        while waiting or crew:
            while waiting and len(crew) < args.jobs:
                script, land, *rest = waiting.pop(0)
                log = open(os.path.join(home, "log%d" % len(waiting)), "w")
                crew.append((subprocess.Popen([godot, "--headless", "--path", land, "-s", script, "--", *rest], stdout=log, stderr=log), log))
            for c in crew[:]:
                if c[0].poll() is not None:
                    crew.remove(c)
                    c[1].close()
                    if c[0].returncode:
                        sys.exit("the game could not play its share:\n" + open(c[1].name).read()[-2000:])
            time.sleep(0.05)
        fine = not missing
        for i, (name, land, n) in enumerate(lands):
            at = os.path.join(home, "traces%d" % i)
            got = ask(land, "compare", os.path.join(at, "jobs"), at)
            print("%-10s %s" % (name, (got.stdout + got.stderr).strip().replace("\n", "\n           ")))
            fine = fine and got.returncode == 0
        # And what the lab is told about a fight, by its own worker and by the program.
        at = os.path.join(home, "answers")
        os.makedirs(at)
        n = max(4, args.fights // 10)
        open(os.path.join(at, "jobs"), "w").write(subprocess.run([sys.executable, os.path.join(ROOT, "tools", "rust", "jobs.py"), str(n), str(seed + 99), *WITH], input=kinds, capture_output=True, text=True, check=True).stdout)
        subprocess.run([godot, "--headless", "--path", lands[0][1], "-s", "res://tools/lab/worker.gd", "--", os.path.join(at, "jobs"), os.path.join(at, "game")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        ask(lands[0][1], "fights", os.path.join(at, "jobs"), os.path.join(at, "rust"))
        got = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "rust", "same.py"), os.path.join(at, "game"), os.path.join(at, "rust")], capture_output=True, text=True)
        print("%-10s %s" % ("answers", (got.stdout + got.stderr).strip()))
        fine = fine and got.returncode == 0
        for i, (name, land) in enumerate(stalls):
            at = os.path.join(home, "stall%d" % i)
            ask(land, "fights", os.path.join(at, "jobs"), os.path.join(at, "rust"))
            got = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "rust", "same.py"), os.path.join(at, "game"), os.path.join(at, "rust")], capture_output=True, text=True)
            print("shopping, %-10s %s" % (name, (got.stdout + got.stderr).strip()))
            fine = fine and got.returncode == 0
        print("%.0f s, --seed %d" % (time.time() - began, seed))
    finally:
        shutil.rmtree(home, ignore_errors=True)
    if not fine:
        sys.exit("rust/ and the scripts do not play alike: the balance lab goes on with Godot")
    if args.grid:
        return print("all the same on the grid %s" % args.grid)
    seen = fast.checked()
    now = {"port": built, "scripts": scripts, "lab": fast.lab(), "shop": fast.shop_of(ROOT), "player": fast.player()}
    before = seen.get(fast.MACHINE, {})
    # The more fights the same two have been held against each other in, the better: every run brings others.
    known = before.get("fights", 0) if all(before.get(k) == v for k, v in now.items()) else 0
    seen[fast.MACHINE] = dict(now, fights=known + sum(n for _, _, n in lands))
    with open(fast.CHECKED, "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(seen, indent="\t", sort_keys=True) + "\n")
    print("all the same: the balance lab plays its fights with rust/ from now on, on a %s" % fast.MACHINE)


if __name__ == "__main__":
    main()

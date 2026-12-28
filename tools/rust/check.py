#!/usr/bin/env python3
"""Holds the fight in rust/ against the game's scripts (docs/rust.md): the same random fights by both, everything about every body, shot
and zone after every tick, on the arena and on copies of it with rock in the way. If all of it is the same it says so in
rust/checked.json, and the balance lab plays its fights with that build until the scripts or the port change.

    python3 tools/rust/check.py [--fights 72] [--seed N] [--godot PATH] [--jobs N] [--no-build]

About two minutes on four cores. Needs Rust (rustup.rs), Python 3 and Godot."""
import argparse, json, os, random, shutil, subprocess, sys, tempfile, time

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "lab"))
import fast, pool  # noqa: E402

ROCKS = ("scattered", "dense", "shut in", "gaps")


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


def copy_with(kind, at, rng):
    """A copy of all that a fight needs, on other ground."""
    for part in ("sim", "data", os.path.join("tools", "lab"), os.path.join("tools", "rust")):
        shutil.copytree(os.path.join(ROOT, part), os.path.join(at, part), ignore=shutil.ignore_patterns("__pycache__"))
    with open(os.path.join(at, "project.godot"), "w") as f:
        f.write("config_version=5\n\n[application]\n\nconfig/name=\"rocks\"\n")
    path = os.path.join(at, "data", "missions", "maps", "arena.json")
    land = json.load(open(path, encoding="utf-8"))
    land["ground"] = rocks(kind, land["ground"], rng)
    json.dump(land, open(path, "w", encoding="utf-8"))
    return at


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--fights", type=int, default=72, help="a third of them among rock")
    p.add_argument("--seed", type=int, default=None, help="other fights every time, unless this is given")
    p.add_argument("--godot")
    p.add_argument("--jobs", type=int, default=os.cpu_count() or 2)
    p.add_argument("--no-build", action="store_true")
    args = p.parse_args()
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
        lands = [("the arena", ROOT, args.fights - args.fights // 3)]
        lands += [(k, copy_with(k, os.path.join(home, "land%d" % i), rng), max(1, args.fights // 3 // len(ROCKS))) for i, k in enumerate(ROCKS)]
        waiting, crew, began = [], [], time.time()
        for i, (name, land, n) in enumerate(lands):
            at = os.path.join(home, "traces%d" % i)
            os.makedirs(at)
            jobs = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "rust", "jobs.py"), str(n), str(seed + i)], input=kinds, capture_output=True, text=True, check=True).stdout
            open(os.path.join(at, "jobs"), "w").write(jobs)
            of = min(n, args.jobs * 2)
            waiting += [(land, at, part, of) for part in range(of)]
        while waiting or crew:
            while waiting and len(crew) < args.jobs:
                land, at, part, of = waiting.pop(0)
                log = open(os.path.join(at, "log%d" % part), "w")
                crew.append((subprocess.Popen([godot, "--headless", "--path", land, "-s", "res://tools/rust/trace.gd", "--", os.path.join(at, "jobs"), at, str(part), str(of)], stdout=log, stderr=log), log))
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
        print("%.0f s, --seed %d" % (time.time() - began, seed))
    finally:
        shutil.rmtree(home, ignore_errors=True)
    if not fine:
        sys.exit("rust/ and the scripts do not fight alike: the balance lab goes on with Godot")
    seen = fast.checked()
    seen[fast.MACHINE] = {"port": built, "scripts": scripts, "fights": sum(n for _, _, n in lands), "seed": seed}
    with open(fast.CHECKED, "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(seen, indent="\t", sort_keys=True) + "\n")
    print("all the same: the balance lab plays its fights with rust/ from now on, on a %s" % fast.MACHINE)


if __name__ == "__main__":
    main()

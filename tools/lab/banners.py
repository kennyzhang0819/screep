"""How hard the run with banners is (docs/banners.md), without Godot for the fights: scripted players go shopping through whole runs, and in each round one has several
armies to choose from and takes one that wins, as in answers.py. They shop by tier and a taste, so they are weaker than those of answers.py: hold the
number against the same kind of player in the run with a grid (--grid).

    python3 tools/lab/banners.py [--runs 12] [--of 1,3] [--seed 5] [--swells] [--grid]          half a minute

--runs is of every hero."""
import argparse, collections, json, os, statistics, subprocess, tempfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
GODOT = os.environ.get("GODOT", "godot")
STAGES, LIVES, TURNS = 15, 3, 17
WANT = [1.0, 0.97, 0.93, 0.9, 0.78, 0.94, 0.92, 0.9, 0.9, 0.75, 0.94, 0.92, 0.9, 0.88, 0.7]  # the best of three: nearly everybody gets going, and the bosses are the hardest


def godot(*args):
    return subprocess.Popen([GODOT, "--headless", "--path", ROOT, "-s", "res://tools/lab/banners.gd", "--", *map(str, args)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def lines(path):
    return [json.loads(l) for l in open(path, encoding="utf-8")]


def fights(at, jobs):
    with open(os.path.join(at, "jobs"), "w", encoding="utf-8") as f:
        f.writelines(json.dumps(j) + "\n" for j in jobs)
    subprocess.run([os.path.join(ROOT, "rust", "target", "release", "screep-fight"), ROOT, "fights", os.path.join(at, "jobs"), os.path.join(at, "out")], check=True, capture_output=True)
    return lines(os.path.join(at, "out"))


def tune(at, runs, k, swells):
    """Halves what is left between too weak and too strong a few times. Who has lost a fight by the middle of a run comes to a round a turn late."""
    low, high = [0.1] * STAGES, [1.4] * STAGES
    for step in range(6):
        now = [round((x * y) ** 0.5, 3) for x, y in zip(low, high)]
        godot(os.path.join(at, "foes"), "foes", "strength=" + ",".join(map(str, now)), *["swells"] * swells).wait()
        jobs, about = [], []
        for f in lines(os.path.join(at, "foes")):
            for i, (_, towns, n) in enumerate(runs):
                if (i + n) % 2 == f["i"]:
                    turn = f["n"] - 1 + (f["n"] > 4 and i // 2 % 2)
                    jobs += [{"do": "fight", "a": towns[j][turn], "b": f["army"], "seed": 1} for j in range(k)]
                    about.append(f["n"])
        rows, won = fights(at, jobs), collections.defaultdict(list)
        for n, stage in enumerate(about):
            won[stage].append(any(r["r"] > 0 for r in rows[n * k:n * k + k]))
        rate = [statistics.fmean(won[n + 1]) for n in range(STAGES)]
        print(" ".join("%.2f:%.0f%%" % (s, 100 * r) for s, r in zip(now, rate)), flush=True)
        for n in range(STAGES):
            if rate[n] >= WANT[n]:
                low[n] = now[n]
            else:
                high[n] = now[n]
    print(json.dumps([round(x, 2) for x in low]))


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--runs", type=int, default=12)
    a.add_argument("--of", default="1,3")
    a.add_argument("--seed", type=int, default=5)
    a.add_argument("--swells", action="store_true")
    a.add_argument("--grid", action="store_true")
    a.add_argument("--tune", action="store_true", help="says how strong the army of each round has to be for WANT, for data/rounds/banners.json")
    a = a.parse_args()
    many = [int(k) for k in a.of.split(",")]
    with tempfile.TemporaryDirectory() as at:
        crew = [godot(os.path.join(at, "foes"), "foes", *["swells"] * a.swells)]
        parts = os.cpu_count() or 2
        each = -(-a.runs * max(many) // parts)
        crew += [godot(os.path.join(at, "p%d" % i), each, a.seed * 100 + i, *["swells"] * a.swells, *["grid"] * a.grid) for i in range(parts)]
        for c in crew:
            c.wait()
        foes = collections.defaultdict(list)
        for f in lines(os.path.join(at, "foes")):
            foes[f["n"]].append((f["name"], f["grid" if a.grid else "army"]))
        by = collections.defaultdict(list)
        for i in range(parts):
            for p in lines(os.path.join(at, "p%d" % i)):
                by[p["who"]].append(p["towns"])
        runs = [(w, t[k * max(many):(k + 1) * max(many)], k) for w, t in by.items() for k in range(len(t) // max(many))]
        if a.tune:
            return tune(at, runs, max(many), a.swells)
        for k in many:
            won, lost, first, army = [0] * len(runs), [0] * len(runs), collections.defaultdict(list), collections.defaultdict(list)
            for turn in range(TURNS):
                on = [i for i in range(len(runs)) if won[i] < STAGES and lost[i] < LIVES]
                his = lambda i: foes[won[i] + 1][(runs[i][2] + won[i] * 7) % len(foes[won[i] + 1])]
                rows = fights(at, [{"do": "fight", "a": runs[i][1][j][turn], "b": his(i)[1], "seed": 1} for i in on for j in range(k)])
                bad = [r["error"] for r in rows if "error" in r]
                if bad:
                    raise SystemExit(bad[0])
                for n, i in enumerate(on):
                    good = any(r["r"] > 0 for r in rows[n * k:n * k + k])
                    first[won[i] + 1].append(good)
                    army["%d %s" % (won[i] + 1, his(i)[0])].append(good)
                    won[i], lost[i] = won[i] + good, lost[i] + (not good)
            share = lambda l: "%.0f%%" % (100 * statistics.fmean(l))
            print("\nBest of %d: %s of %d runs won, %.1f of %d armies beaten" % (k, share([w >= STAGES for w in won]), len(runs), statistics.fmean(won), STAGES))
            print("fights won by round: " + ", ".join("%d %s" % (n, share(first[n])) for n in sorted(first)))
            print("runs won by hero: " + ", ".join("%s %s" % (h, share([w >= STAGES for w, x in zip(won, runs) if x[0] == h])) for h in by))
            if k == max(many):
                print("by army: " + ", ".join("%s %s" % (n, share(v)) for n, v in army.items()))


if __name__ == "__main__":
    main()

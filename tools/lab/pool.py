"""Playing fights by the thousand: finds Godot, hands jobs to several of them at once, and keeps every answer in a file. A job is
plain data and its answer always the same, so nothing is played twice and a trial that was cut off goes on where it was."""
import glob, json, os, shutil, subprocess, time

import fast
from rules import LabError, bare, digest, scripts

STARTS = 0.8  # seconds a Godot takes to start
LOT = 4.0  # seconds of fights that rust/ is given at a time
CHUNK, LEAST = 24.0, 2.0  # seconds of work one is given at a time, about: at most, and near the end of a lot


def find_godot(given=None):
    """The console Godot: what was given, $GODOT, one on the path, or where winget puts it (CLAUDE.md)."""
    spots = [given, os.environ.get("GODOT"), shutil.which("godot"), shutil.which("godot4")]
    spots += sorted(glob.glob(os.path.join(os.environ.get("LOCALAPPDATA", "-"), "Microsoft", "WinGet", "Packages", "GodotEngine.GodotEngine_*", "Godot_v4*console.exe")))
    for p in spots:
        if p and (os.path.isfile(p) or shutil.which(p)):
            return p
    raise LabError("no Godot found: give it with --godot PATH or in $GODOT")


def version_of(godot):
    got = subprocess.run([godot, "--version"], capture_output=True, text=True).stdout.strip().splitlines()
    if not got:
        raise LabError("%s does not say which version it is" % godot)
    return got[-1]


def whole_lines(path, look=False):
    """The records of a file that is only ever added to. A last line that was cut off is taken away, or the next would hang on to
    it; but not with `look`, for somebody may be writing it."""
    if not os.path.exists(path):
        return []
    with open(path, "rb" if look else "rb+") as f:
        text = f.read()
        end = text.rfind(b"\n") + 1
        if end < len(text) and not look:
            f.truncate(end)
    return [json.loads(line) for line in text[:end].splitlines()]


def drop(path):
    """Takes a file away; one that Windows still holds on to goes the next time."""
    try:
        os.remove(path)
    except OSError:
        pass


class Store:
    """The answers of one ruleset, by the key of their job. A line of JSON each, only ever added to."""

    def __init__(self, rules, look=False):
        """With `look` it is only read, even while somebody else is adding to it."""
        self.dir, self.look, self.lock = rules.results, look, None
        self.tmp = os.path.join(self.dir, "tmp")
        os.makedirs(self.tmp, exist_ok=True)
        self.path = os.path.join(self.dir, "answers.jsonl")
        if look:
            self.rows = {r["key"]: r for r in whole_lines(self.path, True)}
            return
        self._lock()
        self.rows = {r["key"]: r for r in whole_lines(self.path)}
        # What was played when the last run was cut off.
        for name in sorted(os.listdir(self.tmp)):
            asked = os.path.join(self.tmp, name[:-4] + ".jobs.json")
            if name.endswith(".out") and os.path.exists(asked):
                self.take(os.path.join(self.tmp, name), json.load(open(asked, encoding="utf-8")))
        for name in os.listdir(self.tmp):
            drop(os.path.join(self.tmp, name))

    def _lock(self):
        self.lock = open(os.path.join(self.dir, "lock"), "w")
        try:
            if os.name == "nt":
                import msvcrt
                msvcrt.locking(self.lock.fileno(), msvcrt.LK_NBLCK, 1)
            else:
                import fcntl
                fcntl.flock(self.lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError:
            raise LabError("another lab is at work on these rules (%s)" % self.dir)

    def take(self, path, jobs, into=None):
        """Moves the whole lines of a worker's file over, each with the job it answers; or only gives them to `into`."""
        new, got = [], 0
        for line in open(path, encoding="utf-8"):
            if line.endswith("\n"):
                row = json.loads(line)
                if "error" in row or row["key"] not in jobs:
                    continue
                got += 1
                if into is not None:
                    into[row["key"]] = row
                elif row["key"] not in self.rows:
                    row.update(jobs[row["key"]])
                    self.rows[row["key"]] = row
                    new.append(json.dumps(row, separators=(",", ":")))
        if new:
            with open(self.path, "a", encoding="utf-8", newline="\n") as f:
                f.write("\n".join(new) + "\n")
        return got

    def close(self):
        if self.lock:
            self.lock.close()


class Crew:
    """Several Godots at work on one ruleset."""

    def __init__(self, godot, rules, store, size, say=print, by_scripts=False):
        """With `by_scripts` the game plays every fight itself, even where rust/ could."""
        self.fast = "" if by_scripts else fast.why_not(rules.dir)
        if self.fast:
            say("fights are played by Godot: %s (docs/rust.md)" % self.fast)
        self.fast = not self.fast and not by_scripts
        no_shop = fast.why_no_shop(rules.dir) if self.fast else ""
        if no_shop:
            say("build phases are played by Godot: %s (docs/rust.md)" % no_shop)
        self.lots = [("fight",)] * self.fast + [("run", "settle")] * (self.fast and not no_shop)  # what rust/ does
        self.quick = {lot: 0.02 for lot in self.lots}  # seconds in rust/ for one of a guess, on one core
        self.godot, self.rules, self.store, self.size, self.say = godot, rules, store, size, say
        self.worker = rules.install()
        texts = {p: bare(p, t) for p, t in scripts().items()}
        # An answer hangs on the script that worked it out too.
        self.stamps = {"fight": digest(texts["fight.gd"]), "info": digest(texts["worker.gd"]), "run": digest(texts["player.gd"]), "settle": digest(texts["player.gd"]), "scripted": digest("2")}
        self.pace = 1.0  # seconds here for one of a guess
        self.count = 0
        self.busy = 0.0  # seconds of Godot so far
        self.passing = None  # answers nobody keeps, while they are wanted

    def key(self, job):
        return digest(self.stamps[job["do"]], json.dumps(job, sort_keys=True, separators=(",", ":")))[:16]

    def play(self, jobs, guess=lambda job: 5.0, until=None, keep=True):
        """The answers to a list of jobs in their order, or None when `until` (a time) came first. With `keep` off they are not
        written down, for what is quicker done again than read."""
        keep = keep and not self.store.look
        keys = [self.key(j) for j in jobs]
        self.passing = {} if not keep else None
        todo = {k: j for k, j in zip(keys, jobs) if not keep or k not in self.store.rows}
        costs = {k: guess(j) for k, j in todo.items()}
        if self.fast and not self._quickly(todo, costs, until):
            return None
        order = sorted(todo, key=lambda k: -costs[k])
        crew = []
        try:
            while order or crew:
                late = until is not None and time.time() >= until
                while order and len(crew) < self.size and not late:
                    most = max(LEAST, min(CHUNK, sum(costs[k] for k in order) * self.pace / (self.size * 2.0)))
                    part, sum_of = [], 0.0
                    while order and (not part or sum_of + costs[order[0]] * self.pace <= most):
                        k = order.pop(0)
                        part.append(k)
                        sum_of += costs[k] * self.pace
                    crew.append(self._start({k: todo[k] for k in part}, sum(costs[k] for k in part)))
                for w in crew[:]:
                    if w["proc"].poll() is None and not late and time.time() - w["began"] < 600 + 20 * w["guess"]:
                        continue
                    crew.remove(w)
                    self._finish(w, late)
                if late:
                    return None
                if crew:
                    time.sleep(0.02)
        except BaseException:
            for w in crew:
                self._finish(w, True)
            raise
        rows = [(self.store.rows if keep else self.passing)[k] for k in keys]
        self.passing = None
        return rows

    def _quickly(self, todo, costs, until):
        """Has rust/ play what it can, and takes that off the list. What it refuses is left for the game. False when `until` came
        first."""
        return all(self._lot(lot, todo, costs, until) for lot in self.lots)

    def _lot(self, lot, todo, costs, until):
        fights = [k for k, j in todo.items() if j["do"] in lot]
        while fights:
            if until is not None and time.time() >= until:
                return False
            part, sum_of = [], 0.0
            while fights and (not part or sum_of < LOT * self.size):
                part.append(fights.pop())
                sum_of += costs[part[-1]] * self.quick[lot]
            jobs = {k: todo[k] for k in part}
            name = self._ask(jobs)
            began = time.time()
            fast.play(self.rules.dir, name + ".in", name + ".out", self.size)
            spent = time.time() - began
            got = self.store.take(name + ".out", jobs, self.passing) if os.path.exists(name + ".out") else 0
            for end in (".out", ".in", ".jobs.json"):
                drop(name + end)
            self.busy += spent * self.size
            self.quick[lot] += 0.5 * (max(1e-4, spent * self.size / max(1e-6, sum(costs[k] for k in part))) - self.quick[lot])
            there = self.store.rows if self.passing is None else self.passing
            for k in part:
                if k in there:
                    del todo[k]
            if got < len(part):
                self.say("rust/ left %d of %d jobs to Godot" % (len(part) - got, len(part)))
        return True

    def _ask(self, jobs):
        """Writes jobs down for whoever is to play them; gives the name their files begin with."""
        self.count += 1
        name = os.path.join(self.store.tmp, "%d-%d" % (os.getpid(), self.count))
        with open(name + ".jobs.json", "w", encoding="utf-8") as f:
            json.dump(jobs, f)
        with open(name + ".in", "w", encoding="utf-8", newline="\n") as f:
            f.write("".join(json.dumps(dict(j, key=k)) + "\n" for k, j in jobs.items()))
        return name

    def _start(self, jobs, guess):
        name = self._ask(jobs)
        log = open(name + ".log", "w")
        proc = subprocess.Popen([self.godot, "--headless", "--path", self.rules.dir, "-s", self.worker, "--", name + ".in", name + ".out"], stdout=log, stderr=log, stdin=subprocess.DEVNULL)
        return {"proc": proc, "name": name, "jobs": jobs, "began": time.time(), "guess": guess, "log": log}

    def _finish(self, w, stop):
        code = w["proc"].poll()
        if code is None:
            w["proc"].kill()
            w["proc"].wait()
        w["log"].close()
        spent = time.time() - w["began"]
        self.busy += spent
        out = w["name"] + ".out"
        got = self.store.take(out, w["jobs"], self.passing) if os.path.exists(out) else 0
        log = open(w["name"] + ".log", errors="replace").read()
        bad = [json.loads(l)["error"] for l in open(out, encoding="utf-8") if l.endswith("\n") and "\"error\"" in l] if os.path.exists(out) else []
        for end in (".out", ".in", ".log", ".jobs.json"):
            drop(w["name"] + end)
        if stop and code is None:
            return
        if got < len(w["jobs"]) and not stop:
            raise LabError("the game did not finish %d of %d jobs%s. What it said:\n%s" % (len(w["jobs"]) - got, len(w["jobs"]), ": " + "; ".join(bad) if bad else "", "\n".join(log.strip().splitlines()[-25:])))
        if w["guess"] > 0 and got == len(w["jobs"]):
            self.pace += 0.1 * (max(0.05, spent - STARTS) / w["guess"] - self.pace)

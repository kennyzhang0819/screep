"""Rulesets of the balance lab (docs/balance-lab.md): a frozen copy of sim/ and data/, with changes laid over it if asked,
under a fingerprint of all that decides a fight. Trials run on the copy, so the game's files can change meanwhile."""
import hashlib, io, json, os, re, subprocess, tarfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
HOME = os.environ.get("SCREEP_LAB", os.path.join(ROOT, "build", "lab"))
PARTS = ("sim/", "data/")
POOL = "data/rounds/towns."  # towns to meet, of every grid: not a rule
SCRIPTS = os.path.join("tools", "lab")
PACKS = "data/squad/packs/"
FILES = {"houses": "data/rounds/houses.json", "packs": "data/rounds/packs.json", "commanders": "data/rounds/commanders.json"}
CONSTANTS = "rounds_defs"  # where a constant named without its file is
UNSAVED = " (with changes)"


class LabError(Exception):
    """Something the person at the keyboard has to put right."""


def bare(path, text):
    """A file without what no rule can hang on: comments and empty lines of a script, the spacing of data."""
    if path.endswith(".json"):
        return json.dumps(json.loads(text), separators=(",", ":"), ensure_ascii=False)
    out = []
    for line in text.splitlines():
        quote, i = "", 0
        while i < len(line):
            ch = line[i]
            if quote:
                if ch == "\\":
                    i += 1
                elif ch == quote:
                    quote = ""
            elif ch in "\"'":
                quote = ch
            elif ch == "#":
                break
            i += 1
        if line[:i].strip():
            out.append(line[:i].rstrip())
    return "\n".join(out)


def digest(*texts):
    h = hashlib.sha256()
    for t in texts:
        h.update(t.encode())
        h.update(b"\0")
    return h.hexdigest()


def read(source):
    """The files of a version by path: of the working copy for ".", of another folder with the game in it, or of a git commit or branch."""
    files = {}
    if os.path.isdir(source):
        top = ROOT if source == "." else source
        for part in PARTS:
            for at, _, names in os.walk(os.path.join(top, part)):
                for n in names:
                    p = os.path.join(at, n)
                    files[os.path.relpath(p, top).replace(os.sep, "/")] = open(p, "rb").read()
    else:
        got = subprocess.run(["git", "-C", ROOT, "archive", source] + [p.rstrip("/") for p in PARTS], capture_output=True)
        if got.returncode:
            raise LabError("git knows no version %s: %s" % (source, got.stderr.decode().strip()))
        for m in tarfile.open(fileobj=io.BytesIO(got.stdout)):
            if m.isfile():
                files[m.name] = tarfile.open(fileobj=io.BytesIO(got.stdout)).extractfile(m).read()
    return {p: b.decode("utf-8").replace("\r\n", "\n") for p, b in files.items() if p.endswith((".gd", ".json")) and not p.startswith(POOL)}


# --- changes laid over a version ---

def lay(old, new, more=None):
    """`new` over `old` as a file would have it: dictionaries merge, null takes a key out of a base (and stays null in a
    variant, where it takes out the base's), "*1.5" multiplies what is there. A dictionary over a list of abilities goes by their names. `more` is what a variant has from its base."""
    if isinstance(new, dict) and (old is None or isinstance(old, dict)):
        out = dict(old or {})
        for k, v in new.items():
            under = more.get(k) if isinstance(more, dict) else None
            if v is None and more is None:
                out.pop(k, None)
            else:
                out[k] = lay(out.get(k), v, under if more is not None else None)
        return out
    if isinstance(new, dict) and isinstance(old, list) and all(isinstance(x, dict) and x.get("name") for x in old):
        # A list of abilities, by their names.
        if set(new) - {x["name"] for x in old}:
            raise LabError("nobody has %s there" % ", ".join(sorted(set(new) - {x["name"] for x in old})))
        return [lay(x, new[x["name"]]) if x["name"] in new else x for x in old]
    if isinstance(new, str) and re.fullmatch(r"\*[0-9.]+", new):
        was = old if old is not None else more
        if not isinstance(was, (int, float)):
            raise LabError("%s has no number to multiply" % new)
        n = was * float(new[1:])
        return round(n) if isinstance(was, int) and abs(n) >= 20 else round(n, 4)
    return new


def patch(files, change):
    """Lays a change over the files. {"units": {kind: {...}}, "houses": {kind: {...}}, "commanders": {id: {...}},
    "rules": {"KIN": 0.3, "squad_defs.RANK_MULT": 1.7}}; a string for a constant is GDScript as it stands."""
    files = dict(files)
    for what in change:
        if what not in ("units", "houses", "packs", "commanders", "rules", "note"):
            raise LabError("a change has units, houses, packs, commanders and rules, not %s" % what)
    packs = {p: json.loads(t) for p, t in files.items() if p.startswith(PACKS)}
    for kind, new in change.get("units", {}).items():
        spots = [(p, w) for p, d in packs.items() for w in ("units", "variants") if kind in d.get(w, {})]
        if not spots:
            raise LabError("no unit is called %s" % kind)
        p, where = spots[-1]
        entry = packs[p][where][kind]
        base = {}
        if where == "variants":
            base = next(d["units"][entry["from"]] for d in packs.values() if entry["from"] in d.get("units", {}))
        packs[p][where][kind] = lay(entry, new, base if where == "variants" else None)
        files[p] = json.dumps(packs[p], indent="\t", ensure_ascii=False)
    for what, path in FILES.items():
        if what in change:
            data = json.loads(files[path])
            for key, new in change[what].items():
                if what == "commanders" and "like" in new:  # one more, to be tried beside the others
                    data[key] = dict(data[new["like"]], name=key)
                if key not in data:
                    raise LabError("%s has no %s" % (path, key))
                data[key] = lay(data[key], new)
            files[path] = json.dumps(data, indent="\t", ensure_ascii=False)
    for name, new in change.get("rules", {}).items():
        path, const = ("sim/%s.gd" % (name.split(".")[0] if "." in name else CONSTANTS)), name.split(".")[-1]
        files[path] = _constant(files.get(path, ""), path, const, new)
    return files


def _constant(text, path, name, new):
    found = re.search(r"^(?:const|static var) %s(?:\s*:\s*\w+)?\s*:?=\s*" % re.escape(name), text, re.M)
    if not found:
        raise LabError("%s has no constant %s" % (path, name))
    # The value goes on until its brackets are closed.
    i, deep, quote = found.end(), 0, ""
    while i < len(text):
        ch = text[i]
        if quote:
            quote = "" if ch == quote else quote
        elif ch in "\"'":
            quote = ch
        elif ch in "([{":
            deep += 1
        elif ch in ")]}":
            deep -= 1
        elif ch in "#\n" and deep == 0:
            break
        i += 1
    old = text[found.end():i].strip()
    if isinstance(new, str) and new.startswith("*"):
        new = lay(float(old) if "." in old else int(old), new)
    if isinstance(new, dict):
        # GDScript writes a dictionary like JSON does, but for keys that are numbers.
        try:
            new = lay(json.loads(re.sub(r"([{,]\s*)(\d+)\s*:", r'\1"\2":', old)), new)
        except ValueError:
            raise LabError("%s cannot be changed key by key: give all of it as a string of GDScript" % name)
        return text[:found.end()] + re.sub(r'"(\d+)":', r"\1:", json.dumps(new)) + (" " if i < len(text) and text[i] == "#" else "") + text[i:]
    if isinstance(new, (int, float)) and not isinstance(new, bool) and "." in old and "." not in repr(new):
        new = float(new)  # or it would divide like an int
    value = new if isinstance(new, str) else json.dumps(new)
    return text[:found.end()] + value + (" " if i < len(text) and text[i] == "#" else "") + text[i:]


POWER = ("hp", "dmg", "bark", "dps", "heal", "soak", "regen", "thorns")  # what the packs call the numbers a unit fights with


def scaled(stats_, by):
    """A change that makes a unit so many times as good a fighter: its health and all it does, abilities and bonuses with it. Health
    or damage alone does far less than one would think, for what is left as it was."""
    out = {}
    for k, v in stats_.items():
        if k == "ability" and "abilities" in stats_:
            continue # it is the first of them
        if isinstance(v, dict):
            inner = {x: "*%.2f" % by for x, y in v.items() if isinstance(y, (int, float))} if k == "bonus" else scaled(v, by)
            if inner:
                out[k] = inner
        elif k == "abilities":
            inner = {a["name"]: scaled(a, by) for a in v if scaled(a, by)}
            if inner:
                out[k] = inner
        elif k in POWER and isinstance(v, (int, float)) and not isinstance(v, bool) and v > 0:
            out[k] = "*%.2f" % by
    return out


# --- a frozen version ---

class Rules:
    def __init__(self, fingerprint):
        self.id = fingerprint
        self.dir = os.path.join(HOME, "rules", fingerprint)
        self.results = os.path.join(HOME, "results", fingerprint)
        path = os.path.join(self.dir, "ruleset.json")
        if not os.path.exists(path):
            raise LabError("no ruleset is called %s (lab.py rules lists them)" % fingerprint)
        self.meta = json.load(open(path))

    def install(self):
        """Puts the lab's own scripts, as they are now, in a folder of their own in the copy, so that nobody at work has them
        changed under him. Returns where the worker is."""
        texts = scripts()
        folder = "lab/" + digest(*texts.values())[:8]
        for n, text in texts.items():
            if not os.path.exists(os.path.join(self.dir, folder, n)):
                _write(os.path.join(self.dir, folder, n), text)
        return "res://%s/worker.gd" % folder


def scripts():
    """The part of the lab that runs inside the game, by file name."""
    at = os.path.join(ROOT, SCRIPTS)
    return {n: open(os.path.join(at, n), encoding="utf-8").read() for n in sorted(os.listdir(at)) if n.endswith(".gd")}


def freeze(engine, source=".", change=None, label=""):
    """Copies a version out, with a change over it, and gives the ruleset. The same rules always get the same name."""
    files = read(source)
    if change:
        files = patch(files, change)
    fp = digest(engine, *[p + "\n" + bare(p, files[p]) for p in sorted(files)])[:10]
    at = os.path.join(HOME, "rules", fp)
    known = os.path.join(at, "ruleset.json")
    if not os.path.exists(known):
        for p, text in files.items():
            _write(os.path.join(at, p), text)
        _write(os.path.join(at, "project.godot"), "config_version=5\n\n[application]\n\nconfig/name=\"Screep lab\"\n")
        _write(known, json.dumps({"label": label, "source": source, "commit": _commit(source), "engine": engine, "change": change}, indent=1))
    r = Rules(fp)
    names = {"label": label or r.meta["label"], "commit": _commit(source) or r.meta["commit"]}
    if any(r.meta[k] != v for k, v in names.items()):
        r.meta.update(names)
        _write(known, json.dumps(r.meta, indent=1))
    return r


def _commit(source):
    """What git calls these rules, for people: the last commit that touched them."""
    where = ["--", *PARTS, ":!" + POOL + "*"]
    git = lambda *what: subprocess.run(["git", "-C", ROOT, *what], capture_output=True, text=True).stdout.strip()
    if os.path.isdir(source) and source != ".":
        return ""
    line = git("log", "-1", "--format=%h %cs %s", "HEAD" if source == "." else source, *where)
    return line + (UNSAVED if source == "." and git("status", "--porcelain", *where) else "")


def _write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def known():
    at = os.path.join(HOME, "rules")
    return [Rules(n) for n in sorted(os.listdir(at)) if os.path.exists(os.path.join(at, n, "ruleset.json"))] if os.path.isdir(at) else []

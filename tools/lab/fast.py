"""Fights without Godot: rust/ plays them the same to the bit, over a hundred times as fast (docs/rust.md). It is only used for rules
whose scripts it has been held against, by tools/rust/check.py on this kind of machine; else the game plays them itself."""
import json, os, platform, subprocess

from rules import ROOT, bare, digest

HOME = os.path.join(ROOT, "rust")
PROGRAM = os.path.join(HOME, "target", "release", "screep-fight" + (".exe" if os.name == "nt" else ""))
CHECKED = os.path.join(HOME, "checked.json")
APART = {"rounds.gd", "rounds_bot.gd", "squad_bot.gd", "squad_pro.gd"}  # the shop and scripted players: no part of a fight
MACHINE = "%s %s" % (platform.system(), platform.machine())


def scripts_of(folder):
    """One word for everything in the scripts of a version that a fight hangs on, its constants included."""
    at = os.path.join(folder, "sim")
    texts = []
    for n in sorted(os.listdir(at)):
        if n.endswith(".gd") and n not in APART:
            texts.append(n + "\n" + bare(n, open(os.path.join(at, n), encoding="utf-8").read().replace("\r\n", "\n")))
    return digest(*texts)


def port():
    """Which port the program was built from, or nothing when there is none."""
    try:
        return subprocess.run([PROGRAM, "port"], capture_output=True, text=True).stdout.strip()
    except OSError:
        return ""


def checked():
    return json.load(open(CHECKED, encoding="utf-8")) if os.path.exists(CHECKED) else {}


def why_not(folder):
    """Why the fights of the rules in `folder` cannot be played by it, or nothing."""
    built = port()
    if not built:
        return "rust/ is not built"
    seen = checked().get(MACHINE, {})
    if seen.get("port") != built:
        return "this build of rust/ has not been held against the game on a machine like this"
    if seen.get("scripts") != scripts_of(folder):
        return "rust/ has not been held against these scripts"
    return ""


def play(folder, asked, out, threads):
    """Plays the jobs in a file; those it refuses have an error in place of an answer."""
    got = subprocess.run([PROGRAM, folder, "fights", asked, out, str(threads)], capture_output=True, text=True)
    return got.returncode == 0

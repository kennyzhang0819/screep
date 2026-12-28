"""Fights and shopping without Godot: rust/ plays them the same to the bit, over a hundred times as fast (docs/rust.md). It is only used for rules
whose scripts it has been held against, by tools/rust/check.py on this kind of machine; else the game plays them itself."""
import json, os, platform, subprocess

from rules import ROOT, bare, digest, scripts

HOME = os.path.join(ROOT, "rust")
PROGRAM = os.path.join(HOME, "target", "release", "screep-fight" + (".exe" if os.name == "nt" else ""))
CHECKED = os.path.join(HOME, "checked.json")
# Sines and angles come from the system's own library, so another one of those is another machine.
MACHINE = " ".join(x for x in (platform.system(), platform.machine(), *(platform.libc_ver() if platform.system() == "Linux" else (platform.release(),))) if x)
PORTED = ("fight.gd", "worker.gd")  # of the lab's own scripts: what an answer says


def _says(*what):
    try:
        got = subprocess.run([PROGRAM, *what], capture_output=True, text=True)
        return got.stdout.strip() if got.returncode == 0 else ""
    except OSError:
        return ""


def lab(names=PORTED):
    """One word for the scripts of the lab that say what the answer to a fight is."""
    texts = scripts()
    return digest(*[bare(n, texts[n]) for n in names])


def player():
    """The same for its player, who goes shopping."""
    return lab(("player.gd",))


def shop_of(folder):
    """One word for the script of the shop of a version. Nothing if the program cannot play it."""
    return _says(folder, "shop")


def scripts_of(folder):
    """One word for everything in the scripts of a version that a fight hangs on, but for the numbers of the rules that the program
    reads from them each time, and those only the shop goes by. Nothing if it cannot make them out."""
    return _says(folder, "scripts")


def port():
    """Which port the program was built from, or nothing when there is none."""
    return _says("port")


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
    if seen.get("scripts") != (scripts_of(folder) or "?"):
        return "rust/ has not been held against these scripts"
    if seen.get("lab") != lab():
        return "rust/ has not been held against the lab's own scripts as they are now"
    if not _says(folder, "numbers"):
        return "rust/ cannot make out the numbers of these rules"
    return ""


def why_no_shop(folder):
    """The same for build phases, where the fights can be."""
    seen = checked().get(MACHINE, {})
    if seen.get("shop") != (shop_of(folder) or "?"):
        return "rust/ has not been held against this shop"
    if seen.get("player") != player():
        return "rust/ has not been held against the lab's player as he is now"
    return ""


def play(folder, asked, out, threads):
    """Plays the jobs in a file; those it refuses have an error in place of an answer."""
    got = subprocess.run([PROGRAM, folder, "fights", asked, out, str(threads)], capture_output=True, text=True)
    return got.returncode == 0

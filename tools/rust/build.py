#!/usr/bin/env python3
"""Builds the library that plays the game's fights (docs/rust.md) for every system it is played on, into native/bin/, which is committed.
Run it after a change to a script of the fight in sim/ or to rust/, before a push: until then the game plays its fights by the scripts.

    python3 tools/rust/build.py [--here] [--check] [--godot PATH]

It holds the port against the scripts first, if nobody has yet (check.py), and builds only what is behind: when no file of rust/ has
changed since, the libraries stay and only native/bin/built.json says that they are good for these scripts too.
--here builds this system's library only, to try things out; --check builds nothing and says what is behind."""
import argparse, hashlib, json, os, platform, shutil, subprocess, sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lab"))
import fast  # noqa: E402
from rules import ROOT  # noqa: E402

BIN = os.path.join(ROOT, "native", "bin")
BUILT = os.path.join(BIN, "built.json")
PROFILE = "game"
# What it is called there (native/native.gd), for whom it is built, and what comes out.
TARGETS = {
    "Windows": ("screep.windows.x86_64.dll", "x86_64-pc-windows-gnu", "screep_gd.dll"),
    "Darwin": ("screep.macos.dylib", "universal2-apple-darwin", "libscreep_gd.dylib"),
    "Linux": ("screep.linux.x86_64.so", "x86_64-unknown-linux-gnu.2.28", "libscreep_gd.so"),
}
NEEDS = """may be cargo-zigbuild and zig, which build for all three from anywhere, or a target of rustup:
    rustup target add x86_64-pc-windows-gnu x86_64-apple-darwin aarch64-apple-darwin x86_64-unknown-linux-gnu
    pip install ziglang && cargo install cargo-zigbuild"""


def source():
    """One word for all the library is made of."""
    h = hashlib.sha256()
    for at, dirs, names in os.walk(fast.HOME):
        dirs[:] = sorted(d for d in dirs if d not in ("target", "bin"))
        for n in sorted(names):
            if n.endswith((".rs", ".toml", ".lock")):
                p = os.path.join(at, n)
                h.update(os.path.relpath(p, fast.HOME).replace(os.sep, "/").encode() + b"\0" + open(p, "rb").read().replace(b"\r\n", b"\n") + b"\0")
    return h.hexdigest()[:32]


def md5(path):
    return hashlib.md5(open(path, "rb").read()).hexdigest() if os.path.exists(path) else ""


def built():
    return json.load(open(BUILT, encoding="utf-8")) if os.path.exists(BUILT) else {}


def behind(name, made):
    """What is wrong with a library, or nothing."""
    got = built().get(name, {})
    if not got or got["md5"] != md5(os.path.join(BIN, name)):
        return "is not there"
    return "was built from another rust/" if got["source"] != made else ""


def held(scripts):
    """Whether somebody has held this port against these scripts, on whatever system."""
    return any(c.get("port") == fast.port() and c.get("scripts") == scripts for c in fast.checked().values())


def make(name, target, out):
    home = os.environ.get("CARGO_HOME", os.path.join(os.path.expanduser("~"), ".cargo"))
    # No paths of this machine in it, so that the same sources give the same file.
    flags = ["--remap-path-prefix=%s=/cargo" % home, "--remap-path-prefix=%s=/rust" % fast.HOME]
    if "apple" in target:
        flags.append("-Clink-arg=-Wl,-install_name,@rpath/" + name)
    env = dict(os.environ, CARGO_ENCODED_RUSTFLAGS="\x1f".join(flags), MACOSX_DEPLOYMENT_TARGET="11.0")
    if subprocess.run(["cargo", "zigbuild", "--profile", PROFILE, "-p", "screep-gd", "--target", target, "-q"], cwd=fast.HOME, env=env).returncode:
        sys.exit("%s does not build. What is missing %s" % (name, NEEDS))
    folder = target.replace(".2.28", "")
    os.makedirs(BIN, exist_ok=True)
    shutil.copyfile(os.path.join(fast.HOME, "target", folder, PROFILE, out), os.path.join(BIN, name))
    print("%s: %d KB" % (name, os.path.getsize(os.path.join(BIN, name)) // 1024))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--here", action="store_true")
    p.add_argument("--check", action="store_true")
    p.add_argument("--godot")
    args = p.parse_args()
    if subprocess.run(["cargo", "build", "--release", "-q"], cwd=fast.HOME).returncode:
        sys.exit("rust/ does not build")
    made, scripts = source(), fast.scripts_of(ROOT)
    if args.check:
        bad = [name + " " + why for name, _, _ in TARGETS.values() if (why := behind(name, made) or ("" if built()[name]["scripts"] == scripts else "is for other scripts"))]
        print("\n".join(bad) or "all three are up to date")
        sys.exit(1 if bad else 0)
    if not scripts or not held(scripts):
        if subprocess.run([sys.executable, os.path.join(ROOT, "tools", "rust", "check.py")] + (["--godot", args.godot] if args.godot else [])).returncode:
            sys.exit("the port is not held against these scripts, so nothing was built: the game plays its fights by the scripts")
    for system, (name, target, out) in TARGETS.items():
        if args.here and system != platform.system():
            continue
        if behind(name, made):
            make(name, target, out)
        said = built()
        said[name] = {"md5": md5(os.path.join(BIN, name)), "source": made, "scripts": scripts}
        with open(BUILT, "w", encoding="utf-8", newline="\n") as f:
            f.write(json.dumps(said, indent="\t", sort_keys=True) + "\n")
    print("the game plays its fights with them")


if __name__ == "__main__":
    main()

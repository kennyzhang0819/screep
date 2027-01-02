#!/usr/bin/env python3
"""Builds the game for browsers into build/web/site (docs/web.md): a folder of plain files that any web server can hand out.

    python3 tools/web/build.py                 # all of it; what it needs is fetched into build/web/tools the first time
    python3 tools/web/build.py --scripts       # without the library: the scripts play the fights
    python3 tools/web/serve.py                 # then to try it

It needs Python 3 and git, and rustup for the library. $GODOT or --godot takes another Godot 4.8, $EMSDK another emsdk, and
$SCREEP_CACHE is where all that is fetched or takes long is kept instead. With `pip install pyoxipng` the pictures are 3 MB smaller."""
import argparse, gzip, hashlib, io, json, os, platform, re, shutil, struct, subprocess, sys, urllib.request, zipfile, zlib
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
HOME = os.path.join(ROOT, "build", "web")
CACHE = os.path.abspath(os.environ.get("SCREEP_CACHE", HOME))
TOOLS = os.path.join(CACHE, "tools")
STAGE = os.path.join(HOME, "project")  # a copy with only what the game needs, so that nothing in the repository is touched
SITE = os.path.join(HOME, "site")
GODOT = "4.8"
FROM = "https://github.com/godotengine/godot-builds/releases/download/%s-stable/Godot_v%s-stable_" % (GODOT, GODOT)
EMSCRIPTEN = "6.0.12"  # the one Godot 4.8 is built with
NIGHTLY = "nightly-2026-12-29"  # building std for this target needs a nightly; a fixed one, so that it does not break by itself
TEMPLATE = "web_dlink_nothreads_release.zip"
GAME = ["project.godot", "addons", "art", "data", "native", "scenes", "sim", "view"]
NOT_NEEDED = ["art/masters", "art/pixel_study", "native/bin"]
PACKED = ".packed"  # with gzip, and the page unpacks it: not every server does that by itself, and none tells how far it is
LIBRARY = "screep.web.wasm"  # WEB in native/native.gd
PRESET = """[preset.0]

name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter="*.json"
exclude_filter="addons/*"
script_export_mode=2

[preset.0.options]

custom_template/release="%s"
variant/extensions_support=true
variant/thread_support=false
vram_texture_compression/for_desktop=false
html/export_icon=false
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
"""


def run(*cmd, **more):
    r = subprocess.run([str(c) for c in cmd], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, **more)
    if r.returncode:
        sys.exit("%s\nfailed: %s" % (r.stdout[-6000:], " ".join(map(str, cmd))))
    return r.stdout


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, stdout=subprocess.PIPE, text=True).stdout.strip()


# --- what it is built with ---

def fetch(url, to):
    if not os.path.exists(to):
        os.makedirs(os.path.dirname(to), exist_ok=True)
        print("fetching " + url, flush=True)
        with urllib.request.urlopen(url) as r, open(to + ".part", "wb") as f:
            shutil.copyfileobj(r, f)
        os.replace(to + ".part", to)
    return to


def godot(given):
    if given:
        return given
    system = {"Linux": "linux.x86_64", "Windows": "win64.exe", "Darwin": "macos.universal"}[platform.system()]
    at = os.path.join(TOOLS, "godot")
    name = {"Linux": "Godot_v%s-stable_linux.x86_64", "Windows": "Godot_v%s-stable_win64_console.exe", "Darwin": "Godot.app/Contents/MacOS/Godot"}[platform.system()]
    exe = os.path.join(at, name % GODOT if "%s" in name else name)
    if not os.path.exists(exe):
        with zipfile.ZipFile(fetch(FROM + system + ".zip", os.path.join(TOOLS, "godot.zip"))) as z:
            for i in z.infolist():
                out = z.extract(i, at)
                if i.external_attr >> 16 & 0o111 and not i.is_dir():
                    os.chmod(out, 0o755)
        os.remove(os.path.join(TOOLS, "godot.zip"))
    return exe


class Far(io.RawIOBase):
    """A file on a server, read where it is asked for."""

    def __init__(self, url):
        with urllib.request.urlopen(urllib.request.Request(url, method="HEAD")) as r:
            self.url, self.size, self.at = r.url, int(r.headers["Content-Length"]), 0

    def readable(self):
        return True

    def seekable(self):
        return True

    def tell(self):
        return self.at

    def seek(self, to, whence=0):
        self.at = to + (0, self.at, self.size)[whence]
        return self.at

    def readinto(self, into):
        end = min(self.at + len(into), self.size)
        if end <= self.at:
            return 0
        with urllib.request.urlopen(urllib.request.Request(self.url, headers={"Range": "bytes=%d-%d" % (self.at, end - 1)})) as r:
            if r.status != 206:
                raise OSError("the server does not give parts of a file")
            got = r.read()
        into[:len(got)] = got
        self.at += len(got)
        return len(got)


def template():
    """The one template out of the file with those for all systems, which is 1.3 GB, without fetching the rest."""
    at = os.path.join(TOOLS, TEMPLATE)
    if not os.path.exists(at):
        os.makedirs(TOOLS, exist_ok=True)
        print("fetching " + TEMPLATE, flush=True)
        with zipfile.ZipFile(io.BufferedReader(Far(FROM + "export_templates.tpz"), 1 << 22)) as z:
            data = z.read("templates/" + TEMPLATE)
        with open(at + ".part", "wb") as f:
            f.write(data)
        os.replace(at + ".part", at)
    return at


def emscripten():
    at = os.environ.get("EMSDK") or os.path.join(TOOLS, "emsdk")
    if not os.path.exists(os.path.join(at, "emsdk.py")):
        run("git", "clone", "-q", "--depth", "1", "https://github.com/emscripten-core/emsdk", at)
    version = os.path.join(at, "upstream", "emscripten", "emscripten-version.txt")
    if not os.path.exists(version) or EMSCRIPTEN not in open(version).read():
        print("fetching emscripten " + EMSCRIPTEN, flush=True)
        for what in ("install", "activate"):
            run(sys.executable, os.path.join(at, "emsdk.py"), what, EMSCRIPTEN)
    return at


# --- the library that plays the fights ---

def library():
    """Builds rust/gd for browsers and gives its path."""
    sys.path.insert(0, os.path.join(ROOT, "tools", "rust"))
    import build as desktop
    made = desktop.source()
    out = os.path.join(CACHE, "library", made + "-" + NIGHTLY + ".wasm")
    if os.path.exists(out):
        return out
    sdk = emscripten()
    run("rustup", "toolchain", "install", NIGHTLY, "--profile", "minimal", "-c", "rust-src", "-t", "wasm32-unknown-emscripten")
    src = os.path.join(HOME, "rust")
    shutil.rmtree(src, ignore_errors=True)
    shutil.copytree(os.path.join(ROOT, "rust"), src, ignore=shutil.ignore_patterns("target"))
    env = dict(os.environ, EMSDK=sdk, EM_CONFIG=os.path.join(sdk, ".emscripten"), CARGO_TARGET_DIR=os.path.join(HOME, "target"),
               PATH=os.pathsep.join([os.path.join(sdk, "upstream", "emscripten"), os.environ["PATH"]]),
               RUSTFLAGS="-C link-args=-sSIDE_MODULE=2 -C llvm-args=-enable-emscripten-cxx-exceptions=0 -Z default-visibility=hidden -Z link-native-libraries=no")
    core = patched(src, env)
    run("cargo", "+" + NIGHTLY, "build", "-Zbuild-std=std", "--profile", "game", "-p", "screep-gd", "--target", "wasm32-unknown-emscripten",
        "--config", 'patch.crates-io.godot-core.path="%s"' % core.replace(os.sep, "/"),
        "--features", "godot/experimental-wasm,godot/experimental-wasm-nothreads", cwd=src, env=env)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    shutil.copyfile(os.path.join(HOME, "target", "wasm32-unknown-emscripten", "game", "screep_gd.wasm"), out)
    return out


def patched(src, env):
    """godot-core with one check of its own taken back: it wants a Variant to be aligned to 8 bytes, which its own type for it is not
    where pointers have 32 bits. The sizes agree, and WebAssembly does not mind."""
    run("cargo", "+" + NIGHTLY, "fetch", "--locked", cwd=src, env=env)
    meta = json.loads(subprocess.run(["cargo", "+" + NIGHTLY, "metadata", "--format-version", "1", "--locked"], cwd=src, env=env, stdout=subprocess.PIPE, check=True).stdout)
    was = os.path.dirname(next(p["manifest_path"] for p in meta["packages"] if p["name"] == "godot-core"))
    core = os.path.join(src, "godot-core")
    shutil.copytree(was, core)
    at = os.path.join(core, "src", "builtin", "variant", "rust_variant.rs")
    text = open(at, encoding="utf-8").read()
    old = "sys::static_assert_eq_size_align!(RustVariant, sys::types::OpaqueVariant);"
    if old in text:
        with open(at, "w", encoding="utf-8") as f:
            f.write(text.replace(old, "assert!(size_of::<RustVariant>() == size_of::<sys::types::OpaqueVariant>());"))
    return core


def good_for(lib):
    """What native/native.gd wants to know of the library: for which scripts it is. The port was held against them on some desktop."""
    import build as desktop
    for made in desktop.built().values():
        if made["source"] == desktop.source():
            return {LIBRARY: {"md5": desktop.md5(lib), "scripts": made["scripts"], "source": made["source"]}}
    print("rust/ has changed since the libraries were built (tools/rust/build.py): the scripts play the fights")
    return {}


# --- the game ---

def stage(version, built):
    shutil.rmtree(STAGE, ignore_errors=True)
    os.makedirs(STAGE)
    skip = {os.path.join(ROOT, *p.split("/")) for p in NOT_NEEDED}
    for name in GAME:
        at = os.path.join(ROOT, name)
        if os.path.isdir(at):
            shutil.copytree(at, os.path.join(STAGE, name), ignore=lambda d, names: [n for n in names if os.path.join(d, n) in skip or n.endswith((".uid", ".import"))])
        else:
            shutil.copyfile(at, os.path.join(STAGE, name))
    os.makedirs(os.path.join(STAGE, "native", "bin"))
    with open(os.path.join(STAGE, "native", "bin", "built.json"), "w") as f:
        json.dump(built, f)
    at = os.path.join(STAGE, "project.godot")
    text = open(at, encoding="utf-8").read()
    more = 'config/version="%s"\nboot_splash/show_image=false\nboot_splash/bg_color=Color(0.169, 0.157, 0.145, 1)\n' % version
    with open(at, "w", encoding="utf-8", newline="\n") as f:
        f.write(text.replace("[application]\n\n", "[application]\n\n" + more))
    with open(os.path.join(STAGE, "export_presets.cfg"), "w", newline="\n") as f:
        f.write(PRESET % template().replace(os.sep, "/"))


def pictures():
    """Packs the pictures tighter, pixel for pixel the same, if there is oxipng to do it."""
    try:
        import oxipng
    except ImportError:
        print("no pyoxipng: the pictures stay as they are")
        return
    keep = os.path.join(CACHE, "pictures")
    os.makedirs(keep, exist_ok=True)

    def one(at):
        data = open(at, "rb").read()
        done = os.path.join(keep, hashlib.md5(data).hexdigest())
        if not os.path.exists(done):
            # Never to grey: Godot would make another kind of picture of it.
            small = oxipng.optimize_from_memory(data, level=3, grayscale_reduction=False)
            with open(done + ".part", "wb") as f:
                f.write(small if len(small) < len(data) else data)
            os.replace(done + ".part", done)
        shutil.copyfile(done, at)

    with ThreadPoolExecutor(2) as pool:
        list(pool.map(one, [os.path.join(d, n) for d, _, names in os.walk(os.path.join(STAGE, "art")) for n in names if n.endswith(".png")]))


def export(exe):
    out = os.path.join(HOME, "export")
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)
    said = run(exe, "--headless", "--path", STAGE, "--import")
    said += run(exe, "--headless", "--path", STAGE, "--export-release", "Web", os.path.join(out, "screep.html"))
    bad = [l for l in said.splitlines() if "ERROR" in l]
    if bad or not os.path.exists(os.path.join(out, "screep.pck")):
        sys.exit("the export failed:\n" + ("\n".join(bad) or said[-6000:]))
    return out


# --- the page ---

def name_in_letters(word):
    """The name in the letters of view/font.gd, as rows of # and dots."""
    text = open(os.path.join(ROOT, "view", "font.gd"), encoding="utf-8").read()
    glyphs = {" ": ["..."]}
    for names, block in re.findall(r'\["([^"]+)", \[(.*?)\]\]', text[text.index("const BODY"):], re.S):
        rows = [r.split(" ") for r in re.findall(r'"([^"]*)"', block)]
        for i, c in enumerate(names):
            glyphs.setdefault(c, [r[i] for r in rows])
    tall = max(len(glyphs[c]) for c in word)
    lines = [".".join((glyphs[c] + ["." * len(glyphs[c][0])] * tall)[y] for c in word) for y in range(tall)]
    while not lines[-1].strip("."):
        lines.pop()
    return lines


def icon(letter, size=180):
    """The first letter on the game's amber, as a PNG."""
    rows = letter
    k = size // (len(rows) + 5)
    left, top = (size - k * len(rows[0])) // 2, (size - k * len(rows)) // 2
    raw = b""
    for y in range(size):
        raw += b"\0"
        for x in range(size):
            gx, gy = (x - left) // k, (y - top) // k
            on = 0 <= gy < len(rows) and 0 <= gx < len(rows[0]) and rows[gy][gx] == "#"
            raw += bytes((0xF2, 0xED, 0xE6) if on else (0xC2, 0x6A, 0x1B))
    part = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    return b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)) + part(b"IDAT", zlib.compress(raw, 9)) + part(b"IEND", b"")


def page(out, lib, version, site):
    """The site: a page, and beside it a folder named after what is in it, so that a browser never mixes two builds."""
    if os.path.exists(site):
        if os.listdir(site) and not os.path.exists(os.path.join(site, "version.json")):
            sys.exit(site + " has something else in it")
        shutil.rmtree(site)
    files = {n: os.path.join(out, n) for n in os.listdir(out) if n.endswith((".js", ".wasm", ".pck"))}
    if lib:
        files[LIBRARY] = lib
    h = hashlib.sha256()
    for n in sorted(files):
        h.update(n.encode() + open(files[n], "rb").read())
    folder = h.hexdigest()[:12]
    into = os.path.join(site, folder)
    os.makedirs(into)
    def put(n):
        data = open(files[n], "rb").read()
        packed = n.endswith((".wasm", ".pck"))
        with open(os.path.join(into, n + PACKED if packed else n), "wb") as f:
            f.write(gzip.compress(data, 9, mtime=0) if packed else data)
    with ThreadPoolExecutor() as pool:
        list(pool.map(put, files))
    with open(os.path.join(into, "icon.png"), "wb") as f:
        f.write(icon(name_in_letters("P")))
    sizes = {n: os.path.getsize(files[n]) for n in files}
    packed = {n: os.path.getsize(os.path.join(into, n + PACKED)) for n in files if os.path.exists(os.path.join(into, n + PACKED))}
    config = {"canvasResizePolicy": 2, "executable": "screep", "experimentalVK": False, "focusCanvas": True, "gdextensionLibs": [LIBRARY] if lib else [],
              "fileSizes": {n: s for n, s in sizes.items() if n in ("screep.pck", "screep.wasm")}, "mainPack": "screep.pck"}
    text = open(os.path.join(ROOT, "tools", "web", "shell.html"), encoding="utf-8").read()
    for key, value in {"$BASE": folder + "/", "$LETTERS": json.dumps(name_in_letters("Pixel Bonk")), "$CONFIG": json.dumps(config), "$PACKED": json.dumps(packed), "$VERSION": version}.items():
        text = text.replace(key, value)
    for name, body in {"index.html": text, "version.json": json.dumps({"version": version}), ".nojekyll": "",
                       "manifest.json": json.dumps({"name": "Pixel Bonk Banners", "short_name": "Banners", "start_url": "./", "scope": "./", "display": "fullscreen", "orientation": "landscape",
                                                    "background_color": "#2b2825", "theme_color": "#2b2825", "icons": [{"src": folder + "/icon.png", "sizes": "180x180", "type": "image/png"}]})}.items():
        with open(os.path.join(site, name), "w", encoding="utf-8", newline="\n") as f:
            f.write(body)
    return into


def tell(into):
    def packed(n):
        data = open(os.path.join(into, n), "rb").read()
        return (n[:-len(PACKED)], len(gzip.decompress(data)), len(data)) if n.endswith(PACKED) else (n, len(data), len(gzip.compress(data, 6)))
    with ThreadPoolExecutor() as pool:
        rows = sorted(pool.map(packed, os.listdir(into)), key=lambda r: -r[1])
    for n, big, small in rows + [("all", sum(r[1] for r in rows), sum(r[2] for r in rows))]:
        print("%-36s %8.2f MB %8.2f MB with gzip" % (n, big / 1e6, small / 1e6))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--godot", default=os.environ.get("GODOT"))
    p.add_argument("--scripts", action="store_true")
    p.add_argument("--out", help="puts the site there")
    args = p.parse_args()
    version = "%s %s%s" % (git("rev-parse", "--short=7", "HEAD"), git("log", "-1", "--format=%cs"), "+" if git("status", "--porcelain", "-uno") else "")
    with ThreadPoolExecutor() as pool:
        lib = None if args.scripts else pool.submit(library)
        exe = pool.submit(godot, args.godot)
        pool.submit(template).result()
        lib, exe = lib and lib.result(), exe.result()
    stage(version, good_for(lib) if lib else {})
    pictures()
    site = os.path.abspath(args.out) if args.out else SITE
    into = page(export(exe), lib, version, site)
    tell(into)
    print("%s is in %s" % (version, os.path.relpath(site, os.getcwd())))


if __name__ == "__main__":
    main()

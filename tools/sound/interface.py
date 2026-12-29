#!/usr/bin/env python3
"""The sounds of the interface, all of it worked out here: no samples (docs/sound.md). Needs numpy.

    python3 tools/sound/interface.py          # writes art/sound/, measures all of it, and fails if one is off
    python3 tools/sound/interface.py listen   # and build/sounds.wav: all in a row, as loud as in the game, with the times in build/sounds.txt
    python3 tools/sound/interface.py look     # and build/sounds.png: their spectrograms, which needs Pillow

Every sound is a function that gives samples; change one and run this. How loud each is in the game is in view/sound.gd."""
import os, re, sys, wave, zlib
from concurrent.futures import ProcessPoolExecutor
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qoa

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "art", "sound")
RATE = 44100
LOUD = -20.0  # LKFS (ITU-R BS.1770) of the loudest WINDOW of every sound
WINDOW = 0.1  # seconds: about as long as the ear adds up
PEAK = -4.0  # dBFS, at most
LAST = 0.006  # seconds every sound takes to be gone at its end

# --- what they are made of ---

NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(note):
    """Of a note as "C5" or "Eb4". All that has a pitch is in C, so whatever sounds together fits."""
    return 440.0 * 2.0 ** ((NOTES[note[0]] - note.count("b") + 12 * (int(note[-1]) + 1) - 69) / 12.0)


def time(long):
    return np.arange(int(long * RATE)) / RATE


def shape(x, fade, rise=0.002):
    """In within `rise`, then `fade` seconds to a third again and again, and to nothing at the end, where a cut would click."""
    t = np.arange(len(x)) / RATE
    x = x * np.sin(np.pi / 2 * np.clip((t[-1] - t) / min(0.03, 0.4 * t[-1]), 0, 1)) ** 2
    return x * np.exp(-t / fade) * (0.5 - 0.5 * np.cos(np.pi * np.clip(t / rise, 0, 1)))


def tone(freq, long, fade, rise=0.002):
    """A sine; `freq` may move."""
    f = np.broadcast_to(freq, len(time(long)))
    return shape(np.sin(2 * np.pi * np.cumsum(f) / RATE), fade, rise)


def bonk(f, long=0.16, fade=0.035, drop=1.2, quick=0.012):
    """A soft mallet on something hollow: it starts higher than it is."""
    return tone(f * (1.0 + drop * np.exp(-time(long) / quick)), long, fade)


def wood(f, long=0.2, fade=0.05):
    """A bar of a marimba: the overtone is gone before the tone."""
    return tone(f, long, fade) + 0.22 * tone(f * 3.93, long, fade * 0.25) + 0.07 * tone(f * 9.2, long, fade * 0.08, 0.001)


def bell(f, long=0.6, fade=0.16):
    """A toy glockenspiel, without the bite."""
    return tone(f, long, fade, 0.003) + 0.3 * tone(f * 2.0, long, fade * 0.6, 0.003) + 0.13 * tone(f * 2.76, long, fade * 0.3) + 0.05 * tone(f * 5.4, long, fade * 0.12)


def bloop(a, b, long=0.1, fade=0.05, rise=0.004):
    """A drop, or a cork: a sine on its way from `a` to `b`."""
    t = time(long)
    return tone(a * (b / a) ** np.clip(t / (long * 0.7), 0, 1) ** 0.8, long, fade, rise)


def noise(long, lo, hi):
    """Between two pitches, softly cut off."""
    n = len(time(long))
    s = np.fft.rfft(DICE.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / RATE)
    s *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1.0)) ** 6) / np.sqrt(1 + (f / hi) ** 6)
    x = np.fft.irfft(s, n)
    return x / np.sqrt(np.mean(x * x))


def air(long, pitches, wide=0.45):
    """A whoosh, whose pitch goes through `pitches`."""
    n = len(time(long))
    x = DICE.standard_normal(n)
    f = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(pitches)), pitches)
    k = 2 * np.sin(np.pi * f / RATE)
    low = band = 0.0
    out = np.zeros(n)
    for i in range(n):
        low += k[i] * band
        band += k[i] * (x[i] - low - wide * band)
        out[i] = band
    s = np.fft.rfft(out)
    out = np.fft.irfft(s / (1 + (np.fft.rfftfreq(n, 1 / RATE) / 3200.0) ** 4), n)
    return out / np.sqrt(np.mean(out * out)) * np.sin(np.pi * np.linspace(0, 1, n) ** 0.8) ** 1.5


def tick(long=0.012, lo=1200, hi=4200, fade=0.0022):
    return shape(noise(long, lo, hi), fade, 0.0006)


def put(*parts):
    """Lays sounds over one another: (when, how loud, sound)."""
    n = max(int(at * RATE) + len(x) for at, _, x in parts)
    out = np.zeros(n)
    for at, k, x in parts:
        out[int(at * RATE):int(at * RATE) + len(x)] += k * x
    return out


def run(notes, apart, make, k=1.0):
    """One after the other."""
    return [(i * apart, k, make(hz(n))) for i, n in enumerate(notes)]


def room(x, much=0.12, long=0.25):
    """A little of the room it stands in."""
    tail = noise(long, 300, 3500) * np.exp(-time(long) / (long / 5.0))
    tail /= np.sqrt(np.sum(tail * tail))
    n = len(x) + len(tail)
    wet = np.fft.irfft(np.fft.rfft(x, 2 * n) * np.fft.rfft(tail, 2 * n))[:n]
    return np.pad(x, (0, n - len(x))) + much * wet


# --- the sounds; `i` tells the takes of one apart ---

def hover(i):
    return put((0, 1, tone(hz("G5"), 0.045, 0.010, 0.003)), (0, 0.06, tick()))

def press(i):
    f = hz(["C5", "D5", "B4"][i])
    return put((0, 1, wood(f, 0.13, 0.026)), (0, 0.7, bonk(f / 3, 0.13, 0.024)), (0, 0.10, tick()))

def pick(i):
    return put((0, 0.8, wood(hz("G4"), 0.12, 0.03)), (0.045, 1, wood(hz("D5"), 0.16, 0.04)), (0, 0.08, tick()))

def back(i):
    return put((0, 0.9, wood(hz("D5"), 0.1, 0.026)), (0.05, 1, wood(hz("G4"), 0.17, 0.04)), (0.05, 0.4, bonk(hz("G3"), 0.14, 0.03)))

def slide(i):
    return put((0, 1, air(0.34, [300, 1000, 650, 350])), (0.02, 0.35, bloop(150, 240, 0.25, 0.1, 0.05)))

def menu_in(i):
    return room(put((0, 0.30, air(0.2, [500, 1800])), (0, 0.8, bloop(hz("C4"), hz("C5"), 0.13, 0.07)), (0.055, 0.6, wood(hz("G5"), 0.2, 0.05))), 0.1, 0.12)

def menu_out(i):
    return room(put((0, 0.30, air(0.2, [1600, 450])), (0, 0.7, wood(hz("G5"), 0.12, 0.03)), (0.04, 0.9, bloop(hz("C5"), hz("C4"), 0.14, 0.07))), 0.1, 0.1)

def step(i):
    return put((0, 1, wood(hz("C5"), 0.055, 0.013)), (0, 0.16, tick()))

def switch(i):
    return put((0, 0.35, tick(0.02, 700, 3000, 0.004)), (0, 0.5, bonk(320, 0.05, 0.010)), (0.04, 1, wood(hz("A4"), 0.1, 0.022)), (0.04, 0.14, tick()))

def lift(i):
    return put((0, 1, bloop(260, 620, 0.085, 0.06)), (0, 0.08, tick()))

def place(i):
    f = [150, 168, 138][i]
    return put((0, 1.2, bonk(f, 0.17, 0.04, 1.5)), (0, 0.7, wood(f * 3, 0.1, 0.018)), (0, 0.12, tick(0.02, 500, 2200, 0.004)))

def swap(i):
    return put((0, 0.25, air(0.17, [700, 1700, 800])), (0, 0.55, bloop(300, 600, 0.09, 0.05)), (0.085, 1.0, bonk(150, 0.15, 0.035, 1.5)), (0.085, 0.4, wood(450, 0.08, 0.018)),
        (0.15, 0.8, bonk(200, 0.15, 0.035, 1.5)), (0.15, 0.35, wood(600, 0.08, 0.018)))

def coin(f, long=0.16, fade=0.035):
    return tone(f, long, fade, 0.0015) + 0.5 * tone(f * 1.51, long, fade * 0.7, 0.0015) + 0.16 * tone(f * 2.63, long, fade * 0.35, 0.0015)

def buy(i):
    a, b = [("E6", "A6"), ("D6", "G6")][i]
    return put((0, 0.7, coin(hz(a), 0.08, 0.02)), (0.05, 1, coin(hz(b), 0.2, 0.045)), (0, 0.5, wood(hz("E4"), 0.08, 0.02)))

def sell(i):
    return room(put(*[(at, k, coin(hz(n), 0.14, 0.032)) for at, k, n in [(0, 0.7, "C6"), (0.05, 0.6, "E6"), (0.095, 0.75, "D6"), (0.145, 0.8, "G6"), (0.2, 1.0, "C7")]], (0, 0.8, bonk(170, 0.14, 0.035))), 0.1, 0.14)

def reroll(i):
    knocks = [(0, 330, 0.9), (0.042, 410, 0.7), (0.080, 360, 0.8), (0.125, 465, 0.7), (0.178, 390, 0.8), (0.245, 520, 1.0)]
    return room(put((0, 0.22, air(0.28, [600, 1500, 700])), *[(at, k, put((0, 1, wood(f, 0.07, 0.014)), (0, 0.6, bonk(f / 2, 0.07, 0.014)), (0, 0.14, tick()))) for at, f, k in knocks]), 0.08, 0.1)

def freeze(i):
    ice = [(at, k, bell(hz(n), 0.4, 0.09)) for at, k, n in [(0, 0.8, "G6"), (0.035, 0.7, "D6"), (0.07, 0.6, "B5"), (0.12, 0.8, "E6")]]
    cracks = [(at, 0.28, tick(0.012, 1800, 5000, 0.002)) for at in [0.0, 0.021, 0.034, 0.061, 0.083, 0.118]]
    return room(put(*ice, *cracks, (0, 0.5, bonk(hz("E4"), 0.12, 0.03))), 0.16, 0.2)

def thaw(i):
    return room(put((0, 0.8, bloop(420, 860, 0.075, 0.04)), (0.085, 1.0, bloop(330, 640, 0.09, 0.05)), (0.18, 0.5, bloop(520, 1000, 0.07, 0.03))), 0.16, 0.14)

def refuse(i):
    def buh(f):
        return put((0, 1, tone(f, 0.11, 0.05, 0.004)), (0, 0.5, tone(f * 2.02, 0.11, 0.04, 0.004)), (0, 0.4, tone(f * 3.05, 0.11, 0.03, 0.004)))
    return put((0, 1, buh(196)), (0.095, 1, buh(165)), (0, 0.1, tick(0.02, 400, 1500, 0.004)))

def merge(i):
    return room(put((0, 0.9, bonk(hz("C4"), 0.16, 0.04, 1.4)), (0, 0.8, wood(hz("C5"), 0.24, 0.055)), (0.045, 0.7, bell(hz("G5"), 0.3, 0.06)), (0, 0.12, tick())), 0.12, 0.12)

def level(i):
    return room(put((0, 1.1, bonk(hz("G3"), 0.22, 0.06, 1.8)), (0, 0.15, tick()), *run(["G5", "C6", "E6"], 0.062, lambda f: wood(f, 0.2, 0.05), 0.55), *run(["G5", "C6", "E6"], 0.062, lambda f: bell(f, 0.5, 0.12), 0.4),
        (0.186, 0.75, bell(hz("G6"), 0.55, 0.15)), (0.186, 0.6, bonk(hz("C4"), 0.25, 0.07)), (0.186, 0.5, wood(hz("C5"), 0.3, 0.09))), 0.2, 0.3)

def level_top(i):
    sparks = [(0.36 + 0.055 * k, 0.16 - 0.018 * k, bell(hz(n), 0.35, 0.07)) for k, n in enumerate(["E7", "C7", "G7", "E7", "C7", "G6"])]
    return room(put((0, 1.1, bonk(hz("C3"), 0.28, 0.08, 2.0)), (0, 0.18, tick()), *run(["C5", "E5", "G5", "C6", "E6"], 0.055, lambda f: wood(f, 0.2, 0.05), 0.6), *run(["C5", "E5", "G5", "C6", "E6"], 0.055, lambda f: bell(f, 0.4, 0.1), 0.35),
        *[(0.275, k, bell(hz(n), 0.8, 0.22)) for n, k in [("C5", 0.5), ("E5", 0.4), ("G5", 0.4), ("C6", 0.5), ("G6", 0.5)]], (0.275, 1.0, bonk(hz("C4"), 0.3, 0.09, 1.6)), *sparks), 0.22, 0.4)

def eat(i):
    crunch = [(at, k, shape(noise(0.05, 350, 2400), 0.013, 0.002)) for at, k in [(0, 0.40), (0.028, 0.28), (0.105, 0.36), (0.13, 0.24)]]
    return put(*crunch, (0, 0.8, bonk(190, 0.09, 0.022)), (0.105, 0.8, bonk(165, 0.09, 0.022)), (0.215, 1.1, bloop(430, 170, 0.11, 0.06)), (0.30, 0.45, bloop(260, 520, 0.07, 0.04)))

def gain(i):
    return room(put(*run(["C5", "E5", "A5"], 0.058, lambda f: tone(f, 0.16, 0.05, 0.006) + 0.2 * tone(f * 2, 0.16, 0.03, 0.006), 0.8), (0, 0.6, bonk(hz("C4"), 0.12, 0.03))), 0.14, 0.14)

def tier(i):
    return room(put((0, 0.30, air(0.3, [300, 900, 2200])), (0, 0.5, tone(np.linspace(hz("G3"), hz("G4"), len(time(0.26))), 0.26, 0.5, 0.12)), *[(0.2, k, bell(hz(n), 0.65, 0.17)) for n, k in [("G4", 0.6), ("D5", 0.6), ("G5", 0.55)]],
        (0.2, 1.0, bonk(hz("G3"), 0.25, 0.07, 1.6)), (0.29, 0.6, bell(hz("B5"), 0.5, 0.12)), (0.37, 0.65, bell(hz("D6"), 0.5, 0.14))), 0.2, 0.3)

def ready(i):
    def hit(low, notes, long):
        return put((0, 1.2, bonk(hz(low), long, long / 4, 1.8)), (0, 0.14, tick(0.02, 600, 2600, 0.004)), *[(0, 0.5, wood(hz(n), long, long / 5)) for n in notes])
    return room(put((0, 0.75, hit("G3", ["G4"], 0.12)), (0.10, 0.75, hit("G3", ["G4"], 0.12)), (0.20, 1.1, hit("C4", ["C5", "G5", "E5"], 0.35))), 0.14, 0.2)

def tune(notes, bass, much=0.2, long=0.4, make=None):
    """A melody of (when, note, how loud) over low bonks."""
    make = make or (lambda f: 0.6 * wood(f, 0.35, 0.09) + 0.5 * bell(f, 0.35, 0.16))
    return room(put(*[(at, k, make(hz(n))) for at, n, k in notes], *[(at, k, bonk(hz(n), 0.25, 0.07, 1.5)) for at, n, k in bass]), much, long)

def round_won(i):
    return tune([(0, "G5", 0.7), (0.1, "G5", 0.6), (0.2, "C6", 0.8), (0.36, "E6", 0.9), (0.36, "C6", 0.5), (0.36, "G5", 0.5)], [(0, "C4", 0.7), (0.2, "E4", 0.7), (0.36, "C4", 1.0)])

def muted(f):
    """Rounder, for what is lost: no bells."""
    t = time(0.4)
    return tone(f * (1 + 0.006 * np.sin(2 * np.pi * 6 * t)), 0.4, 0.14, 0.008) + 0.3 * tone(f * 2, 0.4, 0.07, 0.008) + 0.1 * tone(f * 3, 0.4, 0.04, 0.008)

def round_lost(i):
    return tune([(0, "G4", 0.8), (0.16, "F4", 0.8), (0.32, "Eb4", 0.8), (0.5, "C4", 1.0), (0.5, "Eb4", 0.4)], [(0, "C3", 0.5), (0.5, "C3", 1.0)], 0.16, 0.3, muted)

def round_draw(i):
    return tune([(0, "G4", 0.8), (0.14, "D5", 0.8), (0.28, "G4", 0.9), (0.28, "D5", 0.4)], [(0, "G3", 0.7), (0.28, "G3", 0.8)], 0.16, 0.3)

def run_won(i):
    tail = [(0.96 + 0.07 * k, n, 0.3 - 0.03 * k) for k, n in enumerate(["C7", "G6", "E7", "C7", "G7", "E7"])]
    return tune([(0, "C5", 0.7), (0.11, "E5", 0.7), (0.22, "G5", 0.75), (0.33, "C6", 0.9), (0.55, "A5", 0.7), (0.66, "C6", 0.75), (0.77, "D6", 0.8), (0.9, "E6", 1.0), (0.9, "C6", 0.6), (0.9, "G5", 0.6), (0.9, "C5", 0.5)] + tail,
        [(0, "C4", 0.8), (0.33, "C4", 0.9), (0.55, "F3", 0.8), (0.77, "G3", 0.8), (0.9, "C4", 1.1), (0.9, "C3", 0.8)], 0.24, 0.5)

def run_over(i):
    return tune([(0, "E5", 0.6), (0.2, "D5", 0.65), (0.4, "C5", 0.7), (0.6, "A4", 0.75), (0.86, "G4", 0.8), (0.86, "C4", 0.7), (0.86, "E4", 0.6)], [(0, "A3", 0.5), (0.4, "F3", 0.6), (0.86, "C3", 0.9)], 0.22, 0.45, muted)


SOUNDS = [(hover, 1), (press, 3), (pick, 1), (back, 1), (slide, 1), (menu_in, 1), (menu_out, 1), (step, 1), (switch, 1), (lift, 1), (place, 3), (swap, 1), (buy, 2), (sell, 1), (reroll, 1),
    (freeze, 1), (thaw, 1), (refuse, 1), (merge, 1), (level, 1), (level_top, 1), (eat, 1), (gain, 1), (tier, 1), (ready, 1), (round_won, 1), (round_lost, 1), (round_draw, 1), (run_won, 1), (run_over, 1)]

# --- measuring ---

def weighed(x):
    """As BS.1770 weighs pitches: its two filters, the high shelf and the low cut, at 48 kHz."""
    n = 2 * len(x) + RATE
    z = np.exp(-2j * np.pi * np.fft.rfftfreq(n, 1 / RATE) / 48000.0)
    shelf = (1.53512485958697 - 2.69169618940638 * z + 1.19839281085285 * z ** 2) / (1 - 1.69065929318241 * z + 0.73248077421585 * z ** 2)
    cut = (1 - 2 * z + z ** 2) / (1 - 1.99004745483398 * z + 0.99007225036621 * z ** 2)
    return np.fft.irfft(np.fft.rfft(x, n) * shelf * cut, n)


def loudness(x):
    """LKFS of the loudest WINDOW; one that is shorter counts as if silence followed."""
    n = int(WINDOW * RATE)
    y = np.pad(weighed(x) ** 2, (n, n))
    total = np.concatenate([[0], np.cumsum(y)])
    return -0.691 + 10 * np.log10((total[n:] - total[:-n]).max() / n)


def finish(x):
    """No direct current, silent at both ends, not a sample longer than it is heard, and as loud as all others."""
    s = np.fft.rfft(x, 2 * len(x))
    f = np.fft.rfftfreq(2 * len(x), 1 / RATE)
    x = np.fft.irfft(s * f ** 4 / (f ** 4 + 45.0 ** 4))[:len(x)]
    heard = np.nonzero(np.abs(x) > np.abs(x).max() * 0.0015)[0][-1]
    x = x[:heard + 1]
    n = int(LAST * RATE)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    m = int(0.0005 * RATE)
    x[:m] *= np.linspace(0, 1, m)
    return np.pad(x, (0, 100)) * 10 ** ((LOUD - loudness(x)) / 20)  # the packing takes a moment to be silent too


def db(v):
    return 20 * np.log10(max(v, 1e-9))


def one(job):
    """Makes, packs and unpacks one take."""
    global DICE
    sound, i = job
    name = sound.__name__ + ("_%d" % (i + 1) if i else "")
    DICE = np.random.default_rng(zlib.crc32(name.encode()))
    whole = np.rint(finish(sound(i)) * 32767).astype(np.int64)
    data = qoa.pack(whole, RATE)
    return name, whole, data, qoa.unpack(data)


def make():
    """name -> samples, as they come out of the files, and what is wrong with them."""
    os.makedirs(OUT, exist_ok=True)
    out, bad, size = {}, [], 0
    print("%-12s %6s %7s %6s %7s %8s %6s %6s %6s" % ("", "s", "LKFS", "peak", "pitch", ">6 kHz", "ends", "DC", "noise"))
    with ProcessPoolExecutor() as pool:
        done = list(pool.map(one, [(sound, i) for sound, takes in SOUNDS for i in range(takes)]))
    for name, whole, data, came in done:
        with open(os.path.join(OUT, name + ".qoa"), "wb") as f:
            f.write(data)
        size += len(data)
        out[name] = x = came / 32768.0
        power = np.abs(np.fft.rfft(x)) ** 2
        f = np.fft.rfftfreq(len(x), 1 / RATE)
        peak, loud, bright = db(np.abs(x).max()), loudness(x), power[f > 6000].sum() / power.sum()
        ends, dc = max(abs(x[0]), abs(x[-1])), abs(x.mean())
        lost = db(np.sqrt(np.mean((came - whole) ** 2.0)) / np.sqrt(np.mean(whole ** 2.0)))
        print("%-12s %6.3f %7.1f %6.1f %7.0f %7.1f%% %6.0f %6.0f %6.0f" % (name, len(x) / RATE, loud, peak, (f * power).sum() / power.sum(), 100 * bright, db(ends), db(dc), lost))
        for wrong, what in [(peak > PEAK, "peaks too high"), (abs(loud - LOUD) > 0.3, "is not as loud as the others"), (bright > 0.05, "is shrill"),
                (ends > 0.003, "clicks at an end"), (dc > 0.001, "has direct current"), (lost > -25, "lost too much in the file")]:
            if wrong:
                bad.append("%s %s" % (name, what))
    known = {n + ".qoa" for n in out}
    for n in os.listdir(OUT):
        if n.endswith(".qoa") and n not in known:
            os.remove(os.path.join(OUT, n))
    print("%d files, %.1f s, %.0f KB" % (len(out), sum(len(x) for x in out.values()) / RATE, size / 1e3))
    return out, bad


# --- for ears and eyes ---

def listen(sounds):
    """As loud as view/sound.gd plays them, with everything at 100%."""
    text = open(os.path.join(ROOT, "view", "sound.gd"), encoding="utf-8").read()
    level_of = {n: float(v) for n, v in re.findall(r'"(\w+)": \[(-?[\d.]+),', text)}
    row = []
    for name in sounds:
        row.append((name, name, 1.0))
        if name == "step":
            row += [("step, at %d%%" % (10 * k), name, 0.8 + 0.06 * k) for k in range(0, 11, 2)]
        if name == "merge":
            row += [("merge, second step", name, 2 ** (4 / 12))]
    parts, at, times = [], 0.0, []
    for says, name, pitch in row:
        x = sounds[name]
        x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x) * 10 ** (level_of[re.sub(r"_\d$", "", name)] / 20)
        times.append("%6.2f  %s" % (at, says))
        x = np.concatenate([x, np.zeros(int(0.6 * RATE))])
        parts.append(x)
        at += len(x) / RATE
    os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
    with wave.open(os.path.join(ROOT, "build", "sounds.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(np.rint(np.concatenate(parts) * 32767).astype("<i2").tobytes())
    with open(os.path.join(ROOT, "build", "sounds.txt"), "w") as f:
        f.write("\n".join(times) + "\n")
    print("build/sounds.wav, and the times in build/sounds.txt")


def look(sounds):
    """0 to 11 kHz from bottom to top with a line at every 2 kHz, 80 dB from black to white, and the wave under it."""
    from PIL import Image, ImageDraw
    tall, wave_h, per, across = 128, 40, 0.004, 4
    cells = []
    for name, x in sounds.items():
        n, hop = 1024, int(per * RATE)
        y = np.pad(x, (n // 2, n))
        s = np.array([np.abs(np.fft.rfft(y[k:k + n] * np.hanning(n)))[:256] for k in range(0, len(x) + n // 2, hop)]).T
        v = np.clip(1 + 20 * np.log10(s / 60.0 + 1e-9) / 80, 0, 1)[::-1].reshape(tall, 2, -1).max(1)
        rgb = np.stack([np.clip(v * 2, 0, 1), np.clip(v * 2 - 0.7, 0, 1), np.clip(0.5 * np.sin(v * np.pi) + np.clip(v * 4 - 3, 0, 1), 0, 1)], -1)
        for k in range(2, 11, 2):
            rgb[tall - int(k * 1000 / (RATE / 2 / 512) / 2), ::4] += 0.25
        img = Image.new("RGB", (v.shape[1] * 2, tall + wave_h + 14))
        img.paste(Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).resize((v.shape[1] * 2, tall)), (0, 14))
        d = ImageDraw.Draw(img)
        d.text((2, 1), "%s %.2fs" % (name, len(x) / RATE), fill=(255, 220, 140))
        for c in range(v.shape[1]):
            part = x[c * hop:(c + 1) * hop]
            if len(part):
                mid = 14 + tall + wave_h // 2
                d.line([(2 * c, mid - part.max() * 40), (2 * c, mid - part.min() * 40)], fill=(140, 200, 255))
        cells.append(img)
    rows, line, wide = [], [], 0
    for c in cells:
        if wide + c.width > 1500:
            rows.append(line)
            line, wide = [], 0
        line.append(c)
        wide += max(c.width, 90) + 10
    rows.append(line)
    sheet = Image.new("RGB", (1540, len(rows) * (tall + wave_h + 24)), (40, 36, 33))
    for r, line in enumerate(rows):
        at = 6
        for c in line:
            sheet.paste(c, (at, r * (tall + wave_h + 24) + 4))
            at += max(c.width, 90) + 10
    os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
    sheet.save(os.path.join(ROOT, "build", "sounds.png"))
    print("build/sounds.png")


if __name__ == "__main__":
    made, bad = make()
    if "listen" in sys.argv:
        listen(made)
    if "look" in sys.argv:
        look(made)
    if bad:
        sys.exit("\n".join(bad))

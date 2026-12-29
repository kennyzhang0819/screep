#!/usr/bin/env python3
"""The sounds of the interface, all of it worked out here: no samples (docs/sound.md). Needs numpy.

    python3 tools/sound/interface.py          # writes art/sound/, measures all of it, and fails if one is off
    python3 tools/sound/interface.py listen   # and build/sounds.wav: all in a row, as loud as in the game, with the times in build/sounds.txt
    python3 tools/sound/interface.py bring door.wav click   # packs a recording as art/sound/click.qoa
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
LOUD = -26.0  # LKFS (ITU-R BS.1770) of the loudest WINDOW of every sound
WINDOW = 0.1  # seconds: about as long as the ear adds up
PEAK = -4.0  # dBFS, at most
LAST = 0.006  # seconds every sound takes to be gone at its end

# --- what they are made of ---

def time(long):
    return np.arange(int(long * RATE)) / RATE


def noise(long, lo, hi):
    """Between two pitches, softly cut off."""
    n = len(time(long))
    s = np.fft.rfft(DICE.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / RATE)
    s *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1.0)) ** 4) / np.sqrt(1 + (f / hi) ** 6)
    x = np.fft.irfft(s, n)
    return x / np.sqrt(np.mean(x * x))


def knock(modes, hit=0.0008, long=0.05, hiss=0.25):
    """Something small is hit by something hard: a burst of noise as long as they touch, and the body it goes through. `modes` are (pitch,
    seconds to a third, how loud). They fade within a few waves, so none is heard as a tone; no two takes have quite the same."""
    t = time(long)
    burst = noise(long, 150, 9000) * np.exp(-t / hit) * np.clip(t / 0.0002, 0, 1)
    out = hiss * burst
    for f, fade, k in modes:
        f *= DICE.uniform(0.95, 1.05)
        ring = np.exp(-t / fade) * np.sin(2 * np.pi * f * t)
        ring /= np.sqrt(np.sum(ring * ring))
        out = out + k * np.fft.irfft(np.fft.rfft(burst, 2 * len(t)) * np.fft.rfft(ring, 2 * len(t)))[:len(t)]
    return out


def put(*parts):
    """Lays sounds over one another: (when, how loud, sound)."""
    n = max(int(at * RATE) + len(x) for at, _, x in parts)
    out = np.zeros(n)
    for at, k, x in parts:
        out[int(at * RATE):int(at * RATE) + len(x)] += k * x
    return out


def air(long, pitches, wide, top=0.62):
    """Noise through a band `wide` octaves to either side that goes through `pitches`. It swells until `top` of the way and falls faster."""
    size, hop = 1024, 128
    n = len(time(long))
    x = DICE.standard_normal(n + 2 * size)
    f = np.maximum(np.fft.rfftfreq(size, 1 / RATE), 20.0)
    win = np.hanning(size + 1)[:-1]
    out = np.zeros(len(x))
    for at in range(0, len(x) - size, hop):
        k = np.clip((at + size / 2 - size) / n, 0, 1)
        mid = np.exp(np.interp(k, np.linspace(0, 1, len(pitches)), np.log(pitches)))
        band = np.exp(-0.5 * (np.log2(f / mid) / wide) ** 2) / np.sqrt(f / 500.0)
        out[at:at + size] += win * np.fft.irfft(np.fft.rfft(win * x[at:at + size]) * band, size)
    out = out[size:size + n]
    k = np.linspace(0, 1, n)
    swell = np.where(k < top, np.sin(np.pi / 2 * np.minimum(k / top, 1)) ** 2.2, np.cos(np.pi / 2 * np.clip((k - top) / (1 - top), 0, 1)) ** 1.6)
    # Air is never even: it flutters a little.
    slow = np.interp(np.arange(n), np.arange(0, n + 900, 900), DICE.uniform(0.8, 1.15, len(np.arange(0, n + 900, 900))))
    return out * swell * slow


# --- the sounds; `i` tells the takes of one apart ---

def click(i):
    """A small wooden key: down, and softer as it comes back up."""
    size = [1.0, 1.08, 0.93][i]
    body = [(240, 0.0050, 0.55), (430, 0.0048, 1.0), (790, 0.0034, 0.8), (1310, 0.0022, 0.6), (2240, 0.0013, 0.4), (3700, 0.0007, 0.2)]
    up = [(620, 0.0030, 0.8), (1120, 0.0022, 0.8), (1900, 0.0014, 0.6), (3100, 0.0008, 0.3)]
    return put((0, 1, knock([(f * size, fade, k) for f, fade, k in body])), ([0.026, 0.030, 0.023][i], 0.3, knock([(f * size, fade, k) for f, fade, k in up], 0.0006, 0.03)))


def dull(i):
    """The same key, held fast: felt under it, and nothing comes back."""
    size = [1.0, 0.92][i]
    return knock([(f * size, fade, k) for f, fade, k in [(150, 0.0085, 0.8), (265, 0.0075, 1.0), (480, 0.0040, 0.6), (870, 0.0018, 0.25)]], 0.0022, 0.07, 0.05)


def whoosh(i):
    long, pitches = [(0.28, [260, 620, 950, 420]), (0.31, [240, 560, 860, 380]), (0.26, [290, 680, 1020, 460])][i]
    return air(long, pitches, 0.95)


SOUNDS = [(click, 3), (dull, 2), (whoosh, 3)]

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


def tonal(x):
    """The share of all it has that is within a sixth of an octave: noise has little anywhere, a tone nearly all in one place."""
    n = max(len(x), 8192)
    power = np.abs(np.fft.rfft(x, n)) ** 2
    f = np.fft.rfftfreq(n, 1 / RATE)
    total = np.concatenate([[0], np.cumsum(power)])
    return max(total[np.searchsorted(f, m * 2 ** (1 / 12))] - total[np.searchsorted(f, m / 2 ** (1 / 12))] for m in np.geomspace(100, 8000, 160)) / power.sum()


def finish(x):
    """No direct current, silent at both ends, not a sample longer than it is heard, and as loud as all others."""
    x = np.pad(x, (0, int(0.03 * RATE)))
    f = 1j * np.fft.rfftfreq(4 * len(x), 1 / RATE)
    x = np.fft.irfft(np.fft.rfft(x, 4 * len(x)) * f ** 2 / (f ** 2 + 2 ** 0.5 * 70.0 * f + 70.0 ** 2), 4 * len(x))[:len(x)]
    heard = np.nonzero(np.abs(x) > np.abs(x).max() * 0.0015)[0][-1]
    x = x[:heard + 1]
    n = int(LAST * RATE)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    m = int(0.0005 * RATE)
    x[:m] *= np.linspace(0, 1, m)
    return np.pad(x, (qoa.SLICE, 100)) * 10 ** ((LOUD - loudness(x)) / 20)  # what is loud from its first sample on cannot be packed cleanly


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
    print("%-12s %6s %7s %6s %7s %8s %6s %6s %6s %6s" % ("", "s", "LKFS", "peak", "pitch", ">6 kHz", "ends", "DC", "noise", "tonal"))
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
        print("%-12s %6.3f %7.1f %6.1f %7.0f %7.1f%% %6.0f %6.0f %6.0f %5.0f%%" % (name, len(x) / RATE, loud, peak, (f * power).sum() / power.sum(), 100 * bright, db(ends), db(dc), lost, 100 * tonal(x)))
        for wrong, what in [(peak > PEAK, "peaks too high"), (abs(loud - LOUD) > 0.3, "is not as loud as the others"), (bright > 0.05, "is shrill"), (tonal(x) > 0.35, "has a tone"),
                (ends > 0.003, "clicks at an end"), (dc > 0.001, "has direct current"), (lost > -25, "lost too much in the file")]:
            if wrong:
                bad.append("%s %s" % (name, what))
    print("%d files, %.1f s, %.0f KB" % (len(out), sum(len(x) for x in out.values()) / RATE, size / 1e3))
    return out, bad


def bring(path, name):
    """A recording in place of a sound that is made here: cut, as loud as all others, and packed."""
    with wave.open(path) as f:
        rate, wide, many = f.getframerate(), f.getsampwidth(), f.getnchannels()
        raw = np.frombuffer(f.readframes(f.getnframes()), np.uint8).reshape(-1, wide)
    if wide not in (2, 3):
        sys.exit("a WAV of 16 or 24 bits, please")
    x = (raw[:, -1].astype(np.int8).astype(float) * 256 + raw[:, -2]) / 32768.0
    x = x.reshape(-1, many).mean(1)
    if rate != RATE:
        x = np.interp(np.arange(0, len(x) - 1, rate / RATE), np.arange(len(x)), x)
    x = finish(x[np.nonzero(np.abs(x) > np.abs(x).max() * 0.01)[0][0]:])
    x *= min(1.0, 10 ** (PEAK / 20) / np.abs(x).max())
    data = qoa.pack(np.rint(x * 32767).astype(np.int64), RATE)
    with open(os.path.join(OUT, name + ".qoa"), "wb") as f:
        f.write(data)
    print("%s.qoa: %.2f s, %.1f LKFS, peak %.1f dBFS, %.0f KB" % (name, len(x) / RATE, loudness(x), db(np.abs(x).max()), len(data) / 1e3))


# --- for ears and eyes ---

def listen(sounds):
    """As loud as view/sound.gd plays them, with everything at 100%."""
    text = open(os.path.join(ROOT, "view", "sound.gd"), encoding="utf-8").read()
    level_of = {n: float(v) for n, v in re.findall(r'"(\w+)": \[(-?[\d.]+),', text)}
    row = [(name, [(0.0, name)]) for name in sounds]
    # As they come in the game.
    row += [("a few buttons", [(0.35 * k, n) for k, n in enumerate(["click", "click_2", "click_3", "click", "click_3"])]), ("a button that is not possible", [(0, "dull"), (0.4, "dull_2")]),
        ("a page: click and whoosh", [(0, "click"), (0.02, "whoosh")]), ("and back", [(0, "click_2"), (0.02, "whoosh_3")])]
    parts, at, times = [], 0.0, []
    for says, which in row:
        x = put(*[(when, 10 ** (level_of[re.sub(r"_\d$", "", n)] / 20), sounds[n]) for when, n in which])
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
    if "bring" in sys.argv:
        bring(*sys.argv[2:4])
        sys.exit()
    made, bad = make()
    if "listen" in sys.argv:
        listen(made)
    if "look" in sys.argv:
        look(made)
    if bad:
        sys.exit("\n".join(bad))

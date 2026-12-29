"""Packs a mono sound as QOA (qoaformat.org), a fifth the size of a WAV: Godot plays it as it is, as an AudioStreamWAV."""
import struct
import numpy as np

SLICE, FRAME = 20, 5120  # samples
SCALES = np.array([1, 7, 21, 45, 84, 138, 211, 304, 421, 562, 731, 928, 1157, 1419, 1715, 2048])
NEAREST = np.array([7, 7, 7, 5, 5, 3, 3, 1, 0, 0, 2, 2, 4, 4, 6, 6, 6])  # the step for a rest of -8 to 8 scales
STEPS = np.array([0.75, -0.75, 2.5, -2.5, 4.5, -4.5, 7.0, -7.0])
REST = (np.sign(STEPS) * np.floor(np.abs(SCALES[:, None] * STEPS) + 0.5)).astype(np.int64)  # what a step stands for, by scale


def _after(history, weights, rest, now):
    """The predictor once it has seen `now`; the last axis is its four taps."""
    delta = (rest >> 4)[..., None]
    return np.concatenate([history[..., 1:], now[..., None]], -1), weights + np.where(history < 0, -delta, delta)


def pack(sound, rate):
    """`sound` is whole numbers of 16 bits."""
    x = np.asarray(sound, np.int64)
    out = [b"qoaf", struct.pack(">I", len(x))]
    history, weights = np.zeros(4, np.int64), np.array([0, 0, -(1 << 13), 1 << 14])
    all16 = np.arange(16)
    for f in range(0, len(x), FRAME):
        part = x[f:f + FRAME]
        many = (len(part) + SLICE - 1) // SLICE
        out.append(struct.pack(">I", 1 << 24 | rate) + struct.pack(">HH", len(part), 8 + 16 + 8 * many))
        out.append(history.astype(">i2").tobytes() + weights.astype(">i2").tobytes())
        for s in range(0, len(part), SLICE):
            # All sixteen scales at once, and the one that comes nearest is kept.
            h, w = np.repeat(history[None], 16, 0), np.repeat(weights[None], 16, 0)
            off = np.zeros(16)
            steps = []
            for v in part[s:s + SLICE]:
                guess = (h * w).sum(1) >> 13
                n = np.clip(np.rint((v - guess) / SCALES), -8, 8).astype(np.int64)
                q = NEAREST[n + 8]
                rest = REST[all16, q]
                now = np.clip(guess + rest, -32768, 32767)
                # Weights that run away would not fit their 16 bits.
                far = np.maximum(0, ((w * w).sum(1) >> 18) - 0x8FF)
                off += (v - now) ** 2.0 + far * far
                h, w = _after(h, w, rest, now)
                steps.append(q)
            best = int(np.argmin(off))
            history, weights = h[best], w[best]
            word = best
            for i in range(SLICE):
                word = word << 3 | (int(steps[i][best]) if i < len(steps) else 0)
            out.append(struct.pack(">Q", word))
    return b"".join(out)


def unpack(data):
    """The samples, to hold them against what was packed."""
    n = struct.unpack(">I", data[4:8])[0]
    out, at = [], 8
    while len(out) < n:
        many = struct.unpack(">H", data[at + 4:at + 6])[0]
        h = [int(v) for v in np.frombuffer(data[at + 8:at + 16], ">i2")]
        w = [int(v) for v in np.frombuffer(data[at + 16:at + 24], ">i2")]
        at += 24
        for s in range(0, many, SLICE):
            word = struct.unpack(">Q", data[at:at + 8])[0]
            at += 8
            for i in range(min(SLICE, many - s)):
                rest = int(REST[word >> 60][word >> (57 - 3 * i) & 7])
                now = max(-32768, min(32767, (sum(a * b for a, b in zip(h, w)) >> 13) + rest))
                d = rest >> 4
                w = [b + (-d if a < 0 else d) for a, b in zip(h, w)]
                h = h[1:] + [now]
                out.append(now)
    return np.array(out)

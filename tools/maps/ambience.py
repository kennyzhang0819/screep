"""What moves round the arenas and is no part of their pictures: a tile of noise that wind, fog and waves go by, and the
small things in the air. Drawn by view/ambience.gd.
Run: python3 -I tools/maps/ambience.py (writes art/rich/maps/noise.png and drift.png)
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

MAPS = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "art", "rich", "maps")
SIZE = 256
CELL = (24, 16)  # as in view/ambience.gd

# A row for each thing and a cell for each of its frames. The letters are tones, light to dark: they are coloured in the game.
DRIFT = {
    "dot": ["#"],
    "leaf": ["##.\n.##", ".#\n##\n#.", "###", "#.\n##\n.#"],
    "puff": [".#.\n###", ".##.\n####\n.##.", "#.##.\n.####\n##.#.", "#..#.\n..#..\n.#..#\n#..#.", "#....\n...#.\n.....\n.#..."],
    "gull": ["##...........##\n.####.....####.\n...#########...\n......###......\n.......#.......",
             "...............\n.###.......###.\n#..####.####..#\n.....#####.....\n.......#.......",
             "...............\n...##.....##...\n..####...####..\n.#...#####...#.\n.......#......."],
    "sand": ["..####..........\n######..###.....", "....#####.......\n..####....####..", ".......#####....\n...#######...###"],
    "devil": ["..##.##..\n#.#####.#\n.######..\n..#####..\n..####.#.\n#..###...\n...###...\n...##....\n....##...\n....#....\n..#.#..#.",
              ".###.##..\n..######.\n#.#####..\n..######.\n...####..\n..####..#\n...##....\n....##...\n...##....\n....#....\n.#..#.#..",
              "..#####..\n.######.#\n..#####..\n#.######.\n..####...\n...####..\n.#.###...\n...##....\n...###...\n....#....\n..##.#..."],
}


def hills(rng, sizes):
    """Soft noise that repeats, with as much of every height from 0 to 1."""
    n = sum(ndi.gaussian_filter(rng.standard_normal((SIZE, SIZE)), s, mode="wrap") * s * k for s, k in sizes)
    order = np.argsort(n, axis=None)
    out = np.empty(SIZE * SIZE)
    out[order] = np.linspace(0, 255, SIZE * SIZE)
    return np.round(out.reshape(SIZE, SIZE)).astype(np.uint8)


if __name__ == "__main__":
    rng = np.random.default_rng(8)
    noise = [hills(rng, lot) for lot in (((22, 1.0), (10, 0.5), (4.5, 0.22), (2.2, 0.08)), ((17, 1.0), (7, 0.4)), ((1.3, 1.0), (3, 0.7)))]
    Image.fromarray(np.stack(noise, 2)).save(os.path.join(MAPS, "noise.png"), optimize=True)
    sheet = np.zeros((CELL[1] * len(DRIFT), CELL[0] * max(len(f) for f in DRIFT.values()), 2), np.uint8)
    sheet[..., 0] = 255
    for row, frames in enumerate(DRIFT.values()):
        for col, frame in enumerate(frames):
            lines = frame.split("\n")
            x0, y0 = col * CELL[0] + (CELL[0] - max(map(len, lines))) // 2, row * CELL[1] + (CELL[1] - len(lines)) // 2
            for y, line in enumerate(lines):
                for x, ch in enumerate(line):
                    sheet[y0 + y, x0 + x, 1] = 255 * (ch == "#")
    Image.fromarray(sheet, "LA").save(os.path.join(MAPS, "drift.png"), optimize=True)

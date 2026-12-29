"""Pack Poly Haven track maps and bake an original, seamless road-maintenance mask.

Pass the directory containing the three 1k JPG maps from art/ASPHALT.md.
Run with Python, Pillow, NumPy and SciPy. No runtime downloads or generation.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import map_coordinates

ROOT = Path(__file__).resolve().parents[1]
W, H = 512, 2048
RNG = np.random.default_rng(932)


def aggregate(source):
    def read(name):
        with Image.open(source / f"asphalt_track_{name}_1k.jpg") as img:
            return np.asarray(img.convert("RGB").resize((512, 512), Image.Resampling.LANCZOS), dtype=float)

    # XY tangent normal, exposed aggregate, binder roughness. Shader reconstructs Z.
    normal = read("nor_gl")[:, :, :2]
    grey = read("diff").mean(axis=2)
    roughness = read("rough").mean(axis=2)
    packed = np.dstack((normal, grey * 3.8, roughness))
    Image.fromarray(packed.clip(0, 255).astype("uint8")).save(ROOT / "asphalt_grain.png")


def noise(x_frequency, y_frequency):
    grid = RNG.normal(size=(y_frequency, x_frequency))
    y, x = np.mgrid[:H, :W]
    return map_coordinates(grid, (y*y_frequency/H, x*x_frequency/W), mode="grid-wrap")


def repairs():
    # This tile is 16 by ~64 m. Keep repairs clear of the borders.
    mask = Image.new("L", (W, H))
    pen = ImageDraw.Draw(mask)
    for x, y, w, h in [(35, 150, 46, 67), (395, 1070, 71, 220), (161, 1258, 58, 112)]:
        pen.rectangle((x, y, x+w, y+h), fill=57, outline=120, width=1)
    for _ in range(16):
        x, y = RNG.uniform(74, W-74), RNG.uniform(85, H-155)
        angle = RNG.uniform(-1.1, 1.1)
        trail = [(x, y)]
        for step in range(RNG.integers(12, 41)):
            dx, dy = RNG.normal((np.sin(angle)*2, np.cos(angle)*3), (1.6, 1.25))
            x, y = x+dx, y+dy
            if not (10 < x < W-10 and 10 < y < H-10):
                break
            trail.append((x, y))
            if step == 7:
                pen.line([(x, y), (x-6, y+5), (x-7, y+13), (x-15, y+22)], fill=89)
        pen.line(trail, fill=189, width=1)
    # Break up lane-parallel streaks with two lengths of anisotropic noise.
    streaks = 125 + noise(128, 16)*31 + noise(48, 8)*22
    variation = 128 + noise(5, 20)*34 + noise(29, 116)*12 + noise(80, 320)*7
    sealant = np.asarray(mask.filter(ImageFilter.GaussianBlur(radius=.47)))
    atlas = np.dstack([variation, sealant, streaks])
    Image.fromarray(atlas.clip(0, 255).astype("uint8")).save(ROOT / "asphalt_wear.png")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    aggregate(parser.parse_args().source)
    repairs()

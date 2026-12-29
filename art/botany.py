"""Original, deterministic foliage cutout atlas. Run with Python 3 and Pillow."""
from pathlib import Path
from math import sin, cos, sqrt, pi
from random import Random
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[1]
rng = Random(74858)
unit = rng.uniform
n = 512
texture = Image.new("RGBA", (3 * n, 2 * n))


def dye(color, light):
    return tuple(min(255, int(c * light)) for c in color)


def blade(start, end, bend, width, green, factor):
    x, y = start
    dx, dy = end[0] - x, end[1] - y
    length = max(.5, sqrt(dx * dx + dy * dy))
    ax, ay = -dy / length, dx / length
    middle = []
    left = []
    right = []
    for t in (0, .23, .52, .81, 1):
        k = 4 * t * (1 - t)
        cx = x + dx * t + ax * bend * k
        cy = y + dy * t + ay * bend * k
        w = width * (1 - t) * (.45 + 3 * t)
        middle.append((cx, cy))
        left.append((cx + ax * w, cy + ay * w))
        right.append((cx - ax * w, cy - ay * w))
    draw.polygon(left + middle[::-1], fill=dye(green, factor))
    draw.polygon(right + middle[::-1], fill=dye(green, .74 * factor))


def frond():
    for j in range(66, 0, -1):
        t = j / 67
        for side in (-1, 1):
            base = (256 + 10 * sin(t * 6), 504 - t * 470)
            width = (sin(t * pi) ** .63) * (229 - t * 30)
            top = (base[0] + side * width * unit(.82, 1.05), max(10, base[1] - unit(36, 78)))
            blade(base, top, -side * unit(7, 24), unit(4, 8), (88, 133, 47), unit(.8, 1.44))
    for j in range(100):
        t = j / 100
        draw.line([(256 + 10 * sin(6 * i), 504 - 496 * i) for i in (t, t + .01)],
                  fill=(159, 164, 74), width=int(12 * (1 - t)) + 2)


def spray(kind):
    for i in range(32):
        dx = unit(-1, 1)
        tip = (256 + dx * 207, 236 - sqrt(1 - dx * dx) * unit(19, 201))
        x, y = 256 + unit(-49, 49), 504
        draw.line((x, y, *tip), fill=(61, 66, 37), width=unit_width(kind))
        hue = unit(.75, 1.24)
        steps = 42 if kind == "needle" else 22
        for j in range(steps):
            t = unit(.15, 1)
            pos = (x + (tip[0] - x) * t, y + (tip[1] - y) * t)
            light = hue * (1.3 - pos[1] / 600)
            for side in [-1, 1]:
                angle = side * unit(.35, 1.24) + dx * .48
                length = unit(22, 53)
                end = (pos[0] + length * sin(angle), pos[1] - length * cos(angle))
                if kind == "needle":
                    blade(pos, end, 7 * side, unit(1, 3), (68, 101, 37), light * unit(.68, 1.6))
                else:
                    olive = kind == "olive"
                    green = (127, 147, 90) if olive else (59, 104, 43)
                    blade(pos, end, 3 * side, unit(4, 7) if olive else unit(6, 14), green, light * unit(.66, 1.44))
        if kind == "flower":
            for k in range(18):
                a = unit(0, pi * 2)
                u, v = tip[0] + 28 * cos(a), tip[1] + 28 * sin(a)
                for m in range(3):
                    theta = a + m * 2 * pi / 3
                    blade((u, v), (u + cos(theta) * 16, v + sin(theta) * 16), 4, 9, (237, 43, 92), unit(.67, 1.21))
                draw.ellipse((u - 2, v - 2, u + 2, v + 2), fill=(255, 210, 120))


def unit_width(kind):
    return 3 if kind == "needle" else 5


def grass():
    for i in range(100):
        x = unit(86, 425)
        tip = (x + unit(-140, 140), 505 - unit(110, 478))
        blade((x, 510), tip, unit(-60, 60), unit(1, 7), (169, 172, 71), unit(.53, 1.31))
        if i % 7 == 0:
            blade((x, 510), tip, 0, 1.5, (198, 184, 109), .94)
            blade(tip, (tip[0] * 1.03 - 6, tip[1] - 42), 1, 6, (238, 213, 121), unit(.9, 1.14))


def bark():
    draw.rectangle((0, 0, n, n), fill=(110, 84, 59))
    for i in range(6000):
        p = unit(0, n), unit(0, n)
        blade(p, (p[0] + unit(-18, 18), p[1] + unit(25, 118)), unit(-6, 6),
              unit(2, 12), (122, 101, 75), unit(.52, 1.39))


for index, emit in enumerate([frond, lambda: spray("needle"), lambda: spray("olive"),
                              grass, lambda: spray("flower"), bark]):
    cell = Image.new("RGBA", (n, n))
    draw = ImageDraw.Draw(cell)
    emit()
    texture.paste(cell, ((index % 3) * n, (index // 3) * n))
texture.save(root / "foliage.png", optimize=True)

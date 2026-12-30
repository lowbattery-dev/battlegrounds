"""The chart of the coast and the five photographs on the chart table.

Run: blender -b --factory-startup -t 2 -P art/lobby/paper.py
The chart is drawn here (coast, depths, lights); the photographs are cuts from Poly Haven's CC0
panoramas, printed with a white edge. Writes game/art/lobby/tex/chart.jpg and photos.jpg."""
import math
import os

import bpy
import numpy as np
from mathutils import Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "game", "art", "lobby", "tex"))
SKIES = "C:/projects/BattleGrounds/downloads/polyhaven/skies/"


def save(name, rgb):
    h, w, _ = rgb.shape
    img = bpy.data.images.new(name, w, h, alpha=False)
    img.colorspace_settings.name = "sRGB"
    px = np.ones((h, w, 4), dtype=np.float32)
    px[:, :, :3] = np.clip(rgb[::-1], 0, 1)
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = os.path.join(OUT, name)
    img.file_format = "JPEG"
    img.save(quality=88)


def field(w, h, scale, seed, octaves=5):
    out = np.zeros((h, w), dtype=np.float32)
    step = 4
    for j in range(0, h, step):
        for i in range(0, w, step):
            out[j:j + step, i:i + step] = noise.fractal(Vector((i / scale + seed, j / scale, seed * 0.37)), 1.0, 2.0, octaves)
    for _ in range(3):
        out = (out + np.roll(out, 1, 0) + np.roll(out, -1, 0) + np.roll(out, 1, 1) + np.roll(out, -1, 1)) / 5
    return out


def chart():
    w, h = 768, 576
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    land = field(w, h, 170, 3.1) + (x / w - 0.55) * 1.6 + 0.25 * np.sin(y / 90)
    paper = np.array([0.80, 0.73, 0.57])
    rgb = np.ones((h, w, 3)) * paper
    sea = land < 0
    rgb[sea] = [0.70, 0.73, 0.66]
    rgb[(land > -0.14) & sea] = [0.62, 0.70, 0.68]
    for level, dark in ((-0.14, 0.55), (-0.34, 0.75), (-0.58, 0.8), (-0.85, 0.85)):
        edge = (land > level) != (np.roll(land, 1, 1) > level)
        edge |= (land > level) != (np.roll(land, 1, 0) > level)
        rgb[edge] *= dark
    coast = sea != np.roll(sea, 2, 1)
    coast |= sea != np.roll(sea, 2, 0)
    rgb[coast] = [0.14, 0.12, 0.10]
    for level in (0.18, 0.36, 0.56, 0.8):
        edge = (land > level) != (np.roll(land, 1, 1) > level)
        rgb[edge] = [0.45, 0.33, 0.2]
    # Grid, courses, lights with their arcs and depth marks.
    for k in range(0, w, 96):
        rgb[:, k] *= 0.82
    for k in range(0, h, 96):
        rgb[k, :] *= 0.82
    rng = np.random.default_rng(5)
    for _ in range(260):
        i, j = rng.integers(10, w - 10), rng.integers(10, h - 10)
        if land[j, i] < -0.1:
            for k in range(int(rng.integers(1, 3))):
                rgb[j:j + 7, i + k * 6:i + k * 6 + 3] *= 0.45
    def line(a, b, colour, dash=0):
        a, b = np.array(a, float), np.array(b, float)
        n = int(np.linalg.norm(b - a))
        for s in range(n):
            if dash and (s // dash) % 2:
                continue
            p = a + (b - a) * s / n
            i, j = int(p[0]), int(p[1])
            if 1 < i < w - 2 and 1 < j < h - 2:
                rgb[j - 1:j + 1, i - 1:i + 1] = colour
    line((60, 500), (250, 250), [0.5, 0.08, 0.06], 14)
    line((250, 250), (330, 90), [0.5, 0.08, 0.06], 14)
    for lx, ly in ((250, 250), (330, 90), (420, 430)):
        r = np.hypot(x - lx, y - ly)
        a = np.arctan2(y - ly, x - lx)
        rgb[(np.abs(r - 46) < 1.3) & (np.abs(a - 2.6) < 0.9)] = [0.55, 0.1, 0.4]
        rgb[r < 6] = [0.55, 0.1, 0.4]
    cx, cy = 120, 120
    for k in range(32):
        a = k / 32 * math.tau
        long = 70 if k % 8 == 0 else 50 if k % 4 == 0 else 38
        line((cx + math.cos(a) * 14, cy + math.sin(a) * 14), (cx + math.cos(a) * long, cy + math.sin(a) * long), [0.2, 0.17, 0.14])
    r = np.hypot(x - cx, y - cy)
    rgb[(np.abs(r - 36) < 1) | (np.abs(r - 58) < 1)] = [0.2, 0.17, 0.14]
    rgb[:10, :] = rgb[-10:, :] = paper * 0.96
    rgb[:, :10] = rgb[:, -10:] = paper * 0.96
    rgb *= (0.9 + 0.12 * field(w, h, 60, 9.0) + rng.normal(0, 0.012, (h, w)))[..., None]
    # Two folds.
    for k in (w // 3, 2 * w // 3):
        rgb[:, k - 2:k] *= 1.08
        rgb[:, k:k + 2] *= 0.88
    save("chart.jpg", rgb)


def photos():
    shots = [("abandoned_hopper_terminal_02_flat.jpg", 0.12, 0.5), ("stierberg_sunrise_flat.jpg", 0.3, 0.5),
             ("abandoned_hopper_terminal_01_flat.jpg", 0.55, 0.5), ("snowy_hillside_flat.jpg", 0.4, 0.52),
             ("abandoned_hopper_terminal_03_flat.jpg", 0.75, 0.5)]
    tw, th = 256, 196
    sheet = []
    for name, fx, fy in shots:
        img = bpy.data.images.load(SKIES + name)
        W, H = img.size
        px = np.empty(W * H * 4, dtype=np.float32)
        img.pixels.foreach_get(px)
        px = px.reshape(H, W, 4)[::-1, :, :3]
        cw, ch = int(W * 0.14), int(W * 0.14 * (th - 24) / (tw - 24))
        x0, y0 = int(W * fx - cw / 2), int(H * fy - ch / 2)
        cut = px[y0:y0 + ch, x0:x0 + cw]
        ix = (np.arange(tw - 24) * cw / (tw - 24)).astype(int)
        iy = (np.arange(th - 24) * ch / (th - 24)).astype(int)
        small = cut[iy][:, ix]
        # Old black and white prints, a little warm.
        grey = small @ np.array([0.3, 0.55, 0.15])
        grey = np.clip((grey - 0.45) * 1.15 + 0.45, 0, 1)
        card = np.ones((th, tw, 3)) * np.array([0.86, 0.83, 0.76])
        card[12:-12, 12:-12] = grey[..., None] * np.array([1.0, 0.95, 0.86])
        sheet.append(card)
        bpy.data.images.remove(img)
    save("photos.jpg", np.concatenate(sheet, axis=1))


os.makedirs(OUT, exist_ok=True)
chart()
photos()

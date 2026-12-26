# Makes the tiling noise the clouds are built from, as raw bytes for pack_noise.gd.
#   blender -b --factory-startup -t 3 -P art/sky/make_noise.py -- <folder for the .raw files>
# shape.raw : 64 x 64 x 64, two bytes a point. 1: billowy cloud bodies (Perlin cut by Worley
#             cells). 2: finer cells that eat the edges into wisps.
# map.raw   : 512 x 512, two bytes a point, seen from above. 1: where clouds are, spread so
#             that "the top 40 per cent" really covers 40 per cent of the sky. 2: thin high streaks.
import sys
import numpy as np

out = sys.argv[sys.argv.index("--") + 1]
rng = np.random.default_rng(1964)


def fade(t):
    return t * t * t * (t * (t * 6 - 15) + 10)


def perlin(size, cells, dims, stretch=None):
    """Tiling gradient noise, about -1 to 1. cells is per axis."""
    cells = np.array([cells] * dims if np.isscalar(cells) else cells)
    grads = rng.normal(size=tuple(cells) + (dims,))
    grads /= np.linalg.norm(grads, axis=-1, keepdims=True)
    axes = [np.arange(size) * c / size for c in cells]
    grid = np.meshgrid(*axes, indexing="ij")
    base = [np.floor(g).astype(int) for g in grid]
    frac = [g - b for g, b in zip(grid, base)]
    corners = []
    for n in range(2 ** dims):
        off = [(n >> d) & 1 for d in range(dims)]
        idx = tuple((base[d] + off[d]) % cells[d] for d in range(dims))
        g = grads[idx]
        corners.append(sum(g[..., d] * (frac[d] - off[d]) for d in range(dims)))
    for d in range(dims):
        t = fade(frac[d])
        corners = [corners[i] + (corners[i + 1] - corners[i]) * t for i in range(0, len(corners), 2)]
    return corners[0] * 1.5


def worley(size, cells, dims):
    """Tiling cell noise, 1 at the middle of a cell and 0 far from any."""
    pts = rng.random((cells,) * dims + (dims,))
    axis = np.arange(size) * cells / size
    grid = np.meshgrid(*([axis] * dims), indexing="ij")
    base = [np.floor(g).astype(int) for g in grid]
    best = np.full(grid[0].shape, 9.0)
    for n in range(3 ** dims):
        off = [(n // 3 ** d) % 3 - 1 for d in range(dims)]
        idx = tuple((base[d] + off[d]) % cells for d in range(dims))
        p = pts[idx]
        dist = sum((base[d] + off[d] + p[..., d] - grid[d]) ** 2 for d in range(dims))
        best = np.minimum(best, dist)
    return 1.0 - np.clip(np.sqrt(best), 0.0, 1.0)


def stretch01(a, low=0.5, high=99.5):
    lo, hi = np.percentile(a, [low, high])
    return np.clip((a - lo) / (hi - lo), 0.0, 1.0)


def remap(v, lo, hi):
    return np.clip((v - lo) / np.maximum(hi - lo, 1e-5), 0.0, 1.0)


# ---- the 3D noise
N = 64
pf = sum(perlin(N, c, 3) * w for c, w in [(4, 0.55), (8, 0.28), (16, 0.17)])
pf = stretch01(pf)
wf = worley(N, 4, 3) * 0.55 + worley(N, 8, 3) * 0.3 + worley(N, 16, 3) * 0.15
wf = stretch01(wf)
shape = stretch01(remap(pf, (1.0 - wf) * 0.75, 1.0))
detail = stretch01(worley(N, 8, 3) * 0.55 + worley(N, 16, 3) * 0.3 + worley(N, 32, 3) * 0.15)
vol = np.stack([shape, detail], axis=-1)
# Godot wants slices (z), then rows (y), then x.
(np.transpose(vol, (2, 1, 0, 3)) * 255 + 0.5).astype(np.uint8).tofile(out + "/shape.raw")

# ---- the map seen from above
M = 512
groups = perlin(M, 4, 2) * 0.5 + perlin(M, 7, 2) * 0.35
# Heaps of different sizes: large ones in some stretches of sky, small ones in others, and
# broad banks with broad clear gaps between, or the sky looks like one puff stamped all over.
large = stretch01(perlin(M, 3, 2), 15, 85)
single = (worley(M, 11, 2) * 0.3 + worley(M, 6, 2) * 0.75 * large
          + (worley(M, 16, 2) * 0.5 + 0.12) * (1.0 - large))
banks = perlin(M, 2, 2) * 0.3
ragged = perlin(M, 24, 2) * 0.2 + perlin(M, 48, 2) * 0.08 + perlin(M, 96, 2) * 0.02
cover = groups * 0.75 + banks + single * 0.85 + ragged
order = np.argsort(cover, axis=None)
even = np.empty(cover.size)
even[order] = np.linspace(0.0, 1.0, cover.size)
cover = even.reshape(cover.shape)
warp = perlin(M, 5, 2) * 0.018
x, y = np.meshgrid(np.arange(M) / M, np.arange(M) / M, indexing="ij")


def sample(a, u, v):
    iu = (u * M) % M
    iv = (v * M) % M
    i0, j0 = iu.astype(int), iv.astype(int)
    fu, fv = iu - i0, iv - j0
    i1, j1 = (i0 + 1) % M, (j0 + 1) % M
    return (a[i0, j0] * (1 - fu) * (1 - fv) + a[i1, j0] * fu * (1 - fv)
            + a[i0, j1] * (1 - fu) * fv + a[i1, j1] * fu * fv)


streak = perlin(M, [6, 34], 2) * 0.5 + perlin(M, [13, 70], 2) * 0.3 + perlin(M, 56, 2) * 0.25
streak = sample(streak, x + warp, y + perlin(M, 6, 2) * 0.022)
patch = stretch01(perlin(M, 4, 2) + perlin(M, 9, 2) * 0.6)
cirrus = stretch01(streak, 4, 99.5) ** 1.5 * patch ** 2.4
top = np.stack([cover, stretch01(cirrus, 0, 99.8)], axis=-1)
(np.transpose(top, (1, 0, 2)) * 255 + 0.5).astype(np.uint8).tofile(out + "/map.raw")
print("noise written to", out)

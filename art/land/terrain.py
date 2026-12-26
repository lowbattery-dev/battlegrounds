"""Grows the hills round a map: ridged fractal noise with warped ground, then worn by
rain and sliding scree, then painted from the photo textures.  One recipe per map.
  blender -b --factory-startup -t 3 -P terrain.py -- <recipe> <out folder> <textures folder>
Writes raw arrays; pack.gd turns them into the game's resource."""
import bpy, sys, os, time
import numpy as np

# Crests are (x, z, height) in game metres; "wide" is the half width of the skirt.
RECIPES = {
    "range": {
        "seed": 11, "height": 0.66, "area": (-420.0, -420.0, 340.0, 220.0), "cell": 1.6, "sea": -4.0,
        "sun": (0.802, 0.326, 0.501),
        # Ground that must stay clear: the range's own island (x0, z0, x1, z1).
        "keep": (-46.0, -134.0, 50.0, 72.0),
        "hold": [(84.0, -204.0, 19.0, 14.0)],
        "triangles": 44000,
        "ridges": [
            {"wide": 46, "crest": [(34, -166, 6), (56, -188, 19), (84, -204, 21), (134, -188, 27), (196, -140, 17)]},
            {"wide": 92, "crest": [(-20, -318, 4), (32, -334, 30), (82, -326, 47), (152, -296, 36), (236, -222, 50), (270, -130, 30)]},
            {"wide": 34, "crest": [(68, -118, 3), (76, -66, 19), (86, -4, 26), (80, 56, 16), (44, 100, 20), (-28, 96, 13), (-60, 76, -3)]},
            {"wide": 90, "crest": [(188, -110, 30), (214, -34, 56), (196, 56, 34), (128, 136, 50), (36, 176, 26), (-50, 170, 4)]},
            {"wide": 46, "crest": [(-334, -20, -1), (-312, -86, 18), (-300, -128, 10), (-292, -182, -1)]},
            {"wide": 60, "crest": [(-360, -250, -2), (-300, -300, 22), (-230, -360, 30), (-160, -380, 6)]},
        ],
    },
}

args = sys.argv[sys.argv.index("--") + 1:]
R = RECIPES[args[0]]
OUT, TEX = args[1], args[2]
t0 = time.time()
rng = np.random.default_rng(R["seed"])
x0, z0, x1, z1 = R["area"]
cell = R["cell"]
nx, nz = int((x1 - x0) / cell) + 1, int((z1 - z0) / cell) + 1
X, Z = np.meshgrid(x0 + np.arange(nx) * cell, z0 + np.arange(nz) * cell)

GRADS = np.stack([np.cos(np.linspace(0, 2 * np.pi, 256, endpoint=False)), np.sin(np.linspace(0, 2 * np.pi, 256, endpoint=False))], 1)
PERM = rng.permutation(256)

def noise(x, y):
    """Gradient noise, about -1 to 1."""
    xi, yi = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64)
    xf, yf = x - xi, y - yi
    def corner(i, j, dx, dy):
        g = GRADS[PERM[(PERM[(xi + i) & 255] + yi + j) & 255]]
        return g[..., 0] * dx + g[..., 1] * dy
    u = xf * xf * xf * (xf * (xf * 6 - 15) + 10)
    v = yf * yf * yf * (yf * (yf * 6 - 15) + 10)
    a = corner(0, 0, xf, yf); b = corner(1, 0, xf - 1, yf)
    c = corner(0, 1, xf, yf - 1); d = corner(1, 1, xf - 1, yf - 1)
    return ((a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v) * 1.5

def fbm(x, y, octaves):
    s, a = 0.0, 0.5
    for o in range(octaves):
        s = s + noise(x * 2 ** o + o * 17.3, y * 2 ** o + o * 5.1) * a
        a *= 0.5
    return s

def ridged(x, y, octaves):
    """Ridged multifractal: sharp crests, detail gathering on them."""
    s, a, w, top = 0.0, 1.0, 1.0, 0.0
    for o in range(octaves):
        n = (1.0 - np.abs(np.clip(noise(x * 2.03 ** o + o * 31.7, y * 2.03 ** o + o * 11.9), -1, 1))) ** 2
        s = s + n * a * w
        w = np.clip(n * 1.8, 0, 1)
        top += a
        a *= 0.5
    return s / top

# Warp the ground the ridges are drawn on, so no foot or crest is a straight line.
wx = X + fbm(X / 70, Z / 70, 4) * 34 + fbm(X / 19 + 9, Z / 19, 3) * 7
wz = Z + fbm(X / 70 + 40, Z / 70 + 7, 4) * 34 + fbm(X / 19, Z / 19 + 23, 3) * 7
env = np.zeros_like(X)
for ridge in R["ridges"]:
    pts = ridge["crest"]
    for (ax, az, ah), (bx, bz, bh) in zip(pts[:-1], pts[1:]):
        dx, dz = bx - ax, bz - az
        t = np.clip(((wx - ax) * dx + (wz - az) * dz) / (dx * dx + dz * dz), 0, 1)
        d = np.hypot(wx - ax - dx * t, wz - az - dz * t) / ridge["wide"]
        h = ah + (bh - ah) * t - R["sea"]
        env = np.maximum(env, h * np.clip(1 - d, 0, 1) ** 1.15 * (1 + 0.25 * np.clip(1 - d, 0, 1)) / 1.12)
# Summits and saddles along every crest.
env *= R["height"] * (1.0 + 0.45 * fbm(wx / 58 + 3, wz / 58, 3))
rid = ridged(wx / 64, wz / 64, 6)
H = R["sea"] - 3.0 + env * (0.62 + 0.62 * rid) + fbm(X / 9, Z / 9, 3) * 1.1 * np.clip(env / 8, 0, 1)
H += np.where(env < 0.5, -2.0, 0.0)

def clear(H):
    """Nothing rises out of the sea where the map itself stands."""
    k = R["keep"]
    out = np.hypot(np.maximum(np.maximum(k[0] - X, X - k[2]), 0), np.maximum(np.maximum(k[1] - Z, Z - k[3]), 0))
    return np.minimum(H, R["sea"] - 3.0 + out * 0.95)

H = clear(H)
H = np.maximum(H, R["sea"] - 4.0)

# Rain: many drops at once, each carrying soil downhill.
flat = H.ravel().copy()
silt = np.zeros_like(flat)
land = np.flatnonzero(flat > R["sea"] + 1.0)

def rain(drops, steps):
    start = rng.choice(land, drops)
    px = (start % nx) + rng.random(drops) - 0.5
    pz = (start // nx) + rng.random(drops) - 0.5
    vx = np.zeros(drops); vz = np.zeros(drops); speed = np.ones(drops); water = np.ones(drops); load = np.zeros(drops)
    for _ in range(steps):
        px = np.clip(px, 0, nx - 1.001); pz = np.clip(pz, 0, nz - 1.001)
        i, j = px.astype(np.int64), pz.astype(np.int64)
        u, v = px - i, pz - j
        k = j * nx + i
        a, b, c, d = flat[k], flat[k + 1], flat[k + nx], flat[k + nx + 1]
        h = a * (1 - u) * (1 - v) + b * u * (1 - v) + c * (1 - u) * v + d * u * v
        gx = (b - a) * (1 - v) + (d - c) * v
        gz = (c - a) * (1 - u) + (d - b) * u
        vx = vx * 0.35 - gx * 0.65; vz = vz * 0.35 - gz * 0.65
        n = np.maximum(np.hypot(vx, vz), 1e-6)
        qx = np.clip(px + vx / n, 0, nx - 1.001); qz = np.clip(pz + vz / n, 0, nz - 1.001)
        i2, j2 = qx.astype(np.int64), qz.astype(np.int64)
        u2, v2 = qx - i2, qz - j2
        k2 = j2 * nx + i2
        h2 = flat[k2] * (1 - u2) * (1 - v2) + flat[k2 + 1] * u2 * (1 - v2) + flat[k2 + nx] * (1 - u2) * v2 + flat[k2 + nx + 1] * u2 * v2
        dh = h2 - h
        cap = np.maximum(-dh, 0.03) * speed * water * 2.2
        wet = h > R["sea"] - 0.5
        drop = np.where((load > cap) | (dh > 0), np.where(dh > 0, np.minimum(dh, load), (load - cap) * 0.25), 0.0)
        take = np.where(drop > 0, 0.0, np.minimum((cap - load) * 0.22, np.maximum(-dh, 0) * 0.6))
        take = np.where(wet, np.minimum(take, 0.35), 0.0)
        load = load + take - drop
        change = (drop - take) * 0.55
        for off, w in ((0, (1 - u) * (1 - v)), (1, u * (1 - v)), (nx, (1 - u) * v), (nx + 1, u * v)):
            np.add.at(flat, k + off, change * w)
            np.add.at(silt, k + off, drop * w)
        speed = np.sqrt(np.clip(speed * speed - dh * 0.6, 0.05, 16))
        water *= 0.975
        px, pz = qx, qz

for batch in range(14):
    rain(9000, 48)
H = flat.reshape(H.shape)
print("rain done", time.time() - t0, flush=True)

def box(a, r):
    """Mean over a square 2r+1 wide."""
    for axis in (0, 1):
        pad = [(r + 1, r) if ax == axis else (0, 0) for ax in (0, 1)]
        c = np.cumsum(np.pad(a, pad, mode="edge"), axis=axis)
        n = a.shape[axis]
        a = (np.take(c, range(2 * r + 1, n + 2 * r + 1), axis=axis) - np.take(c, range(0, n), axis=axis)) / (2 * r + 1)
    return a

# Take the pepper out of the gullies, then let slopes steeper than scree can lie slide.
H = H * 0.55 + box(H, 1) * 0.45
talus = cell * np.tan(np.radians(41 + 9 * fbm(X / 30, Z / 30, 3)))
for _ in range(24):
    for axis in (0, 1):
        for s in (1, -1):
            d = H - np.roll(H, s, axis)
            m = np.maximum(d - talus, 0) * 0.16
            H -= m
            H += np.roll(m, -s, axis)
H = clear(H)
for (hx, hz, hy, hr) in R["hold"]:
    w = np.clip(1.6 - np.hypot(X - hx, Z - hz) / hr, 0, 1)
    H = H * (1 - w) + hy * w
print("scree done", time.time() - t0, flush=True)

# ---------------------------------------------------------------- paint
TW, TH = 1536, 1280

def up(a):
    """Stretch a grid to the picture's size."""
    fx = np.linspace(0, a.shape[1] - 1.001, TW); fz = np.linspace(0, a.shape[0] - 1.001, TH)
    i, j = fx.astype(int), fz.astype(int)
    u, v = (fx - i)[None, :], (fz - j)[:, None]
    A = a[j][:, i]; B = a[j][:, i + 1]; C = a[j + 1][:, i]; D = a[j + 1][:, i + 1]
    return (A + (B - A) * u) * (1 - v) + (C + (D - C) * u) * v

gz, gx = np.gradient(H, cell)
h = up(H); sx = up(gx); sz = up(gz)
px_x = x0 + (np.arange(TW) + 0.0) / (TW - 1) * (x1 - x0)
px_z = z0 + (np.arange(TH) + 0.0) / (TH - 1) * (z1 - z0)
PX, PZ = np.meshgrid(px_x, px_z)
# Small relief finer than the grid: it only turns the light.
bump = lambda ax, az: ridged(ax / 7.5, az / 7.5, 3) * 1.5 + fbm(ax / 2.6, az / 2.6, 2) * 0.35
b0 = bump(PX, PZ)
bx = (bump(PX + 0.5, PZ) - b0) / 0.5
bz = (bump(PX, PZ + 0.5) - b0) / 0.5
slope = np.degrees(np.arctan(np.hypot(sx, sz)))
rocky = np.clip(slope / 45.0, 0.15, 1.0)
nx_, nz_ = -(sx + bx * rocky), -(sz + bz * rocky)
ln = np.sqrt(nx_ * nx_ + 1 + nz_ * nz_)
normal = np.stack([nx_ / ln, 1 / ln, nz_ / ln], -1)
curve = up(H - box(H, 4))
wide = up(H - box(H, 14))
silted = up(box(silt.reshape(H.shape), 1))
silted = np.clip(silted / (np.percentile(silted[h > 0], 92) + 1e-6), 0, 1)

warp_x = up(fbm(X / 23, Z / 23, 2)) * 6
warp_z = up(fbm(X / 23 + 5, Z / 23, 2)) * 6
def photo(name, metres):
    """A photo texture laid flat, at the size one tile covers, shrunk so it does not shimmer."""
    folder = os.path.join(TEX, name)
    f = [n for n in sorted(os.listdir(folder)) if "diff" in n.lower() or "col" in n.lower() or "alb" in n.lower()][0]
    img = bpy.data.images.load(os.path.join(folder, f))
    want = max(int(metres / ((x1 - x0) / TW)), 8)
    img.scale(want, want)
    a = np.array(img.pixels[:], np.float32).reshape(want, want, 4)[..., :3]
    lum = a @ np.array([0.3, 0.6, 0.1], np.float32)
    a = np.repeat((lum / lum.mean())[..., None], 3, 2)
    i = ((PX + warp_x) / metres * want).astype(int) % want
    j = ((PZ + warp_z) / metres * want).astype(int) % want
    return a[j, i]

def ramp(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)

def mix(a, b, t):
    return a + (b - a) * t[..., None]

c = lambda r, g, b: np.array([r, g, b], np.float32) / 255.0
grass_tex = photo("withered_grass", 34.0)
rock_tex = photo("aerial_grass_rock", 58.0)
scree_tex = photo("sandy_gravel", 21.0)
n1 = up(fbm(X / 31, Z / 31, 4)); n2 = up(fbm(X / 11 + 7, Z / 11, 3)); n3 = fbm(PX / 4, PZ / 4 + 3, 2)
# Coast turf: straw on the open, olive in the hollows, brown dead patches.
turf = c(112, 104, 68) * (1 + 0 * h[..., None])
turf = mix(turf, c(136, 118, 78), ramp(n1 + n3 * 0.5, -0.05, 0.3))
turf = mix(turf, c(74, 80, 52), ramp(-curve * 1.2 + n2 * 1.6, 0.2, 0.9))
turf = mix(turf, c(100, 74, 52), ramp(n2 - n1 * 0.4, 0.12, 0.4))
turf = turf * (0.45 + 0.55 * grass_tex)
# Bare rock: warm grey, banded, darker in the cracks.
band = np.sin((h + up(fbm(X / 26, Z / 26, 3)) * 9) * 1.25)
rock = mix(np.ones_like(turf) * c(104, 98, 90), c(128, 116, 100), ramp(band + n2, 0.0, 1.2))
rock = mix(rock, c(78, 74, 70), ramp(-band + n3 * 2.0, 0.3, 1.4))
rock = rock * (0.5 + 0.5 * rock_tex)
scree = c(128, 114, 94) * (0.5 + 0.5 * scree_tex)
col = turf
col = mix(col, scree, ramp(silted * ramp(slope, 14, 26) + n3 * 0.5, 0.35, 0.9) * 0.85)
col = mix(col, rock, ramp(slope + n2 * 16 + n3 * 9 + curve * 5 + ramp(h, 18, 45) * 6, 33, 42))
col = mix(col, scree, ramp(silted + n3, 0.75, 1.25) * ramp(slope, 8, 18) * ramp(40 - slope, 0, 8) * 0.7)
# The shore: pale broken rock above a dark wet band.
shore = ramp(h + n2 * 3, 2.4, -0.4)
col = mix(col, rock * 1.12, shore)
col = mix(col, rock * 0.42, ramp(h + n3 * 1.2, -2.0, -3.4))
# Scrub in the sheltered folds.
scrub = ramp(fbm(PX / 6.5 + 20, PZ / 6.5, 3) + fbm(PX / 2.1, PZ / 2.1, 2) * 0.7 - curve * 0.35, 0.22, 0.34) * ramp(38 - slope, 0, 8) * ramp(h, -0.5, 1.5)
col = mix(col, c(52, 58, 38) * (0.7 + 0.6 * grass_tex), scrub * 0.9)
# Hollows hold shade, crests catch light.
col = col * np.clip(1.0 + curve * 0.11 + wide * 0.022, 0.68, 1.22)[..., None]

# Cast shadows, walked towards the sun on the coarse grid.
sun = np.array(R["sun"]); sun /= np.linalg.norm(sun)
flat_way = np.hypot(sun[0], sun[2]); ux, uz = sun[0] / flat_way, sun[2] / flat_way; climb = sun[1] / flat_way
J, I = np.mgrid[0:nz, 0:nx]
lit = np.ones_like(H)
d = 2.0
while d < 190:
    i = np.clip((I + ux * d / cell).astype(int), 0, nx - 1); j = np.clip((J + uz * d / cell).astype(int), 0, nz - 1)
    over = H[j, i] - (H + 0.6 + climb * d)
    lit = np.minimum(lit, np.clip(1.0 - over / (0.6 + d * 0.05), 0, 1))
    d *= 1.09; d += 0.6
lit = up(box(lit, 1))
for name, a in (("albedo", np.dstack([col, np.ones_like(h)])), ("normal", np.dstack([normal * 0.5 + 0.5, lit]))):
    (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8).tofile(os.path.join(OUT, name + ".rgba"))
print("paint done", time.time() - t0, flush=True)

# ---------------------------------------------------------------- mesh
under = H < R["sea"] - 1.2
quads_j, quads_i = np.nonzero(~(under[:-1, :-1] & under[1:, :-1] & under[:-1, 1:] & under[1:, 1:]))
a = quads_j * nx + quads_i
faces = np.stack([a, a + nx, a + nx + 1, a + 1], 1)
used = np.unique(faces)
remap = np.full(nx * nz, -1); remap[used] = np.arange(used.size)
verts = np.stack([X.ravel()[used], -Z.ravel()[used], H.ravel()[used]], 1)
mesh = bpy.data.meshes.new("land")
mesh.from_pydata(verts.tolist(), [], remap[faces].tolist())
mesh.update()
ob = bpy.data.objects.new("land", mesh)
bpy.context.collection.objects.link(ob)
mod = ob.modifiers.new("d", "DECIMATE")
mod.ratio = R["triangles"] / (faces.shape[0] * 2.0)
mod.use_collapse_triangulate = True
ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
ev.calc_loop_triangles()
pos = np.array([v.co for v in ev.vertices], np.float32)
tri = np.array([t.vertices for t in ev.loop_triangles], np.int32)
np.stack([pos[:, 0], pos[:, 2], -pos[:, 1]], 1).astype(np.float32).tofile(os.path.join(OUT, "points.f32"))
tri.tofile(os.path.join(OUT, "triangles.i32"))
np.array([x0, z0, x1, z1, TW, TH], np.float32).tofile(os.path.join(OUT, "area.f32"))
print("triangles", tri.shape[0], "points", pos.shape[0], "top", H.max(), "took", time.time() - t0)

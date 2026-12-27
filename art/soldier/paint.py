"""Paints the soldiers' textures: colour, normal and shade/roughness/metal, one picture of each per side.
Every mark (camouflage, seams, stitches, pockets, webbing loops, creases, laces, dirt, wear) is worked out
in 3D on the standing soldier, so nothing breaks at the edges of the unwrap. Cloth and leather grain come
from CC0 photographs (ambientCG). The camouflage and glove colours are the ones on the player's own arms.

Run from the project root, after build.py:
  blender -b --factory-startup -t 3 -P art/soldier/paint.py -- <game dir> <work dir>
"""
import bpy, os, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from shapes import JOINTS, hand_frame, smooth, unit, v
from build import CODES, C, ATLAS

ROOT = os.environ.get("ROOT", os.path.abspath(os.path.join(HERE, "..", "..")))
AMB = os.path.join(ROOT, "downloads", "ambientcg")
GAME, WORK = sys.argv[-2], sys.argv[-1]
N = ATLAS
HEAD = v(0, 0.035, 1.695)


def rgb(r, g, b):
    return np.array([r, g, b], np.float32) / 255.0


# Colours of each side. Lantern wears the player's camouflage, so its cloth is painted apart. At range the
# sides read by value: Lantern a dark slate body on paler legs under a pale helmet, Corvane a rust and tan body
# on near-black legs under a dark helmet. Nothing is bright.
SIDES = {
    "lantern": dict(jacket=None, trousers=None, vest=rgb(36, 46, 64), pouch=rgb(31, 40, 57), webbing=rgb(27, 34, 48),
                    belt=rgb(58, 55, 42), boot=rgb(64, 48, 34), glove=rgb(82, 66, 48), palm=rgb(104, 92, 70),
                    knit=rgb(44, 47, 46), scarf=rgb(94, 82, 62), helmet=rgb(58, 68, 76), cap=rgb(56, 68, 82),
                    pack=rgb(46, 54, 66), flash=rgb(42, 60, 82), mark=rgb(146, 154, 152), holster=rgb(46, 48, 50)),
    "corvane": dict(jacket=rgb(98, 54, 38), trousers=rgb(33, 30, 29), vest=rgb(112, 88, 60), pouch=rgb(98, 76, 52),
                    webbing=rgb(78, 62, 43), belt=rgb(30, 27, 25), boot=rgb(30, 27, 25), glove=rgb(31, 29, 28),
                    palm=rgb(48, 43, 39), knit=rgb(34, 31, 30), scarf=rgb(34, 32, 30), helmet=rgb(38, 34, 31),
                    cap=rgb(58, 38, 30), pack=rgb(44, 36, 30), flash=rgb(98, 68, 36), mark=rgb(36, 30, 26),
                    holster=rgb(34, 31, 29)),
}


def load(name, kind):
    img = bpy.data.images.load(os.path.join(AMB, name, "%s_1K-JPG_%s.jpg" % (name, kind)), check_existing=True)
    w, h = img.size
    a = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(h, w, 4)[:, :, :3]


def raster(d):
    """For every covered pixel: its place, normal, tangent and surface."""
    uv = d["uv"] * N - 0.5
    code = np.full((N, N), -1, np.int8)
    buf = np.zeros((N, N, 10), np.float32)
    attrs = np.concatenate([d["pos"], d["nrm"], d["tan"], d["sign"][:, :, None]], 2)
    inner = np.zeros((N, N), bool)
    for k in range(len(uv)):
        a, b, c = uv[k]
        lo = np.maximum(np.floor(uv[k].min(0) - 1.5).astype(int), 0)
        hi = np.minimum(np.ceil(uv[k].max(0) + 1.5).astype(int), N - 1)
        det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if (hi < lo).any() or abs(det) < 1e-9:
            continue
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        l0 = ((b[1] - c[1]) * (xs - c[0]) + (c[0] - b[0]) * (ys - c[1])) / det
        l1 = ((c[1] - a[1]) * (xs - c[0]) + (a[0] - c[0]) * (ys - c[1])) / det
        l2 = 1 - l0 - l1
        # A little over the edge, so no gaps open between neighbours.
        eps = -1.0 / max(np.sqrt(abs(det)), 1.0)
        near = (l0 >= eps) & (l1 >= eps) & (l2 >= eps)
        true = (l0 >= 0) & (l1 >= 0) & (l2 >= 0)
        near &= true | ~inner[ys, xs]
        if not near.any():
            continue
        weights = np.stack([l0[near], l1[near], l2[near]], 1)
        buf[ys[near], xs[near]] = weights @ attrs[k]
        code[ys[near], xs[near]] = d["code"][k]
        inner[ys[true], xs[true]] = True
    return buf, code


def bleed(img, mask, rounds=10):
    img, mask = img.copy(), mask.copy()
    for _ in range(rounds):
        for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
            m = np.roll(mask, step, axis) & ~mask
            img[m] = np.roll(img, step, axis)[m]
            mask |= m
    img[~mask] = img[mask].mean(0)
    return img


def hash3(i, j, k, seed):
    h = (i * 374761393 + j * 668265263 + k * 1442695041 + seed * 1013904223) & 0xffffffff
    h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
    return ((h ^ (h >> 16)) & 0xffff) / 65535.0


def noise(p, scale, seed=0):
    q = p / scale
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = ((f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1])
                     * (f[:, 2] if dz else 1 - f[:, 2]))
                out = out + w * hash3(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seed)
    return out


def fbm(p, scale, seed=0, octaves=3):
    out, amp, total = 0, 1.0, 0.0
    for o in range(octaves):
        out = out + amp * noise(p, scale / 2 ** o, seed + o * 17)
        total += amp
        amp *= 0.55
    return out / total


def triplanar(img, p, n, size):
    w = np.abs(n) ** 4
    w /= w.sum(1, keepdims=True)
    h = img.shape[0]
    out = 0
    for axis, (a, b) in enumerate(((1, 2), (0, 2), (0, 1))):
        u = ((p[:, a] / size + 0.137 * axis) % 1.0 * h).astype(int) % h
        t = ((p[:, b] / size + 0.291 * axis) % 1.0 * h).astype(int) % h
        out = out + img[t, u] * w[:, axis:axis + 1]
    return out


def line(d, width):
    return np.exp(-(d / width) ** 2)


def stitches(d, along, width=0.0016):
    """A row of thread beside a seam."""
    return line(d, width) * smooth(np.cos(along / 0.007 * np.pi * 2), -0.3, 0.3)


def mix(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[:, None]


def rect(u, w, half_u, half_w, round_=0.008):
    """Signed distance to a rounded rectangle."""
    qu, qw = np.abs(u) - half_u + round_, np.abs(w) - half_w + round_
    return np.hypot(np.maximum(qu, 0), np.maximum(qw, 0)) + np.minimum(np.maximum(qu, qw), 0) - round_


# ------------------------------------------------------------------ where on the body

class Places:
    """Coordinates that follow the limbs: how far down the arm or leg, and round which way."""

    def __init__(self, p):
        side = np.where(p[:, 0] >= 0, 1.0, -1.0)
        self.side = side
        q = p * np.stack([side, np.ones(len(p)), np.ones(len(p))], 1)
        self.q = q
        sh, el, wr = JOINTS["upperarm_r"], JOINTS["lowerarm_r"], JOINTS["hand_r"]
        upper = np.linalg.norm(el - sh)
        fore = np.linalg.norm(wr - el)
        best = np.full(len(p), 9.0)
        self.arm_s = np.zeros(len(p))
        self.arm_round = np.zeros(len(p))
        for a, b, start, length in ((sh, el, 0.0, upper), (el, wr, upper, fore + 0.05)):
            d = unit(b - a)
            t = np.clip((q - a) @ d, -0.05 if start == 0 else 0.0, length)
            off = q - a - d * t[:, None]
            dist = np.linalg.norm(off, axis=1)
            take = dist < best
            best[take] = dist[take]
            out = unit(v(1, 0, 0) - d * d[0])
            ahead = np.cross(out, d)
            self.arm_s[take] = start + t[take]
            # 0 on the outside of the arm, positive towards the front.
            self.arm_round[take] = np.arctan2(off @ ahead, off @ out)[take]
        self.arm_d = best
        self.upper, self.fore = upper, fore
        hip, knee, foot = JOINTS["thigh_r"], JOINTS["calf_r"], JOINTS["foot_r"]
        z = q[:, 2]
        cx = np.interp(z, [foot[2], knee[2], hip[2]], [foot[0], knee[0], hip[0]])
        cy = np.interp(z, [foot[2], knee[2], hip[2]], [foot[1], knee[1], hip[1]])
        # 0 at the front of the leg, positive towards the outside.
        self.leg_round = np.arctan2(q[:, 0] - cx, q[:, 1] - cy)
        self.z = z


def cloth_marks(p, n, code, wob):
    """Height, seam, thread and reinforced-patch masks of jacket and trousers."""
    pl = Places(p)
    z, y, x = p[:, 2], p[:, 1], p[:, 0]
    size = len(p)
    h, seam, thread, patch = (np.zeros(size) for _ in range(4))
    jacket = code == C["jacket"]
    arm = jacket & (pl.arm_d < 0.11) & (pl.q[:, 0] > 0.2)
    trunk = jacket & ~arm

    def outline(d, along, where):
        nonlocal seam, thread, h
        seam = np.maximum(seam, line(d, 0.0022) * where)
        thread = np.maximum(thread, stitches(d + 0.006, along) * where)
        h += -line(d, 0.003) * 0.0016 * where + smooth(-d, 0.0, 0.004) * 0.0012 * where

    # The arm: seams, a pocket below the shoulder, a sewn elbow panel and a cuff with its strap.
    r = pl.arm_round
    u = r * 0.052
    for at in (-2.4, 2.2):
        d = np.angle(np.exp(1j * (r - at))) * 0.048
        seam = np.maximum(seam, line(d, 0.002) * arm)
        thread = np.maximum(thread, stitches(d - 0.007, pl.arm_s) * arm)
    pocket = rect(u, pl.arm_s - 0.165, 0.05, 0.062)
    outline(pocket, pl.arm_s + u, arm)
    lid = rect(u, pl.arm_s - 0.112, 0.054, 0.016)
    outline(lid, u, arm)
    elbow = rect(np.angle(np.exp(1j * (r - 3.14))) * 0.05, pl.arm_s - pl.upper - 0.01, 0.055, 0.085, 0.03)
    patch = np.maximum(patch, smooth(-elbow, -0.001, 0.001) * arm)
    outline(elbow, pl.arm_s + u, arm)
    cuff = pl.arm_s - (pl.upper + pl.fore - 0.065)
    seam = np.maximum(seam, line(cuff, 0.0025) * arm)
    thread = np.maximum(thread, stitches(cuff - 0.008, u) * arm)
    h += smooth(cuff, 0.0, 0.006) * 0.0016 * arm
    # The body: zip, collar, side and shoulder seams, hem.
    zip_ = x
    front = trunk & (y > 0.02)
    seam = np.maximum(seam, line(zip_, 0.003) * front)
    thread = np.maximum(thread, stitches(np.abs(zip_) - 0.016, z) * front)
    h += line(np.abs(zip_) - 0.009, 0.007) * 0.0018 * front
    for d, where in ((np.abs(x) - 0.155, trunk & (np.abs(n[:, 0]) > 0.5)), (z - 1.425, trunk), (z - 0.972, trunk)):
        seam = np.maximum(seam, line(d, 0.0022) * where)
        thread = np.maximum(thread, stitches(np.abs(d) - 0.007, x + y) * where)
    h += smooth(0.99 - z, 0.0, 0.008) * 0.0015 * jacket * ~arm
    # The legs: side seams, cargo pockets, knee panels, fly and seat.
    legs = code == C["trousers"]
    r = pl.leg_round
    u = np.angle(np.exp(1j * (r - 1.55))) * 0.078
    for at in (1.57, -1.57):
        d = np.angle(np.exp(1j * (r - at))) * 0.07
        seam = np.maximum(seam, line(d, 0.002) * legs)
        thread = np.maximum(thread, stitches(np.abs(d) - 0.007, z) * legs)
    cargo = rect(u, z - 0.665, 0.072, 0.095, 0.014)
    outline(cargo, u + z, legs)
    h += smooth(-cargo, 0.0, 0.03) * 0.004 * legs
    flap = rect(u, z - 0.752, 0.078, 0.022)
    outline(flap, u, legs)
    for at_u in (-0.04, 0.04):
        button = np.hypot(u - at_u, z - 0.742) - 0.008
        h += smooth(-button, 0.0, 0.002) * 0.002 * legs
        seam = np.maximum(seam, line(button, 0.0016) * legs)
    knee = rect(r * 0.075, z - 0.50, 0.075, 0.095, 0.035)
    patch = np.maximum(patch, smooth(-knee, -0.001, 0.001) * legs)
    outline(knee, z + r * 0.075, legs)
    fly = np.where(y > 0, x, 9.0)
    seam = np.maximum(seam, line(fly, 0.002) * legs * (z > 0.83))
    thread = np.maximum(thread, stitches(fly - 0.022, z) * legs * (z > 0.86))
    hip_pocket = (z - 0.93) - (pl.q[:, 0] - 0.10) * 0.75
    seam = np.maximum(seam, line(hip_pocket, 0.0022) * legs * (y > 0.02) * (z > 0.86))
    h -= seam * 0.0012
    h += thread * 0.0006
    # Creases where the cloth bunches.
    creases = np.zeros(size)
    elbow_s = pl.arm_s - pl.upper
    creases += np.exp(-(elbow_s / 0.07) ** 2) * np.sin(elbow_s * 190 + wob * 9 + r * 1.4) * arm * 0.0042
    creases += np.exp(-((pl.arm_s - 0.02) / 0.07) ** 2) * np.sin((pl.arm_s * 1.4 + r * 0.05) * 150 + wob * 8) * arm * 0.0025
    creases += np.sin(z * 210 + wob * 11 + x * 40) * np.exp(-((z - 1.06) / 0.055) ** 2) * trunk * 0.0035
    creases += np.sin((z - np.abs(x) * 0.9) * 165 + wob * 9) * np.exp(-((z - 0.855) / 0.075) ** 2) * legs * 0.0035
    creases += np.sin(z * 190 + wob * 9 + r) * np.exp(-((z - 0.47) / 0.07) ** 2) * smooth(np.abs(r), 1.3, 2.4) * legs * 0.0045
    creases += np.sin(z * 120 + r * 4 + wob * 13) * np.exp(-((z - 0.27) / 0.055) ** 2) * legs * 0.006
    h += creases * smooth(np.abs(creases), 0.0, 0.0015)
    return h, seam, thread, patch, pl


def gear_marks(p, n, code, wob):
    """Height, seam, thread and loop masks of the nylon kit, boots and hard shells."""
    size = len(p)
    z, y, x = p[:, 2], p[:, 1], p[:, 0]
    h, seam, thread, loops = (np.zeros(size) for _ in range(4))
    vest = code == C["vest"]
    face = np.abs(n[:, 2]) < 0.6
    # Rows of sewn webbing across the carrier and pack, tacked at intervals.
    row = ((z - 1.06) % 0.046) - 0.023
    around = np.where(np.abs(n[:, 1]) > 0.6, x, y)
    webbed = (vest | (code == C["pack"])) & face & (z > 1.07) & (z < 1.37)
    band = smooth(0.0125 - np.abs(row), 0.0, 0.002) * webbed
    tack = line(((around + 0.019) % 0.038) - 0.019, 0.0022)
    loops = np.maximum(loops, band)
    h += band * (0.0016 - tack * 0.0012)
    seam = np.maximum(seam, line(np.abs(row) - 0.0128, 0.0016) * webbed)
    thread = np.maximum(thread, band * tack)
    for edge in (1.068, 1.382):
        d = z - edge
        seam = np.maximum(seam, line(d, 0.002) * vest)
        thread = np.maximum(thread, stitches(np.abs(d) - 0.005, x + y) * vest)
    # Webbing straps and belt: ribbed along their length, stitched at both edges.
    weave = (code == C["webbing"]) | (code == C["belt"])
    h += np.sin(z * 620) * 0.0004 * weave
    for edge in (0.974, 1.006):
        thread = np.maximum(thread, stitches(z - edge, x + y) * (code == C["belt"]))
    # Pouch lids and seams.
    pouch = code == C["pouch"]
    for edge in (1.085, 1.172, 1.262, 1.328, 0.912, 0.99):
        thread = np.maximum(thread, stitches(z - edge, x + y) * pouch * face)
    # Boots: laces up the front, a toe cap, a heel counter and stitched welt.
    boot = code == C["boot"]
    for s in ("r", "l"):
        foot = JOINTS["foot_" + s]
        mine = boot & (np.abs(x - foot[0]) < 0.09)
        dx, dy = x - foot[0], y - foot[1]
        tongue = mine & (dy > 0.028) & (dy < 0.125) & (np.abs(dx) < 0.03) & (n[:, 1] + n[:, 2] > 0.5)
        along = z + dy * 0.55
        cross = np.minimum(np.abs(((along - dx * 0.55) % 0.030) - 0.015), np.abs(((along + dx * 0.55) % 0.030) - 0.015))
        lace = line(cross, 0.0028) * tongue
        h += lace * 0.0026 - smooth(0.03 - np.abs(dx), 0, 0.004) * tongue * 0.0012
        loops = np.maximum(loops, lace * 0.9)
        eye = line(np.abs(dx) - 0.031, 0.003) * line((along % 0.030) - 0.015, 0.004) * mine * (dy > 0.028)
        h += eye * 0.0015
        for d, w in ((dy - 0.138, mine & (z < 0.09)), (dy + 0.038, mine & (z < 0.13)), (z - 0.232, mine), (z - 0.037, mine)):
            seam = np.maximum(seam, line(d, 0.002) * w)
            thread = np.maximum(thread, stitches(d - 0.006, x + y) * w)
    sole = code == C["sole"]
    h += np.sin(y * 260) * 0.0025 * sole * (z < 0.02) - line(z - 0.022, 0.0025) * 0.0015 * sole
    # Leather gloves: knuckle pad and finger seams, as on the arms.
    glove = code == C["glove"]
    h += (noise(p, 0.006, 61) - 0.5) * 0.0012 * glove
    for s in ("r", "l"):
        local = (p - JOINTS["hand_" + s]) @ hand_frame(s)
        mine = glove & (np.linalg.norm(local, axis=1) < 0.22)
        pad = rect(local[:, 0], local[:, 2] + 0.092, 0.042, 0.012, 0.01)
        h += smooth(-pad, -0.001, 0.003) * 0.002 * mine * (local[:, 1] > 0)
        seam = np.maximum(seam, line(pad, 0.0018) * mine)
        cuff = local[:, 2] + 0.0
        h += smooth(cuff, -0.004, 0.004) * 0.0015 * mine
        seam = np.maximum(seam, line(cuff, 0.0025) * mine)
    # Knit: fine ribs. Helmet and cap: a few panel lines.
    knit = code == C["knit"]
    h += np.sin(np.arctan2(y - 0.035, x) * 70) * 0.00045 * knit
    cap = code == C["cap"]
    crown = np.arctan2(y - 0.035, x)
    seam = np.maximum(seam, line(np.abs(((crown + 0.52) % 1.047) - 0.523) * 0.09, 0.0018) * cap * (z > 1.73))
    brim_edge = line(z - 1.755, 0.003) * cap
    seam = np.maximum(seam, brim_edge)
    h -= seam * 0.001
    h += thread * 0.0005
    return h, seam, thread, loops


def heights(p, n, code):
    wob = fbm(p, 0.06, 2) - 0.5
    ha, seam_a, thread_a, patch, pl = cloth_marks(p, n, code, wob)
    hb, seam_b, thread_b, loops = gear_marks(p, n, code, wob)
    h = ha + hb
    soft = (code == C["jacket"]) | (code == C["trousers"]) | (code == C["scarf"]) | (code == C["flash"])
    h += (fbm(p * [1.0, 1.0, 1.7], 0.045, 9) - 0.5) * 0.0045 * soft
    scarf = code == C["scarf"]
    h += np.sin(p[:, 2] * 420 + fbm(p, 0.04, 5) * 14 + p[:, 0] * 90) * 0.0016 * scarf
    return h, np.maximum(seam_a, seam_b), np.maximum(thread_a, thread_b), patch, loops, pl


def camouflage(p):
    """The same soft shapes of olive, brown and straw as on the player's sleeves, a size up for distance."""
    warp = np.stack([fbm(p, 0.07, s, 3) for s in (21, 22, 23)], 1) - 0.5
    q = p * [1.0, 1.0, 0.62] + warp * 0.08
    colour = np.tile(rgb(132, 126, 96), (len(p), 1))
    for scale, seed, level, tint in ((0.072, 31, 0.555, rgb(166, 150, 110)), (0.060, 32, 0.54, rgb(94, 96, 66)),
                                     (0.043, 33, 0.60, rgb(102, 80, 56)), (0.024, 34, 0.66, rgb(62, 60, 42))):
        colour = mix(colour, tint, smooth(fbm(q, scale, seed, 3), level - 0.007, level + 0.007))
    # Out in the sun the same cloth reads far paler than it does close to the eye.
    return colour * 0.72


def insignia(side, p, code, pl):
    """The badge sewn to the outside of each arm band, and the stitched hems of the band."""
    band = (code == C["flash"]) & (pl.arm_d < 0.11) & (pl.q[:, 2] < 1.48)
    u = pl.arm_s - 0.118
    w = pl.arm_round * 0.062
    border = line(np.abs(u) - 0.034, 0.0035) * band
    if side == "lantern":
        # A lantern: a tall diamond round its flame, under a ring.
        diamond = np.abs(w) / 0.020 + np.abs(u - 0.004) / 0.027 - 1.0
        badge = line(diamond * 0.016, 0.0030) + smooth(np.hypot(w, u - 0.008), 0.0085, 0.0065)
        badge += line(np.hypot(w, u + 0.027) - 0.006, 0.0022)
    else:
        # A raven's wings: two chevrons.
        badge = 0
        for at in (-0.008, 0.012):
            badge = badge + line(u - at + np.abs(w) * 0.55 - 0.008, 0.0038) * smooth(np.abs(w), 0.028, 0.024)
    return np.clip(badge, 0, 1) * band, border


def paint(side):
    look = SIDES[side]
    folder = os.path.join(WORK, side)
    d = np.load(os.path.join(folder, "raster.npz"))
    buf, code_img = raster(d)
    mask = code_img >= 0
    s = buf[mask].astype(float)
    code = code_img[mask].astype(int)
    p, n, tan, sign = s[:, 0:3], s[:, 3:6], s[:, 6:9], s[:, 9]
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    tan /= np.linalg.norm(tan, axis=1, keepdims=True) + 1e-9
    bit = np.cross(n, tan) * np.where(sign < 0, -1.0, 1.0)[:, None]
    ao = np.clip(np.load(os.path.join(folder, "ao.npy"))[mask], 0, 1)
    # Shade baked under the hanging arms would stay on the flanks when the arms come up.
    flank = (np.abs(p[:, 0]) > 0.11) & (p[:, 2] > 1.05) & (p[:, 2] < 1.46) & np.isin(code, [C["vest"], C["webbing"], C["jacket"]])
    ao = np.where(flank, np.maximum(ao, 0.72), ao)
    E = 0.0016
    h, seam, thread, patch, loops, pl = heights(p, n, code)
    hu = heights(p + tan * E, n, code)[0]
    hv = heights(p + bit * E, n, code)[0]

    blotch = fbm(p, 0.09, 5)
    fine = fbm(p, 0.008, 6)
    fabric = load("Fabric061", "Color")
    weave = triplanar(fabric, p, n, 0.14).mean(1) / fabric.mean() - 1
    canvas = load("Fabric066", "Color")
    coarse = triplanar(canvas, p, n, 0.10).mean(1) / canvas.mean() - 1
    hide = load("Leather030", "Color")
    grain = np.clip(triplanar(hide, p, n, 0.12).mean(1) / hide.mean() - 1, -0.5, 0.5)
    scratch = triplanar(load("Metal009", "Roughness"), p, n, 0.16).mean(1)

    colour = np.tile(rgb(40, 40, 42), (len(p), 1))
    rough = np.full(len(p), 0.85)
    metal = np.zeros(len(p))

    def put(name, tint, roughness, detail, amount, metallic=0.0):
        nonlocal colour, rough, metal
        sel = code == C[name]
        shade = 1.0 + detail * amount + (blotch - 0.5) * 0.28 + (fine - 0.5) * 0.16
        value = tint if tint.ndim == 2 else np.tile(tint, (len(p), 1))
        colour = np.where(sel[:, None], value * shade[:, None], colour)
        rough = np.where(sel, roughness, rough)
        metal = np.where(sel, metallic, metal)

    camo = camouflage(p) if look["jacket"] is None else None
    put("jacket", camo if camo is not None else look["jacket"], 0.9, weave, 0.3)
    # Lantern's trousers are a shade down, so the legs stand off sandy ground.
    put("trousers", camo * 0.76 if camo is not None else look["trousers"], 0.9, weave, 0.35)
    for name in ("vest", "pouch", "pack"):
        put(name, look[name], 0.72, coarse, 0.45)
    put("webbing", look["webbing"], 0.66, coarse, 0.5)
    put("belt", look["belt"], 0.7, coarse, 0.5)
    put("boot", look["boot"], 0.52, grain, 0.6)
    put("sole", rgb(34, 30, 27), 0.85, coarse, 0.3)
    put("glove", look["glove"], 0.58, grain, 0.55)
    put("glove_palm", look["palm"], 0.85, grain, 0.45)
    put("knit", look["knit"], 0.95, weave, 0.45)
    check = np.sign(np.sin(p[:, 0] * 260)) * np.sign(np.sin(p[:, 2] * 260))
    put("scarf", look["scarf"], 0.95, weave + check * 0.45, 0.35)
    put("helmet", look["helmet"], 0.5, coarse, 0.12)
    put("cap", look["cap"], 0.9, coarse, 0.45)
    put("holster", look["holster"], 0.45, grain, 0.2)
    put("plastic", rgb(32, 33, 34), 0.48, grain, 0.25)
    put("metal", rgb(104, 100, 92), 0.38, scratch - 0.5, 0.8, 0.85)
    # The goggle lens: dark, glossy, with a cool sheen across the top.
    sheen = smooth(p[:, 2], 1.68, 1.705) * 0.6 + line(p[:, 0] * 0.5 + p[:, 2] - 1.70, 0.006) * 0.5
    put("lens", rgb(34, 40, 44), 0.06, sheen, 1.6, 0.5)
    put("flash", look["flash"], 0.8, weave + (fbm(p, 0.02, 91) - 0.5) * 1.6, 0.3)
    badge, border = insignia(side, p, code, pl)
    colour = mix(colour, colour * 0.55, border)
    colour = mix(colour, look["mark"], badge * 0.9)

    # Skin: uneven warm tones, redder nose and cheeks, a shadow of stubble below.
    skin = code == C["skin"]
    tone = mix(np.tile(rgb(158, 116, 92), (len(p), 1)), rgb(138, 98, 78), fbm(p, 0.035, 81))
    red = np.exp(-((p[:, 2] - 1.66) / 0.022) ** 2) * smooth(p[:, 1], 0.09, 0.14)
    tone = mix(tone, rgb(160, 90, 74), red * 0.55)
    stubble = smooth(p[:, 2], 1.645, 1.61) * smooth(noise(p, 0.004, 83), 0.3, 0.8)
    tone = mix(tone, rgb(96, 76, 66), stubble * 0.32)
    brow = line(p[:, 2] - 1.708, 0.005) * smooth(np.abs(p[:, 0]), 0.008, 0.016) * smooth(np.abs(p[:, 0]), 0.055, 0.04) * (p[:, 1] > 0.09)
    tone = mix(tone, rgb(62, 46, 36), brow * 0.85)
    front = smooth(p[:, 1], 0.075, 0.095)
    lips = np.exp(-((p[:, 2] - 1.625) / 0.0065) ** 2) * smooth(np.abs(p[:, 0]), 0.027, 0.018) * front
    tone = mix(tone, rgb(128, 72, 66), lips * 0.8)
    parting = np.exp(-((p[:, 2] - 1.6255) / 0.0018) ** 2) * smooth(np.abs(p[:, 0]), 0.026, 0.019) * front
    tone = mix(tone, rgb(56, 32, 28), parting * 0.75)
    tone *= (0.96 + fbm(p, 0.006, 85) * 0.08)[:, None]
    colour = np.where(skin[:, None], tone, colour)
    rough = np.where(skin, 0.52, rough)

    # Reinforced panels, seams and thread.
    cloth = np.isin(code, [C["jacket"], C["trousers"]])
    colour = mix(colour, colour * 0.72, patch * cloth)
    colour *= (1.0 - seam * 0.42)[:, None]
    colour = mix(colour, colour * 1.45 + 0.04, thread * 0.55)
    colour = mix(colour, colour * 1.08, loops * (code != C["boot"]))
    colour = mix(colour, rgb(24, 20, 17), loops * (code == C["boot"]) * 0.9)
    # A zip across the pouch high on the chest.
    zip_line = line(p[:, 2] - 1.318, 0.0035) * smooth(np.abs(p[:, 0]), 0.070, 0.062) * (p[:, 1] > 0.1) * (code == C["pouch"])
    teeth = smooth(np.cos(p[:, 0] / 0.006 * np.pi * 2), 0.0, 0.6)
    colour = mix(colour, rgb(20, 20, 22) + 0.25 * teeth[:, None], zip_line)

    nylon = np.isin(code, [C["vest"], C["pouch"], C["webbing"], C["pack"], C["belt"]])
    rubbed = smooth(fbm(p, 0.022, 12, 4), 0.56, 0.72) * nylon
    colour = mix(colour, colour * 1.5 + 0.05, rubbed * 0.5)
    # Sun-faded and scuffed on the ridges, pale where things rub.
    patchy = fbm(p, 0.016, 8, 4)
    ridge = smooth(h, 0.0012, 0.004)
    colour = mix(colour, colour * 1.25 + 0.03, ridge * cloth * 0.6)
    hard = np.isin(code, [C["helmet"], C["plastic"], C["holster"], C["boot"]])
    scuff = smooth(patchy + (scratch - 0.5) * 0.8, 0.66, 0.80) * hard
    colour = mix(colour, rgb(132, 120, 100), scuff * 0.45)
    rough = rough - scuff * 0.08

    # Dirt: mud up the boots and trouser bottoms, grime on knees, cuffs and elbows, dust on top.
    z = p[:, 2]
    mud = smooth(z + (patchy - 0.5) * 0.25, 0.36, 0.04)
    knee = np.exp(-((z - 0.50) / 0.085) ** 2) * smooth(n[:, 1], -0.1, 0.7) * np.isin(code, [C["trousers"]])
    cuff = np.exp(-((pl.arm_s - pl.upper - pl.fore + 0.04) / 0.065) ** 2) * (code == C["jacket"]) * (pl.q[:, 0] > 0.3)
    elbow = np.exp(-((pl.arm_s - pl.upper) / 0.06) ** 2) * (code == C["jacket"]) * (pl.arm_d < 0.11)
    dirt = np.clip((mud * 0.85 + knee * 0.9 + cuff * 0.7 + elbow * 0.45) * smooth(patchy, 0.28, 0.66), 0, 0.85)
    dirt[skin | (code == C["lens"])] *= 0.15
    colour = mix(colour, rgb(104, 87, 64), dirt * 0.8)
    rough = rough + dirt * (0.9 - rough) * 0.8
    dust = smooth(n[:, 2], 0.4, 0.9) * smooth(fbm(p, 0.05, 77), 0.45, 0.75) * ~(skin | (code == C["lens"]))
    colour = mix(colour, rgb(150, 138, 112), dust * 0.2)
    low = np.clip(-h / 0.0025, 0, 1)
    colour = mix(colour, rgb(30, 24, 18), np.where(skin, 0.0, low * 0.22))
    # Some of the corner shading goes into the colour itself.
    colour *= (0.45 + 0.55 * np.power(ao, 0.9))[:, None]

    du, dv = (hu - h) / E, (hv - h) / E
    du = np.clip(du, -1.6, 1.6)
    dv = np.clip(dv, -1.6, 1.6)
    nm = np.stack([-du, -dv, np.ones(len(du))], 1)
    nm /= np.linalg.norm(nm, axis=1, keepdims=True)
    out = os.path.join(GAME, "characters", "models", side)
    os.makedirs(out, exist_ok=True)
    for name, data in (("colour", colour), ("normal", nm * 0.5 + 0.5), ("orm", np.stack([ao, np.clip(rough, 0, 1), metal], 1))):
        img = np.zeros((N, N, 3), np.float32)
        img[mask] = data
        save(os.path.join(out, name + ".webp"), bleed(np.clip(img, 0, 1), mask), name)


def save(path, data, name):
    image = bpy.data.images.new("save_" + name, N, N, alpha=False)
    image.colorspace_settings.name = "sRGB" if name == "colour" else "Non-Color"
    a = np.ones((N, N, 4), np.float32)
    a[:, :, :3] = data
    image.pixels.foreach_set(a.ravel())
    image.filepath_raw = path
    image.file_format = "WEBP"
    image.save(quality=92 if name != "orm" else 86)
    bpy.data.images.remove(image)
    if not os.path.exists(path + ".import"):
        with open(path + ".import", "w", newline="\n") as f:
            f.write("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\ncompress/mode=2\n"
                    "compress/high_quality=false\ncompress/normal_map=%d\nmipmaps/generate=true\nroughness/mode=1\n"
                    "detect_3d/compress_to=0\n" % (1 if name == "normal" else 2))


if __name__ == "__main__":
    only = os.environ.get("SIDE")
    for side in ([only] if only else ["lantern", "corvane"]):
        paint(side)
        print("painted", side)

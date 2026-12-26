# Paints the textures of the gloves and sleeves: colour, normal and shade/roughness/metal pictures,
# 1024 pixels each. Every mark is defined in 3D on the resting arm (seams, stitches, creases, wear,
# camouflage, the watch dial), so nothing breaks at the edges of the unwrap. Leather and cloth grain
# come from CC0 photographs (ambientCG). Run from the project root, after build_arms.py:
#   tools/blender/.../blender.exe -b --factory-startup -t 3 -P art/hands/paint.py -- <game dir> <work dir> [glove|sleeve]
import bpy, sys, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import common as C

args = sys.argv[sys.argv.index("--") + 1:]
GAME, WORK = args[0], args[1]
WHICH = args[2:] or ["glove", "sleeve"]
AMB = "C:/projects/BattleGrounds/downloads/ambientcg/"
OUT = os.path.join(GAME, "weapons/viewmodel/hands/textures")
os.makedirs(OUT, exist_ok=True)
N = 1024
MIRROR = np.array([-1.0, 1.0, 1.0])


def load(path):
    img = bpy.data.images.load(path)
    w, h = img.size
    a = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(a)
    bpy.data.images.remove(img)
    return a.reshape(h, w, 4)[:, :, :3].copy()


def save(name, rgb):
    img = bpy.data.images.new(name, N, N, alpha=False)
    a = np.ones((N, N, 4), np.float32)
    a[:, :, :3] = np.clip(rgb, 0, 1)
    img.pixels.foreach_set(a.ravel())
    img.filepath_raw = os.path.join(OUT, name + ".png")
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)


def raster(d):
    """For every covered pixel: the 3D position, normal, tangent, shade and part."""
    uv = d["uv"] * N - 0.5
    part = np.full((N, N), -1, np.int8)
    side = np.zeros((N, N), np.int8)
    buf = np.zeros((N, N, 11), np.float32)  # pos 3, normal 3, tangent 3, sign, shade
    attrs = np.concatenate([d["pos"], d["nrm"], d["tan"],
                            np.repeat(d["sign"][:, None, None], 3, 1), d["ao"][:, :, None]], 2)
    for k in range(len(uv)):
        p = uv[k]
        lo = np.maximum(np.floor(p.min(0) - 1).astype(int), 0)
        hi = np.minimum(np.ceil(p.max(0) + 1).astype(int), N - 1)
        if (hi < lo).any():
            continue
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        a, b, c = p
        det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(det) < 1e-9:
            continue
        l0 = ((b[1] - c[1]) * (xs - c[0]) + (c[0] - b[0]) * (ys - c[1])) / det
        l1 = ((c[1] - a[1]) * (xs - c[0]) + (a[0] - c[0]) * (ys - c[1])) / det
        l2 = 1 - l0 - l1
        # A little over the edge, so no gaps open between neighbours.
        eps = -0.7 / max(np.sqrt(abs(det)), 1.0)
        inside = (l0 >= eps) & (l1 >= eps) & (l2 >= eps)
        true_inside = (l0 >= 0) & (l1 >= 0) & (l2 >= 0)
        inside &= true_inside | (part[ys, xs] < 0)
        if not inside.any():
            continue
        L = np.stack([l0[inside], l1[inside], l2[inside]], 1)
        buf[ys[inside], xs[inside]] = L @ attrs[k]
        part[ys[inside], xs[inside]] = d["part"][k]
        side[ys[inside], xs[inside]] = d["side"][k]
    return buf, part, side


def bleed(rgb, mask, rounds=8):
    """Carry colours a few pixels past the edges of the unwrap."""
    rgb, mask = rgb.copy(), mask.copy()
    for _ in range(rounds):
        for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
            m = np.roll(mask, step, axis) & ~mask
            rgb[m] = np.roll(rgb, step, axis)[m]
            mask |= m
    rgb[~mask] = rgb[mask].mean(0)
    return rgb


def hash3(i, j, k, seed):
    h = (i * 374761393 + j * 668265263 + k * 1442695041 + seed * 1013904223) & 0xffffffff
    h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
    return ((h ^ (h >> 16)) & 0xffff) / 65535.0


def noise(p, scale, seed=0):
    """Smooth value noise, 0 to 1; scale is the size of a blotch in metres."""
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


def fbm(p, scale, seed=0, octaves=4):
    out, amp, total = 0, 1.0, 0.0
    for o in range(octaves):
        out = out + amp * noise(p, scale / 2 ** o, seed + o * 17)
        total += amp
        amp *= 0.55
    return out / total


def triplanar(img, p, n, size):
    """A photograph wrapped on from three sides; size is how many metres it covers."""
    w = np.abs(n) ** 4
    w /= w.sum(1, keepdims=True)
    h = img.shape[0]
    out = 0
    for axis, (a, b) in enumerate(((2, 1), (0, 2), (0, 1))):
        u = (p[:, a] / size + 0.137 * axis) % 1.0 * h
        v = (p[:, b] / size + 0.291 * axis) % 1.0 * h
        x0, y0 = u.astype(int) % h, v.astype(int) % h
        x1, y1 = (x0 + 1) % h, (y0 + 1) % h
        fx, fy = (u % 1)[:, None], (v % 1)[:, None]
        s = ((img[y0, x0] * (1 - fx) + img[y0, x1] * fx) * (1 - fy)
             + (img[y1, x0] * (1 - fx) + img[y1, x1] * fx) * fy)
        out = out + s * w[:, axis:axis + 1]
    return out


def step(x, lo, hi):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def line(d, width):
    """1 on a line, 0 beyond width from it."""
    return np.exp(-(d / width) ** 2)


def rgb(r, g, b):
    return np.array([r, g, b], np.float32) / 255.0


def mix(a, b, t):
    return a + (b - a) * t[:, None]


hand = np.load(os.path.join(HERE, "data", "hand.npz"))
JOINTS = {n: hand["j_" + n] for n in C.FINGERS + ["thumb"]}
DIGITS = C.FINGERS + ["thumb"]


def digit_frames(p):
    """For each point: which digit it is on, how far along it, and how it faces round it."""
    best = np.full(len(p), 9.0)
    out = {k: np.zeros(len(p)) for k in ("dist", "s", "palmward", "across", "L1", "L2", "L3", "which")}
    for di, name in enumerate(DIGITS):
        J = JOINTS[name]
        lens = [np.linalg.norm(J[i + 1] - J[i]) for i in range(3)]
        start = 0.0
        for i in range(3):
            d = (J[i + 1] - J[i]) / lens[i]
            t = (p - J[i]) @ d
            lo = -0.04 if i == 0 else 0.0
            hi = lens[i] + (0.02 if i == 2 else 0.0)
            tc = np.clip(t, lo, hi)
            r = p - J[i] - d * tc[:, None]
            dist = np.linalg.norm(r, axis=1)
            take = dist < best
            best[take] = dist[take]
            down = np.array([0, -1.0, 0]) if name != "thumb" else C.unit([0.6, -0.8, 0.0])
            down = C.unit(down - d * np.dot(down, d))
            side = np.cross(d, down)
            out["palmward"][take] = (r @ down)[take]
            out["across"][take] = (r @ side)[take]
            out["s"][take] = start + tc[take]
            out["dist"][take] = dist[take]
            out["which"][take] = di
            for k in range(3):
                out["L%d" % (k + 1)][take] = lens[k]
            start += lens[i]
    return out


def seg_dist(p2, a, b):
    """Distance in a plane to a line segment."""
    a, b = np.array(a), np.array(b)
    ab = b - a
    t = np.clip((p2 - a) @ ab / (ab @ ab), 0, 1)
    return np.linalg.norm(p2 - a - ab * t[:, None], axis=1), t * np.linalg.norm(ab)


def box_sdf(p2, centre, half, rnd):
    q = np.abs(p2 - np.array(centre)) - (np.array(half) - rnd)
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - rnd


def stitches(edge, along, offset):
    """A row of thread beside a seam: short raised dashes."""
    dash = step(np.cos(along / 0.0032 * np.pi * 2), -0.25, 0.35)
    return line(np.abs(edge) - offset, 0.00045) * dash


def glove_surface(p, n, left):
    """Height, seam and panel masks of the leather at points on the resting right hand."""
    f = digit_frames(p)
    wob = fbm(p, 0.012, 3) - 0.5
    on_digit = step(f["s"], -0.004, 0.006) * (f["dist"] < 0.022)
    is_thumb = f["which"] == 4
    on_digit = np.where(is_thumb, step(f["s"], 0.016, 0.028) * (f["dist"] < 0.024), on_digit)
    back = step(n[:, 1], 0.25, 0.7)
    front = step(-n[:, 1], 0.25, 0.7)
    total = f["L1"] + f["L2"] + f["L3"]
    h = np.zeros(len(p))
    seam = np.zeros(len(p))
    thread = np.zeros(len(p))

    # Side seams of each finger, where the back and palm leathers meet.
    side_d = np.where(on_digit > 0.5, f["palmward"] - 0.001, 1.0)
    seam = np.maximum(seam, line(side_d, 0.00055) * on_digit)
    thread = np.maximum(thread, stitches(side_d, f["s"], 0.0018) * on_digit)
    # Reinforced caps on the fingertips.
    cap_d = f["s"] - (total - 0.019) - 0.004 * (f["palmward"] > 0)
    cap = step(cap_d, -0.0005, 0.0005) * on_digit
    seam = np.maximum(seam, line(cap_d, 0.0006) * on_digit)
    thread = np.maximum(thread, stitches(cap_d - 0.0017, f["across"], 0.0) * on_digit)
    h += cap * 0.00045

    # Creases: bunched wrinkles over the joints on the back, one fold each on the inside.
    for j in (f["L1"], f["L1"] + f["L2"]):
        d = f["s"] - j + wob * 0.004 + (f["across"] ** 2) * 14
        bunch = np.cos(d / 0.0031 * np.pi * 2) * np.exp(-(d / 0.0052) ** 2)
        h += bunch * 0.00048 * back * on_digit
        h -= line(d, 0.0009) * 0.0007 * front * on_digit
        h -= line(d - 0.0035, 0.0006) * 0.00025 * front * on_digit

    # The back of the hand, seen from above: a stitched panel with three pleats, and a knuckle pad.
    q = p[:, [0, 2]]
    panel = box_sdf(q, (-0.002, -0.054), (0.026, 0.024), 0.012)
    top = back * (on_digit < 0.5) * (p[:, 2] < -0.012) * (p[:, 1] > -0.006)
    inside = step(-panel, -0.0004, 0.0004) * top
    h += inside * 0.0006
    seam = np.maximum(seam, line(panel, 0.0006) * top)
    thread = np.maximum(thread, stitches(panel + 0.0022, p[:, 2] + p[:, 0], 0.0) * top)
    pleat = np.zeros(len(p))
    for x in (-0.013, -0.002, 0.009):
        dline, t = seg_dist(q, (x, -0.036), (x * 1.35, -0.074))
        pleat = np.maximum(pleat, line(dline, 0.0013))
        thread = np.maximum(thread, stitches(dline, t, 0.0025) * inside)
    h -= pleat * inside * 0.0006
    knuckle = box_sdf(q, (-0.001, -0.090), (0.041, 0.0105), 0.0095)
    knuckle += (p[:, 0] ** 2) * -2.0
    pad = step(-knuckle, -0.0004, 0.0004) * back * (p[:, 1] > -0.008)
    h += pad * (0.0009 + 0.0004 * step(-knuckle, 0.0, 0.006))
    seam = np.maximum(seam, line(knuckle, 0.0007) * back)
    thread = np.maximum(thread, stitches(knuckle + 0.002, p[:, 0], 0.0) * back)

    # The inside: a suede patch across the palm and up to the thumb, seamed round the heel.
    patch = np.minimum(box_sdf(q, (0.005, -0.072), (0.033, 0.015), 0.009), seg_dist(q, (-0.024, -0.034), (-0.047, -0.066))[0] - 0.0105)
    patch = np.minimum(patch, box_sdf(q, (0.022, -0.038), (0.013, 0.024), 0.01))
    palm_side = front * (p[:, 2] < -0.006)
    patched = step(-patch, -0.0004, 0.0004) * palm_side
    h += patched * 0.0005
    seam = np.maximum(seam, line(patch, 0.0006) * palm_side)
    thread = np.maximum(thread, stitches(patch + 0.002, p[:, 0] - p[:, 2], 0.0) * palm_side)
    for a, b in (((-0.03, -0.074), (0.026, -0.078)), ((-0.031, -0.066), (0.012, -0.05)), ((-0.031, -0.066), (-0.008, -0.022))):
        dline, _ = seg_dist(q + wob[:, None] * 0.006, a, b)
        h -= line(dline, 0.0012) * 0.0006 * front
    # The seam round the edge of the hand.
    rim = np.where((on_digit < 0.5) & (p[:, 2] > -0.088) & (np.abs(n[:, 1]) < 0.5), p[:, 1] - 0.001, 1.0)
    seam = np.maximum(seam, line(rim, 0.0006))
    thread = np.maximum(thread, stitches(rim, p[:, 2], 0.0019))

    # Soft wrinkles everywhere, deeper in the web of the thumb and at the wrist.
    soft = fbm(p * [1.0, 1.0, 2.6], 0.010, 9, 3) - 0.5
    web = np.exp(-(np.linalg.norm(p - np.array([-0.033, 0.0, -0.062]), axis=1) / 0.02) ** 2)
    wrist = np.exp(-((p[:, 2] + 0.006) / 0.016) ** 2)
    h += soft * (0.0004 + 0.0012 * (web + wrist))
    h -= seam * 0.0006
    h += thread * 0.00036
    return h, seam, thread, inside, pad, patched, cap, f, back, front


def cloth_surface(p, n, part):
    """Height and seams of the sleeve."""
    a = np.arctan2(p[:, 1], p[:, 0])
    z = p[:, 2]
    z0 = np.min(z[part == 4]) if (part == 4).any() else 0.022
    s = z - z0
    h = np.zeros(len(p))
    seam = np.zeros(len(p))
    thread = np.zeros(len(p))
    cuff = (part == 4).astype(float)
    for at in (0.0045, 0.0078, 0.027):
        thread = np.maximum(thread, stitches(s - at, a * 0.034, 0.0) * cuff)
        h -= line(s - at, 0.0009) * 0.00035 * cuff
    seam = np.maximum(seam, line(s - 0.0315, 0.0009))
    cloth = (part == 3).astype(float)
    # Two sewn seams run up the arm, each with a double row of thread.
    for where in (-1.9, 2.55):
        d = (np.angle(np.exp(1j * (a - where))) + 0.1 * np.sin(z * 31)) * 0.042
        seam = np.maximum(seam, line(d, 0.0008) * cloth)
        h += line(d - 0.0035, 0.003) * 0.0007 * cloth
        for off in (-0.003, 0.0058):
            thread = np.maximum(thread, stitches(d - off, z, 0.0) * cloth)
    # Small creases lying round the arm.
    q = np.stack([np.cos(a) * 0.045, np.sin(a) * 0.045, z * 3.2], 1)
    wr = fbm(q, 0.02, 41, 3) - 0.5
    h += wr * 0.0022 * np.where(part == 3, 0.4 + np.exp(-((s - 0.07) / 0.07) ** 2), 0.15)
    h += (fbm(p, 0.006, 43, 2) - 0.5) * 0.0004
    h -= seam * 0.0007
    h += thread * 0.0003
    return h, seam, thread, s


def paint_glove():
    d = np.load(os.path.join(WORK, "glove.npz"))
    buf, part_img, side_img = raster(d)
    mask = part_img >= 0
    v = buf[mask].astype(float)
    part = part_img[mask]
    left = side_img[mask] == 1
    pos, nrm, tan, sign, ao = v[:, 0:3], v[:, 3:6], v[:, 6:9], v[:, 9], v[:, 10]
    nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9
    tan /= np.linalg.norm(tan, axis=1, keepdims=True) + 1e-9
    bit = np.cross(nrm, tan) * np.where(sign < 0, -1.0, 1.0)[:, None]
    # Paint the left glove as its mirror image, with its own scuffs.
    m = np.where(left[:, None], MIRROR, 1.0)
    p, n = pos * m, nrm * m
    E = 0.00022
    h, seam, thread, inside, pad, patched, cap, f, back, front = glove_surface(p, n, left)
    hu = glove_surface(p + tan * m * E, n, left)[0]
    hv = glove_surface(p + bit * m * E, n, left)[0]

    leather = load(AMB + "Leather030/Leather030_1K-JPG_Color.jpg")
    leather_n = load(AMB + "Leather030/Leather030_1K-JPG_NormalGL.jpg")
    lum = triplanar(leather, pos, nrm, 0.11).mean(1)
    grain = np.clip(lum / leather.mean() - 1.0, -0.5, 0.5)
    scuff = load(AMB + "Leather026/Leather026_1K-JPG_Roughness.jpg")
    worn_photo = triplanar(scuff, pos, nrm, 0.09).mean(1)
    seed = np.where(left, 100, 0)
    wp = pos + np.where(left, 0.7, 0.0)[:, None]
    blotch = fbm(wp, 0.03, 5)
    fine = fbm(wp, 0.004, 6, 3)

    glove = (part == 0)
    colour = np.tile(rgb(62, 59, 53), (len(p), 1))
    rough = np.full(len(p), 0.60)
    metal = np.zeros(len(p))
    # The back panel and knuckle pad in a darker, smoother hide; the palm in tan-grey suede.
    colour = mix(colour, rgb(48, 47, 43), np.maximum(inside, 0) * glove)
    colour = mix(colour, rgb(39, 38, 36), pad * glove)
    rough = np.where((pad > 0.5) & glove, 0.6, rough)
    colour = mix(colour, rgb(88, 80, 65), patched * glove)
    rough = np.where((patched > 0.5) & glove, 0.86, rough)
    colour = mix(colour, rgb(50, 45, 38), cap * glove)
    colour *= (1.0 + grain * 0.55 + (blotch - 0.5) * 0.5 + (fine - 0.5) * 0.22)[:, None]

    # Wear: where the hand rubs, the finish goes pale and smooth.
    total = f["L1"] + f["L2"] + f["L3"]
    tips = step(f["s"], total - 0.016, total + 0.002) * (f["dist"] < 0.02)
    joints = (line(f["s"] - f["L1"], 0.007) + line(f["s"], 0.009)) * back * (f["which"] < 4)
    heel = np.exp(-(np.linalg.norm(p - np.array([0.012, -0.012, -0.02]), axis=1) / 0.022) ** 2)
    web = np.exp(-(np.linalg.norm(p - np.array([-0.036, -0.004, -0.062]), axis=1) / 0.018) ** 2)
    wear = np.clip(tips * 0.9 + joints * 0.8 + pad * 0.5 + heel * 0.7 + web * 0.6, 0, 1)
    patchy = fbm(wp, 0.007, 8 , 4)
    wear = step(wear * (patchy * 1.6 + (worn_photo - worn_photo.mean()) * 1.5), 0.28, 0.85) * glove
    colour = mix(colour, rgb(114, 104, 86), wear * 0.55)
    rough = rough - wear * 0.09
    # Fine scratches and pale flecks.
    fleck = step(noise(wp * [1.0, 1.0, 0.25], 0.0011, 71), 0.82, 0.92) * step(blotch, 0.45, 0.65)
    colour = mix(colour, rgb(146, 134, 112), fleck * 0.45 * glove)

    # Seams, thread and the shade in every fold.
    colour *= (1.0 - seam * 0.5 * glove)[:, None]
    colour = mix(colour, rgb(108, 100, 80) * (0.75 + 0.5 * fine)[:, None], thread * glove * 0.9)
    rough = np.where(thread > 0.4, 0.8, rough)
    low = np.clip(-h / 0.0007, 0, 1)
    dirt = np.clip((1 - ao) * 1.5 + low * 0.8, 0, 1) * (0.5 + patchy)
    colour = mix(colour, rgb(46, 36, 25), np.clip(dirt * 0.45, 0, 0.6))
    dust = step(fbm(wp, 0.022, 77), 0.55, 0.75) * front
    colour = mix(colour, rgb(122, 108, 84), dust * 0.22)

    # The strap is woven webbing, its snap dull steel.
    strap = part == 1
    weave = triplanar(load(AMB + "Fabric061/Fabric061_1K-JPG_Color.jpg"), pos, nrm, 0.06).mean(1)
    colour = np.where(strap[:, None], rgb(72, 64, 48) * (0.55 + weave * 0.8 + (blotch - 0.5) * 0.4)[:, None], colour)
    rough = np.where(strap, 0.82, rough)
    steel = part == 2
    colour = np.where(steel[:, None], rgb(108, 104, 94) * (0.7 + blotch * 0.6)[:, None], colour)
    rough = np.where(steel, 0.38, rough)
    metal = np.where(steel, 0.85, metal)

    # Normal map: the slope of the painted height, plus the leather's own grain.
    du, dv = (hu - h) / E, (hv - h) / E
    photo = triplanar(leather_n, pos, nrm, 0.085)[:, :2] * 2 - 1
    k = np.where(patched > 0.5, 1.3, 0.8) * glove
    du = du - photo[:, 0] * k
    dv = dv - photo[:, 1] * k
    du += np.where(strap, np.cos(pos[:, 0] * 3900) * 0.3, 0)
    dv += np.where(strap, np.cos(pos[:, 2] * 3900) * 0.3, 0)
    nm = np.stack([-du, -dv, np.ones(len(du))], 1)
    nm /= np.linalg.norm(nm, axis=1, keepdims=True)
    write("glove", mask, colour, nm * 0.5 + 0.5, np.stack([ao, rough, metal], 1))


def write(name, mask, colour, normal, orm):
    for suffix, data in (("albedo", colour), ("normal", normal), ("orm", orm)):
        img = np.zeros((N, N, 3), np.float32)
        img[mask] = data
        save(name + "_" + suffix, bleed(img, mask))


def paint_sleeve():
    d = np.load(os.path.join(WORK, "sleeve.npz"))
    buf, part_img, side_img = raster(d)
    mask = part_img >= 0
    v = buf[mask].astype(float)
    part = part_img[mask]
    left = side_img[mask] == 1
    pos, nrm, tan, sign, ao = v[:, 0:3], v[:, 3:6], v[:, 6:9], v[:, 9], v[:, 10]
    nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9
    tan /= np.linalg.norm(tan, axis=1, keepdims=True) + 1e-9
    bit = np.cross(nrm, tan) * np.where(sign < 0, -1.0, 1.0)[:, None]
    m = np.where(left[:, None], MIRROR, 1.0)
    p, n = pos * m, nrm * m
    E = 0.0004
    # Each arm has its own cuff height, so the two are painted apart.
    h, hu, hv, seam, thread, s = (np.zeros(len(p)) for _ in range(6))
    for sel in (left, ~left):
        h[sel], seam[sel], thread[sel], s[sel] = cloth_surface(p[sel], n[sel], part[sel])
        hu[sel] = cloth_surface(p[sel] + tan[sel] * m[sel] * E, n[sel], part[sel])[0]
        hv[sel] = cloth_surface(p[sel] + bit[sel] * m[sel] * E, n[sel], part[sel])[0]

    cloth = np.isin(part, (3, 4, 5))
    weave_c = load(AMB + "Fabric061/Fabric061_1K-JPG_Color.jpg")
    weave_n = load(AMB + "Fabric061/Fabric061_1K-JPG_NormalGL.jpg")
    weave = triplanar(weave_c, pos, nrm, 0.16).mean(1) / weave_c.mean() - 1
    wp = pos + np.where(left, 0.53, 0.0)[:, None]
    blotch = fbm(wp, 0.05, 15)
    fine = fbm(wp, 0.0035, 16, 3)
    # Our own camouflage: soft stretched shapes of olive, brown and straw over a grey-green ground.
    warp = np.stack([fbm(wp, 0.03, s0, 3) for s0 in (21, 22, 23)], 1) - 0.5
    q = wp * [1.0, 1.0, 0.62] + warp * 0.035
    colour = np.tile(rgb(132, 126, 96), (len(p), 1))
    for scale, seed, level, tint in ((0.048, 31, 0.56, rgb(166, 150, 110)), (0.040, 32, 0.545, rgb(94, 96, 66)),
                                     (0.030, 33, 0.60, rgb(102, 80, 56)), (0.022, 34, 0.67, rgb(68, 66, 46))):
        field = fbm(q, scale, seed, 3)
        colour = mix(colour, tint, step(field, level - 0.014, level + 0.014))
    colour *= (0.9 + weave * 0.22 + (fine - 0.5) * 0.35 + (blotch - 0.5) * 0.25)[:, None]
    # Sun-faded on the ridges, grimy in the folds and at the cuff.
    ridge = step(h, 0.0004, 0.0014)
    colour = mix(colour, rgb(178, 166, 130), ridge * 0.22 + seam * 0.0)
    grime = step(fbm(wp, 0.018, 51), 0.46, 0.72) * np.exp(-np.maximum(s, 0) / 0.05)
    colour = mix(colour, rgb(56, 45, 31), np.clip(grime * 0.55 + (1 - ao) * 0.55 + np.clip(-h / 0.0014, 0, 1) * 0.28, 0, 0.7))
    colour *= (1.0 - seam * 0.3)[:, None]
    colour = mix(colour, rgb(160, 150, 112), thread * 0.75)
    colour *= np.where(part == 5, 0.82, 1.0)[:, None]
    rough = np.clip(0.9 - grime * 0.1, 0, 1)
    metal = np.zeros(len(p))

    # Button and watch.
    scratch = triplanar(load(AMB + "Metal009/Metal009_1K-JPG_Roughness.jpg"), pos, nrm, 0.06).mean(1)
    button = part == 6
    colour = np.where(button[:, None], rgb(74, 66, 48) * (0.75 + fine * 0.5)[:, None], colour)
    rough = np.where(button, 0.5, rough)
    case = part == 7
    colour = np.where(case[:, None], rgb(150, 146, 136) * (0.75 + blotch * 0.5)[:, None], colour)
    rough = np.where(case, 0.22 + scratch * 0.4, rough)
    metal = np.where(case, 1.0, metal)
    leather = part == 9
    grain = load(AMB + "Leather030/Leather030_1K-JPG_Color.jpg")
    g = triplanar(grain, pos, nrm, 0.08).mean(1) / grain.mean()
    colour = np.where(leather[:, None], rgb(50, 40, 31) * (g * (0.7 + blotch * 0.6))[:, None], colour)
    rough = np.where(leather, 0.55, rough)

    dial = part == 8
    centre, normal, t = np.load(os.path.join(WORK, "watch.npy"))
    u_axis = t
    v_axis = np.cross(normal, t)
    rel = pos - centre
    u, w = rel @ u_axis, rel @ v_axis
    # Twelve o'clock points up the arm towards the fingers' side of the case.
    x, y = u, w if v_axis[2] < 0 else -w
    x, y = x / 0.9, y / 0.9
    r = np.hypot(x, y)
    ang = np.arctan2(x, y)
    face = np.tile(rgb(20, 23, 24), (len(p), 1))
    tick = (np.abs(np.angle(np.exp(12j * ang))) / 12 * r < 0.00048) & (r > 0.0106) & (r < 0.0134)
    big = (np.abs(np.angle(np.exp(4j * ang))) / 4 * r < 0.0009) & (r > 0.0096) & (r < 0.0134)
    face = np.where((tick | big)[:, None], rgb(206, 200, 176), face)
    face = np.where((np.abs(r - 0.0141) < 0.00035)[:, None], rgb(120, 118, 108), face)
    for turn, length, width, tint in ((-0.96, 0.0078, 0.0008, rgb(222, 216, 192)), (0.84, 0.0118, 0.0006, rgb(222, 216, 192)),
                                      (2.6, 0.0125, 0.00028, rgb(150, 50, 36))):
        along = x * np.sin(turn) + y * np.cos(turn)
        across = x * np.cos(turn) - y * np.sin(turn)
        face = np.where(((np.abs(across) < width) & (along > -0.0022) & (along < length))[:, None], tint, face)
    face = np.where((r < 0.0012)[:, None], rgb(180, 176, 164), face)
    colour = np.where(dial[:, None], face, colour)
    rough = np.where(dial, 0.08, rough)

    du, dv = (hu - h) / E, (hv - h) / E
    photo = triplanar(weave_n, pos, nrm, 0.15)[:, :2] * 2 - 1
    du = du - photo[:, 0] * 0.5 * cloth
    dv = dv - photo[:, 1] * 0.5 * cloth
    du, dv = np.where(cloth, du, 0), np.where(cloth, dv, 0)
    nm = np.stack([-du, -dv, np.ones(len(du))], 1)
    nm /= np.linalg.norm(nm, axis=1, keepdims=True)
    write("sleeve", mask, colour, nm * 0.5 + 0.5, np.stack([ao, rough, metal], 1))


if "glove" in WHICH:
    paint_glove()
    print("PAINTED glove", flush=True)
if "sleeve" in WHICH:
    paint_sleeve()
    print("PAINTED sleeve", flush=True)

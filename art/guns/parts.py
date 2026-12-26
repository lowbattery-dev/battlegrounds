"""Ready-made details for the gun scripts: rails, scopes, screws, serrations, magazines, grips, rounds.

Everything here returns finished objects (edges already bevelled) unless it says otherwise. Gun space as in kit.py:
x right, y towards the muzzle, z up, metres. Put the results in a part with g.add(part, surface, *objects).
"""
from kit import *


def _ring(n):
    return [(math.cos(math.tau * i / n), math.sin(math.tau * i / n)) for i in range(n)]


def round_section(r, n=8):
    """A round section for sweep(): wire, tubes, slings."""
    return [(c * r, s * r) for c, s in _ring(n)]


def flat_section(width, thick):
    """A flat strip section for sweep(): trigger guards, straps."""
    return [(-width / 2, -thick / 2), (width / 2, -thick / 2), (width / 2, thick / 2), (-width / 2, thick / 2)]


# ---------------------------------------------------------------- fasteners

def screw(at, facing, r=0.003, head=0.0012, kind="slot"):
    """A screw head standing on a surface. kind: slot, hex (socket), cross or plain (a pin or rivet)."""
    a, f = Vector(at), Vector(facing).normalized()
    if kind == "plain":
        return lathe(a - f * 0.001, a + f * 0.01, [(0, r), (0.001 + head * 0.55, r), (0.001 + head, r * 0.72), (0.001 + head, 0)], 16)
    top = lathe(a - f * 0.001, a + f * 0.01, [(0, r), (0.001 + head * 0.7, r), (0.001 + head, r * 0.85), (0.001 + head, 0)], 18)
    u = f.orthogonal().normalized()
    v = f.cross(u)
    u, v = (u * math.cos(0.5) + v * math.sin(0.5)), (v * math.cos(0.5) - u * math.sin(0.5))
    if kind == "hex":
        return cut(top, rod(a + f * (head * 0.35), a + f * (head + 0.002), r * 0.55, n=6))
    for way, side in ((u, v), (v, u))[: 2 if kind == "cross" else 1]:
        bar = box((0, 0, 0), (r * 2.4, r * 0.34, head * 1.1))
        bar.data.transform(Matrix.Translation(a + f * (head * 0.95)) @ Matrix((way, side, way.cross(side))).transposed().to_4x4())
        cut(top, bar)
    return top


def pins(points, half, r=0.0022, head=0.0008):
    """The same pin showing on both sides of the gun. points are (y, z); half is where the side wall is."""
    out = []
    for y, z in points:
        for s in (-1, 1):
            out.append(screw((s * half, y, z), (s, 0, 0), r, head, "plain"))
    return out


# ---------------------------------------------------------------- cuts

def slots(obj, centres, size, soft=None):
    """Cut a row of round-cornered holes. centres are (x, y, z); size is (x, y, z). soft is the corner radius."""
    cutters = []
    for c in centres:
        b = box(c, size)
        smallest = sorted(size)[1]
        cutters.append(bevel(b, min(soft if soft is not None else smallest * 0.49, smallest * 0.49), 4, 60))
    return cut(obj, *cutters)


def holes(obj, lines, r, n=16):
    """Drill round holes. lines are (from, to) pairs of points."""
    return cut(obj, *[rod(a, b, r, n=n) for a, b in lines])


def serrations(obj, y, z, x, count, pitch=0.0022, width=0.0011, depth=0.0008, height=0.014, lean=0.0):
    """Finger grooves on both sides of a slide or a bolt handle, starting at y and going back. lean in degrees."""
    cutters = []
    for i in range(count):
        for s in (-1, 1):
            cutters.append(box((s * x, y - i * pitch, z), (depth * 2, width, height), (lean, 0, 0)))
    return cut(obj, *cutters)


# ---------------------------------------------------------------- rails and sights

def rail(y0, y1, z, x=0.0, facing="up", scale=1.0):
    """A standard toothed accessory rail. z is the surface it sits on (or x when facing "left" or "right")."""
    top, low = 0.0106 * scale, 0.0078 * scale
    section = [(-low, 0), (low, 0), (low, 0.0018), (top, 0.0044), (top, 0.0060), (0.0078, 0.0088), (-0.0078, 0.0088), (-top, 0.0060), (-top, 0.0044), (-low, 0.0018)]
    out = [loft([[(a, yy, b * 0.62) for a, b in section] for yy in (y0, y1)])]
    count = max(int((y1 - y0 + 0.0047) / 0.0100), 1)
    first = (y0 + y1) / 2 - (count - 1) * 0.0050
    for i in range(count):
        yy = first + i * 0.0100
        out.append(bevel(loft([[(a, yy - 0.00235, b) for a, b in section], [(a, yy + 0.00235, b) for a, b in section]]), 0.0004, 1))
    for obj in out:
        if facing == "up":
            move(obj, (x, 0, z))
        elif facing == "down":
            turn(obj, 180, "Y")
            move(obj, (x, 0, z))
        else:
            turn(obj, 90 if facing == "right" else -90, "Y")
            move(obj, (x, 0, z))
    return out


def front_post(y, top, base, r=0.0011, guard=0.0125, wide=0.013, kind="ears"):
    """A front sight standing on base: a post with two ears (kind "ears"), a hooded ring ("ring") or bare ("blade")."""
    out = []
    if kind == "blade":
        return [bevel(prism([(y - 0.008, base), (y + 0.010, base), (y + 0.002, top), (y - 0.004, top)], r), 0.0003, 1)]
    out.append(rod((0, y, base), (0, y, top), r * 1.15, r, n=12))
    if kind == "ring":
        out.append(ears((0, y, top - 0.0015), guard, 0.0022, wide, 0, 360, 32))
    else:
        for s in (-1, 1):
            path = [(s * guard * 0.62, y, base), (s * guard * 0.86, y, (base + top) / 2), (s * guard * 0.95, y, top), (s * guard * 0.80, y, top + 0.0060)]
            out.append(bevel(sweep(smooth_path(path, 5), flat_section(wide, 0.0024), up=(0, 1, 0)), 0.0005, 1))
    return out


def peep(y, z, hole=0.0032, outer=0.0072, thick=0.0026, base=None):
    """A round rear sight to look through, on a thin leg down to base. Keep hole above 3 mm: a screen has one eye."""
    out = [bevel(lathe((0, y - thick / 2, z), (0, y + thick / 2, z), [(0, hole), (0, outer), (thick, outer), (thick, hole)], 32), 0.0004, 2)]
    # The lathe closes its ends, so open the middle again.
    cut(out[0], rod((0, y - 0.02, z), (0, y + 0.02, z), hole, n=28))
    if base is not None:
        out.append(bevel(box((0, y, (z - outer * 0.9 + base) / 2), (outer * 1.2, thick, z - outer * 0.9 - base)), 0.0005, 1))
    return out


def notch(y, top, half=0.0085, gap=0.0052, deep=0.0055, height=0.0085, thick=0.0040):
    """A flat rear blade with a square notch. The front post stands in the gap, level with top."""
    blade = box((0, y, top - height / 2), (half * 2, thick, height))
    cut(blade, bevel(box((0, y, top + 0.004 - deep / 2 + 0.0001), (gap, thick * 3, deep + 0.008)), 0.0008, 2))
    return bevel(blade, 0.0004, 2)


def scope(y0, y1, z, tube=0.0130, front=0.0220, back=0.0190, turrets=None, rings=()):
    """A telescopic sight. Returns {"body": [...], "metal": [...], "glass": [...], "dark": [...]}.
    y0 is the eye end, y1 the front. turrets is the y of the adjusting knobs; rings are the y of the mounts."""
    length = y1 - y0
    turrets = turrets if turrets is not None else y0 + length * 0.46
    body = lathe((0, y0, z), (0, y1, z), [(0, back - 0.0022), (0.0008, back), (length * 0.13, back), (length * 0.15, back * 0.965), (length * 0.165, back), (length * 0.20, back),
        (length * 0.27, tube), (length * 0.66, tube), (length * 0.80, front * 0.97), (length * 0.985, front), (length, front - 0.0010), (length, front - 0.0026)], 40)
    # Hollow out both ends so the glass sits inside a rim.
    cut(body, rod((0, y0 - 0.01, z), (0, y0 + 0.012, z), back - 0.0024, n=36), rod((0, y1 - 0.022, z), (0, y1 + 0.01, z), front - 0.0026, n=36))
    out = {"body": [bevel(body, 0.0004, 1, 40)], "metal": [], "glass": [], "dark": []}
    out["glass"] += [lathe((0, y0 + 0.0075, z), (0, y0 + 0.0100, z), [(0, 0), (0.0002, back * 0.45), (0.0014, back - 0.0024)], 28), lathe((0, y1 - 0.0135, z), (0, y1 - 0.0165, z), [(0, 0), (0.0003, front * 0.5), (0.0018, front - 0.0026)], 28)]
    out["dark"] += [rod((0, y0 + 0.0115, z), (0, y0 + 0.0119, z), back - 0.0023, n=28), rod((0, y1 - 0.0212, z), (0, y1 - 0.0216, z), front - 0.0025, n=28)]
    for way in ((0, 0, 1), (1, 0, 0)):
        w = Vector(way)
        c = Vector((0, turrets, z))
        out["body"].append(bevel(rod(c + w * (tube * 0.6), c + w * (tube + 0.0050), 0.0098, n=26), 0.0006, 1, 40))
        out["body"].append(knob(c + w * (tube + 0.0050), c + w * (tube + 0.0165), 0.0086, 24))
        out["metal"].append(screw(c + w * (tube + 0.0163), way, 0.0050, 0.0006, "slot"))
    out["body"].append(bevel(box((0, turrets, z), (tube * 2.05, 0.026, tube * 2.05)), 0.0045, 3))
    for y in rings:
        out["metal"].append(bevel(rod((0, y - 0.0075, z), (0, y + 0.0075, z), tube + 0.0030, n=36), 0.0006, 1, 40))
        for s in (-1, 1):
            out["metal"].append(bevel(box((s * (tube + 0.0045), y, z), (0.0070, 0.0150, 0.0085)), 0.0008, 2))
            out["metal"].append(screw((s * (tube + 0.0045), y, z + 0.0042), (0, 0, 1), 0.0024, 0.0012, "hex"))
    return out


# ---------------------------------------------------------------- round things

def knob(a, b, r, teeth=20, depth=0.0006):
    """A cylinder with gripping flutes: turrets, safety nuts, barrel nuts."""
    a, b = Vector(a), Vector(b)
    along = (b - a).normalized()
    u = along.orthogonal().normalized()
    v = along.cross(u)
    n = teeth * 4
    def ring(at, size, fluted):
        points = []
        for i in range(n):
            rr = size - (depth if fluted and i % 4 >= 2 else 0.0)
            points.append(tuple(at + (u * math.cos(math.tau * i / n) + v * math.sin(math.tau * i / n)) * rr))
        return points
    length = (b - a).length
    edge = min(length * 0.12, 0.0010)
    return loft([ring(a, r - edge, False), ring(a + along * edge, r, True), ring(b - along * edge, r, True), ring(b, r - edge, False)])


def flash_hider(y0, y1, z, r=0.0108, bore=0.0040, slits=6):
    """A slotted "birdcage" muzzle."""
    body = lathe((0, y0, z), (0, y1, z), [(0, r * 0.86), (0.003, r * 0.86), (0.004, r), (y1 - y0, r), (y1 - y0, bore * 1.35), (0.010, bore * 1.35)], 32)
    cutters = []
    for i in range(slits):
        a = math.tau * (i + 0.5) / slits
        c = box((0, (y0 + y1) / 2 + 0.003, z + r), (0.0026, (y1 - y0) * 0.52, r * 1.3))
        cutters.append(turn(bevel(c, 0.0012, 3), math.degrees(a), "Y", (0, 0, z)))
    return bevel(cut(body, *cutters), 0.0004, 1)


def jacket(y0, y1, z, r, rows=8, along=6, hole=0.0042, long=2.4):
    """A ventilated barrel jacket: a tube with rows of slots."""
    body = lathe((0, y0, z), (0, y1, z), [(0, r - 0.0016), (0, r), (y1 - y0, r), (y1 - y0, r - 0.0016)], 40)
    cutters = []
    step = (y1 - y0) / (along + 0.5)
    for i in range(rows):
        for k in range(along):
            c = box((0, y0 + step * (k + 0.75), z + r), (hole, hole * long, r * 0.8))
            cutters.append(turn(bevel(c, hole * 0.48, 3), 360 / rows * i, "Y", (0, 0, z)))
    return bevel(cut(body, *cutters), 0.0004, 1)


# ---------------------------------------------------------------- hand-sized parts

def grip(top, lean=20.0, length=0.100, width=0.0155, depth=0.0230, swell=1.06, power=2.7, fingers=0, cap=True):
    """A pistol grip. top is (y, z) of the middle of its top; lean is how far the bottom goes back, in degrees.
    fingers adds that many soft finger waves down the front. Give it a "checker" surface for texture."""
    a = math.radians(lean)
    down = Vector((0, -math.sin(a), -math.cos(a)))
    ahead = Vector((0, math.cos(a), -math.sin(a)))
    rings = []
    steps = 30 if fingers else 12
    for i in range(steps + 1):
        t = i / steps
        d = depth * (1.10 - 0.22 * math.sin(min(t * 1.5, 1.0) * math.pi) + 0.10 * t)
        w = width * (0.95 + (swell - 0.95) * math.sin(t * math.pi))
        if t > 0.97:
            d, w = d * 0.94, w * 0.93
        c = Vector((0, top[0], top[1])) + down * (length * t)
        ring = []
        for k in range(28):
            q = math.tau * k / 28
            cc, ss = math.cos(q), math.sin(q)
            f = d * math.copysign(abs(ss) ** (2 / power), ss)
            if fingers and ss > 0.3:
                f += 0.0016 * math.cos(math.tau * (t * fingers * 0.86 - 0.04)) * min((ss - 0.3) * 2, 1) * (1 if 0.06 < t < 0.94 else 0)
            ring.append(tuple(Vector((w * math.copysign(abs(cc) ** (2 / power), cc), 0, 0)) + c + ahead * f))
        rings.append(ring)
    return bevel(loft(rings), 0.0007, 2, 50)


def trigger_guard(y_back, y_front, z_top, drop=0.040, width=0.011, thick=0.0022, square=False):
    """The bow under the trigger, from the grip to the magazine."""
    low = z_top - drop
    if square:
        path = [(0, y_back, z_top), (0, y_back, low + 0.006), (0, y_back + 0.005, low), (0, y_front - 0.005, low), (0, y_front, low + 0.006), (0, y_front, z_top)]
        return bevel(sweep(path, flat_section(width, thick)), 0.0005, 2)
    path = [(0, y_back, z_top), (0, y_back - 0.002, z_top - drop * 0.45), (0, y_back + 0.004, low + 0.004), (0, y_back + 0.018, low), (0, y_front - 0.014, low), (0, y_front - 0.002, low + 0.006), (0, y_front, z_top - drop * 0.4), (0, y_front, z_top)]
    return bevel(sweep(smooth_path(path, 5), flat_section(width, thick)), 0.0005, 2)


def trigger(y=0.0, top=0.016, bottom=-0.017, half=0.0032):
    """A curved trigger whose face is at y = 0 where the finger rests."""
    back = smooth_path([(y - 0.0045, top), (y - 0.0050, top * 0.3), (y - 0.0012, bottom * 0.5), (y + 0.0060, bottom)], 5)
    face = smooth_path([(y + 0.0085, bottom + 0.001), (y + 0.0030, bottom * 0.42), (y + 0.0010, top * 0.3), (y + 0.0040, top)], 5)
    return bevel(prism(back + face, half), 0.0010, 2)


def magazine(y, z_top, length, depth=0.030, half=0.0118, curve=0.0, lean=0.0, ribs=((-0.66, -0.36), (-0.10, 0.18), (0.44, 0.70)), base=0.0055, flare=0.0012, steps=20):
    """A box magazine: (body, base plate). y is the middle of its top. depth is half its front-to-back size.
    curve is the bend radius in metres (0 is straight, 0.33 an AK's); lean tips the whole thing forward, in degrees.
    ribs are the hollows pressed along its sides, as (from, to) with -1 the back edge and 1 the front."""
    cross = [(-1.0, 0.55), (-0.94, 0.90), (-0.82, 1.0)]
    for a, b in ribs:
        cross += [(a, 1.0), (a + 0.04, 0.87), (b - 0.04, 0.87), (b, 1.0)]
    cross += [(0.84, 1.0), (0.96, 0.84), (1.0, 0.5)]
    tip = math.radians(lean)
    def cross_cut(t, grow=0.0):
        a = tip + (t / curve if curve else 0.0)
        if curve:
            cy = y + curve * (math.cos(tip) - math.cos(a))
            cz = z_top - curve * (math.sin(a) - math.sin(tip))
        else:
            cy, cz = y + math.sin(tip) * t, z_top - math.cos(tip) * t
        fy, fz = math.cos(a), math.sin(a)
        d, w = depth + grow, half + grow
        return [(w * x, cy + fy * d * f, cz + fz * d * f) for f, x in cross] + [(-w * x, cy + fy * d * f, cz + fz * d * f) for f, x in reversed(cross)]
    body = bevel(loft([cross_cut(t) for t in np.linspace(0, length, steps if curve else 2)]), 0.0006, 2, 25)
    plate = bevel(loft([cross_cut(length - 0.001, flare), cross_cut(length + base, flare)]), 0.0008, 2, 25)
    return body, plate


def magazine_end(y, z_top, length, curve=0.0, lean=0.0, t=None):
    """Where a point t metres down the same magazine is, as (y, z). For load_point."""
    t = length * 0.62 if t is None else t
    tip = math.radians(lean)
    a = tip + (t / curve if curve else 0.0)
    if curve:
        return y + curve * (math.cos(tip) - math.cos(a)), z_top - curve * (math.sin(a) - math.sin(tip))
    return y + math.sin(tip) * t, z_top - math.cos(tip) * t


def sling_loop(at, wide=0.026, tall=0.012, wire=0.0013, side=False):
    """A wire loop for a sling, hanging under "at" (or standing off the left side)."""
    x, y, z = at
    if side:
        path = [(x, y, z + wide / 2), (x - tall * 0.8, y, z + wide / 2 - 0.002), (x - tall, y, z), (x - tall * 0.8, y, z - wide / 2 + 0.002), (x, y, z - wide / 2)]
        return sweep(smooth_path(path, 5), round_section(wire), up=(0, 1, 0))
    path = [(x - wide / 2, y, z), (x - wide / 2, y, z - tall * 0.7), (x - wide / 2 + 0.003, y, z - tall), (x + wide / 2 - 0.003, y, z - tall), (x + wide / 2, y, z - tall * 0.7), (x + wide / 2, y, z)]
    return sweep(smooth_path(path, 4), round_section(wire), up=(0, 1, 0))


# ---------------------------------------------------------------- rounds

ROUNDS = {
    # case length, base radius, neck radius, bullet length, bullet radius, bullet surface
    "5.56": (0.0447, 0.0048, 0.0032, 0.0125, 0.0028, "copper"),
    "5.45": (0.0398, 0.0050, 0.0031, 0.0170, 0.0028, "copper"),
    "7.62x39": (0.0387, 0.0056, 0.0043, 0.0170, 0.0039, "copper"),
    "7.62x51": (0.0512, 0.0060, 0.0043, 0.0190, 0.0039, "copper"),
    "7.62x54": (0.0537, 0.0062, 0.0043, 0.0200, 0.0039, "copper"),
    ".30-06": (0.0633, 0.0060, 0.0043, 0.0210, 0.0039, "copper"),
    ".50": (0.0990, 0.0102, 0.0071, 0.0390, 0.0065, "copper"),
    "9mm": (0.0192, 0.0050, 0.0048, 0.0105, 0.0045, "copper"),
    "9x18": (0.0181, 0.0050, 0.0049, 0.0070, 0.0046, "copper"),
    ".32": (0.0173, 0.0043, 0.0042, 0.0080, 0.0039, "copper"),
    ".45": (0.0228, 0.0060, 0.0060, 0.0095, 0.0057, "copper"),
    ".357": (0.0328, 0.0048, 0.0048, 0.0085, 0.0045, "copper"),
}


def cartridge(g, part, at, kind="5.56"):
    """One round lying nose forward, its base at "at"."""
    x, y, z = at
    case, base, neck, nose, tip, surface = ROUNDS[kind]
    straight = neck > base * 0.93
    profile = [(0, base * 0.94), (0.0007, base), (0.0013, base), (0.0018, base * 0.84), (0.0030, base * 0.84), (0.0035, base)]
    profile += [(case, neck)] if straight else [(case * 0.74, base * 0.93), (case * 0.84, neck), (case, neck)]
    g.add(part, "brass", lathe((x, y, z), (x, y + 1, z), profile, 18))
    g.add(part, surface, lathe((x, y + case - 0.001, z), (x, y + 1, z), [(0, tip * 0.97), (nose * 0.30, tip * 0.95), (nose * 0.66, tip * 0.68), (nose * 0.92, tip * 0.26), (nose + 0.001, tip * 0.05)], 16))


def shell(g, part, at, surface="red_paint", length=0.0650):
    """A 12-gauge shotgun shell lying nose forward."""
    x, y, z = at
    g.add(part, "brass", lathe((x, y, z), (x, y + 1, z), [(0, 0.0108), (0.0010, 0.0112), (0.0018, 0.0112), (0.0022, 0.0102), (0.0165, 0.0102)], 20))
    g.add(part, surface, lathe((x, y + 0.016, z), (x, y + 1, z), [(0, 0.0101), (length - 0.018, 0.0101), (length - 0.0165, 0.0092), (length - 0.0175, 0.0050), (length - 0.0180, 0.0)], 20))


def belt(g, part, path, kind="7.62x51", pitch=0.0142):
    """Linked rounds hanging along a path of (x, y, z) points, noses forward."""
    pts = [Vector(p) for p in smooth_path(path, 14)]
    along = [0.0]
    for a, b in zip(pts, pts[1:]):
        along.append(along[-1] + (b - a).length)
    s = pitch / 2
    while s < along[-1]:
        i = next(k for k in range(1, len(along)) if along[k] >= s)
        p = pts[i - 1].lerp(pts[i], (s - along[i - 1]) / max(along[i] - along[i - 1], 1e-9))
        cartridge(g, part, tuple(p), kind)
        g.add(part, "steel", rod(p + Vector((0, 0.012, 0)), p + Vector((0, 0.020, 0)), ROUNDS[kind][1] + 0.0007, n=12), rod(p + Vector((0, 0.030, 0)), p + Vector((0, 0.036, 0)), ROUNDS[kind][1] + 0.0006, n=12))
        s += pitch

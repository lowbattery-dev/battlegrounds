"""What the handguns share: a gun that bakes its hidden magazine properly, slides, grips, hammers and magazines.

Gun space as in kit.py: x right, y towards the muzzle, z up. The player sees the left side (-x) and the back.
"""
from parts import *


class Pistol(Gun):
    """Parts that sit inside other parts are moved clear while the textures bake, or they would come out black."""
    ASIDE = {"magazine": (-0.35, 0, 0), "round": (0.35, 0, 0)}

    def _unwrap(self, whole):
        super()._unwrap(whole)
        self._aside(whole, 1)

    def _export(self, whole, about):
        self._aside(whole, -1)
        super()._export(whole, about)

    def _aside(self, whole, way):
        layer = whole.data.attributes["part"].data
        owner = np.empty(len(whole.data.vertices), np.int32)
        layer.foreach_get("value", owner)
        for part, by in self.ASIDE.items():
            if part not in self.names:
                continue
            step = Vector(by) * way
            for i in np.nonzero(owner == self.names.index(part))[0]:
                whole.data.vertices[int(i)].co += step
        whole.data.update()


# ---------------------------------------------------------------- slides and frames

def section(y, half, low, high, round_up, power=2.3, n=12):
    """A cross-cut of a slide: flat floor and sides, a rounded top "round_up" metres tall."""
    ring = [(-half, y, low), (half, y, low)]
    for i in range(n + 1):
        a = math.pi * i / n
        c, s = math.cos(a), math.sin(a)
        ring.append((half * math.copysign(abs(c) ** (2 / power), c), y, high - round_up + round_up * abs(s) ** (2 / power)))
    return ring


def along(sections):
    """A skin over slide cross-cuts: rows of (y, half, low, high, round_up)."""
    return loft([section(*row) for row in sections])


def level(z, front, back, half, power=3.2, n=28):
    """A flat cross-cut of a grip at height z, from y = back to y = front."""
    middle, deep = (front + back) / 2, (front - back) / 2
    ring = []
    for i in range(n):
        a = math.tau * i / n
        c, s = math.cos(a), math.sin(a)
        ring.append((half * math.copysign(abs(c) ** (2 / power), c), middle + deep * math.copysign(abs(s) ** (2 / power), s), z))
    return ring


def upright(rows, power=3.2):
    """A skin over grip cross-cuts: rows of (z, front y, back y, half width)."""
    return loft([level(z, f, b, h, power) for z, f, b, h in rows])


def flank(outline, side, inner, outer):
    """A plate lying on one side of the gun: a (y, z) outline from x = inner out to x = outer."""
    return prism(outline, (outer - inner) / 2, side * (outer + inner) / 2)


# ---------------------------------------------------------------- small things

def stud(at, side, r, head=0.0012, n=14):
    """A round button or pin head standing on the side of the gun."""
    x, y, z = at
    return lathe((x - side * 0.001, y, z), (x + side * 0.01, y, z), [(0, r), (0.001 + head * 0.6, r), (0.001 + head, r * 0.82), (0.001 + head, 0)], n)


def hoop(at, r, wire, axis="x", n=28, part_round=8):
    """A closed ring of wire round an axis: lanyard and pin rings."""
    cx, cy, cz = at
    points = []
    for i in range(n + 1):
        c, s = math.cos(math.tau * i / n) * r, math.sin(math.tau * i / n) * r
        points.append({"x": (cx, cy + c, cz + s), "y": (cx + c, cy, cz + s), "z": (cx + c, cy + s, cz)}[axis])
    up = {"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[axis]
    return sweep(points, round_section(wire, part_round), up=up, closed_ends=False)


def grooves(obj, ys, z, half, height, width=0.0011, depth=0.0007, lean=0.0):
    """Slide serrations: a groove on both sides at each y."""
    return cut(obj, *[box((s * half, y, z), (depth * 2, width, height), (lean, 0, 0)) for y in ys for s in (-1, 1)])


def pistol_magazine(g, top, base, half, depth, kind, floor=0.006, lip=0.0016):
    """A box magazine inside a grip, from "top" (y, z) down to "base" (y, z), with its plate and the top round."""
    (ty, tz), (by, bz) = top, base
    d = Vector((0, by - ty, bz - tz))
    d.normalize()
    ahead = Vector((0, -d.z, d.y))
    def cut_at(y, z, deep, wide, n=20):
        ring = []
        for i in range(n):
            a = math.tau * i / n
            c, s = math.cos(a), math.sin(a)
            p = Vector((0, y, z)) + ahead * (deep * math.copysign(abs(s) ** 0.45, s))
            ring.append((wide * math.copysign(abs(c) ** 0.45, c), p.y, p.z))
        return ring
    body = loft([cut_at(ty, tz, depth, half), cut_at(by, bz, depth, half)])
    # Witness holes down the left side.
    length = math.hypot(by - ty, bz - tz)
    holes_at = []
    for i in range(3):
        c = Vector((0, ty, tz)) + d * (length * (0.38 + 0.17 * i))
        holes_at.append(rod((-half - 0.002, c.y, c.z), (-half + 0.0012, c.y, c.z), 0.0022, n=14))
    cut(body, *holes_at)
    g.add("magazine", "steel", bevel(body, 0.0006, 2))
    for i in range(3):
        c = Vector((0, ty, tz)) + d * (length * (0.38 + 0.17 * i))
        g.add("magazine", "brass", rod((-half + 0.0014, c.y, c.z), (-half + 0.0022, c.y, c.z), 0.0022, n=14))
    end = Vector((0, by, bz))
    a, b = end - d * 0.001, end + d * floor
    plate = loft([cut_at(a.y, a.z, depth + lip, half + lip), cut_at(b.y, b.z, depth + lip * 0.4, half + lip * 0.4)])
    g.add("magazine", "steel", bevel(plate, 0.0008, 2))
    cartridge(g, "magazine", (0, ty - ROUNDS[kind][0] * 0.62, tz + 0.001), kind)
    cartridge(g, "round", (0, 0, 0), kind)


# ---------------------------------------------------------------- markings and pictures

def mark(words, at, height, side=-1):
    """Flat letters on the side of the gun (the kit's solid ones cost four times the triangles)."""
    return text(words, at, height, (side, 0, 0), (0, side, 0), 0.0)


class _Framed:
    """A box round the gun, taller than it is, so the grip of a short gun is not cut off in the pictures."""
    def __init__(self, obj):
        corners = [Vector(c) for c in obj.bound_box]
        low = Vector([min(c[i] for c in corners) for i in range(3)])
        high = Vector([max(c[i] for c in corners) for i in range(3)])
        middle, half = (low + high) / 2, (high - low) / 2 * 1.3
        self.bound_box = [tuple(middle + Vector((x * half.x, y * half.y, z * half.z))) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]


import kit as _kit
if not hasattr(_kit, "_plain_render"):
    _kit._plain_render = _kit.render
    _kit.render = lambda name, obj, quick=False: _kit._plain_render(name, _Framed(obj), quick)


# ---------------------------------------------------------------- surfaces of our own, built on the kit's
# The kit's steel wears bright on every edge within 2 mm, which turns rows of serrations and checkering white.
def surface(name, like, **changes):
    _kit.SURFACES[name] = dict(_kit.SURFACES[like], **changes)


surface("park", "steel", base=(0.100, 0.105, 0.104), rough=(0.40, 0.62), metal=0.85, wear=0.55, worn=(0.40, 0.40, 0.40))
surface("park_checker", "park", pattern="checker", pitch=0.0022, wear=0.2)
surface("part_checker", "steel_grey", pattern="checker", pitch=0.0022, wear=0.25)
surface("grip_wood", "wood_grip", pattern="checker", pitch=0.0024, wear=0.2)

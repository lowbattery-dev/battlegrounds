"""What the marksman's rifles and the grenade launcher of this set share: telescopes, stock cross-cuts, hex bolts."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import parts
from parts import *

_full_bevel = bevel


def bevel(obj, width=0.0006, segments=2, angle=32):
    """A one-step chamfer on the small edges: with weighted normals it reads the same and costs half."""
    return _full_bevel(obj, width, 1 if width <= 0.0012 and segments == 2 else segments, angle)


parts.bevel = bevel               # the shared details are chamfered the same way


def section(y, w, top, bottom, power=3.0, n=32, x=0.0):
    """One cross-cut of a stock or fore-end, given by its top and underside."""
    return oval((x, y, (top + bottom) / 2), w, (top - bottom) / 2, n=n, power=power)


def stock_of(cuts, power=3.0, n=32):
    """A loft from (y, half width, top, underside) rows."""
    return loft([section(y, w, t, b, power, n) for y, w, t, b in cuts])


def turned(x, z, y0, profile, n=36):
    """Turned on an axis along the barrel: profile is (y, radius) pairs."""
    return lathe((x, y0, z), (x, y0 + 1, z), [(y - y0, r) for y, r in profile], n)


def turret(g, centre, way, seat, r, high, marks="", teeth=28):
    """An adjusting drum on a scope: a seat, a fluted cap, its screw and a ring of range figures."""
    c, w = Vector(centre), Vector(way).normalized()
    g.add("body", "paint_black", bevel(rod(c + w * seat * 0.4, c + w * (seat + 0.004), r * 1.12, n=30), 0.0006, 1, 40))
    g.add("body", "paint_black", knob(c + w * (seat + 0.004), c + w * (seat + 0.004 + high), r, teeth, 0.0007))
    g.add("body", "steel_grey", screw(c + w * (seat + 0.0038 + high), way, r * 0.55, 0.0007, "slot"))
    u = w.orthogonal().normalized()
    v = w.cross(u)
    for i in range(int(teeth * 0.5)):
        a = math.tau * i / (teeth * 0.5)
        d = u * math.cos(a) + v * math.sin(a)
        p = c + w * (seat + 0.0022) + d * (r * 1.12)
        g.add("body", "white_paint", rod(p - w * 0.0011, p + w * 0.0011, 0.00022, n=4))
    for i, mark in enumerate(marks):
        a = math.radians(150 + i * 27)
        d = u * math.cos(a) + v * math.sin(a)
        at = c + w * (seat + 0.004 + high * 0.55) + d * (r + 0.00012)
        g.add("body", "white_paint", text(mark, tuple(at), min(high * 0.55, 0.0044), tuple(d), tuple(w.cross(d)), 0.00004))


def lenses(g, z, eye, front, eye_r, front_r, x=0.0, deep=0.010):
    """Glass set back inside both ends of a telescope, with darkness behind it."""
    g.add("body", "glass", turned(x, z, eye, [(eye + 0.0065, 0.0001), (eye + 0.0070, eye_r * 0.5), (eye + 0.0084, eye_r)], 28))
    g.add("body", "glass", turned(x, z, front, [(front - deep, 0.0001), (front - deep - 0.0004, front_r * 0.5), (front - deep - 0.0022, front_r)], 28))
    g.add("body", "dark", rod((x, eye + 0.0095, z), (x, eye + 0.0100, z), eye_r + 0.0001, n=28))
    g.add("body", "dark", rod((x, front - deep - 0.0045, z), (x, front - deep - 0.0050, z), front_r + 0.0001, n=28))


def open_ends(body, z, eye, front, eye_r, front_r, x=0.0, deep=0.016):
    """Hollow both ends of a turned scope body so the glass sits inside a rim."""
    return cut(body, rod((x, eye - 0.01, z), (x, eye + 0.011, z), eye_r, n=36), rod((x, front - deep, z), (x, front + 0.01, z), front_r, n=36))


def ring_mount(g, y, z, base, r, wide=0.016, x=0.0, foot=0.0100, surface="paint_black"):
    """A split scope ring on its foot, with the screws across the split."""
    ring = rod((x, y - wide / 2, z), (x, y + wide / 2, z), r + 0.0038, n=36)
    cut(ring, rod((x, y - 0.03, z), (x, y + 0.03, z), r - 0.0003, n=36))
    g.add("body", surface, bevel(ring, 0.0008, 2, 40))
    g.add("body", surface, bevel(prism([(y - wide / 2 - 0.002, base), (y + wide / 2 + 0.002, base), (y + wide / 2 - 0.001, z - r - 0.001), (y - wide / 2 + 0.001, z - r - 0.001)], foot, x), 0.0012, 2))
    g.add("body", "dark", box((x, y, z + r + 0.0022), (r * 0.9, wide + 0.0004, 0.00045)))
    for s in (-1, 1):
        g.add("body", surface, bevel(box((x + s * (r + 0.0042), y, z), (0.0062, wide, 0.0100)), 0.0009, 2))
        g.add("body", "steel_grey", screw((x + s * (r + 0.0042), y, z + 0.0049), (0, 0, 1), 0.0024, 0.0012, "hex"))
        g.add("body", "steel_grey", screw((x + s * (foot - 0.0002), y, base + 0.006), (s, 0, 0), 0.0030, 0.0010, "hex"))


def wire_loop(g, path, r=0.0013):
    g.add("body", "steel_grey", sweep(smooth_path(path, 5), round_section(r), up=(0, 1, 0)))

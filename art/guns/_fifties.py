"""What the two long-range fifties share: the large telescope on two rings, the folded bipod and the rear monopod."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import parts
from _snipers import *

parts.ROUNDS[".408"] = (0.0770, 0.0080, 0.0061, 0.0390, 0.0052, "copper")


def fluted(barrel, z, r, y0, y1, count=6, groove=0.0042, deep=0.0024, turn_by=0.0):
    """Cut long round-ended flutes into a barrel of radius r."""
    cutters = []
    for i in range(count):
        a = math.tau * (i + turn_by) / count
        d = r + groove - deep
        x, h = math.cos(a) * d, z + math.sin(a) * d
        cutters.append(lathe((x, y0, h), (x, y1, h), [(0, 0.0006), (groove, groove), (y1 - y0 - groove, groove), (y1 - y0, 0.0006)], 8))
    return cut(barrel, *cutters)


def big_scope(g, z, eye, length, rings, base, eye_r=0.0245, tube=0.0170, front=0.0330, marks="58"):
    """A 34 mm tube with a long sun shade: eye end at y = eye, rings at the given y, their feet on base."""
    end = eye + length
    at = lambda t: eye + length * t
    body = turned(0, z, eye, [(eye, eye_r - 0.0022), (eye + 0.001, eye_r), (at(0.16), eye_r), (at(0.21), eye_r - 0.0035), (at(0.27), tube),
                              (at(0.64), tube), (at(0.76), front - 0.0022), (at(0.775), front), (at(0.845), front), (at(0.850), front - 0.0018),
                              (end - 0.001, front - 0.0018), (end, front - 0.0028)], 24)
    open_ends(body, z, eye, end, eye_r - 0.0038, front - 0.0048, deep=0.075)
    g.add("body", "paint_black", bevel(body, 0.0006, 1, 40))
    lenses(g, z, eye, end, eye_r - 0.0038, front - 0.0048, deep=0.062)
    g.add("body", "rubber", bevel(pipe((0, eye + 0.005, z), (0, eye - 0.008, z), eye_r + 0.0012, eye_r - 0.0040, depth=0.012), 0.0010, 1))
    # Power ring with its finger rib, and the thread where the shade screws on.
    g.add("body", "rubber_ribs", turned(0, z, at(0.165), [(at(0.165), eye_r), (at(0.172), eye_r + 0.0020), (at(0.225), eye_r + 0.0012), (at(0.232), tube + 0.002)], 28))
    g.add("body", "steel_grey", bevel(box((0, at(0.195), z + eye_r + 0.0035), (0.0050, 0.016, 0.0050)), 0.0014, 1))
    g.add("body", "steel_grey", turned(0, z, at(0.838), [(at(0.838), front), (at(0.841), front + 0.0007), (at(0.853), front + 0.0007), (at(0.856), front - 0.0018)], 28))
    middle = (rings[0] + rings[1]) / 2
    g.add("body", "paint_black", bevel(box((0, middle, z), (tube * 2 + 0.004, 0.042, tube * 2 + 0.004)), 0.0075, 3))
    turret(g, (0, middle, z), (0, 0, 1), tube - 0.0004, 0.0160, 0.0190, marks, 16)
    turret(g, (0, middle, z), (1, 0, 0), tube - 0.0004, 0.0140, 0.0150, "", 12)
    turret(g, (0, middle, z), (-1, 0, 0), tube - 0.0004, 0.0130, 0.0100, "", 10)
    for y in rings:
        light_ring(g, y, z, base, tube)


def folded_bipod(g, y, z, top, half=0.030, length=0.27):
    """A bipod folded forward: the yoke at (y, z) hanging from top, two telescoping legs with knurled locks and feet."""
    g.add("body", "paint_black", bevel(box((0, y, (z + top) / 2), (0.030, 0.040, top - z + 0.006)), 0.0040, 1))
    g.add("body", "paint_black", bevel(box((0, y, z), (half * 2 - 0.004, 0.034, 0.022)), 0.0050, 2))
    g.add("body", "steel_grey", rod((-half - 0.008, y + 0.006, z), (half + 0.008, y + 0.006, z), 0.0055, n=14))
    for s in (-1, 1):
        x = s * half
        g.add("body", "paint_black", bevel(box((x, y + 0.012, z), (0.0140, 0.036, 0.0220)), 0.0034, 1))
        g.add("body", "steel_grey", screw((x + s * 0.0068, y + 0.006, z), (s, 0, 0), 0.0054, 0.0014, "plain"))
        a, b, c = y + 0.024, y + 0.024 + length * 0.62, y + length
        g.add("body", "paint_black", rod((x, a, z), (x, b, z), 0.0088, n=16))
        g.add("body", "steel", rod((x, b - 0.002, z), (x, c, z), 0.0060, n=14))
        g.add("body", "steel_grey", knob((x, b - 0.012, z), (x, b + 0.004, z), 0.0104, 14))
        g.add("body", "rubber_ribs", bevel(rod((x, c - 0.002, z), (x, c + 0.030, z), 0.0100, n=14), 0.0024, 1))
    g.add("body", "steel", rod((-half + 0.006, y + 0.034, z - 0.006), (half - 0.006, y + 0.034, z - 0.006), 0.0042, n=10))


def monopod(g, y, top, foot):
    """The third leg under the butt: a threaded post, its locking wheel and a round foot."""
    g.add("body", "paint_black", bevel(rod((0, y, top + 0.004), (0, y, top - 0.022), 0.0115, n=20), 0.0016, 1))
    g.add("body", "steel_grey", knob((0, y, top - 0.022), (0, y, top - 0.034), 0.0170, 20, 0.0011))
    g.add("body", "steel", rod((0, y, top - 0.033), (0, y, foot + 0.006), 0.0068, n=14))
    for i in range(int((top - 0.040 - foot - 0.008) / 0.014)):
        h = top - 0.042 - i * 0.014
        g.add("body", "steel", rod((0, y, h), (0, y, h - 0.0038), 0.0079, n=10))
    g.add("body", "rubber", bevel(rod((0, y, foot + 0.008), (0, y, foot), 0.0125, 0.0145, n=18), 0.0018, 1))


def light_ring(g, y, z, base, r, wide=0.022, foot=0.0115):
    """The split ring of _snipers.ring_mount with a third fewer triangles: fewer sides, one screw a side."""
    ring = rod((0, y - wide / 2, z), (0, y + wide / 2, z), r + 0.0038, n=24)
    cut(ring, rod((0, y - 0.03, z), (0, y + 0.03, z), r - 0.0003, n=24))
    g.add("body", "paint_black", bevel(ring, 0.0008, 1, 40))
    g.add("body", "paint_black", bevel(prism([(y - wide / 2 - 0.002, base), (y + wide / 2 + 0.002, base), (y + wide / 2 - 0.001, z - r - 0.001),
                                              (y - wide / 2 + 0.001, z - r - 0.001)], foot), 0.0012, 1))
    g.add("body", "dark", box((0, y, z + r + 0.0034), (r * 0.9, wide + 0.0004, 0.0008)))
    for s in (-1, 1):
        g.add("body", "paint_black", bevel(box((s * (r + 0.0042), y, z), (0.0062, wide, 0.0100)), 0.0009, 1))
        g.add("body", "steel_grey", screw((s * (r + 0.0042), y, z + 0.0049), (0, 0, 1), 0.0024, 0.0012, "plain"))
    g.add("body", "steel_grey", screw((-foot + 0.0002, y, base + 0.006), (-1, 0, 0), 0.0036, 0.0012, "plain"))

"""Shapes the SCAR-H and the ACR share: light accessory rails, folding sights and pressed-in details."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

TOOTH = 0.0100


def soft(obj, width=0.0007, segments=1, angle=32):
    """A one-face bevel: it catches the light like two and costs half."""
    return bevel(obj, width, segments, angle)


def toothed(y0, y1, z, angle=0.0, about=(0, 0, 0), teeth=True):
    """A toothed rail standing on z. angle turns it about the line "about" runs along (90 right, -90 left, 180 under)."""
    low, top = 0.0078, 0.0106

    def section(y, inset=0.0):
        pts = [(-low, 0.0016), (low, 0.0016), (top - inset, 0.0050), (top - inset, 0.0062), (0.0078 - inset, 0.0088 - inset),
               (-0.0078 + inset, 0.0088 - inset), (-top + inset, 0.0062), (-top + inset, 0.0050)]
        return [(x, y, z + h) for x, h in pts]

    out = [soft(prism([(y0, z - 0.0008), (y1, z - 0.0008), (y1, z + 0.0046), (y0, z + 0.0046)], low), 0.0006)]
    count = int((y1 - y0 + 0.0046) / TOOTH) if teeth else 0
    first = (y0 + y1) / 2 - (count * TOOTH - 0.0046) / 2
    for i in range(count):
        a = first + i * TOOTH
        out.append(loft([section(a, 0.0007), section(a + 0.0007), section(a + 0.0047), section(a + 0.0054, 0.0007)]))
    if angle:
        for o in out:
            turn(o, angle, "Y", about)
    return out


def rear_sight(g, y, rail, sight, surface="steel", hole=0.0044, spread=0.0102, high=0.0055):
    """A folding rear sight, standing: a clamp on the rail, a hinge, two thick wings and a peep with its drum."""
    base = prism([(y - 0.022, rail - 0.0035), (y + 0.022, rail - 0.0035), (y + 0.022, rail + 0.0040), (y + 0.012, rail + 0.0085), (y - 0.018, rail + 0.0085), (y - 0.022, rail + 0.0060)], 0.0132)
    cut(base, box((0, y, rail - 0.006), (0.0216, 0.06, 0.010)))
    g.add("body", surface, soft(base, 0.001))
    g.add("body", "steel_grey", soft(knob((-0.0130, y - 0.006, rail + 0.0012), (-0.0205, y - 0.006, rail + 0.0012), 0.0064, 10, 0.0008), 0.0005))
    g.add("body", "steel_grey", screw((-0.0204, y - 0.006, rail + 0.0012), (-1, 0, 0), 0.0028, 0.0006, "hex"))
    g.add("body", "steel_grey", rod((-0.0140, y + 0.010, rail + 0.0072), (0.0140, y + 0.010, rail + 0.0072), 0.0026, n=12))
    for s in (-1, 1):
        wing = prism([(y - 0.008, rail + 0.008), (y + 0.012, rail + 0.008), (y + 0.006, sight + high - 0.0095), (y + 0.001, sight + high), (y - 0.006, sight + high), (y - 0.009, sight + high - 0.0095)], 0.0015, s * spread)
        g.add("body", surface, soft(wing, 0.0009))
    g.add("body", surface, soft(box((0, y + 0.002, rail + 0.0105), (0.019, 0.015, 0.006)), 0.001))
    g.add("body", "steel_grey", *peep(y, sight, hole, hole + 0.0026, 0.0030, base=rail + 0.012))
    g.add("body", "steel_grey", soft(knob((0.0117, y, sight - 0.016), (0.0185, y, sight - 0.016), 0.0058, 10, 0.0008), 0.0005))
    g.add("body", "white_paint", text("200", (-0.01325, y + 0.008, rail + 0.0022), 0.0034, (-1, 0, 0), (0, -1, 0), 0.00006))


def front_sight(g, y, base, sight, surface="steel", post=0.0014):
    """A folding front sight, standing on base (the top of a rail or gas block): post between two curled ears."""
    foot = prism([(y - 0.018, base - 0.0035), (y + 0.016, base - 0.0035), (y + 0.012, base + 0.006), (y - 0.012, base + 0.006)], 0.0118)
    g.add("body", surface, soft(foot, 0.001))
    g.add("body", "steel_grey", rod((-0.0128, y + 0.004, base + 0.0022), (0.0128, y + 0.004, base + 0.0022), 0.0024, n=12))
    for s in (-1, 1):
        wing = sweep(smooth_path([(s * 0.0062, y, base + 0.005), (s * 0.0092, y, base + 0.015), (s * 0.0096, y, sight - 0.001), (s * 0.0068, y, sight + 0.0068)], 5), flat_section(0.0100, 0.0024), up=(0, 1, 0))
        g.add("body", surface, soft(wing, 0.0007))
    g.add("body", surface, soft(box((0, y, base + 0.0075), (0.0150, 0.0100, 0.0055)), 0.001))
    g.add("body", "steel_grey", rod((0, y, base + 0.009), (0, y, base + 0.014), 0.0032, n=12), rod((0, y, base + 0.014), (0, y, sight), post, post * 0.8, n=12))


def socket(at, way, r=0.0062):
    """A quick-release sling socket: a raised ring with a dark hole. Returns (ring, hole)."""
    a, f = Vector(at), Vector(way)
    ring = lathe(a - f * 0.001, a + f, [(0, r), (0.0022, r), (0.0028, r * 0.86), (0.0028, r * 0.58), (0.0012, r * 0.58)], 14)
    return ring, rod(a + f * 0.0001, a + f * 0.0004, r * 0.58, n=14)

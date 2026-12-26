"""Shared by the wartime rifles: stock cross-cuts, bands, butt plates, sling fittings and small fixings."""
from parts import *


def cross(y, w, top, bottom, power=2.8, n=32):
    """One cross-cut of a wooden stock: half width, top and bottom heights."""
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=n, power=power)


def stock_loft(sections):
    """A stock from (y, half width, top, bottom, power) rows, butt first."""
    return loft([cross(*s) for s in sections])


def band(y0, y1, w, top, bottom, power=2.8, width=0.0007):
    """A steel band or ferrule round the wood."""
    return bevel(loft([cross(y0, w, top, bottom, power), cross(y1, w, top, bottom, power)]), width, 2)


def butt_plate(g, y, w, top, bottom, power=2.6, trap=True):
    """A steel plate on the end of the butt, with its two screws and a trap door."""
    plate = loft([cross(y + 0.0004, w, top, bottom, power), cross(y - 0.0038, w, top, bottom, power), cross(y - 0.0056, w - 0.0018, top - 0.0022, bottom + 0.0022, power)])
    g.add("body", "steel", bevel(plate, 0.0007, 2))
    height = top - bottom
    g.add("body", "steel_grey", screw((0, y - 0.0055, top - height * 0.10), (0, -1, 0), 0.0045), screw((0, y - 0.0055, bottom + height * 0.12), (0, -1, 0), 0.0045))
    if trap:
        middle = bottom + height * 0.55
        g.add("body", "steel_grey", bevel(box((0, y - 0.0058, middle), (w * 1.15, 0.0014, height * 0.36)), 0.0006, 1))
        g.add("body", "steel_grey", rod((-w * 0.5, y - 0.0062, middle + height * 0.19), (w * 0.5, y - 0.0062, middle + height * 0.19), 0.0021, n=10))


def swivel(g, y, z, wide=0.014, drop=0.018, plate=True):
    """A sling swivel hanging under the stock: base plate, two screws and the wire loop."""
    if plate:
        g.add("body", "steel_grey", bevel(box((0, y, z - 0.0005), (0.0105, 0.0300, 0.0030)), 0.0008, 2))
        for d in (-0.0108, 0.0108):
            g.add("body", "steel_grey", screw((0, y + d, z - 0.0018), (0, 0, -1), 0.0027))
    path = [(-wide, y, z - 0.003), (-wide - 0.001, y, z - drop * 0.75), (-wide + 0.004, y, z - drop), (wide - 0.004, y, z - drop), (wide + 0.001, y, z - drop * 0.75), (wide, y, z - 0.003)]
    g.add("body", "steel_grey", sweep(smooth_path(path, 3), round_section(0.0016, 6), up=(0, 1, 0)))
    g.add("body", "steel_grey", rod((-wide - 0.001, y, z - 0.0040), (wide + 0.001, y, z - 0.0040), 0.0019, n=10))


def both_pins(g, y, z, half, r=0.0024, head=0.0007, part="body", surface="steel_grey"):
    g.add(part, surface, *pins([(y, z)], half, r, head))

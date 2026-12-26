"""What the AK family shares (RPK, Galil): receiver, top cover, trigger group, curved magazine, bolt carrier, wire loops."""
import math
from parts import *

# The receiver runs from y -0.104 to 0.162; the magazine well is centred at WELL.
WELL = 0.093


def receiver(g, half=0.0163, surface="steel", dimple=False):
    """Body of the receiver with magazine well, ejection port and the dark inside."""
    shell = prism([(-0.104, 0.020), (-0.098, 0.014), (0.150, 0.014), (0.162, 0.022), (0.162, 0.060), (-0.104, 0.060)], half)
    cuts = [box((0, WELL, 0.012), (0.0262, 0.074, 0.03)), box((half, 0.052, 0.063), (0.012, 0.115, 0.020))]
    for s in (-1, 1):
        # A milled receiver has a long flat lightening cut; a stamped one a short pressed dimple over the well.
        size = (0.0024, 0.030, 0.011) if dimple else (0.0022, 0.052, 0.013)
        cuts.append(bevel(box((s * (half + 0.0006), 0.094, 0.0345), size), 0.0048 if dimple else 0.004, 3))
    cut(shell, *cuts)
    g.add("body", surface, bevel(shell, 0.0009, 2))
    g.add("body", "dark", box((0, 0.050, 0.047), (0.026, 0.12, 0.018)))


def arch(y, w=0.0154, z0=0.0585, h=0.0285, grow=0.0):
    pts = []
    for i in range(17):
        a = math.pi * i / 16
        pts.append(((w + grow) * math.copysign(abs(math.cos(a)) ** 0.62, math.cos(a)), y, z0 + (h + grow) * abs(math.sin(a)) ** 0.72))
    return pts


def port_cut():
    return box((0.017, 0.045, 0.0665), (0.012, 0.094, 0.0115))


def top_cover(g, ribs, surface="steel", h=0.0285):
    """The pressed dust cover with raised ribs at the y positions given."""
    cover = loft([arch(-0.101, 0.0135, h=h - 0.0085), arch(-0.0985, h=h), arch(0.0885, h=h), arch(0.0905, 0.0146, h=h - 0.0015)])
    cut(cover, port_cut())
    g.add("body", surface, bevel(cover, 0.0005, 2))
    for y in ribs:
        rib = loft([arch(y - 0.0034, h=h, grow=-0.0002), arch(y - 0.0016, h=h, grow=0.0006), arch(y + 0.0016, h=h, grow=0.0006), arch(y + 0.0034, h=h, grow=-0.0002)])
        if y > -0.01:
            cut(rib, port_cut())
        g.add("body", surface, rib)


def selector(g, half):
    """The long safety lever on the right with its pivot and finger tab."""
    lever = prism([(-0.068, 0.030), (-0.056, 0.029), (-0.040, 0.038), (0.030, 0.0505), (0.062, 0.0535), (0.066, 0.0565), (0.062, 0.0590), (0.020, 0.0580), (-0.048, 0.0490), (-0.066, 0.0420)], 0.0008, half + 0.0012)
    g.add("body", "steel", bevel(lever, 0.0004, 2))
    g.add("body", "steel_grey", rod((half - 0.0002, -0.057, 0.038), (half + 0.0034, -0.057, 0.038), 0.0062, n=20))
    g.add("body", "steel", bevel(box((half + 0.0038, 0.058, 0.0566), (0.005, 0.0055, 0.0030)), 0.0008, 2))


def rivets(g, spots, half):
    """spots are (y, z, radius); the same head shows on both sides."""
    for y, z, r in spots:
        for s in (-1, 1):
            g.add("body", "steel_grey", lathe((s * (half - 0.0004), y, z), (s * (half + 0.004), y, z), [(0, r), (0.0007, r), (0.0012, r * 0.72), (0.0014, 0)], 12))


def trigger_group(g):
    strip = [(-0.0070, -0.0011), (0.0070, -0.0011), (0.0070, 0.0011), (-0.0070, 0.0011)]
    bow = sweep([(0, y, z) for y, z in smooth_path([(-0.0160, 0.0150), (-0.0175, 0.0020), (-0.0190, -0.0150), (-0.0130, -0.0235), (0.0050, -0.0250), (0.0290, -0.0250), (0.0390, -0.0220), (0.0420, -0.0100), (0.0425, 0.0150)], 5)], strip)
    g.add("body", "steel", bevel(bow, 0.0005, 2))
    catch = prism([(0.0445, 0.016), (0.0520, 0.016), (0.0535, -0.002), (0.0520, -0.0185), (0.0465, -0.0230), (0.0440, -0.0190), (0.0475, -0.0050)], 0.0052)
    g.add("body", "steel_grey", bevel(catch, 0.0009, 2))
    shoe = prism(smooth_path([(-0.0040, 0.016), (-0.0045, 0.004), (-0.0010, -0.008), (0.0060, -0.0165)], 5) + smooth_path([(0.0085, -0.0155), (0.0032, -0.007), (0.0012, 0.004), (0.0040, 0.016)], 5), 0.0032)
    g.add("trigger", "steel_grey", bevel(shoe, 0.0010, 2))


def pistol_grip(g, surface, lean=20, slices=None):
    """The AK grip: slices are (metres down the axis, half width, half depth)."""
    lean = math.radians(lean)

    def slice_at(t, w, d, power=2.6):
        cy, cz = -0.036 - math.sin(lean) * t, 0.013 - math.cos(lean) * t
        ring = []
        for i in range(28):
            a = math.tau * i / 28
            c, s = math.cos(a), math.sin(a)
            x = w * math.copysign(abs(c) ** (2 / power), c)
            f = d * math.copysign(abs(s) ** (2 / power), s)
            ring.append((x, cy + f * math.cos(lean), cz - f * math.sin(lean)))
        return ring
    slices = slices or [(-0.002, 0.0148, 0.0250), (0.010, 0.0150, 0.0235), (0.030, 0.0156, 0.0205), (0.055, 0.0160, 0.0200), (0.080, 0.0158, 0.0212), (0.098, 0.0154, 0.0224), (0.102, 0.0140, 0.0206)]
    g.add("body", surface, bevel(loft([slice_at(*s) for s in slices]), 0.0007, 2, 45))
    bottom = slices[-1][0]
    at = (0, -0.036 - math.sin(lean) * bottom, 0.013 - math.cos(lean) * bottom)
    g.add("body", "steel_grey", screw(at, (0, -math.sin(lean), -math.cos(lean)), 0.0048, 0.0014))


def curved_magazine(g, length, radius=0.330, depth=0.0335, half=0.0126, kind="7.62x39", surface="steel", start=-4, steps=22):
    """A curved steel magazine with stamped ribs. Returns a function giving (y, z) a distance down its middle."""
    begin = math.radians(start)

    def middle(t):
        a = begin + t / radius
        return WELL + 0.0005 + radius * (1 - math.cos(a)) - radius * (1 - math.cos(begin)) + 0.01 * t, 0.030 - radius * (math.sin(a) - math.sin(begin)), a

    def cross_cut(t, grow=0.0):
        cy, cz, a = middle(t)
        fy, fz = math.cos(a), math.sin(a)
        d, w = depth + grow, half + grow
        cross = [(-1.00, 0.55), (-0.93, 0.90), (-0.80, 1.0), (-0.66, 1.0), (-0.62, 0.86), (-0.36, 0.86), (-0.32, 1.0), (-0.12, 1.0), (-0.08, 0.86), (0.18, 0.86), (0.22, 1.0), (0.42, 1.0), (0.46, 0.86), (0.66, 0.86), (0.70, 1.0), (0.86, 0.96), (0.97, 0.80), (1.00, 0.45)]
        ring = [(w * x, cy + fy * d * f, cz + fz * d * f) for f, x in cross]
        return ring + [(-w * x, cy + fy * d * f, cz + fz * d * f) for f, x in reversed(cross)]
    g.add("magazine", surface, bevel(loft([cross_cut(t) for t in np.linspace(0.0, length, steps)]), 0.0006, 2, 25))
    g.add("magazine", "steel_grey", bevel(loft([cross_cut(length - 0.0015, 0.0012), cross_cut(length + 0.0055, 0.0012)]), 0.0007, 2, 25))
    g.add("magazine", "steel_grey", bevel(box((0, WELL + depth + 0.002, 0.0240), (0.0090, 0.0055, 0.0090)), 0.001, 2),
          bevel(box((0, WELL - depth - 0.0015, 0.0230), (0.0080, 0.0050, 0.0080)), 0.001, 2))
    for s in (-1, 1):
        g.add("magazine", "steel_grey", bevel(box((s * (half - 0.0028), WELL - 0.009, 0.0335), (0.0045, 0.0420, 0.0070), (0, s * -24, 0)), 0.0008, 2))
    cartridge(g, "magazine", (0.0016 if kind == "7.62x39" else 0.0012, WELL - depth + 0.006, 0.0358), kind)
    cartridge(g, "round", (0.0, 0.0, 0.0), kind)
    return middle


def carrier(g):
    """The bright bolt carrier behind the port."""
    g.add("bolt", "bright", bevel(box((0.0118, 0.046, 0.0660), (0.0065, 0.086, 0.0125)), 0.0012, 2))
    g.add("bolt", "steel_grey", bevel(box((0.0112, 0.086, 0.0660), (0.0072, 0.010, 0.0130)), 0.001, 2))


def hook(path, size=0.0043, flat=1.12):
    """A round-nosed bent handle along path."""
    pts = smooth_path(path, 6)
    rings = []
    for i, p in enumerate(pts):
        t = i / (len(pts) - 1)
        r = size + 0.0006 * math.sin(t * math.pi) if t < 0.86 else (size + 0.0002) * math.sqrt(max(1 - ((t - 0.86) / 0.142) ** 2, 0.0))
        along = (Vector(pts[min(i + 1, len(pts) - 1)]) - Vector(pts[max(i - 1, 0)])).normalized()
        side = Vector((0, 1, 0)).cross(along) if abs(along.y) < 0.9 else Vector((0, 0, 1)).cross(along)
        side.normalize()
        high = along.cross(side)
        rings.append([tuple(Vector(p) + (side * math.cos(math.tau * k / 16) + high * math.sin(math.tau * k / 16) * flat) * r) for k in range(16)])
    return loft(rings)


def loop(path, wire=0.0013, up=(0, 1, 0)):
    """A bent wire sling loop."""
    return sweep(smooth_path(path, 4), round_section(wire, 6), up=up)

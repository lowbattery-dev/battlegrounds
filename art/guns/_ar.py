"""What the M16A1, the XM177 and the M4A1 share: receivers, controls, magazine, grip, sights, barrel furniture.

Real sizes used (metres): bore 52 mm over the trigger finger, sight line 66 mm over the bore, upper receiver 30 mm
wide, lower 23 mm, magazine well 29 mm; 30-round magazine 22.5 x 62 mm in section, standing 0.14 m below the well.
"""
from parts import *

BORE = 0.052
SIGHT = BORE + 0.066
UPPER_BACK, UPPER_FRONT = -0.072, 0.132
METAL = "steel_grey"          # the grey phosphate of the receivers, a shade lighter than barrel and furniture


def bevel(obj, width=0.0006, segments=2, angle=32, _full=bevel):
    """Fine edges get one face: it catches the light the same and costs half the triangles."""
    return _full(obj, width, 1 if width <= 0.001 else segments, angle)


def pin(g, at, facing, r=0.0036, surface="steel_grey"):
    """A takedown or pivot pin: a domed head in a shallow collar."""
    a, f = Vector(at), Vector(facing)
    g.add("body", "steel", lathe(a - f * 0.001, a + f, [(0, r * 1.5), (0.0016, r * 1.5), (0.0019, r * 1.32), (0.0019, 0)], 18))
    g.add("body", surface, lathe(a, a + f, [(0, r), (0.0026, r), (0.0033, r * 0.7), (0.0035, 0)], 18))


# ---------------------------------------------------------------- receivers

def _ring(y, w, z0, top, centre=BORE):
    pts = [(-w, y, z0), (w, y, z0)]
    for i in range(13):
        a = math.pi * i / 12
        c, s = math.cos(a), math.sin(a)
        pts.append((w * math.copysign(abs(c) ** 0.8, c), y, centre + top * abs(s) ** 0.85))
    return pts


def upper(g, top=0.019):
    """The upper receiver with its port, open dust cover, deflector, forward assist and charging handle, and the bolt."""
    body = loft([_ring(UPPER_BACK, 0.0138, 0.0325, top - 0.001), _ring(UPPER_BACK + 0.004, 0.0150, 0.0318, top),
                 _ring(UPPER_FRONT - 0.020, 0.0150, 0.0318, top), _ring(UPPER_FRONT - 0.014, 0.0158, 0.0318, top + 0.0006), _ring(UPPER_FRONT, 0.0158, 0.0318, top + 0.0006)])
    port = bevel(box((0.0155, 0.043, 0.0505), (0.015, 0.070, 0.021)), 0.004, 3)
    flute = bevel(box((-0.0158, 0.070, 0.050), (0.0024, 0.080, 0.010)), 0.0022, 3)
    cut(body, port, flute)
    g.add("body", METAL, bevel(body, 0.0008, 2))
    g.add("body", "dark", box((0.0035, 0.043, 0.0505), (0.012, 0.072, 0.022)))
    # The bolt carrier seen in the port: forward assist teeth along its top, the gas key, the cam pin.
    carrier = lathe((0.0052, -0.004, 0.0512), (0.0052, 0.090, 0.0512), [(0, 0.0095), (0.001, 0.0104), (0.066, 0.0104), (0.067, 0.0086), (0.072, 0.0086), (0.073, 0.0104), (0.093, 0.0104), (0.094, 0.0092)], 28)
    cut(carrier, *[box((0.0160, 0.008 + i * 0.0052, 0.0575), (0.004, 0.0024, 0.005), (0, 35, 0)) for i in range(6)])
    g.add("bolt", "bright", bevel(carrier, 0.0004, 1))
    g.add("bolt", "steel_grey", screw((0.0153, 0.064, 0.0495), (1, 0, 0), 0.0034, 0.0006, "plain"), screw((0.0151, 0.048, 0.0465), (1, 0, 0), 0.0017, 0.0005, "hex"))
    # Raised lips above and below the port.
    g.add("body", METAL, bevel(box((0.0150, 0.043, 0.0632), (0.0022, 0.078, 0.0024)), 0.0007, 2))
    # The dust cover, open: hinged under the port and hanging outwards, with its pressed rib and catch.
    lid = bevel(box((0.0172, 0.043, 0.0298), (0.0016, 0.074, 0.0185)), 0.0007, 2)
    rib = bevel(box((0.0181, 0.043, 0.0295), (0.0012, 0.056, 0.0065)), 0.0005, 2)
    catch = bevel(box((0.0183, 0.043, 0.0222), (0.0020, 0.008, 0.0042)), 0.0007, 2)
    for o in (lid, rib, catch):
        turn(o, -16, "Y", (0.0170, 0.043, 0.0392))
    g.add("body", "steel", lid, rib)
    g.add("body", "steel_grey", catch, rod((0.0163, 0.000, 0.0396), (0.0163, 0.088, 0.0396), 0.0016, n=12))
    # Case deflector: the wedge behind the port.
    wedge = loft([[(0.0140, -0.006, 0.040), (0.0210, -0.006, 0.043), (0.0200, -0.006, 0.060), (0.0140, -0.006, 0.064)],
                  [(0.0140, -0.019, 0.042), (0.0155, -0.019, 0.044), (0.0155, -0.019, 0.058), (0.0140, -0.019, 0.061)]])
    g.add("body", METAL, bevel(wedge, 0.0012, 2))
    # Forward assist: a boss slanting out of the right rear, with its round button and spring collar.
    a, b = Vector((0.006, -0.022, 0.050)), Vector((0.0235, -0.060, 0.0590))
    way = (b - a).normalized()
    g.add("body", METAL, bevel(lathe(a, b, [(0, 0.0105), (0.030, 0.0092), (0.0335, 0.0100), (0.0395, 0.0100), (0.040, 0.0064)], 22), 0.0006, 1, 40))
    g.add("body", "steel_grey", bevel(lathe(a + way * 0.040, a + way * 0.060, [(0, 0.0055), (0.0050, 0.0055), (0.0055, 0.0086), (0.0100, 0.0088), (0.0115, 0.0066)], 22), 0.0006, 1, 40))
    g.add("body", "steel_grey", bevel(lathe(a + way * 0.0512, a + way * 0.053, [(0, 0.0046), (0.0012, 0.0040)], 14), 0.0003, 1))
    # The left side as the player sees it: the long stiffening ridge and the two lugs the pins go through.
    ridge = sweep([(-0.0150, -0.052, 0.0405), (-0.0150, 0.040, 0.0405), (-0.0150, 0.112, 0.0392)], flat_section(0.0036, 0.0022), up=(0, 0, 1))
    g.add("body", METAL, bevel(ridge, 0.0008, 1))
    for y, long in ((-0.058, 0.020), (0.0915, 0.019)):
        lug = prism([(y - long / 2, 0.0320), (y + long / 2, 0.0320), (y + long * 0.22, 0.0405), (y - long * 0.22, 0.0405)], 0.0016, -0.0150)
        g.add("body", METAL, bevel(lug, 0.0007, 1))
    # Charging handle: the T at the back, ridged, with its latch on the left.
    bar = prism([(-0.0900, 0.0630), (-0.0800, 0.0630), (-0.0790, 0.0650), (-0.0700, 0.0650), (-0.0700, 0.0700), (-0.0900, 0.0700)], 0.0150)
    wings = [bevel(box((s * 0.0175, -0.0850, 0.0665), (0.0095, 0.0105, 0.0072), (0, 0, s * 14)), 0.0022, 1) for s in (-1, 1)]
    g.add("handle", "steel", bevel(bar, 0.0012, 2), *wings)
    g.add("handle", "steel_grey", bevel(box((-0.0185, -0.0838, 0.0668), (0.0130, 0.0075, 0.0058), (0, 0, -20)), 0.0012, 2), screw((-0.0170, -0.0838, 0.0697), (0, 0, 1), 0.0016, 0.0005, "plain"))
    for i in range(5):
        g.add("handle", "steel", bevel(box((-0.0060 + i * 0.0030, -0.0850, 0.0701), (0.0013, 0.0085, 0.0012)), 0.0004, 1))


def lower(g, serial="BG 0631", auto="BURST"):
    """The lower receiver: magazine well, controls and their marks, pins, trigger and guard."""
    side = prism([(-0.077, 0.0325), (0.1010, 0.0325), (0.1010, 0.0140), (0.1000, -0.0120), (0.0285, -0.0040), (0.0270, 0.0035),
                  (-0.0300, 0.0035), (-0.0370, -0.0030), (-0.0560, -0.0010), (-0.0640, 0.0160), (-0.0770, 0.0200)], 0.0115)
    well = prism([(0.0285, 0.0300), (0.1010, 0.0300), (0.1010, 0.0140), (0.1000, -0.0120), (0.0285, -0.0040)], 0.0146)
    merge(side, well)
    cut(side, box((0, 0.0640, -0.004), (0.0232, 0.0655, 0.060)))
    g.add("body", METAL, bevel(side, 0.0012, 2))
    g.add("body", "dark", box((0, 0.064, 0.020), (0.022, 0.063, 0.008)))
    # The flared lip round the bottom of the well and the stiffening ribs on its sides.
    for s in (-1, 1):
        lip = sweep([(s * 0.0143, 0.0290, -0.0036), (s * 0.0143, 0.0995, -0.0116)], flat_section(0.0024, 0.0042), up=(1, 0, 0))
        g.add("body", METAL, bevel(lip, 0.0008, 2))
        g.add("body", METAL, bevel(box((s * 0.0147, 0.0965, 0.0090), (0.0018, 0.0055, 0.0360)), 0.0007, 2))
    g.add("body", METAL, bevel(box((0, 0.1000, 0.0055), (0.0265, 0.0045, 0.0340)), 0.0012, 2))
    # Buffer tower, where the tube screws in.
    g.add("body", "steel", bevel(lathe((0, -0.0850, BORE), (0, -0.0705, BORE), [(0, 0.0168), (0.0145, 0.0168)], 30), 0.0012, 2, 40))
    g.add("body", METAL, bevel(box((0, -0.0745, 0.0335), (0.0225, 0.0130, 0.0200)), 0.0016, 2))
    # Rear takedown and front pivot pins, hammer and trigger pins.
    for y, z in ((-0.0580, 0.0240), (0.0915, 0.0245)):
        pin(g, (-0.0116 - (0.0030 if y > 0 else 0), y, z), (-1, 0, 0))
        pin(g, (0.0116 + (0.0030 if y > 0 else 0), y, z), (1, 0, 0), 0.0026, "steel")
    g.add("body", "steel_grey", *pins([(-0.0180, 0.0170), (0.0070, 0.0230)], 0.0115, 0.0024, 0.0006))
    # Selector, on the left: lever, hub, detent mark, and the three positions.
    g.add("body", "steel_grey", bevel(lathe((-0.0110, -0.0360, 0.0215), (-0.0150, -0.0360, 0.0215), [(0, 0.0062), (0.0038, 0.0056)], 20), 0.0007, 2))
    lever = prism([(-0.0385, 0.0185), (-0.0360, 0.0170), (-0.0165, 0.0195), (-0.0140, 0.0220), (-0.0165, 0.0240), (-0.0345, 0.0262), (-0.0392, 0.0230)], 0.0012, -0.0155)
    g.add("body", "steel_grey", bevel(lever, 0.0007, 2))
    for i in range(3):
        g.add("body", "steel", bevel(box((-0.0171, -0.0205 + i * 0.0022, 0.0217), (0.0007, 0.0009, 0.0036)), 0.0002, 1))
    g.add("body", "white_paint", text("SAFE", (-0.01165, -0.0500, 0.0130), 0.0042, (-1, 0, 0), (0, -1, 0), 0.00006),
          text("SEMI", (-0.01165, -0.0360, 0.0105), 0.0042, (-1, 0, 0), (0, -1, 0), 0.00006),
          text(auto, (-0.01165, -0.0185, 0.0125), 0.0038, (-1, 0, 0), (0, -1, 0), 0.00006))
    g.add("body", "red_paint", screw((-0.0114, -0.0250, 0.0165), (-1, 0, 0), 0.0012, 0.0002, "plain"))
    # The raised panel on the left of the well, where the markings are stamped.
    g.add("body", METAL, bevel(prism([(0.0420, 0.0045), (0.0880, 0.0010), (0.0880, 0.0225), (0.0420, 0.0225)], 0.0008, -0.0148), 0.0007, 1))
    # Our own maker's block and serial on the side of the well.
    g.add("body", "white_paint", text("CAL 5.56", (-0.01570, 0.0640, 0.0175), 0.0052, (-1, 0, 0), (0, -1, 0), 0.00006),
          text(serial, (-0.01570, 0.0640, 0.0095), 0.0048, (-1, 0, 0), (0, -1, 0), 0.00006))
    # Bolt catch on the left: the paddle the thumb slaps.
    paddle = prism([(0.0145, 0.0215), (0.0240, 0.0205), (0.0262, 0.0320), (0.0262, 0.0455), (0.0240, 0.0480), (0.0165, 0.0475), (0.0150, 0.0440), (0.0185, 0.0400), (0.0185, 0.0300)], 0.0016, -0.0162)
    g.add("body", "steel_grey", bevel(paddle, 0.0008, 2))
    for i in range(4):
        g.add("body", "steel", bevel(box((-0.0180, 0.0212, 0.0410 + i * 0.0018), (0.0008, 0.0085, 0.0008)), 0.0002, 1))
    g.add("body", "steel_grey", screw((-0.0176, 0.0228, 0.0270), (-1, 0, 0), 0.0017, 0.0005, "plain"))
    g.add("body", "steel", bevel(box((-0.0132, 0.0212, 0.0232), (0.0040, 0.0165, 0.0060)), 0.0012, 2))
    # Magazine release on the right, inside its fence.
    g.add("body", "steel_grey", bevel(lathe((0.0140, 0.0370, 0.0135), (0.0185, 0.0370, 0.0135), [(0, 0.0056), (0.0040, 0.0056), (0.0045, 0.0046)], 20), 0.0006, 1))
    fence = sweep(smooth_path([(0.0152, 0.0290, 0.0225), (0.0152, 0.0420, 0.0235), (0.0152, 0.0468, 0.0150), (0.0152, 0.0440, 0.0040), (0.0152, 0.0300, 0.0040)], 5), flat_section(0.0036, 0.0022), up=(1, 0, 0))
    g.add("body", "steel", bevel(fence, 0.0006, 1))
    # Trigger guard: the flat winter guard with its two roll pins.
    path = [(0, y, z) for y, z in smooth_path([(-0.0290, 0.0040), (-0.0270, -0.0140), (-0.0190, -0.0225), (-0.0040, -0.0245), (0.0180, -0.0225), (0.0260, -0.0120), (0.0290, -0.0010)], 6)]
    g.add("body", "steel", bevel(sweep(path, flat_section(0.0090, 0.0024)), 0.0006, 2))
    g.add("body", "steel_grey", *pins([(0.0270, -0.0040), (-0.0285, 0.0015)], 0.0050, 0.0016, 0.0005))
    g.add("trigger", "steel_grey", trigger(0.0, 0.016, -0.0170, 0.0028))


def a1_grip(g, surface="polymer_checker", nub=0.0):
    """The A1 pistol grip with its screw; nub adds the finger swell of the later grip. Returns the point for the right hand."""
    lean = math.radians(25)
    down, ahead = Vector((0, -math.sin(lean), -math.cos(lean))), Vector((0, math.cos(lean), -math.sin(lean)))
    top = Vector((0, -0.0420, 0.0100))
    rings = []
    # How far along the axis, half width, reach forward, reach back.
    for t, w, front, back in ((0.000, 0.0128, 0.0210, 0.0225), (0.008, 0.0136, 0.0175, 0.0245), (0.018, 0.0139, 0.0160, 0.0205), (0.030, 0.0144, 0.0166, 0.0196), (0.040, 0.0147, 0.0172, 0.0190), (0.052, 0.0148, 0.0170, 0.0192),
                              (0.065, 0.0148, 0.0174, 0.0196), (0.086, 0.0145, 0.0184, 0.0212), (0.094, 0.0143, 0.0190, 0.0218), (0.097, 0.0128, 0.0172, 0.0200)):
        ring = []
        for k in range(28):
            q = math.tau * k / 28
            c, s = math.cos(q), math.sin(q)
            reach = ((front + (nub if 0.02 < t < 0.05 else 0.0)) if s > 0 else back) * math.copysign(abs(s) ** 0.75, s)
            ring.append(tuple(top + down * t + ahead * reach + Vector((w * math.copysign(abs(c) ** 0.75, c), 0, 0))))
        rings.append(ring)
    g.add("body", surface, bevel(loft(rings), 0.0008, 2, 50))
    end = top + down * 0.0975
    g.add("body", "steel_grey", screw(tuple(end), tuple(down), 0.0050, 0.0008, "slot"))
    return (0, -0.0610, -0.0340)


# ---------------------------------------------------------------- magazine

MAG_PATH = [(0.0640, 0.0340), (0.0642, -0.0150), (0.0668, -0.0550), (0.0728, -0.0930), (0.0815, -0.1240), (0.0905, -0.1480)]


def stanag(g):
    """The curved 30-round aluminium magazine with pressed ribs, floor plate and the top round."""
    cross = [(-1.0, 0.45), (-0.95, 0.88), (-0.84, 1.0), (-0.60, 1.0), (-0.54, 0.84), (-0.36, 0.84), (-0.30, 1.0), (0.04, 1.0), (0.10, 0.84), (0.28, 0.84), (0.34, 1.0),
             (0.60, 1.0), (0.66, 0.86), (0.82, 0.86), (0.88, 0.98), (0.96, 0.82), (1.0, 0.45)]
    path = [Vector((0, y, z)) for y, z in smooth_path(MAG_PATH, 3)]

    def cut_at(i, grow=0.0, shift=0.0):
        along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        out = Vector((0, -along.z, along.y))
        if out.y < 0:
            out = -out
        c, d, w = path[i] + along * shift, 0.0308 + grow, 0.0112 + grow
        ring = [(w * x, c.y + out.y * d * f, c.z + out.z * d * f) for f, x in cross]
        return ring + [(-w * x, c.y + out.y * d * f, c.z + out.z * d * f) for f, x in reversed(cross)]

    n = len(path)
    body = loft([cut_at(i) for i in range(n)])
    g.add("magazine", "steel_grey", bevel(body, 0.0005, 2, 25))
    plate = loft([cut_at(n - 1, 0.0012, -0.0020), cut_at(n - 1, 0.0012, 0.0045), cut_at(n - 1, -0.0004, 0.0062)])
    g.add("magazine", "steel", bevel(plate, 0.0008, 2, 25))
    # Spot welds down the back seam and the feed lips.
    for i in range(5, n - 2, 6):
        for s in (-1, 1):
            p = path[i]
            g.add("magazine", "steel_grey", screw((s * 0.0108, p.y - 0.0262, p.z), (s, 0, 0), 0.0014, 0.0003, "plain"))
    for s in (-1, 1):
        g.add("magazine", "steel_grey", bevel(box((s * 0.0083, 0.058, 0.0360), (0.0030, 0.046, 0.0055), (0, s * -28, 0)), 0.0006, 1))
    g.add("magazine", "dark", box((0, 0.064, 0.0338), (0.017, 0.054, 0.003)))
    cartridge(g, "magazine", (0.0012, 0.0360, 0.0370), "5.56")
    cartridge(g, "round", (0.0, 0.0, 0.0), "5.56")
    return (0, 0.0720, -0.0830)


# ---------------------------------------------------------------- sights

def carry_handle(g):
    """The fixed A1 carry handle with the peep in its rear and the windage drum."""
    handle = prism([(-0.0765, 0.0660), (0.1200, 0.0660), (0.1180, 0.0735), (0.1030, 0.0780), (0.0860, 0.1010), (0.0760, 0.1070), (0.0600, 0.1085),
                    (-0.0250, 0.1100), (-0.0360, 0.1110), (-0.0720, 0.1110), (-0.0780, 0.1020)], 0.0086)
    hole = prism([(-0.0440, 0.0760), (0.0850, 0.0760), (0.0860, 0.0800), (0.0690, 0.0975), (-0.0280, 0.0990), (-0.0440, 0.0900)], 0.02)
    cut(handle, hole)
    g.add("body", METAL, bevel(handle, 0.0022, 2))
    # A groove along the top of the beam and the screw holes used for scope mounts.
    g.add("body", "dark", bevel(box((0, 0.0180, 0.1089), (0.0042, 0.070, 0.0012), (-0.9, 0, 0)), 0.0004, 1))
    g.add("body", "dark", rod((-0.0045, 0.012, 0.0990), (0.0045, 0.012, 0.0990), 0.0032, n=14))
    # The sight housing: two thick protective walls with the aperture between them.
    for s in (-1, 1):
        wall = prism([(-0.0750, 0.1030), (-0.0290, 0.1030), (-0.0300, 0.1120), (-0.0400, SIGHT + 0.0062), (-0.0640, SIGHT + 0.0062), (-0.0740, 0.1140)], 0.0019, s * 0.0116)
        g.add("body", METAL, bevel(wall, 0.0012, 2))
        for i in range(3):
            g.add("body", "steel", bevel(box((s * 0.0137, -0.0650 + i * 0.0130, 0.1095), (0.0010, 0.0048, 0.0090)), 0.0003, 1))
    g.add("body", "steel", bevel(box((0, -0.0520, 0.1080), (0.0250, 0.0420, 0.0060)), 0.0012, 2))
    g.add("body", "steel_grey", *peep(-0.0520, SIGHT, 0.0046, 0.0072, 0.0030, base=0.1100))
    g.add("body", "steel_grey", bevel(knob((0.0128, -0.0520, 0.1105), (0.0205, -0.0520, 0.1105), 0.0078, 12), 0.0005, 1))
    g.add("body", "steel_grey", screw((0.0204, -0.0520, 0.1105), (1, 0, 0), 0.0032, 0.0006, "slot"))
    g.add("body", "steel_grey", screw((-0.0135, -0.0520, 0.1105), (-1, 0, 0), 0.0030, 0.0008, "slot"))


def front_base(g, y, barrel_r=0.0092, bayonet=True, swivel=True):
    """The triangular front sight base: A-shaped frame, post between two ears, clamp pins, lug and swivel."""
    frame = prism([(y - 0.0500, BORE + 0.0040), (y + 0.0200, BORE + 0.0040), (y + 0.0190, BORE + 0.0200), (y + 0.0105, SIGHT - 0.0145), (y + 0.0095, SIGHT - 0.0105),
                   (y - 0.0085, SIGHT - 0.0105), (y - 0.0125, SIGHT - 0.0150)], 0.0056)
    window = prism([(y - 0.0270, BORE + 0.0150), (y + 0.0050, BORE + 0.0150), (y + 0.0030, BORE + 0.0405), (y - 0.0060, BORE + 0.0405)], 0.02)
    cut(frame, window)
    g.add("body", "steel", bevel(frame, 0.0011, 2))
    g.add("body", "steel", bevel(lathe((0, y - 0.022, BORE), (0, y + 0.022, BORE), [(0, barrel_r + 0.0034), (0.044, barrel_r + 0.0034)], 26), 0.0012, 2, 40))
    # The post's platform and its two wings.
    g.add("body", "steel", bevel(box((0, y, SIGHT - 0.0118), (0.0140, 0.0190, 0.0040)), 0.0009, 2))
    for s in (-1, 1):
        wing = sweep(smooth_path([(s * 0.0052, y, SIGHT - 0.0130), (s * 0.0090, y, SIGHT - 0.0085), (s * 0.0096, y, SIGHT - 0.0010), (s * 0.0110, y, SIGHT + 0.0058)], 5), flat_section(0.0150, 0.0026), up=(0, 1, 0))
        g.add("body", "steel", bevel(wing, 0.0007, 1))
    g.add("body", "steel_grey", rod((0, y, SIGHT - 0.0108), (0, y, SIGHT - 0.0075), 0.0032, n=14), rod((0, y, SIGHT - 0.0075), (0, y, SIGHT), 0.0013, 0.0011, n=14))
    g.add("body", "steel_grey", *pins([(y - 0.012, BORE - 0.0085), (y + 0.010, BORE - 0.0085)], barrel_r + 0.0032, 0.0022, 0.0006))
    lug = prism([(y - 0.022, BORE - 0.008), (y + 0.022, BORE - 0.008), (y + 0.020, BORE - 0.022), (y - 0.008, BORE - 0.022)], 0.0040)
    g.add("body", "steel", bevel(lug, 0.0010, 2))
    if bayonet:
        g.add("body", "steel", bevel(box((0, y + 0.006, BORE - 0.0235), (0.0130, 0.028, 0.0045)), 0.0010, 2))
    if swivel:
        g.add("body", "steel_grey", sling_loop((0, y - 0.014, BORE - 0.022), 0.022, 0.013, 0.0014))


def barrel_nut(g, y0, y1, r=0.0270):
    """The nut and the sprung delta ring that holds the back of the handguard."""
    g.add("body", "steel", bevel(knob((0, y0, BORE), (0, y0 + 0.009, BORE), 0.0185, 8, 0.0016), 0.0006, 1))
    ring = lathe((0, y0 + 0.008, BORE), (0, y1, BORE), [(0, 0.0185), (0.0010, r - 0.004), (y1 - y0 - 0.012, r), (y1 - y0 - 0.008, r)], 34)
    g.add("body", "steel", bevel(ring, 0.0009, 2, 40))


# ---------------------------------------------------------------- the sliding carbine stock

def buffer_tube(g, back, positions=4):
    """The receiver extension with its castle nut, end plate and the adjustment holes underneath."""
    g.add("body", "steel", bevel(lathe((0, -0.0840, BORE), (0, back, BORE), [(0, 0.0146), (-0.0840 - back - 0.004, 0.0146), (-0.0840 - back, 0.0120)], 26), 0.0006, 1, 40))
    g.add("body", "steel_grey", bevel(knob((0, -0.0855, BORE), (0, -0.0955, BORE), 0.0176, 8, 0.0018), 0.0007, 1))
    g.add("body", "steel", bevel(prism([(-0.0860, 0.0280), (-0.0835, 0.0280), (-0.0835, 0.0660), (-0.0860, 0.0660)], 0.0125), 0.0008, 1))
    g.add("body", "steel_grey", sling_loop((-0.0135, -0.0848, 0.0360), 0.016, 0.010, 0.0012, side=True))
    # The rail under the tube that the stock's pin locks into.
    g.add("body", "steel", bevel(box((0, (-0.098 + back + 0.006) / 2, BORE - 0.0155), (0.0085, -0.098 - back - 0.006, 0.0060)), 0.0008, 1))
    for i in range(positions):
        g.add("body", "dark", rod((0, -0.1120 - i * 0.0250, BORE - 0.0175), (0, -0.1120 - i * 0.0250, BORE - 0.0188), 0.0030, n=10))

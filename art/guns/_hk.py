"""What the three roller-delayed HK guns share: stamped receiver, cocking tube and lever, drum and hooded sights,
grip frame with its selector. hk21.py, psg1.py and mp5k.py are built from these."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

_full_bevel = bevel


def bevel(obj, width=0.0006, segments=2, angle=32):
    """A one-step chamfer on the small edges: with weighted normals it reads the same and costs half."""
    return _full_bevel(obj, width, 1 if width <= 0.0012 and segments == 2 else segments, angle)


BORE = 0.056                  # bore axis over the trigger
SIGHT = BORE + 0.068          # HK iron sights stand 68 mm over the bore
TUBE_Z = BORE + 0.0305        # axis of the cocking tube
TUBE_R = 0.0128
HALF = 0.0178                 # half width of the receiver
FLOOR, ROOF = 0.030, TUBE_Z + TUBE_R + 0.001


def section(y, grow=0.0, half=HALF):
    """The stamped receiver seen end on: flat flanks, a waist under the rounded cocking tube housing."""
    w, t = half + grow, half - 0.0016 + grow
    side = [(w * 0.80, FLOOR - grow), (w * 0.96, FLOOR + 0.003), (w, FLOOR + 0.008), (w, 0.0745), (t * 0.90, 0.0775), (t, 0.0810)]
    crown = TUBE_Z + 0.001
    for i in range(1, 10):
        a = math.pi / 2 * i / 9
        side.append((t * math.cos(a) ** 0.72, crown + (ROOF + grow - crown) * math.sin(a) ** 0.8))
    ring = side[:-1] + [(0.0, ROOF + grow)] + [(-x, z) for x, z in reversed(side[:-1])]
    return [(x, y, z) for x, z in ring]


def receiver(g, back, front, port=(0.028, 0.100), mark="4417"):
    """The receiver from back to front, with its pressed rails, welds, ejection port, bolt and markings."""
    shell = loft([section(back, -0.0012), section(back + 0.0025), section(front - 0.003), section(front, -0.001)])
    hole = box((0.0175, sum(port) / 2, 0.0655), (0.017, port[1] - port[0], 0.019))
    cut(shell, bevel(hole, 0.004, 3))
    # The long pressing down each flank that stiffens the sheet and takes the claw mount.
    for s in (-1, 1):
        cut(shell, bevel(box((s * HALF, (back + front) / 2 + 0.006, 0.0772), (0.0030, front - back - 0.040, 0.0046)), 0.0012, 2))
    g.add("body", "steel", bevel(shell, 0.0007, 2))
    g.add("body", "dark", box((0, sum(port) / 2, 0.0655), (0.019, port[1] - port[0] + 0.012, 0.024)))
    # The bolt head seen through the port, with its extractor, and the brass deflector behind.
    g.add("bolt", "bright", bevel(box((0.0118, sum(port) / 2 + 0.004, 0.0645), (0.0062, port[1] - port[0] - 0.006, 0.0150)), 0.002, 2))
    g.add("bolt", "steel_grey", bevel(box((0.0150, port[1] - 0.024, 0.0668), (0.0024, 0.030, 0.0048)), 0.0006, 2))
    g.add("bolt", "dark", rod((0.0135, port[0] + 0.016, 0.0618), (0.0154, port[0] + 0.016, 0.0618), 0.0024, n=12))
    g.add("body", "steel", bevel(prism([(port[0] - 0.012, 0.056), (port[0] - 0.001, 0.056), (port[0] - 0.001, 0.075), (port[0] - 0.006, 0.075)], 0.0022, HALF + 0.0008), 0.0009, 2))
    # Spot welds along the top of each flank, and the seam on the crown.
    y = back + 0.022
    while y < front - 0.012:
        for s in (-1, 1):
            g.add("body", "steel", screw((s * (HALF - 0.0016), y, 0.0838), (s, 0, 0), 0.0016, 0.0003, "plain"))
        y += 0.032
    g.add("body", "dark", text(mark, (-HALF - 0.00005, front - 0.050, 0.0620), 0.0052, (-1, 0, 0), (0, -1, 0), 0.00005))


def end_cap(g, y, loop=True):
    """The stamped cap on the back of the receiver, held by a pin, with a sling eye."""
    g.add("body", "steel", bevel(loft([section(y - 0.010, -0.001), section(y - 0.008, 0.0008), section(y + 0.012, 0.0008), section(y + 0.0135, -0.0004)]), 0.0008, 2))
    if loop:
        g.add("body", "steel_grey", sling_loop((-HALF - 0.0004, y - 0.001, 0.0560), 0.022, 0.011, 0.0015, side=True))


def cocking_tube(g, start, end, slot, cap=True):
    """The tube over the barrel, with the slot on the left that the lever rides in. slot is (from, to)."""
    tube = lathe((0, start, TUBE_Z), (0, end, TUBE_Z), [(0, TUBE_R), (end - start, TUBE_R)], 32)
    cut(tube, bevel(box((-TUBE_R, sum(slot) / 2, TUBE_Z + 0.0012), (0.010, slot[1] - slot[0], 0.0062)), 0.0028, 3))
    # The notch at the back of the slot that the lever is hooked up into.
    cut(tube, bevel(box((-TUBE_R * 0.80, slot[0] + 0.0045, TUBE_Z + 0.0070), (0.010, 0.0085, 0.010)), 0.0028, 3))
    g.add("body", "steel", bevel(tube, 0.0006, 2))
    g.add("body", "dark", rod((0, start, TUBE_Z), (0, end - 0.004, TUBE_Z), TUBE_R - 0.0026, n=24))
    if cap:
        g.add("body", "steel_grey", lathe((0, end - 0.003, TUBE_Z), (0, end + 0.005, TUBE_Z), [(0, TUBE_R - 0.001), (0.004, TUBE_R + 0.0006), (0.006, TUBE_R - 0.002), (0.0075, 0.004), (0.008, 0)], 28))


def cocking_lever(g, y):
    """The folding lever on the left of the tube. Returns where the hand takes it."""
    root = (-TUBE_R + 0.004, y, TUBE_Z + 0.001)
    arm = sweep([root, (-0.0190, y - 0.001, TUBE_Z + 0.0016), (-0.0245, y - 0.006, TUBE_Z + 0.0016)], flat_section(0.0090, 0.0050), up=(0, 1, 0))
    g.add("handle", "steel_grey", bevel(arm, 0.0012, 2))
    stem = lathe((-0.0225, y - 0.006, TUBE_Z + 0.0016), (-0.0360, y - 0.008, TUBE_Z + 0.0018), [(0, 0.0050), (0.002, 0.0050), (0.003, 0.0064), (0.012, 0.0066), (0.0135, 0.0050), (0.0138, 0)], 24)
    g.add("handle", "polymer_ribs", stem)
    g.add("handle", "steel_grey", screw((-0.0130, y, TUBE_Z + 0.001), (-1, 0, 0), 0.0030, 0.0016, "plain"))
    return (-0.031, y - 0.008, TUBE_Z + 0.002)


def hooded_sight(g, y, band=0.014):
    """The front sight: a saddle on the tube carrying a closed hood round a tapered post."""
    base = TUBE_Z + TUBE_R - 0.003
    saddle = prism([(y - 0.016, base), (y + 0.012, base), (y + 0.0085, SIGHT - 0.0100), (y - 0.0075, SIGHT - 0.0100)], 0.0064)
    g.add("body", "steel", bevel(saddle, 0.0012, 2))
    hood = lathe((0, y - band / 2, SIGHT), (0, y + band / 2, SIGHT), [(0, 0.0104), (0, 0.0128), (0.0008, 0.0136), (band - 0.0008, 0.0136), (band, 0.0128), (band, 0.0104)], 36)
    cut(hood, rod((0, y - band, SIGHT), (0, y + band, SIGHT), 0.0104, n=36))
    g.add("body", "steel", bevel(hood, 0.0005, 2))
    g.add("body", "steel_grey", rod((0, y, SIGHT - 0.0108), (0, y, SIGHT), 0.0019, 0.0013, n=14))
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0064, y - 0.002, base + 0.006), (s, 0, 0), 0.0020, 0.0006, "slot"))


def drum_sight(g, y):
    """The rotary drum: a base on the receiver, two protecting cheeks, the drum on its axle and the aperture it shows."""
    base = prism([(y - 0.026, ROOF - 0.004), (y + 0.024, ROOF - 0.004), (y + 0.019, ROOF + 0.0045), (y - 0.022, ROOF + 0.0045)], 0.0142)
    g.add("body", "steel", bevel(base, 0.0009, 2))
    for s in (-1, 1):
        cheek = prism([(y - 0.015, ROOF + 0.002), (y + 0.016, ROOF + 0.002), (y + 0.008, SIGHT - 0.006), (y + 0.003, SIGHT - 0.0035), (y - 0.008, SIGHT - 0.0035), (y - 0.012, SIGHT - 0.008)], 0.0017, s * 0.0130)
        g.add("body", "steel", bevel(cheek, 0.0007, 2))
        g.add("body", "steel_grey", screw((s * 0.0147, y, SIGHT - 0.0125), (s, 0, 0), 0.0036, 0.0010, "slot"))
        g.add("body", "steel_grey", screw((s * 0.0142, y - 0.017, ROOF + 0.0008), (s, 0, 0), 0.0020, 0.0006, "cross"))
    # The drum, fluted so a thumb can turn it, and the aperture on top of it.
    g.add("body", "steel", knob((-0.0112, y, SIGHT - 0.0125), (0.0112, y, SIGHT - 0.0125), 0.0086, 18, 0.0007))
    ring = lathe((0, y - 0.0045, SIGHT), (0, y + 0.0035, SIGHT), [(0, 0.0049), (0, 0.0082), (0.0010, 0.0092), (0.0070, 0.0092), (0.0080, 0.0082), (0.0080, 0.0049)], 32)
    cut(ring, rod((0, y - 0.02, SIGHT), (0, y + 0.02, SIGHT), 0.0049, n=28))
    g.add("body", "steel", bevel(ring, 0.0004, 2))
    g.add("body", "white_paint", text("2", (-0.00005, y - 0.00458, SIGHT - 0.0060), 0.0030, (0, -1, 0), (1, 0, 0), 0.00005))


def grip_frame(g, back, front, swell=1.06, stipple="polymer_stipple"):
    """The moulded trigger group: housing, pistol grip, guard, selector with its marks, trigger and pins."""
    frame = prism([(back, 0.0315), (front, 0.0315), (front, 0.022), (front - 0.006, 0.0105), (-0.012, 0.0095), (-0.026, 0.0040), (-0.060, 0.0040), (back + 0.010, 0.019), (back, 0.024)], 0.0155)
    g.add("body", "polymer", bevel(frame, 0.0016, 2))
    g.add("body", "polymer", grip((-0.040, 0.012), 18, 0.100, 0.0150, 0.0225, swell, 2.7))
    # Raised, stippled panels down the flanks of the grip.
    for s in (-1, 1):
        panel = prism([(-0.052, -0.004), (-0.030, -0.004), (-0.052, -0.072), (-0.074, -0.072)], 0.0012, s * 0.0152)
        g.add("body", stipple, bevel(panel, 0.0009, 2))
    strip = flat_section(0.0120, 0.0026)
    bow = sweep([(0, y, z) for y, z in smooth_path([(-0.019, 0.006), (-0.017, -0.016), (-0.006, -0.0255), (0.020, -0.0265), (0.040, -0.0235), (front - 0.008, -0.008), (front - 0.004, 0.012)], 6)], strip)
    g.add("body", "polymer", bevel(bow, 0.0007, 2))
    g.add("trigger", "steel_grey", trigger())
    # Selector on the left, over the grip: safe, single, automatic.
    pivot = (-0.0155, -0.028, 0.0200)
    g.add("body", "steel_grey", lathe(pivot, (-0.0190, -0.028, 0.0200), [(0, 0.0064), (0.0026, 0.0064), (0.0034, 0.0050), (0.0035, 0)], 22))
    lever = prism([(-0.031, 0.0232), (-0.026, 0.0246), (-0.004, 0.0222), (0.0005, 0.0196), (-0.004, 0.0170), (-0.028, 0.0160), (-0.032, 0.0182)], 0.0016, -0.0196)
    g.add("body", "steel_grey", bevel(lever, 0.0007, 2))
    g.add("body", "dark", rod((-0.0205, -0.028, 0.020), (-0.0214, -0.028, 0.020), 0.0026, n=6))
    g.add("body", "white_paint", text("S", (-0.01553, -0.046, 0.0245), 0.0060, (-1, 0, 0), (0, -1, 0), 0.00005))
    g.add("body", "red_paint", text("E", (-0.01553, -0.0475, 0.0150), 0.0060, (-1, 0, 0), (0, -1, 0), 0.00005), text("F", (-0.01553, -0.040, 0.0085), 0.0060, (-1, 0, 0), (0, -1, 0), 0.00005))
    g.add("body", "steel_grey", rod((0.0155, -0.028, 0.020), (0.0185, -0.028, 0.020), 0.0050, n=20))
    # The two push pins that hold the group to the receiver.
    for y, z in ((back + 0.013, 0.040), (front - 0.009, 0.0355)):
        for s in (-1, 1):
            g.add("body", "steel_grey", screw((s * HALF, y, z), (s, 0, 0), 0.0046, 0.0012, "plain"))
            g.add("body", "dark", rod((s * (HALF + 0.0018), y, z), (s * (HALF + 0.0023), y, z), 0.0017, n=10))


def magazine_well(g, y, depth, half=0.0158, low=0.004):
    """The well under the receiver with its flared lip, and the release paddle behind it."""
    well = prism([(y - depth - 0.0045, 0.034), (y + depth + 0.0045, 0.034), (y + depth + 0.0045, low + 0.005), (y + depth, low), (y - depth - 0.001, low), (y - depth - 0.0045, low + 0.004)], half)
    cut(well, box((0, y, 0.015), (half * 2 - 0.0040, depth * 2 + 0.0004, 0.06)))
    g.add("body", "steel", bevel(well, 0.0009, 2))
    g.add("body", "dark", box((0, y, 0.0335), (half * 2 - 0.0046, depth * 2 - 0.001, 0.003)))
    for s in (-1, 1):
        g.add("body", "steel", bevel(box((s * (half + 0.0002), y, 0.0185), (0.0014, depth * 1.4, 0.0070)), 0.0006, 2))
    paddle = prism([(y - depth - 0.0125, 0.016), (y - depth - 0.0060, 0.017), (y - depth - 0.0055, -0.010), (y - depth - 0.0085, -0.017), (y - depth - 0.0140, -0.013)], 0.0078)
    g.add("body", "steel_grey", bevel(paddle, 0.0012, 2))
    g.add("body", "steel_grey", rod((-half - 0.001, y - depth - 0.0085, 0.016), (half + 0.001, y - depth - 0.0085, 0.016), 0.0028, n=14))
    g.add("body", "steel_grey", screw((half, y - depth - 0.009, 0.026), (1, 0, 0), 0.0048, 0.0022, "plain"))

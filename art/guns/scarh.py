"""SCAR-H: flat dark earth receivers and folding stock, black full-length rail, 16 inch barrel, 20-round 7.62 magazine.

Real sizes used (metres): 0.965 long with the stock out, barrel 0.400, upper 38 mm wide, magazine 80 x 26 mm in
section, sight line 73 mm over the bore. Muzzle at y 0.560, butt at y -0.405, upper from y -0.105 to 0.300.
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _modern import *
from _ar import a1_grip

g = Gun("scarh")
BORE = 0.052
SIGHT = 0.125
TOP = 0.0815                     # the upper's flat top, which the rail stands on
BACK, FRONT = -0.105, 0.300      # the upper receiver
FORE = 0.128                     # where the fore-end starts
TAN, BLACK = "polymer_tan", "paint_black"


def wall(y, low, half=0.019, top=TOP):
    """Cross-cut of the upper: straight sides, shoulders sloping in to the rail."""
    return [(-half * 0.78, y, low), (half * 0.78, y, low), (half, y, low + 0.006), (half, y, 0.066), (0.0112, y, top), (-0.0112, y, top), (-half, y, 0.066), (-half, y, low + 0.006)]


# ---------------------------------------------------------------- upper receiver and fore-end, one extrusion
shell = loft([wall(BACK, 0.032), wall(FORE - 0.008, 0.032), wall(FORE, 0.022), wall(FRONT - 0.004, 0.022), wall(FRONT, 0.026, 0.0178, TOP - 0.001)])
port = box((0.019, 0.050, 0.0545), (0.018, 0.084, 0.023))
slot = bevel(box((-0.019, 0.118, 0.0555), (0.016, 0.130, 0.0090)), 0.0042, 2)
vents = [bevel(box((s * 0.019, y, 0.0620), (0.012, 0.024, 0.0095)), 0.0045, 2) for y in (0.212, 0.243, 0.274) for s in (-1, 1)]
panels = [bevel(box((s * 0.0196, -0.030, 0.0480), (0.0022, 0.080, 0.017)), 0.0040, 2) for s in (-1, 1)]
cut(shell, port, slot, *vents, *panels)
g.add("body", TAN, soft(shell, 0.0011))
g.add("body", "dark", box((-0.003, 0.050, 0.055), (0.022, 0.086, 0.022)), box((-0.013, 0.118, 0.0555), (0.003, 0.132, 0.010)))
g.add("body", "dark", box((0, 0.243, 0.0615), (0.030, 0.092, 0.011)))
# Long stiffening ledges down both sides, and the screws that hold barrel and stock.
for s in (-1, 1):
    g.add("body", TAN, soft(sweep([(s * 0.0192, -0.100, 0.0650), (s * 0.0192, 0.296, 0.0650)], flat_section(0.0016, 0.0032), up=(1, 0, 0)), 0.0007))
    g.add("body", TAN, soft(sweep([(s * 0.0192, 0.130, 0.0480), (s * 0.0192, 0.296, 0.0480)], flat_section(0.0014, 0.0026), up=(1, 0, 0)), 0.0006))
    for y, z in ((0.096, 0.0725), (0.142, 0.0405), (0.170, 0.0405), (0.160, 0.0725), (-0.086, 0.0410), (-0.050, 0.0725)):
        x = 0.019 if z < 0.066 else 0.0152
        g.add("body", "steel_grey", screw((s * x, y, z), (s, 0, (z - 0.066) * 40 if z > 0.066 else 0), 0.0035, 0.0009, "hex" if y < 0 and s < 0 else "plain"))
# Lips round the ejection port, and the case deflector behind it.
g.add("body", TAN, soft(box((0.0190, 0.050, 0.0672), (0.0026, 0.090, 0.0028)), 0.0008))
wedge = loft([[(0.0180, 0.004, 0.042), (0.0258, 0.004, 0.045), (0.0248, 0.004, 0.064), (0.0180, 0.004, 0.067)], [(0.0180, -0.014, 0.044), (0.0196, -0.014, 0.046), (0.0196, -0.014, 0.062), (0.0180, -0.014, 0.064)]])
g.add("body", TAN, soft(wedge, 0.0012))

# ---------------------------------------------------------------- rails: full length on top, short ones at the front
g.add("body", BLACK, *toothed(BACK + 0.004, FRONT - 0.002, TOP))
for s in (-1, 1):
    side = toothed(0.226, 0.294, 0.0)
    for o in side:
        turn(o, s * 90, "Y")
        move(o, (s * 0.0184, 0, 0.0340))
    g.add("body", BLACK, *side)
g.add("body", BLACK, *toothed(0.150, 0.294, 0.0222, 180, (0, 0, 0.0222)))
# Position numbers along the rail's left shoulder.
for i, y in enumerate((0.000, 0.120)):
    g.add("body", "white_paint", text("T%d" % (6 + i * 12), (-0.0081, y, TOP + 0.0022), 0.0034, (-1, 0, 0), (0, -1, 0), 0.00006))

# ---------------------------------------------------------------- lower receiver: tan polymer
side = prism([(-0.096, 0.0335), (0.128, 0.0335), (0.128, 0.0180), (0.124, -0.0130), (0.036, -0.0060), (0.033, 0.0020),
              (-0.028, 0.0020), (-0.036, -0.0040), (-0.058, -0.0020), (-0.068, 0.0140), (-0.096, 0.0180)], 0.0150)
well = prism([(0.036, 0.0280), (0.126, 0.0280), (0.123, -0.0130), (0.036, -0.0060)], 0.0176)
merge(side, well)
cut(side, box((0, 0.080, -0.004), (0.0262, 0.0775, 0.066)))
g.add("body", TAN, soft(side, 0.0014))
g.add("body", "dark", box((0, 0.080, 0.024), (0.025, 0.074, 0.008)))
for s in (-1, 1):
    # The flared mouth of the well, a raised panel on its side, and the fence round the release.
    g.add("body", TAN, soft(sweep([(s * 0.0170, 0.0365, -0.0052), (s * 0.0170, 0.1225, -0.0125)], flat_section(0.0034, 0.0050), up=(1, 0, 0)), 0.0010))
    g.add("body", TAN, soft(prism([(0.050, 0.0010), (0.112, -0.0045), (0.114, 0.0225), (0.050, 0.0235)], 0.0009, s * 0.0178), 0.0007))
    fence = sweep(smooth_path([(s * 0.0156, 0.020, 0.0245), (s * 0.0156, 0.036, 0.0245), (s * 0.0156, 0.042, 0.0140), (s * 0.0156, 0.036, 0.0050), (s * 0.0156, 0.020, 0.0050)], 4), flat_section(0.0034, 0.0024), up=(1, 0, 0))
    g.add("body", TAN, soft(fence, 0.0007))
    g.add("body", "steel", soft(lathe((s * 0.0148, 0.029, 0.0148), (s * 0.0200, 0.029, 0.0148), [(0, 0.0060), (0.0040, 0.0060), (0.0047, 0.0048)], 18), 0.0006))
    for i in range(3):
        g.add("body", "steel_grey", box((s * 0.0196, 0.029, 0.0124 + i * 0.0024), (0.0008, 0.0080, 0.0009)))
    # Selector on both sides.
    g.add("body", "steel", soft(lathe((s * 0.0146, -0.036, 0.0190), (s * 0.0196, -0.036, 0.0190), [(0, 0.0064), (0.0046, 0.0056)], 16), 0.0007))
    lever = prism([(-0.0392, 0.0165), (-0.0360, 0.0148), (-0.0140, 0.0172), (-0.0112, 0.0198), (-0.0140, 0.0222), (-0.0355, 0.0240), (-0.0398, 0.0210)], 0.0014, s * 0.0196)
    g.add("body", "steel", soft(lever, 0.0008))
    for y, z in ((-0.084, 0.0255), (0.012, 0.0270), (0.110, 0.0260), (-0.052, 0.0100)):
        g.add("body", "steel_grey", screw((s * (0.0176 if y > 0.03 else 0.0149), y, z), (s, 0, 0), 0.0038 if y != 0.012 else 0.0024, 0.0009, "plain"))
    g.add("body", "dark", rod((s * 0.0190, -0.084, 0.0255), (s * 0.0172, -0.084, 0.0255), 0.0015, n=10))
g.add("body", "white_paint", text("S", (-0.01515, -0.052, 0.0215), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00006),
      text("1", (-0.01515, -0.030, 0.0062), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00006))
g.add("body", "red_paint", text("A", (-0.01515, -0.013, 0.0098), 0.0052, (-1, 0, 0), (0, -1, 0), 0.00006), screw((-0.0150, -0.0225, 0.0225), (-1, 0, 0), 0.0013, 0.0002, "plain"))
g.add("body", "dark", text("7.62x51", (-0.01880, 0.081, 0.0150), 0.0055, (-1, 0, 0), (0, -1, 0), 0.00008),
      text("H-20417", (-0.01880, 0.081, 0.0068), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00008))
# Bolt release paddle on the left, above the magazine well.
paddle = prism([(0.036, 0.0180), (0.050, 0.0165), (0.052, 0.0300), (0.046, 0.0330), (0.038, 0.0320)], 0.0016, -0.0188)
g.add("body", "steel", soft(paddle, 0.0008))
for i in range(4):
    g.add("body", "steel_grey", box((-0.0207, 0.044, 0.0200 + i * 0.0026), (0.0008, 0.0100, 0.0010)))
# Trigger guard, wide and squared at the front, and the trigger.
bow = [(0, y, z) for y, z in smooth_path([(-0.030, 0.0030), (-0.0275, -0.0160), (-0.018, -0.0250), (0.004, -0.0270), (0.030, -0.0255), (0.0365, -0.0180), (0.0375, -0.0030)], 5)]
g.add("body", TAN, soft(sweep(bow, flat_section(0.0120, 0.0034)), 0.0010))
g.add("trigger", "steel", trigger(0.0, 0.016, -0.0180, 0.0032))
grip_at = a1_grip(g, TAN + "_stipple", nub=0.0030)

# ---------------------------------------------------------------- bolt, seen in the port, and the handle on the left
carrier = lathe((0.0050, -0.004, 0.0548), (0.0050, 0.094, 0.0548), [(0, 0.0100), (0.064, 0.0104), (0.066, 0.0084), (0.072, 0.0084), (0.074, 0.0104), (0.098, 0.0100)], 20)
g.add("bolt", "bright", soft(carrier, 0.0004))
g.add("bolt", "steel_grey", soft(box((0.0145, 0.062, 0.0520), (0.0032, 0.020, 0.0065)), 0.0008), screw((0.0151, 0.030, 0.0560), (1, 0, 0), 0.0030, 0.0005, "plain"))
g.add("bolt", "steel", soft(box((-0.0165, 0.170, 0.0555), (0.012, 0.014, 0.0070)), 0.0012))
g.add("bolt", "steel", soft(knob((-0.0200, 0.170, 0.0555), (-0.0420, 0.170, 0.0555), 0.0064, 10, 0.0008), 0.0008))
g.add("bolt", "steel_grey", screw((-0.0418, 0.170, 0.0555), (-1, 0, 0), 0.0038, 0.0008, "plain"))

# ---------------------------------------------------------------- magazine: straight steel, 20 rounds
body, plate = magazine(0.0800, 0.0330, 0.1520, depth=0.0372, half=0.0124, ribs=((-0.72, -0.44), (-0.18, 0.10), (0.36, 0.64)), base=0.0080, flare=0.0022)
g.add("magazine", "steel_grey", body)
g.add("magazine", "steel_grey", plate)
for s in (-1, 1):
    g.add("magazine", "steel_grey", soft(box((s * 0.0094, 0.070, 0.0348), (0.0032, 0.056, 0.0058), (0, s * -28, 0)), 0.0006))
    for z in (-0.040, -0.085):
        g.add("magazine", "dark", rod((s * 0.0108, 0.0475, z), (s * 0.0127, 0.0475, z), 0.0017, n=8))
cartridge(g, "magazine", (0.0012, 0.0490, 0.0352), "7.62x51")
cartridge(g, "round", (0.0, 0.0, 0.0), "7.62x51")

# ---------------------------------------------------------------- barrel, gas block, muzzle
g.add("body", "steel", lathe((0, 0.118, BORE), (0, 0.522, BORE), [(0, 0.0140), (0.200, 0.0140), (0.202, 0.0112), (0.236, 0.0112), (0.238, 0.0092), (0.404, 0.0088)], 22))
block = prism([(0.3015, 0.0405), (0.336, 0.0405), (0.339, 0.050), (0.336, 0.0780), (0.330, 0.0885), (0.3015, 0.0885)], 0.0130)
g.add("body", "steel", soft(block, 0.0022, 2))
g.add("body", "steel_grey", knob((0, 0.336, 0.0775), (0, 0.350, 0.0775), 0.0078, 12), rod((0, 0.350, 0.0775), (0, 0.353, 0.0775), 0.0040, n=12))
g.add("body", "steel_grey", soft(box((0.0100, 0.344, 0.0840), (0.0035, 0.008, 0.0110), (0, 35, 0)), 0.001))
g.add("body", "steel_grey", screw((-0.0130, 0.319, 0.0520), (-1, 0, 0), 0.0030, 0.0007, "hex"), screw((0.0130, 0.319, 0.0520), (1, 0, 0), 0.0030, 0.0007, "hex"))
# Lug under the block and a sling swivel.
g.add("body", "steel", soft(prism([(0.306, 0.0410), (0.334, 0.0410), (0.330, 0.0270), (0.314, 0.0270)], 0.0046), 0.001))
g.add("body", "steel_grey", knob((0, 0.512, BORE), (0, 0.522, BORE), 0.0118, 10, 0.0008))
hider = lathe((0, 0.521, BORE), (0, 0.560, BORE), [(0, 0.0112), (0.006, 0.0112), (0.008, 0.0120), (0.036, 0.0116), (0.039, 0.0104), (0.039, 0.0058), (0.012, 0.0058)], 22)
cut(hider, *[turn(bevel(box((0, 0.556, BORE + 0.0115), (0.0046, 0.036, 0.012)), 0.0018, 2), a, "Y", (0, 0, BORE)) for a in (0, 90, 180, 270)])
g.add("body", "steel", soft(hider, 0.0006))
g.add("body", "dark", rod((0, 0.530, BORE), (0, 0.533, BORE), 0.0058, n=16))

# ---------------------------------------------------------------- sights
rear_sight(g, -0.070, TOP + 0.0088, SIGHT, BLACK, hole=0.0052, spread=0.0118, high=0.0005)
front_sight(g, 0.3170, 0.0885, SIGHT, BLACK, post=0.0021)

# ---------------------------------------------------------------- sling sockets
for at in ((-0.019, -0.088, 0.0560), (-0.0192, 0.280, 0.0560)):
    ring, hole = socket(at, (1 if at[0] > 0 else -1, 0, 0))
    g.add("body", "steel", ring)
    g.add("body", "dark", hole)

# ---------------------------------------------------------------- stock: folding, boxy, with a cheek rest
# The hinge: a black collar on the receiver, the knuckle on the right, the release on the left.
g.add("body", BLACK, soft(loft([wall(-0.119, 0.026, 0.0182, 0.079), wall(BACK + 0.001, 0.028, 0.0188, 0.0808)]), 0.0012))
g.add("body", "steel", soft(rod((0.0175, -0.114, 0.030), (0.0175, -0.114, 0.072), 0.0072, n=18), 0.001))
g.add("body", "steel_grey", screw((0.0175, -0.114, 0.0722), (0, 0, 1), 0.0046, 0.0012, "hex"), screw((0.0175, -0.114, 0.0298), (0, 0, -1), 0.0046, 0.0012, "slot"))
g.add("body", "steel_grey", soft(box((-0.0190, -0.112, 0.050), (0.0040, 0.012, 0.024)), 0.0015))


def butt(y, top, low, half):
    return oval((0, y, (top + low) / 2), half, (top - low) / 2, n=24, power=4.6)


spine = loft([butt(-0.118, 0.074, 0.030, 0.0160), butt(-0.140, 0.0745, 0.028, 0.0178), butt(-0.190, 0.0745, 0.024, 0.0180), butt(-0.215, 0.069, 0.022, 0.0160),
              butt(-0.300, 0.069, 0.016, 0.0160), butt(-0.352, 0.071, -0.040, 0.0182), butt(-0.362, 0.077, -0.060, 0.0196), butt(-0.392, 0.078, -0.064, 0.0198)])
# The boot under it: a web from the hinge end back to the toe of the butt, with a small opening.
boot = prism([(-0.150, 0.040), (-0.196, 0.022), (-0.330, -0.052), (-0.356, -0.063), (-0.372, -0.045), (-0.372, 0.040)], 0.0138)
merge(spine, boot)
hole = prism([(-0.246, 0.004), (-0.336, -0.001), (-0.339, -0.040), (-0.322, -0.038)], 0.05)
slit = bevel(box((0, -0.375, 0.010), (0.06, 0.011, 0.066)), 0.0052, 3)
cut(spine, hole, slit)
g.add("body", TAN, soft(spine, 0.0026, 1, 40))
# Adjustable cheek rest: a rounded pad with its two buttons, on posts.
rest = loft([butt(-0.214, 0.083, 0.070, 0.0140), butt(-0.226, 0.092, 0.069, 0.0178), butt(-0.340, 0.093, 0.069, 0.0180), butt(-0.354, 0.086, 0.070, 0.0150)])
g.add("body", TAN, soft(rest, 0.0018, 1, 40))
g.add("body", "dark", box((0, -0.284, 0.0700), (0.0362, 0.128, 0.0024)))
for y in (-0.248, -0.320):
    for s in (-1, 1):
        g.add("body", "steel", soft(lathe((s * 0.0170, y, 0.0800), (s * 0.0205, y, 0.0800), [(0, 0.0056), (0.0030, 0.0056), (0.0035, 0.0042)], 16), 0.0006))
# Length lock button, side ribs and screws.
for s in (-1, 1):
    g.add("body", "steel", soft(box((s * 0.0182, -0.170, 0.048), (0.0030, 0.026, 0.012)), 0.0012))
    g.add("body", TAN, soft(sweep([(s * 0.0176, -0.215, 0.052), (s * 0.0176, -0.340, 0.052)], flat_section(0.0022, 0.0040), up=(1, 0, 0)), 0.0009))
    g.add("body", "steel_grey", screw((s * 0.0196, -0.378, 0.060), (s, 0, 0), 0.0034, 0.0008, "hex"), screw((s * 0.0180, -0.142, 0.048), (s, 0, 0), 0.0030, 0.0007, "hex"))
ring, hole = socket((-0.0196, -0.375, -0.048), (-1, 0, 0))
g.add("body", "steel", ring)
g.add("body", "dark", hole)
# Ribbed rubber butt pad.
pad = loft([butt(-0.3918, 0.079, -0.065, 0.0203), butt(-0.401, 0.079, -0.065, 0.0203), butt(-0.405, 0.074, -0.060, 0.0170)])
cut(pad, *[box((0, -0.405, z), (0.05, 0.004, 0.0032)) for z in (-0.040, -0.018, 0.004, 0.026, 0.048)])
g.add("body", "rubber", soft(pad, 0.0008, 1, 40))

for name, at in {"sight_rear": (0, -0.070, SIGHT), "sight_front": (0, 0.317, SIGHT), "muzzle": (0, 0.560, BORE), "port": (0.020, 0.052, 0.056),
                 "handle": (-0.040, 0.170, 0.056), "grip": grip_at, "guard": (0, 0.205, 0.0135), "load_point": (0, 0.080, -0.072), "trigger_pivot": (0, 0.002, 0.016)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.085, 0), load_rock=8,
         bolt_travel=0.085, locks_open=True, eye_relief=0.22, grip_lean=25, guard_half=0.022)

"""M16A1: triangular handguard, fixed carry handle, birdcage, 30-round magazine. 0.99 m long.

Barrel 508 mm (crown at y 0.600, flash hider to 0.645), butt plate at y -0.345, sight radius 0.50.
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _ar import *

g = Gun("m16")
FRONT = 0.452      # front post
HG0, HG1 = 0.157, 0.425

upper(g)
lower(g, "BG 16-0471", "BURST")
grip_at = a1_grip(g)
load = stanag(g)
carry_handle(g)
barrel_nut(g, UPPER_FRONT, 0.158, 0.0285)
front_base(g, FRONT, 0.0088)

# ---------------------------------------------------------------- barrel and muzzle
g.add("body", "steel", lathe((0, 0.140, BORE), (0, 0.603, BORE), [(0, 0.0125), (0.040, 0.0125), (0.043, 0.0082), (0.343, 0.0082), (0.346, 0.0088), (0.356, 0.0076), (0.463, 0.0076)], 24))
g.add("body", "steel", flash_hider(0.601, 0.645, BORE, 0.0110, 0.0038, 5))
g.add("body", "steel_grey", knob((0, 0.596, BORE), (0, 0.6015, BORE), 0.0104, 8))
g.add("body", "dark", rod((0, 0.610, BORE), (0, 0.6125, BORE), 0.0046, n=18))


# ---------------------------------------------------------------- the triangular handguard
def section(y, s=1.0, grow=0.0):
    """A rounded triangle: flat-ish bottom, broad low corners, narrow crown."""
    corners = [(0.0000, -0.0305), (0.0170, -0.0285), (0.0272, -0.0180), (0.0278, -0.0085), (0.0170, 0.0185), (0.0115, 0.0255), (0.0000, 0.0282)]
    half = smooth_path(corners, 2)
    ring = [(x * s + (grow if x else 0), y, BORE + z * s + math.copysign(grow, z)) for x, z in half]
    ring += [(-x, y, z) for x, y, z in reversed(ring[1:-1])]
    return ring


guard = loft([section(HG0, 0.93), section(HG0 + 0.004, 0.98), section(HG0 + 0.020, 1.0), section(HG1 - 0.060, 0.93), section(HG1 - 0.004, 0.84), section(HG1, 0.80)])
# Cooling slots on the two upper faces and underneath, and the two long flutes low on each side.
vents = []
for i in range(8):
    y = HG0 + 0.040 + i * 0.0262
    for s in (-1, 1):
        vents.append(bevel(box((s * 0.0185, y, BORE + 0.0150), (0.015, 0.0195, 0.0048), (0, s * 62, 0)), 0.0030, 1))
        vents.append(bevel(box((s * 0.0090, y + 0.011, BORE - 0.0300), (0.0050, 0.0195, 0.012)), 0.0028, 1))
cut(guard, *vents)
g.add("body", "polymer", bevel(guard, 0.0008, 1, 40))
for s in (-1, 1):
    for dz, x in ((-0.0125, 0.0262), (-0.0035, 0.0240)):
        rib = sweep([(s * x, HG0 + 0.018, BORE + dz), (s * (x * 0.925), HG1 - 0.060, BORE + dz * 0.93), (s * (x * 0.83), HG1 - 0.012, BORE + dz * 0.84)], round_section(0.0024, 8), up=(0, 0, 1))
        g.add("body", "polymer", bevel(rib, 0.0006, 1))
# The seam between the two halves, along the top and the bottom.
g.add("body", "dark", bevel(box((0, (HG0 + HG1) / 2, BORE - 0.0285), (0.0008, HG1 - HG0 - 0.03, 0.004), (0.4, 0, 0)), 0.0002, 1))
g.add("body", "dark", box((0, (HG0 + HG1) / 2, BORE), (0.022, HG1 - HG0 - 0.02, 0.028)))
g.add("body", "steel_grey", rod((0, HG0, BORE + 0.0215), (0, FRONT - 0.02, BORE + 0.0215), 0.0028, n=10))
# The front cap the guard sits in.
cap = lathe((0, HG1 - 0.002, BORE), (0, HG1 + 0.012, BORE), [(0, 0.0228), (0.006, 0.0228), (0.008, 0.0180), (0.014, 0.0140)], 30)
g.add("body", "steel", bevel(cap, 0.0008, 2, 40))

# ---------------------------------------------------------------- the solid stock
def butt(y, w, top, bottom, power=2.8):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=36, power=power)


stock = loft([butt(-0.0850, 0.0158, 0.0690, 0.0305, 3.0), butt(-0.1000, 0.0172, 0.0700, 0.0255), butt(-0.1500, 0.0180, 0.0690, 0.0055),
              butt(-0.2100, 0.0188, 0.0680, -0.0185), butt(-0.2700, 0.0196, 0.0670, -0.0430), butt(-0.3250, 0.0202, 0.0660, -0.0650), butt(-0.3360, 0.0204, 0.0658, -0.0690)])
# The raised comb line and the hollows moulded into both sides.
cut(stock, *[bevel(prism([(-0.305, -0.030), (-0.305, 0.028), (-0.150, 0.035), (-0.175, 0.012)], 0.004, s * 0.0225), 0.003, 3) for s in (-1, 1)])
g.add("body", "polymer", bevel(stock, 0.0010, 2, 45))
plate = loft([butt(-0.3356, 0.0209, 0.0666, -0.0698), butt(-0.3420, 0.0209, 0.0666, -0.0698), butt(-0.3450, 0.0188, 0.0640, -0.0670)])
g.add("body", "rubber_ribs", bevel(plate, 0.0007, 2))
# The trap door and its button, the two plate screws, the rear sling swivel.
g.add("body", "steel", bevel(box((0, -0.3453, 0.0090), (0.0190, 0.0018, 0.0400)), 0.0008, 2))
g.add("body", "steel_grey", rod((0, -0.3455, 0.0220), (0, -0.3472, 0.0220), 0.0036, n=14), screw((0, -0.3448, 0.0520), (0, -1, 0), 0.0050, 0.0008, "cross"), screw((0, -0.3448, -0.0540), (0, -1, 0), 0.0050, 0.0008, "cross"))
g.add("body", "steel_grey", bevel(box((0, -0.2900, -0.0505), (0.0075, 0.030, 0.0050), (22, 0, 0)), 0.0012, 2), sling_loop((0, -0.2900, -0.0515), 0.026, 0.016, 0.0016))
g.add("body", "steel_grey", *pins([(-0.100, 0.052)], 0.0170, 0.0030, 0.0007))

for name, at in {"sight_rear": (0, -0.0520, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, 0.645, BORE), "port": (0.018, 0.043, 0.052),
                 "handle": (-0.019, 0.022, 0.040), "grip": grip_at, "guard": (0, 0.270, BORE - 0.030), "load_point": load, "trigger_pivot": (0, 0.002, 0.016)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="CATCH", handle_pull=(0, -0.060, 0), bolt_travel=0.070, locks_open=True,
         eye_relief=0.155, peep=0.0072, grip_lean=24, guard_half=0.0272)

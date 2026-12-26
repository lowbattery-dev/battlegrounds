"""Walther MPL: stamped 9x19 submachine gun, long receiver-shroud, side-folding tube stock, straight 32-round magazine."""
# Real gun: 746 mm with the stock out, 462 mm folded, barrel 259 mm, 32 rounds, about 3 kg.
# Here: receiver from y -0.122 to 0.292, muzzle at 0.340, stock butt at -0.370.
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _smg_b import *

g = Gun("mpl")
BORE, SIGHT = 0.054, 0.113
HALF = 0.0172                    # receiver half width
BACK, FRONT, MUZZLE = -0.122, 0.292, 0.340
LOW, HIGH = 0.026, 0.082         # receiver bottom and top
MAG_Y = 0.076


# ---------------------------------------------------------------- receiver and shroud: one long stamped box
shell = loft([section(y, w, lo, hi) for y, w, lo, hi in (
    (BACK, 0.0160, 0.030, 0.079), (BACK + 0.004, HALF, LOW, HIGH), (0.134, HALF, LOW, HIGH),
    (0.140, 0.0168, 0.030, HIGH), (FRONT - 0.004, 0.0168, 0.030, HIGH), (FRONT, 0.0154, 0.033, 0.079))])
cut(shell, rod((0, 0.140, BORE), (0, FRONT + 0.02, BORE), 0.0128, n=24))
# Cooling slots down both sides of the shroud and along its top corners.
cut(shell, *[bevel(box((0, 0.163 + 0.023 * i, BORE - 0.001), (0.06, 0.0150, 0.0085)), 0.0041, 2, 60) for i in range(5)])
for a in (-42, 42):
    cutters = []
    for i in range(4):
        c = box((0, 0.1745 + 0.023 * i, BORE + 0.022), (0.0072, 0.0140, 0.020))
        cutters.append(turn(bevel(c, 0.0034, 2, 60), a, "Y", (0, 0, BORE)))
    cut(shell, *cutters)
# Ejection port (right) and the long slot the cocking handle runs in (left).
cut(shell, box((0.017, 0.052, 0.062), (0.014, 0.052, 0.019)), box((-0.0172, 0.085, 0.070), (0.006, 0.094, 0.0055)))
g.add("body", "steel", bevel(shell, 0.0008, 1))
g.add("body", "dark", box((0, 0.052, 0.055), (0.022, 0.066, 0.022)))
g.add("body", "steel_grey", rod((0, 0.118, BORE), (0, FRONT, BORE), 0.0083, n=24))
# Pressed stiffening panel on each side, and the welded seam along the top.
for s in (-1, 1):
    panel = prism([(-0.108, 0.036), (-0.102, 0.031), (0.012, 0.031), (0.018, 0.036), (0.012, 0.044), (-0.102, 0.044), (-0.108, 0.040)], 0.0008, s * HALF)
    g.add("body", "steel", bevel(panel, 0.0006, 2))
    rib = prism([(0.014, 0.0755), (0.130, 0.0755), (0.133, 0.0775), (0.130, 0.0795), (0.014, 0.0795), (0.011, 0.0775)], 0.0005, s * (HALF - 0.0007))
    g.add("body", "steel", bevel(rib, 0.0004, 1))
g.add("body", "steel", bevel(box((0, 0.06, HIGH - 0.0002), (0.0042, 0.15, 0.0014)), 0.0005, 2))
# Port frame, raised.
for y, z, dy, dz in ((0.052, 0.0732, 0.060, 0.0024), (0.052, 0.0512, 0.060, 0.0024), (0.0232, 0.062, 0.0030, 0.022), (0.0808, 0.062, 0.0030, 0.022)):
    g.add("body", "steel", bevel(box((HALF, y, z), (0.0022, dy, dz)), 0.0006, 2))
# Barrel nut with flats, the muzzle and its bore.
g.add("body", "steel_grey", bevel(knob((0, FRONT - 0.002, BORE), (0, FRONT + 0.016, BORE), 0.0142, 18, 0.0008), 0.0004, 1))
g.add("body", "steel", bevel(pipe((0, FRONT + 0.014, BORE), (0, MUZZLE, BORE), 0.0092, 0.0047, 28, 0.014), 0.0006, 2))
g.add("body", "dark", rod((0, MUZZLE - 0.016, BORE), (0, MUZZLE - 0.013, BORE), 0.0048))
# End cap at the back with its catch button.
g.add("body", "steel_grey", bevel(loft([section(y, w, lo, hi) for y, w, lo, hi in ((BACK - 0.007, 0.0142, 0.035, 0.074), (BACK + 0.0015, 0.0158, 0.031, 0.078))]), 0.0012, 2))
g.add("body", "steel", disc(0, BACK - 0.007, 0.064, 0.0001, 0.0001), bevel(rod((0, BACK - 0.010, 0.066), (0, BACK - 0.006, 0.066), 0.0046), 0.0008, 2))

# ---------------------------------------------------------------- sights
# Rear: a flip aperture between two protecting ears on a low base.
g.add("body", "steel", bevel(prism([(-0.108, 0.080), (-0.062, 0.080), (-0.068, 0.0885), (-0.104, 0.0885)], 0.0118), 0.0008, 2))
for s in (-1, 1):
    ear = prism([(-0.102, 0.086), (-0.074, 0.086), (-0.077, 0.108), (-0.083, 0.1175), (-0.093, 0.1175), (-0.099, 0.108)], 0.0012, s * 0.0118)
    g.add("body", "steel", bevel(ear, 0.0007, 2))
g.add("body", "steel_grey", *peep(-0.087, SIGHT, hole=0.0050, outer=0.0078, thick=0.0028, base=0.0875))
g.add("body", "steel_grey", rod((-0.0130, -0.087, 0.096), (0.0130, -0.087, 0.096), 0.0026, n=14))
g.add("body", "steel_grey", disc(-0.0122, -0.087, 0.096, 0.0048, 0.0022, -1), disc(0.0122, -0.087, 0.096, 0.0048, 0.0022, 1))
# Front: a tall ramp with a hooded post.
ramp = prism([(0.244, 0.080), (0.290, 0.080), (0.288, 0.090), (0.278, 0.099), (0.262, 0.099), (0.250, 0.086)], 0.0072)
g.add("body", "steel", bevel(ramp, 0.0010, 2))
g.add("body", "steel", bevel(ears((0, 0.270, SIGHT - 0.0015), 0.0116, 0.0020, 0.0085, -55, 235, 26), 0.0005, 1))
g.add("body", "steel_grey", rod((0, 0.270, 0.096), (0, 0.270, SIGHT), 0.0017, 0.0013, n=14))

# Pressed ribs low on the shroud, and two rivets on top where the sight bases are welded on.
for s in (-1, 1):
    low = prism([(0.140, 0.0345), (0.270, 0.0345), (0.274, 0.037), (0.270, 0.0395), (0.140, 0.0395), (0.136, 0.037)], 0.0007, s * 0.0167)
    g.add("body", "steel", bevel(low, 0.0005, 1))
    g.add("body", "steel_grey", screw((s * 0.0070, -0.052, HIGH - 0.0012), (0, 0, 1), 0.0024, 0.0010, "plain"), screw((s * 0.0070, 0.232, HIGH - 0.0012), (0, 0, 1), 0.0024, 0.0010, "plain"))

# ---------------------------------------------------------------- cocking handle (does not move when firing)
g.add("handle", "steel_grey", bevel(box((-0.0170, 0.122, 0.070), (0.006, 0.016, 0.0046)), 0.0008, 2))
g.add("handle", "steel_grey", rod((-0.0175, 0.122, 0.070), (-0.0300, 0.122, 0.0735), 0.0032, n=16))
g.add("handle", "steel_grey", bevel(knob((-0.0275, 0.122, 0.0728), (-0.0385, 0.122, 0.0758), 0.0072, 16, 0.0007), 0.0005, 1))
g.add("bolt", "bright", bevel(box((0.0112, 0.050, 0.0605), (0.0090, 0.062, 0.0175)), 0.0016, 2))
g.add("bolt", "steel_grey", bevel(box((0.0154, 0.064, 0.0605), (0.0016, 0.004, 0.012)), 0.0005, 1))

# ---------------------------------------------------------------- magazine well, trigger housing
well = loft([section(y, 0.0158, -0.012, 0.030, 9.0) for y in (MAG_Y - 0.0245, MAG_Y + 0.0245)])
cut(well, box((0, MAG_Y, 0.0), (0.0252, 0.0368, 0.07)))
g.add("body", "steel", bevel(well, 0.0009, 2))
g.add("body", "steel", bevel(loft([section(y, 0.0174, -0.0165, -0.0095, 9.0) for y in (MAG_Y - 0.0265, MAG_Y + 0.0265)]), 0.0012, 2))
# The magazine catch behind the well.
g.add("body", "steel_grey", bevel(prism([(0.040, 0.010), (0.0505, 0.012), (0.050, -0.024), (0.044, -0.030), (0.040, -0.026), (0.044, -0.014)], 0.0055), 0.0009, 2))
# Plastic lower: trigger housing, guard and grip.
housing = prism([(-0.086, 0.030), (-0.082, 0.012), (-0.062, 0.006), (0.030, 0.006), (0.050, 0.014), (0.052, 0.030)], 0.0150)
g.add("body", "polymer", bevel(housing, 0.0022, 3))
g.add("body", "polymer", trigger_guard(-0.030, 0.040, 0.010, drop=0.038, width=0.0115, thick=0.0036))
handgrip = grip((-0.035, 0.012), lean=15, length=0.098, width=0.0158, depth=0.0218, swell=1.05, power=2.8, fingers=3)
g.add("body", "polymer_stipple", handgrip)
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0158, -0.050, -0.030), (s, 0, 0), 0.0036, 0.0008, "slot"))
g.add("trigger", "steel_grey", trigger())

# Selector over the grip: lever, spindle and the three marks.
for s in (-1, 1):
    g.add("body", "steel_grey", disc(s * HALF, -0.030, 0.0375, 0.0065, 0.0022, s))
    lever = prism([(-0.034, 0.0405), (-0.0295, 0.0425), (-0.006, 0.0350), (-0.006, 0.0305), (-0.012, 0.0300), (-0.032, 0.0340)], 0.0013, s * (HALF + 0.0028))
    g.add("body", "steel_grey", bevel(lever, 0.0007, 2))
    g.add("body", "white_paint", marks("E", s * (HALF + 0.0001), -0.004, 0.0465), marks("S", s * (HALF + 0.0001), -0.052, 0.0375))
    g.add("body", "red_paint", marks("D", s * (HALF + 0.0001), -0.017, 0.0490))
g.add("body", "dark", marks("MPL  9x19  37516", -HALF - 0.00005, -0.050, 0.056, 0.0052))
# Pins and rivets along the joints.
g.add("body", "steel_grey", *pins([(-0.112, 0.048), (-0.068, 0.019), (0.034, 0.019), (0.062, 0.036), (0.090, 0.036), (0.132, 0.040)], HALF - 0.001, 0.0028, 0.0010))
g.add("body", "steel_grey", screw((-HALF, 0.284, 0.040), (-1, 0, 0), 0.003, 0.0008, "hex"), screw((HALF, 0.284, 0.040), (1, 0, 0), 0.003, 0.0008, "hex"))
# Sling loops.
g.add("body", "steel_grey", sling_loop((-HALF + 0.001, 0.254, 0.040), wide=0.020, tall=0.009, side=True))
g.add("body", "steel_grey", sling_loop((-HALF + 0.001, -0.100, 0.060), wide=0.018, tall=0.008, side=True))

# ---------------------------------------------------------------- side-folding stock, opened
for s in (-1, 1):
    g.add("body", "steel_grey", bevel(box((s * 0.0118, BACK - 0.006, 0.0395), (0.007, 0.013, 0.017)), 0.0012, 2))
g.add("body", "steel_grey", bevel(rod((0.0135, BACK - 0.012, 0.028), (0.0135, BACK - 0.012, 0.056), 0.0052), 0.0008, 2))
g.add("body", "paint_black", tube([(0.004, BACK - 0.004, 0.052), (0.004, -0.150, 0.052), (0.004, -0.250, 0.048), (0.004, -0.362, 0.040)], 0.0058))
g.add("body", "paint_black", tube([(0.004, BACK - 0.004, 0.028), (0.004, -0.155, 0.026), (0.004, -0.250, -0.006), (0.004, -0.362, -0.052)], 0.0058))
butt = prism([(-0.356, 0.052), (-0.368, 0.050), (-0.374, -0.010), (-0.370, -0.064), (-0.358, -0.064), (-0.362, -0.008)], 0.0150)
g.add("body", "paint_black", bevel(butt, 0.0030, 3))
for z in (0.030, 0.012, -0.006, -0.024, -0.042):
    g.add("body", "rubber", bevel(box((0.0, -0.3725, z), (0.026, 0.0035, 0.0065)), 0.0012, 2))

# ---------------------------------------------------------------- magazine
body, plate = magazine(MAG_Y, 0.032, 0.232, depth=0.0176, half=0.0118, ribs=((-0.52, -0.16), (0.16, 0.52)))
g.add("magazine", "steel", body)
g.add("magazine", "steel_grey", plate)
g.add("magazine", "dark", *[rod((-0.01195, MAG_Y - 0.0145, -0.045 - 0.026 * i), (-0.0110, MAG_Y - 0.0145, -0.045 - 0.026 * i), 0.0022, n=10) for i in range(6)])
cartridge(g, "magazine", (0.0015, MAG_Y - 0.0150, 0.0345), "9mm")
cartridge(g, "round", (0, 0, 0), "9mm")

for name, at in {"sight_rear": (0, -0.087, SIGHT), "sight_front": (0, 0.270, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.019, 0.052, 0.063),
                 "handle": (-0.038, 0.122, 0.076), "grip": (0, -0.048, -0.032), "guard": (0, 0.190, 0.030), "load_point": (0, MAG_Y, -0.120),
                 "trigger_pivot": (0, 0.002, 0.015)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.070, 0), load_way=(0, 0, -1),
    bolt_travel=0.040, locks_open=False, eye_relief=0.21, grip_lean=15, guard_half=0.0170, flash=0.6, brass=1, hold_offset=(0, -0.080, 0.012))

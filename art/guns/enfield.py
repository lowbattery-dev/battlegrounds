"""The prototype British bullpup (XL64 family): stamped steel receiver, high iron sights, green furniture. 0.77 m long."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _bullpup import *

# Real gun: about 770 mm long, 4.85/5.56 mm barrel near 520 mm. The trigger face is 365 mm ahead of the butt.
BUTT, MUZZLE = -0.365, 0.405
BORE, SIGHT = 0.060, 0.162
REAR, FRONT = -0.100, 0.232
W = 0.0215                         # half the width of the receiver

SURFACES["enfield_grip"] = dict(SURFACES["polymer_green_checker"], wear=0.15)

g = Gun("enfield")

# ---------------------------------------------------------------- receiver: a folded steel box from butt to handguard
side = [(-0.346, 0.020), (-0.346, 0.090), (-0.335, 0.096), (0.085, 0.096), (0.096, 0.086), (0.096, 0.030), (0.074, 0.016), (-0.200, 0.016), (-0.226, 0.020)]
shell = prism(side, W)
port = box((W, -0.152, 0.064), (0.016, 0.072, 0.025))
bevel(port, 0.004, 3)
slot = box((W, -0.012, 0.0700), (0.014, 0.112, 0.0090))
bevel(slot, 0.0034, 3)
presses = []
for s in (-1, 1):
    for y, z, ly, lz in ((-0.285, 0.055, 0.080, 0.034), (-0.050, 0.040, 0.110, 0.015)):
        p = box((s * (W + 0.0006), y, z), (0.0038, ly, lz))
        presses.append(bevel(p, 0.0060, 3))
cut(shell, port, slot, box((0, -0.145, 0.018), (0.0245, 0.068, 0.020)), *presses)
g.add("body", "steel", bevel(shell, 0.0022, 1))
g.add("body", "dark", box((0, -0.140, 0.064), (0.030, 0.105, 0.022)), box((0.0170, -0.012, 0.070), (0.004, 0.106, 0.0085)))
# The pressed bead along the top fold, spot welds, rivets and the two take-down pins.
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * (W + 0.0002), -0.130, 0.0855), (0.0022, 0.400, 0.0040)), 0.0009, 1))
    for y in (-0.318, -0.262, -0.206, -0.092, -0.030, 0.034, 0.078):
        g.add("body", "steel", rod((s * (W - 0.001), y, 0.0915), (s * (W + 0.0007), y, 0.0915), 0.0021, 0.0016, n=10))
    for y, z, r in ((0.074, 0.040, 0.0064), (-0.212, 0.040, 0.0064), (-0.098, 0.028, 0.0038), (-0.330, 0.038, 0.0040), (-0.330, 0.074, 0.0040)):
        g.add("body", "steel_grey", screw((s * W, y, z), (s, 0, 0), r, 0.0018, "plain"), rod((s * (W + 0.0016), y, z), (s * (W + 0.0024), y, z), r * 0.42, n=8))
# Ejection port dust cover, hanging open under the port, and the case deflector.
g.add("body", "steel", bevel(box((W + 0.0028, -0.150, 0.0465), (0.0024, 0.074, 0.0085), (0, -22, 0)), 0.0008, 1))
g.add("body", "steel_grey", rod((W + 0.0012, -0.188, 0.0505), (W + 0.0012, -0.112, 0.0505), 0.0016, n=10))
g.add("body", "polymer", bevel(prism([(-0.198, 0.050), (-0.190, 0.050), (-0.190, 0.078), (-0.196, 0.078), (-0.204, 0.064)], 0.0028, W + 0.0022), 0.0010, 2))
# Left side: change lever, bolt release, and the markings.
g.add("body", "steel_grey", screw((-W, -0.192, 0.066), (-1, 0, 0), 0.0075, 0.0022, "plain"))
g.add("body", "steel_grey", bevel(prism([(-0.196, 0.0625), (-0.160, 0.0635), (-0.157, 0.0675), (-0.160, 0.0712), (-0.196, 0.0700)], 0.0018, -W - 0.0038), 0.0010, 2))
g.add("body", "white_paint", text("A    R", (-W - 0.0001, -0.176, 0.080), 0.0068, (-1, 0, 0), (0, -1, 0), 0.00006))
g.add("body", "white_paint", text("XE 85 0417  4.85", (-W - 0.0001, -0.245, 0.030), 0.0052, (-1, 0, 0), (0, -1, 0), 0.00006))
g.add("body", "steel", bevel(prism([(-0.090, 0.049), (-0.060, 0.049), (-0.056, 0.058), (-0.064, 0.064), (-0.092, 0.060)], 0.0035, -W - 0.0025), 0.0014, 2))
for i in range(4):
    g.add("body", "steel_grey", bevel(box((-W - 0.0062, -0.084 + i * 0.0055, 0.056), (0.0014, 0.0022, 0.009)), 0.0004, 1))

# Butt: a tall rubber pad on a steel end plate.
g.add("body", "steel", bevel(hull([(-0.350, 0.0232, 0.098, -0.028), (-0.343, 0.0232, 0.098, -0.026)]), 0.0012, 2))
pad = hull([(BUTT, 0.0205, 0.096, -0.040), (BUTT + 0.004, 0.0242, 0.101, -0.046), (-0.350, 0.0240, 0.100, -0.045)])
cut(pad, *[box((0, BUTT, -0.030 + 0.0125 * i), (0.07, 0.0042, 0.0042)) for i in range(10)])
g.add("body", "rubber", bevel(pad, 0.0012, 2))
# The lower brace behind the magazine that carries the sling.
brace = prism([(-0.346, 0.022), (-0.212, 0.022), (-0.226, 0.010), (-0.300, -0.012), (-0.346, -0.026)], 0.0140)
cut(brace, prism([(-0.332, 0.012), (-0.262, 0.012), (-0.332, -0.012)], 0.05))
g.add("body", "steel", bevel(brace, 0.0022, 2))
g.add("body", "steel_grey", loop((-0.0140, -0.318, -0.016), -1, 0.028, 0.014))
# Cheek piece on top of the butt.
cheek = hull([(-0.336, 0.0170, 0.104, 0.092), (-0.326, 0.0222, 0.112, 0.076), (-0.255, 0.0232, 0.112, 0.074), (-0.232, 0.0225, 0.108, 0.076), (-0.215, 0.0170, 0.100, 0.090)])
g.add("body", "polymer_green", bevel(cheek, 0.0016, 2))
for y in (-0.315, -0.245):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0230, y, 0.090), (s, 0, 0), 0.0035, 0.0012, "slot"))

# Magazine housing and catch.
housing = prism([(-0.192, 0.022), (-0.096, 0.022), (-0.098, -0.008), (-0.186, -0.008)], 0.0168)
cut(housing, box((0, -0.143, 0.006), (0.0248, 0.070, 0.06)))
g.add("body", "steel", bevel(housing, 0.0016, 2))
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * 0.0172, -0.142, 0.001), (0.0018, 0.078, 0.006)), 0.0007, 1))
g.add("body", "steel_grey", screw((-0.0176, -0.108, 0.010), (-1, 0, 0), 0.0058, 0.0030, "slot"))

# ---------------------------------------------------------------- the high sight mount and the iron sights
for y0, y1 in ((-0.132, -0.090), (0.012, 0.050)):
    foot = prism([(y0 - 0.006, 0.094), (y1 + 0.006, 0.094), (y1 - 0.004, 0.128), (y0 + 0.004, 0.128)], 0.0092)
    cut(foot, prism([(y0 + 0.012, 0.100), (y1 - 0.012, 0.100), (y1 - 0.015, 0.119), (y0 + 0.015, 0.119)], 0.05))
    g.add("body", "steel", bevel(foot, 0.0014, 2))
    for s in (-1, 1):
        g.add("body", "steel_grey", rod((s * 0.0085, (y0 + y1) / 2 - 0.012, 0.099), (s * 0.0102, (y0 + y1) / 2 - 0.012, 0.099), 0.0030, n=10),
              rod((s * 0.0085, (y0 + y1) / 2 + 0.012, 0.099), (s * 0.0102, (y0 + y1) / 2 + 0.012, 0.099), 0.0030, n=10))
g.add("body", "steel_grey", screw((0, -0.1342, 0.108), (0, -0.96, 0.28), 0.0042, 0.0012, "slot"), screw((0, -0.1305, 0.121), (0, -0.96, 0.28), 0.0028, 0.0009, "hex"))
beam = prism([(-0.136, 0.1255), (0.056, 0.1255), (0.050, 0.1345), (-0.130, 0.1345)], 0.0104)
cut(beam, *[box((0, -0.060 + 0.012 * i, 0.1345), (0.03, 0.0045, 0.004)) for i in range(8)])
g.add("body", "steel", bevel(beam, 0.0010, 1))
# Rear sight: an aperture between two wings on a windage block.
g.add("body", "steel", bevel(box((0, REAR, 0.1385), (0.0225, 0.022, 0.0095)), 0.0014, 2))
g.add("body", "steel", *peep(REAR, SIGHT, 0.0036, 0.0076, 0.0046, base=0.140))
for s in (-1, 1):
    wing = prism([(REAR - 0.013, 0.141), (REAR + 0.013, 0.141), (REAR + 0.008, 0.166), (REAR - 0.004, 0.171), (REAR - 0.011, 0.163)], 0.0016, s * 0.0114)
    g.add("body", "steel", bevel(wing, 0.0007, 1))
g.add("body", "steel_grey", knob((0.0130, REAR, 0.1395), (0.0205, REAR, 0.1395), 0.0066, 14))
# Front sight: a tower standing on the gas block, a post between two ears.
tower = prism([(FRONT - 0.022, 0.085), (FRONT + 0.018, 0.085), (FRONT + 0.008, 0.138), (FRONT - 0.008, 0.138)], 0.0072)
cut(tower, prism([(FRONT - 0.009, 0.100), (FRONT + 0.006, 0.100), (FRONT + 0.001, 0.124), (FRONT - 0.005, 0.124)], 0.05))
g.add("body", "steel", bevel(tower, 0.0015, 2))
g.add("body", "steel", bevel(box((0, FRONT, 0.1390), (0.019, 0.018, 0.0070)), 0.0012, 2))
g.add("body", "steel", *front_post(FRONT, SIGHT, 0.141, 0.0011, 0.0112, 0.009, "ears"))
g.add("body", "white_paint", rod((0, FRONT - 0.0012, SIGHT - 0.0024), (0, FRONT - 0.0016, SIGHT - 0.0024), 0.0008, n=10))

# ---------------------------------------------------------------- handguard, gas system, barrel and flash hider
guard = hull([(0.096, 0.0245, 0.068, 0.020), (0.106, 0.0270, 0.070, 0.019), (0.180, 0.0262, 0.070, 0.023), (0.200, 0.0235, 0.068, 0.029)])
grip_cuts = [line([(y, 0.022), (y, 0.052)], s * 0.0270, 0.0052, 0.0022) for y in (0.116, 0.129, 0.142, 0.155, 0.168) for s in (-1, 1)]
cut(guard, *grip_cuts)
g.add("body", "polymer_green", bevel(guard, 0.0013, 1, 34))
upper = hull([(0.096, 0.0200, 0.099, 0.069), (0.104, 0.0232, 0.103, 0.069), (0.182, 0.0220, 0.101, 0.069), (0.198, 0.0180, 0.095, 0.069)])
vents = [box((s * 0.022, y, 0.087), (0.018, 0.0085, 0.014), (20, 0, 0)) for y in (0.116, 0.134, 0.152, 0.170) for s in (-1, 1)]
for v in vents:
    bevel(v, 0.0032, 2)
cut(upper, *vents)
g.add("body", "polymer_green", bevel(upper, 0.0012, 1, 34))
g.add("body", "dark", box((0, 0.143, 0.085), (0.028, 0.070, 0.016)))
g.add("body", "steel", rod((0, 0.100, 0.085), (0, 0.232, 0.085), 0.0068, n=18))
g.add("body", "steel", bevel(hull([(0.199, 0.0215, 0.096, 0.036), (0.209, 0.0200, 0.092, 0.040)]), 0.0012, 2))
block = prism([(0.212, 0.048), (0.254, 0.048), (0.256, 0.070), (0.250, 0.094), (0.214, 0.094)], 0.0105)
g.add("body", "steel", bevel(block, 0.0026, 2))
g.add("body", "steel_grey", knob((0, 0.254, 0.084), (0, 0.268, 0.084), 0.0085, 10, 0.0012))
g.add("body", "steel_grey", screw((-0.0105, 0.233, 0.070), (-1, 0, 0), 0.0036, 0.001, "plain"), screw((0.0105, 0.233, 0.070), (1, 0, 0), 0.0036, 0.001, "plain"))
g.add("body", "steel", lathe((0, 0.090, BORE), (0, 0.360, BORE), [(0, 0.0120), (0.120, 0.0120), (0.122, 0.0094), (0.270, 0.0088)], 18))
g.add("body", "steel", lathe((0, 0.318, BORE), (0, 0.338, BORE), [(0, 0.0092), (0, 0.0122), (0.020, 0.0122), (0.020, 0.0092)], 20))
g.add("body", "steel", flash_hider(0.350, MUZZLE, BORE, 0.0112, 0.0036, 5))
g.add("body", "dark", rod((0, 0.366, BORE), (0, 0.392, BORE), 0.0052, n=16))
g.add("body", "steel_grey", loop((-0.0118, 0.292, BORE - 0.004), -1, 0.022, 0.012))

# ---------------------------------------------------------------- grip, the big guard, safety and trigger
g.add("body", "polymer_green", grip((-0.032, 0.020), 17, 0.112, 0.0148, 0.0228, 1.05, 2.8, fingers=3))
for s in (-1, 1):
    g.add("body", "enfield_grip", bevel(prism([(-0.044, -0.006), (-0.022, -0.008), (-0.042, -0.072), (-0.064, -0.070)], 0.0010, s * 0.01535), 0.0006, 1))
bow = smooth_path([(0.078, 0.020), (0.074, -0.012), (0.064, -0.048), (0.046, -0.078), (0.018, -0.092), (-0.030, -0.092), (-0.058, -0.088)], 4)
g.add("body", "polymer_green", bevel(sweep([(0, y, z) for y, z in bow], flat_section(0.0170, 0.0058)), 0.0018, 2))
g.add("body", "polymer_green", bevel(box((0, -0.060, -0.088), (0.0300, 0.030, 0.011), (-12, 0, 0)), 0.0032, 2))
g.add("body", "steel", bevel(prism([(-0.050, 0.020), (0.090, 0.020), (0.082, 0.010), (-0.040, 0.010)], 0.0135), 0.0020, 2))
g.add("body", "steel_grey", rod((-0.0185, 0.030, 0.014), (0.0165, 0.030, 0.014), 0.0052, n=16))
g.add("body", "red_paint", rod((-0.0184, 0.030, 0.014), (-0.0196, 0.030, 0.014), 0.0046, n=16))
g.add("trigger", "steel_grey", trigger(0.0, 0.016, -0.020, 0.0036))

# ---------------------------------------------------------------- cocking handle on the right, and the bolt
g.add("handle", "steel_grey", bevel(box((0.0208, 0.030, 0.070), (0.0060, 0.026, 0.0072)), 0.0012, 2))
curl = smooth_path([(0.022, 0.034, 0.070), (0.031, 0.034, 0.071), (0.037, 0.031, 0.076), (0.039, 0.027, 0.084)], 4)
g.add("handle", "steel_grey", bevel(sweep(curl, round_section(0.0046, 10), up=(0, 1, 0)), 0.0012, 1))
g.add("handle", "polymer", bevel(rod((0.0385, 0.0278, 0.081), (0.0398, 0.0245, 0.0905), 0.0066, n=16), 0.0022, 2))
g.add("bolt", "bright", bevel(box((0.0136, -0.136, 0.064), (0.0075, 0.066, 0.0200)), 0.0024, 2))
g.add("bolt", "steel_grey", bevel(box((0.0170, -0.124, 0.067), (0.0022, 0.028, 0.0046)), 0.0007, 1))
g.add("bolt", "steel_grey", rod((0.0160, -0.156, 0.061), (0.0188, -0.156, 0.061), 0.0032, n=12))

# ---------------------------------------------------------------- magazine: curved steel, ribbed
MAG = dict(y=-0.143, z_top=0.036, length=0.176, curve=0.36, lean=1.0)
shell, plate = magazine(depth=0.0308, half=0.0114, ribs=((-0.62, -0.24), (0.18, 0.56)), base=0.008, flare=0.0016, **MAG)
g.add("magazine", "steel", shell)
g.add("magazine", "steel_grey", plate)
g.add("magazine", "steel_grey", bevel(box((0, -0.1125, 0.000), (0.009, 0.0045, 0.009)), 0.001, 1))
cartridge(g, "magazine", (0.0012, -0.170, 0.039), "5.56")
cartridge(g, "round", (0, 0, 0), "5.56")

load = magazine_end(MAG["y"], MAG["z_top"], MAG["length"], MAG["curve"], MAG["lean"], t=0.120)
for name, at in {"sight_rear": (0, REAR, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.027, -0.150, 0.064),
                 "handle": (0.038, 0.028, 0.079), "grip": (0, -0.048, -0.032), "guard": (0, 0.150, 0.021), "load_point": (0, load[0], load[1]),
                 "trigger_pivot": (0, 0.002, 0.016)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_RIGHT", handle_by_left=True, handle_pull=(0, -0.078, 0), load_rock=10,
    bolt_travel=0.055, locks_open=True, eye_relief=0.19, grip_lean=17, guard_half=0.0268, **HIP)

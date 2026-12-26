"""Galil: milled AK-type receiver, 35-round curved magazine, upturned cocking handle, folding tubular stock. 0.98 m long.

Real sizes used: overall 0.979 m with the stock out (butt at y -0.340, muzzle 0.640), barrel 0.460 m, sight radius 0.475 m,
sights 60 mm above the bore, receiver 34 mm wide, magazine 62 mm front to back and 23 mm wide on a 0.40 m curve.
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *
import _ak

g = Gun("galil")
BORE = 0.052
SIGHT = 0.112
REAR, FRONT = -0.088, 0.388
MUZZLE = 0.640
TUBE = 0.0815
HALF = 0.0170

# ---------------------------------------------------------------- receiver, cover, controls
_ak.receiver(g, HALF)
_ak.top_cover(g, ribs=(), h=0.0290)
# The cover's flat spine and the flutes pressed beside it.
g.add("body", "steel", bevel(prism([(-0.070, 0.0855), (0.082, 0.0855), (0.078, 0.0892), (-0.066, 0.0892)], 0.0058), 0.0008, 2))
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * 0.0128, -0.030, 0.0776), (0.0016, 0.076, 0.0030), (0, s * -38, 0)), 0.0006, 1))
_ak.selector(g, HALF)
_ak.rivets(g, ((-0.086, 0.024, 0.0030), (0.134, 0.026, 0.0032), (0.149, 0.046, 0.0029), (0.030, 0.021, 0.0022), (-0.004, 0.021, 0.0022), (0.052, 0.0215, 0.0020)), HALF)
# The second selector, a thumb lever on the left above the grip, with its marks.
g.add("body", "steel_grey", rod((-HALF + 0.0004, -0.046, 0.034), (-HALF - 0.0035, -0.046, 0.034), 0.0060, n=18))
g.add("body", "steel", bevel(prism([(-0.050, 0.037), (-0.042, 0.0385), (-0.024, 0.028), (-0.022, 0.0235), (-0.028, 0.022), (-0.047, 0.0305)], 0.0013, -HALF - 0.0042), 0.0007, 2))
g.add("body", "white_paint", text("S", (-HALF - 0.00005, -0.028, 0.0440), 0.0058, (-1, 0, 0), (0, -1, 0), 0.00005), text("A", (-HALF - 0.00005, -0.012, 0.0340), 0.0058, (-1, 0, 0), (0, -1, 0), 0.00005),
      text("R", (-HALF - 0.00005, -0.014, 0.0210), 0.0058, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "white_paint", text("KA 2971", (-HALF - 0.00005, 0.038, 0.0500), 0.0054, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "steel", bevel(prism([(0.040, 0.0180), (0.118, 0.0180), (0.112, 0.0235), (0.046, 0.0235)], 0.0009, -HALF - 0.0004), 0.0005, 1))
g.add("body", "steel_grey", screw((-HALF, 0.140, 0.034), (-1, 0, 0), 0.0050, 0.0012, "hex"))

# ---------------------------------------------------------------- rear sight: a flip peep on the back of the cover
g.add("body", "steel", bevel(prism([(-0.102, 0.070), (-0.074, 0.070), (-0.076, 0.0920), (-0.082, 0.0965), (-0.096, 0.0965), (-0.102, 0.0900)], 0.0096), 0.0012, 2))
g.add("body", "steel_grey", rod((-0.0112, REAR, 0.0962), (0.0112, REAR, 0.0962), 0.0030, n=14))
g.add("body", "steel_grey", *peep(REAR, SIGHT, 0.0038, 0.0076, 0.0032, 0.096))
# The second leaf, folded flat forwards.
g.add("body", "steel_grey", bevel(box((0, -0.0745, 0.0946), (0.0090, 0.0150, 0.0030)), 0.0008, 2))
for s in (-1, 1):
    wall = prism([(-0.100, 0.088), (-0.076, 0.088), (-0.080, 0.106), (-0.084, 0.1120), (-0.092, 0.1120), (-0.099, 0.101)], 0.0016, s * 0.0116)
    g.add("body", "steel", bevel(wall, 0.0009, 2))
    g.add("body", "steel_grey", screw((s * 0.0132, -0.088, 0.0962), (s, 0, 0), 0.0034, 0.0008))

# ---------------------------------------------------------------- handguard, gas tube, barrel
def guard(y, w, top, bottom, power=3.0):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=32, power=power)
lower = loft([guard(0.1680, 0.0196, 0.0625, 0.0180), guard(0.1760, 0.0228, 0.0630, 0.0130), guard(0.2600, 0.0232, 0.0630, 0.0130), guard(0.3200, 0.0212, 0.0625, 0.0180), guard(0.3280, 0.0196, 0.0615, 0.0210)])
cuts = []
# Finger ribs: grooves run along both sides and under.
for z in (0.0245, 0.0345, 0.0445):
    for s in (-1, 1):
        cuts.append(sweep([(s * 0.0236, y, z) for y in (0.180, 0.188, 0.306, 0.314)], [(0.0016, -0.0024), (-0.0016, -0.0017), (-0.0016, 0.0017), (0.0016, 0.0024)]))
cut(lower, *cuts)
g.add("body", "polymer", bevel(lower, 0.0008, 1, 40))
upper = loft([oval((0, y, TUBE), w, h, n=28, power=2.6) for y, w, h in ((0.176, 0.0150, 0.0165), (0.183, 0.0168, 0.0182), (0.300, 0.0166, 0.0180), (0.322, 0.0150, 0.0160))])
cuts = [box((0, 0.25, 0.0535), (0.06, 0.2, 0.020))]
for i in range(4):
    for s in (-1, 1):
        cuts.append(bevel(box((s * 0.0165, 0.205 + i * 0.030, TUBE + 0.006), (0.010, 0.019, 0.0056)), 0.0026, 2))
cut(upper, *cuts)
g.add("body", "polymer", bevel(upper, 0.0008, 1, 40))
for i in range(4):
    for s in (-1, 1):
        g.add("body", "dark", box((s * 0.0118, 0.205 + i * 0.030, TUBE + 0.006), (0.0008, 0.017, 0.0048)))
for y0, y1 in ((0.1625, 0.1730), (0.3260, 0.3400)):
    g.add("body", "steel", bevel(loft([guard(y0, 0.0214, 0.0632, 0.0165), guard(y1, 0.0208, 0.0628, 0.0172)]), 0.0008, 2))
# The trunnion block over the chamber, where the cover ends and the gas tube starts.
trunnion = prism([(0.092, 0.058), (0.166, 0.058), (0.166, 0.0925), (0.152, 0.0975), (0.118, 0.0975), (0.104, 0.0890), (0.092, 0.0860)], 0.0132)
g.add("body", "steel", bevel(trunnion, 0.0030, 3))
g.add("body", "steel_grey", *pins([(0.136, 0.0760)], 0.0131, 0.0042, 0.0010), *pins([(0.112, 0.0690), (0.156, 0.0690)], 0.0131, 0.0028, 0.0007))
g.add("body", "steel", bevel(rod((0, 0.160, TUBE), (0, 0.180, TUBE), 0.0150, n=24), 0.001, 2))
g.add("body", "steel", rod((0, 0.318, TUBE), (0, 0.370, TUBE), 0.0090))
g.add("body", "steel", lathe((0, 0.150, BORE), (0, 0.595, BORE), [(0, 0.0118), (0.020, 0.0118), (0.022, 0.0096), (0.190, 0.0092), (0.270, 0.0080), (0.445, 0.0080)], 24))
g.add("body", "steel_grey", screw((-0.0212, 0.333, 0.040), (-1, 0, 0), 0.0036, 0.001, "plain"), screw((0.0212, 0.333, 0.040), (1, 0, 0), 0.0036, 0.001, "plain"))

# ---------------------------------------------------------------- gas block carrying the hooded front sight
block = prism([(0.362, 0.040), (0.404, 0.040), (0.408, 0.052), (0.406, 0.0880), (0.398, 0.0940), (0.368, 0.0940), (0.362, 0.0880)], 0.0104)
g.add("body", "steel", bevel(block, 0.0024, 3))
g.add("body", "steel", rod((0, 0.362, BORE), (0, 0.406, BORE), 0.0130))
g.add("body", "steel_grey", bevel(rod((0, 0.406, 0.0790), (0, 0.416, 0.0790), 0.0062, n=16), 0.001, 2))
g.add("body", "steel_grey", screw((-0.0103, 0.385, 0.068), (-1, 0, 0), 0.0034, 0.0008, "plain"), screw((0.0103, 0.385, 0.068), (1, 0, 0), 0.0034, 0.0008, "plain"))
g.add("body", "steel", bevel(box((0, FRONT, 0.0960), (0.0150, 0.0160, 0.0060)), 0.0012, 2))
g.add("body", "steel_grey", rod((0, FRONT, 0.096), (0, FRONT, SIGHT), 0.0019, 0.0016, n=12))
g.add("body", "steel", bevel(ears((0, FRONT, SIGHT - 0.0010), 0.0124, 0.0026, 0.0130, -50, 230, 28), 0.0005, 1))
for s in (-1, 1):
    g.add("body", "steel", bevel(prism([(FRONT - 0.0065, 0.094), (FRONT + 0.0065, 0.094), (FRONT + 0.0060, 0.105), (FRONT - 0.0060, 0.105)], 0.0015, s * 0.0078), 0.0006, 1))
# Bayonet lug and sling loop under the barrel.
g.add("body", "steel", bevel(rod((0, 0.512, BORE), (0, 0.532, BORE), 0.0110, n=20), 0.0008, 2))
g.add("body", "steel", bevel(prism([(0.508, BORE - 0.008), (0.536, BORE - 0.008), (0.530, BORE - 0.019), (0.514, BORE - 0.019)], 0.0040), 0.0012, 2))
g.add("body", "steel_grey", _ak.loop([(-0.0100, 0.350, 0.046), (-0.0230, 0.350, 0.042), (-0.0250, 0.350, 0.026), (-0.0180, 0.350, 0.018), (-0.0080, 0.350, 0.024)]))
# Flash hider with its slots.
hider = lathe((0, 0.588, BORE), (0, MUZZLE, BORE), [(0, 0.0095), (0.006, 0.0095), (0.008, 0.0112), (0.048, 0.0112), (0.052, 0.0100), (0.052, 0.0062), (0.012, 0.0056)], 28)
for i in range(6):
    slot = bevel(box((0, 0.620, BORE + 0.0095), (0.0030, 0.0280, 0.0100)), 0.0014, 2)
    cut(hider, turn(slot, 60 * i + 30, "Y", (0, 0, BORE)))
g.add("body", "steel", bevel(hider, 0.0005, 1))
g.add("body", "dark", rod((0, 0.595, BORE), (0, 0.610, BORE), 0.0050, n=16))

# ---------------------------------------------------------------- folding stock: two tubes, hinge and curved butt
g.add("body", "steel", bevel(box((0, -0.1125, 0.0370), (0.0330, 0.0180, 0.0500)), 0.0030, 3))
g.add("body", "steel_grey", bevel(rod((-0.0130, -0.1180, 0.0080), (-0.0130, -0.1180, 0.0660), 0.0058, n=16), 0.0012, 2))
g.add("body", "steel_grey", screw((-0.0130, -0.1180, 0.0660), (0, 0, 1), 0.0046, 0.001, "hex"))
g.add("body", "steel_grey", bevel(box((0.0150, -0.1150, 0.0400), (0.0080, 0.0100, 0.0180)), 0.0020, 2))
top = smooth_path([(0, -0.118, 0.0480), (0, -0.160, 0.0440), (0, -0.240, 0.0410), (0, -0.318, 0.0370), (0, -0.330, 0.0300)], 5)
g.add("body", "paint_black", sweep(top, round_section(0.0086, 14), up=(1, 0, 0)))
strut = smooth_path([(0, -0.118, 0.0160), (0, -0.160, 0.0000), (0, -0.240, -0.0360), (0, -0.318, -0.0700), (0, -0.330, -0.0760)], 5)
g.add("body", "paint_black", sweep(strut, round_section(0.0078, 14), up=(1, 0, 0)))
# Cheek sleeve on the upper tube.
g.add("body", "polymer_ribs", bevel(loft([oval((0, y, 0.0428 - (-0.165 - y) * 0.045), w, w, n=24) for y, w in ((-0.165, 0.0092), (-0.170, 0.0112), (-0.265, 0.0112), (-0.270, 0.0092))]), 0.0006, 1))
butt = loft([oval((0, y, z), w, d, n=20, power=3.6) for y, z, w, d in ((-0.3280, 0.0395, 0.0120, 0.0090), (-0.3330, 0.0180, 0.0140, 0.0090), (-0.3360, -0.0200, 0.0140, 0.0090), (-0.3330, -0.0600, 0.0140, 0.0090), (-0.3260, -0.0860, 0.0120, 0.0090))])
# The plate itself, standing upright, a little hollow to the shoulder.
plate = prism(smooth_path([(-0.3240, 0.0470), (-0.3300, 0.0100), (-0.3310, -0.0300), (-0.3250, -0.0860)], 5) + smooth_path([(-0.3390, -0.0880), (-0.3440, -0.0300), (-0.3435, 0.0100), (-0.3370, 0.0490)], 5), 0.0150)
bpy.data.objects.remove(butt)
g.add("body", "paint_black", bevel(plate, 0.0030, 3))
for i in range(9):
    g.add("body", "rubber", bevel(box((0, -0.3432 + abs(i - 4) * 0.0006, 0.026 - i * 0.0125), (0.0240, 0.0024, 0.0050)), 0.0008, 1))

# ---------------------------------------------------------------- grip, trigger group, magazine
_ak.pistol_grip(g, "polymer_stipple")
_ak.trigger_group(g)
middle = _ak.curved_magazine(g, 0.212, radius=0.385, depth=0.0315, half=0.0118, kind="5.56", steps=20)

# ---------------------------------------------------------------- bolt carrier with the handle turned upwards
_ak.carrier(g)
g.add("bolt", "bright", _ak.hook([(0.0120, 0.0800, 0.0650), (0.0230, 0.0800, 0.0665), (0.0285, 0.0795, 0.0750), (0.0285, 0.0785, 0.0900), (0.0270, 0.0775, 0.1020)], 0.0042, 1.0))
g.add("bolt", "steel_grey", knob((0.0280, 0.0786, 0.0890), (0.0268, 0.0772, 0.1060), 0.0060, 14, 0.0008))

load = middle(0.135)
for name, at in {"sight_rear": (0, REAR, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.018, 0.055, 0.066), "handle": (0.028, 0.078, 0.098),
                 "grip": (0, -0.052, -0.030), "guard": (0, 0.248, 0.013), "load_point": (0, load[0], load[1]), "trigger_pivot": (0, 0.002, 0.015)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_RIGHT", handle_by_left=True, handle_pull=(0, -0.082, 0), load_rock=20,
    bolt_travel=0.082, locks_open=False, eye_relief=0.215, grip_lean=20, guard_half=0.0232)

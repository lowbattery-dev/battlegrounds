"""Tactical compound crossbow: split aluminium limbs with cams, pistol grip, skeleton stock and an explosive bolt."""
# Real size: about 0.83 m from butt to stirrup, 0.47 m across the cams, power stroke 0.24 m, 0.40 m bolt.
# The rig draws the string itself from the hinge_ points; everything else is modelled here.
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _smg_b import *

g = Gun("crossbow")
AXIS = 0.078                       # height of the bolt and of the string
SIGHT = 0.124
NOCK_Y, TIP_Y = 0.004, 0.246       # string drawn to the catch, and slack between the cams
CAM_X, CAM_Y = 0.218, 0.272
RISER_Y = 0.368
REAR_Y, FRONT_Y = -0.064, 0.374
DECK = 0.0715                      # top of the flight deck


# ---------------------------------------------------------------- flight deck: an extruded aluminium rail with the bolt groove
deck = prism([(0.012, 0.042), (0.040, 0.036), (RISER_Y - 0.004, 0.036), (RISER_Y - 0.004, DECK), (0.012, DECK)], 0.0150)
cut(deck, rod((0, -0.05, AXIS), (0, 0.42, AXIS), 0.0092, n=20))
for s in (-1, 1):
    cut(deck, bevel(box((s * 0.0150, 0.215, 0.0535), (0.0070, 0.280, 0.0085)), 0.003, 2))
cut(deck, box((0, TIP_Y + 0.030, 0.0585), (0.060, 0.070, 0.0060)))
g.add("body", "paint_black", bevel(deck, 0.0009, 1))
for s in (-1, 1):
    # Bright wear strips the string runs on, and the screws that hold the deck down.
    g.add("body", "steel_grey", bevel(box((s * 0.0105, 0.195, DECK + 0.0002), (0.0052, 0.330, 0.0012)), 0.0004, 1))
    for y in (0.070, 0.165, 0.318):
        g.add("body", "steel_grey", screw((s * 0.0150, y, 0.0445), (s, 0, 0), 0.0030, 0.0008, "hex"))

# ---------------------------------------------------------------- action: the block with the string catch and safety
action = prism([(-0.106, 0.026), (-0.096, 0.014), (-0.040, 0.010), (0.052, 0.014), (0.066, 0.038), (0.062, 0.050), (0.014, 0.050), (0.014, DECK), (-0.098, DECK), (-0.106, 0.064)], 0.0180)
cut(action, box((0, -0.004, DECK), (0.0100, 0.028, 0.026)))
g.add("body", "paint_black", bevel(action, 0.0022, 2))
g.add("body", "dark", box((0, -0.004, 0.056), (0.0096, 0.027, 0.004)))
for s in (-1, 1):
    # The two claws of the catch, either side of the nock.
    claw = prism([(-0.016, 0.060), (0.001, 0.060), (0.002, 0.083), (-0.006, 0.085), (-0.009, 0.075), (-0.016, 0.072)], 0.0016, s * 0.0078)
    g.add("body", "bright", bevel(claw, 0.0005, 1))
    g.add("body", "steel", bevel(prism([(-0.088, 0.030), (-0.040, 0.022), (0.040, 0.026), (0.044, 0.044), (-0.088, 0.052)], 0.0010, s * 0.0181), 0.0006, 1))
    g.add("body", "steel_grey", *[screw((s * 0.0190, y, z), (s, 0, 0), 0.0038, 0.0008, "hex") for y, z in ((-0.074, 0.040), (-0.012, 0.038), (0.032, 0.034))])
    g.add("body", "steel_grey", disc(s * 0.0185, -0.046, 0.040, 0.0064, 0.0028, s))
    safe = prism([(-0.050, 0.043), (-0.044, 0.046), (-0.022, 0.039), (-0.022, 0.0345), (-0.028, 0.0335), (-0.048, 0.0360)], 0.0014, s * 0.0214)
    g.add("body", "red_paint", bevel(safe, 0.0007, 2))
    g.add("body", "white_paint", marks("S", s * 0.0192, -0.062, 0.0545))
    g.add("body", "red_paint", marks("F", s * 0.0192, -0.012, 0.0535))
g.add("body", "dark", marks("XB-175  0418", -0.01805, -0.058, 0.0628, 0.0050))
g.add("trigger", "steel_grey", trigger(top=0.014, bottom=-0.018))
g.add("body", "polymer", trigger_guard(-0.030, 0.046, 0.014, drop=0.044, width=0.0120, thick=0.0040))

# ---------------------------------------------------------------- short top rail and the rear sight on it
g.add("body", "paint_black", *rail(-0.100, -0.030, DECK - 0.0006, scale=0.92))
g.add("body", "paint_black", bevel(box((0, REAR_Y, 0.0845), (0.0240, 0.0220, 0.0100)), 0.0014, 2))
g.add("body", "paint_black", *peep(REAR_Y, SIGHT, hole=0.0052, outer=0.0084, thick=0.0034, base=0.088))
for s in (-1, 1):
    ear = prism([(REAR_Y - 0.010, 0.088), (REAR_Y + 0.010, 0.088), (REAR_Y + 0.005, 0.1245), (REAR_Y - 0.005, 0.1245)], 0.0012, s * 0.0118)
    g.add("body", "paint_black", bevel(ear, 0.0008, 2))
    g.add("body", "steel_grey", knob((s * 0.0118, REAR_Y, 0.0845), (s * 0.0178, REAR_Y, 0.0845), 0.0048, 12, 0.0005))

# ---------------------------------------------------------------- riser, sight bridge and foot stirrup
riser = loft([section(y, w, 0.030, 0.094, 4.0) for y, w in ((RISER_Y - 0.022, 0.038), (RISER_Y - 0.012, 0.052), (RISER_Y + 0.012, 0.052), (RISER_Y + 0.020, 0.040))])
cut(riser, box((0, RISER_Y, 0.093), (0.034, 0.100, 0.042)), rod((0, 0.30, AXIS), (0, 0.45, AXIS), 0.0170, n=20))
for s in (-1, 1):
    cut(riser, bevel(box((s * 0.034, RISER_Y, 0.078), (0.016, 0.100, 0.0300)), 0.006, 3))
    cut(riser, rod((s * 0.030, RISER_Y - 0.05, 0.046), (s * 0.030, RISER_Y + 0.05, 0.046), 0.0085, n=16))
g.add("body", "paint_black", bevel(riser, 0.0018, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.038, RISER_Y, 0.030), (0, 0, -1), 0.0056, 0.0012, "hex"))
    bridge = [(s * 0.0205, FRONT_Y, 0.070), (s * 0.0200, FRONT_Y, 0.098), (s * 0.0110, FRONT_Y, 0.1075), (0.0, FRONT_Y, 0.1085)]
    g.add("body", "paint_black", sweep(smooth_path(bridge, 5), flat_section(0.010, 0.0050), up=(0, 1, 0)))
g.add("body", "paint_black", bevel(box((0, FRONT_Y, 0.1105), (0.0130, 0.0120, 0.0060)), 0.0012, 2))
g.add("body", "steel_grey", rod((0, FRONT_Y, 0.112), (0, FRONT_Y, SIGHT), 0.0017, 0.0013, n=12))
for s in (-1, 1):
    wing = prism([(FRONT_Y - 0.005, 0.110), (FRONT_Y + 0.005, 0.110), (FRONT_Y + 0.003, 0.129), (FRONT_Y - 0.003, 0.129)], 0.0010, s * 0.0092)
    g.add("body", "paint_black", bevel(wing, 0.0006, 1))
stirrup = [(-0.030, RISER_Y + 0.012, 0.044), (-0.046, RISER_Y + 0.055, 0.044), (-0.040, RISER_Y + 0.092, 0.044), (0.0, RISER_Y + 0.104, 0.044),
           (0.040, RISER_Y + 0.092, 0.044), (0.046, RISER_Y + 0.055, 0.044), (0.030, RISER_Y + 0.012, 0.044)]
g.add("body", "paint_black", tube(stirrup, 0.0058, n=10, steps=5))
g.add("body", "rubber", tube([(-0.030, RISER_Y + 0.0995, 0.044), (0.0, RISER_Y + 0.104, 0.044), (0.030, RISER_Y + 0.0995, 0.044)], 0.0075, n=10, steps=4))

# ---------------------------------------------------------------- split limbs, cams and cables
for s in (-1, 1):
    path = [(s * 0.036, RISER_Y + 0.001, 0), (s * 0.085, RISER_Y - 0.004, 0), (s * 0.140, RISER_Y - 0.026, 0), (s * 0.186, RISER_Y - 0.059, 0), (s * CAM_X, CAM_Y + 0.004, 0)]
    for z in (0.0655, 0.0900):
        limb = sweep(smooth_path([(x, y, z) for x, y, _ in path], 5), flat_section(0.0230, 0.0058), up=(0, 1, 0))
        g.add("body", "steel_grey", bevel(limb, 0.0016, 1))
        g.add("body", "paint_black", bevel(box((s * 0.052, RISER_Y - 0.001, z), (0.030, 0.030, 0.0085)), 0.0018, 2))
        g.add("body", "steel_grey", screw((s * 0.056, RISER_Y - 0.001, z + (0.0038 if z > 0.078 else -0.0038)), (0, 0, 1 if z > 0.078 else -1), 0.0046, 0.0010, "hex"))
    # A cam: an off-centre grooved wheel with lightening holes, on a pinned axle.
    cx, cy = s * CAM_X, CAM_Y
    ring = [(cx + 0.0295 * math.cos(a) * (1 + 0.10 * math.cos(a - 1.2)), cy + 0.0280 * math.sin(a) * (1 + 0.10 * math.cos(a - 1.2))) for a in (math.tau * i / 30 for i in range(30))]
    cam = loft([[(x, y, z) for x, y in ring] for z in (AXIS - 0.0055, AXIS + 0.0055)])
    cut(cam, *[rod((cx + 0.016 * math.cos(a), cy + 0.016 * math.sin(a), 0.05), (cx + 0.016 * math.cos(a), cy + 0.016 * math.sin(a), 0.11), 0.0064, n=12) for a in (0.5, 2.6, 4.7)])
    groove = lathe((cx, cy, AXIS - 0.0016), (cx, cy, AXIS + 0.0016), [(0, 0.045), (0.0032, 0.045)], 30)
    cut(groove, lathe((cx, cy, AXIS - 0.01), (cx, cy, AXIS + 0.01), [(0, 0.0262), (0.02, 0.0262)], 30))
    cut(cam, groove)
    g.add("body", "paint_black", bevel(cam, 0.0007, 1))
    g.add("body", "bright", rod((cx, cy, 0.058), (cx, cy, 0.0975), 0.0036, n=12))
    for z, way in ((0.0928, 1), (0.0627, -1)):
        g.add("body", "steel_grey", screw((cx, cy, z), (0, 0, way), 0.0058, 0.0018, "hex"))
    # The two cables of a compound bow cross under the deck.
    g.add("body", "cloth", rod((cx - s * 0.010, cy + 0.012, 0.0715), (-cx + s * 0.022, cy + 0.020, 0.0585), 0.0013, n=6))
g.add("body", "polymer", bevel(box((0, CAM_Y + 0.016, 0.0345), (0.016, 0.018, 0.014)), 0.0016, 2))

# ---------------------------------------------------------------- fore-end, grip and skeleton stock
fore = loft([section(y, w, lo, 0.040, 3.4) for y, w, lo in (
    (0.078, 0.0165, 0.022), (0.090, 0.0205, 0.012), (0.150, 0.0215, 0.011), (0.240, 0.0195, 0.014), (0.272, 0.0165, 0.022), (0.282, 0.0130, 0.032))])
cut(fore, *[bevel(box((0, 0.122 + 0.032 * i, 0.0265), (0.070, 0.022, 0.0072)), 0.0035, 2) for i in range(4)])
g.add("body", "polymer_stipple", bevel(fore, 0.0010, 1))
# A finger stop, so the hand never reaches up into the string.
for s in (-1, 1):
    g.add("body", "polymer", bevel(prism([(0.076, 0.034), (0.262, 0.034), (0.262, 0.045), (0.076, 0.045)], 0.0022, s * 0.0196), 0.0014, 2))
g.add("body", "polymer_checker", grip((-0.037, 0.016), lean=18, length=0.106, width=0.0160, depth=0.0228, swell=1.07, power=2.8, fingers=3))
g.add("body", "polymer", bevel(loft([section(y, w, -0.0900, -0.0820, 4) for y, w in ((-0.092, 0.0130), (-0.082, 0.0168), (-0.060, 0.0168), (-0.052, 0.0130))]), 0.0016, 2))
stock = prism([(-0.102, 0.062), (-0.150, 0.056), (-0.215, 0.064), (-0.338, 0.064), (-0.350, 0.050), (-0.352, -0.064), (-0.330, -0.070), (-0.300, -0.058), (-0.190, -0.002), (-0.128, 0.016), (-0.102, 0.020)], 0.0150)
window = prism(smooth_path([(-0.198, 0.038), (-0.260, 0.038), (-0.316, 0.040), (-0.322, 0.000), (-0.318, -0.040), (-0.262, -0.014), (-0.212, 0.014), (-0.198, 0.038)], 4)[:-1], 0.05)
cut(stock, window)
g.add("body", "polymer", bevel(stock, 0.0040, 2))
g.add("body", "polymer", bevel(prism([(-0.335, 0.066), (-0.228, 0.066), (-0.222, 0.072), (-0.236, 0.076), (-0.330, 0.074)], 0.0175), 0.0035, 2))
g.add("body", "rubber", bevel(prism([(-0.349, 0.064), (-0.370, 0.058), (-0.374, -0.066), (-0.358, -0.076), (-0.349, -0.068)], 0.0176), 0.0040, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", *[screw((s * 0.0150, y, z), (s, 0, 0), 0.0042, 0.0008, "hex") for y, z in ((-0.124, 0.040), (-0.338, 0.046), (-0.336, -0.048))])
g.add("body", "steel_grey", sling_loop((-0.0150, -0.318, -0.052), wide=0.020, tall=0.010, side=True))


# ---------------------------------------------------------------- quiver: two spare bolts under the right side
def bolt_body(part, x, z, head=True):
    """A carbon bolt with three red vanes and the explosive head, nock at NOCK_Y."""
    g.add(part, "steel", rod((x, NOCK_Y, z), (x, 0.372, z), 0.0043, n=14))
    g.add(part, "red_paint", rod((x, NOCK_Y - 0.001, z), (x, NOCK_Y + 0.012, z), 0.0052, n=14))
    for y in (0.095, 0.106):
        g.add(part, "white_paint", rod((x, y, z), (x, y + 0.004, z), 0.00455, n=14))
    for a in (90, 210, 330):
        vane = prism([(0.022, 0.0035), (0.088, 0.0035), (0.066, 0.0165), (0.034, 0.0165)], 0.00055, 0)
        move(vane, (0, 0, 0))
        turn(vane, a - 90, "Y")
        g.add(part, "red_paint", move(vane, (x, 0, z)))
    if head:
        g.add(part, "steel_grey", lathe((x, 0.360, z), (x, 0.380, z), [(0, 0.0043), (0.004, 0.0075), (0.020, 0.0075)], 18))
        g.add(part, "paint_olive", bevel(knob((x, 0.379, z), (x, 0.416, z), 0.0112, 14, 0.0007), 0.0005, 1))
        g.add(part, "brass", rod((x, 0.384, z), (x, 0.388, z), 0.0116, n=20))
        g.add(part, "steel_grey", lathe((x, 0.4155, z), (x, 0.445, z), [(0, 0.0100), (0.008, 0.0078), (0.022, 0.0025), (0.029, 0.0004)], 18))


bolt_body("projectile", 0.0, AXIS)
# The arming light on top of the head.
g.add("projectile", "steel", rod((0, 0.397, AXIS + 0.0095), (0, 0.397, AXIS + 0.0135), 0.0040, n=12))
g.add("projectile", "red_paint", lathe((0, 0.397, AXIS + 0.0133), (0, 0.397, AXIS + 0.0185), [(0, 0.0030), (0.0020, 0.0030), (0.0038, 0.0018), (0.0044, 0)], 12))
for x, z in ((0.0340, 0.004), (0.0340, -0.026)):
    bolt_body("body", x, z, head=False)
    g.add("body", "steel_grey", lathe((x, 0.372, z), (x, 0.400, z), [(0, 0.0046), (0.006, 0.0062), (0.028, 0.0004)], 14))
for y in (0.130, 0.250):
    clip = prism([(y - 0.007, -0.035), (y + 0.007, -0.035), (y + 0.007, 0.016), (y - 0.007, 0.016)], 0.0075, 0.0260)
    cut(clip, rod((0.034, y - 0.02, 0.004), (0.034, y + 0.02, 0.004), 0.0045, n=12), rod((0.034, y - 0.02, -0.026), (0.034, y + 0.02, -0.026), 0.0045, n=12))
    g.add("body", "polymer", bevel(clip, 0.0016, 2))
    g.add("body", "polymer", bevel(box((0.0192, y, 0.0140), (0.0130, 0.012, 0.0080)), 0.0014, 2))

for name, at in {"sight_rear": (0, REAR_Y, SIGHT), "sight_front": (0, FRONT_Y, SIGHT), "muzzle": (0, 0.445, AXIS),
                 "grip": (0, -0.052, -0.030), "guard": (0, 0.170, 0.011), "load_point": (0, 0.190, AXIS), "trigger_pivot": (0, 0.002, 0.014),
                 "hinge_nock": (0, NOCK_Y, AXIS), "hinge_nock_rest": (0, TIP_Y, AXIS), "hinge_limb_tip": (CAM_X, TIP_Y, AXIS)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="STRING", chamber="NONE", locks_open=False, eye_relief=0.20, grip_lean=18, guard_half=0.0215,
    flash=0.0, hold_offset=(0, 0.170 - 0.280, 0.011 - 0.016))

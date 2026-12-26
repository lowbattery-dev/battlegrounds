"""Kar98k: Mauser 98 action in a one-piece walnut stock, tangent rear sight, hooded front sight. 1.11 m long."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _boltkit import *
import parts

# Real gun: 1110 mm overall, 600 mm barrel, stock 33 mm wrist, sight line about 33 mm over the bore.
# Heights below are built round the floor of the action and raised by UP at the end.
BUTT, MUZZLE = -0.335, 0.775
BORE, SIGHT = 0.048, 0.081
UP = 0.014
HANDLE_Y = -0.040                  # where the bolt handle leaves the bolt
KNOB = (0.0425, -0.036, 0.0135)
TOP = 0.0440                       # the stock's top edge beside the action

g = Gun("kar98k")
parts.ROUNDS["7.92x57"] = (0.0570, 0.0060, 0.0046, 0.0210, 0.0041, "copper")

# ---------------------------------------------------------------- the walnut stock
wood = Stock([(BUTT + 0.002, 0.0188, 0.0090, -0.1125), (-0.300, 0.0212, 0.0150, -0.1035), (-0.240, 0.0220, 0.0215, -0.0880),
              (-0.180, 0.0205, 0.0270, -0.0710), (-0.142, 0.0178, 0.0300, -0.0610), (-0.118, 0.0166, 0.0265, -0.0555),
              (-0.098, 0.0166, 0.0255, -0.0550), (-0.082, 0.0168, 0.0270, -0.0470), (-0.064, 0.0170, 0.0320, -0.0270),
              (-0.042, 0.0188, 0.0400, -0.0130), (-0.020, 0.0214, TOP, -0.0080), (0.040, 0.0228, TOP, -0.0100),
              (0.138, 0.0228, TOP, -0.0100), (0.170, 0.0224, TOP, -0.0040), (0.260, 0.0214, TOP, 0.0070),
              (0.400, 0.0190, TOP, 0.0150), (0.550, 0.0165, TOP, 0.0205), (0.668, 0.0152, TOP, 0.0225)], ptop=4.0, pbot=2.6)
body = wood.solid()
grooves = []
for s in (-1, 1):
    path = [(s * (wood.side(y, 0.027) + d), y, 0.027) for y, d in ((0.180, 0.0030), (0.196, -0.0004), (0.235, -0.0004), (0.280, -0.0004), (0.315, -0.0004), (0.332, 0.0030))]
    grooves.append(sweep(path, [(0.0040, -0.0068), (-0.0026, -0.0042), (-0.0040, 0), (-0.0026, 0.0042), (0.0040, 0.0068)]))
# The dish under the turned-down knob, the sling slot through the butt and the barrel channel.
dish = ball((0.0315, KNOB[1], KNOB[2] - 0.001), (1, 0, 0), 0.0155, 0.8)
slot = bevel(box((0, -0.212, -0.036), (0.08, 0.0100, 0.036)), 0.0048, 3, 60)
cut(body, *grooves, dish, slot, rod((0, 0.135, BORE), (0, 0.70, BORE), 0.0098))
g.add("body", "wood_dark", bevel(body, 0.0006, 1, 45))

# Handguard over the barrel, from the sight to the nose.
guard = Stock([(0.306, 0.0204, 0.0650, TOP - 0.0022), (0.314, 0.0208, 0.0668, TOP - 0.0022), (0.450, 0.0182, 0.0645, TOP - 0.0022),
               (0.560, 0.0163, 0.0624, TOP - 0.0022), (0.640, 0.0154, 0.0612, TOP - 0.0022)], ptop=2.2, pbot=8.0)
top_wood = guard.solid()
cut(top_wood, rod((0, 0.25, BORE), (0, 0.70, BORE), 0.0096))
g.add("body", "wood_dark", bevel(top_wood, 0.0007, 1, 45))

# Sling slot lining and the take-down disc, both sides.
for s in (-1, 1):
    x = s * (wood.side(-0.212, -0.036) - 0.0004)
    for dz in (-0.0135, 0.0135):
        g.add("body", "steel", ring_round((x, -0.212, -0.036 + dz), (s, 0, 0), 0.0084, 0.0050, 0.0012, 18))
    for dy in (-0.0068, 0.0068):
        g.add("body", "steel", bevel(box((x + s * 0.0004, -0.212 + dy, -0.036), (0.0016, 0.0034, 0.027)), 0.0005, 1))
    x = s * (wood.side(-0.276, -0.046) - 0.0006)
    g.add("body", "steel_grey", ring_round((x, -0.276, -0.046), (s, 0, 0), 0.0135, 0.0042, 0.0014, 28))
    g.add("body", "steel", ring_round((x + s * 0.0012, -0.276, -0.046), (s, 0, 0), 0.0078, 0.0042, 0.0008, 22))
    g.add("body", "dark", rod((x - s * 0.003, -0.276, -0.046), (x + s * 0.0006, -0.276, -0.046), 0.0042, n=16))
    # The recoil cross bolt under the receiver ring, and the takedown screw's washer.
    x = s * (wood.side(0.125, 0.022) - 0.0004)
    g.add("body", "steel_grey", ring_round((x, 0.125, 0.022), (s, 0, 0), 0.0068, 0.0, 0.0010, 22))
    g.add("body", "dark", box((x + s * 0.0021, 0.125, 0.022), (0.0006, 0.0100, 0.0015)))
g.add("body", "white_paint", text("4718", (-wood.side(-0.180, -0.010) - 0.0001, -0.175, -0.010), 0.0075, (-1, 0, 0), (0, -1, 0), 0.00003))

# Butt plate: cupped steel, folding a little over the heel.
def plate_ring(y, grow):
    w, t, b = wood.at(BUTT + 0.002)
    return ring(y, w + grow, t + grow, b - grow, 4.0, 2.6)
g.add("body", "steel", bevel(loft([plate_ring(BUTT - 0.0042, -0.0018), plate_ring(BUTT - 0.0022, 0.0004), plate_ring(BUTT + 0.0026, 0.0007)]), 0.0006, 1))
g.add("body", "steel", bevel(prism([(BUTT, 0.0075), (BUTT + 0.038, 0.0158), (BUTT + 0.038, 0.0178), (BUTT - 0.003, 0.0105)], 0.0090), 0.0008, 1))
for at, way in (((0, BUTT + 0.028, 0.0164), (0, -0.2, 1)), ((0, BUTT - 0.0040, -0.080), (0, -1, 0))):
    g.add("body", "steel_grey", screw(at, way, 0.0048, 0.0012, "slot"))

# Grip cap with its screw.
cap = prism([(-0.116, -0.0540), (-0.086, -0.0510), (-0.082, -0.0535), (-0.086, -0.0572), (-0.114, -0.0590)], 0.0118)
g.add("body", "steel", bevel(cap, 0.0022, 2))
g.add("body", "steel_grey", screw((0, -0.099, -0.0580), (0, 0, -1), 0.0040, 0.0010, "slot"))

# ---------------------------------------------------------------- receiver: ring, open middle, rear bridge
steel_tube = lathe((0, -0.0300, BORE), (0, 0.190, BORE), [(0, 0.0136), (0.002, 0.0149), (0.045, 0.0149), (0.049, 0.0172), (0.060, 0.0172), (0.062, 0.0168), (0.163, 0.0168), (0.165, 0.0186), (0.218, 0.0186), (0.220, 0.0170)], 32)
port = bevel(box((0.0085, 0.079, BORE + 0.0165), (0.034, 0.100, 0.029)), 0.0035, 2)
thumb = rod((-0.030, 0.076, BORE + 0.0135), (0.0, 0.076, BORE + 0.0135), 0.0105, n=24)
charger = box((0, 0.0165, BORE + 0.0185), (0.040, 0.0030, 0.0060))
cut(steel_tube, port, thumb, charger, rod((0, -0.06, BORE), (0, 0.175, BORE), 0.0096))
g.add("body", "steel", bevel(steel_tube, 0.0007, 2, 35))
g.add("body", "dark", box((0, 0.079, BORE - 0.0125), (0.019, 0.104, 0.005)))
g.add("body", "steel_grey", bevel(box((0.0008, 0.079, BORE - 0.0096), (0.0100, 0.074, 0.0022)), 0.0006, 1))
# Left rail with the bolt stop at the back, the clip guide's lips and the gas holes in the ring.
g.add("body", "steel", bevel(prism([(-0.030, 0.040), (0.160, 0.040), (0.160, BORE + 0.001), (-0.030, BORE + 0.001)], 0.0030, -0.0170), 0.0009, 1))
stop = prism([(-0.034, BORE - 0.012), (-0.006, BORE - 0.012), (0.004, BORE - 0.004), (0.004, BORE + 0.004), (-0.022, BORE + 0.010), (-0.034, BORE + 0.006)], 0.0030, -0.0205)
g.add("body", "steel", bevel(stop, 0.0010, 2))
serr = [screw((-0.0234, -0.026 + i * 0.0050, BORE - 0.002), (-1, 0, 0), 0.0019, 0.0006, "plain") for i in range(4)]
g.add("body", "steel_grey", *serr)
for s in (-1, 1):                  # the two lips of the charger guide
    g.add("body", "steel", bevel(box((s * 0.0082, 0.0222, BORE + 0.0166), (0.0052, 0.0072, 0.0034)), 0.0009, 1))
for y in (0.152, 0.170):
    g.add("body", "dark", rod((-0.0150, y, BORE + 0.0104), (-0.0163, y, BORE + 0.0113), 0.0030, n=12))
g.add("body", "white_paint", text("Kar. 98k   4718 b", (-0.01865, 0.165, BORE - 0.0005), 0.0046, (-1, 0, 0), (0, -1, 0), 0.00006))
g.add("body", "white_paint", text("1941", (0, 0.165, BORE + 0.01875), 0.0060, (0, 0, 1), (1, 0, 0), 0.00004))
# Receiver tang running back into the wrist.
g.add("body", "steel", bevel(prism([(-0.076, 0.0295), (-0.030, 0.0400), (-0.030, 0.0465), (-0.046, 0.0440), (-0.078, 0.0330)], 0.0068), 0.0011, 1))
g.add("body", "steel_grey", screw((0, -0.064, 0.0378), (0, -0.33, 1), 0.0042, 0.0010, "slot"))

# ---------------------------------------------------------------- the bolt: body, extractor, shroud, safety, handle
g.add("bolt", "bright", bevel(lathe((0, -0.040, BORE), (0, 0.168, BORE), [(0, 0.0092), (0.176, 0.0092), (0.178, 0.0086), (0.208, 0.0086)], 24), 0.0005, 1))
claw = box((0.0062, 0.098, BORE + 0.0074), (0.0062, 0.118, 0.0024), (0, 40, 0))
g.add("bolt", "steel_grey", bevel(claw, 0.0007, 1))
g.add("bolt", "steel_grey", bevel(lathe((0, 0.040, BORE), (0, 0.052, BORE), [(0, 0.0095), (0.001, 0.0101), (0.011, 0.0101), (0.012, 0.0095)], 24), 0.0004, 1))
shroud = lathe((0, -0.074, BORE), (0, -0.040, BORE), [(0, 0.0090), (0.002, 0.0104), (0.012, 0.0108), (0.016, 0.0130), (0.033, 0.0130), (0.034, 0.0115)], 26)
g.add("bolt", "steel", bevel(shroud, 0.0007, 1))
g.add("bolt", "steel_grey", bevel(lathe((0, -0.092, BORE), (0, -0.072, BORE), [(0, 0.0), (0.001, 0.0048), (0.004, 0.0062), (0.020, 0.0062)], 20), 0.0004, 1))
g.add("bolt", "steel_grey", bevel(box((0, -0.081, BORE - 0.0072), (0.0048, 0.016, 0.0062)), 0.0012, 1))
# The wing safety, turned to the left for "fire".
wing = prism([(-0.0660, BORE + 0.006), (-0.0520, BORE + 0.006), (-0.0540, BORE + 0.0160), (-0.0585, BORE + 0.0235), (-0.0640, BORE + 0.0235), (-0.0665, BORE + 0.0150)], 0.0022)
turn(wing, -68, "Y", (0, 0, BORE))
g.add("bolt", "steel_grey", bevel(wing, 0.0012, 2))
# The turned-down handle: a root on the bolt, a tapered neck and a ball.
neck = [(0.0060, HANDLE_Y, BORE), (0.0190, HANDLE_Y, BORE - 0.0006), (0.0300, HANDLE_Y + 0.001, BORE - 0.0070), (0.0372, HANDLE_Y + 0.002, BORE - 0.0180), (KNOB[0] - 0.001, KNOB[1] - 0.0004, KNOB[2] + 0.0060)]
g.add("bolt", "bright", tube_along(neck, lambda t: 0.0072 - 0.0030 * min(t * 1.4, 1.0), 16, 6))
g.add("bolt", "bright", ball(KNOB, (0.30, 0.04, -1.0), 0.0106, 1.04, 26))
g.add("bolt", "bright", bevel(lathe((0, HANDLE_Y - 0.0085, BORE), (0, HANDLE_Y + 0.0085, BORE), [(0, 0.0098), (0.001, 0.0104), (0.016, 0.0104), (0.017, 0.0098)], 24), 0.0005, 1))

# ---------------------------------------------------------------- floor plate, guard, trigger
g.add("body", "steel", bevel(box((0, 0.086, -0.0108), (0.0235, 0.108, 0.0046)), 0.0012, 2))
g.add("body", "steel", bevel(prism([(-0.052, -0.0080), (0.034, -0.0095), (0.034, -0.0130), (-0.052, -0.0115)], 0.0085), 0.0008, 1))
g.add("body", "dark", box((0, 0.0395, -0.0122), (0.020, 0.0009, 0.0030)), box((0, 0.1365, -0.0122), (0.020, 0.0009, 0.0030)))
g.add("body", "steel_grey", rod((0, 0.036, -0.012), (0, 0.036, -0.0142), 0.0022, n=12))
for y in (-0.046, 0.150):
    g.add("body", "steel_grey", screw((0, y, -0.0118 if y < 0 else -0.0082), (0, 0, -1), 0.0052, 0.0010, "slot"))
g.add("body", "steel", bevel(box((0, 0.150, -0.0068), (0.017, 0.028, 0.0035)), 0.0012, 1))
g.add("body", "steel", trigger_guard(-0.030, 0.034, -0.0110, drop=0.028, width=0.0095, thick=0.0034))
g.add("trigger", "steel_grey", move(trigger(0.0, 0.016, -0.017), (0, 0, -0.016)))

# ---------------------------------------------------------------- barrel, bands, rod
g.add("body", "steel", lathe((0, 0.188, BORE), (0, MUZZLE, BORE), [(0, 0.0165), (0.012, 0.0158), (0.020, 0.0135), (0.110, 0.0122), (0.114, 0.0108),
                                                                  (0.300, 0.0096), (0.520, 0.0083), (0.5850, 0.0080), (0.5870, 0.0070)], 28))
g.add("body", "dark", rod((0, MUZZLE - 0.002, BORE), (0, MUZZLE + 0.0003, BORE), 0.0040, n=20))
# Lower band with the sling bar, held by its flat spring.
g.add("body", "steel", guard.band(0.452, 0.470, 0.0014, bottom=wood.at(0.461)[2]))
x = -wood.side(0.461, 0.034) - 0.0014
g.add("body", "steel_grey", wire([(x + 0.001, 0.461, 0.048), (x - 0.0085, 0.461, 0.044), (x - 0.0095, 0.461, 0.026), (x + 0.001, 0.461, 0.020)], 0.0020))
for s in (-1, 1):
    g.add("body", "dark", box((s * (wood.side(0.461, TOP) + 0.0016), 0.461, TOP), (0.0004, 0.0180, 0.0008)))
g.add("body", "steel_grey", bevel(box((wood.side(0.500, 0.034) + 0.0002, 0.492, 0.034), (0.0016, 0.046, 0.0044)), 0.0006, 1))
g.add("body", "steel_grey", screw((wood.side(0.470, 0.034) + 0.0012, 0.472, 0.034), (1, 0, 0), 0.0028, 0.0012, "plain"))
# Nose cap: a long band with the bayonet lug under it.
nose_low = wood.at(0.645)[2]
cap_band = guard.band(0.622, 0.668, 0.0016, bottom=nose_low - 0.005)
cut(cap_band, box((0, 0.668, 0.084), (0.05, 0.026, 0.040)))
g.add("body", "steel", cap_band)
g.add("body", "steel", bevel(prism([(0.624, nose_low - 0.006), (0.664, nose_low - 0.006), (0.664, nose_low - 0.0125), (0.660, nose_low - 0.0145), (0.624, nose_low - 0.0145)], 0.0042), 0.0008, 1))
g.add("body", "dark", box((0, 0.648, nose_low - 0.0105), (0.0088, 0.030, 0.0014)))
for y in (0.636, 0.656):
    g.add("body", "steel_grey", *pins([(y, 0.034)], wood.side(y, 0.034) + 0.0014, 0.0028, 0.0007))
# Cleaning rod standing out under the muzzle.
rod_z = BORE - 0.0235
g.add("body", "steel_grey", rod((0, 0.655, rod_z), (0, 0.725, rod_z), 0.0031, n=14), knob((0, 0.725, rod_z), (0, 0.737, rod_z), 0.0040, 12, 0.0005))

# ---------------------------------------------------------------- rear sight: sleeve, ramps, leaf and slider
g.add("body", "steel", bevel(lathe((0, 0.192, BORE), (0, 0.306, BORE), [(0, 0.0150), (0.002, 0.0160), (0.110, 0.0133), (0.114, 0.0122)], 28), 0.0006, 1))
for s in (-1, 1):
    ramp = prism([(0.194, BORE + 0.008), (0.300, BORE + 0.008), (0.300, 0.0655), (0.262, 0.0708), (0.230, 0.0745), (0.194, 0.0752)], 0.0021, s * 0.0093)
    g.add("body", "steel", bevel(ramp, 0.0008, 1))
    for i in range(6):
        y = 0.222 + i * 0.0115
        g.add("body", "white_paint", box((s * 0.01145, y, 0.0685 - i * 0.0006), (0.0002, 0.0009, 0.0042 if i % 2 == 0 else 0.0026)))
g.add("body", "steel", bevel(box((0, 0.248, 0.0660), (0.0170, 0.108, 0.0070)), 0.0008, 1))
g.add("body", "steel_grey", bevel(box((0, 0.249, 0.0742), (0.0112, 0.092, 0.0026), (-2.2, 0, 0)), 0.0007, 1))
g.add("body", "steel_grey", rod((-0.0100, 0.294, 0.0690), (0.0100, 0.294, 0.0690), 0.0034, n=16))
# The slider with its two catch buttons.
g.add("body", "steel", bevel(box((0, 0.244, 0.0752), (0.0192, 0.0105, 0.0052)), 0.0009, 1))
for s in (-1, 1):
    g.add("body", "steel_grey", bevel(box((s * 0.0122, 0.244, 0.0750), (0.0052, 0.0085, 0.0040)), 0.0012, 2))
    for i in range(3):
        g.add("body", "dark", box((s * 0.01495, 0.244 - 0.0024 + i * 0.0024, 0.0750), (0.0004, 0.0008, 0.0036)))
for i, mark in enumerate(("2", "4", "6", "8")):
    g.add("body", "white_paint", text(mark, (-0.0028, 0.258 + i * 0.0105, 0.07545 - i * 0.0004), 0.0042, (0, 0, 1), (1, 0, 0), 0.00012))
# The notched end of the leaf, standing at the back.
g.add("body", "steel", notch(0.2015, SIGHT, half=0.0072, gap=0.0050, deep=0.0036, height=0.0082, thick=0.0040))

# ---------------------------------------------------------------- front sight: banded ramp, blade, hood
FY = 0.748
g.add("body", "steel", bevel(lathe((0, FY - 0.016, BORE), (0, FY + 0.016, BORE), [(0, 0.0092), (0.0012, 0.0102), (0.031, 0.0100), (0.032, 0.0090)], 26), 0.0005, 1))
g.add("body", "steel", bevel(prism([(FY - 0.016, BORE + 0.007), (FY + 0.014, BORE + 0.007), (FY + 0.006, 0.0672), (FY - 0.008, 0.0672)], 0.0050), 0.0010, 1))
g.add("body", "steel_grey", bevel(box((0, FY - 0.001, 0.0680), (0.0125, 0.0080, 0.0030)), 0.0006, 1))
g.add("body", "steel_grey", prism([(FY - 0.0040, 0.068), (FY + 0.0040, 0.068), (FY + 0.0005, SIGHT), (FY - 0.0022, SIGHT)], 0.00115))
hood = ears((0, FY, 0.0760), 0.0118, 0.0018, 0.022, -32, 212, 26)
g.add("body", "steel", bevel(hood, 0.0004, 1))
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * 0.0100, FY, 0.0668), (0.0026, 0.022, 0.0075)), 0.0006, 1))

# ---------------------------------------------------------------- rounds
# Baked well clear of the rifle (at the origin it sits inside the stock and its shading comes out black),
# then brought back to the origin for the export.
AWAY = Vector((0, 0, -0.6))
cartridge(g, "round", AWAY, "7.92x57")


def export(whole, about, real=g._export):
    owner = whole.data.attributes["part"].data
    for v in whole.data.vertices:
        if owner[v.index].value == g.names.index("round"):
            v.co -= AWAY
    real(whole, about)


g._export = export

lift(g, UP)
for name, at in {"sight_rear": (0, 0.2015, SIGHT), "sight_front": (0, FY, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.018, 0.070, BORE + 0.012),
                 "handle": KNOB, "grip": (0, -0.095, -0.016), "guard": (0, 0.292, 0.0040), "load_point": (0, 0.055, BORE + 0.016),
                 "trigger_pivot": (0, 0.002, 0.004), "hinge_bolt": (0, HANDLE_Y, BORE)}.items():
    g.point(name, (at[0], at[1], at[2] + UP))
g.finish(2048, hold="GUARD", feed="SHELLS", chamber="BOLT", handle_pull=(0, -0.112, 0), load_way=(0, 0, 1), bolt_travel=0.112,
         bolt_lift=82, locks_open=False, eye_relief=0.245, grip_lean=62, guard_half=0.0216)

"""Short pump shotgun of the Ithaca 37 type: pistol grip, no stock, loads and ejects underneath. 0.53 m."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _heavy import *

# Real sizes (m): overall 0.53, barrel 0.34 (13.5 in), receiver 0.19 long, 36 mm wide, 62 mm deep.
# Magazine tube 30 mm under the bore, four shells. Fore-end stroke 75 mm.
g = Gun("stakeout")
BORE, TUBE = 0.0500, 0.0185
MUZZLE = 0.412
SIGHT = 0.0800
HALF = 0.0180
TOP = 0.0675

# ---------------------------------------------------------------- receiver: smooth sides, rounded top
def cross(y, half=HALF, top=TOP, bottom=0.0050):
    """Flat walls under a rounded roof."""
    ring = [(half * math.copysign(abs(math.cos(a)) ** 0.7, math.cos(a)), y, (top - 0.019) + 0.019 * math.sin(a) ** 0.8) for a in (math.pi * i / 16 for i in range(17))]
    return ring + [(-half, y, bottom + 0.004), (-half + 0.004, y, bottom), (half - 0.004, y, bottom), (half, y, bottom + 0.004)]


shell_body = loft([cross(-0.074, 0.0150, 0.0540, 0.0180), cross(-0.064, 0.0172, 0.0625, 0.0100), cross(-0.044), cross(0.112), cross(0.122, 0.0168, 0.0655, 0.0070)])
port = bevel(box((0, 0.052, 0.005), (0.0245, 0.094, 0.024)), 0.006, 3)
cut(shell_body, port)
g.add("body", "steel", bevel(shell_body, 0.0008, 2))
g.add("body", "dark", box((0, 0.052, 0.0235), (0.0243, 0.092, 0.012)))
# The carrier that lifts the shell, the bolt's face above it and the loading gate's rails.
g.add("body", "steel_grey", bevel(box((0, 0.046, 0.0140), (0.0170, 0.072, 0.0030), (-3, 0, 0)), 0.0008, 2))
for s in (-1, 1):
    g.add("body", "bright", bevel(box((s * 0.0103, 0.050, 0.0085), (0.0026, 0.088, 0.0040)), 0.0008, 2))
    # A long pressed line along each wall, the pins, and the screw of the trigger plate.
    g.add("body", "steel", line([(-0.054, 0.0400), (0.020, 0.0430), (0.112, 0.0430)], s * HALF, 0.0006))
    g.add("body", "steel_grey", screw((s * HALF, -0.036, 0.0170), (s, 0, 0), 0.0032, 0.0008, "slot"),
          screw((s * HALF, 0.006, 0.0240), (s, 0, 0), 0.0027, 0.0007, "plain"), screw((s * HALF, 0.103, 0.0180), (s, 0, 0), 0.0036, 0.0007, "plain"),
          screw((s * HALF, 0.086, 0.0520), (s, 0, 0), 0.0022, 0.0005, "plain"))
g.add("body", "dark", text("MODEL 37  12 GA", (-HALF - 0.0001, 0.040, 0.0320), 0.0062, (-1, 0, 0), (0, -1, 0), 0.00012),
      text("S/N 371-5820", (HALF + 0.0001, 0.050, 0.0320), 0.0055, (1, 0, 0), (0, 1, 0), 0.00012))
# Trigger plate with its guard and the cross-bolt safety.
plate = prism([(-0.062, 0.0060), (-0.052, -0.0010), (0.000, -0.0030), (0.006, 0.0060)], 0.0135)
g.add("body", "steel", bevel(plate, 0.0010, 2))
g.add("body", "steel", guard_bow([(-0.040, 0.000), (-0.041, -0.014), (-0.030, -0.0265), (-0.008, -0.0295), (0.016, -0.0275), (0.030, -0.014), (0.033, 0.006)], 0.0100, 0.0030))
g.add("body", "steel_grey", rod((-0.0156, 0.022, -0.0020), (0.0156, 0.022, -0.0020), 0.0040, n=16))
g.add("body", "red_paint", ears((-0.0150, 0.022, -0.0020), 0.0038, 0.0008, 0.0014, 0, 360, 16))
g.add("body", "steel_grey", bevel(box((-0.0145, -0.050, 0.0050), (0.0030, 0.016, 0.0080)), 0.0010, 2))
g.add("trigger", "steel_grey", trigger(0.0, 0.010, -0.019, 0.0033))

# Rear notch on the roof of the receiver.
g.add("body", "steel", bevel(prism([(-0.052, TOP - 0.0012), (-0.012, TOP - 0.0012), (-0.018, TOP + 0.0040), (-0.048, TOP + 0.0040)], 0.0080), 0.0008, 2))
g.add("body", "steel", notch(-0.034, SIGHT, 0.0078, 0.0058, 0.0058, SIGHT - TOP - 0.002, 0.0040))
for i in range(5):
    g.add("body", "steel_grey", bevel(box((0, -0.008 + i * 0.0060, TOP - 0.0002), (0.0085, 0.0016, 0.0009)), 0.0003, 1))

# ---------------------------------------------------------------- barrel, magazine tube and bead
barrel = lathe((0, 0.118, BORE), (0, MUZZLE, BORE), [(0, 0.0150), (0.016, 0.0150), (0.018, 0.0137), (0.060, 0.0128), (0.200, 0.0116),
    (MUZZLE - 0.123, 0.0116), (MUZZLE - 0.122, 0.0124), (MUZZLE - 0.119, 0.0124), (MUZZLE - 0.118, 0.0118), (MUZZLE - 0.118, 0.0093), (0.240, 0.0093)], 32)
g.add("body", "steel", bevel(barrel, 0.0004, 1, 40))
g.add("body", "dark", rod((0, 0.362, BORE), (0, 0.364, BORE), 0.0095, n=24))
g.add("body", "steel", rod((0, 0.118, TUBE), (0, 0.356, TUBE), 0.0122, n=28))
g.add("body", "steel_grey", knob((0, 0.352, TUBE), (0, 0.376, TUBE), 0.0138, 22, 0.0008))
g.add("body", "steel_grey", lathe((0, 0.375, TUBE), (0, 0.386, TUBE), [(0, 0.0095), (0.005, 0.0090), (0.010, 0.0050), (0.011, 0.0)], 20))
# The lug joining barrel and tube, with the sling ring under the cap.
g.add("body", "steel", bevel(prism([(0.338, 0.0250), (0.354, 0.0250), (0.354, 0.0400), (0.338, 0.0400)], 0.0068), 0.0012, 2))
g.add("body", "steel", round_band(0.339, 0.353, TUBE, 0.0136))
g.add("body", "steel_grey", sling_loop((0, 0.346, TUBE - 0.012), 0.022, 0.013, 0.0016))
g.add("body", "steel", bevel(prism([(0.386, BORE + 0.010), (0.405, BORE + 0.010), (0.402, SIGHT - 0.0055), (0.392, SIGHT - 0.0040)], 0.0028), 0.0006, 1))
g.add("body", "brass", lathe((0, 0.397, SIGHT - 0.0060), (0, 0.397, SIGHT + 1), [(0, 0.0012), (0.0012, 0.0027), (0.0032, 0.0032), (0.0050, 0.0026), (0.0060, 0.0005)], 18))

# ---------------------------------------------------------------- ribbed wooden pump and its action bar
rows = [(0.176, 0.0190, 0.0330, -0.0005, 2.4), (0.180, 0.0232, 0.0365, -0.0042, 2.4), (0.195, 0.0243, 0.0375, -0.0058, 2.4),
        (0.292, 0.0232, 0.0365, -0.0050, 2.4), (0.308, 0.0222, 0.0355, -0.0038, 2.4), (0.314, 0.0180, 0.0325, 0.0000, 2.4)]
pump = slices(rows, 40)
grooves = []
for i in range(10):
    y = 0.1965 + i * 0.0108
    grooves.append(lathe((0, y - 0.0030, 0.0160), (0, y + 0.0030, 0.0160), [(0, 0.032), (0.0030, 0.0212), (0.0060, 0.032), (0.0060, 0.060), (0, 0.060), (0, 0.032)], 26))
cut(pump, *grooves)
# The barrel passes through a channel in its top.
cut(pump, rod((0, 0.15, BORE), (0, 0.35, BORE), 0.0136, n=24))
g.add("pump", "wood", bevel(pump, 0.0007, 2, 45))
g.add("pump", "steel", round_band(0.171, 0.1765, TUBE, 0.0150))
g.add("pump", "steel_grey", round_band(0.3138, 0.3200, TUBE, 0.0155))
for s in (-1, 1):
    g.add("pump", "steel_grey", bevel(box((s * 0.0132, 0.140, 0.0270), (0.0022, 0.084, 0.0075)), 0.0007, 2))

# ---------------------------------------------------------------- pistol grip
g.add("body", "wood_grip", grip((-0.052, 0.010), lean=22, length=0.102, width=0.0158, depth=0.0225, fingers=0))
panel = keep(grip((-0.052, 0.010), lean=22, length=0.102, width=0.0162, depth=0.0229),
             side([(-0.066, -0.014), (-0.040, -0.020), (-0.060, -0.068), (-0.090, -0.070), (-0.093, -0.050)]))
g.add("body", "wood_dark_checker", panel)
g.add("body", "steel", bevel(prism([(-0.078, 0.0105), (-0.030, 0.0095), (-0.030, 0.0040), (-0.080, 0.0030)], 0.0140), 0.0015, 2))
a = math.radians(22)
foot = (0, -0.052 - math.sin(a) * 0.101, 0.010 - math.cos(a) * 0.101)
g.add("body", "steel", bevel(loft([oval((0, foot[1] - math.sin(a) * d, foot[2] - math.cos(a) * d), 0.0158, 0.0262, n=28, power=2.7, tilt=68) for d in (0.0, 0.0050)]), 0.0012, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0160, -0.069, -0.040), (s, 0, 0), 0.0045, 0.0006, "slot"))
g.add("body", "steel_grey", sling_loop((0, foot[1] - 0.010, foot[2] - 0.006), 0.022, 0.014, 0.0016))

# ---------------------------------------------------------------- spare shells on the left wall, and the loose one
shell_holder(g, "body", -HALF - 0.0016, 0.040, 0.0240, 2, 0.0265)
shell(g, "round", (0, 0, 0), "red_paint", 0.0680)

for name, at in {"sight_rear": (0, -0.034, SIGHT), "sight_front": (0, 0.397, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.006, 0.055, 0.004),
                 "grip": (0, -0.068, -0.030), "guard": (0, 0.245, -0.0055), "load_point": (0, 0.052, 0.004), "trigger_pivot": (0, 0.002, 0.011)}.items():
    g.point(name, at)
finish(g, 2048, hold="PUMP", feed="SHELLS", chamber="PUMP", locks_open=False, brass=2, flash=1.4, pump_travel=0.072,
    eye_relief=0.25, grip_lean=22, guard_half=0.0243)

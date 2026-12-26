"""M4A1: flat-top receiver with a flip rear peep, four-rail handguard with ladder covers, stepped barrel, four-position stock.

0.84 m with the stock out. Barrel 368 mm (crown at y 0.466, birdcage to 0.512), butt pad at y -0.330, sight radius 0.37.
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _ar import *

g = Gun("m4a1")
FRONT = 0.328              # front post
HG0, HG1 = 0.158, 0.288    # handguard
RAIL = BORE + 0.0212       # the surface every rail sits on; its teeth reach 8.8 mm further


# ---------------------------------------------------------------- an accessory rail, light enough to run everywhere
def toothed(y0, y1, angle=0.0, count=None):
    """A toothed rail round the bore: angle 0 on top, 90 on the right, -90 on the left, 180 underneath."""
    low, top = 0.0078, 0.0106
    def section(y, inset=0.0):
        pts = [(-low, 0.0016), (low, 0.0016), (top - inset, 0.0050), (top - inset, 0.0062), (0.0078 - inset, 0.0088 - inset),
               (-0.0078 + inset, 0.0088 - inset), (-top + inset, 0.0062), (-top + inset, 0.0050)]
        return [(x, y, RAIL + z) for x, z in pts]
    base = prism([(y0, RAIL - 0.0006), (y1, RAIL - 0.0006), (y1, RAIL + 0.0046), (y0, RAIL + 0.0046)], low)
    out = [bevel(base, 0.0006, 1)]
    n = count if count is not None else int((y1 - y0 + 0.0046) / 0.0100)
    for i in range(n):
        a = y0 + 0.0004 + i * 0.0100
        out.append(loft([section(a, 0.0007), section(a + 0.0007), section(a + 0.0048), section(a + 0.0055, 0.0007)]))
    for o in out:
        turn(o, angle, "Y", (0, 0, BORE))
    g.add("body", "steel", *out)


def ladder(y0, y1, angle, ribs):
    """A rubber rail cover with cross ribs."""
    step = (y1 - y0) / ribs
    def section(y, high):
        return [(x, y, RAIL + z) for x, z in ((-0.0118, 0.0030), (0.0118, 0.0030), (0.0122, high - 0.0042), (0.0086, high), (-0.0086, high), (-0.0122, high - 0.0042))]
    rings = [section(y0, 0.0090)]
    for i in range(ribs):
        a = y0 + i * step
        rings += [section(a + step * 0.10, 0.0116), section(a + step * 0.62, 0.0116), section(a + step * 0.72, 0.0094), section(a + step * 0.98, 0.0094)]
    rings.append(section(y1, 0.0086))
    g.add("body", "polymer", turn(loft(rings), angle, "Y", (0, 0, BORE)))


upper(g, top=0.0215)
lower(g, "BG 94-0815", "AUTO")
grip_at = a1_grip(g, "polymer_stipple", nub=0.0048)
load = stanag(g)
barrel_nut(g, UPPER_FRONT, 0.158, 0.0280)
front_base(g, FRONT, 0.0092)
toothed(-0.0685, 0.1310)
# Position numbers stamped into the rail's left shoulder.
for i, mark in enumerate(("T3", "T9", "T15")):
    g.add("body", "white_paint", text(mark, (-0.0081, -0.0150 + i * 0.0600, RAIL + 0.0022), 0.0034, (-1, 0, 0), (0, -1, 0), 0.00006))
for y in (-0.040, 0.020, 0.080):
    g.add("body", METAL, bevel(box((0, y, RAIL - 0.0010), (0.0190, 0.0110, 0.0040)), 0.0008, 1))

# ---------------------------------------------------------------- the flip rear sight, standing
base = prism([(-0.0690, RAIL + 0.0050), (-0.0240, RAIL + 0.0050), (-0.0240, RAIL + 0.0120), (-0.0320, RAIL + 0.0175), (-0.0650, RAIL + 0.0175), (-0.0690, RAIL + 0.0145)], 0.0140)
cut(base, box((0, -0.0465, RAIL + 0.0050), (0.0218, 0.06, 0.0080)))
g.add("body", "steel", bevel(base, 0.0012, 2))
g.add("body", "steel_grey", bevel(knob((-0.0138, -0.0465, RAIL + 0.0085), (-0.0215, -0.0465, RAIL + 0.0085), 0.0072, 10, 0.0008), 0.0005, 1))
g.add("body", "steel_grey", screw((-0.0214, -0.0465, RAIL + 0.0085), (-1, 0, 0), 0.0030, 0.0006, "slot"))
g.add("body", "steel_grey", rod((-0.0148, -0.0300, RAIL + 0.0130), (0.0148, -0.0300, RAIL + 0.0130), 0.0024, n=14))
for s in (-1, 1):
    wing = prism([(-0.0600, RAIL + 0.0160), (-0.0360, RAIL + 0.0160), (-0.0390, SIGHT - 0.0030), (-0.0440, SIGHT + 0.0060), (-0.0540, SIGHT + 0.0060), (-0.0590, SIGHT - 0.0030)], 0.0016, s * 0.0110)
    g.add("body", "steel", bevel(wing, 0.0011, 2))
g.add("body", "steel", bevel(box((0, -0.0480, RAIL + 0.0195), (0.0206, 0.0200, 0.0080)), 0.0012, 2))
g.add("body", "steel_grey", *peep(-0.0480, SIGHT, 0.0046, 0.0072, 0.0030, base=RAIL + 0.0225))
g.add("body", "steel_grey", bevel(knob((0.0125, -0.0480, RAIL + 0.0250), (0.0200, -0.0480, RAIL + 0.0250), 0.0064, 10, 0.0008), 0.0005, 1))

# ---------------------------------------------------------------- barrel: stepped for the launcher clamp
g.add("body", "steel", lathe((0, 0.140, BORE), (0, 0.4665, BORE), [(0, 0.0125), (0.030, 0.0125), (0.033, 0.0092), (0.2550, 0.0092), (0.2570, 0.0073), (0.2850, 0.0073), (0.2870, 0.0092), (0.3265, 0.0092)], 24))
g.add("body", "steel_grey", knob((0, 0.4615, BORE), (0, 0.4668, BORE), 0.0104, 8))
hider = lathe((0, 0.466, BORE), (0, 0.512, BORE), [(0, 0.0096), (0.0030, 0.0096), (0.0042, 0.0111), (0.0452, 0.0111), (0.0460, 0.0102), (0.0460, 0.0052), (0.0100, 0.0052)], 20)
cut(hider, *[turn(box((0, 0.4920, BORE + 0.0111), (0.0028, 0.0230, 0.0140)), a, "Y", (0, 0, BORE)) for a in (0, 62, -62, 118, -118)])
g.add("body", "steel", hider)
g.add("body", "dark", rod((0, 0.478, BORE), (0, 0.480, BORE), 0.0046, n=16))
g.add("body", "steel_grey", rod((0, HG1, BORE + 0.0190), (0, FRONT - 0.02, BORE + 0.0190), 0.0028, n=10))


# ---------------------------------------------------------------- the four-rail handguard
def eight(y, r, cham=0.0095):
    pts = [(-r + cham, -r), (r - cham, -r), (r, -r + cham), (r, r - cham), (r - cham, r), (-r + cham, r), (-r, r - cham), (-r, -r + cham)]
    return [(x, y, BORE + z) for x, z in pts]


body = loft([eight(HG0, 0.0196), eight(HG0 + 0.003, 0.0214), eight(HG1 - 0.003, 0.0214), eight(HG1, 0.0196)])
vents = []
for i in range(4):
    for angle in (-45, 45):
        vents.append(turn(bevel(box((0, HG0 + 0.022 + i * 0.029, BORE + 0.0265), (0.0064, 0.0180, 0.0170)), 0.0028, 1), angle, "Y", (0, 0, BORE)))
cut(body, *vents, rod((0, HG0 - 0.01, BORE), (0, HG1 + 0.01, BORE), 0.0165, n=16))
g.add("body", METAL, body)
g.add("body", "dark", rod((0, HG0 + 0.001, BORE), (0, HG0 + 0.003, BORE), 0.0168, n=16))
g.add("body", "steel", rod((0, HG0, BORE + 0.0115), (0, HG1, BORE + 0.0115), 0.0030, n=10))
toothed(HG0 + 0.001, HG1 - 0.001)
for angle in (90, -90, 180):
    toothed(HG0 + 0.001, HG1 - 0.001, angle, 0)
    ladder(HG0 + 0.010, HG1 - 0.026, angle, 7)
    for y in (HG1 - 0.022, HG1 - 0.012):
        tooth = prism([(y, RAIL + 0.0040), (y + 0.0055, RAIL + 0.0040), (y + 0.0048, RAIL + 0.0088), (y + 0.0007, RAIL + 0.0088)], 0.0096)
        g.add("body", "steel", turn(tooth, angle, "Y", (0, 0, BORE)))
g.add("body", "steel_grey", *[screw((s * 0.0152, HG0 + 0.007, BORE - 0.0152), (s, 0, -1), 0.0028, 0.0008, "hex") for s in (-1, 1)])
cap = lathe((0, HG1 - 0.001, BORE), (0, HG1 + 0.008, BORE), [(0, 0.0230), (0.004, 0.0230), (0.006, 0.0180), (0.009, 0.0140)], 26)
g.add("body", "steel", bevel(cap, 0.0007, 1, 40))

# ---------------------------------------------------------------- the four-position stock
buffer_tube(g, -0.2450, 4)


def cheek(y, w, top, bottom):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=28, power=3.2)


body = loft([cheek(-0.1830, 0.0168, 0.0695, 0.0320), cheek(-0.1920, 0.0188, 0.0730, 0.0300), cheek(-0.2500, 0.0196, 0.0740, 0.0270), cheek(-0.3235, 0.0196, 0.0725, 0.0250)])
blade = prism([(-0.1960, 0.0360), (-0.3235, 0.0400), (-0.3235, -0.0540), (-0.3060, -0.0540), (-0.2900, -0.0400), (-0.2250, 0.0180)], 0.0118)
merge(body, blade)
window = prism([(-0.3060, -0.0330), (-0.3060, 0.0170), (-0.2540, 0.0170), (-0.2560, 0.0085), (-0.2920, -0.0280)], 0.04)
cut(body, window, *[bevel(box((s * 0.0208, -0.2680, 0.0500), (0.0055, 0.0840, 0.0125)), 0.0040, 1) for s in (-1, 1)])
g.add("body", "polymer", bevel(body, 0.0016, 1))
# The raised rims along both sides and the sling slot through the toe.
for s in (-1, 1):
    g.add("body", "polymer", bevel(sweep([(s * 0.0120, -0.2300, 0.0180), (s * 0.0120, -0.2890, -0.0375), (s * 0.0120, -0.3050, -0.0505)], flat_section(0.0024, 0.0050), up=(1, 0, 0)), 0.0008, 1))
    g.add("body", "dark", bevel(box((s * 0.0117, -0.3150, -0.0200), (0.0008, 0.0060, 0.0300)), 0.0003, 1))
pad = prism([(-0.3300, -0.0520), (-0.3228, -0.0560), (-0.3228, 0.0730), (-0.3300, 0.0700)], 0.0188)
cut(pad, *[box((0, -0.3305, -0.0420 + i * 0.0188), (0.05, 0.0026, 0.0042)) for i in range(6)])
g.add("body", "rubber", bevel(pad, 0.0016, 1))
# The adjusting latch under the tube.
lever = prism([(-0.1900, 0.0325), (-0.1900, 0.0268), (-0.2040, 0.0205), (-0.2330, 0.0090), (-0.2420, 0.0128), (-0.2180, 0.0250), (-0.2160, 0.0325)], 0.0064)
g.add("body", "polymer", bevel(lever, 0.0014, 2))
g.add("body", "steel_grey", *pins([(-0.2000, 0.0360)], 0.0180, 0.0030, 0.0007))

for name, at in {"sight_rear": (0, -0.0480, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, 0.512, BORE), "port": (0.018, 0.043, 0.052),
                 "handle": (-0.019, 0.022, 0.040), "grip": grip_at, "guard": (0, 0.225, BORE - 0.033), "load_point": load, "trigger_pivot": (0, 0.002, 0.016)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="CATCH", handle_pull=(0, -0.060, 0), bolt_travel=0.070, locks_open=True,
         eye_relief=0.155, peep=0.0072, grip_lean=25, guard_half=0.031)

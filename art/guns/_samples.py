"""Every ready-made part laid out in a row, to check the kit itself. Not a gun."""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

g = Gun("samples")
at = -0.55
def place(objects, dy):
    for o in objects:
        move(o, (0, dy, 0))
    return objects
g.add("body", "steel", *place(rail(0, 0.12, 0), -0.55))
g.add("body", "steel", *place([screw((0.01 * i, 0, 0.004), (0, 0, 1), 0.004, 0.0016, k) for i, k in enumerate(("slot", "hex", "cross", "plain"))], -0.40))
g.add("body", "steel", *place(front_post(0, 0.05, 0.02) + [box((0, 0, 0.012), (0.03, 0.02, 0.016))], -0.35))
g.add("body", "steel", *place(front_post(0, 0.05, 0.02, kind="ring"), -0.32))
g.add("body", "steel", *place(peep(0, 0.05, base=0.02), -0.29))
g.add("body", "steel", *place([notch(0, 0.05)], -0.26))
s = scope(-0.20, 0.06, 0.05, rings=(-0.12, -0.02))
for key, surface in (("body", "paint_black"), ("metal", "steel_grey"), ("glass", "glass"), ("dark", "dark")):
    g.add("body", surface, *s[key])
g.add("body", "steel", flash_hider(0.09, 0.135, 0.05), jacket(0.15, 0.30, 0.05, 0.018), knob((0, 0.32, 0.05), (0, 0.345, 0.05), 0.014))
g.add("body", "polymer_checker", grip((-0.15, 0.0), fingers=3), move(grip((-0.08, 0.0)), (0, 0, 0)))
g.add("body", "steel", trigger_guard(-0.03, 0.04, 0.0), trigger())
for i, m in enumerate((dict(curve=0.33), dict(lean=6), dict())):
    body, plate = magazine(0.10 + i * 0.09, 0.0, 0.16, **m)
    g.add("body", "steel", body)
    g.add("body", "steel_grey", plate)
g.add("body", "steel_grey", sling_loop((0, 0.36, 0.0)))
for i, k in enumerate(ROUNDS):
    cartridge(g, "body", (0.04, -0.50 + i * 0.05, 0.02), k)
shell(g, "body", (0.04, 0.15, 0.02))
belt(g, "body", [(0.02, 0.40, 0.05), (0.06, 0.40, 0.04), (0.08, 0.40, -0.02), (0.08, 0.40, -0.08)])
slide = box((0, 0.48, 0.05), (0.024, 0.16, 0.024))
serrations(slide, 0.44, 0.05, 0.012, 8)
slots(slide, [(0.0, 0.50, 0.062)], (0.012, 0.03, 0.01))
g.add("body", "steel", bevel(slide))
g.finish(1024)

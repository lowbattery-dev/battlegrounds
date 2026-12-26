# How to make a gun

Every gun is one Python script in `art/guns/`, run by Blender. It models the gun from real measurements, puts photo
materials with worn edges and dirt on it, and writes the model and textures into the game. The on-screen rig then does the
rest: hands, sights, recoil, reloading, knife, effects. The numbers that decide how a gun *plays* are in
`game/weapons/data/<id>.tres` and are already done. Don't change them.

**The standard is `art/guns/ak47.py`.** Read it first, and look at its pictures. A new gun must look as real as that one.

## The loop

```
sh art/guns/make.sh ak47 shape     # grey pictures of the shape, about 8 seconds
sh art/guns/make.sh ak47 512       # small textures and into the game, about 30 seconds
sh art/guns/make.sh ak47 2048      # the real thing
```

Then see it in the game (contact sheets, plus every picture at full size):

```
tools/godot/Godot_v4.8-stable_win64_console.exe --fixed-fps 60 --position 4000,4000 --path game -- --test=gun_preview --gun=ak47 --only=model --full --out=C:/some/folder
```

`--only` takes `model` (outside and in the hands), `part` and `empty` (both reloads), `moves` (pump or bolt, draw, knife, grenade).

## Gun space

Metres, true size. **x right, y towards the muzzle, z up.** The origin is where the trigger finger rests on the trigger's
face. The bore and the sights are on the centre plane, x = 0. (For a launcher whose sight sits beside the tube, keep the
sight at x = 0 and put the tube at x > 0.)

Useful real sizes: AK-47 0.87 m long, receiver 32 mm wide, bore 52 mm above the origin, sight line 103 mm above it.

## The script

```python
"""One plain line about the gun."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *          # brings in everything from kit.py too

g = Gun("uzi")
shell = prism([(-0.09, 0.02), (0.15, 0.02), (0.15, 0.07), (-0.09, 0.07)], 0.018)    # side outline of (y, z), half width
cut(shell, box((0.018, 0.03, 0.055), (0.012, 0.06, 0.014)))                           # ejection port
g.add("body", "steel", bevel(shell, 0.0009))
g.add("trigger", "steel_grey", trigger())
g.point("muzzle", (0, 0.30, 0.05))
g.finish(2048, hold="FOREGRIP", feed="GRIP", chamber="HANDLE_TOP")
```

### Shapes (`kit.py`)

| Call | Makes |
|---|---|
| `prism([(y, z), ...], half, x)` | a side outline given thickness: receivers, plates, levers |
| `loft([ring, ring, ...])` | a skin over cross-cuts: stocks, handguards, anything that changes shape |
| `oval((x, y, z), half_x, half_z, n=24, power=2.0)` | one cross-cut for `loft`. Power 2 is round, 4 a rounded box |
| `lathe(a, b, [(distance, radius), ...], n)` | turned on a lathe from a towards b: barrels, muzzles, knobs |
| `rod(a, b, r, r2)`, `pipe(a, b, outer, inner)` | bars and tubes |
| `box(centre, size, turn=(x, y, z) degrees)` | a block |
| `sweep(path, section, up)` | a section pushed along a path: guards, wire, straps. `round_section(r)`, `flat_section(wide, thick)` |
| `smooth_path(points, steps)`, `arc(centre, r, from, to)` | soft curves for outlines and paths |
| `text(words, at, height, facing, along)` | stamped or painted letters |
| `spring(a, b, radius, wire, turns)`, `ears(...)` | coil springs, bands round a sight line |
| `cut(obj, *cutters)`, `merge(obj, *others)` | take away, weld together. Cutters are used up |
| `bevel(obj, width, segments, angle)` | break the edges. **Do this to everything.** 0.4 to 1.5 mm |
| `move`, `turn(obj, degrees, axis, about)`, `mirror(obj)` | place it. `mirror` gives a copy on the other side |

### Ready-made details (`parts.py`)

`screw` (slot, hex, cross, plain), `pins`, `slots`, `holes`, `serrations`, `rail`, `front_post` (ears, ring, blade), `peep`,
`notch`, `scope`, `knob`, `flash_hider`, `jacket`, `grip` (with finger waves), `trigger_guard`, `trigger`, `magazine` and
`magazine_end`, `sling_loop`, `cartridge`, `shell`, `belt`. Each has a line in the file saying how to use it. Run
`sh art/guns/make.sh _samples shape` to see them all. Tune them or model your own where the real gun differs.

### Surfaces

| Name | For |
|---|---|
| `steel` | blued or parkerised receivers and barrels. Wears to bright metal on the edges |
| `steel_grey` | worked parts, pins, screws, levers |
| `bright` | bare metal: bolts, carriers, handles |
| `paint_black`, `paint_olive` | painted metal, scopes, launchers. Chips to metal |
| `polymer`, `polymer_green`, `polymer_tan` | plastic furniture |
| `wood`, `wood_dark`, `wood_grip` | oiled wood, grain along the gun. `wood_grip` has it running down a grip |
| `bakelite`, `rubber`, `cloth`, `brass`, `copper`, `glass`, `dark` (holes), `white_paint`, `red_paint` | the rest |
| any of `polymer`, `polymer_green`, `polymer_tan`, `wood`, `wood_dark`, `wood_grip`, `bakelite`, `rubber`, `steel`, `steel_grey` + `_checker`, `_stipple` or `_ribs` | the same with moulded or cut gripping texture |

A new surface is one line in `SURFACES` in `kit.py`; ask before adding one.

## Parts

Everything in `g.add(part, ...)` is modelled where it sits on the gun, except `round`.

| Part | What the rig does with it |
|---|---|
| `body` | always there (required) |
| `magazine` | leaves and comes back in the hand. Also a belt gun's box |
| `bolt` | goes back with each shot; turns and slides on a bolt-action |
| `handle` | a charging handle or lever that does not move with each shot. Without one, the hand pulls `bolt` |
| `trigger` | squeezes |
| `hammer` | falls and recocks; model it cocked; pivot `hinge_hammer` |
| `pump` | slides, and the left hand rides it |
| `cylinder` | turns a sixth with each shot, swings out to load |
| `cover`, `belt` | feed cover (turns up) and the belt hanging into it |
| `barrels` | break-open barrels and their fore-end; pivot `hinge_barrels` |
| `round` | ONE loose round or shell, base at the origin, nose along +y: `cartridge(g, "round", (0, 0, 0), "5.56")` |
| `projectile` | rocket, knife blade or crossbow bolt, modelled loaded; hidden when empty |

## Points: `g.point(name, (x, y, z))`

| Name | Where |
|---|---|
| `sight_rear`, `sight_front` | **the exact line of sight**: the middle of the peep or the top of the notch, and the top of the front post. Same z |
| `muzzle` | end of the barrel, on the bore |
| `port` | where empties fly out. Leave out for revolvers, break-open guns, launchers |
| `grip` | the middle of the pistol grip, where the palm is (for a rifle stock: the middle of its wrist) |
| `guard` | the underside of the fore-end where the left palm rests; for an upright front grip, its middle |
| `load_point` | where the left hand takes the magazine (about 60% of the way down it; for `GRIP` its base), or the loading port |
| `handle` | the charging handle, slide serrations or bolt knob: what the hand takes to chamber a round |
| `trigger_pivot` | where the trigger turns |
| `breech` | open rear of a rocket tube |
| `hinge_<name>` | pivots: `barrels`, `cover`, `tray`, `lever`, `cylinder`, `crane`, `bolt`, `hammer`, `magazine`, `nock`, `nock_rest`, `limb_tip` |

## Settings: `g.finish(2048, ...)`

Pistols and other small guns use 1024. Directions are in gun space too.

| Setting | Meaning |
|---|---|
| `grip_lean` | how far the bottom of the grip goes back, in degrees (AK 20, most pistols 12 to 18, a rifle stock's wrist 55 to 70) |
| `guard_half` | half the fore-end's width where the left hand is; for `FOREGRIP` the grip's radius |
| `hold` | `GUARD`, `FOREGRIP`, `PUMP`, `PISTOL` (both hands on the grip), `MAGAZINE`, `TUBE`, `NONE` |
| `feed` | `BOX`, `GRIP` (up through the grip), `SHELLS`, `BREAK`, `BELT`, `CYLINDER`, `MUZZLE` (rocket pushed in), `SWAP`, `STRING` (crossbow), `BLADE` |
| `barrel_gap` | from one barrel to the other on a gun that breaks open, for example `(0, 0, 0.03)` for one over the other |
| `chamber` | the last step from empty: `NONE`, `HANDLE_LEFT`, `HANDLE_RIGHT`, `HANDLE_TOP`, `CATCH` (`handle` is then the bolt catch), `SLIDE` (pulled by the left hand), `THUMB` (a slide that stays open: the right thumb lets it go), `BOLT`, `PUMP` |
| `handle_pull` | how the handle moves, e.g. `(0, -0.07, 0)` |
| `handle_turn` | degrees the handle turns instead of sliding, about `hinge_lever` (the G11's dial) |
| `handle_by_left` | a right-side handle that the left hand reaches over to |
| `load_way`, `load_rock` | the way the magazine leaves, e.g. `(0, 0, -1)`; degrees it rocks forward first (AK type 15 to 25) |
| `bolt_travel`, `pump_travel`, `bolt_lift` | how far these go back with each shot; degrees a turn-bolt lifts |
| `locks_open` | the bolt stays back when empty (false for AK and MP5 types, pumps and bolt-actions) |
| `eye_relief` | eye to rear sight when aiming. Rifles 0.18 to 0.25, SMGs 0.2 to 0.28, pistols 0.33, scopes 0.09 |
| `hip_offset`, `hip_turn` | moves and turns the whole gun at the hip, if it sits badly (bullpups, long stocks) |
| `flash`, `brass` | flash size next to a rifle's; 0 rifle case, 1 pistol case, 2 shotgun shell |

## What makes it look real

1. **Proportions first.** Work out real lengths, heights and angles before the first line, and check the side view against
   what you know of the gun. A wrong silhouette can't be saved by detail.
2. **The player sees it from behind, above and a little left, all the time.** The back of the receiver, the top cover, the
   rear sight, the charging handle and the stock's nose fill the screen. Spend the most care there. The far side of the
   muzzle matters least.
3. **Every part is made the way it is made in life**: stamped steel has pressed ribs and folded edges, milled steel has
   flats and cuts, plastic has a mould line and rounded corners, wood swells and tapers.
4. **Joints and fixings.** Real guns are assembled: pins, screws, rivets, a gap where two parts meet, a catch, a spring, a
   selector with its marks, sling loops. Count them on the real gun.
5. **Nothing perfectly sharp, nothing perfectly flat.** Bevel every edge. The bevels are what catches the light.
6. **Different materials next to each other**: a bright bolt in a black receiver, grey pins, dark holes behind openings.
7. **Holes must be dark inside.** Put a `dark` block behind ports, or the light shines through.
8. **The aimed view must work.** The front post stands in the middle of the rear sight, the target is clear above it, and
   nothing else stands higher than the sight line. Open rear sights up a little compared with life.
9. **Markings** are small and generic: safe and fire marks, a serial number of our own. Never a maker's name or logo.
10. No floating parts, no surfaces lying exactly on top of each other (they flicker): sink one 0.2 mm into the other.

## Budget

12,000 to 28,000 triangles for a long gun (32,000 at most, for the machine guns), 6,000 to 16,000 for a pistol. `text()` and
curved magazines cost the most: keep marks short, and pass `steps=10`. Parts that only show from the far side get fewer.
Rods of 24 to 32 sides near the eye, 12 to 16 elsewhere.

## Before you call it done

- [ ] The side view is unmistakably this gun.
- [ ] From the hip, aimed, firing and running it looks as good as the AK-47 next to it.
- [ ] The front sight is centred in the rear sight and the target is visible.
- [ ] Both reloads: the magazine or rounds go in where they should, and the last step touches the right part.
- [ ] The bolt, pump, hammer, cylinder or cover moves the right way.
- [ ] No warnings from `make.sh`, within the budget.

# How to add a gun

The screen rig (`game/weapons/viewmodel/`) shows and animates any gun described by a `GunModel`
resource. You write one build script; the rig does the hands, sights, recoil, reloading, knife,
grenades and effects. The numbers that decide how the gun plays (`weapons/data/<id>.tres`) are
already done: do not change them.

Four guns are built already. Copy the one closest to yours:

| Script in `weapons/models/build/` | Shows |
|---|---|
| `kestrel.gd` | rifle, hand under the handguard, magazine, charging handle on the left |
| `shrike.gd` | upright front grip, rocking curved magazine, a separate cocking handle |
| `robin.gd` | pistol: magazine up through the grip, slide, hammer, both hands on the grip |
| `heron.gd` | telescopic sight, bolt worked by the right hand, a fitted fore-end hand |

A gun with no model shows as a plain grey stand-in, so the game always runs.

## Step by step

1. Read `weapons/data/<id>.tres`: note `group`, `action`, `reload_style`, `shot`, `scoped`.
2. Create `weapons/models/build/<id>.gd`:

```gdscript
extends RefCounted
## One plain line about the gun: what it is like and how it loads.

const Kit := preload("res://weapons/viewmodel/mesh_kit.gd")
const Common := preload("res://weapons/models/build/_common.gd")


static func build() -> GunModel:
	var m := GunModel.new()
	var k := Kit.new(201)                    # any number: it fixes the colour speckle
	k.metal()
	k.box(Vector3(0, 0.035, -0.05), Vector3(0.042, 0.055, 0.2), 0.006)
	Common.pistol_grip(k)
	Common.trigger_guard(k)
	m.parts[&"body"] = k.mesh()              # "body" is the one part every gun needs
	m.parts[&"trigger"] = Common.trigger().mesh()
	m.sight_height = 0.1
	m.muzzle = Vector3(0, 0.044, -0.5)
	return m
```

3. Bake it, then look at it (commands below).
4. Fix what you see. Repeat until the checklist at the end passes.

## Gun space

- x is right, y is up, -z is towards the muzzle. Metres, true size.
- The origin is where the trigger finger rests.
- Every part is modelled where it sits on the gun, in this space. The one exception is `round`.
- The sights are on the centre plane (x = 0). For a launcher with the sight beside the tube, keep
  the sight at x = 0 and put the tube at x > 0 (`muzzle.x` follows).

```
            y
            |   rear sight                        front sight   <- sight_height (0.11)
            |      o                                   |
            |   ___|___________________________________|___
            |  |          receiver            fore-end      |======  muzzle (0, 0.044, -0.63)
     stock  |  |___________________________________________|          bore about y = 0.044
  <---------+--------*--------------[mag]-------------------> -z
         +z |     /   /  origin      |  |
            |    /grip/              |__|  load_point (0, -0.1, -0.09)
            |   /___/  right wrist          ^ left hand under the fore-end at z = -0.28
                (0.036, -0.07, 0.112)         left wrist (-0.05, -0.034, -0.215)
```

## Where the hands go: make your gun fit these

The hands are fixed shapes (only the fore-end and front-grip hands can be resized). Make the gun
fit the zone; use the offsets only for real differences.

### Right hand on a pistol grip (the usual)

- Grip side profile, (z, y): from (0.004, -0.004) down to (0.04, -0.11), back to (0.08, -0.10) and
  up to (0.06, -0.016). `Common.pistol_grip(k)` is exactly this. Half width 0.012 to 0.017.
- Fingers wrap the front at y -0.044, -0.063 and -0.081 and reach x = -0.022.
- The thumb lies along the left side at x = -0.027, y -0.01, z 0.0 to 0.07. Keep the frame there
  no wider than 0.022 to each side.
- The trigger finger reaches (-0.009, -0.024, -0.022). Trigger at the default `trigger_pivot`
  (0, -0.004, -0.016); the guard's bottom about y = -0.044.
- `grip_offset` / `grip_turn` move and turn the whole hand. If you move it, move the trigger and
  `trigger_pivot` by the same amount.

### Right hand on a rifle stock's wrist (no pistol grip)

Set `stock_wrist = true`. The hand is turned back about 35 degrees. Make the stock's wrist run
from about (z 0.025, y -0.02) to (z 0.095, y -0.06), half width no more than 0.018.

### Left hand, by `hold`

| hold | Make this | Where (before `hold_offset`) | Fitting |
|---|---|---|---|
| `GUARD` | a fore-end to rest on | underside y 0.016, hand covers z -0.22 to -0.33 | `guard` |
| `PUMP` | the same, as the `pump` part | the same; the hand rides the pump | `guard` |
| `TUBE` | a launcher tube | the same | `guard` = (r, centre y - r, centre y + r), `hold_offset.x` = centre x |
| `FOREGRIP` | an upright grip, a vertical rod | its middle at (0, -0.045, -0.2), 0.09 tall | `grip_radius` |
| `PISTOL` | nothing: it wraps the right hand | front of the pistol grip (0, -0.065, 0.005) | none |
| `MAGAZINE` | a magazine to hold | middle (0, -0.1, -0.09); at most 0.07 front to back, 0.032 wide | none |
| `NONE` | one-handed (ballistic knife) | hand out of sight | none |

- `guard = Vector3(half width, underside y, top y)` of your fore-end where the hand is, default
  (0.026, 0.016, 0.071). When it differs, the bake tool builds a hand wrapped round it
  (`left_hand` part) and sets `left_wrist`. `hold_offset.z` slides that hand along the gun and
  `hold_offset.x` is the fore-end's centre line.
- For the other holds `hold_offset` moves the hand and `hold_turn` turns it (degrees).

## Every field of `GunModel`

| Field | What it changes |
|---|---|
| `parts` | name to mesh; see the next table |
| `sight_height` | y of the line of sight; it is put exactly on the screen centre |
| `rear_sight_z`, `front_sight_z` | where the sights are along the gun |
| `eye_relief` | eye to rear sight when aiming. Rifles 0.17, SMGs 0.2 to 0.25, pistols 0.33, scopes 0.09 |
| `peep` | radius of a round rear peep, softened when aiming; 0.0079 with `Common.peep_ring`; 0 for none |
| `muzzle` | flash, smoke and tracers start here |
| `port` | empties fly from here. `Vector3(INF, INF, INF)` for guns that keep them (revolver, break-open, launchers, caseless) |
| `flash` | size compared with a rifle's; 0 for none (ballistic knife, crossbow) |
| `brass` | 0 rifle case, 1 pistol case, 2 red shotgun shell |
| `breech` | open rear of a rocket tube, for the back-blast smoke; INF for none |
| `hold`, `hold_offset`, `hold_turn` | left hand (above) |
| `grip_offset`, `grip_turn`, `stock_wrist` | right hand (above) |
| `guard`, `grip_radius` | size the fitted left hand |
| `left_wrist` | written by the bake tool; leave it |
| `trigger_pivot` | where the `trigger` part turns |
| `feed`, `chamber` | which loading animation (below) |
| `load_point` | where the loading hand takes hold; meaning depends on `feed` |
| `load_way` | the direction the magazine leaves the gun: (0,-1,0) down, (-1,0,0) left, (0,1,0) up |
| `load_rock` | degrees a magazine rocks forward as it comes free (AK type, about 14 to 20) |
| `handle`, `handle_pull` | what the last step grabs, and how far it moves (a vector, usually +z) |
| `handle_by_left` | a right-side handle worked by the left hand reaching over |
| `bolt_lift` | degrees a turn-bolt's knob lifts |
| `bolt_travel` | how far the `bolt` part goes back with each shot |
| `pump_travel` | how far the `pump` part slides |
| `locks_open` | bolt or slide stays back when empty. Set false for pump, bolt-action and MP5-like guns |
| `hinges` | named pivots and places (below) |
| `hip_offset`, `hip_turn` | added to the hip pose of the gun's group, if yours sits badly |

Hip, running, lowered and recoil poses come from the gun's `group`; kick size from
`gun_kick` in its data. Telescopic guns (`scoped`) vanish when aimed past 0.85, because the screen
display draws the scope view; still model the scope, it shows from the hip.

## Parts

| Part | Drawn and moved when |
|---|---|
| `body` | always (required) |
| `magazine` | carried by the hand while loading (also the belt's ammunition box) |
| `bolt` | goes back with each shot (not for pump or bolt action); turns and slides when a turn-bolt is worked |
| `handle` | charging handle or lever that does not move with each shot. Without it the hand pulls `bolt` |
| `trigger` | squeezes |
| `hammer` | falls with each shot and recocks; pivot `hinges.hammer`; model it cocked |
| `pump` | slides after a shot and at the end of loading from empty |
| `cylinder` | turns a sixth with each shot; swings out when loading |
| `cover`, `belt` | machine gun feed cover (turns) and the belt hanging into it |
| `barrels` | break-open barrels with their fore-end; turn about `hinges.barrels` |
| `round` | ONE loose cartridge or shell, modelled at the origin, nose to -z (`Common.cartridge()`, `Common.shell()`) |
| `projectile` | rocket, knife blade or crossbow bolt, modelled loaded; hidden when empty |
| `left_hand` | your own left-hand mesh, stored round its wrist; normally leave it to the bake tool |

Any other name (say `stock`) is just drawn with the gun.

## Loading: `feed`

`data.reload_style` decides the timing. `MAGAZINE` guns play one animation that lasts
`reload_time` (or `reload_empty_time`), and the new rounds are in at `reload_commit`. `ROUNDS` guns
play FIRST, NEXT (repeated) and FINISH. Every animation is stretched to these times for you.

| feed | For | Parts it uses | `load_point` | Other points |
|---|---|---|---|---|
| `BOX` | magazine ahead of the trigger or behind the grip, top or side | `magazine` | on the magazine's centre line about 0.09 from the gun (top: the top of it) | `load_way`, `load_rock`, `hinges.magazine` |
| `GRIP` | pistols, some SMGs | `magazine` | under the base plate | `load_way` along the grip |
| `SHELLS` | tube fed, one at a time (`ROUNDS`) | `round`, `pump` | the loading port, underneath | `load_way` |
| `BREAK` | double barrel | `barrels`, `handle` (top lever), `round` | middle of the breech face | `hinges.barrels` under and ahead of it, `hinges.lever` |
| `BELT` | belt machine gun | `cover`, `belt`, `magazine`, `handle` | on the ammunition box | `hinges.cover` (front of the cover), `hinges.tray` |
| `CYLINDER` | revolver (`ROUNDS`) | `cylinder`, `round` | centre of the cylinder | `hinges.cylinder`, `hinges.crane` below it |
| `MUZZLE` | RPG type | `projectile` | under the rocket, where the hand holds it when seated | none |
| `SWAP` | throw-away tube | `projectile` | unused | none |
| `STRING` | crossbow | `projectile` | where the fingers lay the bolt | `hinges.nock`, `nock_rest`, `limb_tip`; the string is drawn for you |
| `BLADE` | ballistic knife | `projectile` | middle of the blade | none |

A model whose feed does not suit the reload style still works: a magazine feed on a `ROUNDS` gun
loads like a tube, and `SHELLS` or `CYLINDER` on a `MAGAZINE` gun loads like a box.

## The last step from empty: `chamber`

It plays at the end of `BOX`, `GRIP` and `SHELLS` loading from empty, and at the start of every
`BELT` load. Break-open, revolvers and launchers need `NONE`.

| chamber | What the hands do | Set |
|---|---|---|
| `NONE` | nothing | |
| `HANDLE_LEFT` | left hand hooks a handle, pulls, lets go | `handle`, `handle_pull` |
| `HANDLE_RIGHT` | the right hand leaves the grip and pulls it (or the left reaches over with `handle_by_left`) | `handle` (x > 0) |
| `HANDLE_TOP` | left hand pulls a knob on top | `handle` |
| `CATCH` | left thumb slaps a catch, the bolt runs home | `handle` = the catch |
| `SLIDE` | overhand on a pistol slide, rack it | `handle` = top of the slide by the serrations |
| `BOLT` | right hand: lift, back, forward, down | `handle` = the knob, `handle_pull`, `bolt_lift`, `hinges.bolt` on the bore |
| `PUMP` | stroke the pump | `pump_travel` |

For `SLIDE` and `HANDLE_*`, `handle_pull` is measured from the forward position. When the hand
pulls the `bolt` part itself and `locks_open` is true, make `handle_pull.z` larger than
`bolt_travel`.

After a shot, `data.action` `PUMP` or `BOLT` works the pump or bolt for you (empties fly then).
Use `chamber = BOLT` with a bolt action and `chamber = PUMP` with a pump.

## Pivots: `hinges`

All have working defaults. Set one when the part turns about the wrong place.

| Name | Default |
|---|---|
| `barrels` | `load_point` + (0, -0.035, -0.03) |
| `cover` | (0, sight_height - 0.035, -0.11) |
| `tray` | (0, cover.y - 0.02, cover.z + 0.055) |
| `lever` | `handle` |
| `cylinder` | `load_point` |
| `crane` | cylinder + (0, -0.026, 0) |
| `bolt` | (0, muzzle.y, handle.z) |
| `hammer` | (0, muzzle.y, 0.04) |
| `magazine` | `load_point` + (0, 0.07, -0.035), the lip it rocks on |
| `nock` | (0, muzzle.y - 0.008, -0.1), the string drawn |
| `nock_rest` | nock + (0, 0, -0.14), the string fired |
| `limb_tip` | (0.17, nock.y, nock_rest.z + 0.03), the right limb's end |

## The mesh kit

`var k := Kit.new(seed)`, add shapes, then `k.mesh()`. Keep a gun under 12,000 triangles.

Colours: `Kit.BLACK, GREY, STEEL, BRIGHT, DARK, TAN, FURNITURE, WOOD, WOOD_LIGHT, RUBBER, BRASS,
COPPER, OLIVE, ORANGE, RED, WHITE`.

| Call | Makes |
|---|---|
| `k.metal(Kit.GREY)` | paint: blued or parkerised metal, for what follows |
| `k.polymer(Kit.TAN)` | paint: matt plastic |
| `k.paint(Kit.BRASS, 0.8, 0.35)` | paint: any colour, metallic, roughness |
| `k.wood()` or `k.wood(Kit.WOOD, Kit.WOOD_LIGHT, 0.016)` | paint: wood grain along z (cuts faces small, so it costs triangles) |
| `k.box(centre, size, 0.003, Basis(Vector3.RIGHT, 0.2))` | box with chamfered edges, optionally turned |
| `k.extrude(Common.profile([z1,y1, z2,y2, z3,y3]), x, half_width, chamfer)` | a side outline given thickness: receivers, stocks, magazines |
| `k.rod(from, to, radius, 10, radius_to, bevel)` | round or tapered bar |
| `k.pipe(from, to, outer, inner, 12)` | hollow tube with open ends: muzzles, launchers, scope rims |
| `k.lathe(from, to, PackedVector2Array([Vector2(0, 0.01), Vector2(0.05, 0.02)]), 12)` | turned shape: (distance, radius) |
| `k.hoop(centre, outer, inner, depth, 16)` | ring round the z axis: peeps, bands |
| `k.tube(PackedVector3Array([a, b, c]), radius, 6)` | bent wire or pipe: wire stocks, loops, crossbow limbs |
| `k.spring(from, to, coil_radius, wire_radius, turns)` | helical spring |
| `k.knurl(from, to, radius, 12, 4)` | rows of grip studs round a rod |
| `k.vented(from, to, radius, 8, 5)` | cooling jacket with slots |
| `k.lens(centre, radius)` | glass facing the eye, with a glint |
| `k.loft([ring_a, ring_b])` | skin between outlines; `Kit.ring(centre, u, v, sides)` makes one |
| `k.quad(a, b, c, d, out)`, `k.tri(a, b, c, out)` | single faces; `out` is the way they face |
| `k.edge_light = 1.0` | switch off the worn light edges (thin sights) |

Ready-made in `Common`: `trigger()`, `trigger_guard(k)`, `pistol_grip(k, colour)`,
`front_post(k, top, z, base)`, `peep_ring(k, top, z, base)`, `notch(k, top, z)`,
`cartridge(length, radius)`, `shell()`, `profile([...])`.

## Commands

`<godot>` is `tools\godot\Godot_v4.8-stable_win64_console.exe`.

Bake all guns, or name some (run after every change to a build script; it prints the triangles):

```
<godot> --headless --path game --script res://weapons/models/bake.gd -- harrier merlin
```

After adding a new file, import once:

```
<godot> --headless --path game --import
```

Pictures of one gun (model from both sides with and without hands, hip, firing, aimed, running,
every step of both reloads, draw, knife, grenade, crawl) as contact sheets:

```
<godot> --fixed-fps 60 --position 4000,4000 --path game -- --test=gun_preview --gun=harrier --out=C:/some/folder
```

Add `--only=model` (or `part`, `empty`, `moves`, comma separated) for some sheets only, and
`--full` to keep every picture at full size. `--position 4000,4000` keeps the window off screen.

Hand, knife and grenade shapes are rebuilt with `weapons/viewmodel/build_meshes.gd` (only if you
change `build_*.gd` there).

## Common mistakes

- **Forgot to bake**: the game loads `<id>.res`, not your script.
- **Sights off**: the top of the front sight must be at exactly `sight_height`, and at x = 0.
- **Rear sight hides the target**: a peep must be thin and open; a notch's gap must show the post.
- **Aimed view filled by the gun**: increase `eye_relief`, keep the back of the receiver low.
- **Hand floating or buried**: your part is outside its zone; check the "hands left" picture.
- **Trigger finger misses**: the trigger moved but `trigger_pivot` or `grip_offset` did not.
- **A part does not move**: it is still inside `body`, or its name is misspelt.
- **A part turns round the wrong place**: set its pivot in `hinges`.
- **The bolt jumps at the end of loading from empty**: `locks_open` true on a gun that should not.
- **`round` in the wrong place**: it is modelled at the origin, not on the gun.
- **Holes or black faces**: give `tri` and `quad` an `out` that points away from the solid; an
  `extrude` outline must not cross itself.

## Finishing checklist

- [ ] Bake prints no warning; under 12,000 triangles.
- [ ] Recognisable as its type from the side; no real maker's names or marks.
- [ ] Hands touch the gun in "hands left" and "hands above right", and at the hip.
- [ ] Aimed: front sight centred in the rear sight, target visible above it.
- [ ] Reload part: the magazine (or rounds) leaves and returns in the hand, nothing floats.
- [ ] Reload empty: the last step touches the right handle and the part moves with the hand.
- [ ] Pump or bolt guns: the "work" pictures show the stroke.
- [ ] Muzzle flash sits at the muzzle; empties leave the port.
- [ ] `--test=arsenal` still passes for your gun.

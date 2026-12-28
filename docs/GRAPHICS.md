# Graphics features

The owner's list, kept here so that every map and effect uses it. The owner added: they are not absolutely necessary, have as many as
possible, but **optimised for this laptop**. So smooth play comes first. A feature that cannot be made cheap enough is made simpler, kept
for the High setting only, or left out, and the table says so. The laptop it must run on has a small
graphics chip (Intel UHD 620) and the game uses Godot's Compatibility renderer, which has none of the last four built in. So
each is made by hand in a light form, has its own switch in the settings, and has a budget. The whole picture must stay at 60 frames a
second at 1280x720, and never fall below 30.

| # | Feature | What it means here | Where you see it | Cost allowed | Status |
|---|---|---|---|---|---|
| 1 | **PBR materials** | Every surface has a photographed colour, relief, roughness, metal and corner shade, and answers light like the real thing | Guns, gloves, props, walls, ground, soldiers | in the budget of each | **In the game**: guns, hands, props, walls, ground and soldiers |
| 2 | **Ridged fractal terrain** | Mountains and cliffs grown from ridged noise, then worn by simulated rain, with rock, scree, grass and snow by slope and height | Hills behind every map; the ground itself on Relay | 0.4 ms | **In the game** behind the firing range: ridged, worn by simulated rain, 44,000 triangles. Cost not measured yet. Drydock and Relay follow |
| 3 | **Procedural foliage** | Grass, shrubs, reeds and wind-bent pines grown by rules and scattered by soil, slope and shade; they sway in gusts and part for the player | Range, coast, Relay, Glasshouse | 0.8 ms | **Begun**: four kinds of dry grass that move in gusts, on the range. Far away it still reads as dots. Bushes, reeds and trees to build |
| 4 | **Particle simulation** | Sparks that bounce, embers carried by swirling air, spray, rain with splashes, drifting snow, leaves, dust pushed by blasts | Everywhere | 1.0 ms | **In the game**: sparks that bounce, embers and ash after blasts, leaves, dust, spray. Rain and snow are ready but no match uses them yet. Light rain about 0.3 ms, heavy rain and snow about 1; sparks and embers 0.3 to 0.4 ms of processor time |
| 5 | **Procedural city** | A town grown by rules: streets, blocks, houses with doors, windows, balconies, roofs, wires; some windows lit | Harbour town behind Drydock and the range; later a playable street map | 0.8 ms as a backdrop | To build |
| 6 | **Screen-space reflections** | Wet ground, puddles, the sea and polished floors mirror what is on the screen, and the sky where nothing is | Drydock above all, rain, interiors | 1.2 ms, only on wet surfaces | **In the game**: puddles, damp floors, the sea. 0.3 to 1.0 ms on land. The open sea would cost 1.7, so on this laptop it mirrors only the sky (switch `sea_reflections`) |
| 7 | **Volumetric clouds** | Clouds with real depth that drift, are lit through by the sun, and throw moving shadows on the ground | The sky of every outdoor map | 0.6 ms, drawn a little at a time | **In the game**: about 0.6 ms. A cloud before the sun dims the whole yard; moving shadows are seen on far land only |
| 8 | **God rays** | Beams of sunlight through gaps in the clouds, past cranes and roofs, and through windows into dusty rooms | All outdoor maps, sheds and halls | 0.6 ms | **In the game**: about 0.5 ms with the sun in view, nothing otherwise. Subtle at noon, clear at dawn. Beams through windows are ready (0.7 ms when standing inside one), but no map uses them yet |
| 9 | **Anamorphic lens** | The look of wide cinema lenses: long blue streaks from bright lights, oval blur, a hint of colour fringe and bend at the edges; black bars in film moments | Sun, lamps, muzzle flashes, blasts; kill replays, map intros, story scenes | 0.5 ms | **In the game**: about 0.6 ms facing the sun. Clouds, beams and lens together: 0.5 ms looking down the range, 1.3 facing the sun |

## The fifteen from 28 December

| Feature | Where you see it | Status |
|---|---|---|
| Procedural noise | Clouds, waves, dirt and wet patches, smoke | **In the game** |
| Softbox key light | Gun and soldier in the lobby, soft white panels gliding over the steel | **In the game** |
| Bump mapping | Walls, ground, guns, gloves | **In the game** |
| Instance scattering | Litter, weeds and chips on Drydock's ground | **In the game** |
| Roughness variation | Wet and oily ground, worn steel | **In the game**, could be stronger |
| Water refraction | Looking into the water at the quay | **In the game**, own switch |
| Practical lights | Lamps over doors, tubes (one flickers), a welder on the ship; warm windows and lamps on Relay | **In the game** |
| Volumetric steam | A valve on the quay and a drain by the paint shed | **In the game** |
| Depth of field | Lobby; the near parts of the gun while aiming | **In the game**, own switch, 0.4 ms while aiming |
| Bloom and colour grade | Lamps, sun on water, fire | **In the game** |
| PBR textures | Everywhere | **In the game** |
| Planar reflections | The calm basin mirrors shore, ship and cranes | **In the game** |
| Emissive bloom | Lamps, fire, tracers | **In the game** |
| Volumetric light | Sun beams through the paint shed's doors and windows | **In the game** |
| Colour grading | Calm morning grade on Drydock | **In the game** |

**The price:** on 29 December a match on Drydock was measured at 35 to 40 pictures a second at full screen, 49 at 1280x720. The goal is 60. What each part costs is in [SPEED.md](SPEED.md). Nothing new may be added before that is solved.

## Rules

- **Smooth first.** On this laptop nothing on the list may push a normal fight below 60 frames a second at 1280x720. If the sum is too much, the least visible features go first.
- **Worth it or out.** If the light version of an effect looks worse than leaving it out, it is not ready.
- **Restraint.** These serve the picture. Streaks, beams and reflections are strongest in rare moments, never a constant glare, and never in the way of seeing an enemy.
- **Baked where possible.** Terrain, town and plants are grown ahead of time by scripts in `art/`, and only drawn in the game.
- **A switch for each** in the settings, and three quality levels that set them together: Low, Medium (this laptop), High (a stronger PC).
- **Measured.** Each feature's real cost on this laptop goes into the table once it is built. The figures so far (27 December 2026) were taken in a 1280x720 window at the normal picture sharpness, while other work kept the PC busy, so they are rough and will be taken again on a quiet PC.

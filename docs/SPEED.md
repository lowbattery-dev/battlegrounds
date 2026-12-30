# How fast the game runs

Measured on 29 December, night, on the owner's laptop (i5-8250U, Intel UHD 620), Drydock, a team deathmatch played by the
test that plays like a person (`--test=human`, 30 seconds each, window off the screen, no other test running beside it).
The owner's own programs were open. A smooth game needs 60 pictures a second, which is 16.7 ms a picture.

## At the pause of 29 December, 3:45 in the morning

A quiet PC, nothing else of ours running, 1920x1080 with the 3D picture at 0.67, 5 against 5, 30 seconds each, after the
lighter surfaces, the quick smooth edges and everything else of the night were joined.

| Map | Program | Average | Slowest hundredth | Over 33 ms | Freezes over 80 ms |
|---|---|---|---|---|---|
| Drydock | developer version | 44 | 12 | 15 % of the time | 2 |
| Drydock | **Battlegrounds.exe** | **52** | 20 | 6 % | 0 |
| Switchyard | **Battlegrounds.exe** | **62** | 22 | 3 % | 0 |
| Relay | **Battlegrounds.exe** | **61** | 24 | 2 % | 0 |

The finished program needs a third less time for the rules (3.7 instead of 5.7 ms a picture) and does not freeze. So
`Play Battlegrounds.bat` starts it when it is there. Still open: the slowest moments (20 to 24, wanted 45), and Drydock,
whose picture costs the chip 17 ms.

The tables below are from earlier in the night, all with the developer version.

## The match, before and after tonight's cheaper soldiers

| Setting | Average | Slowest hundredth | Late by a picture (over 17.5 ms) | Over 33 ms | Freezes over 80 ms |
|---|---|---|---|---|---|
| 1920x1080, 3D at 0.67, 5 against 5, before | 40 | 15 | 91 % of the time | 22 % | 2 |
| the same, after | 37 | 14 | 92 % | 34 % | 3 |
| 1920x1080, 3D at 0.67, 6 against 6, before | 36 | 12 | 94 % | 37 % | 3 |
| the same, after | 38 | 13 | 92 % | 30 % | 4 |
| 1280x720, 3D at 1.0, 5 against 5, before | 49 | 17 | 66 % | 17 % | 2 |
| 1920x1080, vsync on, 5 against 5, after | 35 | 12 | 96 % | 34 % | 8 |

**The game is not smooth yet: it is far from 60.** The cheaper soldiers make no difference that can be seen through the
noise of this PC (two runs of the same thing differ by about 10 %). The freezes counted are mostly the first two pictures
as the loading cover lifts (60 to 90 ms).

## Who waits for whom (5 against 5 at 1920x1080, an average picture)

| Part | ms |
|---|---|
| Graphics chip, drawing the 3D picture | 20 |
| Processor: the rules (movement, weapons, bots), 1.5 steps a picture at 40 a second | 7 |
| Processor: telling the chip what to draw (230 draw calls) | 8.5 |
| Processor: everything else once a picture (soldiers' poses, screen display) | 5 |

Both the chip and the processor are over budget, so neither alone can be fixed to reach 60.

## What each part of the picture costs

A match standing still, three views, 1920x1080, 3D at 0.67 (`--test=cost`). One picture: about 25 ms. The PC drifts by
about 5 ms between measurements, so only the large lines mean anything.

| Part switched off | Saves |
|---|---|
| The yard itself (the map: 270 000 triangles, 140 draw calls) | 13 ms |
| Smooth edges (MSAA 2x) | 8 ms |
| Fog | 4 ms |
| Moving particles | 3 ms |
| Grade, lens and aim blur | 2 ms |
| Sun shadows | 2 ms |
| The gun and hands | 2 ms |
| All the soldiers, the screen display, glow, clouds | under 1 ms each |

A line for "soft shadow edges" showed 5 ms, but pictures taken with soft and hard edges are the same to the pixel, so
that was noise and nothing was changed.

## Hitches during play

A further run (1280x720, the PC in use, so only the causes mean something) listed every picture later than 45 ms:

- The first two or three pictures as the loading cover lifts: 75 to 80 ms, the graphics chip.
- After that nothing that happens only once (first shot of a gun, first death, replay, a sound) stands out: the late
  pictures come in runs whenever the rules take 8 to 10 ms a step and three or four steps pile up in one picture.
  At most three are made up now (four before).
- One run of pictures where 29 new objects are built during play (35 s in): not traced yet.

The Windows program (`art/exe/make.sh`) has not been measured.

## Length of a match

Ten bots at Regular on Drydock, two simulated minutes a run: 5.6 minutes to 50 kills before tonight; after it 7.1, 5.9 and
5.9 minutes. The runs differ a lot by chance, and the wish of 7 to 8 minutes is **not reached**.

## What would be needed to reach 60

1. A lighter Drydock: the map is half of the chip's work (merge meshes, fewer triangles and materials in the middle
   distance, stronger distance limits).
2. Cheaper fighters on the processor: every fighter costs about 0.25 ms a step just to stand and walk (the physics of
   moving), bots' thinking adds little (about 0.3 ms for eleven).
3. A choice in the settings for smooth edges off, and the 3D part smaller, for players who prefer speed to looks.

## A lighter surface, quick smooth edges (crew chip, 29 December)

The same picture for less work by the graphics chip. Drydock and Switchyard wear one surface shader
(`maps/common/surface.gdshaderinc`); Relay has its own light one.

| Step | What it does | Gain |
|---|---|---|
| One lighter surface | No loops over oil, doors and ways for every pixel: how near those are is worked out per corner when the map is baked (`maps/common/surface_shade.gd`). One colour read instead of two, bumps only within 16 m | the wall shader costs 2.2 ms over a flat colour (5.0 before), at 1280x720 with 3D at 0.67 |
| Quick smooth edges | FXAA inside the last pass, with a little sharpening, instead of drawing every edge twice (MSAA 2x). MSAA is still there as "Finest edges" | at 1280x720 the chip saves 0.7 to 1.5 ms over MSAA; at 1920x1080 MSAA itself was measured at 8 ms (not measured again alone) |
| Lettering | One soft halo behind each word, not two | screen display: 108 draw calls to 88 |
| Things of the yard | Their baked light is read at their corners, bumps only within 16 m | with the surface |

Tried and not kept:
- Lettering from distance fields (108 to 65 draw calls): it broke the shapes of some letters.
- Switching off the sky's share in the haze: under 1 ms, not worth a change in the look.
- The baked light per corner as well: it needed twice the triangles.

## What the slow pictures are (crew chip, 30 December)

`--test=human` now writes `slow.csv`: every picture later than 22 ms with the chip's time, the rules' time and steps,
draw calls, effects in the air and what was made at that moment. Six runs with the program of 29 December (5 against 5,
30 seconds each, 1920x1080, the owner working at the PC, so slower than the quiet night):

| Map | Average | Slowest hundredth |
|---|---|---|
| Drydock | 41 and 38 | 14 and 14 |
| Switchyard | 38 and 41 | 16 and 14 |
| Relay | 39 and 48 | 15 and 18 |

- The **slowest hundredth** (64 to 66 ms a picture) is the rules more than the chip: 22 to 28 ms of rules in 2.5 to 2.8
  steps, on top of 20 to 23 ms of chip. Single steps of 22 to 60 ms come from making something in the middle of a fight:
  the scrape of a first slide (made in code, 40 to 60 ms), a gadget, a thrown thing, the pack of the fallen, the dropped
  gun of the first death.
- The **usual picture** (22 ms) is the chip: 17 to 19 ms of it. Switched off one by one (`--test=cost`, 0.67): the yard
  10 ms, the soldiers 3, fog 3, gun and hands 2, screen display 2; drawing the 3D picture at 0.5 instead saves only 3.
- Smoke was in the air in four slow pictures of ten, but is not what makes the slowest ones.

## What was done (crew chip, 30 December)

| Step | What it does | Gain |
|---|---|---|
| Cards cut to their picture | Smoke, fire, steam and the grenade's cloud paint eight-cornered cards measured per cell (`art/fx/outline.js`, `fx/outline.gdshaderinc`) instead of squares | burst sheets 44 % of the square is painted, sprites 37 %, flames 75 %; the pictures are the same to the eye |
| Several explosions at once | The second one within 2.5 s gets three quarters of the large clouds, the third half (a little larger); past ten views' worth of large sheets a further one adds no smoke | see below |
| Steady speed | Chip over 16 ms for half a second: the 3D picture 5 % smaller, never below 0.55; back up after six seconds under 12.5 ms. A switch in the settings, on | it acted every 1.5 s before and went to 0.5 |
| Warm-up behind the loading cover | Slide scrapes, thrown things, gadgets and the pack are made or read before play, and kept | takes away the 40 to 60 ms a first slide cost, and the reading from disk of the others |

**Not measured: the speed after these steps.** Seven crews kept the PC busy all afternoon and a run that wants the PC to
itself (`heavy.js --alone`) never got it. What is certain is counted, not timed: the painted share of each card above,
and the pictures (films with whole and with cut cards differ by under 0.1 grey level in 255). Next quiet hour:
`--test=blast_film --cost` and two `--test=human` runs a map, against the program of 29 December.

Tried and not kept:
- Coarser far meshes (`mesh_lod_threshold` 4 instead of 1): not one triangle fewer, these meshes carry no coarser copies.

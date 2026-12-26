# Work log

How far the game has come, and where to pick it up. Newest entry first.

**Now:** milestone 2 of 9, movement and the rifle on a test range. All parts are built and joined together. Paused on 26 December 2026 while fixing a freeze on the first shot.
**To resume, tell Claude:** "Read LOG.md and carry on from where you left off."

## Milestones

| # | Milestone | Status |
|---|---|---|
| 1 | Research and design | Done |
| 2 | Movement and one rifle on a test range | Nearly done |
| 3 | Bots | Not started |
| 4 | Team Deathmatch on Drydock | Not started |
| 5 | Bomb, Zone and kill replays | Not started |
| 6 | Menu, settings and ranks | Not started |
| 7 | All weapons, two more maps, killstreaks and perks | Not started |
| 8 | Story with voices | Not started |
| 9 | Polish and the Windows .exe | Not started |

## Milestone 2 in detail

| Part | Status | Where |
|---|---|---|
| Movement: walk, sprint, crouch, jump, climb, stairs | Done, checked | `game/player/` |
| Rifle rules: fire rate, recoil, spread, reload, damage | Done, checked | `game/weapons/` |
| Health and body-part damage | Done, checked | `game/core/` |
| Screen display, tuning panel (F1), pause menu (Esc) | Done | `game/ui/` |
| Rifle model, hands and animation | Done | `game/weapons/viewmodel/` |
| Sounds | Built, but nobody has listened to them yet | `game/audio/` |
| Test range: lanes, moving targets, timed yard, climbing course | Done | `game/maps/` |
| Impacts, bullet marks, tracers, brass | Done | `game/fx/` |
| Joined together | Done | |
| Freeze on the first shot | **Cause found, not fixed** | see below |
| Code review | Not started | |
| Your playtest | Waiting | |

### Frame rate on this PC, full screen

| Test | Average | Slowest 1% | Worst frame |
|---|---|---|---|
| Normal run | 87 fps | 40 fps | 49 ms |
| First ever launch | 85 fps | 17 fps | 548 ms |

The target is 60 fps and never below 30. Normal runs meet it. The first launch does not, because of the freeze below.

### Known problems

1. **The game freezes for about half a second on the first shot after a first launch.** The graphics driver prepares each effect the first time it appears: the first brass case takes 251 ms, the first bullet impact 253 ms, getting hurt 63 ms and the first headshot marker 36 ms. The warm-up in `game/fx/fx.gd` runs but does not cover these.
2. The sounds were judged only by measurements. The gunshot most of all needs your ears.
3. The most triangles in view is about 180,000 counting shadows, over the 150,000 budget. It runs fine now, but bots will add more.

### Next steps, in order

1. Fix the freeze: show a short loading cover at start, and behind it play every effect once at full size in front of the camera (each impact surface, a brass case, a tracer, the muzzle flash, the hit markers and the red screen edges). Then clear them and lift the cover. To check, delete the `shader_cache` folder in the game's user folder first, then run the frame rate test.
2. Have the code reviewed for bugs, and fix what is found.
3. Look at the yard and the climbing course in pictures with the finished rifle.
4. You playtest. Double-click `Play Battlegrounds.bat`, press F1 to adjust how it feels, and say what is wrong.
5. Once you are happy with the sounds, delete the `downloads/` folder (about 520 MB). It is kept until then in case the gunshot has to be remade.

### Commands

```
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=mechanics
tools\godot\Godot_v4.8-stable_win64_console.exe --path game -- --test=perf
tools\godot\Godot_v4.8-stable_win64_console.exe --fixed-fps 60 --path game -- --test=tour --out=C:/some/folder
```

The first measures movement and shooting (39 checks). The second measures the frame rate. The third saves pictures of the main views.

## Entries

### 26 December 2026

- Studied the original game and wrote the design. You approved it and asked for killstreaks, perks, ranks and kill replays, so they are now in the plan.
- Downloaded Godot 4.8 (checked against its official checksum) and the CC0 gun sound library.
- Tested the graphics chip: about 250 fps with shadows and close to our triangle budget, so there is room for good looks.
- Wrote movement, the rifle's rules, recoil, damage and health. An automatic check drives the player like a robot: 39 of 39 checks pass.
- Fixed a bump when walking down stairs, quick trigger taps getting lost, and click-to-aim sticking after a menu closes.
- Built the screen display, tuning panel, pause menu, rifle with hands and two reload animations, 106 sound files, the test range and all bullet effects.
- Joined everything together. Then brightened the rifle, moved it to a proper shoulder position, made the brass a sensible size, made the flash visible when aiming, and made the lane signs and score panel readable.
- Measured the frame rate and found the first-shot freeze.

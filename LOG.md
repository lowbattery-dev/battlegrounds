# Work log

How far the game has come, and where to pick it up. Newest entry first.

**Now:** milestone 2 of 9: movement and all the guns on a test range. The rules for all 43 guns work. Their models, animations and sounds are being built.
**To resume, tell Claude:** "Read LOG.md and carry on from where you left off."

## Milestones

| # | Milestone | Status |
|---|---|---|
| 1 | Research and design | Done |
| 2 | Movement and all the guns on a test range | In progress |
| 3 | Bots | Not started |
| 4 | Team Deathmatch on Drydock | Not started |
| 5 | Bomb, Zone and kill replays | Not started |
| 6 | Menu, settings and ranks | Not started |
| 7 | Two more maps, loadouts with attachments, killstreaks and perks | Not started |
| 8 | Story with voices | Not started |
| 9 | Polish and the Windows .exe | Not started |

## Milestone 2 in detail

| Part | Status | Where |
|---|---|---|
| Movement: walk, sprint, crouch, lie down, dive, jump, climb, stairs | Done, checked | `game/player/` |
| Rules for all 43 guns: fire rate, recoil, damage, reloads, bullets through walls | Done, checked | `game/weapons/` |
| Knife, grenade, rockets, crossbow, explosions | Done, checked | `game/weapons/` |
| Test range, screen display, effects | Done | `game/maps/`, `game/ui/`, `game/fx/` |
| Freeze on the first shot | Fixed | `game/core/loading_cover.gd` |
| Code review by four reviewers and four sceptics | Done: 20 confirmed findings, 19 fixed, 1 waits for bots | |
| System that shows and animates any gun | Being built | |
| Sounds for all 43 guns | Being built | |
| Armoury screen and sniper scopes | Being built | |
| Range extras: drone, long shots, walls to shoot through | Being built | |
| Models for the other 39 guns | Next | |
| Your playtest | Waiting | |

### Known problems

1. Until the models are in, every gun looks like the Kestrel, and there is no screen to pick one.
2. The sounds were judged only by measurements. They need your ears.
3. The first ever launch took up to 30 s on a busy PC while the graphics driver prepares everything. To be measured again when nothing else is running.
4. The most triangles in view is about 180,000 counting shadows, over the 150,000 budget. It runs fine now, but bots will add more.

### Next steps, in order

1. Join the four parts being built. If the PC was switched off midway, their working copies may be gone. The task descriptions are saved in `downloads/arsenal/` on this PC.
2. Build the other 39 gun models, following `docs/GUNS.md`.
3. Test every gun in the hands, then review the new code.
4. Measure the frame rate and the first launch again.
5. You playtest. Double-click `Play Battlegrounds.bat`, press B for the armoury and F1 to adjust how it feels.
6. Once you are happy with the sounds, delete the `downloads/` folder.

### Commands

```
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=mechanics
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=arsenal
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=ballistics
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=roam
tools\godot\Godot_v4.8-stable_win64_console.exe --path game -- --test=perf
tools\godot\Godot_v4.8-stable_win64_console.exe --fixed-fps 60 --path game -- --test=tour --out=C:/some/folder
```

In order: movement and shooting (56 checks), every gun against its numbers (about 420 checks), walls, blasts, rockets and bolts (30 checks), a robot running wild to find holes in the map, the frame rate, and pictures of the main views.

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
- Evening: fixed the freeze. The driver prepares each material twice, for plain light and for being lit by a flash, and the old warm-up only did one.
- You asked for the full weapon range of the original. Collected the numbers of all 42 guns from the wiki and rebuilt the rules for them: bursts, pump and bolt action, loading one by one, rockets, bolts, bullets through walls.
- Rebuilt recoil and ground feel on the principles of the original, and added lying down, diving, the knife and grenades.
- Reviewers confirmed 20 problems. The worst: a gate post let you climb out of the map and fall forever, and recoil changed with the frame rate. 19 are fixed. The last one, bullets cracking past your head, needs bots that shoot at you.

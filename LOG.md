# Work log

How far the game has come, and where to pick it up. Newest entry first.

**Now:** milestone 2 of 9: movement and all the guns on a test range. Everything is being raised to a professional look: real gun names and models, gloved arms, a photo-textured range, film-like effects, a new screen display.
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
| Rules for the 43 Black Ops guns and the M4A1 | Done, checked | `game/weapons/data/` |
| Five more guns: SCAR-H, Kar98k, Barrett .50cal, Intervention, MP40 | Numbers done, models and sounds being built | `game/weapons/data/` |
| 32 further guns | Numbers done, the rest comes later (your decision) | `game/weapons/data/` |
| Knife, grenade, rockets, crossbow, explosions | Done, checked | `game/weapons/` |
| System that shows and animates any gun | Done | `game/weapons/viewmodel/` |
| Gloved arms with fitted fingers | Done | `art/hands/`, `game/weapons/viewmodel/hands/` |
| Gun models, made by scripts in Blender | Being built, AK-47 is the standard | `art/guns/`, guide in `docs/GUNS.md` |
| Range with photographed surfaces, real sky, colour grade | First pass done, second being built | `game/maps/`, `art/world/` |
| Smoke, fire, muzzle flashes, bullet marks | Done | `game/fx/`, `art/fx/` |
| Sounds for the 43 guns, handling, moves | Done, judged by measurements only | `game/audio/` |
| Sounds for the five extra guns | Being built | `game/audio/` |
| Screen display, armoury with turning 3D guns, menus | Being rebuilt | `game/ui/` |
| Remote control, so an agent can really play | Done | `playtest/play.js` |
| Play it from A to Z, then a fresh agent plays it, then fixes | After the parts above are joined | |
| Your playtest | Whenever you like; work goes on without waiting (your decision) | |

Also under way, for milestones 3 and 4: the bots' brain and the Team Deathmatch around it (`game/bots/`, `game/match/`), the soldiers (`game/characters/`, `art/soldier/`) and the Drydock map (`game/maps/drydock/`). And your list of nine graphics features, from volumetric clouds to the anamorphic lens: what each means here, its place and its state are in [docs/GRAPHICS.md](docs/GRAPHICS.md).

### Known problems

1. The sounds were judged only by measurements. They need your ears.
2. The arsenal check sometimes fails on hits needed at 55 m with the sniper rifles and the M14. Probably the test robot aims a little off. To be looked at.
3. The range draws more than its budget (up to 390 draw calls, 280,000 triangles with shadows). The second pass brings that down.
4. The first ever launch took up to 30 s on a busy PC. To be measured again when nothing else is running.

### Next steps, in order

1. Join the guns, the second art pass and the new sounds as they arrive.
2. Bake every gun at full size: `sh art/guns/bake_all.sh`. It takes about two hours in the background.
3. Join the five extra guns. The 32 others come after the last milestone; follow `docs/GUNS.md`.
4. Remove what the old look needed: `models/build/`, `bake.gd`, `mesh_kit.gd`, `build_*.gd`, the old hand meshes.
5. Run all checks, measure the frame rate and the first launch with nothing else running.
6. Play it from A to Z with `playtest/play.js`, give it to a new agent to play, fix what is found.
7. Go straight on to milestone 3, the bots. You can playtest at any time: double-click `Play Battlegrounds.bat`, press B for the armoury.
8. Once you are happy with the sounds and looks, delete the `downloads/` folder.

### Commands

```
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=mechanics
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=arsenal
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=ballistics
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=roam
tools\godot\Godot_v4.8-stable_win64_console.exe --path game -- --test=perf
tools\godot\Godot_v4.8-stable_win64_console.exe --fixed-fps 60 --path game -- --test=tour --out=C:/some/folder
node playtest/play.js start
sh art/guns/make.sh ak47 512
```

In order: movement and shooting (56 checks), every gun against its numbers (about 420 checks), walls, blasts, rockets and bolts (30 checks), a robot running wild to find holes in the map, the frame rate, pictures of the main views, playing by remote control, and making one gun.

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
- You asked for real gun names, more guns, and a look that is anything but amateur. Watched more footage of the original and wrote down its art rules (`docs/LOOK.md`).
- Downloaded Blender 5.3.1, photographs and scanned props (all CC0, listed in `CREDITS.md`).
- Renamed all guns to their real names. Modelled the AK-47 as the standard, and wrote the gun kit and guide so that others can match it.
- New gloved arms with 20 bones each. A solver wraps every finger round the real shape of each gun.
- Rebuilt the range with photographed surfaces, a real sky and a colour grade, and all effects from rendered smoke and fire.
- Collected the numbers of 37 more guns from the wider series. You then chose to build five of them now (SCAR-H, Kar98k, Barrett, Intervention, MP40), the rest later, and to carry on without a stop between milestones.
- Built a remote control, so that an agent can play the game with real keys and mouse and look at the screen.

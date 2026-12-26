# Work log

How far the game has come, and where to pick it up. Newest entry first.

**Now:** milestones 2, 3 and 4 are being joined. All 49 guns are in. The first Team Deathmatch with bots on Drydock runs from start to finish. Attachments and gear are being built, the story is written, and more modes, menus and two maps come next.
**To resume, tell Claude:** "Read LOG.md and carry on from where you left off."

## Milestones

| # | Milestone | Status |
|---|---|---|
| 1 | Research and design | Done |
| 2 | Movement and all the guns on a test range | Built. Full-size textures are being made, last checks to do |
| 3 | Bots | Being finished |
| 4 | Team Deathmatch on Drydock | Runs from start to finish. Soldiers and map are being finished |
| 5 | Bomb, Zone and kill replays | Kill replays done, the two modes come next |
| 6 | Menu, settings and ranks | First menu done, the full one comes next |
| 7 | Two more maps, loadouts with attachments, killstreaks and perks | Attachments, gear and perks are being built |
| 8 | Story with voices | Written. The voices need your OK for a download |
| 9 | Polish and the Windows .exe | Not started |

## Where everything is

| Part | Status | Where |
|---|---|---|
| Movement: walk, sprint, crouch, lie down, dive, jump, climb, stairs; holding F to use things | Done, checked | `game/core/fighter.gd`, `game/player/` |
| 49 guns with their numbers: the 43 of Black Ops, the M4A1 and five more | Done, checked | `game/weapons/data/` |
| Models of all 49 guns, knife and grenade | Done, every one looked at in the hands | `art/guns/`, guide in `docs/GUNS.md` |
| Their full-size textures | Being made in the background, about 5 minutes a gun | `art/guns/bake_all.sh`, log in `build/bake_all.log` |
| 32 further guns | Numbers done, the rest comes later (your decision) | `game/weapons/data/` |
| Gloved arms with fitted fingers, reloads | Done | `art/hands/`, `game/weapons/viewmodel/` |
| Firing range | Done: painted signs, low sun, truck, real guns on the rack | `game/maps/range/`, `art/world/` |
| Smoke, fire, muzzle flashes, bullet marks | Done | `game/fx/`, `art/fx/` |
| Sounds | Done, judged by measurements only | `game/audio/` |
| Screen display, armoury, first menus | Done | `game/ui/` |
| Match: countdown, scores, spawns, medals, kill cams, end screens | Done, checked | `game/match/`, `game/ui/match/` |
| Bots that see, hear, take cover and work as a team | Being finished | `game/bots/` |
| Soldiers of both sides | Being finished | `game/characters/`, `art/soldier/` |
| Drydock | Being finished | `game/maps/drydock/` |
| Clouds, sun beams, lens; reflections, rain and snow | Being built, see [docs/GRAPHICS.md](docs/GRAPHICS.md) | `game/sky/`, `game/fx/weather/` |
| Attachments; gear and perks | Being built | `game/weapons/attachments/`, `game/gear/` |
| Story "Dead Reckoning": five levels, 314 spoken lines | Written | `docs/story/`, `art/voices/lines/` |
| Remote control, so an agent can really play | Done | `playtest/play.js` |

### Known problems

1. The sounds were judged only by measurements. They need your ears.
2. Frame rate, first launch and loading have only been measured while the PC was busy with other work. To be measured on a quiet PC.
3. The sun in the range's sky picture stands about 37 degrees away from where the light comes from. To be settled when the new clouds are joined.

### Next steps, in order

1. Join soldiers, bots, Drydock, clouds and weather as they arrive. Play Team Deathmatch from A to Z, let a new agent play it, and fix what is found.
2. Start the rest of this stage: Bomb and Zone, the full menus with ranks, the maps Switchyard and Relay.
3. Killstreaks, then the story: the engine for missions and the five levels.
4. Voices: only after your OK for the download. Samples first, for you to hear.
5. When `build/bake_all.log` says "all done": look at a few guns and commit the textures once.
6. Take out what the old look needed: `mesh_kit.gd`, `stand_in.gd`, `build_props.gd`, `gun.gdshader` and the old knife, grenade and pin meshes.
7. Measure frame rate, first launch and loading with nothing else running.
8. Once you are happy with the sounds and looks, the `downloads/` folder can go.

You can playtest at any time: double-click `Play Battlegrounds.bat`.

### Commands

```
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=mechanics
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=arsenal
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=ballistics
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=roam
tools\godot\Godot_v4.8-stable_win64_console.exe --path game -- --test=perf
tools\godot\Godot_v4.8-stable_win64_console.exe --fixed-fps 60 --path game -- --test=tour --out=C:/some/folder
tools\godot\Godot_v4.8-stable_win64_console.exe --fixed-fps 60 --position 4000,4000 --path game -- --test=gun_preview --gun=ak47,m16 --only=row --out=C:/some/folder
node playtest/play.js start
sh art/guns/make.sh ak47 512
```

In order: movement and shooting (72 checks), every gun against its numbers (about 470 checks; add `--guns=ak47,m16` for only those), walls, blasts, rockets and bolts (30 checks), a robot running wild to find holes in the map, the frame rate, pictures of the main views, pictures of guns in the hands, playing by remote control, and making one gun.

## Entries

### 27 December 2026

- The range's second pass is in: painted signs, a low sun through the clouds, an army truck, real guns on the rack. It draws half as much as before and loads faster.
- SCAR-H, MP40, Kar98k, Intervention and Barrett joined the armoury. The check that sometimes failed at 55 m was itself wrong: it counted a shot that never left the barrel, because the bolt was still moving. Fixed, all pass.
- Looked at all 49 guns in the hands: from the hip, aimed, firing, running and reloading. Fixed: thumbs in front of the sights on three guns, a sleeve that ended in mid-air, navy blue steel (now grey), pistols whose reload was hidden by a hand (the thumb now lets the slide go), and shells side by side in an over-and-under gun.
- The story is written, by three rival writers, a head writer and two critics: five levels, ten voices.
- The first whole match with bots was played on Drydock: 3000 to 2400.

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

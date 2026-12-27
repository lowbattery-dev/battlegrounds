# Work log

How far the game has come, and where to pick it up. Newest entry first. (This file was called LOG.md until 27 December.)

**Now:** paused on 28 December 2026 at about 5:10 in the morning, at the owner's request. Everything finished is in the game and on GitHub. Unfinished parts are saved on their own branches and listed under "Stopped half-way".
**To resume, tell Claude:** "Read LOGS.md and carry on from where you left off."
**To play:** double-click `Play Battlegrounds.bat` in this folder.
**Limit:** the weekly Claude limit starts again on 28 December at 20:00. The owner needs what is left for office work until then: do not start before, unless they say so. Their rule: stop, log and push when it reaches 70%.

## What the owner asked for in the night of 28 December, and where it stands

| Wish, shortened | Where it stands |
|---|---|
| Realistic explosions and flames | **In the game.** Built from professional fluid simulations (free, CC0), with the timing seen in gameplay videos: torn white flash that lights the ground, rolling fire, black smoke column, stones, dust ring, smoking ground. Kinds by weapon. Left: flying stones close to the eye are plain black triangles |
| Scopes and attachments, chosen in the lobby without restrictions | **In the game.** Lobby with five kits, kit page and gun workshop. New: holographic sight, 2x, 3x, muzzle brake, compensator, flash hider, choke, laser, lamp, bipod, slanted grip, light stock, cheek pad, long and short barrel. One in every place of the gun at the same time. Nobody has looked at each new part on each gun yet |
| Slide with C while running | **In the game.** 5 metres in 0.85 seconds. About 60 rules checked one by one and all good; looked at in a match. The test with hundreds of random slides has not run through to its end yet (the robot blew itself up with its own grenades, and the test took coming back to life for going through a wall) |
| Primary, secondary and a knife everybody has; mouse wheel button stabs in passing | **In the game.** Keys 1, 2, 3 or the wheel. Wheel button (or V) cuts at once, also while running past. Left: the strong stab with the right button ends with the forearm lying across the picture |
| Effects when a player drops | **In the game.** Falls differ by weapon, the gun spins away, dust, thud, a dark stain that grows slowly; when you die the view sinks, colour drains, sound goes dull |
| Clear feeling of hitting somebody (from the day before) | **In the game.** The part that is hit is knocked away at once, dust and blood, a snapping marker, "+100" a tenth of a second after the kill, enemies' tracers and muzzle flashes |
| Straight hands (from the day before) | **In the game** on all 48 guns in every movement: at most 24 degrees, before up to 120. Left: gloves still sink about 1 cm into some guns |
| Buildings and surroundings (from the day before) | **In the game.** Brick office, plastered paint shed, sheet-metal store, crates, litter; a real harbour town from a photograph, second yard with ship and cranes, new water. Left: see "Known problems" |
| No lag (from the day before) | **Partly.** Freezes at first shots and replays removed, picture gets a little coarser when the chip cannot keep up, calmer bots. **The speed has not been measured on a quiet PC since** |
| Fifteen graphics features | **Partly**, table in `docs/GRAPHICS.md` |
| Study gameplay videos and articles, take notes | Done; notes and study pictures are in `build/reference/` on this PC only |

## Milestones

| # | Milestone | Status |
|---|---|---|
| 1 | Research and design | Done |
| 2 | Movement and all the guns on a test range | Built. Full-size textures are done for 24 of 48 guns. Hands being perfected |
| 3 | Bots | Done by their builder; calmer and more human since 28 December. Not yet reviewed by fresh eyes |
| 4 | Team Deathmatch on Drydock | Playable from start to finish, with real buildings, a real harbour round it, new explosions, slide, knife and hits since 28 December |
| 5 | Bomb, Zone and kill replays | Kill replays done. The two modes are next |
| 6 | Menu, settings and ranks | Lobby with kits and gun workshop done on 28 December. Ranks are to do |
| 7 | Two more maps, loadouts with attachments, killstreaks and perks | Loadouts with all attachments, gear and perks done. The two maps and the killstreaks are to do |
| 8 | Story with voices | Written and spoken (314 lines). The engine for missions works; a test robot plays the opening of level 1. Not in the menu yet |
| 9 | Polish and the Windows .exe | Not started |

## Stopped half-way

Nine crews worked at the same time, each in its own copy (`build/crews/<crew>`) on its own branch (`crew/<crew>`, pushed). What they had finished is in the game. What they were in the middle of is the last commit of each branch, starting with "HALF:"; it is **not checked and not in the game**.

| Crew | Was busy with | Next for it |
|---|---|---|
| hands | gloves that sink into guns | that; then how each gun sits in the view |
| moves | aiming in and out, softness of the near parts while aiming | finish both; the strong stab; finish the random part of `--test=slide` |
| feel | sounds of hits and kills | sounds; cheaper soldiers |
| blast | done with its first round | real shapes for flying stones, a burning barrel and steam on Drydock |
| parts | long and short barrel on Spectre and Kiparis; its branch **is** in the game, being nearly finished | look at every part on every gun, aimed and in the hands |
| lobby | done | soldier less glaring, gun not behind the list in close-ups, look at 1920x1080 |
| smooth | speed in a match | measure, reach a steady 60; matches still a little short |
| yard | ground and lamps | bricks of the office half as large, crates of the right size, the ship's side with plates and weld seams |
| horizon | the row of houses behind the south wall | houses calmer (they look like toys), containers behind the fence, ship mirrored in the basin |

How to go on: orders in `build/crews/<crew>.md` and `BRIEF.md`, what was seen when joining in `build/crews/FEEDBACK.md`. First `git -C build/crews/<crew> merge main`, then the plan `build/crews/crew.js` (builder, critic, repair, last look) as a workflow. No critic has judged this night's work yet: the critics were left out to save the owner's limit.
Tools made tonight, all in `build/`: `heavy.js` (traffic light, now with a memory guard and `--mine`), `check.sh` (several checks side by side), `bake.sh` (bakes Drydock, 2 minutes).

## Known problems

1. Nobody has listened to any sound, old or new.
2. Speed is not measured since the big changes. Before them: range 66 frames a second, a match 48 to 50 with freezes.
3. A match of 6 against 6 to 30 kills took 3 minutes; to 50 it will take about 5, the plan is 7 to 8.
4. Drydock: bricks of the office twice too large near the door, some crates blown up, the first view from one start is a red container, the ship's side is a smooth sheet, the row of houses behind the wall looks like toys.
5. Explosions: stones close to the eye are flat black triangles.
6. Hands: gloves sink about 1 cm into some guns; throwing a grenade swings the forearm across the picture.
7. New attachments: not yet looked at one by one on every gun; long and short barrel may be missing on Spectre and Kiparis.
8. The remote control `playtest/play.js` cannot steer the player on the firing range (in a match it can). The game itself is fine there.
9. The old test `--test=screens` still looks for the old armoury page.
10. In the story, a guard sees the test robot where it should be able to slip past.
11. Bots use their gadgets badly.

## Next steps, in order

1. Play one whole match like a person and look at everything new together; measure the speed on a quiet PC.
2. Finish what the nine crews left (table above), then let critics with fresh eyes judge each part.
3. The features of the fifteen that are still missing or weak (`docs/GRAPHICS.md`).
4. A brand-new agent plays Team Deathmatch from A to Z and reports (`build/wip-27-dec/notes/playtest_BRIEF.md`), then fix.
5. Bomb and Zone, ranks, the maps Switchyard and Relay.
6. Killstreaks, then the five story levels.
7. Bake the remaining gun textures: `sh art/guns/bake_all.sh` (24 guns, about 5 minutes each).
8. Take out what the old look needed (`mesh_kit.gd`, `stand_in.gd`, `build_props.gd`), then the .exe.

What was asked for next to what the game does is in [docs/ASKED_AND_GOT.md](docs/ASKED_AND_GOT.md), decisions to review are in [docs/DECISIONS.md](docs/DECISIONS.md).

## Where everything is

| Part | Status | Where |
|---|---|---|
| Movement: walk, sprint, crouch, lie down, dive, jump, climb, stairs; holding F to use things | Done, checked | `game/core/fighter.gd`, `game/player/` |
| 48 guns with their numbers: the 42 of Black Ops, the M4A1 and five more | Done, checked | `game/weapons/data/` |
| Models of all 48 guns, knife and grenade | Done, every one looked at in the hands | `art/guns/`, guide in `docs/GUNS.md` |
| Their full-size textures | Done for 24 guns, the knife and the grenade | `art/guns/bake_all.sh` (skips what is done) |
| 32 further guns | Numbers done, the rest comes later (the owner's decision) | `game/weapons/data/` |
| Gloved arms with fitted fingers, reloads | Left hand made straight on 33 guns today; the rest is with crew "hands" | `art/hands/` (`fit.py ... --left`), `game/weapons/viewmodel/`, `game/weapons/models/refit_hands.gd` |
| Firing range | Done: painted signs, low sun, truck, real guns on the rack | `game/maps/range/`, `art/world/` |
| Smoke, fire, muzzle flashes, bullet marks | Done | `game/fx/`, `art/fx/` |
| Sounds of guns, steps, impacts; quiet shots for silencers | Done, judged by measurements only | `game/audio/` |
| Sounds of places: wind, water, gulls, room tones | In the game on Drydock and the range, never listened to | `game/audio/ambience/` |
| Voices: 314 story lines, 138 announcer lines | Recorded with the cast the owner chose | `art/voices/`, `game/audio/voices/` |
| Screen display, armoury, first menus | Done | `game/ui/` |
| Match: countdown, scores, spawns, medals, kill cams, end screens | Done, checked | `game/match/`, `game/ui/match/` |
| Bots that see, hear, take cover and work as a team | See milestone 3 | `game/bots/` |
| Soldiers of both sides | The better ones are in since today: real uniforms, helmets, faces, steadier walking, a designed fall for every kind of hit | `game/characters/`, `art/soldier/` |
| Drydock | Playable; looks are with crews "yard" and "horizon" | `game/maps/drydock/` |
| Clouds, sun beams, lens | In the game. No map uses the light shafts through windows yet | `game/sky/`, see [docs/GRAPHICS.md](docs/GRAPHICS.md) |
| Reflections, rain, snow, sparks | In the game: puddles, moving sea, sparks, leaves. Rain and snow exist but no match uses them yet | `game/fx/weather/` |
| Mountains and dry grass | Behind the firing range. Grass far away reads as dots, one hill looks like a dune | `game/land/`, `art/land/` |
| Attachments | Repaired today: launcher with its own ladder sight, taped magazines, true four times scope, sights that show over painted targets | `game/weapons/attachments/` |
| Grenades of all kinds, gadgets, 15 perks | In the game with a standard set. 11 of 16 points of the review repaired today | `game/gear/` |
| Announcers: Marrow for Lantern, Vesk for Corvane | In the game | `game/match/announcer.gd` |
| Story "Dead Reckoning" | Five levels written; all lines spoken; the engine for missions works and a robot plays the opening of level 1 (its landing place is still plain boxes) | `docs/story/`, `game/story/`, `docs/STORY_ENGINE.md` |
| Remote control, so an agent can play | Done. It stops the clock between moves, so it cannot feel lag | `playtest/play.js` |

## Commands

```
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=mechanics
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=arsenal
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=ballistics
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=attachments
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=gear --part=thrown
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=match --part=rules
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=roam
tools\godot\Godot_v4.8-stable_win64_console.exe --path game -- --test=perf
tools\godot\Godot_v4.8-stable_win64_console.exe --fixed-fps 60 --path game -- --test=tour --out=C:/some/folder
tools\godot\Godot_v4.8-stable_win64_console.exe --fixed-fps 60 --position 4000,4000 --path game -- --test=gun_preview --gun=ak47,m16 --only=row --out=C:/some/folder
node playtest/play.js start
sh art/guns/make.sh ak47 512
```

In order: movement and shooting (72 checks), every gun against its numbers (about 470 checks; add `--guns=ak47,m16` for only those), walls, blasts, rockets and bolts (30 checks), attachments (55), grenades, gadgets and perks (parts `thrown`, `gadgets`, `perks`, `bots`), the rules of a match (23; part `full` plays a whole one), a robot running wild to find holes in the map, the frame rate, pictures of the main views, pictures of guns in the hands, playing by remote control, and making one gun.

## Entries

### 28 December 2026, 3:20 to 5:10 in the morning

- The owner asked for work until 10:00, then for a stop at 70% of the weekly limit, then for a pause at 5:01. The limit stood at 65 to 66%.
- PC: an installed December update was waiting to restart it at about 7:22. With the owner's click, Windows may not restart it between 3:00 and 21:00.
- Studied in Brave, frame by frame: air strikes and burning wrecks in two games of the series, a real hand grenade in slow motion, burning petrol, a burning car, knife kills and a slide, the original's class menu and a newer attachment screen. Read a conference talk by the weapon designer of The Last of Us Part II: the feel of a gun is almost entirely the reaction of the one who is hit.
- Downloaded, with the owner's general yes for safe files under 50 MB: 28 archives of explosion, fire and smoke pictures by Unity Labs (CC0), 0.5 to 29 MB each, about 210 MB together, from Unity's own server; only pictures inside. In `downloads/unity-vfx/`, not on GitHub.
- Nine crews at once, 25 finished pieces joined, each after the usual checks. Found while joining and repaired: flames left over from the loading screen hung in the air, other soldiers' guns showed no attachments, forgotten key names.
- Checks at the end, on what is on GitHub: movement 85 of 86 (the kick of the M4A1 measured 0.675 degrees, wanted at least 0.7; the crew "parts" touched `player/recoil.gd`), shooting 30 of 30, match rules 23 of 23, thrown things 35 of 35, lobby 8 of 8 (all 48 guns, every part), attachments 56 of 57 (long and short barrel missing on Spectre and Kiparis). A whole match of 6 against 6 passed 15 of 15 at 4:51, before the knife, the new sights and the last pieces were joined. The finished state was started once in a window, without errors.
- Not run on the finished state: a whole match, all guns in one go, Drydock’s own test, first launch, speed on a quiet PC.

### 27 December 2026, 13:10 to 14:20

- The PC had restarted for a Windows update in the morning; nothing of the game was lost.
- Measured the speed on a quiet PC: range 66, match 48 to 50 frames a second with short freezes.
- The owner played for the first time and told us what is wrong (table above). A sixth rule was added: test like a person.
- Studied gameplay in Brave, frame by frame: all rifles of the original in slow motion, two matches of the original, a newer Black Ops, a harbour yard map, and a real shipyard.
- Joined the better soldiers and the repaired attachments that were left from the night. All checks passed: movement 72 of 72, shooting 30 of 30, attachments 55 of 55, match rules 23 of 23.
- **Found why the hand looked broken:** the left hand was turned 28 degrees the wrong way, backwards, so the wrist bent 80 degrees. Turned forward along the gun, it is now 3 to 13 degrees on all 33 guns with a fore-end; every one was looked at.
- Downloaded, with the owner's yes, free parts from Poly Haven (CC0): 47 models, 17 wall, roof and road surfaces and one harbour panorama, 300 MB; every file matches its checksum. They are in `downloads/polyhaven/`, not on GitHub, and not used yet.
- Repaired 11 points of the gear review: smoke and gas stay on their side of a wall, smoke fades softly where it touches things and darkens the ground, a grenade is no longer seen twice when thrown, a warning with an arrow shows a live grenade near you, an axe high in a wall can be taken back, your side's gadgets glow blue and the enemy's red, a flash hurts less when you turn away, ammunition pouches fall only when somebody can use them, nobody can collect more gadgets than allowed, a decoy no longer flashes at your own gun, and the perk without a use yet is not handed out.
- Checks at the end, on what is on GitHub: movement 72 of 72, shooting 30 of 30, attachments 55 of 55, thrown things 35 of 35, gadgets 20 of 20, perks 33 of 33, bots with gear 6 of 6, match rules 23 of 23. Not run: a whole match, all guns in one go, Drydock's own test.
- Wrote exact orders for five crews and started them; paused after about ten minutes at the owner's request.

### 27 December 2026, until 4:00 in the morning

- Worked from midnight until 4:00 with several helpers at a time, 19 commits.
- The range's second pass: painted signs, low sun, army truck, real guns on the rack; half the drawing work of before.
- SCAR-H, MP40, Kar98k, Intervention and Barrett joined. All 48 guns looked at in the hands and corrected: sights, thumbs, sleeves, grey steel, quicker pistol reloads.
- Bots, soldiers, Drydock and the match around them were joined, and the first whole matches were played. Fresh critics then judged each part. Sky, weather and Drydock are repaired; soldiers, bots, attachments and gear are not finished with this yet.
- Seven of your nine graphics features are in the game: photographed materials, particle simulation, reflections, volumetric clouds, sun beams, the cinema lens, and now ridged mountains behind the range. Plants are begun, the town is not.
- Attachments (14 kinds), eight thrown things, four gadgets and fifteen perks were built and joined.
- The story was written (five levels, ten voices). You chose the voices; all 314 lines were proofread in sounds and recorded, 11 minutes of speech.
- Match announcers: your sergeant if you fight for Lantern, the villain if you fight for Corvane.
- You gave five strict rules. They are in `CLAUDE.md`, and the background of the range was the first thing repaired by them: real mountains and dry grass instead of cones and pom-poms.
- The engine for story missions: checkpoints, subtitles, companions, guards who notice you, a radio dial and a compass. A robot plays the opening of level 1 with it.
- Corrected: there are 48 guns, not 49 as this log said for a while (42 of Black Ops, the M4A1 and five more).
- Checks at the end, on what is on GitHub: movement 72 of 72, shooting 30 of 30, match rules 23 of 23, a whole match 15 of 15. Drydock's own test ran out of time on the busy PC; the crew's run of it had passed. Attachments (49 of 49) and gear were last checked at 3 in the morning. Not run: all guns in one go, first launch, speed on a quiet PC.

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

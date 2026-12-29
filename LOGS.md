# Work log

How far the game has come, and where to pick it up. Newest entry first. (This file was called LOG.md until 27 December.)

**Now:** paused on 29 December 2026 at 3:50 in the morning, at the owner's request. Everything finished is in the game and on GitHub. No helper is running, nothing is half-joined.
**To resume, tell Claude:** "Read LOGS.md and carry on from where you left off."
**To play:** double-click `Play Battlegrounds.bat` in this folder. The real Windows program is `build\exe\Battlegrounds.exe` on this PC (made from this state; `sh art/exe/make.sh` makes a new one).
**Limit:** stop, log and push when the weekly Claude limit reaches 70 %. It stood at 10 % at the pause and starts again on 4 January 2027 at 20:00.

## What is new since the night of 28 December

| Part | You get | Still rough |
|---|---|---|
| Second map, Switchyard | A rail depot in winter light: rusty goods vans (two to walk through), tank wagons, a signal cabin in the middle with glass that breaks, a goods shed, real birch trees from photographs, fuel drums that blow up | Heavy: 205,000 triangles, planned 110,000. The red vans are too pink. Bots do not crawl under wagons |
| Third map, Relay | A radio station on a snowy ridge at dusk: two-floor building with warm windows, mast, dishes, cable trench, village in the valley, falling snow | Mountains a little smooth, rooms sparse, a few very long views |
| Bomb and Zone | Both modes from the lobby to the end screen: charge with your own hands on it, big blast shown to everybody, round cards, watching team mates, sides swap; the zone moves every minute. Bots play both | Nobody has played them by hand. Zone on Switchyard: the eastern side won all four test matches on the two new maps, once 88 to 5: the balance has to be looked at |
| Ten killstreaks | Keys 4 to 6, three chosen in the lobby: Sweep, Scuttler, Static, Supply Drop, Firewall, Sentry, Mortar Run, Gunhawk, High Sweep, Overwatch. Bots use them, kill replays show them | Not yet compared with the study pictures of the original (`build/reference/streak_*.jpg`), sounds never heard, only looked at on Drydock |
| Things that blow up or break | Fuel drums, gas bottles, panes of glass; real flying stones, earth fountain, petrol fireball, shells, burning strip | On Drydock none are placed yet. Three grenades at once are too slow. The first moment of a drum's fireball is too round |
| Gun in the hands | Arms no longer cross the picture; aiming is one quick pull; near parts go soft; the gun is loaded on the first draw, looked over in quiet moments, taken aside at a wall; every barrel on every gun | Gloves still sink about 1 cm into the M16, FN FAL, M72 LAW, Dragunov, AUG and Barrett (the M16 got worse) |
| Drydock | Riveted ship with scaffolding and a welder, crates of real size, letters A and B, rooms with things in them, steam; behind it a believable street, coloured containers, a mirrored basin, a ferry, a turning crane | Still heavy, see speed. Ship's inside, telephone, vice are plain; some papers look like a grinning mouth |
| Bots | Turn before they walk, do not stare at walls, do not wait in the open | A match to 50 takes about 6 minutes, planned 7 to 8 |
| Windows program | One command makes `Battlegrounds.exe`; it passes the same checks | Final version comes at the very end |

## Speed: the most important open point

Measured on a quiet PC at the pause, 1920x1080 with the 3D picture at 0.67, 5 against 5, 30 seconds each (goal: 60 on average, slowest hundredth above 45):

| Map | Program | Average | Slowest hundredth | Over 33 ms | Freezes |
|---|---|---|---|---|---|
| Drydock | developer version (how it was played until now) | 44 | 12 | 15 % of the time | 2 |
| Drydock | **Battlegrounds.exe** | **52** | 20 | 6 % | 0 |
| Switchyard | **Battlegrounds.exe** | **62** | 22 | 3 % | 0 |
| Relay | **Battlegrounds.exe** | **61** | 24 | 2 % | 0 |

At the start of the night it was 35 to 40 on Drydock. `Play Battlegrounds.bat` now starts the .exe, which is the largest gain of all.

Why: the maps ask too much of the small graphics chip (Drydock about 290,000 triangles and 160 draw calls with everything in the far view), the screen display alone makes 88 draw calls, and every fighter costs 0.25 ms a step only for walking. The full table is in [docs/SPEED.md](docs/SPEED.md).

## Next steps, in order

1. **Speed, before anything new.** Light far copies of walls, crates and wagons; hide what is behind buildings; merge draws; pack the screen display into one picture; cheaper walking in `core/fighter.gd`; lighter smoke. Measure alone after every step (`build/heavy.js --alone`, `build/speed.sh`).
2. **Play everything like a person**: three modes on three maps, every killstreak, in real time. Nobody has done that yet. Then critics with fresh eyes: none has judged this night's work.
3. The rough points of the table above; fuel drums, gas bottles and glass on Drydock (places are in the report of crew "yard": office windows at x -3.4 and 5.6, z 10; store window at x 15.9, z 10).
4. Second shift, orders already written in `build/crews/` on this PC: `sound.md` (the whole sound, music: 15 free pieces wait in `downloads/music/`), `lobby.md` (main menu, pictures of the maps, weapon colours, ranks, settings), `story1.md` to `story3.md` (the first three missions, which play on the three maps).
5. A brand-new agent plays the game from A to Z and reports (`build/wip-27-dec/notes/playtest_BRIEF.md`), then fixes.
6. Missions 4 and 5 (two new places), the remaining gun textures (`sh art/guns/bake_all.sh`, 24 guns), removal of what the old look needed (`mesh_kit.gd`, `stand_in.gd`, `build_props.gd`), the final .exe. Later the 32 further guns.

**How long:** about 15 to 20 hours of work: speed and rough spots 2 to 3, playing everything by hand and repairing 3 to 4, sound, menu and ranks 2 to 3, missions 1 to 3 4 to 5, missions 4 and 5 3 to 4, last test and the final .exe 1 to 2. (The first estimate of 10 to 15 counted on working until 10:00 on 29 December; the pause came at 3:50.) The story and the speed are the least certain. This night used 9 % of the weekly limit in 3.5 hours.

## How to go on with the crews

Ten crews worked at the same time, each in its own copy (`build/crews/<crew>`) on its own branch (`crew/<crew>`, all on GitHub, all joined). Orders are in `build/crews/<crew>.md`, the shared brief in `BRIEF.md`, what I saw in `FEEDBACK.md`, study pictures and notes in `build/reference/`. Before starting them again: take out the line about the pause at the top of `BRIEF.md` and its "Time" paragraph, delete `build/notice.txt`, set new times, `git -C build/crews/<crew> merge main`.
Tools in `build/`: `heavy.js` (traffic light: gives way to the owner, to memory and to disk space), `watch.ps1` (feeds it; start it first with `-Until HH:MM`), `get.js` (fetches from Poly Haven and ambientCG only, writes `downloads/LEDGER.md`), `round.sh` (joins pieces, checks them, pushes only a clean result), `wait.sh`, `who.sh`, `final1.sh` and `final2.sh` (prepare all maps, then every check in three waves, 12 minutes), `speed.sh`, `alarm.ps1` (beeps until Enter).

## Milestones

| # | Milestone | Status |
|---|---|---|
| 1 | Research and design | Done |
| 2 | Movement and all the guns on a test range | Built. Full-size textures are done for 24 of 48 guns. Gloves not perfect on six guns |
| 3 | Bots | Done, calmer and more human; not yet reviewed by fresh eyes |
| 4 | Team Deathmatch on Drydock | Playable from start to finish. Too slow, see above |
| 5 | Bomb, Zone and kill replays | First version in the game, all rules checked |
| 6 | Menu, settings and ranks | Lobby with kits, gun workshop, modes, rewards. Ranks, main menu and sound page are to do |
| 7 | Two more maps, loadouts with attachments, killstreaks and perks | First version of everything in the game |
| 8 | Story with voices | Written and spoken (314 lines). The engine works; half of mission 1 is built with plain boxes. Not in the menu yet |
| 9 | Polish and the Windows .exe | The .exe can be made. Polish not started |

## Known problems

1. Speed, see above.
2. Nobody has listened to any sound, old or new.
3. Nobody has played the new modes, maps and killstreaks by hand; they passed their automatic checks and were looked at in still pictures.
4. Killstreaks: that an enemy can steal a supply crate is not proven (the test failed twice, the thief stood 9 to 15 m away). The .exe crashed once while closing after a test on Relay; three later starts were clean.
5. The lobby shows the plan of a map, not its pictures (they are ready: `maps/*/overview_*.png`).
6. Two people's work met at the end: bomb rounds now put drums and glass back and clear the sky, but killstreaks inside Bomb were not looked at.
7. The old test `--test=screens` still looks for the old armoury page.
8. In the story, a guard sees the test robot where it should be able to slip past.
9. If a map's scripts change, it must be prepared again (`sh build/final1.sh`), or it loads slowly.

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
| Drydock | Playable in all modes | `game/maps/drydock/` |
| Switchyard and Relay | Playable in all modes | `game/maps/switchyard/`, `game/maps/relay/`, shared tools in `game/maps/common/` (`built_map.gd`, `map_bake.gd`) |
| Bomb and Zone | In the game | `game/match/modes/`, `game/bots/bomb_sense.gd`, `zone_sense.gd` |
| Killstreaks | In the game | `game/streaks/`, `art/streaks/` |
| Things that blow up or break | In the game | `game/fx/hazards.gd` |
| The Windows program | One command makes it | `art/exe/make.sh` |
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
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=match --part=bomb --map=1
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=streaks --part=rules
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=hazards
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=map --map=2 --do=ways,roam
sh art/exe/make.sh
tools\godot\Godot_v4.8-stable_win64_console.exe --path game -- --test=perf
tools\godot\Godot_v4.8-stable_win64_console.exe --fixed-fps 60 --path game -- --test=tour --out=C:/some/folder
tools\godot\Godot_v4.8-stable_win64_console.exe --fixed-fps 60 --position 4000,4000 --path game -- --test=gun_preview --gun=ak47,m16 --only=row --out=C:/some/folder
node playtest/play.js start
sh art/guns/make.sh ak47 512
```

In order: movement and shooting (72 checks), every gun against its numbers (about 470 checks; add `--guns=ak47,m16` for only those), walls, blasts, rockets and bolts (30 checks), attachments (55), grenades, gadgets and perks (parts `thrown`, `gadgets`, `perks`, `bots`), the rules of a match (23; part `full` plays a whole one), a robot running wild to find holes in the map, the frame rate, pictures of the main views, pictures of guns in the hands, playing by remote control, and making one gun.

## Entries

### 29 December 2026, 0:15 to 3:50 in the morning

- The owner, impressed by the explosions, asked to bring everything else to that level, to leave enough space on the laptop, to keep committing, and later to finish the running pieces and pause.
- **Space:** 17 GB were free at the start, 37 GB at the end. 18.5 GB of my own old copies of the game in the temporary folder and 2 GB of test pictures were deleted, after checking that nothing in them was missing from the project's history; 783 small scripts are kept in `build/old_scripts_26_27_dec.tar.gz`.
- **Checks skipped last night, done first:** all good (movement 86, guns 474, whole match 15). Found and repaired: guns with attachments were silent in kill replays.
- Studied in Brave, frame by frame: all rewards of the original (mortar, napalm, helicopter, door gunner, crate, little car), a match of Search and Destroy, a real rail yard, a real mountain station. Notes and sheets in `build/reference/`.
- Downloaded, all CC0 and each under 50 MB (list with sizes in `downloads/LEDGER.md`): photographs of a rail terminal and of snowy hills, about 15 surfaces, 15 pieces of music; and the 36 MB part of Godot's official export kit that makes Windows programs (MIT).
- Ten crews at the same time, 20 pieces joined. Three overlaps between crews were settled by hand.
- **Checks on the finished state:** movement 88 of 88, shooting 30 of 30, all guns 474 of 474, attachments 57 of 57, thrown things 35 of 35, gadgets 20 of 20, perks 33 of 33, things that blow up 44 of 44, lobby 8 of 8, killstreaks 65 of 66, match rules 23 of 23, a whole match on each of the three maps 15 of 15, Bomb 36 of 36 on Drydock and on Relay, Zone 16 of 16 (once 15 of 16 on Switchyard: one side made only 5 points). No script error anywhere. A robot running wild on Drydock 24 times: no way out, never stuck; the same on the two new maps earlier in the night. The Windows program was started and closed cleanly from the menu, on Drydock and on Relay.
- Not done: playing by hand, listening, critics with fresh eyes, first launch on a new PC.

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

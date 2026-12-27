# Work log

How far the game has come, and where to pick it up. Newest entry first. (This file was called LOG.md until 27 December.)

**Now:** paused on 27 December 2026 at 14:20, at the owner's request. Everything finished is in the game and on GitHub. Five jobs were stopped half-way; they are saved on their own branches and listed under "Stopped half-way".
**To resume, tell Claude:** "Read LOGS.md and carry on from where you left off."
**To play:** double-click `Play Battlegrounds.bat` in this folder.

## What the owner said after playing (27 December), and where it stands

| The owner's words, shortened | Where it stands |
|---|---|
| "The hand is looking like broken or twisted, it shall be straight" | **Fixed for standing and aiming on 33 guns.** The wrist was bent 80 degrees, now 3 to 13. Pistols, front grips, and everything that moves (reloading, knife, grenades) still need it: crew "hands" |
| "Doesn't give a clear feel that the enemy is being shot at" | Better soldiers with real falls are in. The clear hit itself (jerk, blood, "+100", sounds) was just begun: crew "feel" |
| "Movements are laggy" | Measured: a match runs at 48 to 50 frames a second with short freezes, which feels like stutter. The repair was just begun: crew "smooth" |
| "Graphics are not so good in terms of the surrounding buildings" | 300 MB of free scanned building parts and a real harbour photograph are downloaded and ready. Building was just begun: crews "yard" and "horizon" |
| "Watch some more videos and gameplays" | Done for this round, frame by frame: how hands hold guns, what a hit looks like, how fast aiming is, how real yards and streets look |
| "Test as a human and see if you find any hesitation" | Now rule 6 in `CLAUDE.md`. A test player that plays in real time and feels every stutter is half written (crew "smooth") |

## Milestones

| # | Milestone | Status |
|---|---|---|
| 1 | Research and design | Done |
| 2 | Movement and all the guns on a test range | Built. Full-size textures are done for 24 of 48 guns. Hands being perfected |
| 3 | Bots | Done by their builder: four levels of skill, cover, grenades, teamwork. Not yet reviewed by fresh eyes; matches end too fast, and they cost too much processor time |
| 4 | Team Deathmatch on Drydock | Playable from start to finish with the better soldiers, kill replays and announcers. The buildings and the background are to be made real |
| 5 | Bomb, Zone and kill replays | Kill replays done. The two modes are next |
| 6 | Menu, settings and ranks | First menu done. The full one with ranks is next |
| 7 | Two more maps, loadouts with attachments, killstreaks and perks | Attachments, gear and perks are in the game; the page to choose them, the two maps and the killstreaks are next |
| 8 | Story with voices | Written and spoken (314 lines). The engine for missions works; a test robot plays the opening of level 1. Not in the menu yet |
| 9 | Polish and the Windows .exe | Not started |

## Stopped half-way

Each job ("crew") has its written orders, its own copy of the project and its own branch on GitHub. Nothing on these branches is tested or in the game yet.

| Crew | What it is for | What exists | What is left |
|---|---|---|---|
| **hands** (`crew/hands`) | Straight wrists in every movement and on every gun | A test that measures every wrist in every movement (`--test=hands`), run once on the old state; first changes to `fit.py`, `arms.gd`, `viewmodel.gd` and four guns | Pistols, front grips, magazines held as grips, pairs, launchers; reloads, knife, grenade, climbing (these bent the wrist up to 125 degrees); gloves that sink into some guns (M72 LAW, Strela, WA2000, M60, RPK); big right thumbs on M16, M14, Kar98k, Olympia, Stakeout |
| **feel** (`crew/feel`) | You see, hear and feel every hit | A camera test that films hits from the shooter's eyes (`game/tests/hit_film.gd`) | Everything: the enemy's jerk, dust and blood, stains, stronger hit marker, "+100" as in the original, hit sounds, better wood splinters, crosshair that stays white through smoke, cheaper soldiers |
| **smooth** (`crew/smooth`) | No stutter, no freeze, human bots | The test player that plays in real time and writes down every hesitation (`game/tests/human.gd`, `human_log.gd`), written but not run | Find what the match waits for, remove the freezes, reach a steady 60, feel of movement, matches of 7 to 8 minutes instead of 3 |
| **yard** (`crew/yard`) | Everything you can walk up to on Drydock | A camera test for close views (`game/tests/yard_views.gd`) | Everything: real walls with windows, shutters, pipes and gutters, real lamps and desks, better containers and ground, better first views from every starting place |
| **horizon** (`crew/horizon`) | The far view, the sea, light and colours | A first cut of the horizon out of the harbour photograph (`art/horizon/band.py`) | Everything: photo hills and houses round the map, a real second yard, calmer morning light, shadows that are not black |

How to go on with them:
- The orders are in `build/crews/` on this PC: `BRIEF.md` and `BRIEF_buildings.md` (for all), then `hands.md`, `feel.md`, `smooth.md`, `yard.md`, `horizon.md`. The copies are `build/crews/<crew>`, their notes `build/crews/scratch/<crew>`. The study pictures from the videos are in `build/reference/`. All of this stays off GitHub.
- First bring each branch up to date (`git -C build/crews/<crew> merge main`), then start its crew again: `build/crews/crew.js` is the plan (builder, critic with fresh eyes, repair, last look), run as a workflow with `{"name": "hands", "file": "hands.md"}` and so on. In the orders, the line about stopping at 18:00 no longer counts.
- Heavy programs always go through the traffic light `node build/heavy.js --max 100 -- <program> <arguments>`, so the laptop stays usable.
- After yard and horizon are both joined, bake Drydock once: `godot --headless --path game -s res://maps/drydock/bake.gd -- mesh light plan`, and add the used Poly Haven parts to `CREDITS.md`.
- Older leftovers in `build/wip-27-dec/`: the thinner frame for the red dot (`attachments/art/make.py`, needs one bake); the rest there is joined and can go.

## Known problems

1. Nobody has listened to any sound. Shots, steps, voices in the game and the sounds of places need the owner's ears.
2. A match does not reach 60 frames a second yet. Measured on 27 December at midday with only everyday programs open, full HD window, the 3D part drawn at 720p: the range runs at 66 on average (slowest hundredth 35), a match of 5 against 5 at 48 to 50 (two runs of 38 seconds), with freezes of 0.1 to 0.5 seconds and 7 to 12% of the time below 30. A match loads in 1.4 seconds. First launch on a fresh copy, 6 against 6 and real full screen are not measured. Not measured again with the new soldiers.
3. Twelve soldiers cost 3.9 ms of processor time and 2.7 ms of the graphics chip a frame; planned were 1.5 and 1.5.
4. Matches end too soon: the bots make 20 to 30 kills a minute, so one side has its 50 after about three minutes instead of eight.
5. Drydock: the first view from one start is a flat block wall, the house behind it is a bare box, the hills are flat shapes, lamps and papers look like toys, some containers are black in the shade, colours are too strong.
6. Hands: while reloading, stabbing, throwing and climbing the wrists still bend too far.
7. The crosshair still turns red on enemies hidden by smoke. The new smoke was looked at in the running game and hides people well; the gas is too green and looks painted. The grenade warning and the blue gadget lights pass their checks but nobody has looked at them yet.
8. Splinters from bullets that hit wood close to you are flat beige slivers that look like paper (`_chip` in `game/fx/impacts.gd`, "Long pale splinters").
9. In the story, a guard sees the test robot where it should be able to slip past; two of ten checks of the quiet way fail.
10. The open sea with everything in it mirrored costs too much for this laptop, so it only mirrors the sky.
11. Attachments, tactical grenades, gadgets and perks cannot be chosen yet; you carry a standard set.
12. Bots use their gadgets badly: they place many that never do anything. Some gear pictures are hard to read at their small size.

## Next steps, in order

1. The five crews above. The owner's order of importance: hands, hits, smoothness, buildings.
2. Look at the grenade warning and the gadget lights in the running game (`--test=gear --part=film_gadgets`), make the gas less green, then measure the speed again.
3. Play Team Deathmatch from A to Z like a person, let a brand-new agent play it (`build/wip-27-dec/notes/playtest_BRIEF.md`), and fix what is found, by the rules in `CLAUDE.md`.
4. Bomb and Zone, the full menus with kits and ranks, the maps Switchyard and Relay (plans in `build/wip-27-dec/notes/stage4_stage4.js`).
5. Killstreaks (then the perk Head Start can be offered again: `Gear.WAITING`), then the five story levels, starting with the rest of level 1.
6. Bake the remaining gun textures: `sh art/guns/bake_all.sh` (24 guns, about 5 minutes each).
7. More plants, and the same photo background for the firing range.
8. Take out what the old look needed: `mesh_kit.gd`, `stand_in.gd`, `build_props.gd` and the old knife, grenade and pin meshes.
9. Once the owner is happy with the sounds, voices and looks, the `downloads/` folder can go.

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

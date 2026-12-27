# Work log

How far the game has come, and where to pick it up. Newest entry first.

**Now:** Team Deathmatch on Drydock is playable from start to finish, with soldiers, bots, attachments, gear, perks, voices and announcers. The sky, the weather, Drydock and the hills behind the range were repaired tonight. A few parts were still in work at 4:00 on 27 December; they are listed under "Stopped half-way".
**To resume, tell Claude:** "Read LOG.md and carry on from where you left off."

## Milestones

| # | Milestone | Status |
|---|---|---|
| 1 | Research and design | Done |
| 2 | Movement and all the guns on a test range | Built. Full-size textures are done for 24 of 48 guns |
| 3 | Bots | Done by their builder: four levels of skill, cover, grenades, teamwork. Not yet reviewed by fresh eyes; matches end too fast, and they cost too much processor time |
| 4 | Team Deathmatch on Drydock | Playable from start to finish with soldiers, bots, kill cams and announcers. The map was repaired after a first review; the soldiers are still being repaired |
| 5 | Bomb, Zone and kill replays | Kill replays done. The two modes are next |
| 6 | Menu, settings and ranks | First menu done. The full one with ranks is next |
| 7 | Two more maps, loadouts with attachments, killstreaks and perks | Attachments, gear and perks are in the game; the page to choose them, the two maps and the killstreaks are next |
| 8 | Story with voices | Written and spoken (314 lines). The engine for missions works; a test robot plays the opening of level 1. Not in the menu yet |
| 9 | Polish and the Windows .exe | Not started |

## Where everything is

| Part | Status | Where |
|---|---|---|
| Movement: walk, sprint, crouch, lie down, dive, jump, climb, stairs; holding F to use things | Done, checked | `game/core/fighter.gd`, `game/player/` |
| 48 guns with their numbers: the 42 of Black Ops, the M4A1 and five more | Done, checked | `game/weapons/data/` |
| Models of all 48 guns, knife and grenade | Done, every one looked at in the hands | `art/guns/`, guide in `docs/GUNS.md` |
| Their full-size textures | Done for 24 guns, the knife and the grenade. 24 guns to go, about 5 minutes each | `art/guns/bake_all.sh` (skips what is done) |
| 32 further guns | Numbers done, the rest comes later (your decision) | `game/weapons/data/` |
| Gloved arms with fitted fingers, reloads | Done | `art/hands/`, `game/weapons/viewmodel/` |
| Firing range | Done: painted signs, low sun, truck, real guns on the rack | `game/maps/range/`, `art/world/` |
| Smoke, fire, muzzle flashes, bullet marks | Done | `game/fx/`, `art/fx/` |
| Sounds of guns, steps, impacts; quiet shots for silencers | Done, judged by measurements only | `game/audio/` |
| Sounds of places: wind, water, gulls, room tones | In the game on Drydock and the range, never listened to | `game/audio/ambience/` |
| Voices: 314 story lines, 138 announcer lines | Recorded with the cast you chose | `art/voices/`, `game/audio/voices/` |
| Screen display, armoury, first menus | Done | `game/ui/` |
| Match: countdown, scores, spawns, medals, kill cams, end screens | Done, checked | `game/match/`, `game/ui/match/` |
| Bots that see, hear, take cover and work as a team | Done by their builder: four levels of skill, cover, grenades, teamwork. Not yet reviewed by fresh eyes; matches end too fast, and they cost too much processor time | `game/bots/` |
| Soldiers of both sides | In the game in their first form. New faces, vests, movement and deaths are made but not joined yet; they still cost too much processor time | `game/characters/`, `art/soldier/` |
| Drydock | In the game, repaired after a first review: dawn sky, better starts, real containers and ground, a town and cranes behind it. About 9% over its drawing budget in the worst view | `game/maps/drydock/` |
| Clouds, sun beams, lens | In the game and repaired. No map uses the light shafts through windows yet | `game/sky/`, see [docs/GRAPHICS.md](docs/GRAPHICS.md) |
| Reflections, rain, snow, sparks | In the game and repaired: puddles, moving sea, sparks, leaves. Rain and snow exist but no match uses them yet | `game/fx/weather/` |
| Mountains and dry grass | In the game behind the firing range. Grass far away reads as dots, one hill looks like a dune | `game/land/`, `art/land/` |
| Attachments | In the game, 49 of 49 checks. Repairs for 20 points of a review are made but not joined yet | `game/weapons/attachments/` |
| Grenades of all kinds, gadgets, 15 perks | In the game with a standard set (frag, flash, tripwire mine). Reviewed at the very end of the night; 16 repairs wait, smoke first | `game/gear/` |
| Announcers: Marrow for Lantern, Vesk for Corvane | In the game | `game/match/announcer.gd` |
| Story "Dead Reckoning" | Five levels written; all lines spoken; the engine for missions works and a robot plays the opening of level 1 (its landing place is still plain boxes) | `docs/story/`, `game/story/`, `docs/STORY_ENGINE.md` |
| Remote control, so an agent can really play | Done | `playtest/play.js` |

### Stopped half-way

- **Soldiers**: new faces, vests, movement and deaths. In the crew's own copy of the game all 102 checks pass, but twelve soldiers still cost 2.6 to 6.9 ms a frame there (planned: 1.5), measured on a busy PC. The last look at walking and turning was not finished. Copy in `build/wip-27-dec/soldier/`, run `wf_ab16c915-b58`. To do: copy in, run `build/wip-27-dec/notes/hooks.js` from the project folder, import, all checks, look closely.
- **Attachments**: repairs of 20 points (red dot, heat sight, black scopes, launcher). 55 of 55 checks pass in the crew's copy; a thinner frame for the red dot was just being made. Copy in `build/wip-27-dec/attachments/`, run `wf_01a1f188-9ff`. To do: as above; then make the red dot again with its new `art/make.py`, and check by hand that `weapon.gd` still gives silenced guns their quiet shots.
- **Gear**: the review is done, its 16 repairs had only just been started. The list is in `build/wip-27-dec/notes/reports_wf_01a1f188-9ff.jsonl`, pictures in `notes/gear_review/`.
- **Bots and match**: finished and in the game. The review by fresh eyes had not begun (run `wf_ff704497-f25`).

What these crews had made so far is kept on this PC in `build/wip-27-dec/` (not on GitHub), with their reports, the critics' lists and the plans in `notes/`.

### Known problems

1. Nobody has listened to any sound. Shots, steps, voices in the game and the sounds of places need your ears.
2. A match does not reach 60 frames a second yet. Measured on 27 December at midday with only everyday programs open, full HD window, the 3D part drawn at 720p: the range runs at 66 on average (slowest hundredth 35), a match of 5 against 5 at 48 to 50 (two runs of 38 seconds), with freezes of 0.1 to 0.5 seconds and 7 to 12% of the time below 30. A match loads in 1.4 seconds. First launch on a fresh copy, 6 against 6 and real full screen are not measured.
3. Twelve soldiers cost 3 to 8 ms of processor time a frame, planned were 1.5, so big matches may stutter.
4. Matches end too soon: the bots make about 28 kills a minute, so one side has its 50 after about three minutes instead of eight.
5. On Drydock one starting place looks at a brick wall with a door in it, a lamp in the shed looks like a ball on a stick, and the hills behind the town are flat shapes.
6. Smoke does not hide anyone from you yet: the crosshair still turns red on enemies behind it, and smoke and gas reach through walls. A thrown grenade is seen twice for a moment, and nothing warns you of a live grenade at your feet.
7. The red dot disappears when it lies over a painted target; the heat sight flashes soldiers pink for a moment.
8. In the story, a guard sees the test robot where it should be able to slip past; two of ten checks of the quiet way fail.
9. The open sea with everything in it mirrored costs too much for this laptop, so it only mirrors the sky.
10. Attachments, tactical grenades, gadgets and perks cannot be chosen yet; you carry a standard set.
11. Splinters from bullets that hit wood close to you are flat beige slivers that look like paper (`_chip` in `game/fx/impacts.gd`, "Long pale splinters").

### Next steps, in order

1. Join the soldiers and the attachments, repair the gear, let fresh eyes review the bots and the match (see above), run all checks.
2. Bring a match from 50 to 60 frames a second: make the soldiers and bots cheaper, and find the freezes (one came with a kill replay, two in the first 15 seconds of play). Then measure first launch.
3. Play Team Deathmatch from A to Z, let a brand-new agent play it, and fix what is found, by the five rules in `CLAUDE.md`.
4. Bomb and Zone, the full menus with kits and ranks, the maps Switchyard and Relay (plans are ready).
5. Killstreaks, then the five story levels, starting with the rest of level 1.
6. Bake the remaining gun textures: `sh art/guns/bake_all.sh`.
7. More plants and the harbour town behind the maps.
8. Take out what the old look needed: `mesh_kit.gd`, `stand_in.gd`, `build_props.gd` and the old knife, grenade and pin meshes.
9. Once you are happy with the sounds, voices and looks, the `downloads/` folder can go.

You can playtest at any time: double-click `Play Battlegrounds.bat`. What you asked for next to what you get is in [docs/ASKED_AND_GOT.md](docs/ASKED_AND_GOT.md), decisions for you to review are in [docs/DECISIONS.md](docs/DECISIONS.md).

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

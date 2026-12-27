# What you asked for, and what you get

Rule 4 of this project (`CLAUDE.md`): your wishes next to what the game really does. Checked by looking at the running game, at every milestone.
**Yes** means it is in and was looked at. **Partly** and **not yet** mean what they say. Last gone through: 27 December 2026, 03:45, in the middle of milestones 3 and 4; the speed measured again at 13:30.

## Your wishes of the night of 28 December

| You asked for | You get today | What is missing |
|---|---|---|
| Realistic explosions and flames, learned from videos | **Yes**, for grenades, rockets and charges | Stones close to the eye are plain triangles; no burning barrels or wrecks on the map yet |
| Scopes and attachments for the guns, chosen in the lobby without any restrictions | **Yes.** Eight sights, muzzles, grips, laser, lamp, stocks, magazines, one in every place | Looking at every part on every gun |
| Sliding with C while running, properly tested | **Yes.** Every rule checked one by one, looked at in a match | The test with hundreds of random slides has to run to its end |
| Primary, secondary and a knife everybody has; the mouse wheel button stabs in passing | **Yes** | The strong stab leaves the forearm in the picture for a moment |
| Effects when a player drops | **Yes** | Nobody has listened to the sounds |
| Fifteen graphics features | **Partly**, list in `docs/GRAPHICS.md` | Softness while aiming, steam on the map, planar reflection of the ship |
| Study gameplay videos and articles, take notes, build by them | **Yes** | |
| The PC is not interrupted, restarted or asked for updates | **Yes.** It does not sleep on the charger, and Windows may not restart it between 3:00 and 21:00 | |
| Commits in between | **Yes** | |

## After you played it (27 December, midday)

| You said | You get today | What is missing |
|---|---|---|
| "The hand is looking like broken or twisted, it shall be straight" | **Partly.** Straight on 33 guns when standing and aiming: the wrist bent 80 degrees, now 3 to 13 | Pistols, front grips, reloading, knife, grenades |
| "The enemy being shot at should look and feel like it's shot at" | **Partly.** Better soldiers who fall differently for every kind of hit | The clear hit itself: jerk, blood, a strong marker, "+100", sounds. Just begun |
| "Movements are laggy" | **Not yet.** The cause is measured: 48 to 50 frames a second and short freezes in a match | A steady 60 without freezes. Just begun |
| "Everything pixel perfect, the surrounding buildings" | **Not yet.** Free scanned building parts and a real harbour photograph are ready to use | Building with them. Just begun |
| "Watch gameplay in my Brave browser and make it like that" | **Partly.** Studied frame by frame and written into the orders for the work | The work itself |
| "Test as a human" | **Partly.** It is rule 6 now, and a test player for it is half written | Finishing and using it |

## The game

| You asked for | You get today | What is missing |
|---|---|---|
| An offline shooter for Windows in the style of Black Ops multiplayer, plus a short campaign | **Partly.** Team Deathmatch runs from start to finish on the first map | Two modes, two maps, the campaign |
| A normal .exe | **Not yet.** You start it with `Play Battlegrounds.bat` | The .exe comes last, with the polish |
| Needs no internet | **Yes** | |
| Bots with you and against you | **Yes.** They see, hear, take cover, throw grenades and work in teams, at four levels of skill | They kill too fast: a match is over in about three minutes. They cost too much processor time. Not reviewed by fresh eyes yet |
| Modes: Team Deathmatch, Bomb, Zone, Story | **Partly.** Team Deathmatch | Bomb and Zone are planned in detail, Story is written |
| At least 3 maps | **Partly.** Drydock, and a firing range | Switchyard and Relay |
| Choose mode, map, difficulty, team size, match length | **Yes** | More modes and maps to choose from |
| 4 or 5 story levels with objectives, voices and subtitles | **Partly.** Five levels written, all 314 lines spoken by the voices you chose, the engine for missions works, and a robot plays the opening of level 1 | The rest of level 1, the other four levels, and a way in from the menu |
| Shooting that feels right: recoil, flash, hit markers, reloading, aiming, a sound for every shot, impact and step | **Yes, as far as I can judge** | Only you can judge the feel and the sounds. Please try the range |
| Killstreaks, perks, ranks, kill replays | **Partly.** Kill replays work, and all 15 perks do | A page to choose perks; killstreaks and ranks |

## The guns

| You asked for | You get today | What is missing |
|---|---|---|
| All the guns of Black Ops, with their magazines and numbers | **Yes.** All 42, plus the M4A1; numbers from the wiki, about 470 checks pass | |
| Real names | **Yes** | |
| Also SCAR, Kar98 and others | **Yes.** SCAR-H, Kar98k, Barrett, Intervention, MP40 | 32 more are prepared for later, as you decided |
| "Identical" handling: attachments, grenades of all kinds, gadgets | **Partly.** 14 attachments, 8 thrown things, 4 gadgets and 15 perks are in the game | A page to choose them: until then you carry a frag, a flash and a tripwire mine. The red dot vanishes over painted targets |

## The look

| You asked for | You get today | What is missing |
|---|---|---|
| Not "vibe coded", as good as Call of Duty or better | **Partly.** Guns, hands, range, menus, sky and effects hold up well next to the original. Drydock got a dawn sky, real containers, ground, ship and cranes tonight | Drydock has not been laid next to the references again since. One starting place there looks at a brick wall. Soldiers' faces and vests are too plain |
| No fake tree, no fake water in the background | **On the range: much better.** Real weathered mountains, dry grass, no smeared banks. **On Drydock: better.** Dawn clouds, a sea that mirrors the real sky, cranes, sheds and a town | The hills behind Drydock are still flat shapes. On the range, grass far away reads as dots and one hill looks like a dune |
| Physically based materials | **Yes** | |
| Ridged fractal terrain | **Yes, behind the range** | Drydock and the other maps |
| Procedural foliage | **Partly.** New dry grass and low scrub | Reeds, bushes, wind-bent trees |
| Particle simulation | **Yes** | Rain and snow are not used in a match yet |
| Procedural city | **Not yet** | Next session |
| Screen-space reflections | **Yes** | The open sea mirrors only the sky, because more is too much for this laptop |
| Volumetric clouds | **Yes** | |
| God rays | **Yes**, subtle | |
| Anamorphic lens | **Yes** | |
| All of it light enough for your laptop | **On the range yes, in a match not yet.** On a quiet PC the range runs at 66 frames a second on average, a match of 5 against 5 at about 50, with short freezes of up to half a second | Lighter soldiers and bots, and the cause of the freezes |

## How we work

| You asked for | You get today | What is missing |
|---|---|---|
| 60 frames a second at 720p, never below 30, checked at every milestone | **Not yet in a match**, see above. Measured 27 December, midday | |
| Only free assets, with a credits file | **Yes**, all CC0, in `CREDITS.md` | |
| Hear voice samples first | **Yes.** You chose take A for all ten | |
| Ask before downloading | **Yes** | |
| Copy nothing from the original but the feel (and, since your later wish, real gun names) | **Yes** | |
| Commits on a public GitHub, regularly | **Yes** | |
| A log of the work | **Yes**, `LOGS.md` | |
| No unnecessary files | **Partly** | A few old files of the first look go once the attachments are in |
| Play it from A to Z, then a new agent plays it and reports | **Not yet.** I played the first minute of a match, and died twice | Once the bots, soldiers and Drydock are finished |

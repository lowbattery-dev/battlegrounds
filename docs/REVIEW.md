# What fresh eyes found on 30 December 2026

A reviewer who had built nothing looked at the people, the lobby, the story's characters and the sound in the evening of 30 December, on the main line after all joins.
The verdict: **not good enough**. The owner would stop at several things within minutes. Mission 1 opens on a flat grey slab hanging in the air. Story people talk with black holes for mouths, and some look decades younger than their voices. Bots' grenade sounds play inside your own head. In the lobby the soldier still has stair-step edges, a trigger hand off some guns and a stiff, square-on stance. The loudness numbers mostly pass (29 of 30 scenes and checks), but that test does not catch the wrong sounds. Nobody heard the audio: sound was judged from loudness numbers, a log of every sound that started in one played minute, and the code.

A second reviewer (speed and mission 3) was stopped by the pause. What was seen until then: in mission 3 the check "quietly all the way" and the check "the ladder was pushed off" fail in every run since the joins (three of three); and the boathouse of the lobby is still built, and thrown away again, behind the loading card of every match.

Worst first within each kind. "Repair" is the reviewer's advice, not yet proven.

## The owner will complain about these

**1. Mission 1 opens looking at a flat dark grey slab floating over the path. The church tower you must take a bearing on is a plain grey box with a smaller box on top.**
- Where: Story mission 1, first view and the bearing step (game/story/levels/level1/slip.gd)
- Repair: Cause: slip.gd builds these with stage.box(), a one-colour box (story/stage.gd line 56). The chain plate is 3.2 x 1.9 m and the tower 5 x 16 x 5 m. The lane walls, nets, fish boxes, chair and kettle are built the same way. Replace them with textured models, or hide what cannot look real. This is the joined copy; crew story1's unmerged work was not looked at.
- State: seen in the old version of mission 1. The branch `crew/story1` has real models for slip, nets, office and tower: look again when it is joined.

**2. When anybody speaks, the open mouth is a solid black hole: no teeth, no tongue.**
- Where: All nine story people I viewed close up
- Repair: Likely cause (not verified): characters/moves/move_face.gd only drops the jaw bone, and the inside of the head has no visible or lit teeth. Check that the library head's teeth survived packing in art/soldier/people.py, give the inside a dim tooth colour, and open the jaw less.

**3. Faces and clothes do not fit who is speaking. Gade, a 67-year-old harbour master, is a woman of about 25 in a low-cut mint T-shirt, pale jeans and flat shoes. Nan (58, coxswain) looks about 30. Vesk (45, a manager) and Sergeant Marrow (45) look in their twenties.**
- Where: Story cast: Gade, Nan, Vesk, Marrow
- Repair: Cause: the choice of library model (Gade is Female_Adult_17, Nan is Female_Adult_04 with the Female_Adult_14 head, per scratch/cast build logs). Choose older heads or age the skin and hair, and give Gade and Nan working harbour clothes.

**4. Vesk wears a glossy black low-poly dome on top of his hair. Pell has black spikes on top of his head, and his microphone sits inside his open mouth.**
- Where: Story people Vesk and Pell
- Repair: Likely cause for Vesk: the hair sheet (the 'opacity' part of Business_Male_02) is drawn as a solid shiny shell; people.gdshader only cuts alpha below 0.4. Fix its alpha and roughness or drop the part. For Pell, remove the spiked part of the headset and move the boom forward.

**5. The boy stands in a half squat with bent knees, as if about to sit on nothing.**
- Where: Story character 'boy', standing and talking
- Repair: Likely cause: the adult standing movement is put on a child's skeleton without scaling the hip height and legs. Scale the hip track to his leg length or keep his legs straight.

**6. Other soldiers' grenade pins and throws are heard as if you had pulled the pin yourself.**
- Where: Any match (game/gear/fighter_gear.gd)
- Repair: fighter_gear.gd lines 117 and 145 call Sfx.play() for every fighter. Use Sfx.play only when own_ears is true, otherwise Sfx.play_at at the thrower, as _knife_sound() in core/fighter.gd does. The dive sound (core/fighter.gd line 1052) has the same fault in the code; I did not hear it in the log.
- State: Repaired on the branch `crew/review_look`, not checked yet.

**7. The 'cannot place that here' beep sounds in your ears when a bot fails to set down a gadget.**
- Where: Any match
- Repair: game/gear/fighter_gear.gd line 204 calls GearSound.play(&"no_fit") with no check for the player, and bots place gadgets through the same code (gear/bot_gear.gd line 200). Add 'if me is Player'.
- State: Repaired on the branch `crew/review_look`, not checked yet.

**8. The soldier, his gun and his boots have stair-step edges two to three pixels high and look soft.**
- Where: Main menu and Play page at 1920x1080 and 1280x720
- Repair: Draw the soldier at full size with 4x smooth edges over the small soft hall.

**9. On some guns the trigger hand is not holding the gun: it hangs beside or under the grip with background showing through.**
- Where: Lobby soldier with SPAS-12 and M60
- Repair: Likely cause: the grip point or stance offset for these guns in ui/lobby/hero.gd (STANCES) with SoldierHold/SoldierGrip. Set the right hand from each gun's own grip, then look at every gun again (I saw 21 of them).

**12. 'Look through the sight' jumps to a bare test place: flat blue sky with no clouds, one brick wall, grey posts with painted rings.**
- Where: Attachments page, sight preview
- Repair: Aim out of the boathouse door at the sea and lighthouse, or use a finished map view with a real sky.

**16. Running kit and footsteps are as loud as an enemy rifle 10 m away, and another soldier's steps 8 m off are as loud as your own.**
- Where: Sound mix
- Repair: Turn 'gear' and the running step level down (audio/sfx.gd, 'gear' is -13 dB) and lower other people's steps a few dB under your own, or make your own clearly different.
- State: Made quieter on the branch `crew/review_look`, not measured yet.

## Visible

**10. Sniper rifles are held bolt upright like a pole, barrel past his face, with the left forearm laid flat across the chest.**
- Where: Lobby soldier with L96A1, Dragunov, WA2000
- Repair: The 'upright' stance in ui/lobby/hero.gd. Carry them diagonally across the chest as in build/reference/lobby_pose_big_games.jpg.

**11. The soldier still reads as a dummy. He stands square to the camera with the rifle low across his belly, and goggles plus face mask leave only a thin pink strip of face. Trousers and sleeves are one mottled blue-grey. After the first gun look I saw no head turn or weight shift.**
- Where: Main menu and Play page
- Repair: Turn the chest 35 to 40 degrees with the face back to the camera, raise the rifle diagonally across the chest, lower or remove the mask so the face shows, add contrast and a cool rim light, and make the idle head turns larger.

**13. On the Play page the small map covers the soldier's leg and floats in the middle of the scene, and the right panel cuts the LANTERN sign to 'LANTER' or 'LANTEP'.**
- Where: Play page, 1920x1080 and 1280x720
- Repair: Put the map inside the left column, and move the sign or the camera so the whole word sits between the panels.

**14. The 'under the barrel' marker points at empty air below the gun, the close-up gun runs underneath both text lists, and the text reads 'Leave the under the barrel as it is.'**
- Where: Attachments page
- Repair: Put the marker on the lower rail, frame the close-up between the two lists, and write the sentence per place, for example 'Leave the underside as it is.'

**15. When the lighthouse beam swings by, the haze behind the soldier shows square blocks and straight steps.**
- Where: Play page background
- Repair: Likely cause: the low-resolution soft focus or haze layer. Use more samples or a second small blur.

**17. A match has no soldier voices: nobody shouts for a grenade, a reload, an enemy or a man down. Apart from grunts and death cries, the only speech heard was the opening radio line.**
- Where: Matches
- Repair: Add short positional shouts for grenade, reloading, contact and man down, from the free voice method already used for the radio.

**18. The first-person hand check fails on all nine guns I ran: gloves sink into the gun and the right forearm jumps during the knife stab.**
- Where: First-person arms (tests/hands.gd)
- Repair: Cause not traced, and I did not check whether this is new. Compare with the check before the last arms changes, then ease the glove offsets and smooth the knife movement.

## What was looked at

- Lobby pages captured at 1920x1080 and 1280x720 (--test=lobby --only=look): main, Play, kits, gun picker, attachments, sight view, settings
- Lobby soldier captured with 21 different main guns, plus a 6 s idle film (--test=hero). Secondary guns are not shown in his hands, so they were not judged there
- Companions Marrow, Ruta, Pell and Bas standing, pointing and close up (--test=story_people)
- Gade, the boy, Hale, Nan and Vesk standing, talking, pointing and close up with a scratch script (scratch/review_look/five.gd), placed by me in mission 1, not in their real scenes
- Mission 1 first four views (--test=story --part=pictures; the run stopped at my 90 s limit). Missions 2 and 3 not looked at
- tests/mix.gd: fight 20 passed, 1 failed (gear and steps); places 3 of 3; menus 6 of 6; 50 s bot match 2 of 2 (-12.6 to -24.6 LUFS per 5 s, peak before limiter -4.1 dB)
- About a minute played headless in real time with real key and mouse events (scratch/review_look/listen.gd instead of play.js, which does not report sounds); every sound start logged to heard.tsv. The bot-less player scored no hits, so hit and kill sounds were judged only from mix.gd
- tests/hands.gd on 9 guns: 9 of 9 break a limit
- Not measured: frame rate or lag in the lobby (the integrator's note reports 19 to 38 pictures a second on a busy PC; I did not repeat it). Not re-reported in detail: the black strip under the workshop bench and RENAME KIT on the lit sign, both already on the integrator's list
- No file in the game was changed (git status of the working copy is clean); all my programs have ended; pictures are only in my scratch folder (6 MB)

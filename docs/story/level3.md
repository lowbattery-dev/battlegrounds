# Level 3: Long Night

**Place:** the chain's control station on a ridge (Relay: two-floor control building, cable trench, long outer route).
**Time:** Day 1, 17:08 to about 21:30.
**Light:** snow, windless then gusting; blue dusk into black; orange valve heaters indoors.
**Guns:** Commando; silenced M1911; 3 grenades. An M14 and an M60 lie in the control room.
**With you:** Marrow, Ruta, Pell, Bas. Pell works the desk and does not fight until he leaves it in beat 6.
**Length:** 11 to 12 minutes.

## Briefing card

    CHAIN CONTROL, THE RIDGE. 17:00.
    GIVE PELL FOUR MINUTES.
    TAKE THE SIGNAL BACK.

## Ground

```
                      N     mast   (searchlight truck comes up this track, 5)
                             |          \
       ....long outer track...............\...........
                                            [sandbags]
          +----------- CONTROL BUILDING -----------+
          | upper: [PELL'S DESK] window window     |<- ladder, east (4)
  WEST    |        stairs                          |
  DOOR ---| lower: stove, generator, valve racks   |--- EAST DOOR (6)
          +--------[TRENCH HATCH]-----+------------+
                        |                        [stone hut] shelter (7)
       cable trench ====+
       ====== start (1), lower south
```

## Beats

### 1. The trench. About 60 s.
**See and do:** Crawl and crouch up the covered cable trench in falling snow. Through the gaps, sentries' feet and mast lamps. Check-in 5, on eight.
**Objective:** `Follow the trench` / `Check in`
**Enemies:** 3 seen above, not to be fought.
**Lines:**
- `l3_010` **PELL** (dry): "Seventeen oh eight. Snow. Sergeant says it's weather. Logged."
- `l3_020` **MARROW** (calm): "Their chain's run from that building. Pell takes it back."
- `l3_030` **PELL** (calm): "Ships compare two radio signals. Delay one, the box moves you."
- `l3_040` **PELL** (dry): "I undelay it. That's a word now."
- `l3_050` **TAM** (calm, radio): "Orrin. On the ridge. Going in by the trench. Sergeant's fine."

**Dawdle:** snow gathers on your sleeve. **Ahead or standing up:** `l3_470`.
**Checkpoint:** at the trench mouth.

### 2. The building, quietly. About 90 s.
**See and do:** Clear the lower floor and stairs with knife and silenced pistol. Loud works too.
**Objective:** `Clear the building`
**Enemies:** 6: 3 at the stove, 1 on the stairs, 2 upstairs at cards. Loud: they hold the stair head.
**Lines:**
- `l3_060` **MARROW** (low): "Quietly. I'd like them surprised for once."
- `l3_070` **RUTA** (low): "Three by the stove. One on the stairs."
- `l3_080` **MARROW** (low): "Say again. Closer."
- `l3_090` **RUTA** (low): "Stove, three. Stairs, one."

**Next:** upper floor clear.
**Dawdle:** the card players argue; one comes down to look. **Checkpoint:** upstairs.

### 3. Making ready. About 90 s.
**See and do:** Pell plugs in: three ship marks, all slightly wrong, and `SIGNAL 0%`. Block the west door or the trench hatch; the other stays open, and the east door is not offered. Take ammunition and a mug from Bas. Optional: **Hold F: Take a bearing** on the torches up the track. Hale talks on the open channel, then the dial turns to eight and Ruta watches. **Hold F: Check in** (check-in 6).
**Objective:** `Block a way in` / `Take ammunition` / `Check in`
**Enemies:** none.
**Lines:**
- `l3_100` **PELL** (calm): "Four minutes. Don't let anyone lean on my cable."
- `l3_110` **MARROW** (calm): "West door or trench hatch. Block one, Orrin."
- `l3_120` **MARROW** (calm): "Lights up the track. Give me a bearing. You've my compass."
- `l3_130` **BAS** (warm): "Tea. Brewed on a valve heater. Don't ask."
- `l3_140` **BAS** (warm): "I don't dislike your Director. I just don't know him."
- `l3_150` **HALE** (warm, radio): "I'm staying up with you. Got the good coffee out."
- `l3_160` **HALE** (calm, radio): "Just us, Tam. Which room are you in? So I know."
- `l3_170` **TAM** (calm, radio): "Orrin. Control room, upper floor. Holding. Sergeant's fine."

**Next:** check-in done.
**Dawdle:** `l3_480`; after 45 s the first wave comes with both open. **Checkpoint:** here.

### 4. Waves. About 2.5 min.
**See and do:** Hold both floors while `SIGNAL` climbs. Once, a man reaches the plug at the trench end and it stops: deal with him and reseat it.
**Objective:** `Protect Pell. Signal 20%`
**Enemies:** three waves of 6, 7, 7; at most 7 alive. Wave 1 comes to whichever way you left open. Wave 2 adds a ladder on the east side. Wave 3 splits: smoke at the west, climbers at the east.
**Fight layout:** Upper windows see the track. An open hatch is your flank out behind them; a blocked one is safer. **Halfway change:** the ladder, then Vesk on the open channel.
**Lines:**
- `l3_180` **MARROW** (tense): "Lights on the track. Here they come."
- `l3_190` **PELL** (calm): "Twenty percent. First ship's creeping back where she lives."
- `l3_200` **HALE** (calm, radio): "Go gently with their trim, Dov. Don't break anything."
- `l3_210` **RUTA** (hurried): "Ladder on the east side. Get it off."
- `l3_220` **VESK** (warm, radio): "Lovely view from up there, I'm told."
- `l3_230` **PELL** (tense): "Half. Two ships home."

After Vesk, Ruta only looks at Tam. Nobody says why.
**Dawdle or hiding:** `l3_490`. Then `l3_500` if the west door was left open, or `l3_510` if the hatch was. Pell cannot die; if two enemies reach the desk, restart.
**Checkpoint:** after wave 1 and wave 3.

### 5. Dark. About 90 s.
**See and do:** The lights are cut. Muzzle flashes, torch beams, and a truck's searchlight sweeping the windows. Shoot it out.
**Objective:** `Shoot out the searchlight`
**Enemies:** 8, at most 6 alive, two already on the lower floor.
**Lines:**
- `l3_240` **MARROW** (tense): "There go the lights. Stay where you know."
- `l3_250` **RUTA** (hurried): "Shoot the searchlight. The truck one."
- `l3_260` **PELL** (warm): "Seventy. Come on, you lovely old thing. Come home."

**Next:** searchlight dead and lower floor clear.
**Dawdle:** the beam finds you and the machine gun follows it.
**Checkpoint:** when both are done.

### 6. Get them out. About 45 s.
**See and do:** A distant thump. Hale breaks in on eight, unsteady for the first time. The marker (`SRC: MAINLAND`) jumps to the east door, and tells the truth. Marrow is at the far window, deaf side to the noise.
**Objective:** `Get out. East door`
**Enemies:** 2 stragglers on the outside stair.
**Lines:**
- `l3_270` **HALE** (tense, radio): "Tam. Police scanner says mortars. Get them out. Now."
- `l3_280` **HALE** (tense, radio): "Please. Don't discuss it. Just move them."
- `l3_290` **TAM** (hurried): "Out! East door, everyone, out!"
- `l3_300` **RUTA** (hurried): "Says who?"
- `l3_310` **TAM** (hurried): "Just move!"
- `l3_320` **BAS** (hurried): "Ilse. Ilse, love. Down."

**Next:** the shell hits the upper room, exactly on the desk end.
**Dawdle:** the second lands closer; the third fades out and restarts this beat.

### 7. Bas. About 90 s.
**See and do:** Bas is lying across Marrow. **Hold F: Drag him** to the stone hut (slow, pistol only). Press the dressing while he talks you through it. Then he cannot. The prompt stays a few seconds too long. Then the door.
**Objective:** `Drag Bas to the hut` / `Press on the wound` / `Hold the door`
**Enemies:** after he dies, 6 up the track for about 45 s.
**Lines:**
- `l3_330` **MARROW** (tense): "Orrin, his collar. Pull. I'll cover."
- `l3_340` **BAS** (calm): "It's not a small one."
- `l3_350` **BAS** (calm): "Left pocket. Dressing. No, the other left."
- `l3_360` **BAS** (warm): "Good hands. Press. Harder than that."
- `l3_370` **MARROW** (low): "Bas. Look at me. You haven't eaten."
- `l3_380` **BAS** (low): "Has Pell eaten? He goes on when he's hungry."
- `l3_390` **PELL** (low): "I've eaten. Bas. I've eaten."
- `l3_400` **MARROW** (low): "Orrin. Door. Please."

If the player lets go of the dressing: `l3_520`.
**Checkpoint:** when his scene ends and again after the last enemy.

### 8. Ours, and not. About 60 s.
**See and do:** Back in the broken room the set still works. The three marks slide home. Then, one by one, they slide wrong again. **Five full seconds with no line from Pell.**
**Objective:** `Look at the screen`
**Lines:**
- `l3_410` **PELL** (low): "Signal's ours."
- `l3_420` **RUTA** (low): "Pell. The screen. They're moving again."
- `l3_430` **MARROW** (low): "Second transmitter. Where?"
- `l3_440` **PELL** (low): "Their messages go to the research gardens. Glasshouse."
- `l3_450` **MARROW** (low): "Then we go to the gardens."
- `l3_460` **HALE** (low, radio): "Tam? Is everyone all right? Tam."

**Trigger:** end of level. No prompt comes. It is the first time Tam does not answer.

## Spares (triggers are in the beats)

- `l3_470` **MARROW** (cold): "Trench, not skyline. Get down here."
- `l3_480` **PELL** (dry): "Block something. Anything. Not me."
- `l3_490` **PELL** (tense): "Signal's stopped. Someone's on the cable."
- `l3_500` **RUTA** (hurried): "West door. Orrin, we're losing it."
- `l3_510` **RUTA** (hurried): "Trench hatch. Orrin, we're losing it."
- `l3_520` **MARROW** (low): "Hold on to him. Keep pressing."

## What a second play shows
The mortar came down on the room Tam named. Hale knew a shell was coming, and no police scanner would. He said "trim" first.

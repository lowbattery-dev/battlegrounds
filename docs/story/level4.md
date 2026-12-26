# Level 4: Glasshouse

**Place:** the abandoned research gardens: palm houses, rose walk, water tower, pump house.
**Time:** Day 2, 05:30, dark going grey.
**Light:** thick fog; sodium lamps with haloes; drips on glass.
**Guns:** silenced MP5K; Ballistic Knife (silent, one blade and a spare); knife; 2 grenades. A silenced L96A1 on the tower. A Commando in the records room.
**With you:** Marrow, Ruta, Pell. Pell waits by the tower, then joins.
**Length:** 11 to 12 minutes.

## Briefing card

    RESEARCH GARDENS. 05:30.
    CORVANE'S RECORDS ARE HERE.
    FIND THE SECOND TRANSMITTER.

## Ground

```
                 N           [LOCKED NORTH GATE] <- lying marker ends here (5)
                              |  searchlight
   [WATER TOWER *red lamp]    |  LONG PALM HOUSE        [chimney]
        (2)    \              |  |                |
                \   rose walk |  |                |   [PUMP HOUSE thump, bell]
   start (1) ---- potting ----+--+-- TROPICAL HOUSE --+----
                  sheds          |   steam pipes      |
                                 |  [RECORDS ROOM] (4)|
                 S  ============= back wall, drain door (6, 7) ===========
```

## Beats

### 1. In by the potting sheds (quiet). About 90 s.
**See and do:** Ruta will not look at Tam. Guards are shapes and coughs. Shoot a warm pane and steam rolls over one.
**Objective:** `Reach the water tower`
**Enemies:** 6, walking rounds. Friends cannot be detected. A guard who sees you takes 4 s to reach a bell, shown by a marker; kill him and it is cancelled. Only the bell restarts the beat.
**Lines:**
- `l4_010` **PELL** (low): "Oh five thirty. Fog. Four of us. Logged."
- `l4_020` **MARROW** (low): "No radio to the mainland. Not one click."
- `l4_030` **RUTA** (cold): "Ask Orrin if that's clear."
- `l4_040` **MARROW** (low): "Gravel talks. Moss doesn't."
- `l4_050` **MARROW** (low): "Orrin, you're quieter than me. Go first."

**Dawdle:** guards' rounds open new gaps. `l4_510` when a guard turns to listen.
**Checkpoint:** at the tower ladder.

### 2. The water tower. About 2 min.
**See and do:** The fog thins for twenty seconds at a time. The pump thumps every six seconds and hides a shot. Spare rounds sit on the rail.
**Objective:** `Cover Ruta and Pell`
**Enemies:** 8, singly or in pairs. A shot off the thump raises a local search, not the alarm. If Ruta or Pell is seen, they drop into cover and wait: you get a second chance before the bell.
**Lines:**
- `l4_060` **MARROW** (calm): "Water tower. There's a rifle on the rail."
- `l4_070` **MARROW** (calm): "Shoot on the thump."
- `l4_080` **RUTA** (low): "Crossing now. Don't miss."
- `l4_090` **PELL** (low): "Thank you. He was looking right at my layers."

**Dawdle:** `l4_520`. **Checkpoint:** when they are across.

### 3. Follow the voice. About 60 s.
**See and do:** Climb down; fog closes to four metres. Follow Pell's murmur through two palm houses. There is a marker too, but his voice is exact.
**Objective:** `Follow Pell`
**Enemies:** 3, very close; knife work.
**Lines:**
- `l4_100` **PELL** (low): "Can't see you. Follow my voice. I've plenty."
- `l4_110` **PELL** (low): "Palm house, green door. Mind the bench. Ow."

**Dawdle:** `l4_530` every 15 s. If you pass him he stops, then whispers from behind.
**Checkpoint:** at the records door.

### 4. The records room. About 2.5 min. No fighting.
**See and do:** A warm office, a teleprinter ticking. **Hold F** on three pages, readable on screen. Nobody reads them aloud.

Page one:

    ORRIN, T.   POSITION FIXING: FAIL.
    OVERRIDE: E. HALE.
    "Follows markers. Recommended."

Page two:

    CORVANE will fund the Tessaly rescue service for ten years
    upon award of the light and beacon contract (1 January).
    Condition: no member of Lantern to be harmed.

Page three: a telex headed `TRIM SCHEDULE`. A column of delays by date, then "DIRECTOR'S REPORTS": six times, six places in Tam's words, each ending "Sergeant's fine."

If the player took the Scar Point sheet, a fourth prompt: **Hold F: Lay it beside the telex**. The times of the false shift match.

After "All in your words", two seconds of silence. Then she holds out her hand. **Hold F: Give her the compass.** The lowest point is an action. She keys the radio; the call plays while you take the Commando to the door.
**Objective:** `Read the files` / `Give back the compass`
**Lines:**
- `l4_120` **MARROW** (calm): "Records. Read. I'll watch the door."
- `l4_130` **PELL** (low): "Orrin. He passed you himself."
- `l4_140` **MARROW** (low): "So that's what we cost. Ten years of boats."
- `l4_150` **PELL** (low): "Nobody gets hurt. He said that to us."
- `l4_160` **PELL** (low): "Trim. He called it that, on the ridge."
- `l4_170` **MARROW** (cold): "Six of these. All in your words."
- `l4_180` **MARROW** (low): "You lied to him for me."
- `l4_190` **TAM** (low): "Yes."
- `l4_200` **MARROW** (low): "And told him where Bas was standing."
- `l4_210` **PELL** (low): "My times match. To the minute. It's in ink."
- `l4_220` **MARROW** (cold): "Compass."
- `l4_230` **MARROW** (cold): "Get me the Director."
- `l4_240` **HALE** (warm, radio): "Ilse. You're up early."
- `l4_250` **MARROW** (cold, radio): "Say your position, Edwin."
- `l4_260` **HALE** (low, radio): "They were closing us, Ilse. All of us."
- `l4_270` **MARROW** (cold, radio): "Owen Gade."
- `l4_280` **HALE** (low, radio): "I knew before his mother did."
- `l4_290` **MARROW** (cold, radio): "And carried on."
- `l4_300` **HALE** (low, radio): "I buried your hearing test. I thought we looked after each other."
- `l4_310` **MARROW** (cold, radio): "I did. Bas paid."
- `l4_320` **HALE** (low, radio): "Tam. You'd always answer. That's why. I liked you too."

Sheet laid down (only if carried), after the telex: `l4_550`.
**Dawdle:** `l4_540`. She will wait with her hand out as long as it takes.
**Checkpoint:** after the call.

### 5. The marker that lies. About 2 min.
**See and do:** Every lamp comes on. A clean marker, **Exit**, `SRC: MAINLAND`, leads down the long palm house, and dropping shutters close every other way. The gate, or 25 s, springs the trap: men behind steel sheeting, only muzzle slits showing. The marker flickers out. The objective changes to **Fix your position**. No compass, no markers: hold F on the tower's red lamp, then turn to the thumping pump house and hold F. After 20 s a faint ring hints. A new exit is drawn in yellow grease pencil: `SRC: ORRIN`. **Every marker from here to the end of the game says SRC: ORRIN.**
**Objective:** `Exit` / `Fix your position` / `Back wall`
**Enemies:** 8 behind the gate. They cannot be hit; get under the benches.
**Lines:**
- `l4_330` **VESK** (warm, loudspeaker): "Edwin's been on the other line. Do stay for breakfast."
- `l4_340` **RUTA** (hurried): "Alarm. Orrin, which way?"
- `l4_350` **RUTA** (tense): "Locked. Searchlight. We're in a box."
- `l4_360` **RUTA** (cold): "Orrin. Where are we?"
- `l4_370` **MARROW** (low): "Two things. Come on."
- `l4_380` **TAM** (calm): "Red lamp. That's the tower."
- `l4_390` **TAM** (calm): "Pump thumping, on my left. That's the pump house."
- `l4_400` **RUTA** (cold): "Says who?"
- `l4_410` **TAM** (calm): "Me. This way."
- `l4_420` **RUTA** (calm): "All right. Lead."

**Dawdle:** `l4_560` after one landmark. The benches take most of the fire.
**Ahead:** the back wall door is shut until the fix is made.
**Checkpoint:** when the yellow marker appears.

### 6. Out through the glass. About 2 min.
**See and do:** Fight south as panes burst and a helicopter lights the fog. Near the end the old prompt appears: **Hold F: Check in**. Optional. Held, Tam gives a false place and the drain door guard hurries off the wrong way.
**Objective:** `Reach the back wall`
**Enemies:** 14 in all, at most 8 alive. Two groups hunt through the tropical house; 4 guard the drain door.
**Fight layout:** Benches and pipe banks are low cover; shoot steam valves to blind a lane. Flank: crawl the drain channel under the floor. **Halfway change:** the helicopter shoots the roof in, closing the middle aisle.
**Lines:**
- `l4_430` **MARROW** (tense): "Through the glass."
- `l4_440` **PELL** (tense): "Helicopter. Above the fog. Can't see us if we can't."
- `l4_450` **MARROW** (calm): "Back wall. Move on the thumps."

Only if the prompt is held:
- `l4_460` **TAM** (low, radio): "Orrin. North gate. Sergeant's fine."
- `l4_470` **RUTA** (dry): "We're at the south wall."
- `l4_480` **TAM** (calm): "He doesn't know that."

**Dawdle:** helicopter fire walks nearer. **Checkpoint:** halfway.

### 7. The drain door. About 45 s.
**See and do:** Outside, fog and quiet. Marrow holds out the compass without looking at you.
**Objective:** `Take the compass`
**Lines:**
- `l4_490` **MARROW** (low): "Here. Carry it. I can't read it in this."
- `l4_500` **HALE** (low, radio): "Tam. I'm coming over. Don't let her stop me."

**Trigger:** end of level.

## Spares (triggers are in the beats)

- `l4_510` **MARROW** (low): "Stop. He heard something. Let him forget it."
- `l4_520` **RUTA** (cold): "Any time, Orrin. I'm in the open."
- `l4_530` **PELL** (low): "Still here. Still talking. Keep coming."
- `l4_540` **MARROW** (cold): "Read it. All of it."
- `l4_550` **MARROW** (low): "You kept that sheet. Good."
- `l4_560` **RUTA** (tense): "That's one thing. She asked for two."

## What a second play shows
This level is the answer. The one new trap is the last: a frightened man gave Vesk the gardens.

# Level 2: Cut the Line

**Place:** the rail depot (Switchyard lanes and signal cabin, plus a north siding and south fence).
**Time:** Day 1, 11:50.
**Light:** hard low winter sun, no wind, long black shadows under the wagons.
**Guns:** MP5K; silenced M1911; 2 grenades; 2 charges (beat 4). A Stakeout hangs in the cabin.
**With you:** Marrow, Ruta, Pell, Bas.
**Length:** 9 to 11 minutes.

## Briefing card

    RAIL DEPOT. 11:50.
    CORVANE'S DIESEL LEAVES AT ONE.
    BURN TANK CARS SIX AND SEVEN.

## Ground

```
   N   ............... north siding (reinforcements in beat 4) ...............
       [==wagon==]  [==wagon==]     [TANK 6][TANK 7]   [VAN: rolls]
  W    lane A ------ gap ------------------- gap -----------------      E
       [==wagon==]     +--------+        [==wagon==]   [==wagon==]
  start lane B --------| SIGNAL |-----------------------------------
   (1) [==wagon==]     | CABIN  | (3)    [==wagon==]   [==cut door==] (2)
       lane C ------------------------------ gap -----------------
       =================== south fence, culvert exit (5) ============
```

## Beats

### 1. Under the wagons (quiet). About 90 s.
**See and do:** Crawl under a line of wagons while a patrol passes at eye level: boots, a dragged rifle sling. Silent takedowns are allowed.
**Objective:** `Crawl to the wagon door`
**Enemies:** 4, one patrol. Pass or kill all four unseen and beat 2's wagon men have their backs turned, and the first lane pair never comes.
**Lines:**
- `l2_010` **PELL** (dry): "Eleven fifty-two. Rail depot. Somebody ordered sun. Logged."
- `l2_020` **MARROW** (dry): "Dinner's been moved. Keep the compass."
- `l2_030` **MARROW** (calm): "Those tank cars feed their transmitters. No diesel, no lies."
- `l2_040` **HALE** (calm, radio): "Cars six and seven, Ilse. Burn both."
- `l2_050` **PELL** (dry): "I haven't even read her the car numbers yet."
- `l2_060` **MARROW** (low): "Under the wagons. Boots go by, stop. Pell, breathe in."
- `l2_070` **PELL** (low): "That isn't me. It's layers."

**Next:** reach the chained door.
**Dawdle:** nothing moves until you do. `l2_410` if a guard stops near you.

### 2. The wagon door (close fighting). About 2 min.
**See and do:** Cut the chain. Fight through a gutted goods wagon into narrow lanes.
**Objective:** `Cut the chain` / `Reach the signal cabin`
**Enemies:** 12 in all, at most 7 alive. Two in the wagon, pairs from both ends of lane C, one under a wagon.
**Fight layout:** Short sight lines. Cover is wheel sets, sleepers, drums. Flank: crawl under into lane B. **Halfway change:** a shunted wagon rolls, closing your gap and opening another.
**Lines:**
- `l2_080` **RUTA** (low): "Door's chained. Orrin, cut it."
- `l2_090` **RUTA** (hurried): "Between the cars. Behind us."
- `l2_100` **VESK** (warm, loudspeaker): "Good afternoon, Lantern. Five ashore today, and one in a boat."
- `l2_110` **VESK** (warm, loudspeaker): "Do be careful. My staff aren't gentle people."
- `l2_120` **PELL** (dry): "Lovely manners. Hate him."

**Next:** reach the cabin steps.
**Dawdle:** a grenade comes down the lane (`common.json` shout). **Ahead:** `l2_450`.
**Checkpoint:** at the chain and at the cabin steps.

### 3. The cabin, and the ear. About 2.5 min.
**See and do:** Hold the windows while Ruta crosses. A grenade lands at Marrow's left. Ruta shouts. Marrow does not move; she has not heard. **Hold F: Pull her down.** Slow motion; a long look. Then the dial turns to eight: **Hold F: Check in** (check-in 3). The player now knows "fine" is a lie, and whom it protects. Ruta has watched the dial.
**Objective:** `Hold the cabin` / `Check in`
**Enemies:** 8, at most 6 alive, from north and south. One climbs the outside stair.
**Fight layout:** Lever frame as waist-high cover, windows on three sides. **Halfway change:** the windows are shot out and the grenade comes.
**Lines:**
- `l2_130` **MARROW** (tense): "Take the cabin. Hold till Ruta's across."
- `l2_140` **RUTA** (hurried): "Grenade! Sergeant, on your left!"
- `l2_150` **MARROW** (low): "You didn't see that."
- `l2_160` **TAM** (low): "See what?"
- `l2_170` **MARROW** (low): "Better. Much better."
- `l2_180` **TAM** (calm, radio): "Orrin. Signal cabin. Going for the tank cars. Sergeant's fine."
- `l2_190` **RUTA** (cold): "Channel eight. What's on eight?"
- `l2_200` **TAM** (calm): "The Director."
- `l2_210` **RUTA** (cold): "We're all on one. Why are you on eight?"
- `l2_220` **MARROW** (dry): "Leave it. New people whisper."

**Next:** exchange finished.
**Dawdle:** `l2_420`. If the pull is missed, Bas pulls her and the next three lines still play.
**Checkpoint:** on entering and after the check-in.

### 4. The loaf and the charges. About 3 min.
**See and do:** Ten quiet seconds in the lee: Bas tears a loaf. Then plant on both cars. Beside car seven, an unmarked van of paper rolls. **Optional:** take one sheet (saved for level 4). No marker.
**Objective:** `Plant on tank car 6` / `Plant on tank car 7`
**Enemies:** 10, at most 7 alive, from the north siding in two groups, one with a machine gunner on a wagon roof.
**Fight layout:** Ruta takes your right, Marrow your left. Cover is rail stacks and the van. **Halfway change:** after the first charge the second group arrives behind, over the wagon tops.
**Lines:**
- `l2_230` **BAS** (warm): "Loaf. Everybody takes a bit. No arguments."
- `l2_240` **BAS** (warm): "Have you eaten? That wasn't a yes."
- `l2_250` **RUTA** (calm): "Two charges. I'll take your right. Plant it."
- `l2_260` **PELL** (dry): "There's a van here. Scar Point monitor rolls. For disposal."
- `l2_270` **MARROW** (calm): "Those should've caught the lie. Take a sheet."
- `l2_280` **PELL** (hurried, radio): "They're coming down the north siding. Lots of boots."

**Next:** both charges planted.
**Dawdle:** `l2_430`. Sheet taken: `l2_440`.
**Checkpoint:** before the first charge.

### 5. Forty-five seconds. About 45 s.
**See and do:** Run for the culvert under the south fence. The rolled wagon blocks the direct lane: go back through the cabin, over one wagon, under another. At zero the tanks go: slow motion, burning paper rolls unwinding across the sky.
**Objective:** `Get out 0:45`
**Enemies:** 6 between you and the fence; most run from the charges.
**Lines:**
- `l2_290` **RUTA** (tense): "Both set. Forty-five seconds. Move."
- `l2_300` **MARROW** (tense): "South fence. Don't stop to admire it."
- `l2_310` **VESK** (cold, loudspeaker): "That fuel was insured. You weren't."
- `l2_320` **MARROW** (hurried): "Down! Down, down."

**Next:** through the culvert.
**Dawdle:** `l2_460`. Zero inside the yard: restart at checkpoint.
**Checkpoint:** at the start of the countdown.

### 6. The embankment. About 60 s.
**See and do:** A Corvane boy of about eighteen sits against the culvert, hands up (the gun lowers). Bas sees to his leg and gives him the last of the loaf. Then **Hold F: Check in** (check-in 4).
**Objective:** `Check in`
**Lines:**
- `l2_330` **BAS** (warm): "Lie still, lad. You've had a hard day. Here."
- `l2_340` **BAS** (warm): "That was the last of it. Don't tell Pell."
- `l2_350` **TAM** (calm, radio): "Orrin. Out of the yard. All six. Sergeant's fine."
- `l2_360` **HALE** (warm, radio): "Six for six. You've no idea how good that is."
- `l2_370` **MARROW** (low): "Your van's gone up with the rest. Pity."
- `l2_380` **PELL** (dry): "Twelve oh six. Orrin saved somebody. Logged."
- `l2_390` **MARROW** (dry): "Unlog it."
- `l2_400` **PELL** (warm): "It's in ink."

**Trigger:** end of level.
**Dawdle:** the yard burns; the prompt waits.

## Spares (triggers are in the beats)

- `l2_410` **MARROW** (low): "Stay flat. He'll move on."
- `l2_420` **RUTA** (cold): "Today, Orrin. The windows."
- `l2_430` **PELL** (dry, radio): "No hurry. Only everyone in the world coming."
- `l2_440` **MARROW** (calm): "Good eye. Put it in your shirt."
- `l2_450` **MARROW** (cold): "Wait for us. You're not that good yet."
- `l2_460` **RUTA** (hurried): "Fifteen seconds. Orrin, the fence."

## What a second play shows
Hale named both cars before anyone read him the numbers, and the fire took the only independent record of the false positions.
